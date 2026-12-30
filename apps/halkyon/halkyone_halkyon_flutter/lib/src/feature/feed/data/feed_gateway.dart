import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';

/// Whom and what the person follows, and what those post, as the instance
/// keeps it. Tests replace it with a fake.
abstract interface class FeedGateway() {
  /// Has the person follow who or what [address] names. Throws a
  /// [FeedRefusedException].
  Future<FeedSource> follow(String address);

  /// Has them follow the studyset published as [publicId], likewise.
  Future<FeedSource> followStudyset(String publicId);

  /// Has them follow [source] no longer.
  Future<void> unfollow(String source);

  /// Has them notified of what comes from [source] from now on, or not.
  Future<void> notify(String source, {required bool isOn});

  /// Whom and what they follow, by name.
  Future<List<FeedSource>> sources();

  /// The studysets inside [source], each before what is inside of it.
  Future<List<FeedBranch>> branches(String source);

  /// Shows the questions of [branch], inside [source], or not.
  Future<void> showBranch(String source, String branch, {required bool shown});

  /// What they are shown, the latest first, after a page's `next`.
  Future<FeedPage> posts({String? after});

  /// Has the person answer [post], another server's, or with [comment] that
  /// reply to it, for everyone to read. Throws a [FeedRefusedException].
  Future<FeedReply> reply(int post, String text, {int? comment});

  /// [post], another server's, and what was replied to it.
  Future<FeedThread> thread(int post);

  /// Which web pages the posts of other servers they are shown are about.
  Future<List<FeedLink>> links();

  /// Everything they answered, the latest first, after the one named
  /// [after]; none for no more.
  Future<List<FeedReply>> replies({String? after});

  /// Takes back [reply], one of theirs.
  Future<void> deleteReply(String reply);

  /// Blocks who wrote [post], another server's.
  Future<void> block(int post);

  /// Blocks who wrote [comment], a reply to [post].
  Future<void> blockCommenter(int post, int comment);
}

