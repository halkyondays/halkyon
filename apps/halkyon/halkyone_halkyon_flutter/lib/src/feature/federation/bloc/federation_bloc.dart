import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/data/federation_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_visibility.dart';

/// Whether the person is visible in the fediverse, and switching it.
class FederationBloc(final FederationRepository _federation)
    extends Bloc<FederationEvent, FederationState> {
  this : super(const FederationState()) {
    on<FederationEventStarted>((event, emit) async {
      emit(FederationState(visibility: await _federation.visibility()));
    });
    on<FederationEventChosen>((event, emit) async {
      if (state.isBusy) {
        return;
      }
      final before = state.visibility;
      emit(FederationState(visibility: before, isBusy: true));
      try {
        emit(
          FederationState(
            visibility: await _federation.setVisible(visible: event.visible),
          ),
        );
      } on Object catch (error, st) {
        addError(error, st);
        emit(FederationState(visibility: before, hasFailed: true));
      }
    });
  }
}

/// What happens to the person's visibility in the fediverse.
sealed class const FederationEvent();

/// The settings show: ask the instance.
final class const FederationEventStarted() extends FederationEvent;

/// The person chose to be [visible], or no longer.
final class const FederationEventChosen({required final bool visible})
    extends FederationEvent;

/// The person's visibility in the fediverse as the settings show it.
final class const FederationState({
  /// How it stands; not offered until the instance answered.
  final FediverseVisibility visibility = FediverseVisibility.none,

  /// Whether a choice is on its way to the instance.
  final bool isBusy = false,

  /// Whether the last choice didn't reach it.
  final bool hasFailed = false,
}) with Equatable {
  @override
  List<Object?> get props => [visibility, isBusy, hasFailed];
}
