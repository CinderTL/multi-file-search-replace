import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/scan_progress.dart';
import '../../providers/scan_provider.dart';
import '../widgets/bottom_actions.dart';
import '../widgets/folder_bar.dart';
import '../widgets/match_preview.dart';
import '../widgets/progress_banner.dart';
import '../widgets/results_table.dart';
import '../widgets/search_controls.dart';
import '../widgets/type_filter_strip.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          final phase = ref.read(appSessionProvider).progress.phase;
          if (phase == ScanPhase.scanning) {
            ref.read(appSessionProvider.notifier).cancelSearch();
          }
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const FolderBar(),
                  const SizedBox(height: 16),
                  const SearchControls(),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: const TypeFilterStrip(),
                    ),
                  ),
                  const ProgressBanner(),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: Row(
                        children: [
                          const Expanded(flex: 3, child: ResultsTable()),
                          VerticalDivider(
                            width: 1,
                            color: Theme.of(context)
                                .colorScheme
                                .outlineVariant
                                .withValues(alpha: 0.6),
                          ),
                          const Expanded(flex: 2, child: MatchPreview()),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const BottomActions(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
