import 'package:halkyone_halkyon_flutter/src/feature/feed/data/feed_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';

/// Whom and what the person follows, here and on other servers, and what
/// those post (ADR 0050). The instance keeps it, and nobody else here is told;
/// everything needs it to answer, and throws where it doesn't.
class FeedRepository(final FeedGateway _gateway) {
  /// Has the person follow who or what [address] names, as they may type or
  /// paste it. Throws a [FeedRefusedException].
  Future<FeedSource> follow(String address) => _gateway.follow(address.trim());

  /// Has them follow the studyset published as [publicId], likewise.
  Future<FeedSource> followStudyset(String publicId) =>
      _gateway.followStudyset(publicId);

  /// Has them follow [source] no longer.
  Future<void> unfollow(FeedSource source) => _gateway.unfollow(source.id);

  /// Whom and what they follow, by name.
  Future<List<FeedSource>> sources() => _gateway.sources();

  /// The studysets inside [source].
  Future<List<FeedBranch>> branches(FeedSource source) =>
      _gateway.branches(source.id);

  /// Shows the questions of [branch], inside [source], and of what is inside
  /// of it, or not; returns the branches then.
  Future<List<FeedBranch>> showBranch(
    FeedSource source,
    FeedBranch branch, {
    required bool shown,
  }) async {
    await _gateway.showBranch(source.id, branch.id, shown: shown);
    return await _gateway.branches(source.id);
  }

  /// What they are shown, the latest first, after a page's `next`.
  Future<FeedPage> posts({String? after}) => _gateway.posts(after: after);

  /// Has the person answer [post], another server's, for everyone to read.
  /// Throws a [FeedRefusedException].
  Future<FeedReply> reply(FeedItem post, String text) =>
      _gateway.reply(post.id, text);

  /// Everything they answered, the latest first, after the reply [after];
  /// none for no more.
  Future<List<FeedReply>> replies({FeedReply? after}) =>
      _gateway.replies(after: after?.id);

  /// Takes back [reply], one of theirs.
  Future<void> deleteReply(FeedReply reply) => _gateway.deleteReply(reply.id);

  /// Blocks who wrote [post], another server's: they are followed no longer,
  /// and nothing of theirs is shown.
  Future<void> block(FeedItem post) => _gateway.block(post.id);
}
