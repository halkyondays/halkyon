import 'package:equatable/equatable.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';

/// What somebody or something the person follows is.
enum FeedSourceKind() {
  person,
  studyset,

  /// A community on another server.
  group,
}

/// Somebody or something the person follows.
final class const FeedSource({
  /// The address other servers know them by, which names them here.
  required final String id,
  required final FeedSourceKind kind,

  /// What people know them by (`@bob@mastodon.example`).
  required final String name,

  /// What they call themselves; null for nothing.
  final String? displayName,

  /// Whether they agreed; one elsewhere may take a while, or never do.
  final bool isAccepted = true,

  /// Whether the person wants to be notified of what comes from there.
  final bool notifies = false,
}) with Equatable {
  /// It with [notifies].
  FeedSource notifying({required bool notifies}) => FeedSource(
    id: id,
    kind: kind,
    name: name,
    displayName: displayName,
    isAccepted: isAccepted,
    notifies: notifies,
  );

  @override
  List<Object?> get props => [
    id,
    kind,
    name,
    displayName,
    isAccepted,
    notifies,
  ];
}

/// A studyset inside one the person follows.
final class const FeedBranch({
  required final String id,
  required final String title,

  /// How deep it is: 1 right inside the one followed.
  required final int depth,

  /// Whether its questions are shown.
  required final bool isShown,
}) with Equatable {
  @override
  List<Object?> get props => [id, title, depth, isShown];
}

/// What something the person is shown is.
enum FeedItemKind() {
  /// A question in the discussions of a studyset here.
  question,

  /// A release of a studyset here.
  release,

  /// A post of another server.
  post,
}

/// Something the person is shown by whom and what they follow.
final class const FeedItem({
  required final int id,
  required final FeedItemKind kind,
  required final DateTime writtenAt,

  /// Who wrote it; null for somebody without a public profile now.
  final PublicPerson? by,

  /// The names of those followed that passed it on.
  final List<String> through = const [],

  /// Its title; empty for none.
  final String title = '',

  /// Its text; null for none, or none this app can read.
  final RichContent? content,

  /// Where it is read on the web, and what a post links to first, such as
  /// an article.
  final Uri? url,
  final Uri? link,

  /// The studyset a question is asked about, with those it is inside of.
  final String studysetTitle = '',

  /// The published studyset a post of another server links to, by its
  /// address, where the person can add it.
  final String? studysetAddress,

  /// The published studyset and the question in it.
  final String? publicId,
  final String? questionId,

  /// Which release it is.
  final int? version,

  /// What the person answered to another server's post, the oldest first.
  final List<FeedReply> replies = const [],
}) with Equatable {
  /// It with [replies].
  FeedItem withReplies(List<FeedReply> replies) => FeedItem(
    id: id,
    kind: kind,
    writtenAt: writtenAt,
    by: by,
    through: through,
    title: title,
    content: content,
    url: url,
    link: link,
    studysetTitle: studysetTitle,
    studysetAddress: studysetAddress,
    publicId: publicId,
    questionId: questionId,
    version: version,
    replies: replies,
  );

  @override
  List<Object?> get props => [
    id,
    kind,
    writtenAt,
    by,
    through,
    title,
    content,
    url,
    link,
    studysetTitle,
    studysetAddress,
    publicId,
    questionId,
    version,
    replies,
  ];
}

/// What the person answered to another server's post, for everyone to read.
final class const FeedReply({
  required final String id,
  required final String text,
  required final DateTime writtenAt,

  /// Whom it answers (`@bob@mastodon.example`), and where their post is.
  required final String to,
  final Uri? post,
}) with Equatable {
  @override
  List<Object?> get props => [id, text, writtenAt, to, post];
}

/// What somebody replied to another server's post, there or here.
final class const FeedComment({
  required final PublicPerson by,
  required final DateTime writtenAt,

  /// Names it, to answer it or block who wrote it; null for one of here.
  final int? id,

  /// Whom it answers; empty for who wrote the post.
  final String to = '',

  /// Its text; null for one this app can't read.
  final RichContent? content,

  /// Where it is read on the web; null for nowhere of its own.
  final Uri? url,

  /// The person's own, which they can take back; null for anybody else's.
  final FeedReply? mine,
}) with Equatable {
  @override
  List<Object?> get props => [id, by, writtenAt, to, content, url, mine];
}

/// Another server's post with what was replied to it, the oldest first.
final class const FeedThread({
  required final FeedItem post,
  final List<FeedComment> comments = const [],
}) with Equatable {
  /// What the person answered to the post itself.
  List<FeedReply> get ownReplies => [
    for (final comment in comments)
      if (comment.to.isEmpty) ?comment.mine,
  ];

  @override
  List<Object?> get props => [post, comments];
}

/// Which web pages a post the person is shown is about.
final class const FeedLink({
  /// Names the post, as [FeedItem.id] does.
  required final int id,
  required final PublicPerson by,

  /// What it links to first, and where it is read itself, as an article is.
  required final List<Uri> pages,
}) with Equatable {
  @override
  List<Object?> get props => [id, by, pages];
}

/// Some of what the person is shown, the latest first, and what names where
/// the next begin; null for no more.
typedef FeedPage = ({List<FeedItem> items, String? next});

/// Why somebody can't be followed.
enum FeedProblem() {
  /// The instance doesn't federate, or can't be reached.
  failed,

  /// The person isn't visible in the fediverse.
  notVisible,

  /// Nobody is found there, or nobody who can be followed.
  notFound,

  /// Their server doesn't answer now.
  notReached,

  /// It is the person themselves, or a studyset of theirs.
  own,
  tooMany,
  tooOften,
}

/// Somebody can't be followed; nothing changed.
final class const FeedRefusedException(final FeedProblem problem)
    implements Exception;
