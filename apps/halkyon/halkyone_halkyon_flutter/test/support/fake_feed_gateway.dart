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
  Future<FeedReply> reply(int post, String text) async {
    _reach();
    final reply = FeedReply(
      id: 'reply-${answered.length}',
      text: text,
      writtenAt: DateTime.utc(2026, 12, 30),
      to: '@bob@mastodon.example',
      post: Uri.parse('https://mastodon.example/@bob/$post'),
    );
    answered.add((post, reply));
    return reply;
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
