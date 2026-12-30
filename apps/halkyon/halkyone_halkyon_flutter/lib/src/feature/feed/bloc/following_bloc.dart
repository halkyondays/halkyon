import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/data/feed_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';

/// Whom and what the person follows; one change at a time.
class FollowingBloc(final FeedRepository _feed)
    extends Bloc<FollowingEvent, FollowingState> {
  this : super(const FollowingState()) {
    on<FollowingEventStarted>((event, emit) async {
      emit(const FollowingState());
      try {
        emit(FollowingState(isLoading: false, sources: await _feed.sources()));
      } on Object catch (error, st) {
        addError(error, st);
        emit(const FollowingState(isLoading: false, isUnreadable: true));
      }
    });
    on<FollowingEventFollowed>(
      (event, emit) => _change(emit, () async {
        await _feed.follow(event.address);
        return await _feed.sources();
      }),
    );
    on<FollowingEventNotified>(
      (event, emit) => _change(emit, () async {
        await _feed.notify(event.source, isOn: event.isOn);
        return [
          for (final source in state.sources)
            if (source.id == event.source.id)
              source.notifying(notifies: event.isOn)
            else
              source,
        ];
      }),
    );
    on<FollowingEventUnfollowed>(
      (event, emit) => _change(emit, () async {
        await _feed.unfollow(event.source);
        return [
          for (final source in state.sources)
            if (source.id != event.source.id) source,
        ];
      }),
    );
  }

  Future<void> _change(
    Emitter<FollowingState> emit,
    Future<List<FeedSource>> Function() change,
  ) async {
    if (state.isBusy) {
      return;
    }
    final before = state.sources;
    emit(FollowingState(isLoading: false, sources: before, isBusy: true));
    try {
      emit(FollowingState(isLoading: false, sources: await change()));
    } on Object catch (error, st) {
      addError(error, st);
      emit(
        FollowingState(
          isLoading: false,
          sources: before,
          problem: error is FeedRefusedException
              ? error.problem
              : FeedProblem.failed,
        ),
      );
    }
  }
}

/// What happens on the screen of whom the person follows.
sealed class const FollowingEvent();

/// It opened, or is to be read again.
final class const FollowingEventStarted() extends FollowingEvent;

/// Who or what [address] names is to be followed.
final class const FollowingEventFollowed(final String address)
    extends FollowingEvent;

/// The person is to be notified of what comes from [source], or no longer.
final class const FollowingEventNotified(
  final FeedSource source, {
  required final bool isOn,
}) extends FollowingEvent;

/// [source] is to be followed no longer.
final class const FollowingEventUnfollowed(final FeedSource source)
    extends FollowingEvent;

/// What the screen of whom the person follows shows.
final class const FollowingState({
  final bool isLoading = true,

  /// Whether the instance didn't give them.
  final bool isUnreadable = false,
  final List<FeedSource> sources = const [],

  /// Whether a change is on its way to the instance.
  final bool isBusy = false,

  /// Why the last change didn't go; null where it did.
  final FeedProblem? problem,
}) with Equatable {
  @override
  List<Object?> get props => [
    isLoading,
    isUnreadable,
    sources,
    isBusy,
    problem,
  ];
}
