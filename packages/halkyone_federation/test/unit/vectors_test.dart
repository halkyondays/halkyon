import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_federation/src/crypto/base58.dart';
import 'package:halkyone_federation/src/signatures/cavage.dart';
import 'package:halkyone_federation/src/signatures/digests.dart';
import 'package:halkyone_federation/src/signatures/rfc9421.dart';
import 'package:test/test.dart';

import '../support/cavage_vectors.dart';

/// The specifications' own examples, which other servers are held to too.
void main() {
  final body = utf8.encode('{"hello": "world"}');

  group('draft-cavage-12, appendix C', () {
    final request = HttpMessage(
      method: 'POST',
      uri: Uri.parse('https://example.com/foo?param=value&pet=dog'),
      headers: const {
        'Host': 'example.com',
        'Date': 'Sun, 05 Jan 2014 21:31:40 GMT',
        'Content-Type': 'application/json',
        'Digest': 'SHA-256=X48E9qOokqqrvdts8nOJRJN3OWDUoyWxBf7kbu9DBPE=',
        'Content-Length': '18',
      },
      body: body,
    );
    final publicKey = RsaPublicKey.fromPem(cavagePublicPem, minBits: 1024);

    test('the digest is the one given', () {
      expect(digestOf(body), request.headers['digest']);
      expect(isDigestOf(request.headers['digest']!, body), isTrue);
    });

    for (final (name, headers, expected) in [
      ('C.1, the date alone', 'date', cavageDefaultSignature),
      ('C.2, basic', '(request-target) host date', cavageBasicSignature),
    ]) {
      test('$name: read, checked and made', () {
        final signature = cavageSignatureOf(
          request.withHeaders({
            'signature':
                'keyId="Test",algorithm="rsa-sha256",headers="$headers",'
                'signature="$expected"',
          }),
        )!;
        expect(signature.isBy(publicKey), isTrue);
        expect(
          base64.encode(
            RsaKeyPair.fromPem(
              cavagePrivatePem,
            ).sign(utf8.encode(signature.base)),
          ),
          expected,
        );
      });
    }

    test('a changed byte is not signed', () {
      final signature = cavageSignatureOf(
        request.withHeaders({
          'date': 'Sun, 05 Jan 2014 21:31:41 GMT',
          'signature': 'keyId="Test",signature="$cavageDefaultSignature"',
        }),
      )!;
      expect(signature.isBy(publicKey), isFalse);
    });

    test('a key of 1024 bits is refused unless allowed', () {
      expect(
        () => RsaPublicKey.fromPem(cavagePublicPem),
        throwsFormatException,
      );
    });
  });

  test(
    'RFC 9421, appendix B.2.6: the signature base, and its signature',
    () async {
      const header =
          'sig-b26=("date" "@method" "@path" "@authority" "content-type" '
          '"content-length");created=1618884473;keyid="test-key-ed25519"';
      final request = HttpMessage(
        method: 'POST',
        uri: Uri.parse('https://example.com/foo?param=Value&Pet=dog'),
        headers: const {
          'Host': 'example.com',
          'Date': 'Tue, 20 Apr 2021 02:07:55 GMT',
          'Content-Type': 'application/json',
          'Content-Length': '18',
        },
        body: body,
      );
      final base = rfc9421Base(request, signatureInputsOf(header)['sig-b26']!)!;
      expect(
        base,
        '"date": Tue, 20 Apr 2021 02:07:55 GMT\n'
        '"@method": POST\n'
        '"@path": /foo\n'
        '"@authority": example.com\n'
        '"content-type": application/json\n'
        '"content-length": 18\n'
        '"@signature-params": ("date" "@method" "@path" "@authority" '
        '"content-type" "content-length");created=1618884473;'
        'keyid="test-key-ed25519"',
      );
      expect(
        await verifyEd25519(
          utf8.encode(base),
          signature: base64.decode(
            'wqcAqbmYJ2ji2glfAMaRy4gruYYnx2nEFN2HN6jrnDnQCK1u02Gb04v9EDgwUPiu'
            '4A0w6vuQv5lIp5WPpBKRCw==',
          ),
          publicKey: Uint8List.fromList(
            base64Url.decode('JrQLj5P_89iXES9-vFgrIy29clF9CC_oPPsw3c5D0bs='),
          ),
        ),
        isTrue,
      );
    },
  );

  test('RFC 9530: the content digest', () {
    expect(
      contentDigestOf(body),
      'sha-256=:X48E9qOokqqrvdts8nOJRJN3OWDUoyWxBf7kbu9DBPE=:',
    );
    expect(
      isContentDigestOf(
        'sha-512=:WZDPaVn/7XgHaAy8pmojAkGWoRx2UFChF41A2svX+TaPm+AbwAgBWnrIi'
        'Yllu7BNNyealdVLvRwEmTHWXvJwew==:',
        body,
      ),
      isTrue,
    );
  });

  group('FEP-8b32, eddsa-jcs-2022', () {
    const contexts = [
      'https://www.w3.org/ns/activitystreams',
      'https://w3id.org/security/data-integrity/v2',
    ];
    const document = <String, Object?>{
      '@context': contexts,
      'id': 'https://server.example/activities/1',
      'type': 'Create',
      'actor': 'https://server.example/users/alice',
      'object': <String, Object?>{
        'id': 'https://server.example/objects/1',
        'type': 'Note',
        'attributedTo': 'https://server.example/users/alice',
        'content': 'Hello world',
        'location': <String, Object?>{
          'type': 'Place',
          'longitude': -71.184902,
          'latitude': 25.273962,
        },
      },
    };
    const proofValue =
        'z42ffGu6AUKPCFcFPiabmUvnGLPJzC7e4DGWC52NUasSSH37UMa9c58tdgVszUcZfyt'
        'xa4fQ5TYHaJENCxUDe9SdL';
    final now = DateTime.utc(2023, 2, 24, 23, 36, 38);
    final publicKey = ed25519PublicKeyOf(
      'z6MkrJVnaZkeFzdQyMZu1cgjg7k1pZZ6pvBQ7XJPt4swbTQ2',
    );
    // The secret key after its own multicodec, two bytes.
    final seed = multibaseDecode(
      'z3u2en7t5LR2WtQH5PfFqMqwVHBeXouLzo6haApm8XHqvjxq',
    ).sublist(2);

    test('the proof made is the one given, byte for byte', () async {
      final signed = await withProof(
        document,
        verificationMethod: Uri.parse(
          'https://server.example/users/alice#ed25519-key',
        ),
        key: await Ed25519KeyPair.fromSeed(seed),
        now: now,
      );
      expect(
        (signed['proof']! as Map<String, Object?>)['proofValue'],
        proofValue,
      );
      expect(
        await isProofValid(signed, publicKey: publicKey, now: now),
        isTrue,
      );
      expect(
        await isProofValid(
          {...signed, 'type': 'Update'},
          publicKey: publicKey,
          now: now,
        ),
        isFalse,
      );
    });

    test('a proof that has expired counts no more', () async {
      final signed = await withProof(
        document,
        verificationMethod: Uri.parse('https://server.example/key'),
        key: await Ed25519KeyPair.fromSeed(seed),
        now: now,
      );
      final expired = {
        ...signed,
        'proof': {
          ...signed['proof']! as Map<String, Object?>,
          'expires': '2023-01-01T00:00:00Z',
        },
      };
      expect(
        await isProofValid(expired, publicKey: publicKey, now: now),
        isFalse,
      );
    });
  });

  test('RFC 8785: numbers, keys and text in their canonical form', () {
    expect(
      canonicalJson(
        jsonDecode(
          '{"numbers":[333333333.33333329,1E30,4.50,2e-3,0.000000000000000000'
          r'000000001],"string":"\u20ac$\u000F\u000aA\u0027\u0042\u0022\u005c\\'
          r'\"\/","literals":[null,true,false]}',
        ),
      ),
      '{"literals":[null,true,false],"numbers":[333333333.3333333,1e+30,4.5,'
      r'0.002,1e-27],"string":"€$\u000f\nA'
      "'"
      r'B\"\\\\\"/"}',
    );
    expect(
      canonicalJson(jsonDecode('[1.0,-0.0,1e20,9007199254740993]')),
      '[1,0,100000000000000000000,9007199254740992]',
    );
    expect(
      canonicalJson({
        '\u20ac': 1,
        '\r': 2,
        '\ufb33': 3,
        '1': 4,
        '\u{1F600}': 5,
        '\u0080': 6,
        '\u00f6': 7,
      }),
      '{"\\r":2,"1":4,"\u0080":6,"\u00f6":7,"\u20ac":1,'
      '"\u{1F600}":5,"\ufb33":3}',
    );
  });
}
