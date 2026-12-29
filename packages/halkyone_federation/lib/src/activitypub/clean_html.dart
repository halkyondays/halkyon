import 'package:halkyone_federation/src/activitypub/documents.dart';

/// [html] as a stranger wrote it, made safe to show inside a page's block
/// element: paragraphs, lists, quotes, code, emphasis and web links stay, of
/// any other element only the text, of scripts, styles and the like nothing.
/// Links tell nobody where they were followed from and vouch for nothing.
///
/// Nothing of the markup is passed on: it is read once, front to back, and
/// written anew from what is known here, with every element closed. So
/// however a browser would have read [html], it finds only these elements,
/// and the time it takes grows with the length alone. What is beyond
/// [maxLength] characters is cut off.
String cleanHtml(String html, {int maxLength = 100000}) =>
    _Cleaner(html.length > maxLength ? _cut(html, maxLength) : html).clean();

/// [text]'s first [length] characters, or one fewer where that would halve
/// the last.
String _cut(String text, int length) {
  final isHalved =
      length > 0 && (text.codeUnitAt(length - 1) & 0xfc00) == 0xd800;
  return text.substring(0, isHalved ? length - 1 : length);
}

const _inline = {
  'a', 'b', 'code', 'del', 'em', 'i', 's', 'span', 'strong', 'sub', 'sup', //
  'u',
};

/// These end a paragraph, as they do in a browser.
const _blocks = {'blockquote', 'li', 'ol', 'p', 'pre', 'ul'};

/// Written as a paragraph: a stranger's headings aren't the page's.
const _paragraphs = {
  'article', 'div', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'section', 'tr', //
};

/// Left out with everything in them.
final _droppedWhole = {
  for (final name in const [
    'audio', 'canvas', 'iframe', 'math', 'noembed', 'noframes', //
    'noscript', 'object', 'plaintext', 'script', 'select', 'style', 'svg',
    'template', 'textarea', 'title', 'video', 'xmp',
  ])
    name: RegExp('</$name(?=[\\s/>])', caseSensitive: false),
};

/// The classes the fediverse marks mentions, hashtags and shortened links
/// with. No others: they could be the page's own.
const _classes = {
  'ellipsis', 'h-card', 'hashtag', 'invisible', 'mention', 'quote-inline', //
  'u-url',
};

/// More than this many inside one another, and only their text stays.
const _maxDepth = 32;

final _name = RegExp(r'[a-zA-Z][^\s/>]*');
final _attributeName = RegExp(r'[^\s/>][^\s/>=]*');
final _space = RegExp(r'\s*');
final _spaceOrSlash = RegExp(r'[\s/]*');
final _unquoted = RegExp(r'[^\s>]*');
final _control = RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]');
final _bareAmpersand = RegExp(
  '&(?!(?:[a-zA-Z][a-zA-Z0-9]{1,31}|#[0-9]{1,7}|#[xX][0-9a-fA-F]{1,6});)',
);
final _reference = RegExp(
  '&(?:(amp|lt|gt|quot|apos)|#([0-9]{1,7})|#[xX]([0-9a-fA-F]{1,6}));',
);

final class _Cleaner(final String _html) {
  final _out = StringBuffer();

  /// The elements not closed yet; those not written are links to nowhere.
  final _open = <({String name, bool isWritten})>[];

  int _at = 0;

  String clean() {
    while (_at < _html.length) {
      final tag = _html.indexOf('<', _at);
      final end = tag < 0 ? _html.length : tag;
      _text(_html.substring(_at, end));
      _at = end;
      if (tag >= 0) {
        _tag();
      }
    }
    _closeFrom(0);
    return '$_out';
  }

  void _text(String text) => _out.write(
    text
        .replaceAll(_control, '')
        .replaceAll(_bareAmpersand, '&amp;')
        .replaceAll('>', '&gt;'),
  );

  /// Goes past the next [end]; to the very end where there is none, as what
  /// is never closed is never shown.
  void _skipPast(String end) {
    final found = _html.indexOf(end, _at);
    _at = found < 0 ? _html.length : found + end.length;
  }

  String _match(RegExp pattern) {
    final match = pattern.matchAsPrefix(_html, _at);
    _at = match?.end ?? _at;
    return match?[0] ?? '';
  }

