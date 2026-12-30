import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/discussion_texts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/bloc/explore_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/widget/explore_find.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/bloc/feed_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/widget/following_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/widget/reply_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/widget/reply_tile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/widget/thread_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// What those the person follows posted, here and on other servers, the
/// latest first (ADR 0050): questions about studysets, releases, and posts
/// of others, which open where they are.
class const FeedScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (context) =>
            FeedBloc(PersonDependencies.of(context).feed)
              ..add(const FeedEventStarted()),
      ),
      // Adds the studysets released.
      BlocProvider(
        create: (context) =>
            ExploreBloc(PersonDependencies.of(context).explore),
      ),
    ],
    child: const _Feed(),
  );
}

class const _Feed() extends StatelessWidget {
  Future<void> _manage(BuildContext context) async {
    final bloc = context.read<FeedBloc>();
    await showFollowingScreen(context);
    // Whom they follow may be others now.
    bloc.add(const FeedEventStarted());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void add(FeedEvent event) => context.read<FeedBloc>().add(event);
    return BlocConsumer<FeedBloc, FeedState>(
      listenWhen: (before, after) => !before.hasFailed && after.hasFailed,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.fediverseFailed))),
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          title: Text(l10n.feedTitle),
          actions: [
            IconButton(
              tooltip: l10n.feedRefresh,
              icon: const Icon(LucideIcons.refreshCw),
              onPressed: () => add(const FeedEventStarted()),
            ),
            IconButton(
              tooltip: l10n.feedManage,
              icon: const Icon(LucideIcons.userPlus),
              onPressed: () => unawaited(_manage(context)),
            ),
          ],
        ),
        body: ExploreOutcomes(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: readableContentMaxWidth,
              ),
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                itemCount: state.items.length + 1,
                itemBuilder: (context, index) => index < state.items.length
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _Item(state.items[index]),
                      )
                    : _end(l10n, state, add),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// What is after the last post.
  Widget _end(
    AppLocalizations l10n,
    FeedState state,
    void Function(FeedEvent event) add,
  ) => state.isLoading
      ? const OperatorLoading()
      : state.isUnreadable
      ? OperatorUnreadable(
          const OperatorFailed(OperatorProblem.failed),
          onRetry: () => add(const FeedEventStarted()),
        )
      : state.next != null
      ? Center(
          child: OutlinedButton(
            onPressed: state.isLoadingMore
                ? null
                : () => add(const FeedEventMoreWanted()),
            child: Text(l10n.discussionsMore),
          ),
        )
      : state.items.isEmpty
      ? EmptyListMessage(
          icon: LucideIcons.rss,
          title: l10n.feedEmpty,
          hint: l10n.feedEmptyHint,
        )
      : const SizedBox.shrink();
}

class const _Item(final FeedItem item) extends StatelessWidget {
  /// The studyset it is about, for the person to add; null for none.
  ExploreEventSought? get _sought => switch (item) {
    FeedItem(kind: FeedItemKind.release, :final publicId?) =>
      ExploreEventSought(publicId: publicId),
    FeedItem(:final studysetAddress?) => ExploreEventSought(
      address: studysetAddress,
    ),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final version = item.version;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: CutText(
                  [
                    l10n.discussionsBy(
                      item.by?.name ?? l10n.discussionsSomeone,
                      discussionDate(context, item.writtenAt),
                    ),
                    if (item.kind == FeedItemKind.question) item.studysetTitle,
                    if (version != null) l10n.feedRelease(version),
                  ].join(' · '),
                  maxLines: 3,
                  style: muted,
                ),
              ),
              PostMenu(
                by: item.by,
                content: item.content,
                url: item.kind == FeedItemKind.release ? null : item.url,
                onBlocked: item.kind == FeedItemKind.post
                    ? () => _block(context)
                    : null,
              ),
            ],
          ),
          if (item.through.isNotEmpty)
            CutText(
              l10n.feedThrough(item.through.join(', ')),
              maxLines: 2,
              style: muted,
            ),
          if (item.title.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(item.title, style: theme.textTheme.titleMedium),
          ],
          if (item.content case final content?) ...[
            const SizedBox(height: 8),
            HalkyonContentView(content: content),
          ],
          for (final reply in item.replies)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 16, top: 8),
              child: ReplyTile(
                reply,
                onDeleted: () => context.read<FeedBloc>().add(
                  FeedEventReplyDeleted(item, reply),
                ),
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              if (_sought case final sought?)
                TextButton.icon(
                  // One at a time: another instance may take a while.
                  onPressed: context.watch<ExploreBloc>().state.isSeeking
                      ? null
                      : () => context.read<ExploreBloc>().add(sought),
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: Text(l10n.exploreAdd),
                ),
              if (item.kind == FeedItemKind.post)
                TextButton.icon(
                  onPressed: () => unawaited(_reply(context)),
                  icon: const Icon(LucideIcons.reply, size: 18),
                  label: Text(l10n.feedReply),
                ),
              if (item.kind == FeedItemKind.post)
                TextButton.icon(
                  onPressed: () => unawaited(_openThread(context)),
                  icon: const Icon(LucideIcons.messagesSquare, size: 18),
                  label: Text(l10n.feedThread),
                ),
              if (item.link case final link?)
                TextButton.icon(
                  onPressed: () => unawaited(_open(link)),
                  icon: const Icon(LucideIcons.newspaper, size: 18),
                  label: Text(l10n.feedOpenLink(link.host)),
                ),
              if ((item.publicId, item.questionId) case (
                final publicId?,
                final questionId?,
              ))
                TextButton.icon(
                  onPressed: () => unawaited(
                    context.push(RoutePaths.discussion(publicId, questionId)),
                  ),
                  icon: const Icon(LucideIcons.messagesSquare, size: 18),
                  label: Text(l10n.feedOpenQuestion),
                )
              else if (item.url case final url?)
                TextButton.icon(
                  onPressed: () => unawaited(_open(url)),
                  icon: const Icon(LucideIcons.externalLink, size: 18),
                  label: Text(
                    item.kind == FeedItemKind.release
                        ? l10n.feedOpenPage
                        : l10n.discussionMenuOpen,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _block(BuildContext context) async {
    final name = item.by!.name;
    final bloc = context.read<FeedBloc>();
    final l10n = AppLocalizations.of(context);
    if (await confirmDestructiveAction(
      context,
      title: l10n.fediverseBlockTitle(name),
      message: l10n.feedBlockMessage,
      confirmLabel: l10n.fediverseBlock,
    )) {
      bloc.add(FeedEventBlocked(item));
    }
  }

  Future<void> _reply(BuildContext context) async {
    final bloc = context.read<FeedBloc>();
    final reply = await showReplySheet(context, item);
    if (reply != null) {
      bloc.add(FeedEventReplied(item, reply));
    }
  }

  Future<void> _openThread(BuildContext context) async {
    final bloc = context.read<FeedBloc>();
    final read = await showThreadScreen(context, item.id);
    if (read != null) {
      bloc.add(FeedEventThreadRead(read));
    }
  }

  static Future<void> _open(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);
}
