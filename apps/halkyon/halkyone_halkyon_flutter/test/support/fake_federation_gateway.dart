import 'package:halkyone_halkyon_flutter/src/feature/federation/data/federation_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/model/fediverse_follower.dart';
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

  /// Who follows the person or their studysets, by address.
  final following = <String, FediverseFollower>{};

  /// Whom the person blocked, by address.
  final blocks = <String, BlockedFollower>{};

  void _reach() {
    if (isDown) {
      throw Exception('The instance does not answer.');
    }
  }

  @override
  Future<FediverseVisibility> visibility() async {
    _reach();
    return standing;
  }

  @override
  Future<FediverseVisibility> setVisible({required bool visible}) async {
    _reach();
    return standing = FediverseVisibility(
      isOffered: standing.isOffered,
      isOn: visible,
      address: standing.address,
    );
  }

  @override
  Future<List<FediverseFollower>> followers({String? after}) async {
    _reach();
    final ids = following.keys.toList()..sort();
    return [
      for (final id
          in ids
              .where((id) => after == null || id.compareTo(after) > 0)
              .take(followersPageSize))
        following[id]!,
    ];
  }

  @override
  Future<void> removeFollower(String follower) async {
    _reach();
    following.remove(follower);
  }

  @override
  Future<void> block(String follower) async {
    _reach();
    final gone = following.remove(follower)!;
    blocks[follower] = BlockedFollower(id: gone.id, name: gone.name);
  }

  @override
  Future<void> unblock(String blocked) async {
    _reach();
    blocks.remove(blocked);
  }

  @override
  Future<List<BlockedFollower>> blocked() async {
    _reach();
    return blocks.values.toList();
  }
}
