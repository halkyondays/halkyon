import 'dart:async';

import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/discussion_texts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What the person answered, with a button that takes it back once they
/// confirm that ([onDeleted]).
class const ReplyTile(
  final FeedReply reply, {
  required final VoidCallback onDeleted,
  super.key,
}) extends StatelessWidget {
  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    if (await confirmDestructiveAction(
      context,
      title: l10n.feedReplyDeleteTitle,
      message: l10n.feedReplyDeleteMessage,
      confirmLabel: l10n.feedReplyDelete,
    )) {
      onDeleted();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.feedReplyYours(discussionDate(context, reply.writtenAt)),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(reply.text),
            ],
          ),
        ),
        IconButton(
          tooltip: l10n.feedReplyDelete,
          icon: const Icon(LucideIcons.trash2, size: 18),
          onPressed: () => unawaited(_delete(context)),
        ),
      ],
    );
  }
}
