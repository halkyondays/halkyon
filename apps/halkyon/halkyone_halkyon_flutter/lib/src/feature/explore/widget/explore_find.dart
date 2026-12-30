import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/bloc/explore_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/widget/explore_summary_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Tells what each request of the [ExploreBloc] above came to: what was
/// sought opens its summary, the rest is said below.
class const ExploreOutcomes({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocListener<ExploreBloc, ExploreState>(
    listenWhen: (before, now) => now.outcome != null,
    listener: (context, state) {
      final l10n = AppLocalizations.of(context);
      final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
      void say(String text) =>
          messenger.showSnackBar(SnackBar(content: Text(text)));
      switch (state.outcome) {
        case ExploreFound(:final studyset):
          unawaited(showExploreSummary(context, studyset));
        case ExploreAdding(:final title):
          say(l10n.exploreAdding(title));
        case ExploreAdded(:final studysetId):
          messenger.showSnackBar(
            SnackBar(
              content: Text(l10n.exploreAdded),
              action: SnackBarAction(
                label: l10n.exploreOpen,
                onPressed: () => context.go(RoutePaths.studyset(studysetId)),
              ),
            ),
          );
        case ExploreRefused(:final problem):
          say(findProblemText(l10n, problem));
        case ExploreNeedsNewerApp():
          say(l10n.exploreNeedsNewerApp);
        case ExploreNotReached():
          say(l10n.exploreFailed);
        case ExploreNotGivenOut():
          say(l10n.exploreNotGivenOut);
        case ExploreNotWritten():
          say(l10n.exploreNotWritten);
        case null:
          break;
      }
    },
    child: child,
  );
}

/// Why a studyset can't be had, in words.
String findProblemText(AppLocalizations l10n, FindProblem problem) =>
    switch (problem) {
      FindProblem.notOffered => l10n.exploreFindNotOffered,
      FindProblem.notFound => l10n.exploreFindNotFound,
      FindProblem.notReached => l10n.exploreFindNotReached,
      FindProblem.changed => l10n.exploreFindChanged,
      FindProblem.notTaken => l10n.exploreFindNotTaken,
      FindProblem.tooOften => l10n.exploreFindTooOften,
    };

/// Asks for a studyset's address and has the [ExploreBloc] above look for
/// it, on the person's instance or another.
class const ExploreFindButton({super.key}) extends StatelessWidget {
  Future<void> _find(BuildContext context) async {
    final bloc = context.read<ExploreBloc>();
    final address = await showAdaptiveSheet<String>(
      context,
      builder: (context) => const _FindSheet(),
    );
    if (address != null) {
      bloc.add(ExploreEventSought(address: address));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSeeking = context.select<ExploreBloc, bool>(
      (bloc) => bloc.state.isSeeking,
    );
    return IconButton(
      tooltip: AppLocalizations.of(context).exploreFind,
      icon: isSeeking
          ? const ButtonLoadingIndicator()
          : const Icon(LucideIcons.link),
      onPressed: isSeeking ? null : () => unawaited(_find(context)),
    );
  }
}

class const _FindSheet() extends StatefulWidget {
  @override
  State<_FindSheet> createState() => _FindSheetState();
}

class _FindSheetState() extends State<_FindSheet> {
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
      title: l10n.exploreFind,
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
          labelText: l10n.exploreFindAddress,
          helperText: l10n.exploreFindHelp,
          helperMaxLines: 5,
        ),
      ),
      footer: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: FilledButton(
          onPressed: _address.text.trim().isEmpty ? null : _done,
          child: Text(l10n.exploreFindDone),
        ),
      ),
    );
  }
}
