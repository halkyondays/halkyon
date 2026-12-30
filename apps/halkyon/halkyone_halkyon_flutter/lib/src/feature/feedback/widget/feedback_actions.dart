import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/bloc/inbox_count_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/open_license.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

// Reporting and suggesting to the author of a published studyset (ADR 0005,
// rule 6), from the places a learner meets what they report or would change:
// the card's report, the editors, a copy's menu. Writing goes into the
// person's own synced space, offline too; to an author on another instance it
// goes there at once, or it says why not and what was written stays.

/// Whether [origin] names an item of a copy: from a release, and not
/// withdrawn by its author, who can be reported to and suggested changes.
bool fromRelease(PublishedRef? origin) => origin != null && !origin.withdrawn;

/// Whether questions on what [origin] names can be asked from here, in its
/// discussions: [fromRelease], and published on the person's own instance.
bool hasDiscussions(PublishedRef? origin) =>
    fromRelease(origin) && !origin!.isElsewhere;

/// Sends [report] on the item [origin] names, of [kind], to the author of
/// the published studyset it came from; says how it went.
Future<void> sendReportToAuthor(
  BuildContext context,
  PublishedRef origin,
  FeedbackTargetKind kind,
  CardReport report,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final feedback = PersonDependencies.of(context).feedback;
  Future<void> send() async {
    if (origin.isElsewhere) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(l10n.feedbackSending)));
    }
    final problem = await _problemOf(
      () => feedback.report(
        origin,
        kind: kind,
        category: report.category,
        body: report.note,
      ),
    );
    // Not after a word that it is being sent, which may not show yet.
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        problem == null
            ? SnackBar(content: Text(l10n.feedbackReportSent))
            : SnackBar(
                content: Text(feedbackProblemText(l10n, problem)),
                duration: const Duration(seconds: 10),
                action: SnackBarAction(
                  label: l10n.feedbackRetry,
                  onPressed: send,
                ),
              ),
      );
  }

  await send();
}

/// Why [write] reached nobody on another instance; null where it went.
Future<FeedbackProblem?> _problemOf(Future<void> Function() write) async {
  try {
    await write();
    return null;
  } on FeedbackNotSent catch (error) {
    return error.problem;
  }
}

/// Why nothing reached somebody on another instance, in words.
String feedbackProblemText(AppLocalizations l10n, FeedbackProblem problem) =>
    switch (problem) {
      FeedbackProblem.failed => l10n.feedbackFailed,
      FeedbackProblem.notVisible => l10n.feedbackNotVisible,
      FeedbackProblem.notFound => l10n.feedbackNotTakenElsewhere,
      FeedbackProblem.notReached => l10n.feedbackNotReached,
      FeedbackProblem.tooLong => l10n.feedbackTooLong,
      FeedbackProblem.tooMany => l10n.feedbackTooMany,
      FeedbackProblem.tooOften => l10n.feedbackTooOften,
    };

/// Asks what a suggestion on what [origin] names changes and why, then
/// suggests it through [send] to the author of the published studyset the
/// studyset [studysetId] came from; says how it went. Says instead why it
/// can't: the studyset's licence forbids adaptations, or its author, on
/// another instance, can't be written to. Where it doesn't get there, asks
/// again with what was written.
Future<void> suggestToAuthor(
  BuildContext context, {
  required PublishedRef origin,
  required String studysetId,
  required Future<void> Function(FeedbackRepository feedback, String body) send,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final person = PersonDependencies.of(context);
  void say(String message) => messenger
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));
  final license = (await person.studysets.all())
      .where((studyset) => studyset.id == studysetId)
      .firstOrNull
      ?.content
      .license;
  if (license != null && forbidsAdaptations(license)) {
    say(l10n.suggestNoDerivatives);
    return;
  }
  // Before the person writes anything.
  var problem = await _problemOf(() => person.feedback.checkAuthor(origin));
  if (problem != null) {
    say(feedbackProblemText(l10n, problem));
    return;
  }
  String? body;
  do {
    if (!context.mounted) {
      return;
    }
    body = await showFeedbackMessageSheet(
      context,
      title: l10n.suggestToAuthor,
      intro: origin.isElsewhere
          ? l10n.suggestIntroElsewhere
          : l10n.suggestIntro,
      hint: l10n.suggestHint,
      text: body ?? '',
      problem: problem == null ? null : feedbackProblemText(l10n, problem),
    );
    if (body == null) {
      return;
    }
    if (origin.isElsewhere) {
      say(l10n.feedbackSending);
    }
    final said = body;
    problem = await _problemOf(() => send(person.feedback, said));
    messenger.clearSnackBars();
  } while (problem != null);
  say(l10n.suggestSent);
}

