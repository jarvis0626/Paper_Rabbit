import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_theme.dart';
import '../core/theme_mode.dart';

/// "Attention Is All You Need", a well-known paper with a rich citation graph.
const _showcasePaperId = 'W2626778328';

const _quickSearches = [
  'large language models',
  'CRISPR',
  'climate adaptation',
  'graph neural networks',
];

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Stack(
        children: [
          _homeList(context, scheme, dark),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 4,
            right: 8,
            child: const _AppearanceMenu(),
          ),
        ],
      ),
    );
  }

  Widget _homeList(BuildContext context, ColorScheme scheme, bool dark) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _Tile(
          color: scheme.surfaceContainerLowest,
          top: MediaQuery.paddingOf(context).top + 56,
          children: [
            Text(
              'Paper Rabbit',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(color: scheme.primary),
            ),
            const SizedBox(height: 12),
            const _Headline('Follow the research,\nnot the rabbit hole.'),
            const SizedBox(height: 14),
            const _Lead(
              'Search 250 million scholarly works, see how they cite each other, and keep a reading list.',
            ),
            const SizedBox(height: 28),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton(
                  onPressed: () => context.go('/search'),
                  child: const Text('Search academic papers'),
                ),
                OutlinedButton(
                  onPressed: () => context.go('/library'),
                  child: const Text('My library'),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Text(
              'Or jump straight in',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final query in _quickSearches)
                  ActionChip(
                    avatar: const Icon(Icons.search, size: 16),
                    label: Text(query),
                    onPressed: () => context.go(
                      '/search?q=${Uri.encodeQueryComponent(query)}',
                    ),
                  ),
              ],
            ),
          ],
        ),
        _Tile(
          color: dark ? AppColors.tile2 : AppColors.tile1,
          onDark: true,
          children: [
            const _Eyebrow('Citation graph', onDark: true),
            const SizedBox(height: 10),
            const _Headline('See how ideas connect.', onDark: true),
            const SizedBox(height: 14),
            const _Lead(
              'Every paper sits between the work it builds on and the work it inspired. Tap any node to expand the trail.',
              onDark: true,
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: () => context.go('/graph/$_showcasePaperId'),
              child: const Text('Explore a landmark paper'),
            ),
            const SizedBox(height: 36),
            const SizedBox(
              height: 180,
              width: 320,
              child: CustomPaint(painter: _GraphIllustration()),
            ),
          ],
        ),
        _Tile(
          color: scheme.surfaceContainer,
          children: [
            const _Eyebrow('Citations'),
            const SizedBox(height: 10),
            const _Headline('Cite in seconds.'),
            const SizedBox(height: 14),
            const _Lead(
              'Copy any paper as APA, MLA, IEEE or BibTeX, or export your whole library for LaTeX.',
            ),
            const SizedBox(height: 24),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final style in const ['APA 7', 'MLA 9', 'IEEE', 'BibTeX'])
                  Chip(label: Text(style)),
              ],
            ),
          ],
        ),
        _Tile(
          color: scheme.surfaceContainerLowest,
          children: [
            const _Eyebrow('Library'),
            const SizedBox(height: 10),
            const _Headline('Your reading list,\norganised.'),
            const SizedBox(height: 14),
            const _Lead(
              'Save papers, track them from To read to Read, and add notes and tags as you go.',
            ),
            const SizedBox(height: 28),
            OutlinedButton(
              onPressed: () => context.go('/library'),
              child: const Text('Open my library'),
            ),
          ],
        ),
        Container(
          color: scheme.surfaceContainer,
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Text(
            'Paper data from OpenAlex. No account needed.',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

/// Lets the user pick light, dark, or follow the phone setting.
class _AppearanceMenu extends ConsumerWidget {
  const _AppearanceMenu();

  static const _options = [
    (mode: ThemeMode.system, label: 'Match phone', icon: Icons.brightness_auto),
    (mode: ThemeMode.light, label: 'Light', icon: Icons.light_mode_outlined),
    (mode: ThemeMode.dark, label: 'Dark', icon: Icons.dark_mode_outlined),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(themeModeProvider);
    final active = _options.firstWhere((o) => o.mode == current);
    return PopupMenuButton<ThemeMode>(
      tooltip: 'Appearance',
      icon: Icon(active.icon),
      initialValue: current,
      onSelected: (mode) => ref.read(themeModeProvider.notifier).set(mode),
      itemBuilder: (context) => [
        for (final o in _options)
          CheckedPopupMenuItem(
            value: o.mode,
            checked: o.mode == current,
            child: Text(o.label),
          ),
      ],
    );
  }
}

/// Full-width section; the colour change between tiles is the divider.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.color,
    required this.children,
    this.onDark = false,
    this.top = 64,
  });

  final Color color;
  final List<Widget> children;
  final bool onDark;
  final double top;

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      width: double.infinity,
      color: color,
      padding: EdgeInsets.fromLTRB(24, top, 24, 64),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(children: children),
        ),
      ),
    );
    if (!onDark) return tile;
    return Theme(data: buildDarkTheme(), child: tile);
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text, {this.onDark = false});
  final String text;
  final bool onDark;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.titleSmall?.copyWith(
      color: onDark
          ? AppColors.bodyMutedOnDark
          : Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}

class _Headline extends StatelessWidget {
  const _Headline(this.text, {this.onDark = false});
  final String text;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width > 640;
    final style = wide
        ? Theme.of(context).textTheme.displayMedium
        : Theme.of(context).textTheme.displaySmall;
    return Text(
      text,
      textAlign: TextAlign.center,
      style: style?.copyWith(color: onDark ? Colors.white : null),
    );
  }
}

class _Lead extends StatelessWidget {
  const _Lead(this.text, {this.onDark = false});
  final String text;
  final bool onDark;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
      fontSize: 19,
      color: onDark
          ? AppColors.bodyMutedOnDark
          : Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}

/// Small decorative citation graph: a focus node with neighbours either side.
class _GraphIllustration extends CustomPainter {
  const _GraphIllustration();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final edge = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..strokeWidth = 1.5;
    final node = Paint()..color = Colors.white.withValues(alpha: 0.85);
    final neighbours = <Offset>[];
    for (var i = 0; i < 5; i++) {
      final t = (i - 2) / 2.4;
      neighbours
        ..add(Offset(size.width * 0.1, center.dy + t * size.height * 0.42))
        ..add(Offset(size.width * 0.9, center.dy + t * size.height * 0.42));
    }
    for (final n in neighbours) {
      canvas.drawLine(center, n, edge);
    }
    for (var i = 0; i < neighbours.length; i++) {
      canvas.drawCircle(neighbours[i], 5 + (i % 3) * 1.5, node);
    }
    // Second-hop hint off one neighbour.
    final hop = neighbours[1];
    final outer = Offset(math.min(size.width - 4, hop.dx + 24), hop.dy - 26);
    canvas.drawLine(hop, outer, edge);
    canvas.drawCircle(outer, 4, node);
    canvas.drawCircle(center, 14, Paint()..color = AppColors.primaryOnDark);
    canvas.drawCircle(
      center,
      22,
      Paint()
        ..color = AppColors.primaryOnDark.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
