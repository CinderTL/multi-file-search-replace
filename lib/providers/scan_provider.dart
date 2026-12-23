import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/file_type_group.dart';
import '../models/hit_sort.dart';
import '../models/replace_result.dart';
import '../models/scan_options.dart';
import '../models/scan_progress.dart';
import '../models/search_hit.dart';
import '../services/folder_scanner.dart';
import '../services/replace_service.dart';
import 'theme_provider.dart';

class AppSessionState {
  const AppSessionState({
    this.folderPath,
    this.query = '',
    this.replacement = '',
    this.caseSensitive = false,
    this.exact = false,
    this.createBackup = true,
    this.enabledExtensions = const {},
    this.expandedGroups = const {},
    this.progress = const ScanProgress(),
    this.sort = const HitSort(),
    this.selectedPaths = const {},
    this.selectedHitPath,
    this.replaceResults = const [],
  });

  final String? folderPath;
  final String query;
  final String replacement;
  final bool caseSensitive;
  final bool exact;
  final bool createBackup;
  final Set<String> enabledExtensions;
  final Set<FileTypeGroupId> expandedGroups;
  final ScanProgress progress;
  final HitSort sort;
  final Set<String> selectedPaths;
  final String? selectedHitPath;
  final List<ReplaceFileResult> replaceResults;

  /// Matches in the order given by [sort].
  List<SearchHit> get hits => progress.hits;

  SearchHit? get selectedHit {
    final path = selectedHitPath;
    if (path == null) return null;
    for (final h in hits) {
      if (h.path == path) return h;
    }
    return null;
  }

  AppSessionState copyWith({
    String? folderPath,
    bool clearFolder = false,
    String? query,
    String? replacement,
    bool? caseSensitive,
    bool? exact,
    bool? createBackup,
    Set<String>? enabledExtensions,
    Set<FileTypeGroupId>? expandedGroups,
    ScanProgress? progress,
    HitSort? sort,
    Set<String>? selectedPaths,
    String? selectedHitPath,
    bool clearSelectedHit = false,
    List<ReplaceFileResult>? replaceResults,
  }) {
    return AppSessionState(
      folderPath: clearFolder ? null : (folderPath ?? this.folderPath),
      query: query ?? this.query,
      replacement: replacement ?? this.replacement,
      caseSensitive: caseSensitive ?? this.caseSensitive,
      exact: exact ?? this.exact,
      createBackup: createBackup ?? this.createBackup,
      enabledExtensions: enabledExtensions ?? this.enabledExtensions,
      expandedGroups: expandedGroups ?? this.expandedGroups,
      progress: progress ?? this.progress,
      sort: sort ?? this.sort,
      selectedPaths: selectedPaths ?? this.selectedPaths,
      selectedHitPath:
          clearSelectedHit ? null : (selectedHitPath ?? this.selectedHitPath),
      replaceResults: replaceResults ?? this.replaceResults,
    );
  }
}

class AppSessionNotifier extends Notifier<AppSessionState> {
  late final FolderScanner _scanner;
  late final ReplaceService _replaceService;
  StreamSubscription<ScanProgress>? _sub;

  @override
  AppSessionState build() {
    _scanner = FolderScanner();
    _replaceService = ReplaceService();
    ref.onDispose(() {
      _sub?.cancel();
      _scanner.cancel();
    });

    // Load prefs asynchronously
    Future.microtask(_hydratePrefs);

    return AppSessionState(
      enabledExtensions: FileTypeGroup.allExtensions(),
    );
  }

  Future<void> _hydratePrefs() async {
    final prefs = ref.read(preferencesProvider);
    final caseSensitive = await prefs.loadCaseSensitive();
    final exact = await prefs.loadExactMatch();
    final backup = await prefs.loadCreateBackup();
    final sort = await prefs.loadHitSort();
    // Always start with no folder selected (do not restore last folder).
    await prefs.clearLastFolder();
    state = state.copyWith(
      caseSensitive: caseSensitive,
      exact: exact,
      createBackup: backup,
      sort: sort,
      clearFolder: true,
    );
  }

  void setFolder(String path) {
    state = state.copyWith(
      folderPath: path,
      progress: const ScanProgress(),
      selectedPaths: {},
      clearSelectedHit: true,
      replaceResults: const [],
    );
  }

  void setQuery(String query) {
    state = state.copyWith(query: query);
  }

  void setReplacement(String value) {
    state = state.copyWith(replacement: value);
  }

  void setCaseSensitive(bool value) {
    state = state.copyWith(caseSensitive: value);
    ref.read(preferencesProvider).saveCaseSensitive(value);
  }

