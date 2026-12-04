/// Builds reference-list entries (APA, MLA, IEEE, BibTeX) from paper metadata.
library;

enum CitationStyle {
  apa('APA 7'),
  mla('MLA 9'),
  ieee('IEEE'),
  bibtex('BibTeX');

  const CitationStyle(this.label);

  final String label;
}

class CitationSource {
  const CitationSource({
    required this.id,
    required this.title,
    required this.authors,
    this.year,
    this.venue,
    this.doi,
    this.url,
  });

  final String id;
  final String title;
  final List<String> authors;
  final int? year;
  final String? venue;
  final String? doi;
  final String? url;
}

String formatCitation(CitationSource paper, CitationStyle style) =>
    switch (style) {
      CitationStyle.apa => _apa(paper),
      CitationStyle.mla => _mla(paper),
      CitationStyle.ieee => _ieee(paper),
      CitationStyle.bibtex => _bibtex(paper),
    };

/// BibTeX entries for a whole library, separated by blank lines.
String formatBibliography(Iterable<CitationSource> papers) =>
    papers.map(_bibtex).join('\n\n');

String _apa(CitationSource p) {
  final names = p.authors.map((a) {
    final n = _Name.parse(a);
    return n.first.isEmpty ? n.last : '${n.last}, ${n.initials}';
  }).toList();
  final authors = switch (names.length) {
    0 => '',
    1 => names.first,
    _ => '${names.sublist(0, names.length - 1).join(', ')}, & ${names.last}',
  };
  final link = _link(p);
  return [
    if (authors.isNotEmpty) authors,
    '(${p.year ?? 'n.d.'}).',
    _sentence(p.title),
    if (_has(p.venue)) _sentence(p.venue!),
    ?link,
  ].join(' ');
}

String _mla(CitationSource p) {
  final names = p.authors.map(_Name.parse).toList();
  final authors = switch (names.length) {
    0 => '',
    1 => names[0].lastFirst,
    2 => '${names[0].lastFirst}, and ${names[1].full}',
    _ => '${names[0].lastFirst}, et al',
  };
  final container = [
    if (_has(p.venue)) p.venue!.trim(),
    if (p.year != null) '${p.year}',
  ].join(', ');
  final link = _link(p);
  return [
    if (authors.isNotEmpty) _sentence(authors),
    '"${_sentence(p.title)}"',
    if (container.isNotEmpty) _sentence(container),
    ?link,
  ].join(' ');
}

String _ieee(CitationSource p) {
  final names = p.authors.map((a) {
    final n = _Name.parse(a);
    return n.first.isEmpty ? n.last : '${n.initials} ${n.last}';
  }).toList();
  final authors = switch (names.length) {
    0 => '',
    1 => names.first,
    2 => '${names[0]} and ${names[1]}',
    _ => '${names.sublist(0, names.length - 1).join(', ')}, and ${names.last}',
  };
  final doi = _bareDoi(p.doi);
  final tail = [
    if (_has(p.venue)) p.venue!.trim(),
    if (p.year != null) '${p.year}',
    if (doi != null) 'doi: $doi',
  ].join(', ');
  final head = authors.isEmpty ? '' : '$authors, ';
  final title = _stripPeriod(p.title);
  return tail.isEmpty ? '$head"$title."' : '$head"$title," $tail.';
}

String _bibtex(CitationSource p) {
  final doi = _bareDoi(p.doi);
  final fields = <String, String>{
    'title': p.title,
    if (p.authors.isNotEmpty)
      'author': p.authors.map((a) => _Name.parse(a).lastFirst).join(' and '),
    if (p.year != null) 'year': '${p.year}',
    if (_has(p.venue)) 'journal': p.venue!.trim(),
    'doi': ?doi,
    if (doi == null && _has(p.url)) 'url': p.url!.trim(),
  };
  final body = fields.entries
      .map((e) => '  ${e.key} = {${_bibEscape(e.value)}}')
      .join(',\n');
  return '@article{${_bibKey(p)},\n$body\n}';
}

String _bibKey(CitationSource p) {
  String word(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  final last = p.authors.isEmpty
      ? ''
      : word(_Name.parse(p.authors.first).last);
  final title = p.title
      .split(RegExp(r'\s+'))
      .map(word)
      .firstWhere((w) => w.length > 3, orElse: () => '');
  final key = '$last${p.year ?? ''}$title';
  return key.isEmpty ? word(p.id) : key;
}

String _bibEscape(String value) =>
    value.replaceAllMapped(RegExp(r'([&%$#_])'), (m) => '\\${m[1]}');

String? _bareDoi(String? doi) {
  if (!_has(doi)) return null;
  return doi!.trim().replaceFirst(
    RegExp(r'^https?://(dx\.)?doi\.org/', caseSensitive: false),
    '',
  );
}

String? _link(CitationSource p) {
  final doi = _bareDoi(p.doi);
  if (doi != null) return 'https://doi.org/$doi';
  return _has(p.url) ? p.url!.trim() : null;
}

bool _has(String? value) => value != null && value.trim().isNotEmpty;

String _stripPeriod(String value) =>
    value.trim().replaceFirst(RegExp(r'\.+$'), '');

String _sentence(String value) {
  final text = value.trim();
  return RegExp(r'[.?!]$').hasMatch(text) ? text : '$text.';
}

class _Name {
  const _Name(this.first, this.last);

  /// Splits "Ada M. Lovelace" into first "Ada M." and last "Lovelace".
  factory _Name.parse(String raw) {
    final parts = raw.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return _Name('', parts.first);
    return _Name(parts.sublist(0, parts.length - 1).join(' '), parts.last);
  }

  final String first;
  final String last;

  String get initials => first
      .split(RegExp(r'[\s-]+'))
      .where((p) => p.isNotEmpty)
      .map((p) => '${p[0].toUpperCase()}.')
      .join(' ');

  String get lastFirst => first.isEmpty ? last : '$last, $first';

  String get full => first.isEmpty ? last : '$first $last';
}
