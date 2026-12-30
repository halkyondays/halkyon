import 'dart:convert';

import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:halkyone_halkyon_server/src/federation/rich_html.dart';
import 'package:test/test.dart';

String document(List<Map<String, Object?>> blocks) => jsonEncode({
  'formatVersion': 1,
  'editor': {
    'document': {'type': 'page', 'children': blocks},
  },
});

Map<String, Object?> block(
  String type,
  List<Object?> delta, {
  Map<String, Object?> data = const {},
  List<Object?> children = const [],
}) => {
  'type': type,
  'data': {
    ...data,
    'delta': [
      for (final piece in delta)
        if (piece is String) {'insert': piece} else piece,
    ],
  },
  if (children.isNotEmpty) 'children': children,
};

Map<String, Object?> marked(String text, Map<String, Object?> marks) => {
  'insert': text,
  'attributes': marks,
};

void main() {
  final page = Uri.parse('https://halkyon.example/s/japanese-x7k2/1');

  String written(
    List<Map<String, Object?>> blocks, {
    HtmlFor audience = HtmlFor.servers,
  }) => richToHtml(document(blocks), page: page, audience: audience);

  group('Rich text as HTML', () {
    test('has its blocks and marks, everything typed escaped', () {
      expect(
        written([
          block('heading', ['One'], data: {'level': 2}),
          block('paragraph', [
            '<b> & ',
            marked('bold', {'bold': true, 'italic': true}),
            marked('there', {'href': 'https://example.org/?a=1&b="2"'}),
          ]),
          block(
            'bulleted_list',
            ['a'],
            children: [
              block('numbered_list', ['b']),
            ],
          ),
          block('bulleted_list', ['c']),
          block('todo_list', ['d'], data: {'checked': true}),
          block('quote', ['q']),
          block('code', ['if (a < b)\n  c;']),
        ]),
        '<p><strong>One</strong></p>'
        '<p>&lt;b&gt; &amp; <strong><em>bold</em></strong>'
        '<a href="https://example.org/?a=1&amp;b=%222%22" '
        'rel="nofollow noopener noreferrer">there</a></p>'
        '<ul><li>a<ol><li>b</li></ol></li><li>c</li><li>☑ d</li></ul>'
        '<blockquote><p>q</p></blockquote>'
        '<pre><code>if (a &lt; b)\n  c;</code></pre>',
      );
    });

    test('keeps readings and formulas readable where they are plain text', () {
      final html = written([
        block('paragraph', [
          marked('漢字', {'ruby': 'かんじ'}),
          marked('x^2', {'math': true}),
        ]),
      ]);
      expect(cleanHtml(html), r'<p>漢字(かんじ)$x^2$</p>');
    });

    test('links only to the web', () {
      expect(
        written([
          block('paragraph', [
            marked('x', {'href': 'javascript:alert(1)'}),
            marked('y', {'href': 'asset:1'}),
          ]),
        ]),
        '<p>xy</p>',
      );
    });

    test("tells no other server what is hidden, the post's page does", () {
      final blocks = [
        block('spoiler', ['the answer']),
      ];
      expect(written(blocks), '<p><a href="$page">[Spoiler]</a></p>');
      expect(
        written(blocks, audience: HtmlFor.page),
        '<details><summary>Spoiler</summary><p>the answer</p></details>',
      );
    });

    test('is empty for what is none', () {
      for (final body in ['', '[]', '{"editor": 1}', 'no json']) {
        expect(
          richToHtml(body, page: page, audience: HtmlFor.page),
          isEmpty,
        );
      }
    });
  });

  group("Another server's HTML", () {
    ForeignText read(String html, {String? warning}) =>
        ForeignText.read(cleanHtml(html), warning: warning);

    List<Object?> blocksOf(ForeignText text) =>
        switch (jsonDecode(text.rich(maxBytes: 50000))) {
          {'editor': {'document': {'children': final List<Object?> blocks}}} =>
            blocks,
          _ => throw StateError('No rich text'),
        };

    test('becomes the blocks and marks the app has', () {
      expect(
        blocksOf(
          read(
            '<p>One <strong>two</strong><br>three '
            '<a href="https://example.org/">here</a></p>'
            '<ul><li>a<ul><li>b</li></ul></li></ul>'
            '<blockquote><p>q</p><p>r</p></blockquote>'
            '<pre><code>x &lt; y\n</code></pre>',
          ),
        ),
        [
          block('paragraph', [
            'One ',
            marked('two', {'bold': true}),
            '\n',
            'three ',
            marked('here', {'href': 'https://example.org/'}),
          ]),
          block(
            'bulleted_list',
            ['a'],
            children: [
              block('bulleted_list', ['b']),
            ],
          ),
          block(
            'quote',
            ['q'],
            children: [
              block('paragraph', ['r']),
            ],
          ),
          block('code', ['x < y']),
        ],
      );
    });

    test('loses the names a reply begins with, and no others', () {
      const ada =
          '<span class="h-card"><a href="https://h.example/@ada" '
          'class="u-url mention">@<span>ada</span></a></span>';
      expect(
        read('<p>$ada $ada <strong>Like</strong> $ada says</p>').plain,
        startsWith('Like @ada'),
      );
      expect(read('<p>$ada</p>').isEmpty, isTrue);
      expect(read('<p>@ada typed</p>').plain, '@ada typed');
    });

    test('says where its links lead once it is plain', () {
      expect(
        read(
          '<p>See <a href="https://a.example/x">this</a> or '
          '<a href="https://b.example/y">'
          '<span class="invisible">https://</span>b.example/y</a></p><p>.</p>',
        ).plain,
        'See this (https://a.example/x) or https://b.example/y\n.',
      );
    });

    test('is hidden behind its warning', () {
      expect(blocksOf(read('<p>It dies.</p><p>End</p>', warning: 'Film')), [
        block('paragraph', [
          marked('Film', {'bold': true}),
        ]),
        block('spoiler', ['It dies.\nEnd']),
      ]);
    });

    test('is never longer than it may be', () {
      final long = read('<p><b>${'ab ' * 30000}</b></p>');
      expect(long.plain.runes.length, closeTo(maxTextFromElsewhere, 1));
      expect(
        utf8.encode(long.rich(maxBytes: 50000)).length,
        lessThanOrEqualTo(50000),
      );
      final many = read('<p><b>a</b><i>b</i></p>' * 5000);
      expect(
        utf8.encode(many.rich(maxBytes: 50000)).length,
        lessThanOrEqualTo(50000),
      );
    });

    test('brings no script and no address but of the web', () {
      final json = read(
        '<p onclick="x()">a<script>evil()</script>'
        '<a href="javascript:evil()">b</a><img src=x onerror=evil()></p>',
      ).rich(maxBytes: 50000);
      expect(json, isNot(contains('evil')));
      expect(json, isNot(contains('onclick')));
    });

    test('has its first line for a title', () {
      expect(titleFrom('What is this?\nI wonder', 120), 'What is this?');
      expect(titleFrom('a' * 200, 120).length, 120);
    });
  });
}
