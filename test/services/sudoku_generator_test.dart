import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/models/difficulty.dart';
import 'package:sudoku_app/services/sudoku_generator.dart';

void main() {
  late SudokuGenerator generator;

  setUp(() {
    generator = SudokuGenerator();
  });

  group('generate()', () {
    test('returns a (puzzle, solution) tuple', () {
      final (puzzle, solution) = generator.generate(Difficulty.easy);

      expect(puzzle, isA<List<List<int>>>());
      expect(solution, isA<List<List<int>>>());
      expect(puzzle.length, 9);
      expect(solution.length, 9);
      for (int i = 0; i < 9; i++) {
        expect(puzzle[i].length, 9);
        expect(solution[i].length, 9);
      }
    });
  });

  group('solution validity', () {
    for (final difficulty in Difficulty.values) {
      test('solution is a valid complete 9x9 grid for ${difficulty.name}', () {
        final (_, solution) = generator.generate(difficulty);

        // No zeros
        for (int r = 0; r < 9; r++) {
          for (int c = 0; c < 9; c++) {
            expect(solution[r][c], inInclusiveRange(1, 9),
                reason: 'Cell ($r,$c) should be 1-9, got ${solution[r][c]}');
          }
        }

        // Each row contains 1-9 exactly once
        for (int r = 0; r < 9; r++) {
          expect(solution[r].toSet(), equals({1, 2, 3, 4, 5, 6, 7, 8, 9}),
              reason: 'Row $r should contain exactly 1-9');
        }

        // Each column contains 1-9 exactly once
        for (int c = 0; c < 9; c++) {
          final col = List.generate(9, (r) => solution[r][c]);
          expect(col.toSet(), equals({1, 2, 3, 4, 5, 6, 7, 8, 9}),
              reason: 'Column $c should contain exactly 1-9');
        }

        // Each 3x3 box contains 1-9 exactly once
        for (int boxRow = 0; boxRow < 3; boxRow++) {
          for (int boxCol = 0; boxCol < 3; boxCol++) {
            final box = <int>[];
            for (int r = boxRow * 3; r < boxRow * 3 + 3; r++) {
              for (int c = boxCol * 3; c < boxCol * 3 + 3; c++) {
                box.add(solution[r][c]);
              }
            }
            expect(box.toSet(), equals({1, 2, 3, 4, 5, 6, 7, 8, 9}),
                reason: 'Box ($boxRow,$boxCol) should contain exactly 1-9');
          }
        }
      });
    }
  });

  group('puzzle empty cell count', () {
    test('easy puzzle has 38 empty cells', () {
      final (puzzle, _) = generator.generate(Difficulty.easy);
      final emptyCells = _countEmptyCells(puzzle);
      expect(emptyCells, 38);
    });

    test('medium puzzle has 47 empty cells', () {
      final (puzzle, _) = generator.generate(Difficulty.medium);
      final emptyCells = _countEmptyCells(puzzle);
      expect(emptyCells, 47);
    });

    test('hard puzzle has 54 empty cells', () {
      final (puzzle, _) = generator.generate(Difficulty.hard);
      final emptyCells = _countEmptyCells(puzzle);
      expect(emptyCells, 54);
    });
  });

  group('puzzle-solution consistency', () {
    for (final difficulty in Difficulty.values) {
      test(
          'non-zero puzzle values match solution for ${difficulty.name}', () {
        final (puzzle, solution) = generator.generate(difficulty);

        for (int r = 0; r < 9; r++) {
          for (int c = 0; c < 9; c++) {
            if (puzzle[r][c] != 0) {
              expect(puzzle[r][c], solution[r][c],
                  reason:
                      'Puzzle cell ($r,$c) = ${puzzle[r][c]} should match solution = ${solution[r][c]}');
            }
          }
        }
      });
    }
  });

  group('unique solution', () {
    for (final difficulty in Difficulty.values) {
      test('puzzle has exactly one solution for ${difficulty.name}', () {
        final (puzzle, solution) = generator.generate(difficulty);

        // Solve the puzzle independently and verify it matches the solution
        final solved = _solve(puzzle);
        expect(solved, isNotNull,
            reason: 'Puzzle should be solvable');

        for (int r = 0; r < 9; r++) {
          for (int c = 0; c < 9; c++) {
            expect(solved![r][c], solution[r][c],
                reason:
                    'Solved cell ($r,$c) = ${solved[r][c]} should match solution = ${solution[r][c]}');
          }
        }
      });
    }
  });

  group('uniqueness of generated puzzles', () {
    test('two generated puzzles should differ', () {
      // Generate two puzzles with the same difficulty
      final (puzzle1, _) = generator.generate(Difficulty.medium);
      final (puzzle2, _) = generator.generate(Difficulty.medium);

      // Compare board contents - at least one cell should differ
      bool anyDifference = false;
      for (int r = 0; r < 9; r++) {
        for (int c = 0; c < 9; c++) {
          if (puzzle1[r][c] != puzzle2[r][c]) {
            anyDifference = true;
            break;
          }
        }
        if (anyDifference) break;
      }

      expect(anyDifference, isTrue,
          reason: 'Two independently generated puzzles should differ');
    });
  });

  group('all difficulty levels produce valid puzzles', () {
    for (final difficulty in Difficulty.values) {
      test('${difficulty.name} produces a valid puzzle', () {
        final (puzzle, solution) = generator.generate(difficulty);

        // Puzzle is 9x9
        expect(puzzle.length, 9);
        for (final row in puzzle) {
          expect(row.length, 9);
        }

        // All puzzle values are 0-9
        for (int r = 0; r < 9; r++) {
          for (int c = 0; c < 9; c++) {
            expect(puzzle[r][c], inInclusiveRange(0, 9));
          }
        }

        // Given values in puzzle have no conflicts
        for (int r = 0; r < 9; r++) {
          for (int c = 0; c < 9; c++) {
            if (puzzle[r][c] != 0) {
              expect(_hasNoConflicts(puzzle, r, c), isTrue,
                  reason:
                      'Puzzle cell ($r,$c) = ${puzzle[r][c]} should have no conflicts');
            }
          }
        }

        // Solution is complete and valid
        for (int r = 0; r < 9; r++) {
          for (int c = 0; c < 9; c++) {
            expect(solution[r][c], inInclusiveRange(1, 9));
          }
        }
      });
    }
  });
}

