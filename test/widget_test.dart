import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_sudoku/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('opens Sudoku and returns to the saved forest', (tester) async {
    SharedPreferences.setMockInitialValues({
      'forest.completed': 4,
      'forest.levelCount': 40,
      'forest.revealed': ['0', '1', '2', '3'],
    });
    await tester.pumpWidget(const SudokuForestApp());
    await tester.pump();

    await tester.tap(find.byTooltip('Abrir desafio'));
    await tester.pump();
    expect(find.text('Fase 5 · Desafio'), findsOneWidget);

    await tester.tap(find.byTooltip('Voltar à floresta'));
    await tester.pump();
    expect(find.textContaining('CAPÍTULO 1'), findsOneWidget);
    expect(find.text('4 de 10 fases · 4 no total'), findsOneWidget);
  });
}
