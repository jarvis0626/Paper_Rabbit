import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/theme_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('defaults to the phone setting when nothing is saved', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await loadThemeMode(), ThemeMode.system);
  });

  test('saves the chosen mode and reads it back', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container.read(themeModeProvider.notifier).set(ThemeMode.light);

    expect(container.read(themeModeProvider), ThemeMode.light);
    expect(await loadThemeMode(), ThemeMode.light);
  });

  test('ignores an unknown saved value', () async {
    SharedPreferences.setMockInitialValues({'themeMode': 'sepia'});
    expect(await loadThemeMode(), ThemeMode.system);
  });
}
