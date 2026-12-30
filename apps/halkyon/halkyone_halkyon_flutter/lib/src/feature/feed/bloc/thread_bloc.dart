import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/data/feed_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';

/// The post [_id] of another server with what was replied to it.
class ThreadBloc(final FeedRepository _feed, final int _id)
    extends Bloc<ThreadEvent, ThreadState> {
  this : super(const ThreadState()) {
    on<ThreadEventStarted>((event, emit) async {
      // One failure after another shows again.
      emit(ThreadState(thread: state.thread));
      await _read(emit);
    });
    on<ThreadEventReplyDeleted>(
      (event, emit) => _change(emit, () => _feed.deleteReply(event.reply)),
    );
    on<ThreadEventCommenterBlocked>(
      (event, emit) => _change(
        emit,
        () => _feed.blockCommenter(state.thread!.post, event.comment),
      ),
    );
  }

  Future<void> _change(
    Emitter<ThreadState> emit,
    Future<void> Function() change,
  ) async {
    emit(ThreadState(thread: state.thread, isLoading: false));
    try {
      await change();
    } on Object catch (error, st) {
      addError(error, st);
      emit(
        ThreadState(thread: state.thread, isLoading: false, hasFailed: true),
      );
      return;
    }
    await _read(emit);
  }

  Future<void> _read(Emitter<ThreadState> emit) async {
    try {
      emit(ThreadState(thread: await _feed.thread(_id), isLoading: false));
    } on Object catch (error, st) {
      addError(error, st);
      emit(
        ThreadState(thread: state.thread, isLoading: false, hasFailed: true),
      );
    }
  }
}

/// What happens on a post's screen.
sealed class const ThreadEvent();

/// It opened, is to be read again, or the person answered something.
final class const ThreadEventStarted() extends ThreadEvent;

/// [reply], theirs, is to be taken back.
final class const ThreadEventReplyDeleted(final FeedReply reply)
    extends ThreadEvent;

/// Who wrote [comment] is to be blocked.
final class const ThreadEventCommenterBlocked(final FeedComment comment)
    extends ThreadEvent;

/// What a post's screen shows.
final class const ThreadState({
  /// As read last; null for not yet.
  final FeedThread? thread,
  final bool isLoading = true,

  /// Whether reading, or a change, didn't reach the instance.
  final bool hasFailed = false,
}) with Equatable {
  @override
  List<Object?> get props => [thread, isLoading, hasFailed];
}
