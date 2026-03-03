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

import 'dart:io';

import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/difficulty.dart';
import '../models/game_statistics.dart';

class DatabaseService {
  static Database? _db;

  static Future<void> init() async {
    if (Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }

  static Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'sudoku.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE statistics (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            difficulty TEXT NOT NULL,
            time_seconds INTEGER NOT NULL,
            completed_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE streak (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            current_streak INTEGER NOT NULL DEFAULT 0,
            best_streak INTEGER NOT NULL DEFAULT 0,
            last_completed_date TEXT
          )
        ''');
        await db.insert('streak', {
          'id': 1,
          'current_streak': 0,
          'best_streak': 0,
        });
      },
    );
    return _db!;
  }

  static Future<void> addResult(GameStatistics stat) async {
    final db = await database;
    await db.insert('statistics', stat.toMap());
    await _updateStreak(db);
  }

  static Future<void> _updateStreak(Database db) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final rows = await db.query('streak', where: 'id = 1');
    final row = rows.first;
    final lastDate = row['last_completed_date'] as String?;
    int current = row['current_streak'] as int;
    int best = row['best_streak'] as int;

    if (lastDate == today) {
      return;
    }

    final yesterday = DateTime.now()
        .subtract(const Duration(days: 1))
        .toIso8601String()
        .substring(0, 10);

    if (lastDate == yesterday) {
      current++;
    } else {
      current = 1;
    }

    if (current > best) best = current;

    await db.update(
      'streak',
      {
        'current_streak': current,
        'best_streak': best,
        'last_completed_date': today,
      },
      where: 'id = 1',
    );
  }

  static Future<StreakData> getStreak() async {
    final db = await database;
    final rows = await db.query('streak', where: 'id = 1');
    final row = rows.first;
    return StreakData(
      currentStreak: row['current_streak'] as int,
      bestStreak: row['best_streak'] as int,
      lastCompletedDate: row['last_completed_date'] as String?,
    );
  }

  static Future<DifficultyStats> getStatsFor(Difficulty difficulty) async {
    final db = await database;
    final result = await db.rawQuery(
      '''SELECT COUNT(*) as count,
             MIN(time_seconds) as best,
             AVG(time_seconds) as avg
         FROM statistics WHERE difficulty = ?''',
      [difficulty.name],
    );
    final row = result.first;
    return DifficultyStats(
      solved: (row['count'] as int?) ?? 0,
      bestTimeSeconds: row['best'] as int?,
      avgTimeSeconds: (row['avg'] as num?)?.toDouble(),
    );
  }
}
