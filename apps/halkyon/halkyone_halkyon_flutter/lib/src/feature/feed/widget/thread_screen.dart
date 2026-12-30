import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_companion/sent_passage.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/discussion_texts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/bloc/thread_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/widget/post_notes_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/widget/reply_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/widget/reply_tile.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the post [id] of another server with what was replied to it (ADR
/// 0050), in the app and in the companion's sidebar; returns it as it was
/// read last, null where it wasn't.
Future<FeedThread?> showThreadScreen(BuildContext context, int id) async {
  final bloc = ThreadBloc(PersonDependencies.of(context).feed, id)
    ..add(const ThreadEventStarted());
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) =>
          BlocProvider.value(value: bloc, child: const _ThreadScreen()),
    ),
  );
  final read = bloc.state.thread;
  unawaited(bloc.close());
  return read;
}

class const _ThreadScreen() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void read() => context.read<ThreadBloc>().add(const ThreadEventStarted());
    return BlocConsumer<ThreadBloc, ThreadState>(
      listenWhen: (before, after) =>
          !before.hasFailed && after.hasFailed && after.thread != null,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.fediverseFailed))),
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          title: Text(l10n.feedThread),
          actions: [
            IconButton(
              tooltip: l10n.feedRefresh,
              icon: const Icon(LucideIcons.refreshCw),
              onPressed: state.isLoading ? null : read,
            ),
          ],
        ),
        body: switch (state.thread) {
          null when state.isLoading => const OperatorLoading(),
          null => OperatorUnreadable(
            const OperatorFailed(OperatorProblem.failed),
            onRetry: read,
          ),
          final thread => Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: readableContentMaxWidth,
              ),
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                itemCount: thread.comments.length + 2,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: switch (index) {
                    0 => _Post(thread.post),
                    _ when index <= thread.comments.length => _Comment(
                      thread.post,
                      thread.comments[index - 1],
                    ),
                    _ => _End(isEmpty: thread.comments.isEmpty),
                  },
                ),
              ),
            ),
          ),
        },
      ),
    );
  }
}

/// What is after the last reply: that there may be more where the post is,
/// as not every server says what is replied to its posts.
class const _End({required final bool isEmpty}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Text(
      isEmpty ? l10n.feedNoComments : l10n.feedMoreComments,
      textAlign: TextAlign.center,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

Future<void> _answer(
  BuildContext context,
  FeedItem post, {
  FeedComment? comment,
}) async {
  final bloc = context.read<ThreadBloc>();
  if (await showReplySheet(context, post, comment: comment) != null) {
    bloc.add(const ThreadEventStarted());
  }
}

class const _Post(final FeedItem post) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SectionCard(
      child: _Said(
        by: post.by,
        writtenAt: post.writtenAt,
        title: post.title,
        content: post.content,
        url: post.url,
        actions: [
          TextButton.icon(
            onPressed: () => unawaited(_answer(context, post)),
            icon: const Icon(LucideIcons.reply, size: 18),
            label: Text(l10n.feedReply),
          ),
          if (post.link case final link?)
            _OpenButton(
              link,
              icon: LucideIcons.newspaper,
              label: l10n.feedOpenLink(link.host),
            ),
          if (post.url case final url?)
            _OpenButton(
              url,
              icon: LucideIcons.externalLink,
              label: l10n.discussionMenuOpen,
            ),
        ],
      ),
    );
  }
}

class const _Comment(final FeedItem post, final FeedComment comment)
    extends StatelessWidget {
  Future<void> _block(BuildContext context) async {
    final bloc = context.read<ThreadBloc>();
    final l10n = AppLocalizations.of(context);
    if (await confirmDestructiveAction(
      context,
      title: l10n.fediverseBlockTitle(comment.by.name),
      message: l10n.feedBlockMessage,
      confirmLabel: l10n.fediverseBlock,
    )) {
      bloc.add(ThreadEventCommenterBlocked(comment));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 16),
      child: SectionCard(
        child: switch (comment.mine) {
          final mine? => ReplyTile(
            mine,
            onDeleted: () =>
                context.read<ThreadBloc>().add(ThreadEventReplyDeleted(mine)),
          ),
          null => _Said(
            by: comment.by,
            to: comment.to,
            writtenAt: comment.writtenAt,
            content: comment.content,
            url: comment.url,
            onBlocked: comment.id == null ? null : () => _block(context),
            actions: [
              if (comment.id != null)
                TextButton.icon(
                  onPressed: () =>
                      unawaited(_answer(context, post, comment: comment)),
                  icon: const Icon(LucideIcons.reply, size: 18),
                  label: Text(l10n.feedReply),
                ),
              if (comment.url case final url?)
                _OpenButton(
                  url,
                  icon: LucideIcons.externalLink,
                  label: l10n.discussionMenuOpen,
                ),
            ],
          ),
        },
      ),
    );
  }
}

/// What somebody wrote, with what can be done about it.
class const _Said({
  required final PublicPerson? by,
  required final DateTime writtenAt,
  required final RichContent? content,
  required final Uri? url,
  required final List<Widget> actions,
  final String to = '',
  final String title = '',

  /// Blocks who wrote it; null where that isn't offered here.
  final Future<void> Function()? onBlocked,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final name = by?.name ?? l10n.discussionsSomeone;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CutText(
                [
                  l10n.discussionsBy(name, discussionDate(context, writtenAt)),
                  if (to.isNotEmpty) l10n.feedReplyTo(to),
                ].join(' · '),
                maxLines: 3,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            PostMenu(
              by: by,
              content: content,
              url: url,
              onBlocked: onBlocked,
            ),
          ],
        ),
        if (title.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(title, style: theme.textTheme.titleMedium),
        ],
        if (content case final content?) ...[
          const SizedBox(height: 8),
          HalkyonContentView(content: content),
        ],
        if (actions.isNotEmpty) Wrap(spacing: 8, children: actions),
      ],
    );
  }
}

class const _OpenButton(
  final Uri url, {
  required final IconData icon,
  required final String label,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => unawaited(
      launchUrl(url, mode: LaunchMode.externalApplication),
    ),
    icon: Icon(icon, size: 18),
    label: Text(label),
  );
}

/// What a post's ⋮ offers: a flashcard or a note of one's own from it, and
/// blocking who wrote it; nothing where none of that can be done.
class const PostMenu({
  required final PublicPerson? by,
  required final RichContent? content,
  required final Uri? url,

  /// Blocks who wrote it; null where that isn't offered.
  required final Future<void> Function()? onBlocked,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final writer = by;
    final said = content;
    final at = url;
    final notes = said != null && at != null
        ? {
            SentTarget.question: l10n.feedMakeCard,
            SentTarget.note: l10n.feedMakeNote,
          }
        : const <SentTarget, String>{};
    if (notes.isEmpty && onBlocked == null) {
      return const SizedBox.shrink();
    }
    return PopupMenuButton<void>(
      icon: const Icon(LucideIcons.ellipsisVertical),
      itemBuilder: (menuContext) => [
        for (final MapEntry(key: target, value: label) in notes.entries)
          PopupMenuItem(
            // The menu's own context is gone by then.
            onTap: () => unawaited(
              showPostNotesScreen(
                context,
                target: target,
                by: writer?.name,
                text: said!.plainText,
                url: at!,
              ),
            ),
            child: Text(label),
          ),
        if ((onBlocked, writer) case (final block?, final writer?))
          PopupMenuItem(
            onTap: () => unawaited(block()),
            child: Text(l10n.fediverseBlockNamed(writer.name)),
          ),
      ],
    );
  }
}
