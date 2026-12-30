import 'package:halkyone_halkyon_companion/sent_passage.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/companion/widget/companion_panel.dart';
import 'package:halkyone_halkyon_flutter/src/companion/widget/reading_place.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Has the person make a flashcard or a note, as [target] says, from the
/// [text] of what is at [url], written [by] somebody: the reading companion's
/// panel, with the post in the place of a page. What they make is private,
/// as everything they learn is, and tied to the post.
Future<void> showPostNotesScreen(
  BuildContext context, {
  required SentTarget target,
  required String? by,
  required String text,
  required Uri url,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (context) => _PostNotesScreen(
      SentPassage(
        id: '$url',
        target: target,
        text: text,
        address: '$url',
        title: by,
      ),
    ),
  ),
);

class const _PostNotesScreen(final SentPassage passage) extends StatefulWidget {
  @override
  State<_PostNotesScreen> createState() => _PostNotesScreenState();
}

class _PostNotesScreenState() extends State<_PostNotesScreen> {
  late final _clips = SentClips()..add(widget.passage);

  @override
  void dispose() {
    _clips.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(AppLocalizations.of(context).feedFromPost)),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
        child: ReadingPlace(clips: _clips),
      ),
    ),
  );
}
