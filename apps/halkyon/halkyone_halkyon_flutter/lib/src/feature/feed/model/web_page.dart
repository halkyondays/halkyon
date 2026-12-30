/// Whether the web addresses [one] and [other] are the same page's: whatever
/// their scheme, their host's case and `www.`, a slash at the end, the place
/// within the page, and what only says where a reader came from.
bool isSamePage(String one, String other) {
  final page = _pageOf(one);
  return page != null && page == _pageOf(other);
}

String? _pageOf(String address) {
  final uri = Uri.tryParse(address);
  if (uri == null ||
      !(uri.isScheme('https') || uri.isScheme('http')) ||
      uri.host.isEmpty) {
    return null;
  }
  final host = uri.host.toLowerCase();
  final Map<String, List<String>> asked;
  try {
    asked = uri.queryParametersAll;
  } on FormatException {
    // Not UTF-8.
    return null;
  }
  final query = [
    for (final MapEntry(:key, :value) in asked.entries)
      if (!_isAboutTheReader(key))
        for (final each in value)
          '${Uri.encodeQueryComponent(key)}=${Uri.encodeQueryComponent(each)}',
  ]..sort();
  return [
    if (host.startsWith('www.')) host.substring(4) else host,
    if (uri.hasPort) ':${uri.port}',
    uri.path.replaceFirst(RegExp(r'/+$'), ''),
    if (query.isNotEmpty) '?${query.join('&')}',
  ].join();
}

/// Whether the query parameter [name] says how a reader got to a page, not
/// which it is.
bool _isAboutTheReader(String name) {
  final lower = name.toLowerCase();
  return lower.startsWith('utm_') ||
      lower.startsWith('mtm_') ||
      lower.startsWith('at_') ||
      const {
        'fbclid',
        'gclid',
        'igshid',
        'mc_cid',
        'mc_eid',
        'cmp',
        'ref',
        'ref_src',
        'wt_mc',
        'wt_zmc',
        'xtor',
      }.contains(lower);
}
