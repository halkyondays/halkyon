import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/data/feed_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';

/// Answering a post of another server, or a reply to it.
class ReplyCubit(
  final FeedRepository _feed,
  final FeedItem _post, [
  final FeedComment? _comment,
]) extends Cubit<ReplyState> {
  this : super(const ReplyState());

  Future<void> send(String text) async {
    if (state.isBusy) {
      return;
    }
    emit(const ReplyState(isBusy: true));
    ReplyState outcome;
    try {
      outcome = ReplyState(
        sent: await _feed.reply(_post, text, comment: _comment),
      );
    } on Object catch (error, st) {
      addError(error, st);
      outcome = ReplyState(
        problem: error is FeedRefusedException
            ? error.problem
            : FeedProblem.failed,
      );
    }
    if (!isClosed) {
      emit(outcome);
    }
  }
}

/// How a reply stands.
final class const ReplyState({
  final bool isBusy = false,

  /// The reply, once it is sent.
  final FeedReply? sent,

  /// Why it didn't go; null where it did, or wasn't tried.
  final FeedProblem? problem,
}) with Equatable {
  @override
  List<Object?> get props => [isBusy, sent, problem];
}
