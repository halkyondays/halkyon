@TestOn('browser')
library;

import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:halkyone_passkey_page/ask_browser.dart';
import 'package:halkyone_passkey_page/hand_off.dart';
import 'package:test/test.dart';
import 'package:web/web.dart';

/// The browser's passkeys asked from the page, in a real browser whose
/// `navigator.credentials` answers as each test says: no test can touch a
/// real password manager.
void main() {
  final container = window.navigator.credentials as JSObject;
  final prf = Uint8List.fromList(List.filled(32, 7));

  tearDown(() {
    container
      ..delete('create'.toJS)
      ..delete('get'.toJS);
  });

  JSObject object(Map<String, JSAny?> fields) {
    final made = JSObject();
    fields.forEach((name, value) => made.setProperty(name.toJS, value));
    return made;
  }

  JSAny bytes(List<int> of) => Uint8List.fromList(of).buffer.toJS;

  /// A credential with [response], whose PRF output is [first] if there is one.
  JSObject credential(Map<String, JSAny?> response, {Uint8List? first}) =>
      object({
        'rawId': bytes([1, 2]),
        'authenticatorAttachment': 'platform'.toJS,
        'response': object(response),
        'getClientExtensionResults': (() => object({
          if (first != null)
            'prf': object({
              'results': object({'first': bytes(first)}),
            }),
        })).toJS,
      });

  JSObject made({Uint8List? first}) => credential({
    'clientDataJSON': bytes([3]),
    'attestationObject': bytes([4]),
    'getTransports': (() => ['internal'.toJS].toJS).toJS,
  }, first: first);

  JSObject got({Uint8List? first}) => credential({
    'clientDataJSON': bytes([3]),
    'authenticatorData': bytes([5]),
    'signature': bytes([6]),
    'userHandle': null,
  }, first: first);

  /// `navigator.credentials`' [method] answering with [answer], what it was
  /// asked kept in the list.
  List<JSObject> answering(String method, JSObject? Function() answer) {
    final asked = <JSObject>[];
    container[method] = ((JSObject options) {
      asked.add(options['publicKey']! as JSObject);
      return Future<JSAny?>(answer).toJS;
    }).toJS;
    return asked;
  }

  final salts = {
    'prf': {
      'eval': {
        'first': toBase64Url([9]),
      },
    },
  };
  final creation = <String, Object?>{
    'challenge': toBase64Url([8]),
    'rp': {'id': 'halkyon.li', 'name': 'Halkyon'},
    'user': {
      'id': toBase64Url([7]),
      'name': 'ada',
      'displayName': 'ada',
    },
    'extensions': salts,
  };
  final request = <String, Object?>{
    'challenge': toBase64Url([8]),
    'rpId': 'halkyon.li',
    'extensions': salts,
  };

  Object? prfOf(HandBack handBack) {
    final response = jsonDecode((handBack as HandBackAnswer).responseJson);
    return (((response as Map)['clientExtensionResults'] as Map)['prf']
        as Map)['results'];
  }

  TypeMatcher<HandBackRefused> refused(HandBackRefusal reason) =>
      isA<HandBackRefused>().having((it) => it.reason, 'reason', reason);

  test('the browser the tests run in has passkeys', () {
    expect(browserHasPasskeys, isTrue);
  });

  test('a sign-in gives the answer and its PRF output', () async {
    final asked = answering('get', () => got(first: prf));

    final answer = await askBrowser(HandOffKind.get, request);

    expect(prfOf(answer), {'first': toBase64Url(prf)});
    expect((asked.single['rpId']! as JSString).toDart, 'halkyon.li');
    expect(asked.single['challenge'].isA<JSUint8Array>(), isTrue);
  });

  test('a passkey made with its PRF output is not asked again', () async {
    final asked = answering('get', () => got(first: prf));
    answering('create', () => made(first: prf));

    final answer = await askBrowser(HandOffKind.create, creation);

    expect(prfOf(answer), {'first': toBase64Url(prf)});
    expect(asked, isEmpty);
  });

  test('a passkey made without its PRF output is asked for it', () async {
    final asked = answering('get', () => got(first: prf));
    answering('create', made);

    final answer = await askBrowser(HandOffKind.create, creation);

    expect(prfOf(answer), {'first': toBase64Url(prf)});
    expect(asked, hasLength(1));
  });

  test('a password manager that never gives PRF is refused', () async {
    answering('get', got);
    answering('create', made);

    expect(
      await askBrowser(HandOffKind.create, creation),
      refused(HandBackRefusal.noPrf),
    );
  });

  test('no passkey given is a cancelled ask', () async {
    answering('get', () => null);

    expect(
      await askBrowser(HandOffKind.get, request),
      refused(HandBackRefusal.cancelled),
    );
  });

  for (final (name, reason) in [
    ('NotAllowedError', HandBackRefusal.cancelled),
    ('AbortError', HandBackRefusal.cancelled),
    ('NotSupportedError', HandBackRefusal.unsupported),
    ('SecurityError', HandBackRefusal.failed),
  ]) {
    test('$name is said as ${reason.name}', () async {
      container['get'] = ((JSObject _) => _rejected(
        DOMException('why', name),
      )).toJS;

      expect(await askBrowser(HandOffKind.get, request), refused(reason));
    });
  }
}

/// A promise rejected with [error] itself, as a browser rejects.
JSPromise<JSAny?> _rejected(JSObject error) =>
    (globalContext['Promise']! as JSObject).callMethod('reject'.toJS, error);
