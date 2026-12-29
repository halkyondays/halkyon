import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_visibility.dart';

/// Whether the person is visible in the fediverse, as the instance keeps it.
/// Tests replace it with a fake.
abstract interface class FederationGateway() {
  /// How it stands.
  Future<FediverseVisibility> visibility();

  /// Switches it on or off, and says how it stands then.
  Future<FediverseVisibility> setVisible({required bool visible});
}

/// [FederationGateway] on the instance's `federation` endpoint.
class ServerpodFederationGateway(final protocol.Client _client)
    implements FederationGateway {
  @override
  Future<FediverseVisibility> visibility() async =>
      _visibility(await _client.federation.choice());

  @override
  Future<FediverseVisibility> setVisible({required bool visible}) async =>
      _visibility(await _client.federation.choose(visible));

  FediverseVisibility _visibility(protocol.FederationChoice choice) =>
      FediverseVisibility(
        isOffered: choice.offered,
        isOn: choice.isOn,
        address: choice.address,
      );
}
