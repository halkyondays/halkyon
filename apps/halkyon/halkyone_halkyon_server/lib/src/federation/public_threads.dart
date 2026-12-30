import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/federation/federation_config.dart';
import 'package:halkyone_halkyon_server/src/federation/public_studysets.dart';
import 'package:halkyone_halkyon_server/src/federation/rich_html.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart' hide Note;
import 'package:serverpod/serverpod.dart';

// The discussions everyone may see, on their page and from other servers
// (ADR 0050): a question by somebody who is visible in the fediverse, or who
// asked it from there, about a studyset that is, and under it what such
// people wrote. Whoever isn't stays within Halkyon, with what they wrote.

/// What the address of the post [id] is made of.
String discussionObjectId(UuidValue id) => 'discussions/${id.uuid}';

/// The post [objectId] is the address of, as [discussionObjectId] made it;
/// null for anything else.
UuidValue? discussionPostIn(String objectId) {
  if (objectId.split('/') case ['discussions', final id]) {
    try {
      return UuidValue.withValidation(id);
    } on FormatException {
      return null;
    }
  }
  return null;
}

/// The page of the question [id], asked about the studyset named [name].
Uri questionPageUrl(Uri origin, String name, UuidValue id) =>
    origin.replace(path: '/s/$name/${id.uuid}');

/// A post everyone may see, and how other servers know it.
typedef PublicPost = ({DiscussionPost post, FediversePost known});

/// How many posts by people here, and how many by others, a question's page
/// reads: other servers may add any number.
const maxPosts = 200;

/// A question everyone may see, with what everyone may see under it.
final class PublicThread._({
  required final Session _session,
  required final Transaction? _transaction,
  required final PublicPost question,

  /// The studyset asked about: the published one, or the topic the question
  /// is in.
  required final PublicStudyset studyset,
}) {
  /// The studysets whose followers are told of it: [studyset], and every one
  /// it is inside of.
  List<PublishedPart> get studysets => [studyset.part, ...studyset.above];

  /// Reads the thread [question] begins; null where not everyone may see it.
  static Future<PublicThread?> of(
    Session session,
    DiscussionPost question, {
    Transaction? transaction,
  }) async {
    if (!federatesOn(session.serverpod) || question.kind != 'question') {
      return null;
    }
    final studyset = await studysetAskedAbout(
      session,
      question,
      transaction: transaction,
    );
    if (studyset == null) {
      return null;
    }
    final known = await _publicPost(
      session,
      question,
      author: studyset.published.authUserId,
      transaction: transaction,
    );
    return known == null
        ? null
        : PublicThread._(
            session: session,
            transaction: transaction,
            question: known,
            studyset: studyset,
          );
  }

  /// [post] in this thread; null where not everyone may see it, or what it is
  /// a comment on.
  Future<PublicPost?> find(DiscussionPost post) async {
    if (post.id == question.post.id) {
      return question;
    }
    if (post.questionId != question.post.id) {
      return null;
    }
    if (post.parentId case final on? when on != question.post.id) {
      // SELECT … FROM "discussion_post" WHERE "id" = $1
      final parent = await DiscussionPost.db.findById(
        _session,
        on,
        transaction: _transaction,
      );
      if (parent == null || await find(parent) == null) {
        return null;
      }
    }
    return await _publicPost(
      _session,
      post,
      author: studyset.published.authUserId,
      transaction: _transaction,
      blockedDomains: _blockedDomains,
    );
  }

  late final Future<List<String>> _blockedDomains = HalkyoneFederation.of(
    _session.serverpod,
  ).blockedDomains(_session.federation(_transaction));

  /// What everyone may see of the oldest [maxPosts] posts in it by people
  /// here, or [fromElsewhere], the oldest first.
  Future<List<PublicPost>> posts({required bool fromElsewhere}) async => [
    // SELECT … FROM "discussion_post"
    //   WHERE "questionId" = $1 AND "authUserId" IS [NOT] NULL
    //   ORDER BY "createdAt" LIMIT 200
    for (final post in await DiscussionPost.db.find(
      _session,
      where: (t) =>
          t.questionId.equals(question.post.id) &
          (fromElsewhere
              ? t.authUserId.equals(null)
              : t.authUserId.notEquals(null)),
      orderBy: (t) => t.createdAt,
      limit: maxPosts,
      transaction: _transaction,
    ))
      ?await find(post),
  ];

  /// What [reply] is under: what it comments on, or the question.
  Future<PublicPost?> parentOf(DiscussionPost reply) async {
    final on = reply.parentId;
    if (on == null || on == question.post.id) {
      return question;
    }
    final parent = await DiscussionPost.db.findById(
      _session,
      on,
      transaction: _transaction,
    );
    return parent == null ? null : await find(parent);
  }

  /// [post], written by somebody here, as other servers read it, and which
  /// actor says so.
  Future<({String sender, Note note})?> noteOf(
    PublicPost post,
    FederationAddresses addresses,
  ) async {
    final (post: it, :known) = post;
    final sender = it.authUserId == null
        ? null
        : await federatedPerson(
            _session,
            it.authUserId!,
            transaction: _transaction,
          );
    if (known.remote != null || sender == null) {
      return null;
    }
    final page = questionPageUrl(
      addresses.origin,
      studyset.part.name,
      question.post.id!,
    );
    final isQuestion = it.kind == 'question';
    final url = isQuestion ? page : page.replace(fragment: it.id!.uuid);
    final parent = isQuestion ? null : await parentOf(it);
    if (!isQuestion && parent == null) {
      return null;
    }
    return (
      sender: sender.actorId.uuid,
      note: Note(
        id: discussionObjectId(it.id!),
        type: isQuestion ? NoteType.page : NoteType.note,
        title: isQuestion ? it.title : null,
        group: addresses.actor(studyset.part.actorId.uuid),
        publishedAt: it.createdAt,
        editedAt: it.editedAt,
        url: url,
        inReplyTo: parent == null
            ? null
            : (
                object: Uri.parse(parent.known.uri),
                author: await writerOf(parent, addresses),
              ),
        text: NoteText(
          html: it.kind == 'comment'
              ? plainToHtml(it.body)
              : richToHtml(it.body, page: url, audience: HtmlFor.servers),
          mentions: [
            // So that their server tells them.
            if (parent?.known case FediversePost(
              remote: final remote?,
              name: final name?,
            ))
              Mention(actor: Uri.parse(remote), name: name),
          ],
        ),
      ),
    );
  }

  /// The address of who wrote [post], here or elsewhere.
  Future<Uri> writerOf(PublicPost post, FederationAddresses addresses) async {
    if (post.known.remote case final remote?) {
      return Uri.parse(remote);
    }
    final person = await federatedPerson(
      _session,
      post.post.authUserId!,
      transaction: _transaction,
    );
    return addresses.actor(person!.actorId.uuid);
  }
}

