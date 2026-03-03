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

class SudokuCell {
  int value;
  final bool isGiven;
  Set<int> notes;
  bool isConflict;

  SudokuCell({
    this.value = 0,
    this.isGiven = false,
    Set<int>? notes,
    this.isConflict = false,
  }) : notes = notes ?? {};

  SudokuCell copy() {
    return SudokuCell(
      value: value,
      isGiven: isGiven,
      notes: Set<int>.from(notes),
      isConflict: isConflict,
    );
  }

  Map<String, dynamic> toJson() => {
        'value': value,
        'isGiven': isGiven,
        'notes': notes.toList(),
      };

  factory SudokuCell.fromJson(Map<String, dynamic> json) {
    final value = json['value'] as int;
    if (value < 0 || value > 9) {
      throw FormatException('Cell value out of range: $value');
    }
    final notes = (json['notes'] as List).cast<int>().toSet();
    if (notes.any((n) => n < 1 || n > 9)) {
      throw FormatException('Note value out of range: $notes');
    }
    return SudokuCell(
      value: value,
      isGiven: json['isGiven'] as bool,
      notes: notes,
    );
  }
}
