// Copyright (C) 2025 Wiktor Surala
// This file is part of Sudoku App.
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.

import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalizationService extends ChangeNotifier {
  static const _key = 'language';
  static const supportedLocales = ['de', 'en', 'es', 'fr', 'zh', 'pt'];

  Map<String, String> _strings = {};
  String _locale = 'en';

  String get locale => _locale;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved != null && supportedLocales.contains(saved)) {
      _locale = saved;
    } else {
      final deviceLang = PlatformDispatcher.instance.locale.languageCode;
      _locale = supportedLocales.contains(deviceLang) ? deviceLang : 'en';
    }
    await _loadStrings();
  }

  Future<void> setLocale(String code) async {
    if (!supportedLocales.contains(code) || code == _locale) return;
    _locale = code;
    await _loadStrings();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, code);
  }

  Future<void> _loadStrings() async {
    final json = await rootBundle.loadString('assets/lang/$_locale.json');
    final map = jsonDecode(json) as Map<String, dynamic>;
    _strings = map.map((k, v) => MapEntry(k, v.toString()));
  }

  String t(String key, [Map<String, String>? params]) {
    var value = _strings[key] ?? key;
    if (params != null) {
      for (final entry in params.entries) {
        value = value.replaceAll('{${entry.key}}', entry.value);
      }
    }
    return value;
  }

  static String localeName(String code) => switch (code) {
        'de' => 'Deutsch',
        'en' => 'English',
        'es' => 'Español',
        'fr' => 'Français',
        'zh' => '中文',
        'pt' => 'Português',
        _ => code,
      };
}
