import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'library/data/library_models.dart';
import 'library/data/library_repository.dart';
import 'papers/data/citation_format.dart';

class BookmarksScreen extends ConsumerStatefulWidget {
  const BookmarksScreen({super.key});

  @override
  ConsumerState<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends ConsumerState<BookmarksScreen> {
  final _queryController = TextEditingController();
  late Future<List<LibraryPaper>> _papers;
  ReadingStatus? _status;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _reload() {
    _papers = ref
        .read(libraryRepositoryProvider)
        .list(status: _status, query: _queryController.text);
  }

  Future<void> _changeStatus(LibraryPaper paper, ReadingStatus status) async {
    try {
      await ref
          .read(libraryRepositoryProvider)
          .update(
            paper.paperId,
            status: status,
            notes: paper.notes,
            tags: paper.tags,
          );
      if (mounted) setState(_reload);
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _edit(LibraryPaper paper) async {
    final notes = TextEditingController(text: paper.notes);
    final tags = TextEditingController(text: paper.tags.join(', '));
    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Notes and tags'),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: notes,
                minLines: 4,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Key findings, questions, or follow-up ideas…',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: tags,
                decoration: const InputDecoration(
                  labelText: 'Tags',
                  hintText: 'graph, methods, priority',
                  helperText: 'Separate tags with commas.',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (shouldSave != true) {
      notes.dispose();
      tags.dispose();
      return;
    }

    final parsedTags = tags.text
        .split(',')
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet();
    final noteText = notes.text.trim();
    notes.dispose();
    tags.dispose();
    try {
      await ref
          .read(libraryRepositoryProvider)
          .update(
            paper.paperId,
            status: paper.readingStatus,
            notes: noteText.isEmpty ? null : noteText,
            tags: parsedTags,
          );
      if (mounted) setState(_reload);
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _delete(LibraryPaper paper) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove saved paper?'),
        content: Text(
          '“${paper.title}” and its notes and tags will be removed from your library.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(libraryRepositoryProvider).delete(paper.paperId);
      if (mounted) setState(_reload);
    } catch (error) {
      _showError(error);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(error.toString())));
  }

  Future<void> _exportBibtex() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final papers = await _papers;
      if (papers.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('No papers to export yet.')),
        );
        return;
      }
      await Clipboard.setData(
        ClipboardData(
          text: formatBibliography(papers.map((p) => p.toCitationSource())),
        ),
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Copied ${papers.length} BibTeX entries. Paste them into a .bib file.',
          ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Research library'),
        actions: [
          IconButton(
            tooltip: 'Papers you may be missing',
            onPressed: () => context.push('/library/suggestions').then((_) {
              if (mounted) setState(_reload);
            }),
            icon: const Icon(Icons.lightbulb_outline),
          ),
          IconButton(
            tooltip: 'Copy library as BibTeX',
            onPressed: _exportBibtex,
            icon: const Icon(Icons.ios_share),
          ),
          IconButton(
            tooltip: 'Find papers to add',
            onPressed: () => context.go('/search'),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: Column(
        children: [
          Material(
            color: Theme.of(context).colorScheme.surfaceContainerLowest,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Column(
                    children: [
                      TextField(
                        controller: _queryController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => setState(_reload),
                        decoration: InputDecoration(
                          hintText: 'Filter by title or author…',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: IconButton.filled(
                            tooltip: 'Apply filter',
                            style: _actionBlue,
                            onPressed: () => setState(_reload),
                            icon: const Icon(Icons.arrow_forward),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SegmentedButton<ReadingStatus?>(
                          segments: const [
                            ButtonSegment(value: null, label: Text('All')),
                            ButtonSegment(
                              value: ReadingStatus.toRead,
                              label: Text('To read'),
                            ),
                            ButtonSegment(
                              value: ReadingStatus.reading,
                              label: Text('Reading'),
                            ),
                            ButtonSegment(
                              value: ReadingStatus.read,
                              label: Text('Read'),
                            ),
                          ],
                          selected: {_status},
                          onSelectionChanged: (selection) {
                            setState(() {
                              _status = selection.first;
                              _reload();
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<LibraryPaper>>(
              future: _papers,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _LibraryMessage(
                    icon: Icons.cloud_off_outlined,
                    title: 'Library unavailable',
                    message: snapshot.error.toString(),
                    actionLabel: 'Try again',
                    onAction: () => setState(_reload),
                  );
                }
                final papers = snapshot.data ?? const [];
                if (papers.isEmpty) {
                  return _LibraryMessage(
                    icon: Icons.bookmarks_outlined,
                    title: _status == null && _queryController.text.isEmpty
                        ? 'Your library is empty'
                        : 'No saved papers match',
                    message: _status == null && _queryController.text.isEmpty
                        ? 'Save a paper from its details page to start a reading list.'
                        : 'Try another reading state or a broader search.',
                    actionLabel:
                        _status == null && _queryController.text.isEmpty
                        ? 'Find papers'
                        : null,
                    onAction: _status == null && _queryController.text.isEmpty
                        ? () => context.go('/search')
                        : null,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    setState(_reload);
                    await _papers;
                  },
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
                        itemCount: papers.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final paper = papers[index];
                          return _LibraryPaperCard(
                            paper: paper,
                            onOpen: () => context
                                .push(
                                  '/papers/${Uri.encodeComponent(paper.paperId)}',
                                )
                                .then((_) {
                                  if (mounted) setState(_reload);
                                }),
                            onStatusChanged: (status) =>
                                _changeStatus(paper, status),
                            onEdit: () => _edit(paper),
                            onDelete: () => _delete(paper),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LibraryPaperCard extends StatelessWidget {
  const _LibraryPaperCard({
    required this.paper,
    required this.onOpen,
    required this.onStatusChanged,
    required this.onEdit,
    required this.onDelete,
  });

  final LibraryPaper paper;
  final VoidCallback onOpen;
  final ValueChanged<ReadingStatus> onStatusChanged;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final metadata = [
      if (paper.year != null) '${paper.year}',
      if (paper.venue?.trim().isNotEmpty == true) paper.venue!.trim(),
      '${paper.citationCount} citations',
    ].join(' · ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 8, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        paper.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Library actions',
                    onSelected: (action) {
                      if (action == 'edit') onEdit();
                      if (action == 'delete') onDelete();
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit notes and tags'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Remove from library'),
                      ),
                    ],
                  ),
                ],
              ),
              if (paper.authors.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  paper.authors.join(', '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 4),
              Text(
                metadata,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
              if (paper.notes?.trim().isNotEmpty == true) ...[
                const SizedBox(height: 12),
                Text(
                  paper.notes!.trim(),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(height: 1.4),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final status in ReadingStatus.values)
                    ChoiceChip(
                      label: Text(status.label),
                      selected: paper.readingStatus == status,
                      showCheckmark: false,
                      onSelected: (_) => onStatusChanged(status),
                    ),
                  ...paper.tags.map(
                    (tag) => Chip(
                      avatar: const Icon(Icons.tag, size: 14),
                      label: Text(tag),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LibraryMessage extends StatelessWidget {
  const _LibraryMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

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
        constraints: const BoxConstraints(maxWidth: 480),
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
                const SizedBox(height: 16),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

/// Action Blue in both themes so the white arrow stays readable.
final _actionBlue = IconButton.styleFrom(
  backgroundColor: AppColors.primary,
  foregroundColor: Colors.white,
);
