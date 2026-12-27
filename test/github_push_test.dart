import 'dart:io';

import 'package:test/test.dart';

import '../tool/src/github_push.dart';

void main() {
  test('a push to GitHub, by any of the URLs git takes for it, leaves the '
      "checks to GitHub's CI", () {
    for (final url in [
      'git@github.com:halkyondays/halkyone.git',
      'git@github.com:someone/halkyon',
      'github.com:halkyondays/halkyone.git',
      'ssh://git@github.com/halkyondays/halkyone.git',
      'ssh://git@ssh.github.com:443/halkyondays/halkyone.git',
      'https://github.com/halkyondays/halkyone.git',
      'https://someone@github.com/someone/halkyon',
    ]) {
      expect(checkedOnGitHub(url), isTrue, reason: url);
    }
  });

  test('a push anywhere else runs them on the laptop, as does a URL it '
      "can't tell", () {
    for (final url in [
      'balthasar:project-halkyon/halkyon',
      '/home/someone/halkyon',
      '../halkyon',
      'file:///home/someone/halkyon',
      'git@code.halkyon.app:halkyondays/halkyone.git',
      'https://code.halkyon.app/halkyondays/halkyone.git',
      'https://github.com.example.org/halkyondays/halkyone.git',
      'https://example.org/github.com/halkyondays/halkyone.git',
      'git@notgithub.com:halkyondays/halkyone.git',
      'gh:halkyondays/halkyone.git',
      '',
    ]) {
      expect(checkedOnGitHub(url), isFalse, reason: url);
    }
  });

  test('the hook checks the signatures before it lets a push to GitHub go '
      'without the checks, and asks before the release commits and the '
      'checks', () {
    final hook = File('tool/pre-push').readAsStringSync();
    final signatures = hook.indexOf(r'tool/check_signatures.sh "$@"');
    final github = hook.indexOf(r'dart run tool/github_push.dart "$@"');
    final release = hook.indexOf(r'dart run tool/release_push.dart "$@"');
    final checks = hook.indexOf('exec dart run tool/check.dart');
    expect([signatures, github, release, checks], everyElement(isNonNegative));
    expect(signatures, lessThan(github));
    expect(github, lessThan(release));
    expect(release, lessThan(checks));
  });
}
