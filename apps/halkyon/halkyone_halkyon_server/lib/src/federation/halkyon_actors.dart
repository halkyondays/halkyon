import 'dart:convert';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/followers.dart';
import 'package:halkyone_halkyon_server/src/federation/public_studysets.dart';
import 'package:halkyone_halkyon_server/src/federation/public_threads.dart';
import 'package:halkyone_halkyon_server/src/federation/release_notes.dart';
import 'package:halkyone_halkyon_server/src/feed/replies.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

/// The names of what Halkyon says beyond ActivityStreams, for other Halkyon
/// instances: a studyset's tree, and its latest release. Other software
/// passes over them.
const halkyonTerms = {
  'halkyon': 'https://halkyon.app/ns/activitypub#',
  'studysetIn': {'@id': 'halkyon:studysetIn', '@type': '@id'},
  'studysets': {
    '@id': 'halkyon:studysets',
    '@type': '@id',
    '@container': '@list',
  },
  'release': 'halkyon:release',
};

/// Whom and what other servers can follow here: the people who switched it
/// on, and every studyset of the trees they published, at any level.
class HalkyonActors extends LocalActors<FederationContext> {
  HalkyonActors(this.addresses);

  final FederationAddresses addresses;

  @override
  Future<LocalActor?> byIdentifier(
    FederationContext context,
    String identifier,
  ) async {
    final (:session, :transaction) = context;
    final UuidValue actorId;
    try {
      actorId = UuidValue.withValidation(identifier);
    } on FormatException {
      return null;
    }
    // SELECT … FROM "federated_person" WHERE "actorId" = $1
    final person = await FederatedPerson.db.findFirstRow(
      session,
      where: (t) => t.actorId.equals(actorId),
      transaction: transaction,
    );
    if (person != null) {
      return await _person(context, person);
    }
    final studyset = await publicStudysetOf(
      session,
      actorId,
      transaction: transaction,
    );
    return studyset == null ? null : _studyset(studyset);
  }

  Future<LocalActor?> _person(
    FederationContext context,
    FederatedPerson person,
  ) async {
    final (:session, :transaction) = context;
    final profile =
        await federates(session, person.authUserId, transaction: transaction)
        ? await profileOf(session, person.authUserId)
        : null;
    if (profile == null) {
      return null;
    }
    return LocalActor(
      identifier: person.actorId.uuid,
      username: profile.handle,
      // Shown as what it is, as it is here (ADR 0044, D45).
      type: await _isAgent(context, person.authUserId)
          ? ActorType.service
          : ActorType.person,
      name: profile.displayName.isEmpty ? null : profile.displayName,
      summaryHtml: profile.bio.isEmpty ? null : paragraphs(profile.bio),
      url: profilePageUrl(session.serverpod, profile.handle),
      avatar: switch (Uri.tryParse(profile.avatarUrl ?? '')) {
        final url? when url.hasScheme => (url: url, mediaType: 'image/png'),
        _ => null,
      },
      createdAt: person.since,
      tellsCounts: false,
    );
  }

  Future<bool> _isAgent(FederationContext context, UuidValue person) async =>
      // SELECT count(*) FROM "agent_account" WHERE "agentId" = $1
      await AgentAccount.db.count(
        context.session,
        where: (t) => t.agentId.equals(person),
        transaction: context.transaction,
      ) >
      0;

  LocalActor _studyset(PublicStudyset studyset) {
    final part = studyset.part;
    final description = plainDescription(part.description);
    final about = [
      '@${studyset.author.address}',
      ?part.license,
    ].join(' · ');
    return LocalActor(
      identifier: part.actorId.uuid,
      username: part.name,
      type: ActorType.group,
      name: studyset.path,
      summaryHtml:
          '${description.isEmpty ? '' : paragraphs(description)}'
          '${paragraphs(about)}',
      url: studysetPageUrl(addresses.origin, part.name),
      createdAt: studyset.published.createdAt,
      isDiscoverable: true,
      tellsCounts: false,
      more: {
        '@context': halkyonTerms,
        'studysetIn': ?switch (studyset.above.lastOrNull) {
          final parent? => '${addresses.actor(parent.actorId.uuid)}',
          null => null,
        },
        'studysets': [
          for (final each in studyset.inside)
            '${addresses.actor(each.actorId.uuid)}',
        ],
        'release': part.changedVersion,
      },
    );
  }

  @override
  Future<String?> identifierOf(
    FederationContext context,
    String username,
  ) async {
    final (:session, :transaction) = context;
    // A studyset's name always has a hyphen, a handle never does.
    if (username.contains('-')) {
      return (await publicStudysetNamed(
        session,
        username,
        transaction: transaction,
      ))?.part.actorId.uuid;
    }
    final person = await personWithHandle(session, username);
    if (person == null ||
        !await federates(session, person, transaction: transaction)) {
      return null;
    }
    // SELECT … FROM "federated_person" WHERE "authUserId" = $1
    return (await FederatedPerson.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(person),
      transaction: transaction,
    ))?.actorId.uuid;
  }

  @override
  Future<FollowerDecision> decideOnFollower(
    FederationContext context,
    LocalActor actor,
    RemoteActor follower,
  ) async =>
      await blocksFollower(
        context.session,
        actor: UuidValue.fromString(actor.identifier),
        remote: follower.id,
        transaction: context.transaction,
      )
      ? FollowerDecision.reject
      : await super.decideOnFollower(context, actor, follower);

  @override
  Future<Map<String, Object?>?> object(
    FederationContext context,
    String id,
  ) async {
    final (:session, :transaction) = context;
    if (id.split('/') case ['releases', final publicId, final version]) {
      final note = await releaseNoteAt(
        session,
        addresses,
        publicId,
        int.tryParse(version),
        transaction: transaction,
      );
      return note?.document(HalkyoneFederation.of(session.serverpod));
    }
    if (discussionPostIn(id) case final postId?) {
      return await _discussionPost(context, postId);
    }
    if (replyIn(id) case final replyId?) {
      return await replyDocument(session, replyId, transaction: transaction);
    }
    return null;
  }

  /// The post [id] of a discussion, by somebody here; null where not everyone
  /// may see it.
  Future<Map<String, Object?>?> _discussionPost(
    FederationContext context,
    UuidValue id,
  ) async {
    final (:session, :transaction) = context;
    // SELECT … FROM "discussion_post" WHERE "id" = $1
    final post = await DiscussionPost.db.findById(
      session,
      id,
      transaction: transaction,
    );
    final question = post?.questionId == null
        ? post
        : await DiscussionPost.db.findById(
            session,
            post!.questionId!,
            transaction: transaction,
          );
    final thread = question == null
        ? null
        : await PublicThread.of(session, question, transaction: transaction);
    final public = await thread?.find(post!);
    final it = public == null ? null : await thread!.noteOf(public, addresses);
    return it == null
        ? null
        : HalkyoneFederation.of(session.serverpod).posts.documentOf(
            it.note,
            sender: it.sender,
            audience: const Audience.public(),
          );
  }
}

const _text = HtmlEscape(HtmlEscapeMode.attribute);

/// [text], as somebody typed it, as HTML paragraphs, a line each.
String paragraphs(String text) => [
  for (final line in text.split('\n'))
    if (line.trim().isNotEmpty) '<p>${_text.convert(line.trim())}</p>',
].join();
