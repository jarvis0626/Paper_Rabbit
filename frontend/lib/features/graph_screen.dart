import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'papers/data/paper_models.dart';
import 'papers/data/paper_repository.dart';

class GraphScreen extends ConsumerStatefulWidget {
  const GraphScreen({super.key, this.paperId});

  final String? paperId;

  @override
  ConsumerState<GraphScreen> createState() => _GraphScreenState();
}

class _GraphScreenState extends ConsumerState<GraphScreen> {
  final _transformationController = TransformationController();
  Future<CitationGraph>? _graph;
  CitationGraphNode? _selected;
  bool _showReferences = true;
  bool _showCitations = true;
  bool _showTruncationNotice = true;
  bool _centered = false;
  bool _colorByField = false;
  bool _showLinks = true;

  // Second-hop papers loaded by expanding a first-hop node.
  final _extraNodes = <CitationGraphNode>[];
  final _extraEdges = <CitationGraphEdge>[];
  final _parentOf = <String, String>{};
  final _expanded = <String>{};
  String? _expanding;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant GraphScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paperId != widget.paperId) {
      _load();
    }
  }

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  void _load() {
    _selected = null;
    _showTruncationNotice = true;
    _extraNodes.clear();
    _extraEdges.clear();
    _parentOf.clear();
    _expanded.clear();
    _expanding = null;
    _transformationController.value = Matrix4.identity();
    _centered = false;
    _graph = widget.paperId == null
        ? null
        : ref.read(paperRepositoryProvider).getCitationGraph(widget.paperId!);
  }

  Future<void> _expand(CitationGraphNode node, CitationGraph base) async {
    final graphAtStart = _graph;
    setState(() => _expanding = node.id);
    try {
      final hop = await ref
          .read(paperRepositoryProvider)
          .getCitationGraph(node.id, references: 5, citations: 5);
      if (!mounted || _graph != graphAtStart) return;
      setState(() {
        final known = {
          for (final n in base.nodes) n.id,
          for (final n in _extraNodes) n.id,
        };
        for (final n in hop.nodes) {
          if (known.add(n.id)) {
            _extraNodes.add(n);
            _parentOf[n.id] = node.id;
          }
        }
        final edgeKeys = {
          for (final e in [...base.edges, ..._extraEdges]) _edgeKey(e),
        };
        for (final e in hop.edges) {
          if (edgeKeys.add(_edgeKey(e))) _extraEdges.add(e);
        }
        _expanded.add(node.id);
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted && _graph == graphAtStart) {
        setState(() => _expanding = null);
      }
    }
  }

  /// A citation between two papers around the focus paper, not to or from it.
  bool _isNeighborLink(CitationGraphEdge edge, String rootId) =>
      edge.sourceId != rootId &&
      edge.targetId != rootId &&
      _parentOf[edge.sourceId] != edge.targetId &&
      _parentOf[edge.targetId] != edge.sourceId;

  static String _edgeKey(CitationGraphEdge e) => '${e.sourceId}>${e.targetId}';

  /// Opens the graph zoomed out with the focus paper in the middle of the screen.
  void _centerOnRoot(Offset? root, Size viewport) {
    if (_centered || root == null || viewport.isEmpty) return;
    _centered = true;
    const scale = 0.6;
    // Changing the transform during build would rebuild InteractiveViewer mid-frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _transformationController.value = Matrix4.identity()
        ..translateByDouble(
          viewport.width / 2 - root.dx * scale,
          viewport.height / 2 - root.dy * scale,
          0,
          1,
        )
        ..scaleByDouble(scale, scale, 1, 1);
    });
  }

  void _setScale(double scale) {
    _transformationController.value = Matrix4.diagonal3Values(scale, scale, 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Citation explorer')),
      body: widget.paperId == null
          ? _ChoosePaper(onSearch: () => context.go('/search'))
          : FutureBuilder<CitationGraph>(
              future: _graph,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _GraphError(
                    message: snapshot.error.toString(),
                    onRetry: () => setState(_load),
                  );
                }
                return _buildGraph(context, snapshot.requireData);
              },
            ),
    );
  }

  Widget _buildGraph(BuildContext context, CitationGraph graph) {
    bool firstHopVisible(CitationGraphNode node) =>
        node.kind == CitationGraphNodeKind.root ||
        (node.kind == CitationGraphNodeKind.reference && _showReferences) ||
        (node.kind == CitationGraphNodeKind.citation && _showCitations);
    final firstHop = graph.nodes.where(firstHopVisible).toList();
    final firstHopIds = firstHop.map((node) => node.id).toSet();
    final visibleNodes = [
      ...firstHop,
      ..._extraNodes.where((n) => firstHopIds.contains(_parentOf[n.id])),
    ];
    final visibleIds = visibleNodes.map((node) => node.id).toSet();
    final visibleEdges = [...graph.edges, ..._extraEdges]
        .where(
          (edge) =>
              visibleIds.contains(edge.sourceId) &&
              visibleIds.contains(edge.targetId) &&
              (!_isNeighborLink(edge, graph.rootId) ||
                  // With a paper selected, only its own links, so they stand out.
                  (_showLinks &&
                      (_selected == null ||
                          _selected!.id == edge.sourceId ||
                          _selected!.id == edge.targetId))),
        )
        .toList();
    final layout = _GraphLayout.calculate(visibleNodes, _parentOf);
    final fields = {
      for (final node in visibleNodes)
        if (node.field != null) node.field!,
    }.toList()..sort();

    return Column(
      children: [
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    selected: _showReferences,
                    avatar: const Icon(Icons.arrow_outward, size: 16),
                    label: const Text('References'),
                    onSelected: (value) =>
                        setState(() => _showReferences = value),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    selected: _showCitations,
                    avatar: const Icon(Icons.south_west, size: 16),
                    label: const Text('Cited by'),
                    onSelected: (value) =>
                        setState(() => _showCitations = value),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    selected: _showLinks,
                    avatar: const Icon(Icons.hub_outlined, size: 16),
                    label: const Text('Links between papers'),
                    onSelected: (value) => setState(() => _showLinks = value),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    selected: _colorByField,
                    avatar: const Icon(Icons.palette_outlined, size: 16),
                    label: const Text('Colour by field'),
                    onSelected: (value) =>
                        setState(() => _colorByField = value),
                  ),
                  const SizedBox(width: 16),
                  IconButton(
                    tooltip: 'Zoom out',
                    onPressed: () => _setScale(0.75),
                    icon: const Icon(Icons.zoom_out),
                  ),
                  IconButton(
                    tooltip: 'Reset view',
                    onPressed: () => _setScale(1),
                    icon: const Icon(Icons.center_focus_strong),
                  ),
                  IconButton(
                    tooltip: 'Zoom in',
                    onPressed: () => _setScale(1.25),
                    icon: const Icon(Icons.zoom_in),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_colorByField && fields.isNotEmpty) _FieldLegend(fields: fields),
        if (_selected != null)
          _SelectionBar(
            node: _selected!,
            isRoot: _selected!.id == graph.rootId,
            canExpand:
                _selected!.id != graph.rootId &&
                !_parentOf.containsKey(_selected!.id) &&
                !_expanded.contains(_selected!.id),
            isExpanding: _expanding == _selected!.id,
            onExpand: () => _expand(_selected!, graph),
            onClose: () => setState(() => _selected = null),
            onDetails: () =>
                context.push('/papers/${Uri.encodeComponent(_selected!.id)}'),
            onFocus: () => context.pushReplacement(
              '/graph/${Uri.encodeComponent(_selected!.id)}',
            ),
          ),
        if (graph.truncated && _showTruncationNotice)
          MaterialBanner(
            content: const Text(
              'Showing the most-cited neighbors. Select a node and make it the focus to keep exploring.',
            ),
            actions: [
              TextButton(
                onPressed: () => setState(() => _showTruncationNotice = false),
                child: const Text('Dismiss'),
              ),
            ],
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, viewport) {
              _centerOnRoot(layout.positions[graph.rootId], viewport.biggest);
              return InteractiveViewer(
                transformationController: _transformationController,
                constrained: false,
                boundaryMargin: const EdgeInsets.all(200),
                minScale: 0.35,
                maxScale: 2.5,
                child: SizedBox(
                  width: layout.size.width,
                  height: layout.size.height,
                  child: Stack(
                    children: [
                      CustomPaint(
                        size: layout.size,
                        painter: _EdgePainter(
                          positions: layout.positions,
                          edges: visibleEdges,
                          color: Theme.of(context).colorScheme.outline,
                          linkColor: Theme.of(context).colorScheme.primary,
                          isLink: (edge) => _isNeighborLink(edge, graph.rootId),
                        ),
                      ),
                      for (final node in visibleNodes)
                        Positioned(
                          left: layout.positions[node.id]!.dx - _nodeWidth / 2,
                          top: layout.positions[node.id]!.dy - _nodeHeight / 2,
                          child: _GraphNodeCard(
                            node: node,
                            secondHop: _parentOf.containsKey(node.id),
                            colorByField: _colorByField,
                            selected: _selected?.id == node.id,
                            onTap: () => setState(() => _selected = node),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        _GraphLegend(
          nodeCount: visibleNodes.length,
          edgeCount: visibleEdges.length,
        ),
      ],
    );
  }
}

const double _nodeWidth = 220;
const double _nodeHeight = 112;

class _GraphLayout {
  const _GraphLayout({required this.positions, required this.size});

  final Map<String, Offset> positions;
  final Size size;

  static _GraphLayout calculate(
    List<CitationGraphNode> nodes,
    Map<String, String> parentOf,
  ) {
    final firstHop = nodes.where((n) => !parentOf.containsKey(n.id));
    final references = firstHop
        .where((node) => node.kind == CitationGraphNodeKind.reference)
        .toList();
    final citations = firstHop
        .where((node) => node.kind == CitationGraphNodeKind.citation)
        .toList();
    final kindById = {for (final n in nodes) n.id: n.kind};
    final secondHop = nodes.where((n) => parentOf.containsKey(n.id)).toList();
    final outerLeft = secondHop
        .where(
          (n) => kindById[parentOf[n.id]] == CitationGraphNodeKind.reference,
        )
        .toList();
    final outerRight = secondHop.where((n) => !outerLeft.contains(n)).toList();

    // Second-hop papers get their own outer columns, so the canvas widens.
    final shift = secondHop.isEmpty ? 0.0 : 300.0;
    final width = 1200 + 2 * shift;
    final rows = [
      references.length,
      citations.length,
      outerLeft.length,
      outerRight.length,
    ].reduce(math.max);
    final height = math.max(720.0, (rows + 1) * 145.0);
    final size = Size(width, height);
    final positions = <String, Offset>{};

    void column(List<CitationGraphNode> items, double x) {
      for (var index = 0; index < items.length; index++) {
        positions[items[index].id] = Offset(
          x,
          height * (index + 1) / (items.length + 1),
        );
      }
    }

    for (final node in firstHop) {
      if (node.kind == CitationGraphNodeKind.root) {
        positions[node.id] = Offset(width / 2, height / 2);
      }
    }
    column(references, shift + 210);
    column(citations, width - shift - 210);

    // Keep each expanded group next to the paper it came from.
    double parentY(CitationGraphNode n) => positions[parentOf[n.id]]?.dy ?? 0;
    column(outerLeft..sort((a, b) => parentY(a).compareTo(parentY(b))), 210);
    column(
      outerRight..sort((a, b) => parentY(a).compareTo(parentY(b))),
      width - 210,
    );
    return _GraphLayout(positions: positions, size: size);
  }
}

class _EdgePainter extends CustomPainter {
  const _EdgePainter({
    required this.positions,
    required this.edges,
    required this.color,
    required this.linkColor,
    required this.isLink,
  });

  final Map<String, Offset> positions;
  final List<CitationGraphEdge> edges;
  final Color color;
  final Color linkColor;
  final bool Function(CitationGraphEdge edge) isLink;

  @override
  void paint(Canvas canvas, Size size) {
    for (final edge in edges) {
      final source = positions[edge.sourceId];
      final target = positions[edge.targetId];
      if (source == null || target == null) continue;
      if (source == target) continue;
      final link = isLink(edge);
      final tone = link ? linkColor : color;
      final paint = Paint()
        ..color = tone.withValues(alpha: link ? 0.35 : 0.7)
        ..strokeWidth = link ? 1.5 : 2
        ..style = PaintingStyle.stroke;
      final fill = Paint()
        ..color = tone.withValues(alpha: link ? 0.6 : 0.85)
        ..style = PaintingStyle.fill;

      final Offset end;
      final Offset direction;
      if ((target.dx - source.dx).abs() < _nodeWidth) {
        // Papers in one column: bow out through the side facing away from the
        // middle, or the line would run behind the cards between them.
        final side = source.dx < size.width / 2 ? -1.0 : 1.0;
        final edgeOffset = Offset(side * _nodeWidth / 2, 0);
        final start = source + edgeOffset;
        end = target + edgeOffset + Offset(side * 5, 0);
        final reach = math.min(90.0, 30 + (target.dy - source.dy).abs() / 8);
        final bend = Offset(end.dx + side * reach, (start.dy + end.dy) / 2);
        canvas.drawPath(
          Path()
            ..moveTo(start.dx, start.dy)
            ..quadraticBezierTo(bend.dx, bend.dy, end.dx, end.dy),
          paint,
        );
        direction = (end - bend) / (end - bend).distance;
      } else {
        final delta = target - source;
        direction = delta / delta.distance;
        end = target - direction * (_nodeWidth / 2 + 5);
        canvas.drawLine(source + direction * (_nodeWidth / 2), end, paint);
      }

      final angle = math.atan2(direction.dy, direction.dx);
      const arrowSize = 10.0;
      final path = Path()
        ..moveTo(end.dx, end.dy)
        ..lineTo(
          end.dx - arrowSize * math.cos(angle - math.pi / 6),
          end.dy - arrowSize * math.sin(angle - math.pi / 6),
        )
        ..lineTo(
          end.dx - arrowSize * math.cos(angle + math.pi / 6),
          end.dy - arrowSize * math.sin(angle + math.pi / 6),
        )
        ..close();
      canvas.drawPath(path, fill);
    }
  }

  @override
  bool shouldRepaint(covariant _EdgePainter oldDelegate) =>
      oldDelegate.positions != positions ||
      oldDelegate.edges != edges ||
      oldDelegate.color != color ||
      oldDelegate.linkColor != linkColor;
}

class _GraphNodeCard extends StatelessWidget {
  const _GraphNodeCard({
    required this.node,
    required this.secondHop,
    required this.colorByField,
    required this.selected,
    required this.onTap,
  });

  final CitationGraphNode node;
  final bool secondHop;
  final bool colorByField;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final background = node.kind == CitationGraphNodeKind.root
        ? colors.primaryContainer
        : colorByField
        ? fieldColor(node.field, Theme.of(context).brightness)
        : secondHop
        ? colors.surfaceContainerHighest
        : switch (node.kind) {
            CitationGraphNodeKind.reference => colors.surface,
            _ => colors.surfaceContainerHigh,
          };
    final icon = switch (node.kind) {
      CitationGraphNodeKind.root => Icons.my_location,
      CitationGraphNodeKind.reference => Icons.arrow_outward,
      CitationGraphNodeKind.citation => Icons.south_west,
    };

    return SizedBox(
      width: _nodeWidth,
      height: _nodeHeight,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
            width: selected ? 3 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 17),
                    const SizedBox(width: 6),
                    Text(switch (node.kind) {
                      CitationGraphNodeKind.root => 'Focus paper',
                      _ when secondHop => '2nd hop',
                      CitationGraphNodeKind.reference => 'Referenced by focus',
                      CitationGraphNodeKind.citation => 'Cites focus',
                    }, style: Theme.of(context).textTheme.labelSmall),
                  ],
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Text(
                    node.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      height: 1.25,
                    ),
                  ),
                ),
                Text(
                  [
                    if (node.year != null) '${node.year}',
                    '${node.citationCount} citations',
                    if (colorByField && node.field != null) node.field!,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.node,
    required this.isRoot,
    required this.canExpand,
    required this.isExpanding,
    required this.onExpand,
    required this.onClose,
    required this.onDetails,
    required this.onFocus,
  });

  final CitationGraphNode node;
  final bool isRoot;
  final bool canExpand;
  final bool isExpanding;
  final VoidCallback onExpand;
  final VoidCallback onClose;
  final VoidCallback onDetails;
  final VoidCallback onFocus;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                node.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            TextButton(onPressed: onDetails, child: const Text('Details')),
            if (canExpand || isExpanding)
              TextButton.icon(
                onPressed: isExpanding ? null : onExpand,
                icon: isExpanding
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.hub_outlined),
                label: const Text('Expand'),
              ),
            if (!isRoot)
              FilledButton.tonal(
                onPressed: onFocus,
                child: const Text('Make focus'),
              ),
            IconButton(
              tooltip: 'Close selection',
              onPressed: onClose,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}

/// Stable colour for a research field, so the same field always looks the same.
Color fieldColor(String? field, Brightness brightness) {
  if (field == null) {
    return brightness == Brightness.dark
        ? const Color(0xFF3A3A3F)
        : const Color(0xFFE6E6EA);
  }
  final hash = field.codeUnits.fold<int>(7, (h, c) => (h * 31 + c) & 0xFFFFFF);
  return HSLColor.fromAHSL(
    1,
    (hash % 360).toDouble(),
    0.45,
    brightness == Brightness.dark ? 0.28 : 0.86,
  ).toColor();
}

class _FieldLegend extends StatelessWidget {
  const _FieldLegend({required this.fields});

  final List<String> fields;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: Row(
          children: [
            for (final field in fields) ...[
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: fieldColor(field, brightness),
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(field, style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(width: 14),
            ],
          ],
        ),
      ),
    );
  }
}

class _GraphLegend extends StatelessWidget {
  const _GraphLegend({required this.nodeCount, required this.edgeCount});

  final int nodeCount;
  final int edgeCount;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: DefaultTextStyle.merge(
        style: Theme.of(context).textTheme.bodySmall,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.touch_app_outlined, size: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Pinch to zoom · tap a paper to expand it'),
              ),
              Text('$nodeCount papers · $edgeCount links'),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChoosePaper extends StatelessWidget {
  const _ChoosePaper({required this.onSearch});
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.account_tree_outlined, size: 56),
          const SizedBox(height: 16),
          Text(
            'Choose a paper to explore its citation neighborhood.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onSearch,
            icon: const Icon(Icons.search),
            label: const Text('Search papers'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            // "Attention Is All You Need": a rich graph to start from.
            onPressed: () => context.go('/graph/W2626778328'),
            child: const Text('Try a landmark paper'),
          ),
        ],
      ),
    ),
  );
}

class _GraphError extends StatelessWidget {
  const _GraphError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 52),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}
