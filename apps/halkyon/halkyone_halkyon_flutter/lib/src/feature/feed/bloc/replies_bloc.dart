import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/data/feed_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';

/// Everything the person answered to posts of other servers, read page after
/// page, also where the post is shown no more.
class RepliesBloc(final FeedRepository _feed)
    extends Bloc<RepliesEvent, RepliesState> {
  this : super(const RepliesState()) {
    on<RepliesEventMoreWanted>((event, emit) async {
      if (state.isLoading) {
        return;
      }
      final before = state.replies;
      emit(RepliesState(replies: before, isLoading: true));
      try {
        final page = await _feed.replies(after: before.lastOrNull);
        emit(
          RepliesState(
            replies: [...before, ...page],
            hasMore: page.isNotEmpty,
          ),
        );
      } on Object catch (error, st) {
        addError(error, st);
        emit(RepliesState(replies: before, hasFailed: true));
      }
    });
    on<RepliesEventDeleted>((event, emit) async {
      emit(RepliesState(replies: state.replies, hasMore: state.hasMore));
      try {
        await _feed.deleteReply(event.reply);
        emit(
          RepliesState(
            replies: [
              for (final reply in state.replies)
                if (reply.id != event.reply.id) reply,
            ],
            hasMore: state.hasMore,
          ),
        );
      } on Object catch (error, st) {
        addError(error, st);
        emit(
          RepliesState(
            replies: state.replies,
            hasMore: state.hasMore,
            hasFailed: true,
          ),
        );
      }
    });
  }
}

/// What happens on the screen of the person's replies.
sealed class const RepliesEvent();

/// It opened, or its end comes into view.
final class const RepliesEventMoreWanted() extends RepliesEvent;

/// [reply] is to be taken back.
final class const RepliesEventDeleted(final FeedReply reply)
    extends RepliesEvent;

/// What the screen of the person's replies shows.
final class const RepliesState({
  final List<FeedReply> replies = const [],
  final bool hasMore = true,
  final bool isLoading = false,

  /// Whether the last reading or change didn't reach the instance.
  final bool hasFailed = false,
}) with Equatable {
  @override
  List<Object?> get props => [replies, hasMore, isLoading, hasFailed];
}
