import 'package:flutter/material.dart';

import '../data/paper_models.dart';

class PaperCard extends StatelessWidget {
  const PaperCard({
    required this.paper,
    required this.onTap,
    super.key,
    this.compact = false,
  });

  final PaperSummary paper;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final authors = paper.authors.map((author) => author.name).join(', ');
    final metadata = [
      if (paper.year != null) '${paper.year}',
      if (paper.venue?.trim().isNotEmpty == true) paper.venue!.trim(),
    ].join(' · ');
    final textTheme = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                paper.title,
                maxLines: compact ? 2 : 3,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(height: 1.3),
              ),
              const SizedBox(height: 8),
              if (authors.isNotEmpty)
                Text(
                  authors,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall,
                ),
              if (metadata.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  metadata,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
              if (!compact &&
                  paper.abstractPreview?.trim().isNotEmpty == true) ...[
                const SizedBox(height: 12),
                Text(
                  paper.abstractPreview!.trim(),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _Metric(
                    icon: Icons.format_quote,
                    label: '${paper.citationCount} citations',
                  ),
                  if (paper.openAccess)
                    _Metric(
                      icon: Icons.lock_open,
                      label: 'Open access',
                      color: colors.primary,
                    ),
                  ...paper.topics
                      .take(compact ? 1 : 2)
                      .map(
                        (topic) => _Metric(icon: Icons.tag, label: topic.name),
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

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.label, this.color});
  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: tint),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: tint),
            ),
          ),
        ],
      ),
    );
  }
}
