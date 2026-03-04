import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/models/sudoku_cell.dart';

void main() {
  group('SudokuCell', () {
    group('constructor', () {
      test('creates cell with default values', () {
        final cell = SudokuCell();

        expect(cell.value, 0);
        expect(cell.isGiven, false);
        expect(cell.notes, isEmpty);
        expect(cell.isConflict, false);
      });

      test('creates cell with custom values', () {
        final cell = SudokuCell(
          value: 5,
          isGiven: true,
          notes: {1, 3, 7},
          isConflict: true,
        );

        expect(cell.value, 5);
        expect(cell.isGiven, true);
        expect(cell.notes, {1, 3, 7});
        expect(cell.isConflict, true);
      });

      test('creates cell with partial custom values', () {
        final cell = SudokuCell(value: 3, isGiven: true);

        expect(cell.value, 3);
        expect(cell.isGiven, true);
        expect(cell.notes, isEmpty);
        expect(cell.isConflict, false);
      });
    });

    group('copy()', () {
      test('creates an independent copy with identical values', () {
        final original = SudokuCell(
          value: 7,
          isGiven: true,
          notes: {2, 4, 9},
          isConflict: true,
        );

        final copy = original.copy();

        expect(copy.value, original.value);
        expect(copy.isGiven, original.isGiven);
        expect(copy.notes, original.notes);
        expect(copy.isConflict, original.isConflict);
      });

      test('modifying original does not affect copy', () {
        final original = SudokuCell(
          value: 5,
          isGiven: false,
          notes: {1, 2, 3},
          isConflict: false,
        );

        final copy = original.copy();

        // Modify the original
        original.value = 8;
        original.notes.add(9);
        original.isConflict = true;

        // Copy should remain unchanged
        expect(copy.value, 5);
        expect(copy.notes, {1, 2, 3});
        expect(copy.isConflict, false);
      });

      test('modifying copy does not affect original', () {
        final original = SudokuCell(
          value: 3,
          isGiven: false,
          notes: {4, 5},
        );

        final copy = original.copy();
        copy.value = 9;
        copy.notes.add(6);

        expect(original.value, 3);
        expect(original.notes, {4, 5});
      });
    });

    group('toJson()', () {
      test('produces correct map for default cell', () {
        final cell = SudokuCell();
        final json = cell.toJson();

        expect(json['value'], 0);
        expect(json['isGiven'], false);
        expect(json['notes'], <int>[]);
      });

      test('produces correct map for cell with values', () {
        final cell = SudokuCell(
          value: 6,
          isGiven: true,
          notes: {1, 8},
          isConflict: true,
        );
        final json = cell.toJson();

        expect(json['value'], 6);
        expect(json['isGiven'], true);
        expect((json['notes'] as List).toSet(), {1, 8});
        // isConflict is not serialized (transient state)
        expect(json.containsKey('isConflict'), false);
      });
    });

    group('fromJson()', () {
      test('roundtrip through toJson and fromJson preserves data', () {
        final original = SudokuCell(
          value: 4,
          isGiven: true,
          notes: {2, 5, 9},
        );

        final json = original.toJson();
        final restored = SudokuCell.fromJson(json);

        expect(restored.value, original.value);
        expect(restored.isGiven, original.isGiven);
        expect(restored.notes, original.notes);
        // isConflict defaults to false after deserialization
        expect(restored.isConflict, false);
      });

      test('roundtrip preserves empty notes', () {
        final original = SudokuCell(value: 7, isGiven: false);

        final json = original.toJson();
        final restored = SudokuCell.fromJson(json);

        expect(restored.value, 7);
        expect(restored.isGiven, false);
        expect(restored.notes, isEmpty);
      });

      test('throws FormatException for value of 10', () {
        final json = {'value': 10, 'isGiven': false, 'notes': <int>[]};

        expect(
          () => SudokuCell.fromJson(json),
          throwsA(isA<FormatException>()),
        );
      });

      test('throws FormatException for value of -1', () {
        final json = {'value': -1, 'isGiven': false, 'notes': <int>[]};

        expect(
          () => SudokuCell.fromJson(json),
          throwsA(isA<FormatException>()),
        );
      });

      test('accepts boundary value 0', () {
        final json = {'value': 0, 'isGiven': false, 'notes': <int>[]};
        final cell = SudokuCell.fromJson(json);
        expect(cell.value, 0);
      });

      test('accepts boundary value 9', () {
        final json = {'value': 9, 'isGiven': true, 'notes': <int>[]};
        final cell = SudokuCell.fromJson(json);
        expect(cell.value, 9);
      });

      test('throws FormatException for note value 0', () {
        final json = {'value': 0, 'isGiven': false, 'notes': [0]};

        expect(
          () => SudokuCell.fromJson(json),
          throwsA(isA<FormatException>()),
        );
      });

      test('throws FormatException for note value 10', () {
        final json = {'value': 0, 'isGiven': false, 'notes': [1, 10]};

        expect(
          () => SudokuCell.fromJson(json),
          throwsA(isA<FormatException>()),
        );
      });

      test('accepts boundary notes 1 and 9', () {
        final json = {'value': 0, 'isGiven': false, 'notes': [1, 9]};
        final cell = SudokuCell.fromJson(json);
        expect(cell.notes, {1, 9});
      });
    });

    group('notes Set operations', () {
      test('add notes', () {
        final cell = SudokuCell();

        cell.notes.add(3);
        cell.notes.add(7);

        expect(cell.notes, {3, 7});
      });

      test('remove notes', () {
        final cell = SudokuCell(notes: {1, 4, 6});

        cell.notes.remove(4);

        expect(cell.notes, {1, 6});
      });

      test('contains checks for note presence', () {
        final cell = SudokuCell(notes: {2, 5, 8});

        expect(cell.notes.contains(5), true);
        expect(cell.notes.contains(3), false);
      });

      test('adding duplicate note does not change set', () {
        final cell = SudokuCell(notes: {1, 2, 3});

        cell.notes.add(2);

        expect(cell.notes.length, 3);
        expect(cell.notes, {1, 2, 3});
      });
    });

    group('isConflict flag', () {
      test('defaults to false', () {
        final cell = SudokuCell();
        expect(cell.isConflict, false);
      });

      test('can be set to true', () {
        final cell = SudokuCell();
        cell.isConflict = true;
        expect(cell.isConflict, true);
      });

      test('can be toggled', () {
        final cell = SudokuCell(isConflict: true);
        expect(cell.isConflict, true);

        cell.isConflict = false;
        expect(cell.isConflict, false);
      });

      test('is not persisted in toJson', () {
        final cell = SudokuCell(value: 1, isConflict: true);
        final json = cell.toJson();

        expect(json.containsKey('isConflict'), false);
      });
    });
  });
}
