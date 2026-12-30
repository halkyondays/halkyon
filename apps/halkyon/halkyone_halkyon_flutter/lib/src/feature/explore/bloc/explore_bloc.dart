import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';

/// Explore: published studysets found by fit, a page at a time, never by
/// popularity; and adding them to the person's library as copies.
class ExploreBloc(final ExploreRepository _explore)
    extends Bloc<ExploreEvent, ExploreState> {
  this : super(const ExploreState()) {
    on<ExploreEventFiltered>((event, emit) => _list(emit, event.filter));
    on<ExploreEventPlaceChosen>(
      (event, emit) =>
          _list(emit, state.filter, isElsewhere: event.isElsewhere),
    );
    on<ExploreEventMoreRequested>(_onMore);
    on<ExploreEventAddRequested>(_onAdd);
    on<ExploreEventSought>(_onSought);
  }

  /// Counts the listings asked for, so an answer to one overtaken by a
  /// newer one is dropped.
  var _query = 0;

  /// Lists what answers [filter] here, or [isElsewhere], on other instances;
  /// where it did last unless given.
  Future<void> _list(
    Emitter<ExploreState> emit,
    ExploreFilter filter, {
    bool? isElsewhere,
  }) async {
    final query = ++_query;
    emit(
      state.copyWith(
        status: ExploreStatus.loading,
        filter: filter,
        isElsewhere: isElsewhere,
        studysets: const [],
        hasMore: false,
        loadingMore: false,
      ),
    );
    try {
      final (copies, held, (:page, :next), licenses, index) = await (
        _explore.copies(),
        _explore.held(),
        _page(0),
        // Asked once, until an answer names some.
        state.licenses.isEmpty ? _licenses() : Future.value(state.licenses),
        state.index == null ? _index() : Future.value(state.index),
      ).wait;
      if (query != _query) {
        return;
      }
      emit(
        state.copyWith(
          status: ExploreStatus.ready,
          studysets: page,
          hasMore: next != null,
          copies: copies,
          held: held,
          licenses: licenses,
          index: index,
        ),
      );
      _next = next ?? 0;
    } on Object catch (error) {
      log('Reading Explore failed', name: 'Explore', error: error);
      if (query == _query) {
        emit(
          state.copyWith(
            status: _isTooOften(error)
                ? ExploreStatus.tooOften
                : ExploreStatus.unreachable,
          ),
        );
      }
    }
  }

  /// Where the next page begins.
  var _next = 0;

  /// The page from [offset] on of what the state asks for, where it does.
  Future<({List<ExploreStudyset> page, int? next})> _page(int offset) async {
    if (state.isElsewhere) {
      return await _explore.searchElsewhere(state.filter, offset: offset);
    }
    final (:page, :hasMore) = await _explore.list(
      state.filter,
      offset: offset,
    );
    return (page: page, next: hasMore ? offset + page.length : null);
  }

  /// Whether [error] is that of several asked for at once, each of which
  /// may have failed, or one, saying the person searched too often.
  static bool _isTooOften(Object error) => switch (error) {
    ParallelWaitError(:final errors) => _errorsOf(errors).any(_isTooOften),
    AsyncError(:final error) => _isTooOften(error),
    FindRefused(problem: FindProblem.tooOften) => true,
    _ => false,
  };

  static List<Object> _errorsOf(Object? errors) => switch (errors) {
    (final a, final b, final c, final d, final e) => [?a, ?b, ?c, ?d, ?e],
    _ => const [],
  };

  /// The index that finds studysets of other instances; null for none, and
  /// for an instance that can't say, from before there was one.
  Future<String?> _index() async {
    try {
      return await _explore.index();
    } on Object catch (error) {
      log('Asking for the index failed', name: 'Explore', error: error);
      return null;
    }
  }

  /// The licences in use on Explore; none from an instance that can't
  /// say, which leaves choosing one out (an instance from before 17 Nov
  /// 2026).
  Future<List<String>> _licenses() async {
    try {
      return await _explore.licenses();
    } on Object catch (error) {
      log('Reading the licences in use failed', name: 'Explore', error: error);
      return const [];
    }
  }

  Future<void> _onMore(
    ExploreEventMoreRequested event,
    Emitter<ExploreState> emit,
  ) async {
    if (state.status != ExploreStatus.ready ||
        !state.hasMore ||
        state.loadingMore) {
      return;
    }
    final query = _query;
    emit(state.copyWith(loadingMore: true));
    try {
      final (:page, :next) = await _page(_next);
      if (query != _query) {
        return;
      }
      _next = next ?? 0;
      emit(
        state.copyWith(
          studysets: [...state.studysets, ...page],
          hasMore: next != null,
          loadingMore: false,
        ),
      );
    } on Object catch (error) {
      log('Reading more of Explore failed', name: 'Explore', error: error);
      if (query == _query) {
        emit(
          state.copyWith(
            loadingMore: false,
            outcome: const ExploreNotReached(),
          ),
        );
      }
    }
  }

  Future<void> _onSought(
    ExploreEventSought event,
    Emitter<ExploreState> emit,
  ) async {
    if (state.isSeeking) {
      return;
    }
    emit(state.copyWith(isSeeking: true));
    ExploreOutcome outcome;
    var copies = state.copies;
    var held = state.held;
    try {
      final studyset = await (switch (event) {
        ExploreEventSought(:final address?) => _explore.find(address),
        ExploreEventSought(:final publicId) => _explore.published(publicId!),
      });
      // So that one in the library already opens.
      (copies, held) = await (_explore.copies(), _explore.held()).wait;
      outcome = ExploreFound(studyset);
    } on Object catch (error) {
      log('Finding a studyset failed', name: 'Explore', error: error);
      outcome = switch (_problem(error)) {
        // Nothing was to be written yet.
        ExploreNotWritten() => const ExploreNotReached(),
        final problem => problem,
      };
    }
    emit(
      state.copyWith(
        isSeeking: false,
        copies: copies,
        held: held,
        outcome: outcome,
      ),
    );
  }

  /// What [error] is told as.
  static ExploreOutcome _problem(Object error) => switch (error) {
    FindRefused(:final problem) => ExploreRefused(problem),
    InstanceUnreachable() => const ExploreNotReached(),
    InstanceFailed() => const ExploreNotGivenOut(),
    _ => const ExploreNotWritten(),
  };

  Future<void> _onAdd(
    ExploreEventAddRequested event,
    Emitter<ExploreState> emit,
  ) async {
    final studyset = event.studyset;
    if (state.adding.containsKey(studyset.publicId)) {
      return;
    }
    emit(
      state.copyWith(
        adding: {...state.adding, studyset.publicId: null},
        // One on the list shows how far it is on its card.
        outcome: state.studysets.contains(studyset)
            ? null
            : ExploreAdding(studyset.title),
      ),
    );
    try {
      final id = await _explore.addToLibrary(
        studyset,
        version: event.version,
        onProgress: (done) => emit(
          state.copyWith(adding: {...state.adding, studyset.publicId: done}),
        ),
      );
      emit(
        state.copyWith(
          adding: {...state.adding}..remove(studyset.publicId),
          copies: {...state.copies, studyset.publicId: id},
          outcome: ExploreAdded(id),
        ),
      );
    } on ReleaseUnreadable {
      emit(
        state.copyWith(
          adding: {...state.adding}..remove(studyset.publicId),
          outcome: const ExploreNeedsNewerApp(),
        ),
      );
    } on Object catch (error) {
      log('Adding to the library failed', name: 'Explore', error: error);
      emit(
        state.copyWith(
          adding: {...state.adding}..remove(studyset.publicId),
          outcome: _problem(error),
        ),
      );
    }
  }
}

