import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/data/fediverse_operator_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_report.dart';

/// How many reports wait, for the operator's row in the settings; counted
/// anew after every change made here.
class FediverseOverviewBloc(final FediverseOperatorRepository _operators)
    extends Bloc<FediverseOverviewEvent, FediverseOverview?> {
  this : super(null) {
    on<FediverseOverviewEvent>((event, emit) async {
      Future<void> count() async {
        try {
          emit(await _operators.overview());
        } on Object catch (error, st) {
          // What was known stays; the screen says what fails there.
          addError(error, st);
        }
      }

      await count();
      await emit.onEach(_operators.changes, onData: (_) => count());
    });
  }
}

/// The settings show: count, and keep counting.
final class const FediverseOverviewEvent() with Equatable {
  @override
  List<Object?> get props => [];
}
