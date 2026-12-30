import 'dart:typed_data';

import 'package:halkyone_federation/src/activitypub/clean_html.dart';
import 'package:halkyone_federation/src/crypto/ed25519_keys.dart';
import 'package:halkyone_federation/src/crypto/rsa_keys.dart';
import 'package:halkyone_federation/src/net/http_message.dart';
import 'package:meta/meta.dart';

/// ActivityStreams' JSON-LD context.
const activityStreamsContext = 'https://www.w3.org/ns/activitystreams';

/// The media type of ActivityPub's documents.
const activityJson = 'application/activity+json';

/// Everyone: what is addressed to it is public.
final Uri publicAudience = Uri.parse('$activityStreamsContext#Public');

/// An ActivityStreams object as another server sent it. Its JSON is read as
/// the fediverse writes it, compacted against the usual contexts, rather
/// than through a JSON-LD processor: a property may be missing, one value or
/// a list, an address or the whole object it is the address of, so each is
/// read through an accessor that takes them all.
@immutable
class const ApObject(final Map<String, Object?> json) {
  /// Its address; null where it has none.
  Uri? get id => uriOf(json['id']);

  /// Its types, the first the one that counts.
  List<String> get types => [
    for (final type in _list(json['type']))
      if (type is String) type,
  ];

  /// Its first type; empty for none.
  String get type => types.firstOrNull ?? '';

  /// The text of [name] as it was sent; null where it has none. `content` and
  /// `summary` are HTML, which only [html] makes safe to show.
  String? text(String name) => switch (json[name]) {
    final String text => text,
    _ => null,
  };

  /// The HTML of [name], safe to show (see [cleanHtml]); null where it has
  /// none.
  String? html(String name) => switch (text(name)) {
    final html? => cleanHtml(html),
    null => null,
  };

  /// The addresses of [name], whether given as such or as whole objects.
  List<Uri> uris(String name) => [
    for (final value in _list(json[name])) ?uriOf(value),
  ];

  /// The one address of [name]; null for none, and for several.
  Uri? uri(String name) => switch (uris(name)) {
    [final uri] => uri,
    _ => null,
  };

  /// The whole objects of [name], those given by their address left out.
  List<ApObject> objects(String name) => [
    for (final value in _list(json[name]))
      if (value is Map<String, Object?>) ApObject(value),
  ];

  /// The moment [name] says, such as `published`; null for none.
  DateTime? time(String name) => DateTime.tryParse(text(name) ?? '')?.toUtc();

  /// The actors it mentions.
  List<Uri> get mentions => [
    for (final tag in objects('tag'))
      if (tag.type == 'Mention') ?uriOf(tag.json['href']),
  ];

  /// Its hashtags, without their `#`.
  List<String> get hashtags => [
    for (final tag in objects('tag'))
      if (tag.type == 'Hashtag') ?tag.text('name')?.replaceFirst('#', ''),
  ];

  /// Whether it is addressed to everyone.
  bool get isPublic =>
      [
        ...uris('to'),
        ...uris('cc'),
        ..._list(json['to']),
        ..._list(json['cc']),
      ].any(
        (audience) => const {
          '$activityStreamsContext#Public',
          'as:Public',
          'Public',
        }.contains('$audience'),
      );
}

/// The address [value] is, or has as its `id`; null where that is no
/// absolute web address.
Uri? uriOf(Object? value) {
  final uri = switch (value) {
    final String text when text.length <= 2048 => Uri.tryParse(text),
    {'id': final String id} when id.length <= 2048 => Uri.tryParse(id),
    _ => null,
  };
  return uri != null &&
          '$uri'.length <= 2048 &&
          (uri.isScheme('https') || uri.isScheme('http')) &&
          uri.host.isNotEmpty &&
          // The same host by another name, which nothing here is kept by.
          !uri.host.endsWith('.') &&
          uri.userInfo.isEmpty
      ? uri
      : null;
}

List<Object?> _list(Object? value) => switch (value) {
  null => const [],
  final List<Object?> list => list,
  _ => [value],
};

/// The types an actor may have.
const actorTypes = {
  'Application',
  'Group',
  'Organization',
  'Person',
  'Service',
};

/// An actor of another server, as its own server describes it.
final class const RemoteActor._(
  super.json, {
  @override required final Uri id,

  /// Where its own activities go.
  required final Uri inbox,

  /// Where activities for several people of its server go at once; null
  /// where the server has none.
  required final Uri? sharedInbox,
}) extends ApObject {
  /// The actor [json] describes; null where it describes none that can be
  /// federated with: one without an address or a type of [actorTypes], or
  /// whose inbox isn't its own server's, which would have this server send
  /// activities to whoever the actor names.
  static RemoteActor? parse(Map<String, Object?> json) {
    final actor = ApObject(json);
    final id = actor.id;
    final inbox = actor.uri('inbox');
    if (id == null ||
        inbox == null ||
        !isSameOrigin(id, inbox) ||
        !actor.types.any(actorTypes.contains)) {
      return null;
    }
    final shared = switch (json['endpoints']) {
      {'sharedInbox': final shared} => uriOf(shared),
      _ => null,
    };
    return RemoteActor._(
      json,
      id: id,
      inbox: inbox,
      sharedInbox: shared != null && isSameOrigin(id, shared) ? shared : null,
    );
  }

  /// Its name on its server, `ada` in `@ada@example.org`; null for none.
  String? get username => text('preferredUsername');

  /// The other addresses it says it goes by too.
  Set<Uri> get alsoKnownAs => uris('alsoKnownAs').toSet();

  /// Where it says it moved to; null where it didn't.
  Uri? get movedTo => uri('movedTo');

  /// The key at [keyId], if the actor names it as its own; null otherwise.
  RsaPublicKey? publicKey(String keyId) {
    for (final key in objects('publicKey')) {
      final pem = key.text('publicKeyPem');
      if (key.json['id'] == keyId && key.uri('owner') == id && pem != null) {
        try {
          return RsaPublicKey.fromPem(pem);
        } on FormatException {
          return null;
        }
      }
    }
    return null;
  }

  /// The Ed25519 key at [method], if the actor names it as one that speaks
  /// for it (FEP-521a); null otherwise.
  Uint8List? assertionKey(Uri method) {
    for (final key in objects('assertionMethod')) {
      final multikey = key.text('publicKeyMultibase');
      if (key.type == 'Multikey' &&
          key.id == method &&
          key.uri('controller') == id &&
          multikey != null) {
        try {
          return ed25519PublicKeyOf(multikey);
        } on FormatException {
          return null;
        }
      }
    }
    return null;
  }
}