  void setExact(bool value) {
    state = state.copyWith(exact: value);
    ref.read(preferencesProvider).saveExactMatch(value);
  }

  void setCreateBackup(bool value) {
    state = state.copyWith(createBackup: value);
    ref.read(preferencesProvider).saveCreateBackup(value);
  }

  void setSort(HitSort sort) {
    state = state.copyWith(
      sort: sort,
      progress: state.progress.copyWith(hits: sort.apply(state.hits)),
    );
    ref.read(preferencesProvider).saveHitSort(sort);
  }

  void toggleGroup(FileTypeGroup group, bool enabled) {
    final next = {...state.enabledExtensions};
    if (enabled) {
      next.addAll(group.extensions);
    } else {
      next.removeAll(group.extensions);
    }
    state = state.copyWith(enabledExtensions: next);
  }

  void toggleExtension(String ext, bool enabled) {
    final next = {...state.enabledExtensions};
    if (enabled) {
      next.add(ext);
    } else {
      next.remove(ext);
    }
    state = state.copyWith(enabledExtensions: next);
  }

  void toggleExpandedGroup(FileTypeGroupId id) {
    final next = {...state.expandedGroups};
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = state.copyWith(expandedGroups: next);
  }

  void selectHit(String? path) {
    if (path == null) {
      state = state.copyWith(clearSelectedHit: true);
    } else {
      state = state.copyWith(selectedHitPath: path);
    }
  }

  void setPathSelected(String path, bool selected) {
    final next = {...state.selectedPaths};
    if (selected) {
      next.add(path);
    } else {
      next.remove(path);
    }
    state = state.copyWith(selectedPaths: next);
  }

  void selectAllHits() {
    state = state.copyWith(
      selectedPaths: state.hits.map((h) => h.path).toSet(),
    );
  }

  void selectNone() {
    state = state.copyWith(selectedPaths: {});
  }

  void invertSelection() {
    final all = state.hits.map((h) => h.path).toSet();
    final next = all.difference(state.selectedPaths);
    state = state.copyWith(selectedPaths: next);
  }

  void selectByExtensions(Set<String> extensions, {required bool selected}) {
    final next = {...state.selectedPaths};
    for (final h in state.hits) {
      if (!extensions.contains(h.extension)) continue;
      if (selected) {
        next.add(h.path);
      } else {
        next.remove(h.path);
      }
    }
    state = state.copyWith(selectedPaths: next);
  }

  Future<void> startSearch() async {
    final folder = state.folderPath;
    final query = state.query.trim();
    if (folder == null || query.isEmpty) return;

    await _sub?.cancel();
    await _scanner.cancel();

    state = state.copyWith(
      progress: const ScanProgress(phase: ScanPhase.scanning),
      selectedPaths: {},
      clearSelectedHit: true,
      replaceResults: const [],
    );

    final options = ScanOptions(
      rootPath: folder,
      query: query,
      enabledExtensions: state.enabledExtensions,
      caseSensitive: state.caseSensitive,
      exact: state.exact,
    );

    _sub = _scanner.scan(options).listen((event) {
      final progress = event.copyWith(hits: state.sort.apply(event.hits));
      final selected = progress.hits.map((h) => h.path).toSet();
      state = state.copyWith(
        progress: progress,
        selectedPaths: progress.phase == ScanPhase.done
            ? selected
            : state.selectedPaths,
        selectedHitPath: progress.hits.isNotEmpty
            ? (state.selectedHitPath ?? progress.hits.first.path)
            : null,
      );
    });
  }

  Future<void> cancelSearch() async {
    await _scanner.cancel();
    state = state.copyWith(
      progress: state.progress.copyWith(
        phase: ScanPhase.cancelled,
        message: 'Cancelled',
      ),
    );
  }

  Future<List<ReplaceFileResult>> runReplace() async {
    state = state.copyWith(
      progress: state.progress.copyWith(phase: ScanPhase.replacing),
    );
    final results = await _replaceService.replaceSelected(
      hits: state.hits,
      selectedPaths: state.selectedPaths,
      query: state.query,
      replacement: state.replacement,
      caseSensitive: state.caseSensitive,
      exact: state.exact,
      createBackup: state.createBackup,
    );
    state = state.copyWith(
      replaceResults: results,
      progress: state.progress.copyWith(phase: ScanPhase.done),
    );
    return results;
  }
}

final appSessionProvider =
    NotifierProvider<AppSessionNotifier, AppSessionState>(AppSessionNotifier.new);
