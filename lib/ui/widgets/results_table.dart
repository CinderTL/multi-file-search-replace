import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../models/file_type_group.dart';
import '../../models/hit_sort.dart';
import '../../models/scan_progress.dart';
import '../../providers/scan_provider.dart';

class ResultsTable extends ConsumerWidget {
  const ResultsTable({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(appSessionProvider);
    final hits = session.hits;
    final theme = Theme.of(context);

    if (hits.isEmpty) {
      final message = session.folderPath == null
          ? 'Open a folder to get started'
          : (session.progress.phase == ScanPhase.idle ||
                  session.progress.phase == ScanPhase.cancelled)
              ? 'No matches yet — enter a query and search'
              : 'No matching files';
      return Center(
        child: Text(
          message,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () =>
                        ref.read(appSessionProvider.notifier).selectAllHits(),
                    child: const Text('Select all'),
                  ),
                  TextButton(
                    onPressed: () =>
                        ref.read(appSessionProvider.notifier).selectNone(),
                    child: const Text('Select none'),
                  ),
                  TextButton(
                    onPressed: () =>
                        ref.read(appSessionProvider.notifier).invertSelection(),
                    child: const Text('Invert'),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _SortControl(sort: session.sort),
                  PopupMenuButton<FileTypeGroupId>(
                    tooltip: 'Select by type in results',
                    itemBuilder: (context) => [
                      for (final group in FileTypeGroup.all)
                        PopupMenuItem(
                          value: group.id,
                          child: Text('Select ${group.label}'),
                          onTap: () {
                            ref.read(appSessionProvider.notifier).selectByExtensions(
                                  group.extensions,
                                  selected: true,
                                );
                          },
                        ),
                    ],
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.filter_list, size: 18),
                          SizedBox(width: 6),
                          Text('Select by type'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.separated(
            itemCount: hits.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final hit = hits[index];
              final selected = session.selectedPaths.contains(hit.path);
              final isActive = session.selectedHitPath == hit.path;
              final canReplace = FileTypeGroup.canReplacePath(hit.path);

              return ListTile(
                selected: isActive,
                leading: Checkbox(
                  value: selected,
                  onChanged: (v) => ref
                      .read(appSessionProvider.notifier)
                      .setPathSelected(hit.path, v ?? false),
                ),
                title: Text(
                  p.basename(hit.path),
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                subtitle: Text(
                  hit.path,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Chip(
                      label: Text(hit.extension),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${hit.matchCount}',
                      style: theme.textTheme.titleMedium,
                    ),
                    if (!canReplace) ...[
                      const SizedBox(width: 8),
                      Tooltip(
                        message: 'Search only — replace not supported',
                        child: Icon(
                          Icons.lock_outline,
                          size: 16,
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ],
                  ],
                ),
                onTap: () =>
                    ref.read(appSessionProvider.notifier).selectHit(hit.path),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SortControl extends ConsumerWidget {
  const _SortControl({required this.sort});

  final HitSort sort;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(appSessionProvider.notifier);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PopupMenuButton<HitSortField>(
          tooltip: 'Sort results by',
          initialValue: sort.field,
          onSelected: (field) => notifier.setSort(
            HitSort(field: field, ascending: field.defaultAscending),
          ),
          itemBuilder: (context) => [
            for (final field in HitSortField.values)
              PopupMenuItem(value: field, child: Text(field.label)),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.sort, size: 18),
                const SizedBox(width: 6),
                Text('Sort: ${sort.field.label}'),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: sort.ascending
              ? 'Ascending — click for descending'
              : 'Descending — click for ascending',
          visualDensity: VisualDensity.compact,
          iconSize: 18,
          icon: Icon(
            sort.ascending ? Icons.arrow_upward : Icons.arrow_downward,
          ),
          onPressed: () => notifier.setSort(
            HitSort(field: sort.field, ascending: !sort.ascending),
          ),
        ),
      ],
    );
  }
}
