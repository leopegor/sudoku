import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:projeto_sudoku/main.dart';

void main() {
  testWidgets('opens Sudoku and navigates to the persistent forest view', (tester) async {
    SharedPreferences.setMockInitialValues({'forest.completed': 4, 'forest.revealed': ['0', '1', '2', '3']});
    await tester.pumpWidget(const SudokuForestApp());
    await tester.pumpAndSettle();

    expect(find.text('FASE 5'), findsOneWidget);
    await tester.tap(find.text('Floresta'));
    await tester.pumpAndSettle();

    expect(find.text('Mata que Renasce'), findsOneWidget);
    expect(find.text('CAPÍTULO 2'), findsOneWidget);
    expect(find.textContaining('4 desafios concluídos'), findsOneWidget);
  });
}
