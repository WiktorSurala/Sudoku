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

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/difficulty.dart';
import '../models/game_statistics.dart';
import '../models/move.dart';
import '../models/sudoku_cell.dart';
import 'database_service.dart';
import 'sudoku_generator.dart';

class GameService extends ChangeNotifier {
  static const _saveKey = 'saved_game';

  final SudokuGenerator _generator = SudokuGenerator();

  List<List<SudokuCell>> board = [];
  List<List<int>> solution = [];
  Difficulty difficulty = Difficulty.easy;

  int selectedRow = -1;
  int selectedCol = -1;
  bool isNotesMode = false;

  final List<Move> _undoStack = [];
  final List<Move> _redoStack = [];

  int _elapsedSeconds = 0;
  bool _isPaused = false;
  Timer? _timer;

  bool isCompleted = false;
  bool completionShown = false;
  bool get hasGame => board.isNotEmpty && !isCompleted;
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;
  int get elapsedSeconds => _elapsedSeconds;
  bool get isPaused => _isPaused;

  String get formattedTime {
    final m = _elapsedSeconds ~/ 60;
    final s = _elapsedSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  // -- Neues Spiel --

  void newGame(Difficulty diff) {
    difficulty = diff;
    final (puzzle, sol) = _generator.generate(diff);
    solution = sol;
    board = List.generate(
      9,
      (r) => List.generate(
        9,
        (c) => SudokuCell(
          value: puzzle[r][c],
          isGiven: puzzle[r][c] != 0,
        ),
      ),
    );

    selectedRow = -1;
    selectedCol = -1;
    isNotesMode = false;
    isCompleted = false;
    completionShown = false;
    _undoStack.clear();
    _redoStack.clear();
    _elapsedSeconds = 0;
    _isPaused = false;
    _startTimer();
    notifyListeners();
  }

  // -- Zellenauswahl --

  void selectCell(int row, int col) {
    if (isCompleted) return;
    if (row < 0 || row > 8 || col < 0 || col > 8) return;
    selectedRow = row;
    selectedCol = col;
    notifyListeners();
  }

  // -- Zahl eingeben --

  void enterNumber(int number) {
    if (isCompleted) return;
    if (selectedRow < 0 || selectedCol < 0) return;
    final cell = board[selectedRow][selectedCol];
    if (cell.isGiven) return;

    if (isNotesMode) {
      _toggleNote(number);
    } else {
      _setValue(number);
    }
  }

  void _setValue(int number) {
    final cell = board[selectedRow][selectedCol];
    final changes = <CellChange>[];

    // Hauptzelle ändern
    changes.add(CellChange(
      row: selectedRow,
      col: selectedCol,
      oldValue: cell.value,
      newValue: number,
      oldNotes: Set<int>.from(cell.notes),
      newNotes: {},
    ));

    cell.value = number;
    cell.notes.clear();

    // Notizen in gleicher Zeile/Spalte/Box entfernen
    _removeRelatedNotes(selectedRow, selectedCol, number, changes);

    _undoStack.add(Move(changes));
    _redoStack.clear();
    _updateConflicts();
    _checkCompletion();
    notifyListeners();
  }

  void _toggleNote(int number) {
    final cell = board[selectedRow][selectedCol];
    if (cell.value != 0) return;

    final oldNotes = Set<int>.from(cell.notes);
    if (cell.notes.contains(number)) {
      cell.notes.remove(number);
    } else {
      cell.notes.add(number);
    }

    _undoStack.add(Move([
      CellChange(
        row: selectedRow,
        col: selectedCol,
        oldValue: 0,
        newValue: 0,
        oldNotes: oldNotes,
        newNotes: Set<int>.from(cell.notes),
      ),
    ]));
    _redoStack.clear();
    notifyListeners();
  }

  void _removeRelatedNotes(
      int row, int col, int number, List<CellChange> changes) {
    void removeNote(int r, int c) {
      final other = board[r][c];
      if (other.notes.contains(number)) {
        changes.add(CellChange(
          row: r,
          col: c,
          oldValue: other.value,
          newValue: other.value,
          oldNotes: Set<int>.from(other.notes),
          newNotes: Set<int>.from(other.notes)..remove(number),
        ));
        other.notes.remove(number);
      }
    }

    for (int i = 0; i < 9; i++) {
      if (i != col) removeNote(row, i);
      if (i != row) removeNote(i, col);
    }
    final boxRow = (row ~/ 3) * 3;
    final boxCol = (col ~/ 3) * 3;
    for (int r = boxRow; r < boxRow + 3; r++) {
      for (int c = boxCol; c < boxCol + 3; c++) {
        if (r != row || c != col) removeNote(r, c);
      }
    }
  }

  // -- Zelle löschen --

  void clearCell() {
    if (isCompleted) return;
    if (selectedRow < 0 || selectedCol < 0) return;
    final cell = board[selectedRow][selectedCol];
    if (cell.isGiven) return;
    if (cell.value == 0 && cell.notes.isEmpty) return;

    _undoStack.add(Move([
      CellChange(
        row: selectedRow,
        col: selectedCol,
        oldValue: cell.value,
        newValue: 0,
        oldNotes: Set<int>.from(cell.notes),
        newNotes: {},
      ),
    ]));
    _redoStack.clear();

    cell.value = 0;
    cell.notes.clear();
    _updateConflicts();
    notifyListeners();
  }

  // -- Undo / Redo --

  void undo() {
    if (_undoStack.isEmpty || isCompleted) return;
    final move = _undoStack.removeLast();
    for (final change in move.changes) {
      final cell = board[change.row][change.col];
      cell.value = change.oldValue;
      cell.notes = Set<int>.from(change.oldNotes);
    }
    _redoStack.add(move);
    _updateConflicts();
    notifyListeners();
  }

  void redo() {
    if (_redoStack.isEmpty || isCompleted) return;
    final move = _redoStack.removeLast();
    for (final change in move.changes) {
      final cell = board[change.row][change.col];
      cell.value = change.newValue;
      cell.notes = Set<int>.from(change.newNotes);
    }
    _undoStack.add(move);
    _updateConflicts();
    _checkCompletion();
    notifyListeners();
  }

  // -- Notizen-Modus --

  void toggleNotesMode() {
    isNotesMode = !isNotesMode;
    notifyListeners();
  }

  // -- Konflikt-Erkennung --

  void _markDuplicates(List<(int, int)> group) {
    for (int i = 0; i < group.length; i++) {
      final (r1, c1) = group[i];
      if (board[r1][c1].value == 0) continue;
      for (int j = i + 1; j < group.length; j++) {
        final (r2, c2) = group[j];
        if (board[r1][c1].value == board[r2][c2].value) {
          board[r1][c1].isConflict = true;
          board[r2][c2].isConflict = true;
        }
      }
    }
  }

  void _updateConflicts() {
    for (final row in board) {
      for (final cell in row) {
        cell.isConflict = false;
      }
    }

    for (int i = 0; i < 9; i++) {
      _markDuplicates([(i, 0), (i, 1), (i, 2), (i, 3), (i, 4), (i, 5), (i, 6), (i, 7), (i, 8)]);
      _markDuplicates([(0, i), (1, i), (2, i), (3, i), (4, i), (5, i), (6, i), (7, i), (8, i)]);
    }

    for (int boxR = 0; boxR < 3; boxR++) {
      for (int boxC = 0; boxC < 3; boxC++) {
        final cells = [
          for (int r = boxR * 3; r < boxR * 3 + 3; r++)
            for (int c = boxC * 3; c < boxC * 3 + 3; c++)
              (r, c),
        ];
        _markDuplicates(cells);
      }
    }
  }

  // -- Fertigstellung --

  void _checkCompletion() {
    for (final row in board) {
      for (final cell in row) {
        if (cell.value == 0) return;
      }
    }

    // Gegen Lösung prüfen
    for (int r = 0; r < 9; r++) {
      for (int c = 0; c < 9; c++) {
        if (board[r][c].value != solution[r][c]) return;
      }
    }

    isCompleted = true;
    _stopTimer();
    _saveStats();
    _deleteSavedGame();
  }

  Future<void> _saveStats() async {
    try {
      final stat = GameStatistics(
        difficulty: difficulty.name,
        timeSeconds: _elapsedSeconds,
        completedAt: DateTime.now().toIso8601String(),
      );
      await DatabaseService.addResult(stat);
    } catch (e) {
      debugPrint('Failed to save statistics: $e');
    }
  }

  // -- Timer --

  void _startTimer() {
    _stopTimer();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isPaused) {
        _elapsedSeconds++;
        notifyListeners();
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void pauseTimer() {
    _isPaused = true;
    notifyListeners();
  }

  void resumeTimer() {
    _isPaused = false;
    notifyListeners();
  }

  // -- Anzahl einer Zahl auf dem Brett --

  int countNumber(int number) {
    int count = 0;
    for (final row in board) {
      for (final cell in row) {
        if (cell.value == number) count++;
      }
    }
    return count;
  }

  // -- Spielstand speichern / laden --

  Future<void> saveGame() async {
    if (!hasGame) return;
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'difficulty': difficulty.name,
      'elapsedSeconds': _elapsedSeconds,
      'selectedRow': selectedRow,
      'selectedCol': selectedCol,
      'isNotesMode': isNotesMode,
      'board': board
          .map((row) => row.map((cell) => cell.toJson()).toList())
          .toList(),
      'solution': solution,
    };
    await prefs.setString(_saveKey, jsonEncode(data));
  }

  Future<bool> loadGame() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_saveKey);
    if (json == null) return false;

