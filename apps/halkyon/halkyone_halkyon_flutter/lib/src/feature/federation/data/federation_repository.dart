import 'dart:developer';

import 'package:halkyone_halkyon_flutter/src/feature/federation/data/federation_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_follower.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_visibility.dart';

/// Whether the person is visible in the fediverse, and who follows them from
/// there. The instance keeps it,
/// not their synced settings: it shows and sends them, not a device.
class FederationRepository(final FederationGateway _gateway) {
  /// How it stands; [FediverseVisibility.none] where the instance can't say,
  /// such as offline, for a person without an identity, or on an instance of
  /// before.
  Future<FediverseVisibility> visibility() async {
    try {
      return await _gateway.visibility();
    } on Object catch (error, st) {
      log(
        'The instance did not say whether it federates.',
        name: 'halkyon.federation',
        error: error,
        stackTrace: st,
      );
      return FediverseVisibility.none;
    }
  }

  /// Switches it on or off, and says how it stands then. Throws where the
  /// instance doesn't answer.
  Future<FediverseVisibility> setVisible({required bool visible}) =>
      _gateway.setVisible(visible: visible);

  /// Who follows the person or studysets of theirs, a page by address after
  /// [after]. This and what follows throw where the instance doesn't answer.
  Future<List<FediverseFollower>> followers({String? after}) =>
      _gateway.followers(after: after);

  /// Has [follower] follow neither the person nor their studysets any more;
  /// they may ask again.
  Future<void> removeFollower(FediverseFollower follower) =>
      _gateway.removeFollower(follower.id);

  /// Removes [follower], and keeps them from following again.
  Future<void> block(FediverseFollower follower) => _gateway.block(follower.id);

  /// Lets [blocked] follow again.
  Future<void> unblock(BlockedFollower blocked) => _gateway.unblock(blocked.id);

  /// Whom the person blocked, by name.
  Future<List<BlockedFollower>> blocked() => _gateway.blocked();
}