  /// Reads what begins with the `<` at [_at].
  void _tag() {
    if (_html.startsWith('<!--', _at)) {
      return _skipPast('-->');
    }
    _at++;
    final isEnd = _html.startsWith('/', _at);
    if (isEnd) {
      _at++;
    }
    final name = _match(_name).toLowerCase();
    if (name.isEmpty) {
      if (isEnd || _html.startsWith('!', _at) || _html.startsWith('?', _at)) {
        return _skipPast('>');
      }
      _out.write('&lt;');
      return;
    }
    final attributes = _attributes();
    if (attributes == null) {
      return;
    }
    final written = _paragraphs.contains(name) ? 'p' : name;
    if (isEnd) {
      final index = _open.lastIndexWhere((element) => element.name == written);
      if (index >= 0) {
        _closeFrom(index);
      }
    } else if (_droppedWhole[name] case final end?) {
      final found = _html.indexOf(end, _at);
      _at = found < 0 ? _html.length : found;
    } else if (name == 'br') {
      _out.write('<br>');
    } else {
      _start(written, attributes);
    }
  }

  void _start(String name, Map<String, String> attributes) {
    final isBlock = _blocks.contains(name);
    if (!isBlock && !_inline.contains(name)) {
      return;
    }
    // A browser would end these here itself, and everything in them.
    final ended = isBlock ? 'p' : (name == 'a' ? 'a' : null);
    final index = _open.indexWhere((element) => element.name == ended);
    if (index >= 0) {
      _closeFrom(index);
    }
    if (_open.length >= _maxDepth) {
      return;
    }
    final link = name == 'a' ? uriOf(_decoded(attributes['href'] ?? '')) : null;
    final isWritten = name != 'a' || link != null;
    _open.add((name: name, isWritten: isWritten));
    if (!isWritten) {
      return;
    }
    final classes = name == 'a' || name == 'span'
        ? _classes.intersection({...?attributes['class']?.split(_spaces)})
        : const <String>{};
    _out
      ..write('<$name')
      ..write(link == null ? '' : ' href="${_quoted('$link')}"')
      ..write(classes.isEmpty ? '' : ' class="${classes.join(' ')}"')
      ..write(
        link == null
            ? ''
            : ' target="_blank" rel="nofollow noopener noreferrer"',
      )
      ..write('>');
  }

  static final _spaces = RegExp(r'\s+');

  void _closeFrom(int index) {
    while (_open.length > index) {
      final (:name, :isWritten) = _open.removeLast();
      if (isWritten) {
        _out.write('</$name>');
      }
    }
  }

  /// The attributes of the tag at [_at], up to and with its `>`, the first
  /// of each name; null where it never ends.
  Map<String, String>? _attributes() {
    final attributes = <String, String>{};
    while (true) {
      _match(_spaceOrSlash);
      if (_at >= _html.length) {
        return null;
      }
      if (_html.startsWith('>', _at)) {
        _at++;
        return attributes;
      }
      final name = _match(_attributeName).toLowerCase();
      _match(_space);
      var value = '';
      if (_html.startsWith('=', _at)) {
        _at++;
        _match(_space);
        final quote = _at < _html.length ? _html[_at] : '';
        if (quote == '"' || quote == "'") {
          final start = ++_at;
          _skipPast(quote);
          value = _html.substring(start, _at > start ? _at - 1 : _at);
        } else {
          value = _match(_unquoted);
        }
      }
      attributes.putIfAbsent(name, () => value);
    }
  }

  /// The address [value] stands for. References not read here stay as they
  /// are written, and are written so that a browser doesn't read them either.
  static String _decoded(String value) => value.replaceAllMapped(_reference, (
    match,
  ) {
    final code =
        int.tryParse(match[2] ?? '') ?? int.tryParse(match[3] ?? '', radix: 16);
    return switch (match[1]) {
      'amp' => '&',
      'lt' => '<',
      'gt' => '>',
      'quot' => '"',
      'apos' => "'",
      _ when code != null && code <= 0x10ffff => String.fromCharCode(code),
      _ => '',
    };
  }).trim();

  static String _quoted(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('"', '&quot;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
}
