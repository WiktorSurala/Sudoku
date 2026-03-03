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

class CellChange {
  final int row;
  final int col;
  final int oldValue;
  final int newValue;
  final Set<int> oldNotes;
  final Set<int> newNotes;

  CellChange({
    required this.row,
    required this.col,
    required this.oldValue,
    required this.newValue,
    required this.oldNotes,
    required this.newNotes,
  });
}

class Move {
  final List<CellChange> changes;

  Move(this.changes);
}
