import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/bloc/replies_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/widget/reply_tile.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [RepliesScreen] above the screen at [context].
Future<void> showRepliesScreen(BuildContext context) {
  final feed = PersonDependencies.of(context).feed;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => BlocProvider(
        create: (context) =>
            RepliesBloc(feed)..add(const RepliesEventMoreWanted()),
        child: const RepliesScreen(),
      ),
    ),
  );
}

/// Everything the person answered to posts of other servers, each to be taken
/// back. Of the [RepliesBloc] above it.
class const RepliesScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void add(RepliesEvent event) => context.read<RepliesBloc>().add(event);
    return BlocConsumer<RepliesBloc, RepliesState>(
      listenWhen: (before, after) => !before.hasFailed && after.hasFailed,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.fediverseFailed))),
      builder: (context, state) {
        final RepliesState(:replies, :hasMore, :isLoading, :hasFailed) = state;
        return OperatorPage(
          title: l10n.feedReplies,
          onNearEnd: hasMore && !isLoading && !hasFailed
              ? () => add(const RepliesEventMoreWanted())
              : null,
          children: [
            for (final reply in replies)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.feedReplyTo(reply.to)),
                      ReplyTile(
                        reply,
                        onDeleted: () => add(RepliesEventDeleted(reply)),
                      ),
                      if (reply.post case final post?)
                        TextButton.icon(
                          onPressed: () => unawaited(
                            launchUrl(
                              post,
                              mode: LaunchMode.externalApplication,
                            ),
                          ),
                          icon: const Icon(LucideIcons.externalLink, size: 18),
                          label: Text(l10n.discussionMenuOpen),
                        ),
                    ],
                  ),
                ),
              ),
            if (isLoading)
              const OperatorLoading()
            else if (hasFailed && (hasMore || replies.isEmpty))
              OperatorUnreadable(
                const OperatorFailed(OperatorProblem.failed),
                onRetry: () => add(const RepliesEventMoreWanted()),
              )
            else if (replies.isEmpty)
              Text(l10n.feedNoReplies),
          ],
        );
      },
    );
  }
}
