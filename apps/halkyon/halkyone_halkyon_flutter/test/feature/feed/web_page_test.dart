import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/web_page.dart';

/// Whether a post is about the page being read (ADR 0050).
void main() {
  const page = 'https://news.example/a/b?id=1&lang=de';

  test('one page has many addresses', () {
    for (final other in [
      'http://www.NEWS.example/a/b/?lang=de&id=1',
      'https://news.example/a/b?id=1&utm_source=x&lang=de&fbclid=y#part',
    ]) {
      expect(isSamePage(page, other), isTrue, reason: other);
    }
    expect(isSamePage('https://a.example', 'https://a.example/'), isTrue);
  });

  test('others are other pages', () {
    for (final other in [
      'https://news.example/a/b',
      'https://news.example/a/b?id=2&lang=de',
      'https://news.example/a/B?id=1&lang=de',
      'https://blog.news.example/a/b?id=1&lang=de',
      'https://news.example:8443/a/b?id=1&lang=de',
      'mailto:news.example',
      'https://news.example/a/b?id=%FF',
      '',
    ]) {
      expect(isSamePage(page, other), isFalse, reason: other);
      expect(isSamePage(other, page), isFalse, reason: other);
    }
    expect(isSamePage('', ''), isFalse);
  });
}
