import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_follower.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_visibility.dart';

/// Whether the person is visible in the fediverse, and who follows them from
/// there, as the instance keeps it.
/// Tests replace it with a fake.
abstract interface class FederationGateway() {
  /// How it stands.
  Future<FediverseVisibility> visibility();

  /// Switches it on or off, and says how it stands then.
  Future<FediverseVisibility> setVisible({required bool visible});

  /// Who follows the person or studysets of theirs, [followersPageSize] by
  /// address after [after].
  Future<List<FediverseFollower>> followers({String? after});

  /// Has [follower] follow neither the person nor their studysets any more.
  Future<void> removeFollower(String follower);

  /// Removes [follower], and keeps them from following again.
  Future<void> block(String follower);

  /// Lets [blocked] follow again.
  Future<void> unblock(String blocked);

  /// Whom the person blocked, by name.
  Future<List<BlockedFollower>> blocked();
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

  @override
  Future<List<FediverseFollower>> followers({String? after}) async => [
    for (final follower in await _client.federation.followers(after: after))
      FediverseFollower(
        id: follower.remote,
        name: follower.name,
        displayName: follower.displayName,
        followsPerson: follower.followsPerson,
        studysets: follower.studysets,
      ),
  ];

  @override
  Future<void> removeFollower(String follower) =>
      _client.federation.removeFollower(follower);

  @override
  Future<void> block(String follower) => _client.federation.block(follower);

  @override
  Future<void> unblock(String blocked) => _client.federation.unblock(blocked);

  @override
  Future<List<BlockedFollower>> blocked() async => [
    for (final block in await _client.federation.blocked())
      BlockedFollower(id: block.remote, name: block.name),
  ];

  FediverseVisibility _visibility(protocol.FederationChoice choice) =>
      FediverseVisibility(
        isOffered: choice.offered,
        isOn: choice.isOn,
        address: choice.address,
      );
}
