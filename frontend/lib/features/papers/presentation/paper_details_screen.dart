import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../library/data/library_models.dart';
import '../../library/data/library_repository.dart';
import '../data/citation_format.dart';
import '../data/paper_models.dart';
import '../data/paper_repository.dart';
import 'paper_card.dart';

class PaperDetailsScreen extends ConsumerStatefulWidget {
  const PaperDetailsScreen({required this.paperId, super.key});

  final String paperId;

  @override
  ConsumerState<PaperDetailsScreen> createState() => _PaperDetailsScreenState();
}

class _PaperDetailsScreenState extends ConsumerState<PaperDetailsScreen> {
  late Future<PaperDetails> _details;
  late Future<List<PaperSummary>> _related;
  Future<PaperPage>? _references;
  Future<PaperPage>? _citations;
  LibraryPaper? _savedPaper;
  bool _isCheckingLibrary = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(covariant PaperDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paperId != widget.paperId) {
      _reload();
    }
  }

  void _reload() {
    final repository = ref.read(paperRepositoryProvider);
    _details = repository.getPaper(widget.paperId);
    _related = repository.getRelated(widget.paperId);
    _references = null;
    _citations = null;
    _savedPaper = null;
    _isCheckingLibrary = true;
    _checkSaved(widget.paperId);
  }

  Future<void> _checkSaved(String paperId) async {
    try {
      final saved = await ref.read(libraryRepositoryProvider).get(paperId);
      if (!mounted || widget.paperId != paperId) return;
      setState(() {
        _savedPaper = saved;
        _isCheckingLibrary = false;
      });
    } catch (_) {
      if (!mounted || widget.paperId != paperId) return;
      setState(() => _isCheckingLibrary = false);
    }
  }

  Future<void> _save(PaperDetails paper) async {
    setState(() => _isSaving = true);
    try {
      final saved = await ref.read(libraryRepositoryProvider).save(paper);
      if (!mounted) return;
      setState(() => _savedPaper = saved);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved to your research library.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _open(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this paper.')),
      );
    }
  }

  void _showCiteSheet(BuildContext context, PaperDetails paper) {
    final source = paper.toCitationSource();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text(
              'Cite this paper',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            for (final style in CitationStyle.values)
              _CitationTile(
                style: style,
                text: formatCitation(source, style),
                onCopied: () {
                  Navigator.of(sheetContext).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${style.label} citation copied.')),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Paper details')),
      body: FutureBuilder<PaperDetails>(
        future: _details,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _DetailsError(
              message: snapshot.error.toString(),
              onRetry: () => setState(_reload),
            );
          }
          return _buildDetails(context, snapshot.requireData);
        },
      ),
    );
  }

  Widget _buildDetails(BuildContext context, PaperDetails paper) {
    final colors = Theme.of(context).colorScheme;
    final names = paper.authors.map((author) => author.name).toList();
    // Long author lists push everything below the fold; show the first six.
    final authors = names.length > 6
        ? '${names.take(6).join(', ')} and ${names.length - 6} more'
        : names.join(', ');
    final metadata = [
      if (paper.year != null) '${paper.year}',
      if (paper.venue?.trim().isNotEmpty == true) paper.venue!.trim(),
      if (paper.type?.trim().isNotEmpty == true) paper.type!.trim(),
    ].join(' · ');

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 48),
          children: [
            Text(
              paper.title,
              style: Theme.of(
                context,
              ).textTheme.displaySmall?.copyWith(fontSize: 30, height: 1.15),
            ),
            if (authors.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(authors, style: Theme.of(context).textTheme.bodyLarge),
            ],
            if (metadata.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(metadata, style: TextStyle(color: colors.onSurfaceVariant)),
            ],
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                Chip(
                  avatar: const Icon(Icons.format_quote, size: 17),
                  label: Text('${paper.citationCount} citations'),
                ),
                Chip(
                  avatar: const Icon(Icons.call_made, size: 17),
                  label: Text('${paper.referenceCount} references'),
                ),
                if (paper.openAccess)
                  const Chip(
                    avatar: Icon(Icons.lock_open, size: 17),
                    label: Text('Open access'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: _isCheckingLibrary || _isSaving
                      ? null
                      : _savedPaper == null
                      ? () => _save(paper)
                      : () => context.push('/library').then((_) {
                          if (mounted) _checkSaved(paper.id);
                        }),
                  icon: _isSaving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          _savedPaper == null
                              ? Icons.bookmark_add_outlined
                              : Icons.bookmark,
                        ),
                  label: Text(_savedPaper == null ? 'Save' : 'Saved'),
                ),
                OutlinedButton.icon(
                  onPressed: paper.externalUrl == null
                      ? null
                      : () => _open(paper.externalUrl),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Open original'),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      context.push('/graph/${Uri.encodeComponent(paper.id)}'),
                  icon: const Icon(Icons.account_tree_outlined),
                  label: const Text('Explore citations'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _showCiteSheet(context, paper),
                  icon: const Icon(Icons.format_quote),
                  label: const Text('Cite'),
                ),
              ],
            ),
            if (paper.topics.isNotEmpty) ...[
              const SizedBox(height: 24),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: paper.topics
                    .take(8)
                    .map((topic) => Chip(label: Text(topic.name)))
                    .toList(),
              ),
            ],
            const SizedBox(height: 32),
            Text('Abstract', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 10),
            Text(
              paper.abstractText?.trim().isNotEmpty == true
                  ? paper.abstractText!.trim()
                  : 'No abstract is available from the source.',
              style: TextStyle(
                height: 1.6,
                color: paper.abstractText?.trim().isNotEmpty == true
                    ? null
                    : colors.onSurfaceVariant,
                fontStyle: paper.abstractText?.trim().isNotEmpty == true
                    ? null
                    : FontStyle.italic,
              ),
            ),
            if (paper.citationsByYear.isNotEmpty) ...[
              const SizedBox(height: 32),
              Text(
                'Citations per year',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 14),
              CitationTrendChart(counts: paper.citationsByYear),
            ],
            const SizedBox(height: 28),
            _PaperCollection(
              title: 'References',
              count: paper.referenceCount,
              future: _references,
              onOpen: () => setState(() {
                _references ??= ref
                    .read(paperRepositoryProvider)
                    .getReferences(widget.paperId);
              }),
            ),
            const SizedBox(height: 10),
            _PaperCollection(
              title: 'Cited by',
              count: paper.citationCount,
              future: _citations,
              onOpen: () => setState(() {
                _citations ??= ref
                    .read(paperRepositoryProvider)
                    .getCitations(widget.paperId);
              }),
            ),
            const SizedBox(height: 36),
            Text(
              'Related papers',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 14),
            FutureBuilder<List<PaperSummary>>(
              future: _related,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Text('Related papers unavailable: ${snapshot.error}');
                }
                final related = snapshot.data ?? const [];
                if (related.isEmpty) {
                  return const Text('No related papers were returned.');
                }
                return Column(
                  children: [
                    for (final item in related) ...[
                      PaperCard(
                        paper: item,
                        compact: true,
                        onTap: () => context.push(
                          '/papers/${Uri.encodeComponent(item.id)}',
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            Text(
              'Metadata supplied by ${paper.dataSource}.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaperCollection extends StatelessWidget {
  const _PaperCollection({
    required this.title,
    required this.count,
    required this.future,
    required this.onOpen,
  });

  final String title;
  final int count;
  final Future<PaperPage>? future;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
      child: ExpansionTile(
        title: Text(title),
        subtitle: Text('$count known'),
        onExpansionChanged: (isOpen) {
          if (isOpen && future == null) onOpen();
        },
        children: [
          if (future == null)
            const Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            )
          else
            FutureBuilder<PaperPage>(
              future: future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  );
                }
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(snapshot.error.toString()),
                  );
                }
                final items = snapshot.data?.items ?? const [];
                if (items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('No papers available.'),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Column(
                    children: items
                        .map(
                          (paper) => ListTile(
                            title: Text(paper.title),
                            subtitle: Text(
                              [
                                if (paper.year != null) '${paper.year}',
                                '${paper.citationCount} citations',
                              ].join(' · '),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push(
                              '/papers/${Uri.encodeComponent(paper.id)}',
                            ),
                          ),
                        )
                        .toList(),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _DetailsError extends StatelessWidget {
  const _DetailsError({required this.message, required this.onRetry});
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

class _CitationTile extends StatelessWidget {
  const _CitationTile({
    required this.style,
    required this.text,
    required this.onCopied,
  });

  final CitationStyle style;
  final String text;
  final VoidCallback onCopied;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 6, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    style.label,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Copy ${style.label} citation',
                  icon: const Icon(Icons.copy),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: text));
                    onCopied();
                  },
                ),
              ],
            ),
            SelectableText(
              text,
              style: TextStyle(
                fontFamily: style == CitationStyle.bibtex ? 'monospace' : null,
                color: colors.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bar chart of citations received per year.
class CitationTrendChart extends StatelessWidget {
  const CitationTrendChart({required this.counts, super.key});

  final List<YearCount> counts;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final labelStyle = Theme.of(context).textTheme.labelSmall;
    final peak = counts.fold<int>(
      0,
      (max, c) => c.citations > max ? c.citations : max,
    );
    final total = counts.fold<int>(0, (sum, c) => sum + c.citations);
    final best = counts.firstWhere((c) => c.citations == peak);

    return Semantics(
      label:
          'Citations per year from ${counts.first.year} to '
          '${counts.last.year}. Peak of $peak in ${best.year}.',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$total citations since ${counts.first.year} · peak $peak in ${best.year}',
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 160,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final count in counts)
                  Expanded(
                    child: Tooltip(
                      message: '${count.year}: ${count.citations} citations',
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            widthFactor: 1,
                            heightFactor: peak == 0
                                ? 0
                                : count.citations / peak,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: count == best
                                    ? colors.primary
                                    : colors.primary.withValues(alpha: 0.45),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('${counts.first.year}', style: labelStyle),
              const Spacer(),
              if (counts.length > 1)
                Text('${counts.last.year}', style: labelStyle),
            ],
          ),
        ],
      ),
    );
  }
}
