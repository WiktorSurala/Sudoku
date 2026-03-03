import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/models/difficulty.dart';
import 'package:sudoku_app/services/sudoku_generator.dart';

void main() {
  final generator = SudokuGenerator();

  for (final difficulty in Difficulty.values) {
    test('Benchmark: generate ${difficulty.name}', () {
      final stopwatch = Stopwatch()..start();
      const runs = 10;

      for (int i = 0; i < runs; i++) {
        generator.generate(difficulty);
      }

      stopwatch.stop();
      final avg = stopwatch.elapsedMilliseconds / runs;
      // ignore: avoid_print
      print('${difficulty.name}: ${avg.toStringAsFixed(1)} ms avg ($runs runs, ${stopwatch.elapsedMilliseconds} ms total)');
    });
  }
}
