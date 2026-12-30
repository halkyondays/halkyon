import 'dart:convert';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/public_threads.dart';
import 'package:halkyone_halkyon_server/src/federation/rich_html.dart';
import 'package:halkyone_halkyon_server/src/federation/studyset_page.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

// A question about a published studyset on the web, where other servers send
// people who open it (ADR 0050): what those here who are visible in the
// fediverse wrote. What people wrote elsewhere is only counted, and a question
// from there only named: it is theirs and their servers' to publish. No
// JavaScript, no cookies, nothing fetched.

/// The page of the question [id] on the studyset named [name], as
/// [studysetPage] gives a studyset's: not found where not everyone may see
/// it, by its address for programs where [accept] asks for ActivityStreams.
/// Under another studyset's name it leads to its own.
Future<({int status, String html, String? location})> questionPage(
  Session session,
  String name,
  String id, {
  String? accept,
  String? acceptLanguage,
}) async {
  final german = prefersGerman(acceptLanguage);
  final post = discussionPostIn('discussions/$id');
  // SELECT … FROM "discussion_post" WHERE "id" = $1
  final question = post == null || !federatesOn(session.serverpod)
      ? null
      : await DiscussionPost.db.findById(session, post);
  final thread = question == null
      ? null
      : await PublicThread.of(session, question);
  if (thread == null) {
    return (
      status: 404,
      html: notFoundPage(
        german
            ? 'Diese Frage gibt es hier nicht.'
            : "This question isn't here.",
        german: german,
      ),
      location: null,
    );
  }
  if (asksForActivity(accept)) {
    return (status: 302, html: '', location: thread.question.known.uri);
  }
  final origin = HalkyoneFederation.of(session.serverpod).addresses.origin;
  if (thread.studyset.part.name != name.toLowerCase()) {
    return (
      status: 302,
      html: '',
      location:
          '${questionPageUrl(origin, thread.studyset.part.name, question!.id!)}',
    );
  }
  final posts = [
    ...await thread.posts(fromElsewhere: false),
    ...await thread.posts(fromElsewhere: true),
  ];
  final profiles = await profilesOf(session, {
    for (final each in [thread.question, ...posts]) ?each.post.authUserId,
  });
  return (
    status: 200,
    html: _page(
      thread,
      posts,
      profiles,
      german: german,
      page: questionPageUrl(origin, name, question!.id!),
      studysetPage: studysetPageUrl(origin, name),
      profilePage: (handle) => profilePageUrl(session.serverpod, handle),
    ),
    location: null,
  );
}

const _escape = HtmlEscape(HtmlEscapeMode.attribute);

