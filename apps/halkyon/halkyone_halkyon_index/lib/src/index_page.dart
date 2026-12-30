import 'dart:convert';

import 'package:halkyone_halkyon_index/src/studyset_search.dart';

// The index on the web, `/`: a search, and what it is. No JavaScript, no
// cookies, nothing fetched.

const _escape = HtmlEscape(HtmlEscapeMode.attribute);

/// The page of what [query], typed as [typed], found, in the first of English
/// and German [acceptLanguage] names (English otherwise). [key] is
/// what others trust the index by.
String indexPage({
  required String typed,
  required StudysetQuery query,
  required SearchPage found,
  required String key,
  String? acceptLanguage,
}) {
  final german = prefersGerman(acceptLanguage);
  final page = StringBuffer()
    ..writeln('<!doctype html>')
    ..writeln('<html lang="${german ? 'de' : 'en'}">')
    ..writeln('<head>')
    ..writeln('<meta charset="utf-8">')
    ..writeln(
      '<meta name="viewport" content="width=device-width, initial-scale=1">',
    )
    // As studysets' own pages: whoever comes here finds them, search engines
    // don't list them.
    ..writeln('<meta name="robots" content="noindex">')
    ..writeln('<title>${german ? 'Lernsets finden' : 'Find studysets'}</title>')
    ..writeln('<style>$_style</style>')
    ..writeln('</head>')
    ..writeln('<body>')
    ..writeln('<main>')
    ..writeln('<h1>${german ? 'Lernsets finden' : 'Find studysets'}</h1>')
    ..writeln(
      '<p class="muted">'
      '${german ? 'Veröffentlicht auf Halkyon-Instanzen.' : 'Published on Halkyon instances.'}'
      '</p>',
    )
    ..writeln('<form action="/" role="search">')
    ..writeln(
      '<input type="search" name="q" maxlength="$maxSearchLength" '
      'value="${_escape.convert(typed)}" '
      'aria-label="${german ? 'Titel oder Name' : 'Title or author'}" '
      'placeholder="${german ? 'Titel oder Name' : 'Title or author'}">',
    )
    ..writeln('<button>${german ? 'Suchen' : 'Search'}</button>')
    ..writeln('</form>')
    ..writeln('<p class="muted">${_total(found.total, german: german)}</p>');
  if (found.studysets.isNotEmpty) {
    page.writeln('<ul>');
    for (final studyset in found.studysets) {
      page.writeln(_item(studyset, german: german));
    }
    page.writeln('</ul>');
  }
  final next = query.offset + searchPageSize;
  String link(int offset, String text, String rel) {
    final uri = Uri(
      path: '/',
      queryParameters: {
        if (typed.isNotEmpty) 'q': typed,
        if (offset > 0) 'offset': '$offset',
      },
    );
    return '<a rel="$rel" href="${_escape.convert('$uri')}">$text</a>';
  }

  page.writeln(
    '<p>${[
      if (query.offset > 0) link((query.offset - searchPageSize).clamp(0, query.offset), german ? 'Neuere' : 'Newer', 'prev'),
      if (next < found.total) link(next, german ? 'Ältere' : 'Older', 'next'),
    ].join(' · ')}</p>',
  );
  _foot(page, key: key, german: german);
  return page.toString();
}

/// What the index is, and what others trust it by.
void _foot(
  StringBuffer page, {
  required String key,
  required bool german,
}) => page
  ..writeln(
    '<p class="muted foot">'
    '${german ? 'Um eines zu lernen, füge seine Adresse in Halkyon unter Entdecken ein. Dieses Verzeichnis bewahrt Veröffentlichungen auf und bürgt dafür, dass sie sich nicht ändern. Instanzen vertrauen ihm mit diesem Schlüssel:' : 'To learn one, paste its address in Halkyon, in Explore. This index keeps releases and vouches that they never change. Instances trust it by this key:'}'
    '</p>',
  )
  ..writeln('<p class="key"><code>${_escape.convert(key)}</code></p>')
  ..writeln(
    '<p class="muted foot">${german ? 'Teil von' : 'Part of'} Halkyon Days</p>',
  )
  ..writeln('</main>')
  ..writeln('</body>')
  ..writeln('</html>');

String _total(int total, {required bool german}) => switch (total) {
  0 => german ? 'Nichts gefunden.' : 'Nothing found.',
  1 => german ? '1 Lernset' : '1 studyset',
  _ => german ? '$total Lernsets' : '$total studysets',
};

