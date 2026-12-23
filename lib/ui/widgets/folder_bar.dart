import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../providers/scan_provider.dart';
import 'about_dialog.dart';
import 'theme_toggle.dart';

class FolderBar extends ConsumerWidget {
  const FolderBar({super.key});

  Future<void> _pickFolder(WidgetRef ref) async {
    final path = await getDirectoryPath(confirmButtonText: 'Select folder');
    if (path != null) {
      ref.read(appSessionProvider.notifier).setFolder(path);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folder = ref.watch(appSessionProvider.select((s) => s.folderPath));
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final title = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Multi-File Search  v${AppConstants.version}',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              folder ?? 'No folder selected',
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        );

        final actions = Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.end,
          children: [
            OutlinedButton(
              onPressed: () => showAboutAppDialog(context),
              child: const Text('About'),
            ),
            const ThemeToggleButton(),
            FilledButton.icon(
              onPressed: () => _pickFolder(ref),
              icon: const Icon(Icons.folder_open),
              label: const Text('Open folder'),
            ),
          ],
        );

        if (constraints.maxWidth < 900) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              title,
              const SizedBox(height: 12),
              actions,
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: title),
            actions,
          ],
        );
      },
    );
  }
}
