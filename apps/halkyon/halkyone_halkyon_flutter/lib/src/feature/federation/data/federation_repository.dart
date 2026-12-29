import 'dart:developer';

import 'package:halkyone_halkyon_flutter/src/feature/federation/data/federation_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_visibility.dart';

/// Whether the person is visible in the fediverse. The instance keeps it,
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
}