    try {
      final data = jsonDecode(json) as Map<String, dynamic>;
      difficulty = Difficulty.values.firstWhere(
        (d) => d.name == data['difficulty'],
      );
      _elapsedSeconds = data['elapsedSeconds'] as int;
      selectedRow = data['selectedRow'] as int;
      selectedCol = data['selectedCol'] as int;
      isNotesMode = data['isNotesMode'] as bool;
      isCompleted = false;
      completionShown = false;

      board = (data['board'] as List)
          .map((row) => (row as List)
              .map((cell) =>
                  SudokuCell.fromJson(cell as Map<String, dynamic>))
              .toList())
          .toList();

      solution = (data['solution'] as List)
          .map((row) => (row as List).cast<int>().toList())
          .toList();

      if (board.length != 9 || board.any((row) => row.length != 9)) {
        return false;
      }
      if (solution.length != 9 || solution.any((row) => row.length != 9)) {
        return false;
      }
      if (selectedRow < -1 || selectedRow > 8 ||
          selectedCol < -1 || selectedCol > 8) {
        return false;
      }
      if (_elapsedSeconds < 0) {
        return false;
      }

      _undoStack.clear();
      _redoStack.clear();
      _updateConflicts();
      _startTimer();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Failed to load saved game: $e');
      return false;
    }
  }

  Future<bool> hasSavedGame() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_saveKey);
  }

  Future<void> _deleteSavedGame() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_saveKey);
    } catch (e) {
      debugPrint('Failed to delete saved game: $e');
    }
  }

  @override
  void dispose() {
    _stopTimer();
    super.dispose();
  }
}
