import 'package:halkyone_federation/src/net/http_message.dart';

/// The identifier of the server's own actor, which asks other servers for
/// their documents. No host's identifier has a dot.
const instanceIdentifier = 'instance.actor';

final _identifier = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

/// Whether [text] can be a local actor's identifier.
bool isIdentifier(String text) => _identifier.hasMatch(text);

/// The addresses of what a server federates, all under `/ap/`. Other servers
/// keep them for good, so they never change.
final class const FederationAddresses(
  /// The scheme and host the server is reached at.
  final Uri origin,
) {
  Uri get sharedInbox => origin.resolve('/ap/inbox');

  Uri actor(String identifier) => origin.resolve(
    identifier == instanceIdentifier ? '/ap/actor' : '/ap/actors/$identifier',
  );

  Uri inbox(String identifier) => _of(identifier, 'inbox');

  Uri outbox(String identifier) => _of(identifier, 'outbox');

  Uri followers(String identifier) => _of(identifier, 'followers');

  Uri following(String identifier) => _of(identifier, 'following');

  /// The key [identifier] signs requests with.
  Uri rsaKey(String identifier) =>
      actor(identifier).replace(fragment: 'main-key');

  /// The key [identifier] signs activities with.
  Uri ed25519Key(String identifier) =>
      actor(identifier).replace(fragment: 'ed25519-key');

  Uri activity(String id) => origin.resolve('/ap/activities/$id');

  Uri object(String id) =>
      origin.replace(pathSegments: ['ap', 'objects', ...id.split('/')]);

  /// The identifier of the local actor at [uri]; null for anything else.
  String? identifierAt(Uri uri) {
    if (!isSameOrigin(uri, origin) || uri.hasQuery || uri.hasFragment) {
      return null;
    }
    return switch (uri.pathSegments) {
      ['ap', 'actors', final identifier] when isIdentifier(identifier) =>
        identifier,
      _ => null,
    };
  }

  /// The ID of the object of this server at [uri], as [object] was given it;
  /// null for anything else.
  String? objectAt(Uri uri) {
    if (!isSameOrigin(uri, origin) || uri.hasQuery || uri.hasFragment) {
      return null;
    }
    return switch (uri.pathSegments) {
      ['ap', 'objects', ...final id] when id.isNotEmpty => id.join('/'),
      _ => null,
    };
  }

  Uri _of(String identifier, String part) {
    final actor = this.actor(identifier);
    return actor.replace(path: '${actor.path}/$part');
  }
}
