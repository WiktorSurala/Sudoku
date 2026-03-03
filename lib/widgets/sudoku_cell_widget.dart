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

import '../models/sudoku_cell.dart';

class SudokuCellWidget extends StatelessWidget {
  final SudokuCell cell;
  final bool isSelected;
  final bool isHighlighted;
  final bool isSameNumber;
  final VoidCallback onTap;

  const SudokuCellWidget({
    super.key,
    required this.cell,
    required this.isSelected,
    required this.isHighlighted,
    required this.isSameNumber,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color bgColor;
    if (isSelected) {
      bgColor = colorScheme.primaryContainer;
    } else if (cell.isConflict && cell.value != 0) {
      bgColor = colorScheme.errorContainer.withValues(alpha: 0.6);
    } else if (isSameNumber) {
      bgColor = colorScheme.tertiaryContainer.withValues(alpha: 0.5);
    } else if (isHighlighted) {
      bgColor = (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06);
    } else {
      bgColor = isDark ? colorScheme.surface : Colors.white;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        color: bgColor,
        alignment: Alignment.center,
        child: cell.value != 0 ? _buildValue(context) : _buildNotes(context),
      ),
    );
  }

  Widget _buildValue(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    Color textColor;
    if (cell.isConflict) {
      textColor = colorScheme.error;
    } else if (cell.isGiven) {
      textColor = colorScheme.onSurface;
    } else {
      textColor = colorScheme.primary;
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        '${cell.value}',
        style: TextStyle(
          fontSize: 22,
          fontWeight: cell.isGiven ? FontWeight.bold : FontWeight.w500,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildNotes(BuildContext context) {
    if (cell.notes.isEmpty) return const SizedBox.shrink();
    final colorScheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.maxWidth < constraints.maxHeight
            ? constraints.maxWidth
            : constraints.maxHeight;
        final cellSize = size / 3;
        final fontSize = (cellSize * 0.6).clamp(6.0, 11.0);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (row) {
            return SizedBox(
              height: cellSize,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (col) {
                  final num = row * 3 + col + 1;
                  return SizedBox(
                    width: cellSize,
                    height: cellSize,
                    child: Center(
                      child: Text(
                        cell.notes.contains(num) ? '$num' : '',
                        style: TextStyle(
                          fontSize: fontSize,
                          color: colorScheme.onSurfaceVariant,
                          height: 1,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        );
      },
    );
  }
}
