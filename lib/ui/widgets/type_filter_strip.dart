import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/file_type_group.dart';
import '../../providers/scan_provider.dart';

class TypeFilterStrip extends ConsumerWidget {
  const TypeFilterStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(appSessionProvider);
    final notifier = ref.read(appSessionProvider.notifier);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'File types',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final group in FileTypeGroup.all)
              _GroupChip(
                group: group,
                enabledCount: group.extensions
                    .where(session.enabledExtensions.contains)
                    .length,
                expanded: session.expandedGroups.contains(group.id),
                onToggleGroup: (enabled) => notifier.toggleGroup(group, enabled),
                onExpand: () => notifier.toggleExpandedGroup(group.id),
              ),
          ],
        ),
        for (final group in FileTypeGroup.all)
          if (session.expandedGroups.contains(group.id)) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final ext in group.extensions.toList()..sort())
                    FilterChip(
                      label: Text(ext),
                      selected: session.enabledExtensions.contains(ext),
                      onSelected: (v) => notifier.toggleExtension(ext, v),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ),
          ],
      ],
    );
  }
}

class _GroupChip extends StatelessWidget {
  const _GroupChip({
    required this.group,
    required this.enabledCount,
    required this.expanded,
    required this.onToggleGroup,
    required this.onExpand,
  });

  final FileTypeGroup group;
  final int enabledCount;
  final bool expanded;
  final ValueChanged<bool> onToggleGroup;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final allOn = enabledCount == group.extensions.length;
    final partial = enabledCount > 0 && !allOn;

    return InputChip(
      avatar: Icon(
        allOn
            ? Icons.check_box
            : partial
                ? Icons.indeterminate_check_box_outlined
                : Icons.check_box_outline_blank,
        size: 18,
      ),
      label: Text(
        '${group.label}${group.canReplace ? '' : ' (search only)'}',
      ),
      selected: allOn || partial,
      onPressed: () => onToggleGroup(!(allOn)),
      deleteIcon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
      onDeleted: onExpand,
    );
  }
}
