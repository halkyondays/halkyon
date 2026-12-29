import 'dart:convert';

import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/public_studysets.dart';
// A post here, not a studyset's note.
import 'package:halkyone_halkyon_server/src/generated/protocol.dart' hide Note;
import 'package:serverpod/serverpod.dart';

/// The post saying that a studyset was released: its author's where it is
/// the first, which their followers get, else the studyset's own, which its
/// followers get. It is made from the release each time, never kept.
final class ReleaseNote {
  ReleaseNote({required this.note, required this.sender, required this.about});

  final Note note;

  /// Whose post it is: the author's or the studyset's identifier.
  final String sender;

  /// The studyset's own address, by which other Halkyon instances see what
  /// the post is about.
  final Uri about;

  /// It as other servers read it, with [about] as a link programs follow
  /// (FEP-e232).
  Map<String, Object?> document(FederationServer<FederationContext> server) {
    final document = server.posts.documentOf(
      note,
      sender: sender,
      audience: const Audience.public(),
    );
    return {
      ...document,
      'tag': [
        ...?document['tag'] as List<Object?>?,
        {
          'type': 'Link',
          'mediaType':
              'application/ld+json; '
              'profile="https://www.w3.org/ns/activitystreams"',
          'href': '$about',
          'name': '${note.url}',
        },
      ],
    };
  }
}

/// What the address of [version] of the studyset published as [publicId]
/// is made of.
String releaseNoteId(UuidValue publicId, int version) =>
    'releases/${publicId.uuid}/$version';

/// The post about release [version] of the studyset published as
/// [publicId]; null where there is none, or none that everyone may see.
Future<ReleaseNote?> releaseNoteAt(
  Session session,
  FederationAddresses addresses,
  String publicId,
  int? version, {
  Transaction? transaction,
}) async {
  if (version == null) {
    return null;
  }
  final UuidValue id;
  try {
    id = UuidValue.withValidation(publicId);
  } on FormatException {
    return null;
  }
  // SELECT … FROM "published_studyset" WHERE "publicId" = $1
  final published = await PublishedStudyset.db.findFirstRow(
    session,
    where: (t) => t.publicId.equals(id),
    transaction: transaction,
  );
  if (published == null) {
    return null;
  }
  // SELECT … FROM "studyset_release" WHERE "publishedStudysetId" = $1
  //   AND "version" <= $2 ORDER BY "version"
  final releases = await StudysetRelease.db.find(
    session,
    where: (t) =>
        t.publishedStudysetId.equals(published.id) & (t.version <= version),
    orderBy: (t) => t.version.asc(),
    transaction: transaction,
  );
  // SELECT … FROM "federated_person" WHERE "authUserId" = $1
  final author = await FederatedPerson.db.findFirstRow(
    session,
    where: (t) => t.authUserId.equals(published.authUserId),
    transaction: transaction,
  );
  // SELECT … FROM "published_part"
  //   WHERE "authUserId" = $1 AND "studysetId" = $2
  final root = await PublishedPart.db.findFirstRow(
    session,
    where: (t) =>
        t.authUserId.equals(published.authUserId) &
        t.studysetId.equals(published.studysetId),
    transaction: transaction,
  );
  if (releases.lastOrNull?.version != version ||
      author == null ||
      !await federates(
        session,
        published.authUserId,
        transaction: transaction,
      ) ||
      published.withdrawnAt != null ||
      root == null) {
    return null;
  }
  final release = releases.last;
  final isFirst = releases.length == 1;
  final page = studysetPageUrl(addresses.origin, root.name);
  final words = [
    if (isFirst) plainDescription(release.description, longest: 300),
    release.notes,
  ];
  return ReleaseNote(
    sender: isFirst ? author.actorId.uuid : root.actorId.uuid,
    about: addresses.actor(root.actorId.uuid),
    note: Note(
      id: releaseNoteId(published.publicId, version),
      publishedAt: release.releasedAt,
      url: page,
      // No sentence of ours, which would be in one language alone.
      text: NoteText(
        html: [
          '<p><strong>${_text.convert(release.title)}</strong> · v$version</p>',
          for (final text in words)
            for (final line in text.split('\n'))
              if (line.trim().isNotEmpty)
                '<p>${_text.convert(line.trim())}</p>',
          _link(page),
        ].join(),
      ),
    ),
  );
}

String _link(Uri page) =>
    '<p><a href="${_text.convert('$page')}">'
    '${_text.convert('${page.host}${page.path}')}</a></p>';

const _text = HtmlEscape(HtmlEscapeMode.attribute);
