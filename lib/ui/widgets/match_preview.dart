import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/scan_provider.dart';
import '../../utils/match_analyzer.dart';

class MatchPreview extends ConsumerWidget {
  const MatchPreview({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hit = ref.watch(appSessionProvider.select((s) => s.selectedHit));
    final query = ref.watch(appSessionProvider.select((s) => s.query));
    final caseSensitive =
        ref.watch(appSessionProvider.select((s) => s.caseSensitive));
    final exact = ref.watch(appSessionProvider.select((s) => s.exact));
    final theme = Theme.of(context);

    if (hit == null) {
      return Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        child: Text(
          'Select a result to preview matches',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Preview',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hit.path,
            style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: hit.snippets.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: 0.5,
                      ),
                    ),
                  ),
                  child: SelectableText.rich(
                    _highlight(
                      hit.snippets[index],
                      query,
                      theme,
                      caseSensitive: caseSensitive,
                      exact: exact,
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      height: 1.4,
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

  TextSpan _highlight(
    String text,
    String query,
    ThemeData theme, {
    required bool caseSensitive,
    required bool exact,
  }) {
    if (query.isEmpty) return TextSpan(text: text);
    final spans = <TextSpan>[];
    var cursor = 0;
    forEachMatch(
      text,
      query,
      caseSensitive: caseSensitive,
      exact: exact,
      onMatch: (start, end) {
        if (start > cursor) {
          spans.add(TextSpan(text: text.substring(cursor, start)));
        }
        spans.add(
          TextSpan(
            text: text.substring(start, end),
            style: TextStyle(
              backgroundColor: theme.colorScheme.primaryContainer,
              color: theme.colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
        cursor = end;
      },
    );
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    if (spans.isEmpty) return TextSpan(text: text);
    return TextSpan(children: spans);
  }
}