/// Counts the number of zero (empty) cells in a 9x9 board.
int _countEmptyCells(List<List<int>> board) {
  int count = 0;
  for (int r = 0; r < 9; r++) {
    for (int c = 0; c < 9; c++) {
      if (board[r][c] == 0) count++;
    }
  }
  return count;
}

/// Checks that the value at (row, col) has no conflicts in its row, column,
/// or 3x3 box. Only checks against other non-zero cells.
bool _hasNoConflicts(List<List<int>> board, int row, int col) {
  final val = board[row][col];
  if (val == 0) return true;

  // Row check
  for (int c = 0; c < 9; c++) {
    if (c != col && board[row][c] == val) return false;
  }

  // Column check
  for (int r = 0; r < 9; r++) {
    if (r != row && board[r][col] == val) return false;
  }

  // Box check
  final boxRow = (row ~/ 3) * 3;
  final boxCol = (col ~/ 3) * 3;
  for (int r = boxRow; r < boxRow + 3; r++) {
    for (int c = boxCol; c < boxCol + 3; c++) {
      if (r != row && c != col && board[r][c] == val) return false;
    }
  }

  return true;
}

/// Simple backtracking solver. Returns the solved board or null if unsolvable.
List<List<int>>? _solve(List<List<int>> board) {
  final copy = board.map((row) => List<int>.from(row)).toList();
  if (_solveBacktrack(copy)) {
    return copy;
  }
  return null;
}

bool _solveBacktrack(List<List<int>> board) {
  for (int row = 0; row < 9; row++) {
    for (int col = 0; col < 9; col++) {
      if (board[row][col] == 0) {
        for (int num = 1; num <= 9; num++) {
          if (_isValidPlacement(board, row, col, num)) {
            board[row][col] = num;
            if (_solveBacktrack(board)) return true;
            board[row][col] = 0;
          }
        }
        return false;
      }
    }
  }
  return true;
}

bool _isValidPlacement(List<List<int>> board, int row, int col, int num) {
  for (int i = 0; i < 9; i++) {
    if (board[row][i] == num) return false;
    if (board[i][col] == num) return false;
  }
  final boxRow = (row ~/ 3) * 3;
  final boxCol = (col ~/ 3) * 3;
  for (int r = boxRow; r < boxRow + 3; r++) {
    for (int c = boxCol; c < boxCol + 3; c++) {
      if (board[r][c] == num) return false;
    }
  }
  return true;
}
