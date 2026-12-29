import 'package:equatable/equatable.dart';

/// Whether the person and the studysets they published can be followed from
/// other servers and have pages on the web (ADR 0050), as the instance has
/// it.
final class const FediverseVisibility({
  /// Whether the instance offers it, as its operator decides.
  required final bool isOffered,

  /// Whether the person switched it on.
  final bool isOn = false,

  /// What they are found by on Mastodon (`@ada@halkyon.eu`); null without a
  /// profile, which it needs.
  final String? address,
}) with Equatable {
  /// Not offered: what an instance of before, or one that isn't reached,
  /// comes to.
  static const none = FediverseVisibility(isOffered: false);

  @override
  List<Object?> get props => [isOffered, isOn, address];
}
