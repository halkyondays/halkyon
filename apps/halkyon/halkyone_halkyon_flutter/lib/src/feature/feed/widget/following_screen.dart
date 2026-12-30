import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/bloc/following_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/widget/branches_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/widget/feed_texts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/widget/replies_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Opens [FollowingScreen] above the screen at [context].
Future<void> showFollowingScreen(BuildContext context) {
  final feed = PersonDependencies.of(context).feed;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => BlocProvider(
        create: (context) =>
            FollowingBloc(feed)..add(const FollowingEventStarted()),
        child: const FollowingScreen(),
      ),
    ),
  );
}

/// Whom and what the person follows, for the person alone: more by their
/// address, each unfollowed, and of a studyset the ones inside it switched
/// off. Of the [FollowingBloc] above it.
class const FollowingScreen({super.key}) extends StatelessWidget {
  Future<void> _follow(BuildContext context) async {
    final bloc = context.read<FollowingBloc>();
    final address = await showAdaptiveSheet<String>(
      context,
      builder: (context) => const _FollowSheet(),
    );
    if (address != null) {
      bloc.add(FollowingEventFollowed(address));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<FollowingBloc, FollowingState>(
      listenWhen: (before, after) =>
          before.problem == null && after.problem != null,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(feedProblemText(l10n, state.problem!))),
        ),
      builder: (context, state) => OperatorPage(
        title: l10n.feedManage,
        children: [
          if (state.isLoading)
            const OperatorLoading()
          else if (state.isUnreadable)
            OperatorUnreadable(
              const OperatorFailed(OperatorProblem.failed),
              onRetry: () => context.read<FollowingBloc>().add(
                const FollowingEventStarted(),
              ),
            )
          else ...[
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.icon(
                onPressed: state.isBusy
                    ? null
                    : () => unawaited(_follow(context)),
                icon: state.isBusy
                    ? const ButtonLoadingIndicator()
                    : const Icon(LucideIcons.plus),
                label: Text(l10n.feedFollow),
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: dividedTiles([
                  if (state.sources.isEmpty)
                    ListTile(title: Text(l10n.feedNobody))
                  else
                    for (final source in state.sources)
                      _SourceTile(source, isBusy: state.isBusy),
                ]).toList(),
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(LucideIcons.reply),
                title: Text(l10n.feedReplies),
                trailing: const Icon(LucideIcons.chevronRight),
                onTap: () => unawaited(showRepliesScreen(context)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class const _SourceTile(final FeedSource source, {required final bool isBusy})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      leading: Icon(switch (source.kind) {
        FeedSourceKind.person => LucideIcons.user,
        FeedSourceKind.studyset => LucideIcons.bookOpen,
        FeedSourceKind.group => LucideIcons.users,
      }),
      title: CutText(source.displayName ?? source.name, maxLines: 2),
      subtitle: Text(
        [
          if (source.displayName != null) source.name,
          if (!source.isAccepted) l10n.feedWaiting,
        ].join('\n'),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: source.notifies ? l10n.feedNotifying : l10n.feedNotify,
            isSelected: source.notifies,
            icon: const Icon(LucideIcons.bell),
            selectedIcon: Icon(
              LucideIcons.bellRing,
              color: Theme.of(context).colorScheme.primary,
            ),
            onPressed: isBusy ? null : () => _notify(context),
          ),
          PopupMenuButton<_Action>(
            icon: const Icon(LucideIcons.ellipsisVertical),
            enabled: !isBusy,
            onSelected: (action) => switch (action) {
              _Action.branches => unawaited(showBranchesSheet(context, source)),
              _Action.unfollow => context.read<FollowingBloc>().add(
                FollowingEventUnfollowed(source),
              ),
            },
            itemBuilder: (context) => [
              if (source.kind == FeedSourceKind.studyset)
                PopupMenuItem(
                  value: _Action.branches,
                  child: Text(l10n.feedBranches),
                ),
              PopupMenuItem(
                value: _Action.unfollow,
                child: Text(l10n.feedUnfollow),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Switches the bell; says where nothing would come of it on this device.
  void _notify(BuildContext context) {
    final isOn = !source.notifies;
    context.read<FollowingBloc>().add(
      FollowingEventNotified(source, isOn: isOn),
    );
    final news = Dependencies.of(context).news;
    if (isOn && news != null && !news.isOn) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.feedNotifyOff),
            action: SnackBarAction(
              label: l10n.feedNotifySwitchOn,
              onPressed: () => unawaited(news.switchTo(isOn: true)),
            ),
          ),
        );
    }
  }
}

enum _Action() {
  branches,
  unfollow,
}

/// Asks for the address of whom to follow.
class const _FollowSheet() extends StatefulWidget {
  @override
  State<_FollowSheet> createState() => _FollowSheetState();
}

class _FollowSheetState() extends State<_FollowSheet> {
  final _address = TextEditingController();

  @override
  void initState() {
    super.initState();
    _address.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  void _done() {
    final address = _address.text.trim();
    if (address.isNotEmpty) {
      Navigator.of(context).pop(address);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetScaffold(
      title: l10n.feedFollow,
      body: TextField(
        controller: _address,
        autofocus: true,
        autocorrect: false,
        keyboardType: TextInputType.url,
        maxLength: TextLimits.address,
        buildCounter: nearLimitCounter,
        onSubmitted: (_) => _done(),
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          labelText: l10n.feedAddress,
          helperText: l10n.feedAddressHelp,
          helperMaxLines: 5,
        ),
      ),
      footer: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: FilledButton(
          onPressed: _address.text.trim().isEmpty ? null : _done,
          child: Text(l10n.feedFollow),
        ),
      ),
    );
  }
}
