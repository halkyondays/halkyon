import 'dart:async';

import 'package:halkyone_federation/src/activitypub/addresses.dart';
import 'package:halkyone_federation/src/activitypub/federation_client.dart';
import 'package:halkyone_federation/src/activitypub/store.dart';
import 'package:halkyone_federation/src/crypto/ed25519_keys.dart';
import 'package:halkyone_federation/src/crypto/rsa_keys.dart';

/// A local actor's keys, ready for use.
typedef Identity = ({RsaKeyPair rsa, Ed25519KeyPair ed25519, bool isDeleted});

/// The keys of this server's own actors, made when first needed.
final class Identities<C>({
  required final FederationAddresses _addresses,
  required final FederationStore<C> _store,
}) {
  /// The keys being made, so that requests at the same time wait for one.
  final _making = <String, Future<ActorKeys>>{};

  /// The identity of [identifier], given keys now where it has none.
  Future<Identity> of(C context, String identifier) async {
    var identity = await _store.identity(context, identifier);
    if (identity == null) {
      final keys = await (_making[identifier] ??= _newKeys().whenComplete(
        () => unawaited(_making.remove(identifier)),
      ));
      identity = await _store.addIdentity(context, identifier, keys);
    }
    final keys =
        identity.keys ??
        (throw StateError('The actor $identifier is deleted.'));
    return (
      rsa: RsaKeyPair.fromPem(keys.rsaPem),
      ed25519: await Ed25519KeyPair.fromSeed(keys.ed25519Seed),
      isDeleted: identity.isDeleted,
    );
  }

  /// Gives [identifier] new keys in place of those it has, never reading
  /// them. Throws a [StateError] where it has none, or is deleted.
  Future<void> replace(C context, String identifier) async {
    if (!await _store.replaceKeys(context, identifier, await _newKeys())) {
      throw StateError('The actor $identifier has no keys to replace.');
    }
  }

  /// Whether [identifier] was an actor and is deleted.
  Future<bool> isDeleted(C context, String identifier) async =>
      (await _store.identity(context, identifier))?.isDeleted ?? false;

  /// What signs requests as [identifier].
  Future<Signer> signer(C context, String identifier) async => (
    keyId: _addresses.rsaKey(identifier),
    key: (await of(context, identifier)).rsa,
  );

  static Future<ActorKeys> _newKeys() async => (
    rsaPem: (await RsaKeyPair.generate()).toPem(),
    ed25519Seed: (await Ed25519KeyPair.generate()).seed,
  );
}
