import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/models/move.dart';

void main() {
  group('CellChange', () {
    test('constructor stores all fields correctly', () {
      final change = CellChange(
        row: 2,
        col: 5,
        oldValue: 0,
        newValue: 7,
        oldNotes: {1, 3},
        newNotes: {},
      );

      expect(change.row, 2);
      expect(change.col, 5);
      expect(change.oldValue, 0);
      expect(change.newValue, 7);
      expect(change.oldNotes, {1, 3});
      expect(change.newNotes, isEmpty);
    });

    test('stores notes as provided Sets', () {
      final oldNotes = {2, 4, 6};
      final newNotes = {2, 4, 6, 8};

      final change = CellChange(
        row: 0,
        col: 0,
        oldValue: 0,
        newValue: 0,
        oldNotes: oldNotes,
        newNotes: newNotes,
      );

      expect(change.oldNotes, {2, 4, 6});
      expect(change.newNotes, {2, 4, 6, 8});
    });

    test('stores zero-to-value change', () {
      final change = CellChange(
        row: 8,
        col: 8,
        oldValue: 0,
        newValue: 9,
        oldNotes: {},
        newNotes: {},
      );

      expect(change.oldValue, 0);
      expect(change.newValue, 9);
    });

    test('stores value-to-zero change (clearing a cell)', () {
      final change = CellChange(
        row: 3,
        col: 1,
        oldValue: 4,
        newValue: 0,
        oldNotes: {},
        newNotes: {1, 2, 3},
      );

      expect(change.oldValue, 4);
      expect(change.newValue, 0);
      expect(change.newNotes, {1, 2, 3});
    });
  });

  group('Move', () {
    test('constructor with a list of changes', () {
      final changes = [
        CellChange(
          row: 0,
          col: 0,
          oldValue: 0,
          newValue: 5,
          oldNotes: {},
          newNotes: {},
        ),
        CellChange(
          row: 1,
          col: 1,
          oldValue: 3,
          newValue: 0,
          oldNotes: {},
          newNotes: {7},
        ),
      ];

      final move = Move(changes);

      expect(move.changes, hasLength(2));
      expect(move.changes, same(changes));
    });

    test('single change move', () {
      final change = CellChange(
        row: 4,
        col: 6,
        oldValue: 0,
        newValue: 2,
        oldNotes: {1, 5, 9},
        newNotes: {},
      );

      final move = Move([change]);

      expect(move.changes, hasLength(1));
      expect(move.changes.first.row, 4);
      expect(move.changes.first.col, 6);
      expect(move.changes.first.newValue, 2);
      expect(move.changes.first.oldNotes, {1, 5, 9});
    });

    test('multi-cell change for undo scenario', () {
      // Simulates placing a value that auto-removes notes from related cells
      final primaryChange = CellChange(
        row: 0,
        col: 0,
        oldValue: 0,
        newValue: 5,
        oldNotes: {5, 7},
        newNotes: {},
      );

      final noteRemoval1 = CellChange(
        row: 0,
        col: 3,
        oldValue: 0,
        newValue: 0,
        oldNotes: {3, 5, 8},
        newNotes: {3, 8},
      );

      final noteRemoval2 = CellChange(
        row: 3,
        col: 0,
        oldValue: 0,
        newValue: 0,
        oldNotes: {1, 5},
        newNotes: {1},
      );

      final noteRemoval3 = CellChange(
        row: 1,
        col: 1,
        oldValue: 0,
        newValue: 0,
        oldNotes: {5, 6, 9},
        newNotes: {6, 9},
      );

      final move = Move([
        primaryChange,
        noteRemoval1,
        noteRemoval2,
        noteRemoval3,
      ]);

      expect(move.changes, hasLength(4));

      // Primary cell got a value and lost its notes
      expect(move.changes[0].newValue, 5);
      expect(move.changes[0].newNotes, isEmpty);

      // Related cells had note 5 removed
      expect(move.changes[1].oldNotes.contains(5), true);
      expect(move.changes[1].newNotes.contains(5), false);

      expect(move.changes[2].oldNotes.contains(5), true);
      expect(move.changes[2].newNotes.contains(5), false);

      // Box-related cell also had note 5 removed
      expect(move.changes[3].oldNotes.contains(5), true);
      expect(move.changes[3].newNotes.contains(5), false);
    });

    test('empty changes list is allowed', () {
      final move = Move([]);
      expect(move.changes, isEmpty);
    });
  });
}
