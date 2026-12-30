import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/discussion_inbox.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/inbox_section.dart';
import 'package:material_ui/material_ui.dart';

/// The Profile tab's inbox over the tabs, where a notification leads, with
/// the report or suggestion [threadId] opened at once.
class const InboxScreen({final String? threadId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => OperatorPage(
    title: AppLocalizations.of(context).inboxTitle,
    children: [
      InboxSection(
        shared: const SharedWithYou(),
        discussions: const DiscussionInbox(),
        titled: false,
        threadId: threadId,
      ),
    ],
  );
}
