import 'dart:convert';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;

// The rich text of discussions as other servers write and read it, HTML. The
// names of its blocks and marks are the app's (`halkyone_content`'s
// `content_blocks.dart`, which would bring the encryption with it here).

/// How many characters of a post from elsewhere are kept at most.
const maxTextFromElsewhere = 10000;

/// How rich text becomes HTML, and what can't.
enum HtmlFor() {
  /// Other servers: hidden text, which few of them could hide, is left out for
  /// a link to the post's page.
  servers,

  /// The post's own page, where hidden text opens on a click.
  page,
}

/// [body], rich text's JSON, as HTML with everything typed escaped; empty for
/// what isn't rich text. [page] is where the post can be read in full.
String richToHtml(String body, {required Uri page, required HtmlFor audience}) {
  final Object? json;
  try {
    json = jsonDecode(body);
  } on FormatException {
    return '';
  }
  return switch (json) {
    {'editor': {'document': {'children': final List<Object?> blocks}}} =>
      _Writer(page, audience).blocks(blocks),
    _ => '',
  };
}

/// [text], as somebody typed it, as HTML: a paragraph with its lines.
String plainToHtml(String text) =>
    '<p>${_escaped(text.trim()).replaceAll('\n', '<br>')}</p>';

String _escaped(String text) =>
    const HtmlEscape(HtmlEscapeMode.attribute).convert(text);

/// Deeper than this, only the text stays.
const _maxDepth = 20;

final class _Writer(final Uri _page, final HtmlFor _audience) {
  String blocks(List<Object?> blocks, [int depth = 0]) {
    final out = StringBuffer();
    String? list;
    for (final block in blocks) {
      if (block is! Map<String, Object?>) {
        continue;
      }
      final tag = switch (block['type']) {
        'bulleted_list' || 'todo_list' => 'ul',
        'numbered_list' => 'ol',
        _ => null,
      };
      if (tag != list) {
        out.write(
          [if (list != null) '</$list>', if (tag != null) '<$tag>'].join(),
        );
        list = tag;
      }
      out.write(_block(block, depth));
    }
    if (list != null) {
      out.write('</$list>');
    }
    return '$out';
  }

  String _block(Map<String, Object?> block, int depth) {
    final data = switch (block['data']) {
      final Map<String, Object?> data => data,
      _ => const <String, Object?>{},
    };
    final text = _line(data['delta']);
    final inside = switch (block['children']) {
      final List<Object?> children when depth < _maxDepth => blocks(
        children,
        depth + 1,
      ),
      _ => '',
    };
    return switch (block['type']) {
      'heading' => '<p><strong>$text</strong></p>$inside',
      'bulleted_list' || 'numbered_list' => '<li>$text$inside</li>',
      'todo_list' =>
        '<li>${data['checked'] == true ? '☑' : '☐'} $text$inside</li>',
      'quote' => '<blockquote>${_paragraph(text)}$inside</blockquote>',
      'divider' => '<p>⁂</p>',
      'code' => '<pre><code>${_escaped(_plain(data['delta']))}</code></pre>',
      'math' => switch (data['formula']) {
        final String formula when formula.trim().isNotEmpty =>
          '<p>\$\$${_escaped(formula.trim())}\$\$</p>',
        _ => '',
      },
      'callout' =>
        '<blockquote>${switch (data['title']) {
          final String title when title.trim().isNotEmpty => '<p><strong>${_escaped(title.trim())}</strong></p>',
          _ => '',
        }}$inside</blockquote>',
      'spoiler' => switch (_audience) {
        HtmlFor.page =>
          '<details><summary>Spoiler</summary><p>$text</p></details>',
        HtmlFor.servers =>
          '<p><a href="${_escaped('$_page')}">[Spoiler]</a></p>',
      },
      'youtube' => switch (data['video']) {
        final String video when RegExp(r'^[\w-]{11}$').hasMatch(video) =>
          '<p>${_link('https://www.youtube.com/watch?v=$video', switch (data['caption']) {
            final String caption when caption.trim().isNotEmpty => _escaped(caption.trim()),
            _ => 'YouTube',
          })}</p>',
        _ => '',
      },
      _ => '${_paragraph(text)}$inside',
    };
  }

  static String _paragraph(String text) => text.isEmpty ? '' : '<p>$text</p>';

  static String _plain(Object? delta) => [
    if (delta is List<Object?>)
      for (final piece in delta)
        if (piece case {'insert': final String text}) text,
  ].join();

  static String _line(Object? delta) => [
    if (delta is List<Object?>)
      for (final piece in delta)
        if (piece case {'insert': final String text})
          _marked(text, switch (piece['attributes']) {
            final Map<String, Object?> marks => marks,
            _ => const {},
          }),
  ].join();

  static String _marked(String text, Map<String, Object?> marks) {
    if (marks['math'] == true) {
      return '\$${_escaped(text)}\$';
    }
    var html = _escaped(text).replaceAll('\n', '<br>');
    if (marks['ruby'] case final String reading when reading.isNotEmpty) {
      // In brackets where it can't be shown above.
      html =
          '<ruby>$html<rp>(</rp><rt>${_escaped(reading)}</rt><rp>)</rp></ruby>';
    }
    for (final (mark, tag) in const [
      ('code', 'code'),
      ('superscript', 'sup'),
      ('subscript', 'sub'),
      ('underline', 'u'),
      ('strikethrough', 'del'),
      ('italic', 'em'),
      ('bold', 'strong'),
    ]) {
      if (marks[mark] == true) {
        html = '<$tag>$html</$tag>';
      }
    }
    return switch (marks['href']) {
      final String target => _link(target, html),
      _ => html,
    };
  }

  static String _link(String target, String html) =>
      switch (Uri.tryParse(target)) {
        final uri?
            when (uri.isScheme('https') || uri.isScheme('http')) &&
                uri.host.isNotEmpty =>
          '<a href="${_escaped('$uri')}" rel="nofollow noopener noreferrer">'
              '$html</a>',
        _ => html,
      };
}

