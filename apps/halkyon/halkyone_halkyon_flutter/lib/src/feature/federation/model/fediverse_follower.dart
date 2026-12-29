import 'package:equatable/equatable.dart';

/// How many followers the instance gives at once.
const followersPageSize = 50;

/// Somebody on another server who follows the person or studysets they
/// published.
final class const FediverseFollower({
  /// The address other servers know them by, which names them here.
  required final String id,

  /// What people know them by (`@bob@mastodon.example`).
  required final String name,

  /// What they call themselves; null for nothing.
  final String? displayName,

  /// Whether they follow the person.
  final bool followsPerson = false,

  /// The titles of the person's studysets they follow.
  final List<String> studysets = const [],
}) with Equatable {
  @override
  List<Object?> get props => [id, name, displayName, followsPerson, studysets];
}

/// Somebody on another server the person blocked.
final class const BlockedFollower({
  /// The address other servers know them by, which names them here.
  required final String id,

  /// What people know them by (`@bob@mastodon.example`).
  required final String name,
}) with Equatable {
  @override
  List<Object?> get props => [id, name];
}
