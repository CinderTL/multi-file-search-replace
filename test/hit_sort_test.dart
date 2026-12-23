import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multi_file_search/models/hit_sort.dart';
import 'package:multi_file_search/models/scan_progress.dart';
import 'package:multi_file_search/models/search_hit.dart';
import 'package:multi_file_search/providers/scan_provider.dart';
import 'package:multi_file_search/services/preferences.dart';
import 'package:multi_file_search/ui/widgets/results_table.dart';
import 'package:shared_preferences/shared_preferences.dart';

SearchHit hit(String path, String ext, int matches, int modified, int size) =>
    SearchHit(
      path: path,
      extension: ext,
      matchCount: matches,
      snippets: const [],
      modifiedMs: modified,
      sizeBytes: size,
    );

final hits = [
  hit('/b/Chapter 291.docx', '.docx', 1, 30, 200),
  hit('/a/chapter 36.txt', '.txt', 9, 10, 300),
  hit('/c/Chapter 4.docx', '.docx', 1, 20, 100),
];

List<String> order(HitSort sort) => [
      for (final h in sort.apply(hits))
        RegExp(r'\d+').firstMatch(h.path)!.group(0)!,
    ];

class _SeededNotifier extends AppSessionNotifier {
  @override
  AppSessionState build() {
    super.build();
    return AppSessionState(
      folderPath: '/',
      progress: ScanProgress(
        phase: ScanPhase.done,
        hits: const HitSort().apply(hits),
      ),
    );
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('default is natural, case-insensitive name order', () {
    expect(order(const HitSort()), ['4', '36', '291']);
    expect(order(const HitSort(ascending: false)), ['291', '36', '4']);
  });

  test('sorts by each other field, breaking ties by name', () {
    HitSort by(HitSortField f) => HitSort(field: f, ascending: f.defaultAscending);
    expect(order(by(HitSortField.matches)), ['36', '4', '291']);
    expect(order(by(HitSortField.type)), ['4', '291', '36']);
    expect(order(by(HitSortField.modified)), ['291', '4', '36']);
    expect(order(by(HitSortField.size)), ['36', '291', '4']);
  });

  test('sort preference round-trips and defaults to name', () async {
    final prefs = PreferencesService();
    expect((await prefs.loadHitSort()).field, HitSortField.name);
    await prefs.saveHitSort(
      const HitSort(field: HitSortField.size, ascending: true),
    );
    final loaded = await prefs.loadHitSort();
    expect(loaded.field, HitSortField.size);
    expect(loaded.ascending, isTrue);
  });

  testWidgets('toolbar wraps instead of overflowing when narrow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appSessionProvider.overrideWith(_SeededNotifier.new)],
        child: const MaterialApp(home: Scaffold(body: ResultsTable())),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('menu and direction button reorder the list', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appSessionProvider.overrideWith(_SeededNotifier.new)],
        child: const MaterialApp(home: Scaffold(body: ResultsTable())),
      ),
    );
    await tester.pumpAndSettle();
    double y(String name) => tester.getTopLeft(find.text(name)).dy;

    expect(y('Chapter 4.docx'), lessThan(y('chapter 36.txt')));
    expect(y('chapter 36.txt'), lessThan(y('Chapter 291.docx')));

    await tester.tap(find.text('Sort: Name'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Matches'));
    await tester.pumpAndSettle();
    expect(find.text('Sort: Matches'), findsOneWidget);
    expect(y('chapter 36.txt'), lessThan(y('Chapter 4.docx')));

    await tester.tap(find.byIcon(Icons.arrow_downward));
    await tester.pumpAndSettle();
    expect(y('chapter 36.txt'), greaterThan(y('Chapter 291.docx')));
  });
}
