import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/data/feed_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';

/// Following the studyset published as a public id, from where it is shown.
class FollowStudysetCubit(
  final FeedRepository _feed,
  final String _publicId,
) extends Cubit<FollowStudysetState> {
  this : super(const FollowStudysetState());

  Future<void> follow() async {
    if (state.isBusy) {
      return;
    }
    emit(const FollowStudysetState(isBusy: true));
    var outcome = const FollowStudysetState(isFollowed: true);
    try {
      await _feed.followStudyset(_publicId);
    } on Object catch (error, st) {
      addError(error, st);
      outcome = FollowStudysetState(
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

/// How following a studyset stands.
final class const FollowStudysetState({
  final bool isBusy = false,
  final bool isFollowed = false,

  /// Why it didn't go; null where it did, or wasn't tried.
  final FeedProblem? problem,
}) with Equatable {
  @override
  List<Object?> get props => [isBusy, isFollowed, problem];
}
