import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/bloc/followers_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_follower.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Opens [FollowersScreen] above the screen at [context].
Future<void> showFollowersScreen(BuildContext context) {
  final federation = PersonDependencies.of(context).federation;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => BlocProvider(
        create: (context) =>
            FollowersBloc(federation)..add(const FollowersEventStarted()),
        child: const FollowersScreen(),
      ),
    ),
  );
}

/// Who on other servers follows the person and their studysets, for the
/// person alone (ADR 0050): each removed or blocked, and those blocked
/// unblocked. Their number is shown nowhere, not even here. Of the
/// [FollowersBloc] above it.
class const FollowersScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void add(FollowersEvent event) => context.read<FollowersBloc>().add(event);
    return BlocConsumer<FollowersBloc, FollowersState>(
      listenWhen: (before, after) => !before.hasFailed && after.hasFailed,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.fediverseFailed))),
      builder: (context, state) => OperatorPage(
        title: l10n.fediverseFollowers,
        onNearEnd: () => add(const FollowersEventMoreWanted()),
        children: [
          if (state.isLoading)
            const OperatorLoading()
          else if (state.isUnreadable)
            OperatorUnreadable(
              const OperatorFailed(OperatorProblem.failed),
              onRetry: () => add(const FollowersEventStarted()),
            )
          else ...[
            if (state.blocked.isNotEmpty) ...[
              SectionCard(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Text(
                        l10n.fediverseBlocked,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    for (final blocked in state.blocked)
                      ListTile(
                        title: Text(blocked.name),
                        trailing: state.busy == blocked.id
                            ? const ButtonLoadingIndicator()
                            : TextButton(
                                onPressed: state.busy == null
                                    ? () => add(
                                        FollowersEventUnblocked(blocked),
                                      )
                                    : null,
                                child: Text(l10n.fediverseUnblock),
                              ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            SectionCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...dividedTiles([
                    if (state.followers.isEmpty)
                      ListTile(title: Text(l10n.fediverseNoFollowers))
                    else
                      for (final follower in state.followers)
                        _FollowerTile(follower, busy: state.busy),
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

class const _FollowerTile(
  final FediverseFollower follower, {

  /// Who is being changed; null for nobody.
  required final String? busy,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      title: Text(follower.displayName ?? follower.name),
      subtitle: Text(
        [
          if (follower.displayName != null) follower.name,
          l10n.fediverseFollows(
            [
              if (follower.followsPerson) l10n.fediverseFollowsYou,
              ...follower.studysets,
            ].join(', '),
          ),
        ].join('\n'),
      ),
      trailing: busy == follower.id
          ? const ButtonLoadingIndicator()
          : PopupMenuButton<_Action>(
              icon: const Icon(LucideIcons.ellipsisVertical),
              enabled: busy == null,
              onSelected: (action) => unawaited(_act(context, action)),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: _Action.remove,
                  child: Text(l10n.fediverseRemove),
                ),
                PopupMenuItem(
                  value: _Action.block,
                  child: Text(l10n.fediverseBlock),
                ),
              ],
            ),
    );
  }

  Future<void> _act(BuildContext context, _Action action) async {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<FollowersBloc>();
    switch (action) {
      case _Action.remove:
        if (await confirmDestructiveAction(
          context,
          title: l10n.fediverseRemoveTitle(follower.name),
          message: l10n.fediverseRemoveMessage,
          confirmLabel: l10n.fediverseRemove,
        )) {
          bloc.add(FollowersEventRemoved(follower));
        }
      case _Action.block:
        if (await confirmDestructiveAction(
          context,
          title: l10n.fediverseBlockTitle(follower.name),
          message: l10n.fediverseBlockMessage,
          confirmLabel: l10n.fediverseBlock,
        )) {
          bloc.add(FollowersEventBlocked(follower));
        }
    }
  }
}

enum _Action() {
  remove,
  block,
}
