import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/scan_progress.dart';
import '../../providers/scan_provider.dart';

class ProgressBanner extends ConsumerWidget {
  const ProgressBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(appSessionProvider.select((s) => s.progress));
    if (progress.phase == ScanPhase.idle) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final scanning = progress.phase == ScanPhase.scanning ||
        progress.phase == ScanPhase.replacing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (scanning) const LinearProgressIndicator(minHeight: 2),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _label(progress),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  String _label(ScanProgress progress) {
    switch (progress.phase) {
      case ScanPhase.scanning:
        return 'Scanning… ${progress.filesScanned} files · '
            '${progress.filesMatched} matches · skipped ${progress.filesSkipped}'
            '${progress.currentPath.isEmpty ? '' : ' · ${progress.currentPath}'}';
      case ScanPhase.replacing:
        return 'Replacing in selected files…';
      case ScanPhase.done:
        return 'Done · ${progress.filesMatched} files with matches '
            '(${progress.filesScanned} scanned, ${progress.filesSkipped} skipped)';
      case ScanPhase.cancelled:
        return 'Cancelled';
      case ScanPhase.error:
        return 'Error: ${progress.message}';
      case ScanPhase.idle:
        return '';
    }
  }
}