String _item(FoundStudyset studyset, {required bool german}) {
  final about = studyset.about;
  final author = studyset.author.name.isEmpty
      ? studyset.author.address
      : studyset.author.name;
  final title = about.title.trim().isEmpty ? '${about.address}' : about.title;
  final secondary = about.secondaryTitle?.trim() ?? '';
  return '<li><h2><a href="${_escape.convert('${about.address.page}')}">'
      '${_escape.convert(title)}</a></h2>'
      '${secondary.isEmpty ? '' : '<p>${_escape.convert(secondary)}</p>'}'
      '<p class="address">${_escape.convert('${about.address}')}</p>'
      '<p class="muted">${german ? 'Von' : 'By'} ${_escape.convert(author)}'
      ' · ${studyset.listedAt.toUtc().toIso8601String().substring(0, 10)}'
      ' · ${_escape.convert(about.license)}</p>'
      '<p class="muted">${_contents(studyset, german: german)}</p></li>';
}

/// How much [studyset] holds, but for what it has none of.
String _contents(FoundStudyset studyset, {required bool german}) {
  final counts = studyset.about.counts;
  return [
    for (final (count, one, many) in [
      if (german) ...[
        (counts.studysets - 1, 'Lernset darin', 'Lernsets darin'),
        (counts.cards, 'Karteikarte', 'Karteikarten'),
        (counts.notes, 'Notiz', 'Notizen'),
        (counts.paths, 'Lernpfad', 'Lernpfade'),
        (counts.pdfs, 'Quelle', 'Quellen'),
      ] else ...[
        (counts.studysets - 1, 'studyset inside', 'studysets inside'),
        (counts.cards, 'flashcard', 'flashcards'),
        (counts.notes, 'note', 'notes'),
        (counts.paths, 'learning path', 'learning paths'),
        (counts.pdfs, 'source', 'sources'),
      ],
    ])
      if (count > 0) '$count ${count == 1 ? one : many}',
  ].join(' · ');
}

/// Whether German comes before English in [acceptLanguage], an
/// `Accept-Language` header; English otherwise.
bool prefersGerman(String? acceptLanguage) {
  final languages = [
    for (final part in (acceptLanguage ?? '').split(','))
      if (part.trim().isNotEmpty)
        (
          language: part.split(';').first.trim().split('-').first.toLowerCase(),
          weight: switch (RegExp(r';\s*q=([0-9.]+)').firstMatch(part)) {
            final match? => double.tryParse(match[1]!) ?? 0,
            null => 1.0,
          },
        ),
  ]..sort((a, b) => b.weight.compareTo(a.weight));
  return languages
          .where((each) => each.language == 'de' || each.language == 'en')
          .firstOrNull
          ?.language ==
      'de';
}

/// The look of an instance's pages.
const _style =
    ':root{color-scheme:light dark;--ink:#1b1b1f;--muted:#5d5e66;'
    '--paper:#fbf8fd;--accent:#273eb2;--on-accent:#fff}'
    '@media (prefers-color-scheme:dark){:root{--ink:#e4e1e6;--muted:#c6c5d0;'
    '--paper:#131316;--accent:#b9c3ff;--on-accent:#08218a}}'
    'body{margin:0;background:var(--paper);color:var(--ink);'
    'font:16px/1.5 system-ui,sans-serif}'
    'main{max-width:36rem;margin:0 auto;padding:3rem 1rem}'
    'h1{margin:0;font-size:1.75rem}h2{margin:0;font-size:1.125rem}'
    'p{margin:.125rem 0}a{color:var(--accent)}'
    'ul{padding:0;list-style:none}li{margin:1.5rem 0;overflow-wrap:anywhere}'
    '.muted,.address{color:var(--muted);font-size:.875rem}'
    'form{display:flex;gap:.5rem;margin:1.5rem 0 1rem}'
    'input,button{font:inherit;min-height:2.75rem;border-radius:.5rem;'
    'padding:0 1rem;box-sizing:border-box}'
    'input{flex:1;min-width:0;border:1px solid var(--muted);'
    'background:var(--paper);color:var(--ink)}'
    'button{border:0;background:var(--accent);color:var(--on-accent)}'
    ':focus-visible{outline:3px solid var(--accent);outline-offset:2px}'
    '.foot{margin-top:2rem}.key{overflow-wrap:anywhere;font-size:.875rem}';
