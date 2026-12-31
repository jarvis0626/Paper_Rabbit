import 'citation_format.dart';

class Author {
  const Author({required this.id, required this.name});

  factory Author.fromJson(Map<String, dynamic> json) => Author(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? 'Unknown author',
  );

  final String id;
  final String name;
}

class Topic {
  const Topic({
    required this.id,
    required this.name,
    required this.score,
    this.field,
    this.subfield,
  });

  factory Topic.fromJson(Map<String, dynamic> json) => Topic(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? 'Unknown topic',
    score: (json['score'] as num?)?.toDouble() ?? 0,
    field: json['field'] as String?,
    subfield: json['subfield'] as String?,
  );

  final String id;
  final String name;
  final double score;
  final String? field;
  final String? subfield;
}

class PaperSummary {
  const PaperSummary({
    required this.id,
    required this.title,
    required this.authors,
    required this.citationCount,
    required this.topics,
    required this.openAccess,
    this.year,
    this.venue,
    this.abstractPreview,
    this.doi,
    this.externalUrl,
  });

  factory PaperSummary.fromJson(Map<String, dynamic> json) => PaperSummary(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? 'Untitled paper',
    authors: _objects(json['authors']).map(Author.fromJson).toList(),
    year: (json['year'] as num?)?.toInt(),
    venue: json['venue'] as String?,
    citationCount: (json['citationCount'] as num?)?.toInt() ?? 0,
    abstractPreview: json['abstractPreview'] as String?,
    doi: json['doi'] as String?,
    externalUrl: json['externalUrl'] as String?,
    topics: _objects(json['topics']).map(Topic.fromJson).toList(),
    openAccess: json['openAccess'] as bool? ?? false,
  );

  final String id;
  final String title;
  final List<Author> authors;
  final int? year;
  final String? venue;
  final int citationCount;
  final String? abstractPreview;
  final String? doi;
  final String? externalUrl;
  final List<Topic> topics;
  final bool openAccess;
}

class PaperDetails {
  const PaperDetails({
    required this.id,
    required this.title,
    required this.authors,
    required this.citationCount,
    required this.topics,
    required this.openAccess,
    required this.referenceCount,
    required this.referencedWorkIds,
    required this.relatedWorkIds,
    required this.dataSource,
    this.citationsByYear = const [],
    this.year,
    this.publicationDate,
    this.venue,
    this.type,
    this.abstractText,
    this.doi,
    this.externalUrl,
    this.pdfUrl,
  });

  factory PaperDetails.fromJson(Map<String, dynamic> json) => PaperDetails(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? 'Untitled paper',
    authors: _objects(json['authors']).map(Author.fromJson).toList(),
    year: (json['year'] as num?)?.toInt(),
    publicationDate: json['publicationDate'] as String?,
    venue: json['venue'] as String?,
    type: json['type'] as String?,
    citationCount: (json['citationCount'] as num?)?.toInt() ?? 0,
    abstractText: json['abstractText'] as String?,
    doi: json['doi'] as String?,
    externalUrl: json['externalUrl'] as String?,
    pdfUrl: json['pdfUrl'] as String?,
    topics: _objects(json['topics']).map(Topic.fromJson).toList(),
    openAccess: json['openAccess'] as bool? ?? false,
    referenceCount: (json['referenceCount'] as num?)?.toInt() ?? 0,
    referencedWorkIds: _strings(json['referencedWorkIds']),
    relatedWorkIds: _strings(json['relatedWorkIds']),
    dataSource: json['dataSource'] as String? ?? 'Unknown',
    citationsByYear: _objects(
      json['citationsByYear'],
    ).map(YearCount.fromJson).where((count) => count.year > 0).toList(),
  );

  final String id;
  final String title;
  final List<Author> authors;
  final int? year;
  final String? publicationDate;
  final String? venue;
  final String? type;
  final int citationCount;
  final String? abstractText;
  final String? doi;
  final String? externalUrl;
  final String? pdfUrl;
  final List<Topic> topics;
  final bool openAccess;
  final int referenceCount;
  final List<String> referencedWorkIds;
  final List<String> relatedWorkIds;
  final String dataSource;
  final List<YearCount> citationsByYear;

  CitationSource toCitationSource() => CitationSource(
    id: id,
    title: title,
    authors: authors.map((author) => author.name).toList(),
    year: year,
    venue: venue,
    doi: doi,
    url: externalUrl,
  );
}

