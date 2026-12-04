import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/papers/data/citation_format.dart';

void main() {
  const paper = CitationSource(
    id: 'W123',
    title: 'Graphs for research & discovery',
    authors: ['Ada M. Lovelace', 'Alan Turing', 'Grace Hopper'],
    year: 2024,
    venue: 'Journal of Tests',
    doi: 'https://doi.org/10.1000/xyz',
  );

  test('APA lists all authors with initials and a DOI link', () {
    expect(
      formatCitation(paper, CitationStyle.apa),
      'Lovelace, A. M., Turing, A., & Hopper, G. (2024). '
      'Graphs for research & discovery. Journal of Tests. '
      'https://doi.org/10.1000/xyz',
    );
  });

  test('MLA uses et al. for three or more authors', () {
    expect(
      formatCitation(paper, CitationStyle.mla),
      'Lovelace, Ada M., et al. "Graphs for research & discovery." '
      'Journal of Tests, 2024. https://doi.org/10.1000/xyz',
    );
  });

  test('IEEE puts initials first and the bare DOI last', () {
    expect(
      formatCitation(paper, CitationStyle.ieee),
      'A. M. Lovelace, A. Turing, and G. Hopper, '
      '"Graphs for research & discovery," Journal of Tests, 2024, '
      'doi: 10.1000/xyz.',
    );
  });

  test('BibTeX escapes special characters and builds a readable key', () {
    final bib = formatCitation(paper, CitationStyle.bibtex);
    expect(bib, startsWith('@article{lovelace2024graphs,'));
    expect(bib, contains(r'title = {Graphs for research \& discovery}'));
    expect(
      bib,
      contains(
        'author = {Lovelace, Ada M. and Turing, Alan and Hopper, Grace}',
      ),
    );
    expect(bib, contains('doi = {10.1000/xyz}'));
  });

  test('missing metadata still gives a usable citation', () {
    const sparse = CitationSource(
      id: 'W9',
      title: 'Untitled work',
      authors: [],
    );
    expect(formatCitation(sparse, CitationStyle.apa), '(n.d.). Untitled work.');
    expect(formatCitation(sparse, CitationStyle.ieee), '"Untitled work."');
    expect(
      formatCitation(sparse, CitationStyle.bibtex),
      startsWith('@article{untitled,'),
    );
  });

  test('bibliography joins entries with blank lines', () {
    expect(formatBibliography([paper, paper]).split('\n\n'), hasLength(2));
  });
}