String _page(
  PublicThread thread,
  List<PublicPost> posts,
  Map<UuidValue, Profile> profiles, {
  required bool german,
  required Uri page,
  required Uri studysetPage,
  required Uri Function(String handle) profilePage,
}) {
  final question = thread.question.post;
  final title = _escape.convert(question.title ?? '');
  final studyset = thread.studyset;
  final answers = [
    for (final each in posts)
      if (each.post.kind == 'answer' && each.known.remote == null) each.post,
  ];
  // The accepted one first, as in the app.
  final accepted = answers
      .where((answer) => answer.id == question.acceptedAnswerId)
      .firstOrNull;
  if (accepted != null) {
    answers
      ..remove(accepted)
      ..insert(0, accepted);
  }
  final elsewhere = posts.where((each) => each.known.remote != null).length;
  final many = elsewhere < maxPosts ? '$elsewhere' : '$maxPosts+';

  String written(DiscussionPost post) {
    final profile = profiles[post.authUserId];
    final name = switch (profile?.displayName) {
      null || '' => '@${profile?.handle ?? ''}',
      final name => name,
    };
    return '<p class="address"><a href="'
        '${_escape.convert('${profilePage(profile?.handle ?? '')}')}">'
        '${_escape.convert(name)}</a> · '
        '<time datetime="${post.createdAt.toUtc().toIso8601String()}">'
        '${_day(post.createdAt, german: german)}</time></p>';
  }

  String said(DiscussionPost post) => post.kind == 'comment'
      ? plainToHtml(post.body)
      : richToHtml(post.body, page: page, audience: HtmlFor.page);

  Iterable<DiscussionPost> commentsOn(DiscussionPost post) => [
    for (final each in posts)
      if (each.post.parentId == post.id && each.known.remote == null) each.post,
  ];

  final out = StringBuffer()
    ..writeln('<!doctype html>')
    ..writeln('<html lang="${german ? 'de' : 'en'}">')
    ..writeln('<head>')
    ..writeln('<meta charset="utf-8">')
    ..writeln(
      '<meta name="viewport" content="width=device-width, initial-scale=1">',
    )
    // As the studyset's page: search engines don't list it.
    ..writeln('<meta name="robots" content="noindex">')
    ..writeln('<title>$title</title>')
    ..writeln(
      '<link rel="alternate" type="application/activity+json" '
      'href="${_escape.convert(thread.question.known.uri)}">',
    )
    ..writeln('<meta property="og:title" content="$title">')
    ..writeln('<style>$pageStyle\n$_style</style>')
    ..writeln('</head>')
    ..writeln('<body>')
    ..writeln('<main class="thread">')
    ..writeln(
      '<p class="address"><a href="${_escape.convert('$studysetPage')}">'
      '${_escape.convert(studyset.path)}</a></p>',
    )
    ..writeln('<h1>$title</h1>');

  void writeComment(DiscussionPost comment) => out
    ..writeln('<div class="comment" id="${comment.id}">')
    ..writeln(said(comment))
    ..writeln(written(comment))
    ..writeln('</div>');

  void write(DiscussionPost post) {
    out
      ..writeln(written(post))
      ..writeln(said(post));
    commentsOn(post).forEach(writeComment);
  }

  final FediversePost(:remote, name: asker, :url) = thread.question.known;
  if (remote == null) {
    write(question);
  } else {
    final there = _escape.convert(asker ?? remote);
    out.writeln(
      '<p class="address"><a rel="nofollow noopener noreferrer" '
      'href="${_escape.convert(url ?? remote)}">'
      '${german ? 'Gefragt von $there' : 'Asked by $there'}</a></p>',
    );
    commentsOn(question).forEach(writeComment);
  }
  for (final answer in answers) {
    out.writeln('<section id="${answer.id}">');
    if (answer == accepted) {
      out.writeln(
        '<p><strong>✓ ${german ? 'Angenommene Antwort' : 'Accepted answer'}'
        '</strong></p>',
      );
    }
    write(answer);
    out.writeln('</section>');
  }
  if (elsewhere > 0) {
    out.writeln(
      '<p class="address">${switch ((german, elsewhere)) {
        (true, 1) => '1 Antwort aus dem Fediverse, zu sehen in Halkyon.',
        (true, _) => '$many Antworten aus dem Fediverse, zu sehen in Halkyon.',
        (false, 1) => '1 reply from the fediverse, shown in Halkyon.',
        (false, _) => '$many replies from the fediverse, shown in Halkyon.',
      }}</p>',
    );
  }
  out
    ..writeln(
      '<p class="app">${german ? 'Antworte darauf in Halkyon oder von Mastodon und anderen Diensten im Fediverse: Suche dort nach der Adresse dieser Seite.' : 'Reply in Halkyon, or from Mastodon and other services of the fediverse: search there for the address of this page.'}'
      '</p>',
    )
    ..writeln(projectFoot(german: german))
    ..writeln('</main>')
    ..writeln('</body>')
    ..writeln('</html>');
  return '$out';
}

String _day(DateTime at, {required bool german}) {
  final day = at.toUtc();
  String two(int number) => '$number'.padLeft(2, '0');
  return german
      ? '${day.day}.${day.month}.${day.year}'
      : '${day.year}-${two(day.month)}-${two(day.day)}';
}

/// Text to read, where the other pages are a card.
const _style = '''
.thread { text-align: start; }
.thread section, .comment { border-top: 1px solid #8884; padding-top: .5rem; margin-top: 1rem; }
.comment { margin-inline-start: 1.5rem; font-size: .9em; }
.thread pre { overflow-x: auto; }
.thread blockquote { border-inline-start: 3px solid #8888; margin-inline: 0; padding-inline-start: 1rem; }
.thread p, .thread li { overflow-wrap: anywhere; }
''';
