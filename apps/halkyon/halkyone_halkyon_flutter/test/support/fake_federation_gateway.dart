import 'package:halkyone_halkyon_flutter/src/feature/federation/data/federation_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_visibility.dart';

/// [FederationGateway] in memory, on an instance that doesn't federate
/// unless told otherwise.
class FakeFederationGateway([
  /// How it stands on the instance.
  FediverseVisibility standing = FediverseVisibility.none,
]) implements FederationGateway {
  /// How it stands on the instance.
  FediverseVisibility standing = standing;

  /// Whether the instance can't be reached.
  bool isDown = false;

  @override
  Future<FediverseVisibility> visibility() async {
    if (isDown) {
      throw Exception('The instance does not answer.');
    }
    return standing;
  }

  @override
  Future<FediverseVisibility> setVisible({required bool visible}) async {
    if (isDown) {
      throw Exception('The instance does not answer.');
    }
    return standing = FediverseVisibility(
      isOffered: standing.isOffered,
      isOn: visible,
      address: standing.address,
    );
  }
}
