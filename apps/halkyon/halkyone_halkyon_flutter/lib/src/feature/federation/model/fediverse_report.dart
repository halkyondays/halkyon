import 'package:equatable/equatable.dart';

/// How many reports the instance gives at once.
const reportsPageSize = 50;

/// What other servers reported and which of them are blocked, counted for
/// the instance's operators.
final class const FediverseOverview({
  /// Whether the instance federates.
  required final bool federates,

  /// How many reports wait for an operator.
  final int reports = 0,

  /// How many servers are blocked.
  final int blockedServers = 0,
}) with Equatable {
  @override
  List<Object?> get props => [federates, reports, blockedServers];
}

/// What another server reported of somebody here.
final class const FediverseReport({
  required final int id,
  required final DateTime receivedAt,

  /// The server it came from (`mastodon.example`).
  required final String host,

  /// Why, in the words of whoever reported it; empty for nothing said.
  required final String text,

  /// The account reported, which the operator's calls name it by.
  required final String account,

  /// Its handle; null for an account without one.
  final String? handle,

  /// Which of its studysets and releases; empty where only the account
  /// itself is reported.
  final List<ReportedStudyset> about = const [],
}) with Equatable {
  @override
  List<Object?> get props => [
    id,
    receivedAt,
    host,
    text,
    account,
    handle,
    about,
  ];
}

/// A studyset another server reported, or a release of it.
final class const ReportedStudyset({
  required final String title,

  /// Which release; null for the studyset itself.
  final int? version,

  /// Its page on the web; null while nobody may see it.
  final Uri? page,
}) with Equatable {
  @override
  List<Object?> get props => [title, version, page];
}