/// The studyset of [question]'s topics that is still in its tree and nearest
/// to what was asked about; null where not everyone may see it.
Future<PublicStudyset?> studysetAskedAbout(
  Session session,
  DiscussionPost question, {
  Transaction? transaction,
}) async {
  final topics = (question.topics ?? '')
      .split('|')
      .where((topic) => topic.isNotEmpty)
      .toList();
  // SELECT … FROM "published_part"
  //   WHERE "publishedStudysetId" = $1 AND "goneVersion" IS NULL
  final parts = {
    for (final part in await PublishedPart.db.find(
      session,
      where: (t) =>
          t.publishedStudysetId.equals(question.publishedStudysetId) &
          t.goneVersion.equals(null),
      transaction: transaction,
    ))
      part.studysetId.uuid: part,
  };
  for (final topic in topics.reversed) {
    if (parts[topic] case final part?) {
      return await publicStudysetOf(
        session,
        part.actorId,
        transaction: transaction,
      );
    }
  }
  return null;
}

/// How other servers know [person]; null where they never switched it on.
Future<FederatedPerson?> federatedPerson(
  Session session,
  UuidValue person, {
  Transaction? transaction,
}) =>
    // SELECT … FROM "federated_person" WHERE "authUserId" = $1
    FederatedPerson.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(person),
      transaction: transaction,
    );

/// [post] on a studyset of [author]'s, leaving aside what it is in; null
/// where not everyone may see it: hidden, deleted, never told of, by somebody
/// who isn't visible now, or whom the author blocked.
Future<PublicPost?> _publicPost(
  Session session,
  DiscussionPost post, {
  required UuidValue author,
  Transaction? transaction,
  Future<List<String>>? blockedDomains,
}) async {
  if (post.deletedAt != null || post.hiddenAt != null) {
    return null;
  }
  // SELECT … FROM "fediverse_post" WHERE "postId" = $1
  final known = await FediversePost.db.findFirstRow(
    session,
    where: (t) => t.postId.equals(post.id),
    transaction: transaction,
  );
  if (known == null) {
    return null;
  }
  final writer = post.authUserId;
  if (known.remote case final remote?) {
    // SELECT count(*) FROM "federation_block"
    //   WHERE "authUserId" = $1 AND "remote" = $2
    final isBlocked =
        await FederationBlock.db.count(
              session,
              where: (t) =>
                  t.authUserId.equals(author) & t.remote.equals(remote),
              transaction: transaction,
            ) >
            0 ||
        isWithin(
          known.host ?? '',
          await (blockedDomains ??
              HalkyoneFederation.of(
                session.serverpod,
              ).blockedDomains(session.federation(transaction))),
        );
    return isBlocked ? null : (post: post, known: known);
  }
  return writer != null &&
          await federates(session, writer, transaction: transaction) &&
          // SELECT count(*) FROM "feedback_block"
          //   WHERE "authorId" = $1 AND "blockedId" = $2
          await FeedbackBlock.db.count(
                session,
                where: (t) =>
                    t.authorId.equals(author) & t.blockedId.equals(writer),
                transaction: transaction,
              ) ==
              0
      ? (post: post, known: known)
      : null;
}

/// Whether [host] is one of [domains], or below one.
bool isWithin(String host, Iterable<String> domains) =>
    domains.any((domain) => host == domain || host.endsWith('.$domain'));

/// Somebody on another server, known there as [name] and calling themselves
/// [displayName], as they are shown here: always with their address, as anyone
/// may call themselves anything.
FeedbackPerson personElsewhere(String name, String? displayName) =>
    FeedbackPerson(
      handle: name.startsWith('@') ? name.substring(1) : name,
      displayName: displayName == null ? '' : '$displayName ($name)',
      // Their picture is on their server, which would learn who reads.
    );
