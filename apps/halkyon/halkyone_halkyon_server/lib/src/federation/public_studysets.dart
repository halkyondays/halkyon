import 'dart:convert';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

/// A studyset of a published tree that everyone may see, on its page and
/// from other servers: its author switched that on and hasn't withdrawn it.
final class PublicStudyset {
  PublicStudyset({
    required this.part,
    required this.published,
    required this.author,
    required this.tree,
  });

  final PublishedPart part;
  final PublishedStudyset published;
  final Profile author;

  /// Every studyset its tree's latest release holds, by its id.
  final Map<UuidValue, PublishedPart> tree;

  /// Whether its tree no longer holds it.
  bool get isGone => part.goneVersion != null;

  /// The studysets it is inside of, the published one first; for one that
  /// is gone from its tree, those that held it.
  late final List<PublishedPart> above = () {
    final above = <PublishedPart>[];
    var parent = part.parentStudysetId;
    while (parent != null) {
      final next = tree[parent];
      if (next == null || above.contains(next)) {
        break;
      }
      above.insert(0, next);
      parent = next.parentStudysetId;
    }
    return above;
  }();

  /// The studysets right inside it, in their order.
  late final List<PublishedPart> inside = isGone
      ? const []
      : ([
          for (final each in tree.values)
            if (each.parentStudysetId == part.studysetId) each,
        ]..sort((a, b) => a.position.compareTo(b.position)));

  /// Its title with those of the studysets it is inside of: `Japanese ›
  /// Grammar`.
  String get path =>
      [for (final each in above) each.title, part.title].join(' › ');
}

/// The studyset whose address ends in [name], whatever its case; null for
/// none, and for one not everyone may see.
Future<PublicStudyset?> publicStudysetNamed(
  Session session,
  String name, {
  Transaction? transaction,
}) => _public(
  session,
  (t) => t.name.equals(name.toLowerCase()),
  transaction: transaction,
);

/// The studyset other servers know as [actorId], likewise.
Future<PublicStudyset?> publicStudysetOf(
  Session session,
  UuidValue actorId, {
  Transaction? transaction,
}) => _public(
  session,
  (t) => t.actorId.equals(actorId),
  transaction: transaction,
);

Future<PublicStudyset?> _public(
  Session session,
  WhereExpressionBuilder<PublishedPartTable> where, {
  Transaction? transaction,
}) async {
  // SELECT … FROM "published_part" WHERE "name" = $1 (or "actorId" = $1)
  final part = await PublishedPart.db.findFirstRow(
    session,
    where: where,
    transaction: transaction,
  );
  if (part == null ||
      !await federates(session, part.authUserId, transaction: transaction)) {
    return null;
  }
  // SELECT … FROM "published_studyset" WHERE "id" = $1
  final published = await PublishedStudyset.db.findById(
    session,
    part.publishedStudysetId,
    transaction: transaction,
  );
  final author = await profileOf(session, part.authUserId);
  if (published == null || published.withdrawnAt != null || author == null) {
    return null;
  }
  // SELECT … FROM "published_part"
  //   WHERE "publishedStudysetId" = $1 AND "goneVersion" IS NULL
  final tree = await PublishedPart.db.find(
    session,
    where: (t) =>
        t.publishedStudysetId.equals(published.id) & t.goneVersion.equals(null),
    transaction: transaction,
  );
  return PublicStudyset(
    part: part,
    published: published,
    author: author,
    tree: {for (final each in tree) each.studysetId: each},
  );
}

/// Whether [person] has it switched on that they and their published
/// studysets can be followed from other servers; never where the instance
/// doesn't federate, nor while an operator has them suspended.
Future<bool> federates(
  Session session,
  UuidValue person, {
  Transaction? transaction,
}) async =>
    federatesOn(session.serverpod) &&
    // SELECT count(*) FROM "federated_person"
    //   WHERE "authUserId" = $1 AND "pausedAt" IS NULL
    await FederatedPerson.db.count(
          session,
          where: (t) => t.authUserId.equals(person) & t.pausedAt.equals(null),
          transaction: transaction,
        ) >
        0 &&
    // SELECT count(*) FROM "waiting_account" WHERE "authUserId" = $1
    await WaitingAccount.db.count(
          session,
          where: (t) => t.authUserId.equals(person),
          transaction: transaction,
        ) ==
        0;

/// The text of [description] (rich text, as its JSON) without its
/// formatting, a line per block, at most [longest] characters; empty for
/// none, or for what isn't rich text.
String plainDescription(String? description, {int longest = 1000}) {
  if (description == null) {
    return '';
  }
  final Object? json;
  try {
    json = jsonDecode(description);
  } on FormatException {
    return '';
  }
  final blocks = <String>[];
  void visit(Object? node) {
    if (node case {'data': {'delta': final List<Object?> delta}}) {
      blocks.add(
        [
          for (final operation in delta)
            if (operation case {'insert': final String text}) text,
        ].join().trim(),
      );
    }
    if (node case {'children': final List<Object?> children}) {
      children.forEach(visit);
    }
  }

  if (json case {'editor': {'document': final Object? document}}) {
    visit(document);
  }
  final text = blocks.where((block) => block.isNotEmpty).join('\n');
  // By characters, so that none is cut in two.
  final characters = text.runes;
  return characters.length <= longest
      ? text
      : '${String.fromCharCodes(characters.take(longest - 1)).trimRight()}…';
}
