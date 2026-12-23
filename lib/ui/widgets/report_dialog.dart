import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/scan_provider.dart';
import '../../services/report_exporter.dart';

Future<void> showReportDialog(BuildContext context, WidgetRef ref) async {
  var format = ReportFormat.csv;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setLocal) {
          return AlertDialog(
            title: const Text('Export report'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final f in ReportFormat.values)
                  ListTile(
                    title: Text(f.name.toUpperCase()),
                    leading: Icon(
                      format == f
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                    ),
                    onTap: () => setLocal(() => format = f),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Save'),
              ),
            ],
          );
        },
      );
    },
  );

  if (confirmed != true || !context.mounted) return;

  final ext = switch (format) {
    ReportFormat.csv => 'csv',
    ReportFormat.txt => 'txt',
    ReportFormat.pdf => 'pdf',
  };

  final location = await getSaveLocation(
    suggestedName: 'search-report.$ext',
    acceptedTypeGroups: [
      XTypeGroup(label: ext.toUpperCase(), extensions: [ext]),
    ],
  );
  if (location == null) return;

  final session = ref.read(appSessionProvider);
  final hits = session.hits
      .where((h) => session.selectedPaths.contains(h.path))
      .toList();

  try {
    await ReportExporter().export(
      hits: hits,
      outputPath: location.path,
      format: format,
      query: session.query,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report saved to ${location.path}')),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to export: $e')),
      );
    }
  }
}
