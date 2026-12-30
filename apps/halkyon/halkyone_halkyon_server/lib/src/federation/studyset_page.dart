import 'dart:convert';
import 'dart:io';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/page_limit.dart';
import 'package:halkyone_halkyon_server/src/federation/public_studysets.dart';
import 'package:halkyone_halkyon_server/src/federation/question_page.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

// A published studyset on the web, `/s/japanese-x7k2` (ADR 0065, D5): what
// it is, whose, under which licence and how much it holds, never its
// flashcards, and what to search for elsewhere to follow it. No JavaScript,
// no cookies, nothing fetched.

/// The page of the studyset named [name], in the first of English and
/// German [acceptLanguage] names (English otherwise); not found for one that
/// isn't there or not everyone may see, which can't be told apart. Where
/// [accept] asks for ActivityStreams, `location` is the studyset's address
/// for programs instead.
Future<({int status, String html, String? location})> studysetPage(
  Session session,
  String name, {
  String? accept,
  String? acceptLanguage,
}) async {
  final german = prefersGerman(acceptLanguage);
  final studyset = federatesOn(session.serverpod)
      ? await publicStudysetNamed(session, name)
      : null;
  if (studyset == null) {
    return (
      status: 404,
      html: notFoundPage(
        german
            ? 'Dieses Lernset gibt es hier nicht.'
            : "This studyset isn't here.",
        german: german,
      ),
      location: null,
    );
  }
  final server = HalkyoneFederation.of(session.serverpod);
  final actor = server.addresses.actor(studyset.part.actorId.uuid);
  if (asksForActivity(accept)) {
    return (status: 302, html: '', location: '$actor');
  }
  return (
    status: 200,
    html: _page(
      studyset,
      german: german,
      actor: actor,
      origin: server.addresses.origin,
      followAt: '@${studyset.part.name}@${server.accountDomain}',
      authorUrl: profilePageUrl(session.serverpod, studyset.author.handle),
    ),
    location: null,
  );
}

/// Whether [accept] asks for ActivityStreams, not for a page.
bool asksForActivity(String? accept) =>
    accept != null &&
    !accept.contains('text/html') &&
    RegExp(r'application/(activity|ld)\+json').hasMatch(accept);

/// Serves [studysetPage] on [pod]'s web server, at `/s/<name>`, and
/// [questionPage] at `/s/<name>/<question>`, which Caddy forwards there
/// (`instance/caddy/halkyon.caddy`).
void addStudysetPageRoute(Serverpod pod) {
  if (pod.config.webServer == null) {
    return;
  }
  pod.webServer.addRoute(_StudysetPageRoute(), '/s/**');
}

class _StudysetPageRoute extends Route {
  _StudysetPageRoute() : super(methods: {Method.get, Method.head});

  @override
  Future<Result> handleCall(Session session, Request request) =>
      pageLimit.hold(session, () => _answer(session, request));

  Future<Response> _answer(Session session, Request request) async {
    final segments = request.url.pathSegments;
    final accept = request.headers[HttpHeaders.acceptHeader]?.join(',');
    final acceptLanguage = request.headers[HttpHeaders.acceptLanguageHeader]
        ?.join(',');
    final page = await switch (segments) {
      [_, final name, final question] => questionPage(
        session,
        name,
        question,
        accept: accept,
        acceptLanguage: acceptLanguage,
      ),
      _ => studysetPage(
        session,
        segments.length == 2 ? segments.last : '',
        accept: accept,
        acceptLanguage: acceptLanguage,
      ),
    };
    if (page.location case final location?) {
      return Response(
        page.status,
        headers: Headers.fromMap({
          HttpHeaders.locationHeader: [location],
          HttpHeaders.varyHeader: ['accept'],
        }),
      );
    }
    return Response(
      page.status,
      body: Body.fromString(page.html, mimeType: MimeType.html),
      headers: Headers.fromMap({
        // Nothing runs, and nothing is fetched.
        'content-security-policy': [
          "default-src 'none'; style-src 'unsafe-inline'",
        ],
        'x-content-type-options': ['nosniff'],
        'referrer-policy': ['no-referrer'],
        HttpHeaders.varyHeader: ['accept, accept-language'],
        // Short, as its author may switch it off.
        HttpHeaders.cacheControlHeader: ['public, max-age=60'],
      }),
    );
  }
}

const _escape = HtmlEscape(HtmlEscapeMode.attribute);

