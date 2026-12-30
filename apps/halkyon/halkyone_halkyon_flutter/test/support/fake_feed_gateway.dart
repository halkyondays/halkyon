import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/data/feed_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';

/// [FeedGateway] in memory: nobody is followed at first.
class FakeFeedGateway() implements FeedGateway {
  /// Whether the instance can't be reached.
  bool isDown = false;

  /// Who can be followed, by address, and who is.
  final known = <String, FeedSource>{};
  final followed = <String, FeedSource>{};

  /// The studysets inside those followed, by whose they are.
  final inside = <String, List<FeedBranch>>{};

  /// What is shown, the latest first, given [pageSize] at a time.
  List<FeedItem> items = [];
  int pageSize = 20;

  void _reach() {
    if (isDown) {
      throw Exception('The instance does not answer.');
    }
  }

  @override
  Future<FeedSource> follow(String address) async {
    _reach();
    final source = known[address];
    if (source == null) {
      throw const FeedRefusedException(FeedProblem.notFound);
    }
    return followed[source.id] = source;
  }

  @override
  Future<FeedSource> followStudyset(String publicId) => follow(publicId);

  @override
  Future<void> unfollow(String source) async {
    _reach();
    followed.remove(source);
  }

  @override
  Future<void> notify(String source, {required bool isOn}) async {
    _reach();
    followed[source] = followed[source]!.notifying(notifies: isOn);
  }

  @override
  Future<List<FeedSource>> sources() async {
    _reach();
    return followed.values.toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Future<List<FeedBranch>> branches(String source) async {
    _reach();
    return inside[source] ?? const [];
  }

  @override
  Future<void> showBranch(
    String source,
    String branch, {
    required bool shown,
  }) async {
    _reach();
    // The one chosen, and those deeper that follow it.
    var depth = 0;
    inside[source] = [
      for (final each in inside[source]!)
        if (each.id == branch || (depth > 0 && each.depth > depth))
          () {
            depth = depth == 0 ? each.depth : depth;
            return FeedBranch(
              id: each.id,
              title: each.title,
              depth: each.depth,
              isShown: shown,
            );
          }()
        else
          () {
            depth = 0;
            return each;
          }(),
    ];
  }

  @override
  Future<FeedPage> posts({String? after}) async {
    _reach();
    final start = int.parse(after ?? '0');
    final end = start + pageSize;
    return (
      items: items.skip(start).take(pageSize).toList(),
      next: end < items.length ? '$end' : null,
    );
  }

  /// What was answered, and to which posts.
  final answered = <(int, FeedReply)>[];

  @override
  Future<FeedReply> reply(int post, String text, {int? comment}) async {
    _reach();
    final reply = FeedReply(
      id: 'reply-${answered.length}',
      text: text,
      writtenAt: DateTime.utc(2026, 12, 30),
      to: '@bob@mastodon.example',
      post: Uri.parse('https://mastodon.example/@bob/$post'),
    );
    answered.add((post, reply));
    if (comment != null) {
      answeredComments[reply.id] = comment;
    }
    return reply;
  }

  /// Which replies answer which comments, by their ids.
  final answeredComments = <String, int>{};

  /// What others replied, by post.
  final comments = <int, List<FeedComment>>{};

  /// How often each post's replies were asked for.
  final threadsRead = <int>[];

  @override
  Future<FeedThread> thread(int post) async {
    _reach();
    threadsRead.add(post);
    final others = comments[post] ?? const [];
    return FeedThread(
      post: items.firstWhere((item) => item.id == post),
      comments: [
        ...others,
        for (final (id, reply) in answered)
          if (id == post)
            FeedComment(
              by: const PublicPerson(handle: 'ada', displayName: 'Ada'),
              to:
                  others
                      .where((it) => it.id == answeredComments[reply.id])
                      .firstOrNull
                      ?.by
                      .handle ??
                  '',
              content: RichContent.plain(reply.text),
              writtenAt: reply.writtenAt,
              mine: reply,
            ),
      ],
    );
  }

  @override
  Future<List<FeedLink>> links() async {
    _reach();
    return [
      for (final item in items)
        if (item.kind == FeedItemKind.post)
          FeedLink(
            id: item.id,
            by: item.by!,
            pages: [?item.link, ?item.url],
          ),
    ];
  }

  @override
  Future<void> blockCommenter(int post, int comment) async {
    _reach();
    final all = comments[post]!;
    final writer = all.firstWhere((it) => it.id == comment).by;
    comments[post] = [
      for (final each in all)
        if (each.by != writer) each,
    ];
  }

  @override
  Future<List<FeedReply>> replies({String? after}) async {
    _reach();
    return [
      for (final (_, reply) in answered.reversed)
        if (after == null) reply,
    ];
  }

  @override
  Future<void> deleteReply(String reply) async {
    _reach();
    answered.removeWhere((each) => each.$2.id == reply);
  }

  @override
  Future<void> block(int post) async {
    _reach();
    final writer = items.firstWhere((item) => item.id == post).by;
    items = [
      for (final item in items)
        if (item.by != writer) item,
    ];
  }
}