/// Where Explore's listing stands.
enum ExploreStatus() {
  loading,
  ready,
  unreachable,

  /// The person searched other instances more than they may in an hour.
  tooOften,
}

/// What a request came to, said once.
sealed class const ExploreOutcome() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The studyset sought is [studyset].
final class const ExploreFound(final ExploreStudyset studyset)
    extends ExploreOutcome {
  @override
  List<Object?> get props => [studyset];
}

/// The one sought, or to be added, can't be had, for [problem]; nothing
/// changed.
final class const ExploreRefused(final FindProblem problem)
    extends ExploreOutcome {
  @override
  List<Object?> get props => [problem];
}

/// One the list doesn't show, titled [title], is being added.
final class const ExploreAdding(final String title) extends ExploreOutcome {
  @override
  List<Object?> get props => [title];
}

/// A copy was made: the top studyset [studysetId].
final class const ExploreAdded(final String studysetId) extends ExploreOutcome {
  @override
  List<Object?> get props => [studysetId];
}

/// The release needs a newer version of the app; nothing was added.
final class const ExploreNeedsNewerApp() extends ExploreOutcome;

/// The instance couldn't be reached, or didn't answer in time; nothing
/// changed.
final class const ExploreNotReached() extends ExploreOutcome;

/// The instance answered with an error: it couldn't give out the studyset,
/// so nothing was added.
final class const ExploreNotGivenOut() extends ExploreOutcome;

