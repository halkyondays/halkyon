import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/data/feed_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';

/// What those the person follows posted, a page at a time.
class FeedBloc(final FeedRepository _feed) extends Bloc<FeedEvent, FeedState> {
  this : super(const FeedState()) {
    on<FeedEventStarted>((event, emit) async {
      final query = ++_query;
      try {
        final page = await _feed.posts();
        if (query == _query) {
          emit(
            FeedState(isLoading: false, items: page.items, next: page.next),
          );
        }
      } on Object catch (error, st) {
        addError(error, st);
        if (query == _query) {
          emit(
            state.items.isEmpty
                ? const FeedState(isLoading: false, isUnreadable: true)
                : state.copyWith(hasFailed: true),
          );
        }
      }
    });
    on<FeedEventMoreWanted>((event, emit) async {
      final query = _query;
      if (state.next == null || state.isLoadingMore) {
        return;
      }
      emit(state.copyWith(isLoadingMore: true));
      try {
        final page = await _feed.posts(after: state.next);
        if (query == _query) {
          emit(
            FeedState(
              isLoading: false,
              items: [...state.items, ...page.items],
              next: page.next,
            ),
          );
        }
      } on Object catch (error, st) {
        addError(error, st);
        if (query == _query) {
          emit(state.copyWith(hasFailed: true));
        }
      }
    });
  }

  /// Counts the readings from the start, so that a page after one of before
  /// is dropped.
  var _query = 0;
}

/// What happens on the feed's screen.
sealed class const FeedEvent();

/// It opened, or is to be read again.
final class const FeedEventStarted() extends FeedEvent;

/// Its end comes into view, or more is asked for.
final class const FeedEventMoreWanted() extends FeedEvent;

/// What the feed's screen shows.
final class const FeedState({
  final bool isLoading = true,

  /// Whether the instance didn't give it.
  final bool isUnreadable = false,
  final List<FeedItem> items = const [],

  /// What names where the next ones begin; null for no more.
  final String? next,
  final bool isLoadingMore = false,

  /// Whether reading again, or on, didn't reach the instance.
  final bool hasFailed = false,
}) with Equatable {
  FeedState copyWith({bool isLoadingMore = false, bool hasFailed = false}) =>
      FeedState(
        isLoading: isLoading,
        isUnreadable: isUnreadable,
        items: items,
        next: next,
        isLoadingMore: isLoadingMore,
        hasFailed: hasFailed,
      );

  @override
  List<Object?> get props => [
    isLoading,
    isUnreadable,
    items,
    next,
    isLoadingMore,
    hasFailed,
  ];
}
