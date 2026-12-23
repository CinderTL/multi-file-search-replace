import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/replace_result.dart';
import '../../providers/scan_provider.dart';

Future<List<ReplaceFileResult>?> showReplaceDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final session = ref.read(appSessionProvider);
  final controller = TextEditingController(text: session.replacement);

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Replace in selected files'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Find: ${session.query}'),
              if (session.exact) ...[
                const SizedBox(height: 8),
                Text(
                  'Exact match is on — will not replace a find term inside a longer word.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'Replace with',
                ),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              StatefulBuilder(
                builder: (context, setLocal) {
                  final backup = ref.watch(
                    appSessionProvider.select((s) => s.createBackup),
                  );
                  return SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Create .bak backups'),
                    value: backup,
                    onChanged: (v) {
                      ref.read(appSessionProvider.notifier).setCreateBackup(v);
                      setLocal(() {});
                    },
                  );
                },
              ),
              Text(
                'PDF and EPUB selections will be skipped.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Replace'),
          ),
        ],
      );
    },
  );

  if (confirmed != true) {
    controller.dispose();
    return null;
  }

  ref.read(appSessionProvider.notifier).setReplacement(controller.text);
  controller.dispose();
  return ref.read(appSessionProvider.notifier).runReplace();
}
