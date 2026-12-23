import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:multi_file_search/app.dart';

void main() {
  testWidgets('app boots with title', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ProviderScope(child: MultiFileSearchApp()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Multi-File Search'), findsWidgets);
    expect(find.text('Open folder'), findsOneWidget);
    expect(find.text('Exact match'), findsOneWidget);
    expect(find.text('Batch replace'), findsOneWidget);
  });

  testWidgets('batch replace dialog shows prompt without a folder', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ProviderScope(child: MultiFileSearchApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Batch replace'));
    await tester.pumpAndSettle();
    expect(find.text('Copy prompt'), findsOneWidget);
    expect(find.text('Paste LLM output'), findsOneWidget);
    expect(find.text('Import file'), findsOneWidget);
    expect(find.textContaining('Output ONLY valid JSON'), findsOneWidget);
    expect(find.text('Find matches'), findsOneWidget);
  });
}