class YearCount {
  const YearCount({required this.year, required this.citations});

  factory YearCount.fromJson(Map<String, dynamic> json) => YearCount(
    year: (json['year'] as num?)?.toInt() ?? 0,
    citations: (json['citations'] as num?)?.toInt() ?? 0,
  );

  final int year;
  final int citations;
}

class PaperPage {
  const PaperPage({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.hasNext,
  });

  factory PaperPage.fromJson(Map<String, dynamic> json) => PaperPage(
    items: _objects(json['items']).map(PaperSummary.fromJson).toList(),
    page: (json['page'] as num?)?.toInt() ?? 1,
    pageSize: (json['pageSize'] as num?)?.toInt() ?? 0,
    total: (json['total'] as num?)?.toInt() ?? 0,
    hasNext: json['hasNext'] as bool? ?? false,
  );

  final List<PaperSummary> items;
  final int page;
  final int pageSize;
  final int total;
  final bool hasNext;
}

enum CitationGraphNodeKind {
  root,
  reference,
  citation;

  static CitationGraphNodeKind fromJson(Object? value) => switch (value) {
    'reference' => reference,
    'citation' => citation,
    _ => root,
  };
}

class CitationGraphNode {
  const CitationGraphNode({
    required this.id,
    required this.title,
    required this.authors,
    required this.citationCount,
    required this.kind,
    this.year,
    this.field,
  });

  factory CitationGraphNode.fromJson(Map<String, dynamic> json) =>
      CitationGraphNode(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? 'Untitled paper',
        authors: _objects(json['authors']).map(Author.fromJson).toList(),
        year: (json['year'] as num?)?.toInt(),
        citationCount: (json['citationCount'] as num?)?.toInt() ?? 0,
        kind: CitationGraphNodeKind.fromJson(json['kind']),
        field: json['field'] as String?,
      );

  final String id;
  final String title;
  final List<Author> authors;
  final int? year;
  final int citationCount;
  final CitationGraphNodeKind kind;

  /// Research field of the paper's main topic, used to colour graph nodes.
  final String? field;
}

class CitationGraphEdge {
  const CitationGraphEdge({
    required this.sourceId,
    required this.targetId,
    required this.relation,
  });

  factory CitationGraphEdge.fromJson(Map<String, dynamic> json) =>
      CitationGraphEdge(
        sourceId: json['sourceId'] as String? ?? '',
        targetId: json['targetId'] as String? ?? '',
        relation: json['relation'] as String? ?? 'cites',
      );

  final String sourceId;
  final String targetId;
  final String relation;
}

class CitationGraph {
  const CitationGraph({
    required this.rootId,
    required this.nodes,
    required this.edges,
    required this.truncated,
  });

  factory CitationGraph.fromJson(Map<String, dynamic> json) => CitationGraph(
    rootId: json['rootId'] as String? ?? '',
    nodes: _objects(json['nodes']).map(CitationGraphNode.fromJson).toList(),
    edges: _objects(json['edges']).map(CitationGraphEdge.fromJson).toList(),
    truncated: json['truncated'] as bool? ?? false,
  );

  final String rootId;
  final List<CitationGraphNode> nodes;
  final List<CitationGraphEdge> edges;
  final bool truncated;
}

/// A paper missing from the library, with the saved papers that point to it.
class Suggestion {
  const Suggestion({
    required this.paper,
    required this.isRecent,
    required this.because,
  });

  factory Suggestion.fromJson(Map<String, dynamic> json) => Suggestion(
    paper: PaperSummary.fromJson(
      (json['paper'] as Map? ?? const {}).cast<String, dynamic>(),
    ),
    isRecent: json['kind'] == 'RECENT',
    because: _objects(
      json['because'],
    ).map((item) => item['title'] as String? ?? 'Untitled paper').toList(),
  );

  final PaperSummary paper;

  /// True for new work citing the library, false for work the library cites.
  final bool isRecent;
  final List<String> because;
}

List<Map<String, dynamic>> _objects(Object? value) {
  if (value is! List) return const [];
  return value
      .whereType<Map>()
      .map((item) => item.cast<String, dynamic>())
      .toList();
}

List<String> _strings(Object? value) {
  if (value is! List) return const [];
  return value.whereType<String>().toList();
}
