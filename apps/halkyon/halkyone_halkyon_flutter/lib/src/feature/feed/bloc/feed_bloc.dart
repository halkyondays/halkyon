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
    on<FeedEventReplied>(
      (event, emit) => emit(
        state.copyWith(
          items: _with(event.item, (replies) => [...replies, event.reply]),
        ),
      ),
    );
    on<FeedEventThreadRead>(
      (event, emit) => emit(
        state.copyWith(
          items: _with(event.thread.post, (_) => event.thread.ownReplies),
        ),
      ),
    );
    on<FeedEventBlocked>((event, emit) async {
      emit(state.copyWith());
      try {
        await _feed.block(event.item);
        final writer = event.item.by?.handle;
        emit(
          state.copyWith(
            items: [
              for (final item in state.items)
                if (item.kind != FeedItemKind.post || item.by?.handle != writer)
                  item,
            ],
          ),
        );
      } on Object catch (error, st) {
        addError(error, st);
        emit(state.copyWith(hasFailed: true));
      }
    });
    on<FeedEventReplyDeleted>((event, emit) async {
      // One failure after another shows again.
      emit(state.copyWith());
      try {
        await _feed.deleteReply(event.reply);
        emit(
          state.copyWith(
            items: _with(
              event.item,
              (replies) => [
                for (final reply in replies)
                  if (reply.id != event.reply.id) reply,
              ],
            ),
          ),
        );
      } on Object catch (error, st) {
        addError(error, st);
        emit(state.copyWith(hasFailed: true));
      }
    });
  }

  /// The items with [change] made to the replies of [item].
  List<FeedItem> _with(
    FeedItem item,
    List<FeedReply> Function(List<FeedReply> replies) change,
  ) => [
    for (final each in state.items)
      if (each.id == item.id) each.withReplies(change(each.replies)) else each,
  ];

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

/// The person answered [item] with [reply].
final class const FeedEventReplied(final FeedItem item, final FeedReply reply)
    extends FeedEvent;

/// The person comes back from [thread], where they may have answered.
final class const FeedEventThreadRead(final FeedThread thread)
    extends FeedEvent;

/// [reply], theirs to [item], is to be taken back.
final class const FeedEventReplyDeleted(
  final FeedItem item,
  final FeedReply reply,
) extends FeedEvent;

/// Who wrote [item], a post of another server, is to be blocked.
final class const FeedEventBlocked(final FeedItem item) extends FeedEvent;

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
  FeedState copyWith({
    List<FeedItem>? items,
    bool isLoadingMore = false,
    bool hasFailed = false,
  }) => FeedState(
    isLoading: isLoading,
    isUnreadable: isUnreadable,
    items: items ?? this.items,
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
