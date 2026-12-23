import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/theme_provider.dart';

class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider).value ?? ThemeMode.system;
    final (icon, label) = switch (mode) {
      ThemeMode.light => (Icons.light_mode_outlined, 'Light'),
      ThemeMode.dark => (Icons.dark_mode_outlined, 'Dark'),
      ThemeMode.system => (Icons.brightness_auto_outlined, 'System'),
    };

    return Tooltip(
      message: 'Theme: $label (click to cycle)',
      child: IconButton(
        onPressed: () => ref.read(themeModeProvider.notifier).cycle(),
        icon: Icon(icon),
      ),
    );
  }
}
