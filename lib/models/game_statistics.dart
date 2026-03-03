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

class GameStatistics {
  final int? id;
  final String difficulty;
  final int timeSeconds;
  final String completedAt;

  GameStatistics({
    this.id,
    required this.difficulty,
    required this.timeSeconds,
    required this.completedAt,
  });

  Map<String, dynamic> toMap() => {
        'difficulty': difficulty,
        'time_seconds': timeSeconds,
        'completed_at': completedAt,
      };

  factory GameStatistics.fromMap(Map<String, dynamic> map) {
    return GameStatistics(
      id: map['id'] as int?,
      difficulty: map['difficulty'] as String,
      timeSeconds: map['time_seconds'] as int,
      completedAt: map['completed_at'] as String,
    );
  }
}

class StreakData {
  final int currentStreak;
  final int bestStreak;
  final String? lastCompletedDate;

  StreakData({
    required this.currentStreak,
    required this.bestStreak,
    this.lastCompletedDate,
  });
}

class DifficultyStats {
  final int solved;
  final int? bestTimeSeconds;
  final double? avgTimeSeconds;

  DifficultyStats({
    required this.solved,
    this.bestTimeSeconds,
    this.avgTimeSeconds,
  });

  String get bestTimeFormatted => _format(bestTimeSeconds);
  String get avgTimeFormatted => _format(avgTimeSeconds?.round());

  String _format(int? seconds) {
    if (seconds == null) return '-';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}
