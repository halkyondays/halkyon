import 'dart:math';

import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart';
import 'package:test/test.dart';

const _rel = 'target="_blank" rel="nofollow noopener noreferrer"';

const _elements = {
  'a', 'b', 'blockquote', 'br', 'code', 'del', 'em', 'i', 'li', 'ol', 'p', //
  'pre', 's', 'span', 'strong', 'sub', 'sup', 'u', 'ul',
};

const _classes = {
  'ellipsis', 'h-card', 'hashtag', 'invisible', 'mention', 'quote-inline', //
  'u-url',
};

/// Fails where a browser would find anything in [clean] that isn't allowed.
void expectSafe(String clean, {required String from}) {
  final page = parse('<body><main>$clean</main><footer></footer>');
  final main = page.querySelector('main')!;
  expect(
    page.body!.nodes.map((node) => node is Element ? node.localName : '$node'),
    ['main', 'footer'],
    reason: 'out of its place: $from',
  );
  for (final element in main.querySelectorAll('*')) {
    expect(_elements, contains(element.localName), reason: from);
    for (final MapEntry(:key, :value) in element.attributes.entries) {
      final isAllowed = switch (key) {
        'href' =>
          element.localName == 'a' && RegExp('^https?://[^/]').hasMatch(value),
        'class' => _classes.containsAll(value.split(' ')),
        'target' => value == '_blank',
        'rel' => value == 'nofollow noopener noreferrer',
        _ => false,
      };
      expect(isAllowed, isTrue, reason: '$key="$value" of $from');
    }
  }
}

