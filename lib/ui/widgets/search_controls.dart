import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/replace_result.dart';
import '../../models/scan_progress.dart';
import '../../providers/scan_provider.dart';
import 'batch_replace_dialog.dart';

class SearchControls extends ConsumerStatefulWidget {
  const SearchControls({super.key});

  @override
  ConsumerState<SearchControls> createState() => _SearchControlsState();
}

class _SearchControlsState extends ConsumerState<SearchControls> {
  late final TextEditingController _queryController;

  @override
  void initState() {
    super.initState();
    _queryController = TextEditingController(
      text: ref.read(appSessionProvider).query,
    );
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(appSessionProvider);
    final scanning = session.progress.phase == ScanPhase.scanning;
    final canSearch = session.folderPath != null &&
        session.query.trim().isNotEmpty &&
        session.enabledExtensions.isNotEmpty;

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 480,
          child: TextField(
            controller: _queryController,
            decoration: const InputDecoration(
              hintText: 'Search text…',
              prefixIcon: Icon(Icons.search),
            ),
            textInputAction: TextInputAction.search,
            onChanged: (v) =>
                ref.read(appSessionProvider.notifier).setQuery(v),
            onSubmitted: (_) {
              if (canSearch && !scanning) {
                ref.read(appSessionProvider.notifier).startSearch();
              }
            },
          ),
        ),
        FilterChip(
          label: const Text('Case sensitive'),
          selected: session.caseSensitive,
          onSelected: (v) =>
              ref.read(appSessionProvider.notifier).setCaseSensitive(v),
        ),
        FilterChip(
          label: const Text('Exact match'),
          selected: session.exact,
          tooltip:
              'Do not match a find term that continues as a longer word',
          onSelected: (v) =>
              ref.read(appSessionProvider.notifier).setExact(v),
        ),
        if (scanning)
          OutlinedButton.icon(
            onPressed: () =>
                ref.read(appSessionProvider.notifier).cancelSearch(),
            icon: const Icon(Icons.stop),
            label: const Text('Cancel'),
          )
        else
          FilledButton.icon(
            onPressed: canSearch
                ? () => ref.read(appSessionProvider.notifier).startSearch()
                : null,
            icon: const Icon(Icons.manage_search),
            label: const Text('Search'),
          ),
        OutlinedButton.icon(
          onPressed: scanning
              ? null
              : () async {
                  final results = await showBatchReplaceDialog(context, ref);
                  if (results == null || !context.mounted) return;
                  final ok = results
                      .where((r) => r.status == ReplaceStatus.replaced)
                      .length;
                  final fail = results
                      .where((r) => r.status == ReplaceStatus.failed)
                      .length;
                  final skip = results
                      .where((r) => r.status == ReplaceStatus.skipped)
                      .length;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Batch replace finished · $ok files · $skip skipped · $fail failed',
                      ),
                    ),
                  );
                },
          icon: const Icon(Icons.playlist_add_check),
          label: const Text('Batch replace'),
        ),
      ],
    );
  }
}
