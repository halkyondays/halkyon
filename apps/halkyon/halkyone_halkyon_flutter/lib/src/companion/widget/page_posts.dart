import 'dart:async';
import 'dart:developer';

import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/widget/thread_screen.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The posts of those the person follows that are about the page at
/// [address] (ADR 0050), each opening with what was replied to it, to answer
/// there; nothing for none, but a line saying so where the person asked
/// ([isAsked]).
class const PagePosts({
  required final String address,
  required final bool isAsked,
  super.key,
}) extends StatefulWidget {
  @override
  State<PagePosts> createState() => _PagePostsState();
}

class _PagePostsState() extends State<PagePosts> {
  /// The most shown beside a page; the rest are in what they follow.
  static const _most = 3;

  late final _posts = _read();

  Future<List<FeedLink>> _read() async {
    final feed = PersonDependencies.of(context).feed;
    try {
      return await feed.postsAbout(widget.address);
    } on Object catch (error, st) {
      // Offline, or an instance or account without any of this: writing
      // cards and notes goes on.
      log(
        'The posts about a page can’t be read',
        name: 'Companion',
        error: error,
        stackTrace: st,
      );
      return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return FutureBuilder(
      future: _posts,
      builder: (context, snapshot) {
        final posts = snapshot.data;
        if (posts == null || (posts.isEmpty && !widget.isAsked)) {
          return const SizedBox.shrink();
        }
        if (posts.isEmpty) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              l10n.companionNoPosts,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }
        return Column(
          children: [
            for (final post in posts.take(_most))
              ListTile(
                dense: true,
                leading: const Icon(LucideIcons.messagesSquare),
                title: Text(
                  l10n.companionPostBy(post.by.name),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(LucideIcons.chevronRight),
                onTap: () => unawaited(showThreadScreen(context, post.id)),
              ),
          ],
        );
      },
    );
  }
}
