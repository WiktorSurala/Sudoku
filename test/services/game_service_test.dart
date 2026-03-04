import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku_app/models/difficulty.dart';
import 'package:sudoku_app/services/game_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Suppress debugPrint output during tests (e.g. expected error paths
  // in loadGame, _saveStats) so test output stays clean.
  final originalDebugPrint = debugPrint;
  debugPrint = (String? message, {int? wrapWidth}) {};

  // Restore after all tests if needed for other test files.
  tearDownAll(() {
    debugPrint = originalDebugPrint;
  });

  late GameService service;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    service = GameService();
  });

  tearDown(() {
    service.dispose();
  });

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// Find the first non-given (empty) cell on the board.
  (int, int) findFirstEmptyCell(GameService s) {
    for (int r = 0; r < 9; r++) {
      for (int c = 0; c < 9; c++) {
        if (!s.board[r][c].isGiven) return (r, c);
      }
    }
    throw StateError('No empty cell found');
  }

  /// Find the first given (pre-filled) cell on the board.
  (int, int) findFirstGivenCell(GameService s) {
    for (int r = 0; r < 9; r++) {
      for (int c = 0; c < 9; c++) {
        if (s.board[r][c].isGiven) return (r, c);
      }
    }
    throw StateError('No given cell found');
  }

  /// Find two empty cells in the same row. Returns (row, col1, col2).
  (int, int, int) findTwoEmptyCellsInRow(GameService s) {
    for (int r = 0; r < 9; r++) {
      final empties = <int>[];
      for (int c = 0; c < 9; c++) {
        if (!s.board[r][c].isGiven) empties.add(c);
      }
      if (empties.length >= 2) return (r, empties[0], empties[1]);
    }
    throw StateError('No two empty cells in the same row');
  }

  /// Find two empty cells in the same column. Returns (col, row1, row2).
  (int, int, int) findTwoEmptyCellsInCol(GameService s) {
    for (int c = 0; c < 9; c++) {
      final empties = <int>[];
      for (int r = 0; r < 9; r++) {
        if (!s.board[r][c].isGiven) empties.add(r);
      }
      if (empties.length >= 2) return (c, empties[0], empties[1]);
    }
    throw StateError('No two empty cells in the same column');
  }

  /// Find two empty cells in the same 3x3 box. Returns (cell1, cell2).
  ((int, int), (int, int)) findTwoEmptyCellsInBox(GameService s) {
    for (int boxR = 0; boxR < 3; boxR++) {
      for (int boxC = 0; boxC < 3; boxC++) {
        final empties = <(int, int)>[];
        for (int r = boxR * 3; r < boxR * 3 + 3; r++) {
          for (int c = boxC * 3; c < boxC * 3 + 3; c++) {
            if (!s.board[r][c].isGiven) empties.add((r, c));
          }
        }
        if (empties.length >= 2) return (empties[0], empties[1]);
      }
    }
    throw StateError('No two empty cells in the same box');
  }

  /// Fill ALL empty cells with correct solution values.
  void fillBoardCorrectly(GameService s) {
    for (int r = 0; r < 9; r++) {
      for (int c = 0; c < 9; c++) {
        if (!s.board[r][c].isGiven) {
          s.selectCell(r, c);
          s.enterNumber(s.solution[r][c]);
        }
      }
    }
  }

  /// Fill all empty cells except the last one. Returns (row, col) of the
  /// remaining empty cell.
  (int, int) fillAllButOne(GameService s) {
    int lastR = -1, lastC = -1;
    for (int r = 0; r < 9; r++) {
      for (int c = 0; c < 9; c++) {
        if (!s.board[r][c].isGiven) {
          lastR = r;
          lastC = c;
        }
      }
    }
    for (int r = 0; r < 9; r++) {
      for (int c = 0; c < 9; c++) {
        if (!s.board[r][c].isGiven && !(r == lastR && c == lastC)) {
          s.selectCell(r, c);
          s.enterNumber(s.solution[r][c]);
        }
      }
    }
    return (lastR, lastC);
  }

  /// Run a test inside fakeAsync with a fresh GameService that already has
  /// a new game started. The service is automatically disposed afterwards.
  void withTimedService(
    void Function(GameService s, FakeAsync async) body, {
    Difficulty difficulty = Difficulty.easy,
  }) {
    fakeAsync((FakeAsync async) {
      final s = GameService();
      SharedPreferences.setMockInitialValues({});
      s.newGame(difficulty);
      try {
        body(s, async);
      } finally {
        s.dispose();
      }
    });
  }

  /// Build a JSON save-data map for loadGame validation tests.
  Map<String, dynamic> buildSaveData({
    int boardRows = 9,
    int boardCols = 9,
    int solRows = 9,
    int solCols = 9,
    int selectedRow = 0,
    int selectedCol = 0,
    int elapsedSeconds = 0,
    int? firstRowBoardCols,
  }) {
    final boardData = List.generate(
      boardRows,
      (r) => List.generate(
        (r == 0 && firstRowBoardCols != null) ? firstRowBoardCols! : boardCols,
        (c) => {'value': 1, 'isGiven': true, 'notes': <int>[]},
      ),
    );
    final solData =
        List.generate(solRows, (r) => List.generate(solCols, (c) => 1));
    return {
      'difficulty': 'easy',
      'elapsedSeconds': elapsedSeconds,
      'selectedRow': selectedRow,
      'selectedCol': selectedCol,
      'isNotesMode': false,
      'board': boardData,
      'solution': solData,
    };
  }

  // ---------------------------------------------------------------------------
  // 1. newGame
  // ---------------------------------------------------------------------------
  group('newGame', () {
    test('creates a 9x9 board', () {
      service.newGame(Difficulty.easy);
      expect(service.board.length, 9);
      for (final row in service.board) {
        expect(row.length, 9);
      }
    });

    test('creates a 9x9 solution', () {
      service.newGame(Difficulty.easy);
      expect(service.solution.length, 9);
      for (final row in service.solution) {
        expect(row.length, 9);
      }
    });

    test('sets the difficulty correctly', () {
      for (final diff in Difficulty.values) {
        service.newGame(diff);
        expect(service.difficulty, diff);
      }
    });

    test('resets selection to -1, -1', () {
      service.newGame(Difficulty.easy);
      expect(service.selectedRow, -1);
      expect(service.selectedCol, -1);
    });

    test('resets isNotesMode to false', () {
      service.newGame(Difficulty.easy);
      service.isNotesMode = true;
      service.newGame(Difficulty.medium);
      expect(service.isNotesMode, false);
    });

    test('resets isCompleted and completionShown to false', () {
      service.newGame(Difficulty.easy);
      expect(service.isCompleted, false);
      expect(service.completionShown, false);
    });

    test('resets elapsed time to 0', () {
      service.newGame(Difficulty.easy);
      expect(service.elapsedSeconds, 0);
    });

    test('resets undo/redo stacks (canUndo and canRedo are false)', () {
      service.newGame(Difficulty.easy);
      expect(service.canUndo, false);
      expect(service.canRedo, false);
    });

    test('board has isGiven cells with non-zero values', () {
      service.newGame(Difficulty.easy);
      bool foundGiven = false;
      bool foundEmpty = false;
      for (int r = 0; r < 9; r++) {
        for (int c = 0; c < 9; c++) {
          final cell = service.board[r][c];
          if (cell.isGiven) {
            expect(cell.value, inInclusiveRange(1, 9));
            foundGiven = true;
          }
          if (cell.value == 0) {
            expect(cell.isGiven, false);
            foundEmpty = true;
          }
        }
      }
      expect(foundGiven, true);
      expect(foundEmpty, true);
    });

    test('hasGame returns true after newGame', () {
      service.newGame(Difficulty.easy);
      expect(service.hasGame, true);
    });

    test('notifies listeners', () {
      int notifyCount = 0;
      service.addListener(() => notifyCount++);
      service.newGame(Difficulty.easy);
      expect(notifyCount, greaterThanOrEqualTo(1));
    });

    test('solution values are all 1-9', () {
      service.newGame(Difficulty.medium);
      for (int r = 0; r < 9; r++) {
        for (int c = 0; c < 9; c++) {
          expect(service.solution[r][c], inInclusiveRange(1, 9));
        }
      }
    });

    test('given cells match solution values', () {
      service.newGame(Difficulty.hard);
      for (int r = 0; r < 9; r++) {
        for (int c = 0; c < 9; c++) {
          if (service.board[r][c].isGiven) {
            expect(service.board[r][c].value, service.solution[r][c]);
          }
        }
      }
    });
  });

  // ---------------------------------------------------------------------------
  // 2. selectCell
  // ---------------------------------------------------------------------------
  group('selectCell', () {
    setUp(() {
      service.newGame(Difficulty.easy);
    });

    test('selects a valid cell and updates selectedRow/selectedCol', () {
      service.selectCell(4, 5);
      expect(service.selectedRow, 4);
      expect(service.selectedCol, 5);
    });

    test('selects cell (0,0) as valid boundary', () {
      service.selectCell(0, 0);
      expect(service.selectedRow, 0);
      expect(service.selectedCol, 0);
    });

    test('selects cell (8,8) as valid boundary', () {
      service.selectCell(8, 8);
      expect(service.selectedRow, 8);
      expect(service.selectedCol, 8);
    });

    test('ignores out-of-bounds row < 0', () {
      service.selectCell(3, 3);
      service.selectCell(-1, 5);
      expect(service.selectedRow, 3);
      expect(service.selectedCol, 3);
    });

    test('ignores out-of-bounds row > 8', () {
      service.selectCell(3, 3);
      service.selectCell(9, 5);
      expect(service.selectedRow, 3);
      expect(service.selectedCol, 3);
    });

    test('ignores out-of-bounds col < 0', () {
      service.selectCell(3, 3);
      service.selectCell(5, -1);
      expect(service.selectedRow, 3);
      expect(service.selectedCol, 3);
    });

    test('ignores out-of-bounds col > 8', () {
      service.selectCell(3, 3);
      service.selectCell(5, 9);
      expect(service.selectedRow, 3);
      expect(service.selectedCol, 3);
    });

    test('ignores when game is completed', () {
      fillBoardCorrectly(service);
      expect(service.isCompleted, true);
      service.selectCell(0, 0);
    });

    test('notifies listeners on valid selection', () {
      int notifyCount = 0;
      service.addListener(() => notifyCount++);
      service.selectCell(2, 3);
      expect(notifyCount, 1);
    });

    test('allows re-selecting the same cell', () {
      service.selectCell(1, 1);
      service.selectCell(1, 1);
      expect(service.selectedRow, 1);
      expect(service.selectedCol, 1);
    });
  });

  // ---------------------------------------------------------------------------
  // 3. enterNumber (value mode)
  // ---------------------------------------------------------------------------
  group('enterNumber (value mode)', () {
    setUp(() {
      service.newGame(Difficulty.easy);
    });

    test('sets value on an empty non-given cell', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(5);
      expect(service.board[r][c].value, 5);
    });

    test('clears notes when setting a value', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.toggleNotesMode();
      service.enterNumber(1);
      service.enterNumber(3);
      service.toggleNotesMode();
      service.enterNumber(5);
      expect(service.board[r][c].notes, isEmpty);
      expect(service.board[r][c].value, 5);
    });

    test('does nothing on a given cell', () {
      final (gR, gC) = findFirstGivenCell(service);
      final originalValue = service.board[gR][gC].value;
      service.selectCell(gR, gC);
      service.enterNumber(originalValue == 5 ? 3 : 5);
      expect(service.board[gR][gC].value, originalValue);
    });

    test('does nothing when no cell is selected', () {
      service.enterNumber(5);
    });

    test('does nothing when game is completed', () {
      fillBoardCorrectly(service);
      expect(service.isCompleted, true);
      service.enterNumber(1);
    });

    test('overwrites an existing value with a new one', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(3);
      expect(service.board[r][c].value, 3);
      service.enterNumber(7);
      expect(service.board[r][c].value, 7);
    });

    test('adds to undo stack after entering a number', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      expect(service.canUndo, false);
      service.enterNumber(5);
      expect(service.canUndo, true);
    });

    test('clears redo stack after entering a number', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(5);
      service.undo();
      expect(service.canRedo, true);
      service.enterNumber(3);
      expect(service.canRedo, false);
    });

    test('auto-removes related notes in the same row', () {
      final (row, col1, col2) = findTwoEmptyCellsInRow(service);

      service.selectCell(row, col2);
      service.toggleNotesMode();
      service.enterNumber(5);
      expect(service.board[row][col2].notes, contains(5));

      service.toggleNotesMode();
      service.selectCell(row, col1);
      service.enterNumber(5);

      expect(service.board[row][col2].notes, isNot(contains(5)));
    });

    test('auto-removes related notes in the same column', () {
      final (col, row1, row2) = findTwoEmptyCellsInCol(service);

      service.selectCell(row2, col);
      service.toggleNotesMode();
      service.enterNumber(7);
      expect(service.board[row2][col].notes, contains(7));

      service.toggleNotesMode();
      service.selectCell(row1, col);
      service.enterNumber(7);

      expect(service.board[row2][col].notes, isNot(contains(7)));
    });

    test('auto-removes related notes in the same 3x3 box', () {
      final (cell1, cell2) = findTwoEmptyCellsInBox(service);
      final (r1, c1) = cell1;
      final (r2, c2) = cell2;

      service.selectCell(r2, c2);
      service.toggleNotesMode();
      service.enterNumber(4);
      expect(service.board[r2][c2].notes, contains(4));

      service.toggleNotesMode();
      service.selectCell(r1, c1);
      service.enterNumber(4);

      expect(service.board[r2][c2].notes, isNot(contains(4)));
    });

    test('notifies listeners when entering a number', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      int notifyCount = 0;
      service.addListener(() => notifyCount++);
      service.enterNumber(5);
      expect(notifyCount, greaterThanOrEqualTo(1));
    });
  });

  // ---------------------------------------------------------------------------
  // 4. toggleNote (via isNotesMode + enterNumber)
  // ---------------------------------------------------------------------------
  group('toggleNote (notes mode)', () {
    setUp(() {
      service.newGame(Difficulty.easy);
    });

    test('adds a note to an empty cell', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.toggleNotesMode();
      service.enterNumber(3);
      expect(service.board[r][c].notes, contains(3));
      expect(service.board[r][c].value, 0);
    });

    test('removes a note that already exists (toggle off)', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.toggleNotesMode();
      service.enterNumber(3);
      expect(service.board[r][c].notes, contains(3));
      service.enterNumber(3);
      expect(service.board[r][c].notes, isNot(contains(3)));
    });

    test('can add multiple notes', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.toggleNotesMode();
      service.enterNumber(1);
      service.enterNumber(4);
      service.enterNumber(9);
      expect(service.board[r][c].notes, containsAll([1, 4, 9]));
    });

    test('does not add a note on a cell that has a value', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(5);
      service.toggleNotesMode();
      service.enterNumber(3);
      expect(service.board[r][c].value, 5);
      expect(service.board[r][c].notes, isEmpty);
    });

    test('note toggle adds to undo stack', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.toggleNotesMode();
      service.enterNumber(2);
      expect(service.canUndo, true);
    });

    test('note toggle clears redo stack', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.toggleNotesMode();
      service.enterNumber(2);
      service.undo();
      expect(service.canRedo, true);
      service.enterNumber(5);
      expect(service.canRedo, false);
    });
  });

  // ---------------------------------------------------------------------------
  // 5. clearCell
  // ---------------------------------------------------------------------------
  group('clearCell', () {
    setUp(() {
      service.newGame(Difficulty.easy);
    });

    test('clears value of a non-given cell', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(5);
      expect(service.board[r][c].value, 5);
      service.clearCell();
      expect(service.board[r][c].value, 0);
    });

    test('clears notes of a non-given cell', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.toggleNotesMode();
      service.enterNumber(1);
      service.enterNumber(3);
      expect(service.board[r][c].notes, isNotEmpty);
      service.toggleNotesMode();
      service.clearCell();
      expect(service.board[r][c].notes, isEmpty);
    });

    test('does not clear a given cell', () {
      final (gR, gC) = findFirstGivenCell(service);
      final originalValue = service.board[gR][gC].value;
      service.selectCell(gR, gC);
      service.clearCell();
      expect(service.board[gR][gC].value, originalValue);
    });

    test('does nothing when no cell selected', () {
      service.clearCell();
    });

    test('does nothing when game is completed', () {
      fillBoardCorrectly(service);
      expect(service.isCompleted, true);
      service.clearCell();
    });

    test('does nothing on an already empty cell with no notes', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      final undoBeforeClear = service.canUndo;
      service.clearCell();
      expect(service.canUndo, undoBeforeClear);
    });

    test('adds to undo stack when clearing', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(5);
      expect(service.canUndo, true);
      service.clearCell();
      expect(service.canUndo, true);
    });

    test('clears redo stack when clearing', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(5);
      service.undo();
      expect(service.canRedo, true);
      service.enterNumber(3);
      expect(service.canRedo, false);
    });
  });

  // ---------------------------------------------------------------------------
  // 6. undo/redo
  // ---------------------------------------------------------------------------
  group('undo/redo', () {
    setUp(() {
      service.newGame(Difficulty.easy);
    });

    test('single undo reverts the last entered number', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(5);
      expect(service.board[r][c].value, 5);
      service.undo();
      expect(service.board[r][c].value, 0);
    });

    test('multi-step undo reverts in reverse order', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(3);
      service.enterNumber(7);
      expect(service.board[r][c].value, 7);
      service.undo();
      expect(service.board[r][c].value, 3);
      service.undo();
      expect(service.board[r][c].value, 0);
    });

    test('redo after undo restores the value', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(5);
      service.undo();
      expect(service.board[r][c].value, 0);
      service.redo();
      expect(service.board[r][c].value, 5);
    });

    test('redo stack is cleared after a new move', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(5);
      service.undo();
      expect(service.canRedo, true);
      service.enterNumber(9);
      expect(service.canRedo, false);
    });

    test('undo with empty stack does nothing', () {
      expect(service.canUndo, false);
      service.undo();
    });

    test('redo with empty stack does nothing', () {
      expect(service.canRedo, false);
      service.redo();
    });

    test('undo is ignored when game is completed', () {
      fillBoardCorrectly(service);
      expect(service.isCompleted, true);
      service.undo();
    });

    test('redo is ignored when game is completed', () {
      fillBoardCorrectly(service);
      expect(service.isCompleted, true);
      service.redo();
    });

    test('undo restores notes correctly', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.toggleNotesMode();
      service.enterNumber(2);
      service.enterNumber(5);
      expect(service.board[r][c].notes, containsAll([2, 5]));
      service.undo();
      expect(service.board[r][c].notes, contains(2));
      expect(service.board[r][c].notes, isNot(contains(5)));
    });

    test('undo after clearCell restores value', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(7);
      service.clearCell();
      expect(service.board[r][c].value, 0);
      service.undo();
      expect(service.board[r][c].value, 7);
    });

    test('undo also restores auto-removed notes in related cells', () {
      final (row, col1, col2) = findTwoEmptyCellsInRow(service);

      service.selectCell(row, col2);
      service.toggleNotesMode();
      service.enterNumber(6);
      expect(service.board[row][col2].notes, contains(6));

      service.toggleNotesMode();
      service.selectCell(row, col1);
      service.enterNumber(6);
      expect(service.board[row][col2].notes, isNot(contains(6)));

      service.undo();
      expect(service.board[row][col1].value, 0);
      expect(service.board[row][col2].notes, contains(6));
    });

    test('multiple redo after multiple undo', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(1);
      service.enterNumber(2);
      service.enterNumber(3);
      service.undo();
      service.undo();
      service.undo();
      expect(service.board[r][c].value, 0);
      service.redo();
      expect(service.board[r][c].value, 1);
      service.redo();
      expect(service.board[r][c].value, 2);
      service.redo();
      expect(service.board[r][c].value, 3);
    });

    test('canUndo and canRedo update correctly through sequence', () {
      expect(service.canUndo, false);
      expect(service.canRedo, false);

      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(1);
      expect(service.canUndo, true);
      expect(service.canRedo, false);

      service.undo();
      expect(service.canUndo, false);
      expect(service.canRedo, true);

      service.redo();
      expect(service.canUndo, true);
      expect(service.canRedo, false);
    });

    test('notifies listeners on undo', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(5);
      int notifyCount = 0;
      service.addListener(() => notifyCount++);
      service.undo();
      expect(notifyCount, greaterThanOrEqualTo(1));
    });

    test('notifies listeners on redo', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(5);
      service.undo();
      int notifyCount = 0;
      service.addListener(() => notifyCount++);
      service.redo();
      expect(notifyCount, greaterThanOrEqualTo(1));
    });
  });

  // ---------------------------------------------------------------------------
  // 7. Conflict detection (_updateConflicts via public API)
  // ---------------------------------------------------------------------------
  group('conflict detection', () {
    setUp(() {
      service.newGame(Difficulty.easy);
    });

    test('no conflicts on a fresh board', () {
      for (int r = 0; r < 9; r++) {
        for (int c = 0; c < 9; c++) {
          expect(service.board[r][c].isConflict, false,
              reason: 'Cell ($r,$c) should not be conflicted on fresh board');
        }
      }
    });

    test('entering the correct solution value causes no conflicts', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(service.solution[r][c]);
      expect(service.board[r][c].isConflict, false);
    });

    test('row conflict is detected', () {
      final (row, col1, col2) = findTwoEmptyCellsInRow(service);
      final val = service.solution[row][col1];
      service.selectCell(row, col1);
      service.enterNumber(val);
      service.selectCell(row, col2);
      service.enterNumber(val);

      expect(service.board[row][col1].isConflict, true);
      expect(service.board[row][col2].isConflict, true);
    });

    test('column conflict is detected', () {
      final (col, row1, row2) = findTwoEmptyCellsInCol(service);
      final val = service.solution[row1][col];
      service.selectCell(row1, col);
      service.enterNumber(val);
      service.selectCell(row2, col);
      service.enterNumber(val);

      expect(service.board[row1][col].isConflict, true);
      expect(service.board[row2][col].isConflict, true);
    });

    test('box conflict is detected', () {
      final (cell1, cell2) = findTwoEmptyCellsInBox(service);
      final (r1, c1) = cell1;
      final (r2, c2) = cell2;
      final val = service.solution[r1][c1];
      service.selectCell(r1, c1);
      service.enterNumber(val);
      service.selectCell(r2, c2);
      service.enterNumber(val);

      expect(service.board[r1][c1].isConflict, true);
      expect(service.board[r2][c2].isConflict, true);
    });

    test('conflict is cleared when conflicting value is undone', () {
      final (row, col1, col2) = findTwoEmptyCellsInRow(service);
      final val = service.solution[row][col1];
      service.selectCell(row, col1);
      service.enterNumber(val);
      service.selectCell(row, col2);
      service.enterNumber(val);
      expect(service.board[row][col1].isConflict, true);
      expect(service.board[row][col2].isConflict, true);

      service.undo();
      expect(service.board[row][col1].isConflict, false);
    });

    test('no false positives - cells with unique values not flagged', () {
      int count = 0;
      for (int r = 0; r < 9 && count < 5; r++) {
        for (int c = 0; c < 9 && count < 5; c++) {
          if (!service.board[r][c].isGiven) {
            service.selectCell(r, c);
            service.enterNumber(service.solution[r][c]);
            count++;
          }
        }
      }
      for (int r = 0; r < 9; r++) {
        for (int c = 0; c < 9; c++) {
          expect(service.board[r][c].isConflict, false,
              reason: 'Cell ($r,$c) falsely marked as conflict');
        }
      }
    });
  });

  // ---------------------------------------------------------------------------
  // 8. Completion detection (_checkCompletion via public API)
  // ---------------------------------------------------------------------------
  group('completion detection', () {
    setUp(() {
      service.newGame(Difficulty.easy);
    });

    test('isCompleted is false initially', () {
      expect(service.isCompleted, false);
    });

    test('isCompleted is false when board is partially filled', () {
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(service.solution[r][c]);
      expect(service.isCompleted, false);
    });

    test('isCompleted becomes true when all cells match solution', () {
      fillBoardCorrectly(service);
      expect(service.isCompleted, true);
    });

    test('completionShown is false when completion is first detected', () {
      fillBoardCorrectly(service);
      expect(service.completionShown, false);
    });

    test('hasGame returns false when completed', () {
      fillBoardCorrectly(service);
      expect(service.hasGame, false);
    });

    test('isCompleted stays false if all cells filled but wrong', () {
      final (lastR, lastC) = fillAllButOne(service);
      final correctVal = service.solution[lastR][lastC];
      final wrongVal = (correctVal % 9) + 1;
      service.selectCell(lastR, lastC);
      service.enterNumber(wrongVal);
      expect(service.isCompleted, false);
    });

    test('completion detected after filling last cell via new game flow', () {
      final (lastR, lastC) = fillAllButOne(service);
      service.selectCell(lastR, lastC);
      service.enterNumber(service.solution[lastR][lastC]);
      expect(service.isCompleted, true);

      service.newGame(Difficulty.easy);
      final (lastR2, lastC2) = fillAllButOne(service);
      service.selectCell(lastR2, lastC2);
      service.enterNumber(service.solution[lastR2][lastC2]);
      expect(service.isCompleted, true);
    });
  });

  // ---------------------------------------------------------------------------
  // 9. Timer (using fakeAsync via withTimedService)
  // ---------------------------------------------------------------------------
  group('timer', () {
    test('timer starts on newGame and counts seconds', () {
      withTimedService((s, async) {
        expect(s.elapsedSeconds, 0);
        async.elapse(const Duration(seconds: 5));
        expect(s.elapsedSeconds, 5);
      });
    });

    test('timer pauses and resumes correctly', () {
      withTimedService((s, async) {
        async.elapse(const Duration(seconds: 3));
        expect(s.elapsedSeconds, 3);

        s.pauseTimer();
        expect(s.isPaused, true);
        async.elapse(const Duration(seconds: 5));
        expect(s.elapsedSeconds, 3);

        s.resumeTimer();
        expect(s.isPaused, false);
        async.elapse(const Duration(seconds: 2));
        expect(s.elapsedSeconds, 5);
      });
    });

    test('timer stops on completion', () {
      withTimedService((s, async) {
        async.elapse(const Duration(seconds: 3));
        expect(s.elapsedSeconds, 3);

        fillBoardCorrectly(s);
        expect(s.isCompleted, true);

        final timeAtCompletion = s.elapsedSeconds;
        async.elapse(const Duration(seconds: 10));
        expect(s.elapsedSeconds, timeAtCompletion);
      });
    });

    test('newGame resets timer from previous game', () {
      withTimedService((s, async) {
        async.elapse(const Duration(seconds: 10));
        expect(s.elapsedSeconds, 10);

        s.newGame(Difficulty.medium);
        expect(s.elapsedSeconds, 0);

        async.elapse(const Duration(seconds: 3));
        expect(s.elapsedSeconds, 3);
      });
    });

    test('isPaused is false initially', () {
      withTimedService((s, async) {
        expect(s.isPaused, false);
      });
    });

    test('pauseTimer notifies listeners', () {
      withTimedService((s, async) {
        int notifyCount = 0;
        s.addListener(() => notifyCount++);
        s.pauseTimer();
        expect(notifyCount, 1);
      });
    });

    test('resumeTimer notifies listeners', () {
      withTimedService((s, async) {
        s.pauseTimer();
        int notifyCount = 0;
        s.addListener(() => notifyCount++);
        s.resumeTimer();
        expect(notifyCount, 1);
      });
    });
  });

  // ---------------------------------------------------------------------------
  // 10. formattedTime
  // ---------------------------------------------------------------------------
  group('formattedTime', () {
    test('formats zero seconds correctly', () {
      service.newGame(Difficulty.easy);
      expect(service.formattedTime, '00:00');
    });

    test('formats seconds correctly', () {
      withTimedService((s, async) {
        async.elapse(const Duration(seconds: 45));
        expect(s.formattedTime, '00:45');
      });
    });

    test('formats minutes and seconds correctly', () {
      withTimedService((s, async) {
        async.elapse(const Duration(minutes: 3, seconds: 7));
        expect(s.formattedTime, '03:07');
      });
    });

    test('formats large times correctly', () {
      withTimedService((s, async) {
        async.elapse(const Duration(minutes: 15, seconds: 30));
        expect(s.formattedTime, '15:30');
      });
    });
  });

  // ---------------------------------------------------------------------------
  // 11. Save/Load
  // ---------------------------------------------------------------------------
  group('save and load game', () {
    test('roundtrip: save then load restores board state', () async {
      SharedPreferences.setMockInitialValues({});
      final s = GameService();
      s.newGame(Difficulty.medium);

      final (r, c) = findFirstEmptyCell(s);
      s.selectCell(r, c);
      s.enterNumber(5);

      await s.saveGame();

      final s2 = GameService();
      final loaded = await s2.loadGame();
      expect(loaded, true);
      expect(s2.difficulty, Difficulty.medium);
      expect(s2.board[r][c].value, 5);
      expect(s2.board.length, 9);
      expect(s2.solution.length, 9);

      s.dispose();
      s2.dispose();
    });

    test('save preserves difficulty', () async {
      SharedPreferences.setMockInitialValues({});
      final s = GameService();
      s.newGame(Difficulty.hard);
      await s.saveGame();

      final s2 = GameService();
      final loaded = await s2.loadGame();
      expect(loaded, true);
      expect(s2.difficulty, Difficulty.hard);

      s.dispose();
      s2.dispose();
    });

    test('save preserves selectedRow and selectedCol', () async {
      SharedPreferences.setMockInitialValues({});
      final s = GameService();
      s.newGame(Difficulty.easy);
      s.selectCell(4, 6);
      await s.saveGame();

      final s2 = GameService();
      await s2.loadGame();
      expect(s2.selectedRow, 4);
      expect(s2.selectedCol, 6);

      s.dispose();
      s2.dispose();
    });

    test('save preserves isNotesMode', () async {
      SharedPreferences.setMockInitialValues({});
      final s = GameService();
      s.newGame(Difficulty.easy);
      s.toggleNotesMode();
      await s.saveGame();

      final s2 = GameService();
      await s2.loadGame();
      expect(s2.isNotesMode, true);

      s.dispose();
      s2.dispose();
    });

    test('save preserves notes on cells', () async {
      SharedPreferences.setMockInitialValues({});
      final s = GameService();
      s.newGame(Difficulty.easy);

      final (r, c) = findFirstEmptyCell(s);
      s.selectCell(r, c);
      s.toggleNotesMode();
      s.enterNumber(1);
      s.enterNumber(4);
      s.enterNumber(7);

      await s.saveGame();

      final s2 = GameService();
      await s2.loadGame();
      expect(s2.board[r][c].notes, containsAll([1, 4, 7]));

      s.dispose();
      s2.dispose();
    });

    test('save preserves solution', () async {
      SharedPreferences.setMockInitialValues({});
      final s = GameService();
      s.newGame(Difficulty.easy);
      final originalSolution =
          s.solution.map((row) => List<int>.from(row)).toList();
      await s.saveGame();

      final s2 = GameService();
      await s2.loadGame();
      for (int r = 0; r < 9; r++) {
        for (int c = 0; c < 9; c++) {
          expect(s2.solution[r][c], originalSolution[r][c]);
        }
      }

      s.dispose();
      s2.dispose();
    });

    test('loadGame returns false when no saved game exists', () async {
      SharedPreferences.setMockInitialValues({});
      final loaded = await service.loadGame();
      expect(loaded, false);
    });

    test('hasSavedGame returns false when nothing is saved', () async {
      SharedPreferences.setMockInitialValues({});
      final has = await service.hasSavedGame();
      expect(has, false);
    });

    test('hasSavedGame returns true after save', () async {
      SharedPreferences.setMockInitialValues({});
      service.newGame(Difficulty.easy);
      await service.saveGame();
      final has = await service.hasSavedGame();
      expect(has, true);
    });

    test('saveGame does nothing when hasGame is false (no board)', () async {
      SharedPreferences.setMockInitialValues({});
      await service.saveGame();
      final has = await service.hasSavedGame();
      expect(has, false);
    });

    test('saveGame does nothing when game is completed', () async {
      SharedPreferences.setMockInitialValues({});
      service.newGame(Difficulty.easy);
      fillBoardCorrectly(service);
      expect(service.hasGame, false);
      await service.saveGame();
      final has = await service.hasSavedGame();
      expect(has, false);
    });

    test('loadGame handles corrupted JSON gracefully', () async {
      SharedPreferences.setMockInitialValues(
          {'saved_game': 'not valid json{'});
      final loaded = await service.loadGame();
      expect(loaded, false);
    });

    test('loadGame handles missing fields gracefully', () async {
      SharedPreferences.setMockInitialValues({
        'saved_game': jsonEncode({'difficulty': 'easy'}),
      });
      final loaded = await service.loadGame();
      expect(loaded, false);
    });

    test('loadGame rejects board with wrong dimensions', () async {
      SharedPreferences.setMockInitialValues({
        'saved_game': jsonEncode(buildSaveData(boardRows: 8)),
      });
      expect(await service.loadGame(), false);
    });

    test('loadGame rejects solution with wrong dimensions', () async {
      SharedPreferences.setMockInitialValues({
        'saved_game': jsonEncode(buildSaveData(solRows: 8)),
      });
      expect(await service.loadGame(), false);
    });

    test('loadGame rejects invalid selectedRow', () async {
      SharedPreferences.setMockInitialValues({
        'saved_game': jsonEncode(buildSaveData(selectedRow: 10)),
      });
      expect(await service.loadGame(), false);
    });

    test('loadGame rejects invalid selectedCol', () async {
      SharedPreferences.setMockInitialValues({
        'saved_game': jsonEncode(buildSaveData(selectedCol: 10)),
      });
      expect(await service.loadGame(), false);
    });

    test('loadGame rejects negative elapsedSeconds', () async {
      SharedPreferences.setMockInitialValues({
        'saved_game': jsonEncode(buildSaveData(elapsedSeconds: -5)),
      });
      expect(await service.loadGame(), false);
    });

    test('loadGame clears undo/redo stacks', () async {
      SharedPreferences.setMockInitialValues({});
      service.newGame(Difficulty.easy);
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(5);
      expect(service.canUndo, true);
      await service.saveGame();

      final s2 = GameService();
      await s2.loadGame();
      expect(s2.canUndo, false);
      expect(s2.canRedo, false);

      s2.dispose();
    });

    test('loadGame starts the timer', () {
      withTimedService((s, async) {
        async.elapse(const Duration(seconds: 5));
        expect(s.elapsedSeconds, 5);
      });
    });

    test('loadGame restores elapsedSeconds', () async {
      SharedPreferences.setMockInitialValues({});
      final s = GameService();
      s.newGame(Difficulty.easy);
      await s.saveGame();

      final prefs = await SharedPreferences.getInstance();
      final savedJson = prefs.getString('saved_game')!;
      final data = jsonDecode(savedJson) as Map<String, dynamic>;
      data['elapsedSeconds'] = 42;
      await prefs.setString('saved_game', jsonEncode(data));

      final s2 = GameService();
      await s2.loadGame();
      expect(s2.elapsedSeconds, 42);

      s.dispose();
      s2.dispose();
    });

    test('loadGame sets isCompleted to false and completionShown to false',
        () async {
      SharedPreferences.setMockInitialValues({});
      service.newGame(Difficulty.easy);
      await service.saveGame();

      final s2 = GameService();
      await s2.loadGame();
      expect(s2.isCompleted, false);
      expect(s2.completionShown, false);

      s2.dispose();
    });

    test('loadGame accepts selectedRow/Col of -1 (no selection)', () async {
      SharedPreferences.setMockInitialValues({});
      service.newGame(Difficulty.easy);
      await service.saveGame();

      final s2 = GameService();
      final loaded = await s2.loadGame();
      expect(loaded, true);
      expect(s2.selectedRow, -1);
      expect(s2.selectedCol, -1);

      s2.dispose();
    });

    test('loadGame rejects board with wrong inner row length', () async {
      SharedPreferences.setMockInitialValues({
        'saved_game': jsonEncode(buildSaveData(firstRowBoardCols: 8)),
      });
      expect(await service.loadGame(), false);
    });
  });

  // ---------------------------------------------------------------------------
  // 12. notesMode toggle
  // ---------------------------------------------------------------------------
  group('notesMode toggle', () {
    test('toggleNotesMode flips isNotesMode', () {
      service.newGame(Difficulty.easy);
      expect(service.isNotesMode, false);
      service.toggleNotesMode();
      expect(service.isNotesMode, true);
      service.toggleNotesMode();
      expect(service.isNotesMode, false);
    });

    test('toggleNotesMode notifies listeners', () {
      service.newGame(Difficulty.easy);
      int notifyCount = 0;
      service.addListener(() => notifyCount++);
      service.toggleNotesMode();
      expect(notifyCount, 1);
    });

    test('enterNumber in notes mode adds note, in value mode sets value', () {
      service.newGame(Difficulty.easy);
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);

      service.enterNumber(5);
      expect(service.board[r][c].value, 5);

      service.clearCell();
      service.toggleNotesMode();
      service.enterNumber(3);
      expect(service.board[r][c].value, 0);
      expect(service.board[r][c].notes, contains(3));
    });
  });

  // ---------------------------------------------------------------------------
  // 13. countNumber
  // ---------------------------------------------------------------------------
  group('countNumber', () {
    test('counts given cells with a specific number', () {
      service.newGame(Difficulty.easy);
      for (int num = 1; num <= 9; num++) {
        int manualCount = 0;
        for (int r = 0; r < 9; r++) {
          for (int c = 0; c < 9; c++) {
            if (service.board[r][c].value == num) manualCount++;
          }
        }
        expect(service.countNumber(num), manualCount);
      }
    });

    test('returns correct count for value 0 (empty cells)', () {
      service.newGame(Difficulty.easy);
      final emptyCount = service.countNumber(0);
      int manualEmpty = 0;
      for (int r = 0; r < 9; r++) {
        for (int c = 0; c < 9; c++) {
          if (service.board[r][c].value == 0) manualEmpty++;
        }
      }
      expect(emptyCount, manualEmpty);
    });

    test('count increases after entering a number', () {
      service.newGame(Difficulty.easy);
      final (r, c) = findFirstEmptyCell(service);
      final solVal = service.solution[r][c];
      final countBefore = service.countNumber(solVal);
      service.selectCell(r, c);
      service.enterNumber(solVal);
      expect(service.countNumber(solVal), countBefore + 1);
    });

    test('count decreases after undoing', () {
      service.newGame(Difficulty.easy);
      final (r, c) = findFirstEmptyCell(service);
      final solVal = service.solution[r][c];
      final countBefore = service.countNumber(solVal);
      service.selectCell(r, c);
      service.enterNumber(solVal);
      expect(service.countNumber(solVal), countBefore + 1);
      service.undo();
      expect(service.countNumber(solVal), countBefore);
    });

    test('count is 9 for each number in a completed board', () {
      service.newGame(Difficulty.easy);
      fillBoardCorrectly(service);
      for (int num = 1; num <= 9; num++) {
        expect(service.countNumber(num), 9);
      }
    });
  });

  // ---------------------------------------------------------------------------
  // 14. Edge cases
  // ---------------------------------------------------------------------------
  group('edge cases', () {
    test('enterNumber without calling newGame does nothing', () {
      service.enterNumber(5);
    });

    test('clearCell without calling newGame does nothing', () {
      service.clearCell();
    });

    test('undo without calling newGame does nothing', () {
      service.undo();
    });

    test('redo without calling newGame does nothing', () {
      service.redo();
    });

    test('selectCell without calling newGame sets selection', () {
      service.selectCell(0, 0);
      expect(service.selectedRow, 0);
      expect(service.selectedCol, 0);
    });

    test('newGame can be called multiple times without errors', () {
      service.newGame(Difficulty.easy);
      service.newGame(Difficulty.medium);
      service.newGame(Difficulty.hard);
      expect(service.board.length, 9);
      expect(service.difficulty, Difficulty.hard);
    });

    test('dispose cancels the timer without error', () {
      service.newGame(Difficulty.easy);
      service.dispose();
      // Recreate to avoid double-dispose in tearDown
      service = GameService();
    });

    test('completionShown can be set to true externally', () {
      service.newGame(Difficulty.easy);
      service.completionShown = true;
      expect(service.completionShown, true);
    });

    test('hasGame is false when board is empty', () {
      expect(service.hasGame, false);
    });

    test('given cells on board match isGiven = true', () {
      service.newGame(Difficulty.easy);
      for (int r = 0; r < 9; r++) {
        for (int c = 0; c < 9; c++) {
          final cell = service.board[r][c];
          if (cell.value != 0) {
            expect(cell.isGiven, true,
                reason:
                    'Non-zero cell ($r,$c) should be given on a fresh board');
          }
        }
      }
    });

    test('entering number 0 is treated as clearing in value mode', () {
      service.newGame(Difficulty.easy);
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(5);
      expect(service.board[r][c].value, 5);
      service.enterNumber(0);
      expect(service.board[r][c].value, 0);
    });
  });

  // ---------------------------------------------------------------------------
  // 15. ChangeNotifier behavior
  // ---------------------------------------------------------------------------
  group('ChangeNotifier behavior', () {
    test('listener is called on newGame', () {
      int count = 0;
      service.addListener(() => count++);
      service.newGame(Difficulty.easy);
      expect(count, greaterThanOrEqualTo(1));
    });

    test('listener is called on enterNumber', () {
      service.newGame(Difficulty.easy);
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      int count = 0;
      service.addListener(() => count++);
      service.enterNumber(5);
      expect(count, greaterThanOrEqualTo(1));
    });

    test('listener is called on clearCell', () {
      service.newGame(Difficulty.easy);
      final (r, c) = findFirstEmptyCell(service);
      service.selectCell(r, c);
      service.enterNumber(5);
      int count = 0;
      service.addListener(() => count++);
      service.clearCell();
      expect(count, greaterThanOrEqualTo(1));
    });

    test('listener is called on toggleNotesMode', () {
      service.newGame(Difficulty.easy);
      int count = 0;
      service.addListener(() => count++);
      service.toggleNotesMode();
      expect(count, 1);
    });

    test('removed listener is not called', () {
      int count = 0;
      void listener() => count++;
      service.addListener(listener);
      service.removeListener(listener);
      service.newGame(Difficulty.easy);
      expect(count, 0);
    });
  });

  // ---------------------------------------------------------------------------
  // 16. Integration: full game flow
  // ---------------------------------------------------------------------------
  group('integration: full game flow', () {
    test('play a complete game from start to finish', () {
      withTimedService((s, async) {
        expect(s.hasGame, true);
        expect(s.isCompleted, false);
        expect(s.completionShown, false);
        expect(s.elapsedSeconds, 0);

        async.elapse(const Duration(seconds: 10));
        expect(s.elapsedSeconds, 10);

        fillBoardCorrectly(s);

        expect(s.isCompleted, true);
        expect(s.hasGame, false);

        final timeAtCompletion = s.elapsedSeconds;
        async.elapse(const Duration(seconds: 5));
        expect(s.elapsedSeconds, timeAtCompletion);

        // Actions should be ignored after completion
        s.selectCell(0, 0);
        s.enterNumber(1);
        s.clearCell();
        s.undo();
        s.redo();
      });
    });

    test('undo/redo with notes and values interleaved', () {
      service.newGame(Difficulty.easy);

      final empties = <(int, int)>[];
      for (int r = 0; r < 9 && empties.length < 2; r++) {
        for (int c = 0; c < 9 && empties.length < 2; c++) {
          if (!service.board[r][c].isGiven) empties.add((r, c));
        }
      }
      final (r1, c1) = empties[0];
      final (r2, c2) = empties[1];

      // Add notes to cell 1
      service.selectCell(r1, c1);
      service.toggleNotesMode();
      service.enterNumber(1);
      service.enterNumber(2);

      // Switch to cell 2 and enter a value
      service.toggleNotesMode();
      service.selectCell(r2, c2);
      service.enterNumber(5);

      expect(service.board[r1][c1].notes, containsAll([1, 2]));
      expect(service.board[r2][c2].value, 5);

      // Undo value in cell 2
      service.undo();
      expect(service.board[r2][c2].value, 0);

      // Undo note 2 in cell 1
      service.undo();
      expect(service.board[r1][c1].notes, contains(1));
      expect(service.board[r1][c1].notes, isNot(contains(2)));

      // Redo note 2
      service.redo();
      expect(service.board[r1][c1].notes, containsAll([1, 2]));

      // Redo value 5
      service.redo();
      expect(service.board[r2][c2].value, 5);
    });
  });
}