/// Asks why a Viewer or an agent suggests a change within a shared
/// studyset (Halkyon's ADR 0044, D44), then suggests it through [send];
/// says how it went. Whether it went.
Future<bool> suggestInSpace(
  BuildContext context, {
  required Future<void> Function(FeedbackRepository feedback, String body) send,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final feedback = PersonDependencies.of(context).feedback;
  final body = await showFeedbackMessageSheet(
    context,
    title: l10n.suggestInSpace,
    intro: l10n.suggestInSpaceIntro,
    hint: l10n.suggestHint,
  );
  if (body == null) {
    return false;
  }
  try {
    await send(feedback, body);
  } on Object catch (error) {
    log('Suggesting failed', name: 'Feedback', error: error);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.feedbackFailed)));
    return false;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.suggestSent)));
  return true;
}

/// Above what a Viewer opens in a shared studyset (Halkyon's ADR 0044,
/// D35, D44): that it is theirs to view and study, with Suggest a change;
/// while [suggesting], that nothing changes until it is taken in, with
/// Cancel and Send suggestion; for something [isNew], that it joins the
/// studyset once taken in.
class const SuggestBar({
  required final bool suggesting,
  required final VoidCallback onStart,
  required final VoidCallback onCancel,
  required final VoidCallback onSend,
  final bool isNew = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (!suggesting) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ViewOnlyNote(),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              icon: const Icon(LucideIcons.pencilLine, size: 18),
              label: Text(l10n.suggestInSpace),
              onPressed: onStart,
            ),
          ),
          const SizedBox(height: 12),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isNew ? l10n.suggestingNew : l10n.suggestingNote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                icon: const Icon(LucideIcons.send, size: 18),
                label: Text(l10n.suggestSend),
                onPressed: onSend,
              ),
              TextButton(
                onPressed: onCancel,
                child: Text(
                  MaterialLocalizations.of(context).cancelButtonLabel,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Asks for a message: [title] on top, [intro] above the field, [hint] in
/// it, or [text] written before, with the [problem] it met; completes with what was written (perhaps empty), or null when the
/// person closes the sheet.
Future<String?> showFeedbackMessageSheet(
  BuildContext context, {
  required String title,
  required String hint,
  String? intro,
  String text = '',
  String? problem,
}) => showAdaptiveSheet<String>(
  context,
  builder: (context) => _MessageSheet(
    title: title,
    intro: intro,
    hint: hint,
    text: text,
    problem: problem,
  ),
);

class const _MessageSheet({
  required final String title,
  required final String? intro,
  required final String hint,
  required final String text,
  required final String? problem,
}) extends StatefulWidget {
  @override
  State<_MessageSheet> createState() => _MessageSheetState();
}

class _MessageSheetState() extends State<_MessageSheet> {
  late final _text = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SheetScaffold(
      title: widget.title,
      footer: FilledButton.icon(
        icon: const Icon(LucideIcons.send, size: 18),
        label: Text(l10n.feedbackSend),
        onPressed: () => Navigator.of(context).pop(_text.text.trim()),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.intro case final intro?) ...[
            Text(
              intro,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            maxLength: TextLimits.message,
            buildCounter: nearLimitCounter,
            controller: _text,
            minLines: 3,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              hintText: widget.hint,
              errorText: widget.problem,
              errorMaxLines: 4,
            ),
          ),
        ],
      ),
    );
  }
}

/// Counts the inbox anew, where the Profile tab's badge shows it.
void refreshInboxCount(BuildContext context) =>
    context.read<InboxCountBloc?>()?.add(const InboxCountEventRefreshed());
