import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:sudoku_app/main.dart';
import 'package:sudoku_app/services/game_service.dart';
import 'package:sudoku_app/services/localization_service.dart';
import 'package:sudoku_app/services/theme_service.dart';

void main() {
  testWidgets('App starts without errors', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => GameService()),
          ChangeNotifierProvider(create: (_) => ThemeService()),
          ChangeNotifierProvider(create: (_) => LocalizationService()),
        ],
        child: const SudokuApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SudokuApp), findsOneWidget);
  });
}
