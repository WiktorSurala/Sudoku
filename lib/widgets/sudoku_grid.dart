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

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/game_service.dart';
import 'sudoku_cell_widget.dart';

class SudokuGrid extends StatelessWidget {
  const SudokuGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameService>(
      builder: (context, game, _) {
        if (game.board.isEmpty) {
          return const SizedBox.shrink();
        }

        final borderColor = Theme.of(context).colorScheme.outline;
        final thickBorder = BorderSide(color: borderColor, width: 2);
        final thinBorder = BorderSide(
          color: borderColor.withValues(alpha: 0.4),
          width: 0.5,
        );

        return AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: borderColor, width: 2),
              borderRadius: BorderRadius.circular(4),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: Column(
                children: List.generate(9, (row) {
                  return Expanded(
                    child: Row(
                      children: List.generate(9, (col) {
                        return Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border(
                                right: col == 8
                                    ? BorderSide.none
                                    : col % 3 == 2
                                        ? thickBorder
                                        : thinBorder,
                                bottom: row == 8
                                    ? BorderSide.none
                                    : row % 3 == 2
                                        ? thickBorder
                                        : thinBorder,
                              ),
                            ),
                            child: SudokuCellWidget(
                              cell: game.board[row][col],
                              isSelected: game.selectedRow == row &&
                                  game.selectedCol == col,
                              isHighlighted: _isHighlighted(game, row, col),
                              isSameNumber: _isSameNumber(game, row, col),
                              onTap: () => game.selectCell(row, col),
                            ),
                          ),
                        );
                      }),
                    ),
                  );
                }),
              ),
            ),
          ),
        );
      },
    );
  }

  bool _isHighlighted(GameService game, int row, int col) {
    if (game.selectedRow < 0) return false;
    if (game.selectedRow == row && game.selectedCol == col) return false;
    return row == game.selectedRow ||
        col == game.selectedCol ||
        (_boxIndex(row, col) ==
            _boxIndex(game.selectedRow, game.selectedCol));
  }

  bool _isSameNumber(GameService game, int row, int col) {
    if (game.selectedRow < 0) return false;
    final selectedValue =
        game.board[game.selectedRow][game.selectedCol].value;
    if (selectedValue == 0) return false;
    if (game.selectedRow == row && game.selectedCol == col) return false;
    return game.board[row][col].value == selectedValue;
  }

  int _boxIndex(int row, int col) => (row ~/ 3) * 3 + col ~/ 3;
}
