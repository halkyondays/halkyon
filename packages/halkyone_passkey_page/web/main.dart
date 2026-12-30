// The instance's passkey page (Halkyon's ADR 0077, D6, D11), compiled to
// JavaScript and served by the server beside the page it runs in, whose texts
// it writes in the visitor's language as the `<main>`'s data
// attributes. It reads the app's hand-off from the address's fragment, takes
// it out of the address, asks the browser's passkeys at the person's click,
// and posts the answer, sealed to the app, to the app's loopback port.
import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:halkyone_passkey_page/ask_browser.dart';
import 'package:halkyone_passkey_page/hand_off.dart';
import 'package:halkyone_passkey_page/page_seal.dart';
import 'package:web/web.dart';

void main() {
  final page = document.querySelector('main');
  final status = document.getElementById('status');
  final found = document.getElementById('go');
  if (page == null || status == null || !found.isA<HTMLButtonElement>()) {
    return;
  }
  final button = found! as HTMLButtonElement;
  String text(String name) => page.getAttribute('data-$name') ?? '';

  final HandOff handOff;
  try {
    handOff = HandOff.ofFragment(window.location.hash.replaceFirst('#', ''));
  } on FormatException {
    status.textContent = text('wrong');
    return;
  }
  // the hand-off leaves the address, so the browser's history keeps none
  window.history.replaceState(null, '', pagePath);
  status.textContent = text('ready');
  button
    ..removeAttribute('hidden')
    ..onClick.first.then((_) async {
      button.disabled = true;
      status.textContent = text('working');
      final handBack = await askBrowser(handOff.kind, handOff.options);
      status.textContent = text('sending');
      final sealed = await sealHandBack(
        handOff.publicKey,
        handOff.state,
        handBack.toBytes(),
      );
      _post(handOff, sealed);
    }).ignore();
}

/// Posts [sealed] to the app's loopback port as a form: a navigation, which
/// no browser asks the person about, where a fetch to a loopback address is.
void _post(HandOff handOff, Uint8List sealed) {
  final form = HTMLFormElement()
    ..method = 'post'
    ..action = handOff.loopback.toString();
  for (final (name, value) in [
    ('state', handOff.state),
    ('box', toBase64Url(sealed)),
  ]) {
    form.append(
      HTMLInputElement()
        ..type = 'hidden'
        ..name = name
        ..value = value,
    );
  }
  document.body!.append(form);
  form.submit();
}