/// What a post from elsewhere says.
final class ForeignText._(final List<Map<String, Object?>> _blocks) {
  /// Reads [clean], HTML another server's post says, already made safe
  /// (`ApObject.html`), without the names of whom it answers it begins with.
  /// Behind [warning], if it has one, its text is hidden until it is opened.
  factory read(
    String clean, {
    String? warning,
    List<({Uri url, String? name})> attachments = const [],
  }) {
    final fragment = html.parseFragment(clean);
    _dropNames(fragment);
    var blocks = _Reader().blocks(fragment.nodes);
    if (warning != null) {
      final hidden = blocks
          .map(_textOf)
          .where((it) => it.isNotEmpty)
          .join('\n');
      blocks = [
        _textBlock('paragraph', [
          {
            'insert': warning,
            'attributes': {'bold': true},
          },
        ]),
        if (hidden.isNotEmpty)
          _textBlock('spoiler', [
            {'insert': hidden},
          ]),
      ];
    }
    return ForeignText._([
      ...blocks,
      for (final (:url, :name) in attachments)
        _textBlock('paragraph', [
          {
            'insert': name ?? '$url',
            'attributes': {'href': '$url'},
          },
        ]),
    ]);
  }

  /// Its text without its formatting, a line per block, as a comment has it.
  late final String plain = firstCharacters(
    _blocks.map(_textOf).where((line) => line.isNotEmpty).join('\n'),
    maxTextFromElsewhere,
  );

  bool get isEmpty => plain.isEmpty;

  /// As the app's rich text, its JSON at most [maxBytes] long, no less than
  /// 50 000: without its formatting where it would be longer.
  String rich({required int maxBytes}) {
    final json = _document(_blocks);
    return utf8.encode(json).length <= maxBytes
        ? json
        : _document([
            _textBlock('paragraph', [
              if (plain.isNotEmpty) {'insert': plain},
            ]),
          ]);
  }

  static String _document(List<Map<String, Object?>> blocks) => jsonEncode({
    'formatVersion': 1,
    'editor': {
      'document': {'type': 'page', 'children': blocks},
    },
  });

  static String _textOf(Map<String, Object?> block) => [
    [
      if (block case {'data': {'delta': final List<Object?> delta}})
        for (final piece in delta)
          if (piece case {'insert': final String text})
            switch (piece) {
              // Where a link leads is lost without its formatting.
              {'attributes': {'href': final String target}}
                  when !text.contains(target) && !target.contains(text) =>
                '$text ($target)',
              _ => text,
            },
    ].join().trim(),
    if (block case {'children': final List<Object?> children})
      for (final child in children) _textOf(child! as Map<String, Object?>),
  ].where((line) => line.isNotEmpty).join('\n');

  /// Takes the mentions off [node]'s beginning: Mastodon has whoever answers
  /// name everybody they answer first.
  static void _dropNames(dom.Node node) {
    while (node.nodes.isNotEmpty) {
      final first = node.nodes.first;
      if (first is dom.Text) {
        if (first.text.trim().isEmpty) {
          first.remove();
          continue;
        }
        first.text = first.text.trimLeft();
        return;
      }
      if (first is! dom.Element) {
        first.remove();
        continue;
      }
      if (first.classes.any(const {'mention', 'h-card'}.contains) &&
          first.text.trim().startsWith('@')) {
        first.remove();
        continue;
      }
      if (const {'p', 'span'}.contains(first.localName) &&
          first.nodes.isNotEmpty) {
        _dropNames(first);
        if (first.nodes.isEmpty) {
          first.remove();
          continue;
        }
      }
      return;
    }
  }
}

