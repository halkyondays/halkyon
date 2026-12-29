import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/data/federation_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_follower.dart';

/// Who on other servers follows the person and their studysets, and whom
/// they blocked; one change at a time.
class FollowersBloc(final FederationRepository _federation)
    extends Bloc<FollowersEvent, FollowersState> {
  this : super(const FollowersState()) {
    on<FollowersEventStarted>((event, emit) async {
      emit(const FollowersState());
      try {
        final (page, blocked) = await (
          _federation.followers(),
          _federation.blocked(),
        ).wait;
        emit(
          FollowersState(
            isLoading: false,
            followers: page,
            hasMore: page.length >= followersPageSize,
            blocked: blocked,
          ),
        );
      } on Object catch (error, st) {
        addError(error, st);
        emit(const FollowersState(isLoading: false, isUnreadable: true));
      }
    });
    on<FollowersEventMoreWanted>((event, emit) async {
      if (!state.hasMore || state.isLoadingMore || state.busy != null) {
        return;
      }
      emit(state.copyWith(isLoadingMore: true));
      try {
        final page = await _federation.followers(
          after: state.followers.lastOrNull?.id,
        );
        emit(
          state.copyWith(
            // One removed meanwhile isn't in the page: it is by address.
            followers: [...state.followers, ...page],
            hasMore: page.length >= followersPageSize,
            isLoadingMore: false,
          ),
        );
      } on Object catch (error, st) {
        addError(error, st);
        // Not tried again by itself.
        emit(
          state.copyWith(isLoadingMore: false, hasMore: false, hasFailed: true),
        );
      }
    });
    on<FollowersEventRemoved>(
      (event, emit) => _change(
        emit,
        event.follower.id,
        () => _federation.removeFollower(event.follower),
        () => state.copyWith(followers: _without(event.follower)),
      ),
    );
    on<FollowersEventBlocked>(
      (event, emit) => _change(
        emit,
        event.follower.id,
        () => _federation.block(event.follower),
        () => state.copyWith(
          followers: _without(event.follower),
          blocked: [
            ...state.blocked,
            BlockedFollower(id: event.follower.id, name: event.follower.name),
          ]..sort((a, b) => a.name.compareTo(b.name)),
        ),
      ),
    );
    on<FollowersEventUnblocked>(
      (event, emit) => _change(
        emit,
        event.blocked.id,
        () => _federation.unblock(event.blocked),
        () => state.copyWith(
          blocked: [
            for (final each in state.blocked)
              if (each.id != event.blocked.id) each,
          ],
        ),
      ),
    );
  }

  List<FediverseFollower> _without(FediverseFollower follower) => [
    for (final each in state.followers)
      if (each.id != follower.id) each,
  ];

  /// Does [change] to who [id] names, then shows what it comes to ([after]).
  Future<void> _change(
    Emitter<FollowersState> emit,
    String id,
    Future<void> Function() change,
    FollowersState Function() after,
  ) async {
    if (state.busy != null) {
      return;
    }
    emit(state.copyWith(busy: id));
    try {
      await change();
      emit(after().copyWith());
    } on Object catch (error, st) {
      addError(error, st);
      emit(state.copyWith(hasFailed: true));
    }
  }
}

/// What happens on the followers' screen.
sealed class const FollowersEvent();

/// It opened, or is to be read again.
final class const FollowersEventStarted() extends FollowersEvent;

/// Its end comes into view.
final class const FollowersEventMoreWanted() extends FollowersEvent;

/// [follower] is to follow no longer; they may ask again.
final class const FollowersEventRemoved(final FediverseFollower follower)
    extends FollowersEvent;

/// [follower] is to follow no longer, nor again.
final class const FollowersEventBlocked(final FediverseFollower follower)
    extends FollowersEvent;

/// [blocked] may follow again.
final class const FollowersEventUnblocked(final BlockedFollower blocked)
    extends FollowersEvent;

/// What the followers' screen shows.
final class const FollowersState({
  final bool isLoading = true,

  /// Whether the instance didn't give them.
  final bool isUnreadable = false,
  final List<FediverseFollower> followers = const [],

  /// Whether more may follow.
  final bool hasMore = false,
  final bool isLoadingMore = false,
  final List<BlockedFollower> blocked = const [],

  /// Who is being removed, blocked or unblocked; null for nobody.
  final String? busy,

  /// Whether the last change, or reading on, didn't reach the instance.
  final bool hasFailed = false,
}) with Equatable {
  /// The same but for what is given, and neither [busy] nor failed unless
  /// said.
  FollowersState copyWith({
    List<FediverseFollower>? followers,
    bool? hasMore,
    bool? isLoadingMore,
    List<BlockedFollower>? blocked,
    String? busy,
    bool hasFailed = false,
  }) => FollowersState(
    isLoading: isLoading,
    isUnreadable: isUnreadable,
    followers: followers ?? this.followers,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    blocked: blocked ?? this.blocked,
    busy: busy,
    hasFailed: hasFailed,
  );

  @override
  List<Object?> get props => [
    isLoading,
    isUnreadable,
    followers,
    hasMore,
    isLoadingMore,
    blocked,
    busy,
    hasFailed,
  ];
}
