import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/bloc/federation_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/bloc/follow_studyset_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/widget/feed_texts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Follows the studyset published as [publicId], and says below whether that
/// went; nothing where the instance doesn't federate.
class const FollowStudysetButton({required final String publicId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final dependencies = PersonDependencies.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) =>
              FederationBloc(dependencies.federation)
                ..add(const FederationEventStarted()),
        ),
        BlocProvider(
          create: (context) => FollowStudysetCubit(dependencies.feed, publicId),
        ),
      ],
      child: const _Button(),
    );
  }
}

class const _Button() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isOffered = context.select<FederationBloc, bool>(
      (federation) => federation.state.visibility.isOffered,
    );
    if (!isOffered) {
      return const SizedBox.shrink();
    }
    final state = context.watch<FollowStudysetCubit>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          style: TextButton.styleFrom(
            padding: const EdgeInsetsDirectional.only(end: 8),
          ),
          icon: Icon(
            state.isFollowed ? LucideIcons.check : LucideIcons.rss,
            size: 18,
          ),
          label: Text(state.isFollowed ? l10n.feedFollowed : l10n.feedFollow),
          onPressed: state.isBusy || state.isFollowed
              ? null
              : () => unawaited(context.read<FollowStudysetCubit>().follow()),
        ),
        if (state.problem case final problem?)
          Text(
            problem == FeedProblem.notFound
                ? l10n.feedStudysetNotVisible
                : feedProblemText(l10n, problem),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
      ],
    );
  }
}