/// The first [length] characters of [text], none cut in two.
String firstCharacters(String text, int length) {
  final characters = text.runes;
  return characters.length <= length
      ? text
      : '${String.fromCharCodes(characters.take(length - 1)).trimRight()}…';
}

/// Where the links in [clean], another server's HTML made safe, lead, in
/// their order.
List<String> linksIn(String clean) => [
  for (final link in html.parseFragment(clean).querySelectorAll('a'))
    ?link.attributes['href'],
];

/// [text]'s first line as a question's title, at most [length] characters.
String titleFrom(String text, int length) =>
    firstCharacters(text.trim().split('\n').first.trim(), length);

Map<String, Object?> _textBlock(
  String type,
  List<Map<String, Object?>> delta, {
  List<Map<String, Object?>> children = const [],
}) => {
  'type': type,
  'data': {'delta': delta},
  if (children.isNotEmpty) 'children': children,
};

final class _Reader() {
  static const _marks = {
    'b': 'bold',
    'strong': 'bold',
    'i': 'italic',
    'em': 'italic',
    'u': 'underline',
    's': 'strikethrough',
    'del': 'strikethrough',
    'code': 'code',
    'sup': 'superscript',
    'sub': 'subscript',
  };

  static const _blocks = {'p', 'blockquote', 'pre', 'ul', 'ol', 'li'};

  List<Map<String, Object?>> blocks(List<dom.Node> nodes) {
    final blocks = <Map<String, Object?>>[];
    var line = <dom.Node>[];
    void endLine() {
      final delta = _delta(line);
      if (delta.isNotEmpty) {
        blocks.add(_textBlock('paragraph', delta));
      }
      line = [];
    }

    for (final node in nodes) {
      if (node is dom.Element && _blocks.contains(node.localName)) {
        endLine();
        blocks.addAll(_block(node));
      } else {
        line.add(node);
      }
    }
    endLine();
    return blocks;
  }

  List<Map<String, Object?>> _block(dom.Element element) {
    switch (element.localName) {
      case 'pre':
        final code = element.text.replaceFirst(RegExp(r'\n$'), '');
        return [
          if (code.trim().isNotEmpty)
            _textBlock('code', [
              {'insert': code},
            ]),
        ];
      case 'blockquote':
        return [?_withFirstLine('quote', blocks(element.nodes))];
      case 'ul' || 'ol':
        final type = element.localName == 'ul'
            ? 'bulleted_list'
            : 'numbered_list';
        return [
          for (final item in element.children)
            ?_withFirstLine(type, blocks(item.nodes)),
        ];
      default:
        return blocks(element.nodes);
    }
  }

  /// A block of [type] saying the first of [inside], where that is a
  /// paragraph, with the others in it; null for nothing.
  static Map<String, Object?>? _withFirstLine(
    String type,
    List<Map<String, Object?>> inside,
  ) => switch (inside) {
    [] => null,
    [
      {'type': 'paragraph', 'data': {'delta': final List<Object?> delta}},
      ...final rest,
    ] =>
      _textBlock(type, delta.cast(), children: rest),
    _ => _textBlock(type, const [], children: inside),
  };

  static List<Map<String, Object?>> _delta(List<dom.Node> nodes) {
    final pieces = <({String text, Map<String, Object?> marks})>[];
    void visit(dom.Node node, Map<String, Object?> marks) {
      if (node is dom.Text) {
        // As a browser shows it: any space is one.
        pieces.add((
          text: node.text.replaceAll(RegExp('[ \t\r\n]+'), ' '),
          marks: marks,
        ));
      } else if (node is dom.Element) {
        if (node.localName == 'br') {
          pieces.add((text: '\n', marks: const {}));
          return;
        }
        final href = node.localName == 'a' ? node.attributes['href'] : null;
        final inside = {
          ...marks,
          ?_marks[node.localName]: true,
          'href': ?href,
        };
        for (final child in node.nodes) {
          visit(child, inside);
        }
      }
    }

    for (final node in nodes) {
      visit(node, const {});
    }
    // No space at the beginning, the end or around a line's end.
    final delta = <Map<String, Object?>>[];
    var ended = true;
    for (final (:text, :marks) in pieces) {
      var piece = ended ? text.replaceFirst(RegExp('^ +'), '') : text;
      if (piece == '\n' && delta.isEmpty) {
        piece = '';
      }
      if (piece.isEmpty) {
        continue;
      }
      ended = piece.endsWith('\n') || piece.endsWith(' ');
      delta.add({
        'insert': piece,
        if (marks.isNotEmpty) 'attributes': marks,
      });
    }
    while (delta.isNotEmpty) {
      final last = delta.last;
      final text = (last['insert']! as String).trimRight();
      if (text.isNotEmpty) {
        last['insert'] = text;
        break;
      }
      delta.removeLast();
    }
    return delta;
  }
}
