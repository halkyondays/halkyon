import 'dart:io';

import 'package:serverpod/serverpod.dart';

/// Whether [pod]'s instance federates, as its operator says (`FEDERATION`):
/// off where unset. Off, no other server is answered or told anything, and
/// no studyset has a page on the web.
bool federatesOn(Serverpod pod) =>
    _onPod[pod] ?? federationFrom(Platform.environment['FEDERATION']);

/// What [value] (`FEDERATION`) says, whatever its case: `on` or `off`, off
/// for none (unset or empty, as Compose passes an unset variable). Throws a
/// [StateError] for anything else.
bool federationFrom(String? value) =>
    switch ((value ?? '').trim().toLowerCase()) {
      'on' => true,
      'off' || '' => false,
      _ => throw StateError('FEDERATION is "$value": it is on or off.'),
    };

/// Puts [federates] in place of the operator's `FEDERATION` on [pod]: tests
/// do.
void useFederation(Serverpod pod, {required bool federates}) =>
    _onPod[pod] = federates;

final _onPod = Expando<bool>('Federation');

/// Where [pod]'s web server is reached, which every address of a studyset
/// or an actor starts with, for good: the instance's own domain, never the
/// account domain, as Mastodon and GoToSocial do (ADR 0005, rule 2).
Uri webOrigin(Serverpod pod) {
  final web = pod.config.webServer ?? pod.config.apiServer;
  final usual = web.publicScheme == 'https' ? 443 : 80;
  return Uri(
    scheme: web.publicScheme,
    host: web.publicHost,
    port: web.publicPort == usual ? null : web.publicPort,
  );
}

/// The page of the published studyset named [name].
Uri studysetPageUrl(Uri origin, String name) =>
    origin.replace(path: '/s/$name');
