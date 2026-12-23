import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/cli_args.dart';
import 'providers/scan_provider.dart';

void main(List<String> args) {
  WidgetsFlutterBinding.ensureInitialized();
  final initialFolder = folderFromArgs(args);

  runApp(
    ProviderScope(
      child: _Bootstrap(initialFolder: initialFolder),
    ),
  );
}

class _Bootstrap extends ConsumerStatefulWidget {
  const _Bootstrap({this.initialFolder});

  final String? initialFolder;

  @override
  ConsumerState<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends ConsumerState<_Bootstrap> {
  @override
  void initState() {
    super.initState();
    final folder = widget.initialFolder;
    if (folder != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(appSessionProvider.notifier).setFolder(folder);
      });
    }
  }

  @override
  Widget build(BuildContext context) => const MultiFileSearchApp();
}
