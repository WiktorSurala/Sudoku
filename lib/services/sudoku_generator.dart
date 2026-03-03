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

import 'dart:math';

import '../models/difficulty.dart';

class SudokuGenerator {
  final Random _random = Random();

  /// Erzeugt ein Puzzle und gibt (puzzle, solution) zurück.
  (List<List<int>>, List<List<int>>) generate(Difficulty difficulty) {
    final solution = _generateComplete();
    final puzzle = solution.map((row) => List<int>.from(row)).toList();

    final cellsToRemove = switch (difficulty) {
      Difficulty.easy => 38,
      Difficulty.medium => 47,
      Difficulty.hard => 54,
    };

    final positions = <(int, int)>[];
    for (int r = 0; r < 9; r++) {
      for (int c = 0; c < 9; c++) {
        positions.add((r, c));
      }
    }
    positions.shuffle(_random);

    int removed = 0;
    for (final (r, c) in positions) {
      if (removed >= cellsToRemove) break;
      final backup = puzzle[r][c];
      puzzle[r][c] = 0;

      if (_countSolutions(puzzle, 2) != 1) {
        puzzle[r][c] = backup;
        continue;
      }
      removed++;
    }

    return (puzzle, solution);
  }

  List<List<int>> _generateComplete() {
    final board = List.generate(9, (_) => List.filled(9, 0));
    _fillBoard(board);
    return board;
  }

  bool _fillBoard(List<List<int>> board) {
    for (int row = 0; row < 9; row++) {
      for (int col = 0; col < 9; col++) {
        if (board[row][col] == 0) {
          final numbers = List.generate(9, (i) => i + 1)..shuffle(_random);
          for (final num in numbers) {
            if (_isValid(board, row, col, num)) {
              board[row][col] = num;
              if (_fillBoard(board)) return true;
              board[row][col] = 0;
            }
          }
          return false;
        }
      }
    }
    return true;
  }

  bool _isValid(List<List<int>> board, int row, int col, int num) {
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

  int _countSolutions(List<List<int>> board, int maxCount) {
    int count = 0;

    bool solve(List<List<int>> b) {
      for (int row = 0; row < 9; row++) {
        for (int col = 0; col < 9; col++) {
          if (b[row][col] == 0) {
            for (int num = 1; num <= 9; num++) {
              if (_isValid(b, row, col, num)) {
                b[row][col] = num;
                if (solve(b)) {
                  count++;
                  if (count >= maxCount) {
                    b[row][col] = 0;
                    return false;
                  }
                }
                b[row][col] = 0;
              }
            }
            return false;
          }
        }
      }
      return true;
    }

    final copy = board.map((row) => List<int>.from(row)).toList();
    solve(copy);
    return count;
  }
}
