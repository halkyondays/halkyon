import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/data/feed_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';

/// The studysets inside [source], which the person follows, and whether
/// their questions are shown; one change at a time.
class BranchesBloc(final FeedRepository _feed, final FeedSource source)
    extends Bloc<BranchesEvent, BranchesState> {
  this : super(const BranchesState()) {
    on<BranchesEventStarted>((event, emit) async {
      emit(const BranchesState());
      try {
        emit(
          BranchesState(
            isLoading: false,
            branches: await _feed.branches(source),
          ),
        );
      } on Object catch (error, st) {
        addError(error, st);
        emit(const BranchesState(isLoading: false, isUnreadable: true));
      }
    });
    on<BranchesEventChosen>((event, emit) async {
      if (state.isBusy) {
        return;
      }
      final before = state.branches;
      emit(BranchesState(isLoading: false, branches: before, isBusy: true));
      try {
        emit(
          BranchesState(
            isLoading: false,
            branches: await _feed.showBranch(
              source,
              event.branch,
              shown: event.isShown,
            ),
          ),
        );
      } on Object catch (error, st) {
        addError(error, st);
        emit(
          BranchesState(isLoading: false, branches: before, hasFailed: true),
        );
      }
    });
  }
}

/// What happens to the studysets inside one followed.
sealed class const BranchesEvent();

/// They show, or are to be read again.
final class const BranchesEventStarted() extends BranchesEvent;

/// The questions of [branch] are to be shown, or not.
final class const BranchesEventChosen(
  final FeedBranch branch, {
  required final bool isShown,
}) extends BranchesEvent;

/// The studysets inside one followed as they show.
final class const BranchesState({
  final bool isLoading = true,

  /// Whether the instance didn't give them.
  final bool isUnreadable = false,
  final List<FeedBranch> branches = const [],
  final bool isBusy = false,

  /// Whether the last change didn't reach the instance.
  final bool hasFailed = false,
}) with Equatable {
  @override
  List<Object?> get props => [
    isLoading,
    isUnreadable,
    branches,
    isBusy,
    hasFailed,
  ];
}
