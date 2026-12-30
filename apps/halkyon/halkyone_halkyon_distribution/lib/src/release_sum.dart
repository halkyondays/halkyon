import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_halkyon_distribution/src/release_document.dart';
import 'package:halkyone_halkyon_distribution/src/release_source.dart';

/// Where an index answers for the hashes it vouches for:
/// `/sums/v1/<address>/<version>`.
const sumsPath = 'sums/v1';

/// An index somebody trusts to vouch for releases, as they write it into
/// their settings: its domain and the key it signs with,
/// `index.example+z6Mk…`, as Go's `GOSUMDB`.
final class IndexKey(final String host, final String multikey) {
  /// Reads [text]; throws a [FormatException] for anything else.
  factory parse(String text) {
    final [host, ...rest] = text.trim().split('+');
    if (rest.length != 1 ||
        StudysetAddress.tryParse('$host/s/any')?.host != host) {
      throw FormatException('No index with its key: $text');
    }
    return IndexKey(host, rest.single);
  }

  final Uint8List _publicKey = ed25519PublicKeyOf(multikey);

  @override
  String toString() => '$host+$multikey';
}

/// What an index vouches for: that release [version] of [address] had
/// [hash] when it first fetched it from the author's own instance.
final class const ReleaseSum({
  required final String index,
  required final StudysetAddress address,
  required final int version,
  required final String hash,

  /// The index's, over a line for what it is and each of the rest.
  required final Uint8List signature,
}) {
  /// Reads [text]; throws a [FormatException] for anything else.
  factory read(String text) {
    if (jsonDecode(text) case {
      'format': releaseFormat,
      'index': final String index,
      'address': final String address,
      'version': final int version,
      'hash': final String hash,
      'signature': final String signature,
    }) {
      if (StudysetAddress.tryParse(address) case final at?) {
        return ReleaseSum(
          index: index,
          address: at,
          version: version,
          hash: hash,
          signature: base64.decode(signature),
        );
      }
    }
    throw const FormatException('No sum of a release');
  }

  /// The sum the index at [index] signs with [keys].
  static Future<ReleaseSum> sign({
    required String index,
    required Ed25519KeyPair keys,
    required StudysetAddress address,
    required int version,
    required String hash,
  }) async => ReleaseSum(
    index: index,
    address: address,
    version: version,
    hash: hash,
    signature: await keys.sign(_signed(index, address, version, hash)),
  );

  static Uint8List _signed(
    String index,
    StudysetAddress address,
    int version,
    String hash,
  ) => utf8.encode(
    'halkyon studyset release\n$index\n$address\n$version\n$hash\n',
  );

  /// Whether [key]'s index signed this.
  Future<bool> isSignedBy(IndexKey key) async =>
      index == key.host &&
      await verifyEd25519(
        _signed(index, address, version, hash),
        signature: signature,
        publicKey: key._publicKey,
      );

  Map<String, Object?> toJson() => {
    'format': releaseFormat,
    'index': index,
    'address': '$address',
    'version': version,
    'hash': hash,
    'signature': base64.encode(signature),
  };
}

/// The hash the index of [key] vouches for release [version] of [address] by,
/// asked over [transport]. Throws a [SourceException] where it vouches for
/// none now, or what it says isn't signed by it.
Future<String> sumFrom(
  FederationTransport transport,
  IndexKey key,
  StudysetAddress address,
  int version,
) async {
  final uri = Uri.parse('https://${key.host}/$sumsPath/$address/$version');
  final body = await askHost(transport, uri);
  try {
    final sum = ReleaseSum.read(utf8.decode(body));
    if (sum.address == address &&
        sum.version == version &&
        await sum.isSignedBy(key)) {
      return sum.hash;
    }
  } on FormatException {
    // As one not signed.
  }
  throw SourceException(SourceFailure.unreadable, '$uri: not signed by it');
}
