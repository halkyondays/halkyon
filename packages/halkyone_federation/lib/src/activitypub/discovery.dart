import 'package:halkyone_federation/src/activitypub/documents.dart';

/// The media type of WebFinger's answers (RFC 7033).
const jrdJson = 'application/jrd+json';

/// A name and the server it is on, `@ada@example.org`.
typedef Handle = ({String username, String domain});

final _handle = RegExp(
  r'^(?:acct:|@)?([^@\s/:]{1,128})@([A-Za-z0-9.-]+(?::[0-9]{1,5})?)$',
);

/// The handle [text] is, written `@ada@example.org`, `ada@example.org` or
/// `acct:ada@example.org`; null for anything else.
Handle? parseHandle(String text) {
  final match = _handle.firstMatch(text.trim());
  return match == null
      ? null
      : (username: match[1]!, domain: match[2]!.toLowerCase());
}

/// WebFinger's answer: [handle] is [actor], with a [page] for people.
Map<String, Object?> webFingerDocument(
  Handle handle, {
  required Uri actor,
  Uri? page,
}) => {
  'subject': 'acct:${handle.username}@${handle.domain}',
  'aliases': ['$actor', if (page != null) '$page'],
  'links': [
    {'rel': 'self', 'type': activityJson, 'href': '$actor'},
    if (page != null)
      {
        'rel': 'http://webfinger.net/rel/profile-page',
        'type': 'text/html',
        'href': '$page',
      },
  ],
};

/// The actor WebFinger's answer [document] names; null for none.
Uri? actorOfWebFinger(Map<String, Object?> document) {
  if (document['links'] case final List<Object?> links) {
    for (final link in links) {
      if (link
          case {
            'rel': 'self',
            'type': final String type,
            'href': final String href,
          }
          when isActivityType(type)) {
        return uriOf(href);
      }
    }
  }
  return null;
}

/// Whether [contentType] is ActivityPub's: a document of any other type was
/// not meant as one, and may be something a person uploaded.
bool isActivityType(String? contentType) {
  final [type, ...parameters] = [
    for (final part in (contentType ?? '').split(';'))
      part.trim().toLowerCase(),
  ];
  return type == activityJson ||
      (type == 'application/ld+json' &&
          parameters.any(
            (parameter) =>
                parameter.startsWith('profile=') &&
                parameter
                    .substring(8)
                    .replaceAll('"', '')
                    .split(' ')
                    .contains(activityStreamsContext),
          ));
}

/// What a server says of the software it runs (NodeInfo).
final class Software({
  required final String name,
  required final String version,

  /// Where its source is.
  final Uri? repository,
}) {
  /// Software called [name]: small letters, digits and hyphens alone.
  this {
    if (!RegExp(r'^[a-z0-9-]+$').hasMatch(name)) {
      throw ArgumentError.value(name, 'name', 'Not a NodeInfo name');
    }
  }
}

const _nodeInfo = 'http://nodeinfo.diaspora.software/ns/schema';

/// The versions of NodeInfo's schema told, the newest first.
const nodeInfoVersions = ['2.1', '2.0'];

/// Where NodeInfo's documents are, for `/.well-known/nodeinfo`.
Map<String, Object?> nodeInfoLinks(Uri origin) => {
  'links': [
    for (final version in nodeInfoVersions)
      {
        'rel': '$_nodeInfo/$version',
        'href': '${origin.resolve('/nodeinfo/$version')}',
      },
  ],
};

/// The media type of NodeInfo's document in [version].
String nodeInfoType(String version) =>
    'application/json; profile="$_nodeInfo/$version#"';

/// NodeInfo's document in [version].
Map<String, Object?> nodeInfoDocument(
  String version, {
  required Software software,
  required bool isOpenToSignUps,
  required ({int? total, int? month, int? halfYear}) usage,
}) => {
  'version': version,
  'software': {
    'name': software.name,
    'version': software.version,
    // 2.0 allows no more than the two.
    if (version != '2.0') 'repository': ?software.repository?.toString(),
  },
  'protocols': ['activitypub'],
  'services': {'inbound': <String>[], 'outbound': <String>[]},
  'openRegistrations': isOpenToSignUps,
  'usage': {
    'users': {
      'total': ?usage.total,
      'activeMonth': ?usage.month,
      'activeHalfyear': ?usage.halfYear,
    },
  },
  'metadata': <String, Object?>{},
};
