import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku_app/services/theme_service.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('default state', () {
    test('default mode is ThemeMode.system', () {
      final service = ThemeService();
      expect(service.mode, ThemeMode.system);
    });
  });

  group('load()', () {
    test('reads saved theme from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
      final service = ThemeService();
      await service.load();

      expect(service.mode, ThemeMode.dark);
    });

    test('reads light theme correctly', () async {
      SharedPreferences.setMockInitialValues({'theme_mode': 'light'});
      final service = ThemeService();
      await service.load();

      expect(service.mode, ThemeMode.light);
    });

    test('reads system theme correctly', () async {
      SharedPreferences.setMockInitialValues({'theme_mode': 'system'});
      final service = ThemeService();
      await service.load();

      expect(service.mode, ThemeMode.system);
    });

    test('falls back to system for invalid stored value', () async {
      SharedPreferences.setMockInitialValues({'theme_mode': 'invalid_value'});
      final service = ThemeService();
      await service.load();

      expect(service.mode, ThemeMode.system);
    });

    test('stays system when no value is stored', () async {
      SharedPreferences.setMockInitialValues({});
      final service = ThemeService();
      await service.load();

      expect(service.mode, ThemeMode.system);
    });
  });

  group('setMode()', () {
    test('updates mode to dark', () async {
      final service = ThemeService();
      await service.setMode(ThemeMode.dark);

      expect(service.mode, ThemeMode.dark);
    });

    test('updates mode to light', () async {
      final service = ThemeService();
      await service.setMode(ThemeMode.light);

      expect(service.mode, ThemeMode.light);
    });

    test('persists mode to SharedPreferences', () async {
      final service = ThemeService();
      await service.setMode(ThemeMode.dark);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('theme_mode'), 'dark');
    });

    test('persisted mode survives reload', () async {
      final service1 = ThemeService();
      await service1.setMode(ThemeMode.light);

      // Simulate fresh service reading persisted value
      final service2 = ThemeService();
      await service2.load();

      expect(service2.mode, ThemeMode.light);
    });
  });

  group('toggle()', () {
    test('cycles light -> dark -> system -> light', () async {
      final service = ThemeService();

      // Start from light
      await service.setMode(ThemeMode.light);
      expect(service.mode, ThemeMode.light);

      // light -> dark
      await service.toggle();
      expect(service.mode, ThemeMode.dark);

      // dark -> system
      await service.toggle();
      expect(service.mode, ThemeMode.system);

      // system -> light
      await service.toggle();
      expect(service.mode, ThemeMode.light);
    });

    test('persists after toggle', () async {
      final service = ThemeService();
      await service.setMode(ThemeMode.light);
      await service.toggle();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('theme_mode'), 'dark');
    });
  });

  group('icon', () {
    test('returns light_mode icon for ThemeMode.light', () async {
      final service = ThemeService();
      await service.setMode(ThemeMode.light);
      expect(service.icon, Icons.light_mode);
    });

    test('returns dark_mode icon for ThemeMode.dark', () async {
      final service = ThemeService();
      await service.setMode(ThemeMode.dark);
      expect(service.icon, Icons.dark_mode);
    });

    test('returns brightness_auto icon for ThemeMode.system', () {
      final service = ThemeService();
      expect(service.icon, Icons.brightness_auto);
    });
  });

  group('notifies listeners', () {
    test('notifies on setMode()', () async {
      final service = ThemeService();
      int notifyCount = 0;
      service.addListener(() => notifyCount++);

      await service.setMode(ThemeMode.dark);
      expect(notifyCount, 1);
    });

    test('notifies on toggle()', () async {
      final service = ThemeService();
      int notifyCount = 0;
      service.addListener(() => notifyCount++);

      await service.toggle();
      expect(notifyCount, 1);
    });

    test('notifies on load() when value exists', () async {
      SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
      final service = ThemeService();
      int notifyCount = 0;
      service.addListener(() => notifyCount++);

      await service.load();
      expect(notifyCount, 1);
    });

    test('does not notify on load() when no saved value', () async {
      SharedPreferences.setMockInitialValues({});
      final service = ThemeService();
      int notifyCount = 0;
      service.addListener(() => notifyCount++);

      await service.load();
      expect(notifyCount, 0);
    });
  });
}
