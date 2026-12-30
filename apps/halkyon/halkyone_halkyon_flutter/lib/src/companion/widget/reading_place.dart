import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/companion/widget/companion_panel.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Where flashcards and notes are written beside what is read: the studyset
/// the person reads for on top, then the panel taking what is sent
/// ([CompanionPanel]); until one is chosen, or while it is changed from its
/// card, their studysets with their topics to choose it from, narrowed by a
/// search. Archived and locked studysets aren't offered, nor anything inside
/// them.
class const ReadingPlace({
  required final SentClips clips,

  /// Whether the posts about a page show beside it.
  final bool showsPosts = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<ReadingPlace> createState() => _ReadingPlaceState();
}

class _ReadingPlaceState() extends State<ReadingPlace> {
  late final _search = TextEditingController()
    ..addListener(() => setState(() {}));
  late final _studysets = PersonDependencies.of(
    context,
  ).studysets.watchAll();

  /// Whether the studysets show to choose another from.
  var _changing = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _choose(String id) async {
    await PersonDependencies.of(context).chosenStudyset.choose(id);
    if (mounted) {
      setState(() => _changing = false);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _studysets,
    builder: (context, snapshot) {
      final all = snapshot.data;
      if (all == null) {
        return const Center(child: AppLoadingIndicator());
      }
      final rows = _rowsOf(all);
      final chosen = PersonDependencies.of(context).chosenStudyset.id;
      final chosenRow = rows
          .where((row) => row.studyset.id == chosen)
          .firstOrNull;
      if (chosenRow != null && !_changing) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: _ChosenCard(
                row: chosenRow,
                onTap: () => setState(() => _changing = true),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: CompanionPanel(
                key: ValueKey(chosenRow.studyset.id),
                studysetId: chosenRow.studyset.id,
                clips: widget.clips,
                showsPosts: widget.showsPosts,
              ),
            ),
          ],
        );
      }
      return _StudysetChoice(
        rows: rows,
        chosen: chosen,
        search: _search,
        onChosen: _choose,
      );
    },
  );
}

/// A studyset offered, with how deep it sits and the titles above it.
class const _Row(
  final Studyset studyset,
  final int depth,
  final List<String> above,
) {
  String get title => studyset.content.title;

  /// Its title after those above it: `Japanese › JLPT N3`.
  String get path => [...above, title].join(' › ');
}

/// Every studyset offered, in the library's tree order.
List<_Row> _rowsOf(List<Studyset> all) {
  final rows = <_Row>[];
  void add(Studyset studyset, int depth, List<String> above) {
    if (studyset.isArchived || studyset.isLocked) {
      return;
    }
    final row = _Row(studyset, depth, above);
    rows.add(row);
    for (final child in childrenOf(studyset.id, all)) {
      add(child, depth + 1, [...above, row.title]);
    }
  }

  for (final studyset in topLevel(all)) {
    add(studyset, 0, const []);
  }
  return rows;
}

class const _StudysetChoice({
  required final List<_Row> rows,
  required final String? chosen,
  required final TextEditingController search,
  required final ValueChanged<String> onChosen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final chosenRow = rows
        .where((row) => row.studyset.id == chosen)
        .firstOrNull;
    final query = search.text.trim().toLowerCase();
    final shown = query.isEmpty
        ? rows
        : rows.where((row) => row.title.toLowerCase().contains(query)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: switch (chosenRow) {
            final row? => _ChosenCard(row: row),
            null => Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                l10n.companionChooseStudyset,
                style: theme.textTheme.bodyLarge,
              ),
            ),
          },
        ),
        const Divider(height: 1),
        if (rows.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: ListSearchBar(
              controller: search,
              hintText: l10n.companionSearch,
            ),
          ),
        Expanded(
          child: rows.isEmpty || shown.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    rows.isEmpty
                        ? l10n.companionNoStudysets
                        : l10n.companionNoMatches,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, index) {
                    final row = shown[index];
                    final selected = row.studyset.id == chosen;
                    return ListTile(
                      // Indented by depth in the tree, flat while searching,
                      // where the titles above say where it sits.
                      contentPadding: EdgeInsetsDirectional.only(
                        start: 16.0 + (query.isEmpty ? row.depth * 16 : 0),
                        end: 16,
                      ),
                      selected: selected,
                      title: Text(
                        row.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: query.isNotEmpty && row.above.isNotEmpty
                          ? Text(
                              row.above.join(' › '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            )
                          : null,
                      trailing: selected ? const Icon(LucideIcons.check) : null,
                      onTap: () => onChosen(row.studyset.id),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// The studyset read for, with where it sits; a tap, where given, changes
/// it.
class const _ChosenCard({required final _Row row, final VoidCallback? onTap})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Card.filled(
    key: const ValueKey('chosen-studyset'),
    margin: EdgeInsets.zero,
    child: ListTile(
      leading: const Icon(LucideIcons.bookOpen),
      title: Text(row.path, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: onTap == null
          ? null
          : Tooltip(
              message: AppLocalizations.of(context).companionChangeStudyset,
              child: const Icon(LucideIcons.chevronsUpDown),
            ),
      onTap: onTap,
    ),
  );
}