String _page(
  PublicStudyset studyset, {
  required bool german,
  required Uri actor,
  required Uri origin,
  required String followAt,
  required Uri authorUrl,
}) {
  final part = studyset.part;
  final title = _escape.convert(part.title);
  final description = plainDescription(part.description);
  final author = studyset.author.displayName.isEmpty
      ? '@${studyset.author.address}'
      : studyset.author.displayName;
  String link(PublishedPart part) =>
      '<a href="${_escape.convert('${studysetPageUrl(origin, part.name)}')}">'
      '${_escape.convert(part.title)}</a>';
  final page = StringBuffer()
    ..writeln('<!doctype html>')
    ..writeln('<html lang="${german ? 'de' : 'en'}">')
    ..writeln('<head>')
    ..writeln('<meta charset="utf-8">')
    ..writeln(
      '<meta name="viewport" content="width=device-width, initial-scale=1">',
    )
    // As profile pages: whoever has the address reads it, search engines
    // don't list it.
    ..writeln('<meta name="robots" content="noindex">')
    ..writeln('<title>${_escape.convert(studyset.path)}</title>')
    ..writeln(
      '<link rel="alternate" type="application/activity+json" '
      'href="${_escape.convert('$actor')}">',
    )
    ..writeln(
      '<meta property="og:title" content="${_escape.convert(studyset.path)}">',
    )
    ..writeln(
      '<meta property="og:description" content="'
      '${_escape.convert(plainDescription(part.description, longest: 200))}">',
    )
    ..writeln('<style>$pageStyle</style>')
    ..writeln('</head>')
    ..writeln('<body>')
    ..writeln('<main>');
  if (studyset.above.isNotEmpty) {
    page.writeln(
      '<p class="address">'
      '${[for (final each in studyset.above) link(each)].join(' › ')}</p>',
    );
  }
  page.writeln('<h1>$title</h1>');
  if (part.secondaryTitle case final secondary?) {
    page.writeln('<p class="address">${_escape.convert(secondary)}</p>');
  }
  page.writeln(
    '<p class="address">${german ? 'Von' : 'By'} '
    '<a href="${_escape.convert('$authorUrl')}">'
    '${_escape.convert(author)}</a></p>',
  );
  if (studyset.isGone) {
    page.writeln(
      '<p>${german ? 'Dieses Lernset gehört nicht mehr dazu.' : 'This studyset is no longer part of it.'}'
      '</p>',
    );
  }
  for (final line in description.split('\n')) {
    if (line.trim().isNotEmpty) {
      page.writeln('<p>${_escape.convert(line)}</p>');
    }
  }
  page.writeln('<p>${_contents(part, german: german)}</p>');
  if (part.license case final license?) {
    page.writeln(
      '<p>${german ? 'Lizenz' : 'Licence'}: ${_escape.convert(license)}</p>',
    );
  }
  if (studyset.inside.isNotEmpty) {
    page.writeln('<ul class="links">');
    for (final each in studyset.inside) {
      page.writeln('<li>${link(each)}</li>');
    }
    page.writeln('</ul>');
  }
  page
    ..writeln(
      '<p class="app">${german ? 'Folge ihm von Mastodon und anderen Diensten im Fediverse: Suche dort nach' : 'Follow it from Mastodon and other services of the fediverse: search there for'} '
      '<strong>${_escape.convert(followAt)}</strong></p>',
    )
    ..writeln(projectFoot(german: german))
    ..writeln('</main>')
    ..writeln('</body>')
    ..writeln('</html>');
  return page.toString();
}

/// How much [part] holds, with everything inside it, but for what it has
/// none of.
String _contents(PublishedPart part, {required bool german}) => [
  // Itself isn't among those inside it.
  for (final (count, one, many) in [
    if (german) ...[
      (part.studysetCount - 1, 'Lernset darin', 'Lernsets darin'),
      (part.cardCount, 'Karteikarte', 'Karteikarten'),
      (part.noteCount, 'Notiz', 'Notizen'),
      (part.pathCount, 'Lernpfad', 'Lernpfade'),
      (part.pdfCount, 'Quelle', 'Quellen'),
    ] else ...[
      (part.studysetCount - 1, 'studyset inside', 'studysets inside'),
      (part.cardCount, 'flashcard', 'flashcards'),
      (part.noteCount, 'note', 'notes'),
      (part.pathCount, 'learning path', 'learning paths'),
      (part.pdfCount, 'source', 'sources'),
    ],
  ])
    if (count > 0) '$count ${count == 1 ? one : many}',
].join(' · ');

/// The page for what isn't there, or not for everyone, which says [text].
String notFoundPage(String text, {required bool german}) =>
    '<!doctype html>\n<html lang="${german ? 'de' : 'en'}">\n<head>\n'
    '<meta charset="utf-8">\n<meta name="robots" content="noindex">\n'
    '<title>${german ? 'Nicht gefunden' : 'Not found'}</title>\n'
    '<style>$pageStyle</style>\n</head>\n<body>\n<main>\n'
    '<h1>$text</h1>\n</main>\n</body>\n</html>\n';
