import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/models/game_statistics.dart';

void main() {
  group('GameStatistics', () {
    test('constructor stores all required fields', () {
      final stats = GameStatistics(
        difficulty: 'easy',
        timeSeconds: 245,
        completedAt: '2025-06-15T14:30:00',
      );

      expect(stats.id, isNull);
      expect(stats.difficulty, 'easy');
      expect(stats.timeSeconds, 245);
      expect(stats.completedAt, '2025-06-15T14:30:00');
    });

    test('constructor with optional id', () {
      final stats = GameStatistics(
        id: 42,
        difficulty: 'hard',
        timeSeconds: 600,
        completedAt: '2025-12-01T09:00:00',
      );

      expect(stats.id, 42);
      expect(stats.difficulty, 'hard');
    });

    group('toMap()', () {
      test('produces correct map for database insertion', () {
        final stats = GameStatistics(
          difficulty: 'medium',
          timeSeconds: 310,
          completedAt: '2025-07-20T18:45:00',
        );

        final map = stats.toMap();

        expect(map['difficulty'], 'medium');
        expect(map['time_seconds'], 310);
        expect(map['completed_at'], '2025-07-20T18:45:00');
      });

      test('does not include id in map', () {
        final stats = GameStatistics(
          id: 10,
          difficulty: 'easy',
          timeSeconds: 120,
          completedAt: '2025-01-01T00:00:00',
        );

        final map = stats.toMap();

        expect(map.containsKey('id'), false);
        expect(map.length, 3);
      });
    });

    group('fromMap()', () {
      test('creates instance from database map with id', () {
        final map = {
          'id': 7,
          'difficulty': 'hard',
          'time_seconds': 890,
          'completed_at': '2025-08-10T12:00:00',
        };

        final stats = GameStatistics.fromMap(map);

        expect(stats.id, 7);
        expect(stats.difficulty, 'hard');
        expect(stats.timeSeconds, 890);
        expect(stats.completedAt, '2025-08-10T12:00:00');
      });

      test('creates instance from map without id', () {
        final map = {
          'id': null,
          'difficulty': 'easy',
          'time_seconds': 55,
          'completed_at': '2025-03-05T08:30:00',
        };

        final stats = GameStatistics.fromMap(map);

        expect(stats.id, isNull);
        expect(stats.difficulty, 'easy');
        expect(stats.timeSeconds, 55);
      });

      test('roundtrip through toMap and fromMap preserves data', () {
        final original = GameStatistics(
          difficulty: 'medium',
          timeSeconds: 425,
          completedAt: '2025-11-11T11:11:11',
        );

        final map = original.toMap();
        // fromMap expects id key, add null since toMap omits it
        map['id'] = null;
        final restored = GameStatistics.fromMap(map);

        expect(restored.id, isNull);
        expect(restored.difficulty, original.difficulty);
        expect(restored.timeSeconds, original.timeSeconds);
        expect(restored.completedAt, original.completedAt);
      });
    });
  });

  group('DifficultyStats', () {
    test('with solved equal to 0 and no times', () {
      final stats = DifficultyStats(solved: 0);

      expect(stats.solved, 0);
      expect(stats.bestTimeSeconds, isNull);
      expect(stats.avgTimeSeconds, isNull);
    });

    test('with solved equal to 0 formats times as dash', () {
      final stats = DifficultyStats(solved: 0);

      expect(stats.bestTimeFormatted, '-');
      expect(stats.avgTimeFormatted, '-');
    });

    test('with values formats bestTimeFormatted correctly', () {
      final stats = DifficultyStats(
        solved: 5,
        bestTimeSeconds: 125,
        avgTimeSeconds: 200.7,
      );

      // 125 seconds = 2 minutes 5 seconds
      expect(stats.bestTimeFormatted, '02:05');
    });

    test('with values formats avgTimeFormatted correctly', () {
      final stats = DifficultyStats(
        solved: 5,
        bestTimeSeconds: 125,
        avgTimeSeconds: 200.7,
      );

      // 200.7 rounds to 201 seconds = 3 minutes 21 seconds
      expect(stats.avgTimeFormatted, '03:21');
    });

    test('formats single-digit seconds with leading zero', () {
      final stats = DifficultyStats(
        solved: 1,
        bestTimeSeconds: 63,
        avgTimeSeconds: 63.0,
      );

      // 63 seconds = 1 minute 3 seconds
      expect(stats.bestTimeFormatted, '01:03');
      expect(stats.avgTimeFormatted, '01:03');
    });

    test('formats zero seconds correctly', () {
      final stats = DifficultyStats(
        solved: 1,
        bestTimeSeconds: 0,
        avgTimeSeconds: 0.0,
      );

      expect(stats.bestTimeFormatted, '00:00');
      expect(stats.avgTimeFormatted, '00:00');
    });

    test('formats exactly 60 seconds as one minute', () {
      final stats = DifficultyStats(
        solved: 1,
        bestTimeSeconds: 60,
        avgTimeSeconds: 60.0,
      );

      expect(stats.bestTimeFormatted, '01:00');
      expect(stats.avgTimeFormatted, '01:00');
    });

    test('formats large times correctly', () {
      final stats = DifficultyStats(
        solved: 3,
        bestTimeSeconds: 3599,
        avgTimeSeconds: 3599.0,
      );

      // 3599 seconds = 59 minutes 59 seconds
      expect(stats.bestTimeFormatted, '59:59');
      expect(stats.avgTimeFormatted, '59:59');
    });

    test('avgTimeFormatted rounds fractional seconds', () {
      final stats = DifficultyStats(
        solved: 2,
        avgTimeSeconds: 89.5,
      );

      // 89.5 rounds to 90 seconds = 1 minute 30 seconds
      expect(stats.avgTimeFormatted, '01:30');
    });

    test('bestTimeFormatted returns dash when null', () {
      final stats = DifficultyStats(solved: 0, bestTimeSeconds: null);
      expect(stats.bestTimeFormatted, '-');
    });

    test('avgTimeFormatted returns dash when null', () {
      final stats = DifficultyStats(solved: 0, avgTimeSeconds: null);
      expect(stats.avgTimeFormatted, '-');
    });
  });

  group('StreakData', () {
    test('constructor with required fields', () {
      final streak = StreakData(
        currentStreak: 5,
        bestStreak: 12,
      );

      expect(streak.currentStreak, 5);
      expect(streak.bestStreak, 12);
      expect(streak.lastCompletedDate, isNull);
    });

    test('constructor with all fields including lastCompletedDate', () {
      final streak = StreakData(
        currentStreak: 3,
        bestStreak: 7,
        lastCompletedDate: '2025-06-15',
      );

      expect(streak.currentStreak, 3);
      expect(streak.bestStreak, 7);
      expect(streak.lastCompletedDate, '2025-06-15');
    });

    test('zero streaks', () {
      final streak = StreakData(
        currentStreak: 0,
        bestStreak: 0,
      );

      expect(streak.currentStreak, 0);
      expect(streak.bestStreak, 0);
    });

    test('current streak can equal best streak', () {
      final streak = StreakData(
        currentStreak: 10,
        bestStreak: 10,
        lastCompletedDate: '2025-12-25',
      );

      expect(streak.currentStreak, streak.bestStreak);
    });
  });
}
