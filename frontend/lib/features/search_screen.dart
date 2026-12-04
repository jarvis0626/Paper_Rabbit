import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'papers/data/paper_models.dart';
import 'papers/data/paper_repository.dart';
import 'papers/presentation/paper_card.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initialQuery});

  /// Search to run straight away, e.g. from /search?q=transformers.
  final String? initialQuery;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _queryController = TextEditingController();
  final _scrollController = ScrollController();
  SearchMode _mode = SearchMode.keyword;
  List<PaperSummary> _papers = const [];
  String? _error;
  String _lastQuery = '';
  int _page = 1;
  int _total = 0;
  bool _hasSearched = false;
  bool _hasNext = false;
  bool _isLoading = false;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _runInitialQuery();
  }

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialQuery != widget.initialQuery) _runInitialQuery();
  }

  void _runInitialQuery() {
    final query = widget.initialQuery?.trim() ?? '';
    if (query.isEmpty) return;
    _queryController.text = query;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _search();
    });
  }

  void _searchFor(String query) {
    _queryController.text = query;
    _search();
  }

  @override
  void dispose() {
    _queryController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.extentAfter < 500) _loadMore();
  }

  Future<void> _search() async {
    final query = _queryController.text.trim();
    if (query.isEmpty || _isLoading) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isLoading = true;
      _hasSearched = true;
      _error = null;
      _papers = const [];
      _lastQuery = query;
      _page = 1;
      _total = 0;
      _hasNext = false;
    });
    try {
      final result = await ref
          .read(paperRepositoryProvider)
          .search(query: query, mode: _mode);
      if (!mounted) return;
      setState(() {
        _papers = result.items;
        _page = result.page;
        _total = result.total;
        _hasNext = result.hasNext;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMore() async {
    if (!_hasNext || _isLoading || _isLoadingMore || _error != null) return;
    setState(() => _isLoadingMore = true);
    try {
      final result = await ref
          .read(paperRepositoryProvider)
          .search(query: _lastQuery, mode: _mode, page: _page + 1);
      if (!mounted) return;
      setState(() {
        _papers = [..._papers, ...result.items];
        _page = result.page;
        _hasNext = result.hasNext;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Discover papers')),
      body: Column(
        children: [
          Material(
            color: Theme.of(context).colorScheme.surfaceContainerLowest,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _queryController,
                        autofocus: widget.initialQuery == null,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _search(),
                        decoration: InputDecoration(
                          hintText: _mode == SearchMode.keyword
                              ? 'Search by title, author, topic…'
                              : 'Describe the research you need…',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: ListenableBuilder(
                            listenable: _queryController,
                            builder: (context, _) => Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_queryController.text.isNotEmpty)
                                  IconButton(
                                    tooltip: 'Clear',
                                    onPressed: _queryController.clear,
                                    icon: const Icon(Icons.close, size: 20),
                                  ),
                                IconButton.filled(
                                  tooltip: 'Search',
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: _isLoading ? null : _search,
                                  icon: const Icon(Icons.arrow_forward),
                                ),
                                const SizedBox(width: 4),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<SearchMode>(
                        segments: SearchMode.values
                            .map(
                              (mode) => ButtonSegment(
                                value: mode,
                                label: Text(mode.label),
                                icon: Icon(
                                  mode == SearchMode.keyword
                                      ? Icons.text_fields
                                      : Icons.auto_awesome,
                                ),
                              ),
                            )
                            .toList(),
                        selected: {_mode},
                        onSelectionChanged: _isLoading
                            ? null
                            : (selection) {
                                setState(() => _mode = selection.first);
                                if (_hasSearched) {
                                  _search();
                                }
                              },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null && _papers.isEmpty) {
      return _MessageState(
        icon: Icons.cloud_off_outlined,
        title: 'Search unavailable',
        message: _error!,
        actionLabel: 'Try again',
        onAction: _search,
      );
    }
    if (!_hasSearched) {
      return _MessageState(
        icon: Icons.travel_explore,
        title: 'Start with a question or topic',
        message:
            'Use keyword search for exact terms, or semantic search to describe an idea in natural language.',
        footer: _ExampleSearches(onPick: _searchFor),
      );
    }
    if (_papers.isEmpty) {
      return _MessageState(
        icon: Icons.search_off,
        title: 'No papers found',
        message:
            'Try broader terms, check the spelling, or switch search modes.',
        footer: _ExampleSearches(onPick: _searchFor),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView.separated(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          itemCount: _papers.length + 2,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  '${_formatCount(_total)} results for “$_lastQuery”',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              );
            }
            if (index == _papers.length + 1) {
              if (_isLoadingMore) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (_error != null) {
                return Center(
                  child: TextButton.icon(
                    onPressed: () {
                      setState(() => _error = null);
                      _loadMore();
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry loading more'),
                  ),
                );
              }
              return const SizedBox.shrink();
            }
            final paper = _papers[index - 1];
            return PaperCard(
              paper: paper,
              onTap: () =>
                  context.push('/papers/${Uri.encodeComponent(paper.id)}'),
            );
          },
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.footer,
  });

  final Widget? footer;

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  // Scrolls when space is short, e.g. with the keyboard open.
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 48,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 20),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
              if (footer != null) ...[const SizedBox(height: 24), footer!],
            ],
          ),
        ),
      ),
    ),
  );
}

String _formatCount(int value) => value.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => ',',
);

/// One-tap example searches so a first-time user is never stuck.
class _ExampleSearches extends StatelessWidget {
  const _ExampleSearches({required this.onPick});

  final ValueChanged<String> onPick;

  static const examples = [
    'large language models',
    'CRISPR gene editing',
    'climate change adaptation',
    'graph neural networks',
  ];

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('Try one of these', style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 12),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final example in examples)
            ActionChip(label: Text(example), onPressed: () => onPick(example)),
        ],
      ),
    ],
  );
}
