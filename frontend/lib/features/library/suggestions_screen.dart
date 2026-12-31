import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../papers/data/paper_models.dart';
import '../papers/presentation/paper_card.dart';
import 'data/library_repository.dart';

/// Papers missing from the library that several saved papers point to.
class SuggestionsScreen extends ConsumerStatefulWidget {
  const SuggestionsScreen({super.key});

  @override
  ConsumerState<SuggestionsScreen> createState() => _SuggestionsScreenState();
}

class _SuggestionsScreenState extends ConsumerState<SuggestionsScreen> {
  late Future<List<Suggestion>> _suggestions;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _suggestions = ref.read(libraryRepositoryProvider).suggestions();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Papers you may be missing')),
    body: FutureBuilder<List<Suggestion>>(
      future: _suggestions,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _message(
            snapshot.error.toString(),
            action: FilledButton(
              onPressed: () => setState(_reload),
              child: const Text('Try again'),
            ),
          );
        }
        final suggestions = snapshot.requireData;
        if (suggestions.isEmpty) {
          return _message(
            'Nothing yet. Suggestions appear once at least two of your saved '
            'papers cite the same work, so save a few papers on one topic.',
          );
        }
        final sections = {
          'Your papers build on these': suggestions.where((s) => !s.isRecent),
          'New work building on your papers': suggestions.where(
            (s) => s.isRecent,
          ),
        };
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              children: [
                for (final MapEntry(key: title, value: items)
                    in sections.entries)
                  if (items.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 8),
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    for (final suggestion in items) ..._entry(suggestion),
                  ],
              ],
            ),
          ),
        );
      },
    ),
  );

  List<Widget> _entry(Suggestion suggestion) {
    final count = suggestion.because.length;
    final shown = suggestion.because.take(2).map((title) => '“$title”');
    final more = count > 2 ? ' and ${count - 2} more' : '';
    return [
      PaperCard(
        paper: suggestion.paper,
        compact: true,
        onTap: () => context
            .push('/papers/${Uri.encodeComponent(suggestion.paper.id)}')
            .then((_) {
              // The paper may have been saved, which changes the list.
              if (mounted) setState(_reload);
            }),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
        child: Text(
          '${suggestion.isRecent ? 'Cites' : 'Cited by'} $count of your saved '
          'papers: ${shown.join(', ')}$more',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ];
  }

  Widget _message(String text, {Widget? action}) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Text(text, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 16), action],
        ],
      ),
    ),
  );
}