/// Writing the copy on this device failed.
final class const ExploreNotWritten() extends ExploreOutcome;

/// Explore as its screen shows it: the [filter] and what answers it, on the
/// person's instance or, [isElsewhere], on others as the [index] knows, a
/// page at a time, which of them the person has a copy of ([copies], by
/// public id, the copy's top studyset), which studysets are in their
/// library ([held]: one of theirs Explore lists opens rather than being
/// added again), which are being added and how far
/// ([adding], null before the first step), and what the last request came
/// to ([outcome], cleared by the next state).
final class const ExploreState({
  final ExploreStatus status = ExploreStatus.loading,
  final ExploreFilter filter = const ExploreFilter(),

  /// The index that finds studysets of other instances; null for none.
  final String? index,
  final bool isElsewhere = false,

  /// The licences in use on Explore, to narrow to one of.
  final List<String> licenses = const [],
  final List<ExploreStudyset> studysets = const [],
  final bool hasMore = false,
  final bool loadingMore = false,
  final Map<String, String> copies = const {},
  final Set<String> held = const {},
  final Map<String, double?> adding = const {},

  /// Whether one is being looked for by its address.
  final bool isSeeking = false,
  final ExploreOutcome? outcome,
}) with Equatable {
  /// The person's own studyset [studyset] was published from, while it is
  /// in their library; null for anyone else's.
  String? yoursOf(ExploreStudyset studyset) => switch (studyset.yours) {
    final id? when held.contains(id) => id,
    _ => null,
  };

  /// This state with what is given changed, and no outcome unless given.
  ExploreState copyWith({
    ExploreStatus? status,
    ExploreFilter? filter,
    String? index,
    bool? isElsewhere,
    List<String>? licenses,
    List<ExploreStudyset>? studysets,
    bool? hasMore,
    bool? loadingMore,
    Map<String, String>? copies,
    Set<String>? held,
    Map<String, double?>? adding,
    bool? isSeeking,
    ExploreOutcome? outcome,
  }) => ExploreState(
    status: status ?? this.status,
    filter: filter ?? this.filter,
    index: index ?? this.index,
    isElsewhere: isElsewhere ?? this.isElsewhere,
    licenses: licenses ?? this.licenses,
    studysets: studysets ?? this.studysets,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    copies: copies ?? this.copies,
    held: held ?? this.held,
    adding: adding ?? this.adding,
    isSeeking: isSeeking ?? this.isSeeking,
    outcome: outcome,
  );

  @override
  List<Object?> get props => [
    status,
    filter,
    index,
    isElsewhere,
    licenses,
    studysets,
    hasMore,
    loadingMore,
    copies,
    held,
    adding,
    isSeeking,
    outcome,
  ];
}

/// What happens in Explore.
sealed class const ExploreEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Explore shows, or is asked anew for [filter]: list what answers it.
final class const ExploreEventFiltered(final ExploreFilter filter)
    extends ExploreEvent {
  @override
  List<Object?> get props => [filter];
}

/// The person looks among the studysets of their own instance, or
/// [isElsewhere] among those of others.
final class const ExploreEventPlaceChosen({required final bool isElsewhere})
    extends ExploreEvent {
  @override
  List<Object?> get props => [isElsewhere];
}

/// The person asks for the next page.
final class const ExploreEventMoreRequested() extends ExploreEvent;

/// The person adds [studyset] to their library.
final class const ExploreEventAddRequested(
  final ExploreStudyset studyset, {

  /// The release to add; null for the latest.
  final int? version,
}) extends ExploreEvent {
  @override
  List<Object?> get props => [studyset, version];
}

/// The person wants one published studyset, by its address or, on their own
/// instance, its public id: it is an [ExploreFound] then.
final class const ExploreEventSought({
  final String? address,
  final String? publicId,
}) extends ExploreEvent {
  @override
  List<Object?> get props => [address, publicId];
}
