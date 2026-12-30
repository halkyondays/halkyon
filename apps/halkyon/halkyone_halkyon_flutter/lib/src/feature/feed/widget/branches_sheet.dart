import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/bloc/branches_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the studysets inside [source], each with a switch for whether its
/// questions reach the person.
Future<void> showBranchesSheet(BuildContext context, FeedSource source) {
  final feed = PersonDependencies.of(context).feed;
  return showAdaptiveSheet<void>(
    context,
    builder: (context) => BlocProvider(
      create: (context) =>
          BranchesBloc(feed, source)..add(const BranchesEventStarted()),
      child: _Branches(source),
    ),
  );
}

class const _Branches(final FeedSource source) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<BranchesBloc>().state;
    void add(BranchesEvent event) => context.read<BranchesBloc>().add(event);
    return SheetScaffold(
      title: source.displayName ?? source.name,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.isLoading)
            const OperatorLoading()
          else if (state.isUnreadable)
            OperatorUnreadable(
              const OperatorFailed(OperatorProblem.failed),
              onRetry: () => add(const BranchesEventStarted()),
            )
          else ...[
            Text(
              state.branches.isEmpty
                  ? l10n.feedNoBranches
                  : l10n.feedBranchesHelp,
            ),
            const SizedBox(height: 8),
            for (final (index, branch) in state.branches.indexed)
              Padding(
                padding: EdgeInsetsDirectional.only(
                  start: 16.0 * (branch.depth.clamp(1, 6) - 1),
                ),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: CutText(branch.title, maxLines: 2),
                  value: branch.isShown,
                  // What is inside of one switched off is as well.
                  onChanged: state.isBusy || !_mayChoose(state.branches, index)
                      ? null
                      : (isShown) =>
                            add(BranchesEventChosen(branch, isShown: isShown)),
                ),
              ),
            if (state.hasFailed)
              Text(
                l10n.fediverseFailed,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ],
      ),
    );
  }

  /// Whether what the branch at [index] is inside of is shown.
  static bool _mayChoose(List<FeedBranch> branches, int index) {
    final depth = branches[index].depth;
    for (final before in branches.take(index).toList().reversed) {
      if (before.depth < depth) {
        return before.isShown;
      }
    }
    return true;
  }
}