/// [FeedGateway] on the instance's `feed` endpoint.
class ServerpodFeedGateway(final protocol.Client _client)
    implements FeedGateway {
  @override
  Future<FeedSource> follow(String address) =>
      _following(() => _client.feed.follow(address));

  @override
  Future<FeedSource> followStudyset(String publicId) => _following(
    () => _client.feed.followStudyset(protocol.UuidValue.fromString(publicId)),
  );

  Future<FeedSource> _following(
    Future<protocol.FeedSource> Function() follow,
  ) async => _source(await _asking(follow));

  /// What [ask] gives, or why it is refused.
  Future<T> _asking<T>(Future<T> Function() ask) async {
    try {
      return await ask();
    } on protocol.FeedRefusedException catch (error, st) {
      Error.throwWithStackTrace(
        FeedRefusedException(switch (error.reason) {
          protocol.FeedRefusal.notOffered => FeedProblem.failed,
          protocol.FeedRefusal.notVisible => FeedProblem.notVisible,
          protocol.FeedRefusal.notFound => FeedProblem.notFound,
          protocol.FeedRefusal.notReached => FeedProblem.notReached,
          protocol.FeedRefusal.own => FeedProblem.own,
          protocol.FeedRefusal.tooMany => FeedProblem.tooMany,
          protocol.FeedRefusal.tooOften => FeedProblem.tooOften,
        }),
        st,
      );
    }
  }

  @override
  Future<void> unfollow(String source) => _client.feed.unfollow(source);

  @override
  Future<void> notify(String source, {required bool isOn}) =>
      _client.feed.notify(source, on: isOn);

  @override
  Future<List<FeedSource>> sources() async => [
    for (final source in await _client.feed.sources()) _source(source),
  ];

  @override
  Future<List<FeedBranch>> branches(String source) async => [
    for (final branch in await _client.feed.branches(source))
      FeedBranch(
        id: branch.topic,
        title: branch.title,
        depth: branch.depth,
        isShown: branch.shown,
      ),
  ];

  @override
  Future<void> showBranch(
    String source,
    String branch, {
    required bool shown,
  }) => _client.feed.showBranch(source, branch, shown: shown);

  @override
  Future<FeedPage> posts({String? after}) async {
    final page = await _client.feed.posts(after: after);
    return (
      items: [for (final item in page.items) ?itemOf(item)],
      next: page.next,
    );
  }

  @override
  Future<FeedReply> reply(int post, String text, {int? comment}) async =>
      _reply(
        await _asking(() => _client.feed.reply(post, text, comment: comment)),
      );

  @override
  Future<FeedThread> thread(int post) async {
    final thread = await _client.feed.thread(post);
    return FeedThread(
      post: itemOf(thread.post)!,
      comments: [
        for (final comment in thread.comments)
          FeedComment(
            id: comment.id,
            by: _person(comment.by),
            to: comment.to ?? '',
            content: _content(comment.body),
            url: _web(comment.url),
            writtenAt: comment.writtenAt,
            mine: switch (comment.mine) {
              final mine? => _reply(mine),
              null => null,
            },
          ),
      ],
    );
  }

  @override
  Future<List<FeedLink>> links() async => [
    for (final link in await _client.feed.links())
      FeedLink(
        id: link.id,
        by: _person(link.by),
        pages: [?_web(link.link), ?_web(link.url)],
      ),
  ];

  @override
  Future<List<FeedReply>> replies({String? after}) async => [
    for (final reply in await _client.feed.replies(
      after: after == null ? null : protocol.UuidValue.fromString(after),
    ))
      _reply(reply),
  ];

  @override
  Future<void> deleteReply(String reply) =>
      _client.feed.deleteReply(protocol.UuidValue.fromString(reply));

  @override
  Future<void> block(int post) => _client.feed.block(post);

  @override
  Future<void> blockCommenter(int post, int comment) =>
      _client.feed.blockCommenter(post, comment);

  static PublicPerson _person(protocol.FeedbackPerson person) => PublicPerson(
    handle: person.handle,
    displayName: person.displayName,
    avatarUrl: person.avatarUrl,
    agentOf: person.agentOf,
  );

  static FeedReply _reply(protocol.FeedReply reply) => FeedReply(
    id: reply.id.uuid,
    text: reply.text,
    writtenAt: reply.writtenAt,
    to: reply.to,
    post: _web(reply.post),
  );

  static FeedSource _source(protocol.FeedSource source) => FeedSource(
    id: source.source,
    kind:
        FeedSourceKind.values.asNameMap()[source.kind] ?? FeedSourceKind.person,
    name: source.name,
    displayName: source.displayName,
    isAccepted: source.accepted,
    notifies: source.notifies,
  );

  /// [item], as the app has it; null for a kind only a newer app knows.
  static FeedItem? itemOf(protocol.FeedItem item) {
    final kind = FeedItemKind.values.asNameMap()[item.kind];
    return kind == null
        ? null
        : FeedItem(
            id: item.id,
            kind: kind,
            writtenAt: item.writtenAt,
            by: switch (item.by) {
              final by? => _person(by),
              null => null,
            },
            through: item.through,
            title: item.title ?? '',
            content: _content(item.body),
            url: _web(item.url),
            link: _web(item.link),
            studysetTitle: item.studysetTitle ?? '',
            studysetAddress: item.studysetAddress,
            publicId: item.publicId?.uuid,
            questionId: item.questionId?.uuid,
            version: item.version,
            replies: [for (final reply in item.replies) _reply(reply)],
          );
  }

  /// [address] where a browser may open it.
  static Uri? _web(String? address) => switch (Uri.tryParse(address ?? '')) {
    final url? when url.isScheme('https') || url.isScheme('http') => url,
    _ => null,
  };

  static RichContent? _content(String body) {
    if (body.isEmpty) {
      return null;
    }
    try {
      final content = RichContent.fromJson(
        jsonDecode(body) as Map<String, Object?>,
      );
      return content.isBlank ? null : content;
    } on Object catch (error, st) {
      log(
        'A post this app can’t read',
        name: 'halkyon.feed',
        error: error,
        stackTrace: st,
      );
      return null;
    }
  }
}