void main() {
  test('a post of Mastodon keeps what it says and how', () {
    expect(
      cleanHtml(
        '<p><span class="h-card" translate="no"><a href="https://one.example'
        '/@ada" class="u-url mention">@<span>ada</span></a></span> '
        'R&amp;D &lt;3<br />see <a href="https://two.example/a?b=1&amp;c=2" '
        'rel="me" onclick="x()"><span class="invisible">https://</span>two'
        '</a></p><blockquote><p>So</p></blockquote>',
      ),
      '<p><span class="h-card"><a href="https://one.example/@ada" '
      'class="mention u-url" $_rel>@<span>ada</span></a></span> '
      'R&amp;D &lt;3<br>see <a href="https://two.example/a?b=1&amp;c=2" $_rel>'
      '<span class="invisible">https://</span>two</a></p>'
      '<blockquote><p>So</p></blockquote>',
    );
  });

  for (final (html, clean) in [
    ('a<script>alert(1)</script>b', 'ab'),
    ('a<SCRIPT\n>alert("</scripty>")</Script >b', 'ab'),
    ('a<script>alert(1)', 'a'),
    ('a<style>*{display:none}</style>b', 'ab'),
    ('a<svg><script>x</script><a href="https://x.example">y</a></svg>b', 'ab'),
    ('<iframe src="https://x.example"></iframe>a', 'a'),
    ('<img src=x onerror=alert(1)>a', 'a'),
    ('<p onclick="alert(1)" style="position:fixed" id="top">a</p>', '<p>a</p>'),
    ('<form action="https://x.example"><input name=a>a</form>', 'a'),
    ('<!-- <b> --><b>a</b><!-- never closed <i>b', '<b>a</b>'),
    ('<!doctype html><?php x ?>a</>b', 'ab'),
    ('<b title="a>b" <i>c', '<b>c</b>'),
    ('a<b title="never closed>c', 'a'),
    (
      '1 < 2 > 0 & &copy; &#8212; &bogus',
      '1 &lt; 2 &gt; 0 &amp; &copy; '
          '&#8212; &amp;bogus',
    ),
    ('<b><i>a</b>b</i></p>c', '<b><i>a</i></b>bc'),
    ('<p>a<p>b', '<p>a</p><p>b</p>'),
    ('<h1>a</h1><div>b</div>', '<p>a</p><p>b</p>'),
    (
      '<span class="mention fixed inset-0">a</span>',
      '<span class="mention">a</span>',
    ),
    ('a\u0000\u0008b', 'ab'),
    ('', ''),
  ]) {
    test('$html is shown as $clean', () => expect(cleanHtml(html), clean));
  }

  test('a link leads to the web or nowhere', () {
    for (final href in [
      'javascript:alert(1)',
      ' JaVaScRiPt:alert(1)',
      'java\tscript:alert(1)',
      'java&#115;cript:alert(1)',
      'javascript&#x3a;alert(1)',
      'javascript&colon;alert(1)',
      '&#1;javascript:alert(1)',
      'data:text/html,<script>alert(1)</script>',
      'vbscript:x',
      'file:///etc/passwd',
      'intent://x#Intent;end',
      '/settings/delete',
      '//x.example/a',
      'https:',
      'https://bank.example@x.example/',
      '&#xd800;',
      'https://x.example/${'a' * 3000}',
      '',
    ]) {
      expect(cleanHtml('<a href="$href">a</a>'), 'a', reason: href);
    }
    expect(
      cleanHtml(
        '<a href=\'https://x.example/"onmouseover="alert(1)\'>a</a>',
      ),
      allOf(startsWith('<a href="https://x.example/%22'), endsWith('>a</a>')),
    );
    // The first of two counts, as in a browser.
    expect(
      cleanHtml('<a href="javascript:x" href="https://x.example">a</a>'),
      'a',
    );
  });

  test('however it is written, a browser finds only what is allowed', () {
    final random = Random(20261229);
    const pieces = [
      '<', '>', '/', '"', "'", '=', ' ', '&', ';', '<!--', '-->', '--!>', //
      '<![CDATA[', ']]>', '<p>', '</p>', '<b>', '</b>', '<a href=', '</a>',
      '"https://x.example/"', 'javascript:alert(1)', ' onclick=x', '<svg>',
      '</svg>', '<math>', '<mtext>', '<style>', '</style>', '<script>',
      '</script>', '<table>', '<td>', '</table>', '<li>', '<ul>', '</ul>',
      '<pre>', '<noscript>', '</noscript>', '<title>', '</title>', '<select>',
      '<option>', '<template>', '</template>', '<img src=x onerror=x>',
      '<plaintext>', '</main>', '</body>', '<form>', '<blockquote>', '<br>',
      '<span class="mention x">', '</span>', '&lt;', '&#60;', '&quot;', 'a',
      '\u0000', '\n', '\ud83d', '\ude00', '<b\u0000', '<div', '&#xd800;',
      '<code>', '</code>', '<h1>', '</br>', '<textarea>', '</textarea>',
    ];
    for (var i = 0; i < 4000; i++) {
      final html = [
        for (var j = random.nextInt(24); j >= 0; j--)
          pieces[random.nextInt(pieces.length)],
      ].join();
      expectSafe(cleanHtml(html), from: html);
    }
  });

  test('no markup takes long, however it is nested', () {
    String filled(String piece) => piece * (100000 ~/ piece.length);
    for (final html in [
      for (final piece in const [
        '<div>', '<b>', '<a><div>', '<b><i><p></b></i>', '<', '<!--', '</p>', //
        '<table><tr><b>', '<script>', '&', '&#', '<a href="', "<a b='", '<a ',
        '<svg></svg>', '</script', '<ul><li>', '=', ' ',
      ])
        filled(piece),
      '<a ${filled('a = ')}',
      '<a${filled(' ')}',
      '<a href="${filled('&#58;')}">',
    ]) {
      final watch = Stopwatch()..start();
      final clean = cleanHtml(html);
      expect(
        watch.elapsedMilliseconds,
        lessThan(1000),
        reason: html.substring(0, 20),
      );
      expect(clean.length, lessThan(10 * html.length + 1000));
    }
    expect(
      '<b>'.allMatches(cleanHtml(filled('<b>'))),
      hasLength(lessThanOrEqualTo(32)),
    );
  });

  test('what is too long is cut, never through a character', () {
    expect(cleanHtml('<p>Hello</p>', maxLength: 5), '<p>He</p>');
    expect(cleanHtml('a\u{1f600}', maxLength: 2), 'a');
    expect(cleanHtml('a', maxLength: 0), '');
  });

  test('an object gives its HTML clean', () {
    const note = ApObject({'content': '<p>a<script>b</script>', 'name': 1});
    expect(note.html('content'), '<p>a</p>');
    expect(note.html('name'), null);
    expect(note.html('summary'), null);
  });
}
