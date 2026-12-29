import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/bloc/fediverse_operator_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/bloc/fediverse_overview_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/data/fediverse_operator_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_report.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// The fediverse's row in the settings' card for whoever operates the
/// instance (`InstanceOperatorCard`), with how many reports wait; nothing
/// where the instance doesn't federate.
class const FediverseOperatorTile({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final operators = PersonDependencies.of(context).fediverseOperators;
    return BlocProvider(
      create: (context) =>
          FediverseOverviewBloc(operators)..add(const FediverseOverviewEvent()),
      child: BlocBuilder<FediverseOverviewBloc, FediverseOverview?>(
        builder: (context, overview) {
          if (overview == null || !overview.federates) {
            return const SizedBox.shrink();
          }
          final l10n = AppLocalizations.of(context);
          return ListTile(
            leading: const Icon(LucideIcons.globe),
            title: Text(l10n.fediverseOperator),
            subtitle: Text(l10n.fediverseReportsWaiting(overview.reports)),
            trailing: overview.reports > 0
                ? CountBadge(count: overview.reports)
                : null,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => FediverseOperatorScreen(operators),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// What the instance's operators do about other servers (ADR 0050): the
/// reports those sent, settled, or the account suspended or the server
/// blocked; and the servers blocked.
class const FediverseOperatorScreen(
  final FediverseOperatorRepository _operators, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => FediverseOperatorBloc(
      _operators,
      AppScope.of(context).instanceOperators,
    )..add(const FediverseOperatorEventStarted()),
    child: const _View(),
  );
}

class const _View() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void add(FediverseOperatorEvent event) =>
        context.read<FediverseOperatorBloc>().add(event);
    return BlocConsumer<FediverseOperatorBloc, FediverseOperatorState>(
      listenWhen: (before, after) =>
          after.notice != null && before.notice != after.notice,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(switch (state.notice!) {
              FediverseNoticeFailed() => l10n.fediverseFailed,
              FediverseNoticeNoServer() => l10n.fediverseNoServer,
              FediverseNoticeBlocked(:final server) =>
                l10n.fediverseServerBlocked(server),
              FediverseNoticeSuspended(:final handle) =>
                l10n.fediverseSuspended('@${handle ?? ''}'),
              FediverseNoticeRefused(:final failed) => operatorProblemText(
                HalkyonAppLocalizations.of(context),
                failed,
              ),
            }),
          ),
        ),
      builder: (context, state) => OperatorPage(
        title: l10n.fediverseOperator,
        onNearEnd: () => add(const FediverseOperatorEventMoreWanted()),
        children: [
          if (state.isLoading)
            const OperatorLoading()
          else if (state.isUnreadable)
            OperatorUnreadable(
              const OperatorFailed(OperatorProblem.failed),
              onRetry: () => add(const FediverseOperatorEventStarted()),
            )
          else ...[
            _BlockedServers(state),
            const SizedBox(height: 12),
            SectionCard(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Heading(l10n.fediverseReports),
                  ...dividedTiles([
                    if (state.reports.isEmpty)
                      ListTile(title: Text(l10n.fediverseNoReports))
                    else
                      for (final report in state.reports)
                        _Report(report, isBusy: state.isBusy),
                  ]),
                  if (state.isLoadingMore) const OperatorLoadingMore(),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class const _Heading(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

class const _BlockedServers(final FediverseOperatorState state)
    extends StatefulWidget {
  @override
  State<_BlockedServers> createState() => _BlockedServersState();
}

class _BlockedServersState() extends State<_BlockedServers> {
  final _name = TextEditingController();

  @override
  void didUpdateWidget(_BlockedServers before) {
    super.didUpdateWidget(before);
    if (widget.state.notice is FediverseNoticeBlocked &&
        before.state.notice != widget.state.notice) {
      _name.clear();
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = widget.state;
    return SectionCard(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Heading(l10n.fediverseServers),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _name,
                    autocorrect: false,
                    keyboardType: TextInputType.url,
                    maxLength: TextLimits.address,
                    buildCounter: nearLimitCounter,
                    decoration: InputDecoration(
                      labelText: l10n.fediverseServer,
                      hintText: 'mastodon.example',
                    ),
                    onSubmitted: (_) => _ask(),
                  ),
                ),
                TextButton(
                  onPressed: state.isBusy ? null : _ask,
                  child: Text(l10n.fediverseBlock),
                ),
              ],
            ),
          ),
          if (state.servers.isEmpty)
            ListTile(title: Text(l10n.fediverseNoServersBlocked))
          else
            for (final server in state.servers)
              ListTile(
                title: Text(server),
                trailing: TextButton(
                  onPressed: state.isBusy
                      ? null
                      : () => context.read<FediverseOperatorBloc>().add(
                          FediverseOperatorEventServerUnblocked(server),
                        ),
                  child: Text(l10n.fediverseUnblock),
                ),
              ),
        ],
      ),
    );
  }

  void _ask() {
    final name = _name.text.trim();
    if (name.isNotEmpty) {
      unawaited(_askToBlock(context, name));
    }
  }
}

/// Blocks the server [name] names once the operator agreed to what that
/// does.
Future<void> _askToBlock(BuildContext context, String name) async {
  final l10n = AppLocalizations.of(context);
  final bloc = context.read<FediverseOperatorBloc>();
  if (await confirmDestructiveAction(
    context,
    title: l10n.fediverseBlockTitle(name),
    message: l10n.fediverseServerBlockMessage,
    confirmLabel: l10n.fediverseBlock,
  )) {
    bloc.add(FediverseOperatorEventServerBlocked(name));
  }
}

class const _Report(final FediverseReport report, {required final bool isBusy})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  operatorHandleText(
                    HalkyonAppLocalizations.of(context),
                    report.handle,
                  ),
                  style: theme.textTheme.bodyLarge,
                ),
                Text(
                  l10n.fediverseReportFrom(
                    report.host,
                    operatorDay(context, report.receivedAt),
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  report.text.isEmpty
                      ? l10n.fediverseReportNoReason
                      : report.text,
                ),
                for (final each in report.about) _About(each),
              ],
            ),
          ),
          PopupMenuButton<_Action>(
            icon: const Icon(LucideIcons.ellipsisVertical),
            enabled: !isBusy,
            onSelected: (action) => unawaited(_act(context, action)),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _Action.settle,
                child: Text(l10n.fediverseReportSettle),
              ),
              PopupMenuItem(
                value: _Action.suspend,
                child: Text(l10n.fediverseReportSuspend),
              ),
              PopupMenuItem(
                value: _Action.block,
                child: Text(l10n.fediverseBlockNamed(report.host)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _act(BuildContext context, _Action action) async {
    final app = HalkyonAppLocalizations.of(context);
    final bloc = context.read<FediverseOperatorBloc>();
    switch (action) {
      case _Action.settle:
        bloc.add(FediverseOperatorEventSettled(report));
      case _Action.suspend:
        if (await confirmDestructiveAction(
          context,
          title: app.operatorSuspendTitle,
          message: app.operatorSuspendMessage,
          confirmLabel: app.operatorSuspend,
        )) {
          bloc.add(FediverseOperatorEventAccountSuspended(report));
        }
      case _Action.block:
        await _askToBlock(context, report.host);
    }
  }
}

class const _About(final ReportedStudyset about) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final text = [
      about.title,
      if (about.version case final version?) 'v$version',
    ].join(' · ');
    return switch (about.page) {
      null => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(text),
      ),
      final page => TextButton.icon(
        style: TextButton.styleFrom(padding: EdgeInsets.zero),
        onPressed: () => unawaited(
          launchUrl(page, mode: LaunchMode.externalApplication),
        ),
        icon: const Icon(LucideIcons.externalLink, size: 16),
        label: Text(text),
      ),
    };
  }
}

enum _Action() {
  settle,
  suspend,
  block,
}
