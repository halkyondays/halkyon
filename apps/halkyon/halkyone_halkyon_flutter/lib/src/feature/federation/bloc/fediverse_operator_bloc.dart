import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/data/fediverse_operator_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_report.dart';

/// The reports other servers sent, and the servers blocked, for the
/// instance's operators; one change at a time.
class FediverseOperatorBloc(
  final FediverseOperatorRepository _fediverse,
  final InstanceOperatorRepository _accounts,
) extends Bloc<FediverseOperatorEvent, FediverseOperatorState> {
  this : super(const FediverseOperatorState()) {
    on<FediverseOperatorEventStarted>((event, emit) async {
      emit(const FediverseOperatorState());
      try {
        final (reports, servers) = await (
          _fediverse.reports(),
          _fediverse.blockedServers(),
        ).wait;
        emit(
          FediverseOperatorState(
            isLoading: false,
            reports: reports,
            hasMore: reports.length >= reportsPageSize,
            servers: servers,
          ),
        );
      } on Object catch (error, st) {
        addError(error, st);
        emit(
          const FediverseOperatorState(isLoading: false, isUnreadable: true),
        );
      }
    });
    on<FediverseOperatorEventMoreWanted>((event, emit) async {
      if (!state.hasMore || state.isLoadingMore || state.isBusy) {
        return;
      }
      emit(state.copyWith(isLoadingMore: true));
      try {
        final page = await _fediverse.reports(offset: state.reports.length);
        final listed = {for (final report in state.reports) report.id};
        emit(
          state.copyWith(
            reports: [
              ...state.reports,
              ...page.where((report) => !listed.contains(report.id)),
            ],
            hasMore: page.length >= reportsPageSize,
            isLoadingMore: false,
          ),
        );
      } on Object catch (error, st) {
        addError(error, st);
        // Not tried again by itself.
        emit(
          state.copyWith(
            isLoadingMore: false,
            hasMore: false,
            notice: const FediverseNoticeFailed(),
          ),
        );
      }
    });
    on<FediverseOperatorEventSettled>(
      (event, emit) => _change(emit, () async {
        await _fediverse.settle(event.report);
        return state.copyWith(
          reports: [
            for (final each in state.reports)
              if (each.id != event.report.id) each,
          ],
        );
      }),
    );
    on<FediverseOperatorEventAccountSuspended>(
      (event, emit) => _change(emit, () async {
        await _accounts.suspend(event.report.account);
        return state.copyWith(
          notice: FediverseNoticeSuspended(event.report.handle),
        );
      }),
    );
    on<FediverseOperatorEventServerBlocked>(
      (event, emit) => _change(emit, () async {
        final server = await _fediverse.blockServer(event.name);
        if (server == null) {
          return state.copyWith(notice: const FediverseNoticeNoServer());
        }
        return state.copyWith(
          servers: {...state.servers, server}.toList()..sort(),
          // What it reported went with it.
          reports: [
            for (final report in state.reports)
              if (report.host != server && !report.host.endsWith('.$server'))
                report,
          ],
          notice: FediverseNoticeBlocked(server),
        );
      }),
    );
    on<FediverseOperatorEventServerUnblocked>(
      (event, emit) => _change(emit, () async {
        await _fediverse.unblockServer(event.server);
        return state.copyWith(
          servers: [
            for (final each in state.servers)
              if (each != event.server) each,
          ],
        );
      }),
    );
  }

  Future<void> _change(
    Emitter<FediverseOperatorState> emit,
    Future<FediverseOperatorState> Function() change,
  ) async {
    if (state.isBusy) {
      return;
    }
    emit(state.copyWith(isBusy: true));
    try {
      emit(await change());
    } on OperatorFailed catch (failed) {
      emit(state.copyWith(notice: FediverseNoticeRefused(failed)));
    } on Object catch (error, st) {
      addError(error, st);
      emit(state.copyWith(notice: const FediverseNoticeFailed()));
    }
  }
}

/// What happens on the operator's screen for other servers.
sealed class const FediverseOperatorEvent();

/// It opened, or is to be read again.
final class const FediverseOperatorEventStarted()
    extends FediverseOperatorEvent;

/// The end of the reports comes into view.
final class const FediverseOperatorEventMoreWanted()
    extends FediverseOperatorEvent;

/// [report] is done with.
final class const FediverseOperatorEventSettled(final FediverseReport report)
    extends FediverseOperatorEvent;

/// The account [report] is about is to be suspended.
final class const FediverseOperatorEventAccountSuspended(
  final FediverseReport report,
) extends FediverseOperatorEvent;

/// The server [name] names is to be blocked.
final class const FediverseOperatorEventServerBlocked(final String name)
    extends FediverseOperatorEvent;

/// [server] is to be blocked no longer.
final class const FediverseOperatorEventServerUnblocked(final String server)
    extends FediverseOperatorEvent;

/// What the screen says once about what was just asked for.
sealed class const FediverseNotice();

/// The instance wasn't reached.
final class const FediverseNoticeFailed() extends FediverseNotice;

/// What was typed names no server, or the instance itself.
final class const FediverseNoticeNoServer() extends FediverseNotice;

/// [server] is blocked now.
final class const FediverseNoticeBlocked(final String server)
    extends FediverseNotice;

/// The account with [handle] is suspended now.
final class const FediverseNoticeSuspended(final String? handle)
    extends FediverseNotice;

/// The instance refused it, as [failed] says.
final class const FediverseNoticeRefused(final OperatorFailed failed)
    extends FediverseNotice;

/// What the operator's screen for other servers shows.
final class const FediverseOperatorState({
  final bool isLoading = true,

  /// Whether the instance didn't give it.
  final bool isUnreadable = false,
  final List<FediverseReport> reports = const [],

  /// Whether more reports may follow.
  final bool hasMore = false,
  final bool isLoadingMore = false,

  /// The servers blocked, in order.
  final List<String> servers = const [],

  /// Whether a change is on its way to the instance.
  final bool isBusy = false,

  /// What to say about the last change; null for nothing.
  final FediverseNotice? notice,
}) with Equatable {
  /// The same but for what is given, and neither busy nor with a [notice]
  /// unless said.
  FediverseOperatorState copyWith({
    List<FediverseReport>? reports,
    bool? hasMore,
    bool? isLoadingMore,
    List<String>? servers,
    bool isBusy = false,
    FediverseNotice? notice,
  }) => FediverseOperatorState(
    isLoading: isLoading,
    isUnreadable: isUnreadable,
    reports: reports ?? this.reports,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    servers: servers ?? this.servers,
    isBusy: isBusy,
    notice: notice,
  );

  @override
  List<Object?> get props => [
    isLoading,
    isUnreadable,
    reports,
    hasMore,
    isLoadingMore,
    servers,
    isBusy,
    notice,
  ];
}
