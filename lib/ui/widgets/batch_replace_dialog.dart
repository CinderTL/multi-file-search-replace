import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/job_template.dart';
import '../../models/replace_result.dart';
import '../../models/replacement_job.dart';
import '../../providers/scan_provider.dart';
import '../../services/batch_job_service.dart';

Future<List<ReplaceFileResult>?> showBatchReplaceDialog(
  BuildContext context,
  WidgetRef ref,
) {
  return showDialog<List<ReplaceFileResult>>(
    context: context,
    barrierDismissible: false,
    builder: (context) => const _BatchReplaceDialog(),
  );
}

class _BatchReplaceDialog extends ConsumerStatefulWidget {
  const _BatchReplaceDialog();

  @override
  ConsumerState<_BatchReplaceDialog> createState() =>
      _BatchReplaceDialogState();
}

class _BatchReplaceDialogState extends ConsumerState<_BatchReplaceDialog> {
  final _source = TextEditingController();
  final _service = BatchJobService();
  String? _error;
  bool _scanning = false;
  bool _applying = false;
  List<RulePreview> _previews = const [];

  @override
  void dispose() {
    _source.dispose();
    super.dispose();
  }

  Future<void> _copyTemplate() async {
    await Clipboard.setData(
      const ClipboardData(text: replacementJobLlmTemplate),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Prompt copied')),
    );
  }

  Future<void> _importFile() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Replacement job',
          extensions: ['json', 'csv', 'txt'],
        ),
      ],
    );
    if (file == null) return;
    final text = await file.readAsString();
    setState(() {
      _source.text = text;
      _error = null;
      _previews = const [];
    });
  }

  Future<void> _findMatches() async {
    final session = ref.read(appSessionProvider);
    final folder = session.folderPath;
    if (folder == null) {
      setState(() => _error = 'Open a folder first');
      return;
    }

    ReplacementJob job;
    try {
      job = ReplacementJob.parse(_source.text);
    } on FormatException catch (e) {
      setState(() {
        _error = e.message;
        _previews = const [];
      });
      return;
    }

    setState(() {
      _error = null;
      _scanning = true;
    });
    try {
      final previews = await _service.preview(
        rootPath: folder,
        rules: job.rules,
        enabledExtensions: session.enabledExtensions,
        caseSensitive: session.caseSensitive,
      );
      setState(() {
        _previews = [
          for (final preview in previews)
            preview.copyWith(selected: preview.matchCount > 0),
        ];
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _run() async {
    final selected = _previews.where((p) => p.selected).toList();
    if (selected.isEmpty) return;
    setState(() {
      _applying = true;
      _error = null;
    });
    try {
      final results = await _service.apply(
        previews: _previews,
        caseSensitive: ref.read(appSessionProvider).caseSensitive,
        createBackup: ref.read(appSessionProvider).createBackup,
      );
      if (!mounted) return;
      Navigator.pop(context, results);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = ref.watch(appSessionProvider);
    final busy = _scanning || _applying;
    final selectedCount = _previews.where((p) => p.selected).length;
    final selectedHits = _previews
        .where((p) => p.selected)
        .fold<int>(0, (sum, p) => sum + p.matchCount);

    return AlertDialog(
      title: const Text('Batch replace'),
      content: SizedBox(
        width: 760,
        height: 640,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'If you have a lot of files to audit, copy the prompt below and give it to an LLM with those files. Ask it to list the mistakes in this format. Then paste the JSON or CSV it returns, or import the file, and click Find matches.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  'Prompt for the LLM',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: busy ? null : _copyTemplate,
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Copy prompt'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 150,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: Scrollbar(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: SelectableText(
                      replacementJobLlmTemplate.trim(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Paste LLM output',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: busy ? null : _importFile,
                  icon: const Icon(Icons.file_open, size: 18),
                  label: const Text('Import file'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              flex: 2,
              child: TextField(
                controller: _source,
                enabled: !busy,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                ),
                decoration: const InputDecoration(
                  hintText: 'Paste JSON or CSV here…',
                  alignLabelWithHint: true,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                onPressed: busy || session.folderPath == null
                    ? null
                    : _findMatches,
                icon: _scanning
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.search),
                label: Text(_scanning ? 'Scanning…' : 'Find matches'),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            if (_previews.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    '$selectedCount of ${_previews.length} selected · $selectedHits hits',
                    style: theme.textTheme.labelMedium,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                              _previews = [
                                for (final p in _previews)
                                  p.copyWith(selected: p.matchCount > 0),
                              ];
                            }),
                    child: const Text('Hits only'),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                              _previews = [
                                for (final p in _previews)
                                  p.copyWith(selected: false),
                              ];
                            }),
                    child: const Text('None'),
                  ),
                ],
              ),
              Expanded(
                flex: 3,
                child: Card(
                  margin: EdgeInsets.zero,
                  child: ListView.separated(
                    itemCount: _previews.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final preview = _previews[index];
                      final muted = preview.matchCount == 0;
                      return CheckboxListTile(
                        value: preview.selected,
                        onChanged: busy
                            ? null
                            : (v) => setState(() {
                                  _previews = [
                                    for (var i = 0; i < _previews.length; i++)
                                      if (i == index)
                                        preview.copyWith(
                                          selected: v ?? false,
                                        )
                                      else
                                        _previews[i],
                                  ];
                                }),
                        dense: true,
                        title: Text(
                          '${preview.rule.find}  →  ${preview.rule.replace}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: muted
                                ? theme.colorScheme.onSurfaceVariant
                                : null,
                          ),
                        ),
                        subtitle: Text(
                          '${preview.matchCount} hits · ${preview.fileCount} files${preview.rule.exact ? ' · exact' : ''}',
                        ),
                      );
                    },
                  ),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Create .bak backups'),
                value: session.createBackup,
                onChanged: busy
                    ? null
                    : (v) => ref
                        .read(appSessionProvider.notifier)
                        .setCreateBackup(v),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        FilledButton(
          onPressed: busy || selectedCount == 0 ? null : _run,
          child: Text(_applying ? 'Replacing…' : 'Run selected'),
        ),
      ],
    );
  }
}
