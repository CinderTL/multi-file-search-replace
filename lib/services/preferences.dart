import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/hit_sort.dart';

class PreferencesService {
  static const _themeKey = 'theme_mode';
  static const _lastFolderKey = 'last_folder';
  static const _caseKey = 'case_sensitive';
  static const _exactKey = 'exact_match';
  static const _backupKey = 'create_backup';
  static const _sortFieldKey = 'sort_field';
  static const _sortAscendingKey = 'sort_ascending';

  Future<ThemeMode> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_themeKey);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_themeKey, raw);
  }

  Future<String?> loadLastFolder() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastFolderKey);
  }

  Future<void> saveLastFolder(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastFolderKey, path);
  }

  Future<void> clearLastFolder() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastFolderKey);
  }

  Future<bool> loadCaseSensitive() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_caseKey) ?? false;
  }

  Future<void> saveCaseSensitive(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_caseKey, value);
  }

  Future<bool> loadExactMatch() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_exactKey) ?? false;
  }

  Future<void> saveExactMatch(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_exactKey, value);
  }

  Future<bool> loadCreateBackup() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_backupKey) ?? true;
  }

  Future<void> saveCreateBackup(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_backupKey, value);
  }

  Future<HitSort> loadHitSort() async {
    final prefs = await SharedPreferences.getInstance();
    final field = HitSortField.values.asNameMap()[prefs.getString(_sortFieldKey)] ??
        HitSortField.name;
    return HitSort(
      field: field,
      ascending: prefs.getBool(_sortAscendingKey) ?? field.defaultAscending,
    );
  }

  Future<void> saveHitSort(HitSort sort) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sortFieldKey, sort.field.name);
    await prefs.setBool(_sortAscendingKey, sort.ascending);
  }
}
