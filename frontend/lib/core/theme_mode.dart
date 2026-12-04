import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'themeMode';

/// The user's appearance choice: follow the phone, or force light or dark.
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  ThemeModeNotifier([this._initial = ThemeMode.system]);

  final ThemeMode _initial;

  @override
  ThemeMode build() => _initial;

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await (await SharedPreferences.getInstance()).setString(_key, mode.name);
  }
}

/// Reads the saved choice; falls back to the system setting.
Future<ThemeMode> loadThemeMode() async {
  final saved = (await SharedPreferences.getInstance()).getString(_key);
  return ThemeMode.values.asNameMap()[saved] ?? ThemeMode.system;
}
