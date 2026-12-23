import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/file_type_group.dart';
import '../../models/replace_result.dart';
import '../../providers/scan_provider.dart';
import '../../services/platform_integration.dart';
import 'replace_dialog.dart';
import 'report_dialog.dart';

class BottomActions extends ConsumerWidget {
  const BottomActions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(appSessionProvider);
    final selected = session.selectedPaths;
    final replaceable = session.hits
        .where(
          (h) =>
              selected.contains(h.path) && FileTypeGroup.canReplacePath(h.path),
        )
        .length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 900;
        final status = Text(
          '${selected.length} selected · $replaceable replaceable',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
          overflow: TextOverflow.ellipsis,
        );

        final actions = Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.end,
          children: [
            TextButton.icon(
              onPressed: () async {
                final msg = await PlatformIntegration.install();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(msg)),
                  );
                }
              },
              icon: const Icon(Icons.menu_open),
              label: Text(compact ? 'Right-click' : 'Add to Right Click Menu'),
            ),
            OutlinedButton.icon(
              onPressed: selected.isEmpty
                  ? null
                  : () => showReportDialog(context, ref),
              icon: const Icon(Icons.description_outlined),
              label: const Text('Export report'),
            ),
            FilledButton.icon(
              onPressed: replaceable == 0
                  ? null
                  : () async {
                      final results = await showReplaceDialog(context, ref);
                      if (results != null && context.mounted) {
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
                              'Replace finished · $ok replaced · $skip skipped · $fail failed',
                            ),
                          ),
                        );
                      }
                    },
              icon: const Icon(Icons.find_replace),
              label: const Text('Replace'),
            ),
          ],
        );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              status,
              const SizedBox(height: 8),
              actions,
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: status),
            actions,
          ],
        );
      },
    );
  }
}
