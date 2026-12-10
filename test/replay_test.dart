import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_sudoku/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('replays an older chapter without replacing the campaign draft', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final draft = List.filled(81, '5');
    final notes = List.filled(81, '');
    SharedPreferences.setMockInitialValues({
      'forest.completed': 12,
      'forest.levelCount': 40,
      'forest.plays': 0,
      'forest.sessionStarted': true,
      'forest.draftLevel': 12,
      'forest.draftGrid': draft,
      'forest.draftNotes': notes,
    });

    await tester.pumpWidget(const SudokuForestApp());
    await tester.pump();
    expect(find.text('Fase 13 · Desafio'), findsOneWidget);

    await tester.tap(find.byTooltip('Voltar à floresta'));
    await tester.pump();
    await tester.tap(find.byTooltip('Ver níveis'));
    await tester.pump();
    await tester.tap(find.byTooltip('Rejogar fase 1'));
    await tester.pump();

    expect(find.text('Fase 1 · Rejogar'), findsOneWidget);
    expect(find.text('5'), findsWidgets);
    await tester.tap(find.text('Conferir'));
    await tester.pump();
    expect(
      find.text('Preencha todas as casas antes de conferir.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Preencher tudo'));
    await tester.pump();
    await tester.tap(find.text('Conferir'));
    await tester.pump();
    expect(find.text('Você concluiu a fase novamente!'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('forest.completed'), 12);
    expect(prefs.getInt('forest.plays'), 0);
    expect(prefs.getInt('forest.draftLevel'), 12);
    expect(prefs.getStringList('forest.draftGrid'), draft);
    expect(prefs.getStringList('forest.draftNotes'), notes);

    await tester.tap(find.text('Ver níveis'));
    await tester.pump();
    await tester.tap(find.byTooltip('Voltar à floresta'));
    await tester.pump();
    await tester.tap(find.byTooltip('Abrir desafio'));
    await tester.pump();
    expect(find.text('Fase 13 · Desafio'), findsOneWidget);
  });
}
