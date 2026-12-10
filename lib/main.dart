import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ad_mob_service.dart';
import 'forest_painter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SudokuForestApp());
  unawaited(AdMobService.instance.initialize());
}

const _ink = Color(0xffe7e8d9);
const _paper = Color(0xff10171c);
const _leaf = Color(0xffb2bd91);
const _panel = Color(0xff1a252b);
const _line = Color(0xff52616a);
const _gold = Color(0xffc5aa70);

class SudokuForestApp extends StatelessWidget {
  const SudokuForestApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Sudoku da Floresta',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _leaf,
        surface: _panel,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: _paper,
      appBarTheme: const AppBarTheme(
        backgroundColor: _paper,
        foregroundColor: _ink,
        centerTitle: true,
        elevation: 0,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: _panel,
        indicatorColor: Color(0xff34483c),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xff65765a),
          foregroundColor: _ink,
          minimumSize: const Size(0, 42),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _ink,
          side: const BorderSide(color: _line),
          minimumSize: const Size(0, 38),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      useMaterial3: true,
    ),
    home: const ForestGamePage(),
  );
}

class ForestGamePage extends StatefulWidget {
  const ForestGamePage({super.key});
  @override
  State<ForestGamePage> createState() => _ForestGamePageState();
}

class _ForestGamePageState extends State<ForestGamePage> {
  static const _levelCount = 40;
  static const _maxPlays = 5;
  static const _playRefill = Duration(minutes: 30);
  static const _maxAdRefillsPerDay = 2;
  static const _levelOneTutorial =
      'Preencha cada linha, coluna e bloco 3×3 com 1 a 9, sem repetir. '
      'Toque numa casa vazia, escolha um número e use Conferir ao terminar.';
  static const _wisdom = <({String text, String author, String source})>[
    (
      text: 'Todo caminho vasto começa no espaço tranquilo sob seus pés.',
      author: 'Laozi',
      source: 'Tao Te Ching, cap. 64',
    ),
    (
      text: 'Aprender com atenção e refletir com calma firmam o conhecimento.',
      author: 'Confúcio',
      source: 'Analectos, 2.15',
    ),
    (
      text: 'Mantenha a atenção desperta; ela protege o caminho da distração.',
      author: 'Buda',
      source: 'Dhammapada, 21–25',
    ),
    (
      text: 'Este passo, feito com presença, já faz parte do despertar.',
      author: 'Dōgen',
      source: 'Bendōwa',
    ),
    (
      text: 'A água avança sem disputar; ainda assim, encontra passagem.',
      author: 'Laozi',
      source: 'Tao Te Ching',
    ),
    (
      text: 'A prática diária transforma o que parecia distante em habilidade.',
      author: 'Confúcio',
      source: 'Analectos, 1.1',
    ),
    (
      text: 'Com esforço constante, até uma pequena clareza se fortalece.',
      author: 'Buda',
      source: 'Dhammapada, 24–25',
    ),
    (
      text: 'Praticar com sinceridade é viver o caminho no instante presente.',
      author: 'Dōgen',
      source: 'Bendōwa',
    ),
    (
      text: 'A serenidade abre espaço para perceber o próximo passo.',
      author: 'Laozi',
      source: 'Tao Te Ching',
    ),
    (
      text: 'Observe os próprios erros com gentileza e ajuste o rumo.',
      author: 'Confúcio',
      source: 'Analectos',
    ),
    (
      text: 'Dominar a própria mente é cultivar um refúgio interior.',
      author: 'Buda',
      source: 'Dhammapada, 25',
    ),
    (
      text: 'Até uma folha observada com cuidado pode ensinar o caminho.',
      author: 'Dōgen',
      source: 'Bendōwa',
    ),
    (
      text: 'Ceder um instante pode revelar uma passagem que a força não vê.',
      author: 'Laozi',
      source: 'Tao Te Ching',
    ),
    (
      text: 'Uma pergunta sincera abre espaço para um entendimento mais fundo.',
      author: 'Confúcio',
      source: 'Analectos',
    ),
    (
      text: 'A atenção paciente transforma cada escolha em direção.',
      author: 'Buda',
      source: 'Dhammapada, 24',
    ),
    (
      text: 'A quietude se revela quando corpo e mente repousam juntos.',
      author: 'Dōgen',
      source: 'Bendōwa',
    ),
    (
      text: 'Retornar ao simples também é avançar pelo caminho.',
      author: 'Laozi',
      source: 'Tao Te Ching',
    ),
    (
      text: 'Estudo, reflexão e prática fazem o progresso criar raízes.',
      author: 'Confúcio',
      source: 'Analectos, 2.15',
    ),
    (
      text: 'A calma cresce quando a mente permanece desperta.',
      author: 'Buda',
      source: 'Dhammapada, 21–24',
    ),
    (
      text: 'A prática cuidadosa transforma o caminho em experiência viva.',
      author: 'Dōgen',
      source: 'Bendōwa',
    ),
    (
      text: 'O equilíbrio surge quando você permite que cada coisa encontre seu curso.',
      author: 'Laozi',
      source: 'Tao Te Ching',
    ),
    (
      text: 'Revisitar o que aprendeu pode revelar uma nova compreensão.',
      author: 'Confúcio',
      source: 'Analectos, 2.11',
    ),
    (
      text: 'A perseverança mantém acesa a luz da atenção.',
      author: 'Buda',
      source: 'Dhammapada, 25',
    ),
    (
      text: 'Cuide do gesto presente; nele o caminho já se manifesta.',
      author: 'Dōgen',
      source: 'Bendōwa',
    ),
    (
      text: 'A raiz silenciosa sustenta os ramos que se movem ao vento.',
      author: 'Laozi',
      source: 'Tao Te Ching',
    ),
    (
      text: 'A humildade de aprender abre espaço para crescer.',
      author: 'Confúcio',
      source: 'Analectos, 1.8',
    ),
    (
      text: 'A mente treinada encontra clareza mesmo em meio ao ruído.',
      author: 'Buda',
      source: 'Dhammapada',
    ),
    (
      text: 'Cada instante de prática pode ser vivido como um começo.',
      author: 'Dōgen',
      source: 'Bendōwa',
    ),
    (
      text: 'A quietude permite que as formas se organizem naturalmente.',
      author: 'Laozi',
      source: 'Tao Te Ching',
    ),
    (
      text: 'A constância transforma o estudo em parte viva de você.',
      author: 'Confúcio',
      source: 'Analectos, 1.1',
    ),
    (
      text: 'O próximo passo fica mais claro quando a atenção está presente.',
      author: 'Buda',
      source: 'Dhammapada, 21–25',
    ),
    (
      text: 'A paisagem também participa da descoberta.',
      author: 'Dōgen',
      source: 'Bendōwa',
    ),
    (
      text: 'O que parece pequeno também carrega a força de continuar.',
      author: 'Laozi',
      source: 'Tao Te Ching, cap. 64',
    ),
    (
      text: 'Caminhe entre pessoas sábias e sempre haverá algo a aprender.',
      author: 'Confúcio',
      source: 'Analectos, 7.22',
    ),
    (
      text: 'Uma intenção serena dá direção aos seus atos.',
      author: 'Buda',
      source: 'Dhammapada, 1–2',
    ),
    (
      text: 'Volte ao gesto simples e encontre nele uma presença inteira.',
      author: 'Dōgen',
      source: 'Bendōwa',
    ),
    (
      text: 'A flexibilidade encontra passagem onde a rigidez encontra limite.',
      author: 'Laozi',
      source: 'Tao Te Ching, cap. 76',
    ),
    (
      text: 'Reconhecer o que ainda falta aprender também é sabedoria.',
      author: 'Confúcio',
      source: 'Analectos, 2.17',
    ),
    (
      text: 'Com esforço e atenção, você mesmo prepara um lugar firme.',
      author: 'Buda',
      source: 'Dhammapada, 25',
    ),
    (
      text: 'Quando cada gesto é prática, o caminho não está distante.',
      author: 'Dōgen',
      source: 'Bendōwa',
    ),
  ];
  static const _solution = <int>[
    5,
    3,
    4,
    6,
    7,
    8,
    9,
    1,
    2,
    6,
    7,
    2,
    1,
    9,
    5,
    3,
    4,
    8,
    1,
    9,
    8,
    3,
    4,
    2,
    5,
    6,
    7,
    8,
    5,
    9,
    7,
    6,
    1,
    4,
    2,
    3,
    4,
    2,
    6,
    8,
    5,
    3,
    7,
    9,
    1,
    7,
    1,
    3,
    9,
    2,
    4,
    8,
    5,
    6,
    9,
    6,
    1,
    5,
    3,
    7,
    2,
    8,
    4,
    2,
    8,
    7,
    4,
    1,
    9,
    6,
    3,
    5,
    3,
    4,
    5,
    2,
    8,
    6,
    1,
    7,
    9,
  ];
  static const _puzzle = <int>[
    5,
    3,
    0,
    0,
    7,
    0,
    0,
    0,
    0,
    6,
    0,
    0,
    1,
    9,
    5,
    0,
    0,
    0,
    0,
    9,
    8,
    0,
    0,
    0,
    0,
    6,
    0,
    8,
    0,
    0,
    0,
    6,
    0,
    0,
    0,
    3,
    4,
    0,
    0,
    8,
    0,
    3,
    0,
    0,
    1,
    7,
    0,
    0,
    0,
    2,
    0,
    0,
    0,
    6,
    0,
    6,
    0,
    0,
    0,
    0,
    2,
    8,
    0,
    0,
    0,
    0,
    4,
    1,
    9,
    0,
    0,
    5,
    0,
    0,
    0,
    0,
    8,
    0,
    0,
    7,
    9,
  ];

  // The same valid solution is used to build a gentle sequence of stages.
  // Later stages remove more clues while keeping every board solvable.
  bool _isGiven(int source) {
    final stage = _activeLevel ~/ 2;
    final row = source ~/ 9, col = source % 9;
    final baseGiven = _puzzle[source] != 0;
    if (stage == 0) return baseGiven || (row + col) % 3 != 0;
    if (stage == 1) return baseGiven || (row * 2 + col) % 5 == 0;
    if (stage == 2) return baseGiven;
    return baseGiven;
  }

  String get _difficulty => switch (_activeLevel ~/ 2) {
    0 => 'Trilha fácil',
    1 => 'Bosque médio',
    2 => 'Mata avançada',
    _ => 'Floresta expert',
  };

  final List<int> _campaignGrid = List<int>.from(_puzzle);
  final List<Set<int>> _campaignNotes = List.generate(81, (_) => <int>{});
  final Set<int> _revealed = <int>{};
  int _completed = 0;
  int _campaignLevel = 0;
  ({
    int level,
    List<int> grid,
    List<Set<int>> notes,
    bool stageComplete,
    int selected,
    bool noteMode,
    String? message,
  })?
  _replay;
  int get _activeLevel => _replay?.level ?? _campaignLevel;
  List<int> get _grid => _replay?.grid ?? _campaignGrid;
  List<Set<int>> get _notes => _replay?.notes ?? _campaignNotes;
  int _forestChapterView = 0;
  int _selected = -1;
  int _tab = 1;
  int _forestSeed = 0;
  ForestGame? _forestGame;
  (int, int, int, String)? _forestGameSignature;
  final Map<int, Offset> _forestPointers = <int, Offset>{};
  final Map<int, Offset> _forestPointerOrigins = <int, Offset>{};
  double _forestTrackpadStartZoom = 1;
  bool _loaded = false;
  bool _stageComplete = false;
  bool _noteMode = false;
  String? _message;
  int _plays = _maxPlays;
  DateTime? _nextPlayAt;
  bool _sessionStarted = false;
  bool _openingLevel = false;
  bool _rewardInProgress = false;
  int _adRefillsToday = 0;
  Timer? _energyTimer;

  String get _currentMageText => _activeLevel == 0
      ? _levelOneTutorial
      : _wisdom[_activeLevel % _wisdom.length].text;

  @override
  void initState() {
    super.initState();
    _load();
    _energyTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refreshPlays(),
    );
  }

  @override
  void dispose() {
    _energyTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      final savedCompleted = prefs.getInt('forest.completed') ?? 0;
      final savedLevelCount = prefs.getInt('forest.levelCount');
      final migrateOldProgress =
          savedLevelCount == null || savedLevelCount == 20;
      _completed = (migrateOldProgress ? savedCompleted * 2 : savedCompleted)
          .clamp(0, _levelCount)
          .toInt();
      _campaignLevel = _completed.clamp(0, _levelCount - 1).toInt();
      _plays = prefs.getInt('forest.plays') ?? _maxPlays;
      final today = DateTime.now().toIso8601String().substring(0, 10);
      _adRefillsToday = prefs.getString('forest.playAds.day') == today
          ? (prefs.getInt('forest.playAds.count') ?? 0)
          : 0;
      final next = prefs.getString('forest.nextPlayAt');
      _nextPlayAt = next == null ? null : DateTime.tryParse(next)?.toLocal();
      final savedRevealed =
          prefs.getStringList('forest.revealed')?.map(int.parse) ??
          const <int>[];
      if (migrateOldProgress) {
        for (final level in savedRevealed) {
          _revealed
            ..add(level * 2)
            ..add(level * 2 + 1);
        }
      } else {
        _revealed.addAll(savedRevealed);
      }
      _sessionStarted = prefs.getBool('forest.sessionStarted') ?? false;
      if (_sessionStarted) {
        _campaignLevel = prefs.getInt('forest.draftLevel') ?? _campaignLevel;
      }
      _resetBoard();
      if (_sessionStarted) {
        final draft = prefs.getStringList('forest.draftGrid');
        final savedNotes = prefs.getStringList('forest.draftNotes');
        if (draft?.length == 81) {
          for (var i = 0; i < 81; i++) {
            _grid[i] = int.tryParse(draft![i]) ?? _grid[i];
            _notes[i].addAll(
              savedNotes != null && i < savedNotes.length
                  ? savedNotes[i]
                        .split(',')
                        .where((s) => s.isNotEmpty)
                        .map(int.parse)
                  : const <int>[],
            );
          }
          _tab = 0;
        } else {
          _sessionStarted = false;
        }
      }
      _loaded = true;
    });
    await _refreshPlays();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('forest.completed', _completed);
    await prefs.setInt('forest.levelCount', _levelCount);
    await prefs.setStringList(
      'forest.revealed',
      _revealed.map((e) => '$e').toList(),
    );
    await prefs.setInt('forest.plays', _plays);
    if (_nextPlayAt == null) {
      await prefs.remove('forest.nextPlayAt');
    } else {
      await prefs.setString(
        'forest.nextPlayAt',
        _nextPlayAt!.toUtc().toIso8601String(),
      );
    }
    await prefs.setBool('forest.sessionStarted', _sessionStarted);
    if (_sessionStarted) {
      await prefs.setInt('forest.draftLevel', _campaignLevel);
      await prefs.setStringList(
        'forest.draftGrid',
        _campaignGrid.map((v) => '$v').toList(),
      );
      await prefs.setStringList(
        'forest.draftNotes',
        _campaignNotes.map((n) => n.join(',')).toList(),
      );
    } else {
      await prefs.remove('forest.draftGrid');
      await prefs.remove('forest.draftNotes');
    }
  }

  Future<void> _refreshPlays() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    while (_plays < _maxPlays &&
        _nextPlayAt != null &&
        !now.isBefore(_nextPlayAt!)) {
      _plays++;
      _nextPlayAt = _plays < _maxPlays ? _nextPlayAt!.add(_playRefill) : null;
    }
    if (_plays >= _maxPlays) _nextPlayAt = null;
    if (mounted) setState(() {});
    await prefs.setInt('forest.plays', _plays);
    if (_nextPlayAt == null) {
      await prefs.remove('forest.nextPlayAt');
    } else {
      await prefs.setString(
        'forest.nextPlayAt',
        _nextPlayAt!.toUtc().toIso8601String(),
      );
    }
  }

  Future<bool> _spendPlay() async {
    await _refreshPlays();
    if (_plays <= 0) return false;
    setState(() {
      _plays--;
      _nextPlayAt ??= DateTime.now().add(_playRefill);
    });
    await _save();
    return true;
  }

  String get _playCountdown {
    if (_plays >= _maxPlays || _nextPlayAt == null) return 'completo';
    final left = _nextPlayAt!.difference(DateTime.now());
    final minutes = math.max(0, left.inMinutes);
    return '${minutes ~/ 60}h ${minutes % 60}m';
  }

  Future<void> _showPlaysDialog({bool hint = false}) async {
    await _refreshPlays();
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xff1b2922),
          title: Text(hint ? 'Suas jogadas acabaram' : 'Jogadas da floresta'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('⚡ $_plays/$_maxPlays jogadas disponíveis'),
              const SizedBox(height: 8),
              Text(
                _plays >= _maxPlays
                    ? 'Todas as jogadas estão prontas.'
                    : 'Próxima jogada em $_playCountdown.',
              ),
              if (_plays == 0) ...[
                const SizedBox(height: 14),
                const Text(
                  'Assista ao anúncio completo para receber 1 jogada. Limite: 2 por dia.',
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<bool>(
                  valueListenable: AdMobService.instance.playRefillReady,
                  builder: (context, ready, _) => FilledButton.icon(
                    onPressed:
                        ready &&
                            !_rewardInProgress &&
                            _adRefillsToday < _maxAdRefillsPerDay
                        ? () async {
                            setDialogState(() => _rewardInProgress = true);
                            final earned = await AdMobService.instance
                                .showRewarded(RewardedPlacement.playRefill);
                            if (!mounted) return;
                            if (earned) {
                              await _grantAdPlay();
                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext);
                              }
                            } else {
                              setDialogState(() => _rewardInProgress = false);
                            }
                          }
                        : null,
                    icon: const Icon(Icons.play_circle_outline),
                    label: Text(
                      _rewardInProgress
                          ? 'Carregando…'
                          : _adRefillsToday >= _maxAdRefillsPerDay
                          ? 'Limite diário atingido'
                          : ready
                          ? 'Assistir anúncio · +1 jogada'
                          : 'Anúncio carregando…',
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Fechar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _grantAdPlay() async {
    final prefs = await SharedPreferences.getInstance();
    final day = DateTime.now().toIso8601String().substring(0, 10);
    final savedDay = prefs.getString('forest.playAds.day');
    final count = savedDay == day
        ? (prefs.getInt('forest.playAds.count') ?? 0)
        : 0;
    if (count >= _maxAdRefillsPerDay) {
      if (mounted) {
        setState(
          () => _message = 'Você já recebeu 2 jogadas por anúncio hoje.',
        );
      }
      return;
    }
    setState(() {
      _plays = math.min(_maxPlays, _plays + 1);
      if (_plays == _maxPlays) _nextPlayAt = null;
    });
    await prefs.setString('forest.playAds.day', day);
    await prefs.setInt('forest.playAds.count', count + 1);
    _adRefillsToday = count + 1;
    await _save();
  }

  void _enter(int n) {
    if (_stageComplete) return;
    if (_selected < 0) return;
    if (_isGiven(_sourceIndex(_selected))) return;
    if (_noteMode && n != 0 && _grid[_selected] != 0) {
      setState(() => _message = 'Apague o número para anotar nesta casa.');
      return;
    }
    setState(() {
      if (_noteMode && n != 0) {
        if (!_notes[_selected].add(n)) _notes[_selected].remove(n);
        _message = null;
        return;
      }
      _grid[_selected] = n;
      if (n != 0) _notes[_selected].clear();
      _message = null;
    });
    if (_replay == null) unawaited(_save());
  }

  Future<void> _requestHintWithAd() async {
    if (_stageComplete) return;
    final target = _selected;
    if (target < 0 || _grid[target] != 0 || _isGiven(_sourceIndex(target))) {
      setState(
        () => _message = 'Selecione uma casa vazia para ver as possibilidades.',
      );
      return;
    }
    final earned = await AdMobService.instance.showRewarded(
      RewardedPlacement.hint,
    );
    if (!mounted) return;
    if (!earned) {
      setState(
        () =>
            _message = 'A dica só é liberada após concluir o anúncio premiado.',
      );
      return;
    }
    _applyCandidateHint(target);
  }

  void _applyCandidateHint(int target) {
    if (_stageComplete || target < 0 || _grid[target] != 0) return;
    final candidates = _candidatesFor(target);
    setState(() {
      _notes[target]
        ..clear()
        ..addAll(candidates);
      _message = candidates.isEmpty
          ? 'Nenhuma possibilidade disponível nesta casa.'
          : 'Possibilidades anotadas: ${candidates.join(', ')}.';
    });
    if (_replay == null) unawaited(_save());
  }

  void _fillBoardForDevelopment() {
    if (_stageComplete) return;
    setState(() {
      for (var i = 0; i < 81; i++) {
        _grid[i] = _stageValue(i);
        _notes[i].clear();
      }
      _noteMode = false;
      _message =
          'Grade preenchida para teste. Toque em Conferir para concluir.';
    });
  }

  Set<int> _candidatesFor(int index) {
    final row = index ~/ 9;
    final column = index % 9;
    final excluded = <int>{};

    for (var i = 0; i < 9; i++) {
      final rowValue = _grid[row * 9 + i];
      final columnValue = _grid[i * 9 + column];
      if (rowValue != 0) excluded.add(rowValue);
      if (columnValue != 0) excluded.add(columnValue);
    }

    final boxTop = (row ~/ 3) * 3;
    final boxLeft = (column ~/ 3) * 3;
    for (var boxRow = boxTop; boxRow < boxTop + 3; boxRow++) {
      for (var boxColumn = boxLeft; boxColumn < boxLeft + 3; boxColumn++) {
        final value = _grid[boxRow * 9 + boxColumn];
        if (value != 0) excluded.add(value);
      }
    }

    return <int>{1, 2, 3, 4, 5, 6, 7, 8, 9}..removeAll(excluded);
  }

  int _sourceIndex(int index) {
    final row = index ~/ 9;
    final column = index % 9;
    final sourceRow =
        (((row ~/ 3 + _activeLevel) % 3) * 3) + ((row % 3 + _activeLevel) % 3);
    final sourceColumn =
        (((column ~/ 3 + _activeLevel * 2) % 3) * 3) +
        ((column % 3 + _activeLevel) % 3);
    return sourceRow * 9 + sourceColumn;
  }

  int _stageValue(int i) =>
      ((_solution[_sourceIndex(i)] - 1 + _activeLevel) % 9) + 1;

  void _resetBoard() {
    for (var i = 0; i < 81; i++) {
      _grid[i] = _isGiven(_sourceIndex(i)) ? _stageValue(i) : 0;
      _notes[i].clear();
    }
    _selected = -1;
    _noteMode = false;
    _stageComplete = false;
    _message = null;
  }

  void _closeLevelPanel({int tab = 1}) {
    setState(() {
      final replay = _replay;
      if (replay != null) {
        _stageComplete = replay.stageComplete;
        _selected = replay.selected;
        _noteMode = replay.noteMode;
        _message = replay.message;
        _replay = null;
      }
      _tab = tab;
    });
  }

  Future<void> _openLevel(int level, {bool restart = false}) async {
    if (_openingLevel ||
        level < 0 ||
        level >= _levelCount ||
        level > _completed) {
      return;
    }
    if (level < _completed) {
      setState(() {
        _replay = (
          level: level,
          grid: List.filled(81, 0),
          notes: List.generate(81, (_) => <int>{}),
          stageComplete: _stageComplete,
          selected: _selected,
          noteMode: _noteMode,
          message: _message,
        );
        _resetBoard();
        _tab = 0;
      });
      return;
    }
    final resuming = _sessionStarted && _campaignLevel == level && !restart;
    if (resuming) {
      setState(() => _tab = 0);
      return;
    }
    if (!_stageComplete && _sessionStarted && _activeLevel != level) {
      setState(
        () => _message =
            'Conclua ou abandone a fase atual antes de iniciar outra.',
      );
      return;
    }
    _openingLevel = true;
    try {
      if (!await _spendPlay()) {
        if (mounted) await _showPlaysDialog();
        return;
      }
      if (!mounted) return;
      setState(() {
        _campaignLevel = level;
        _resetBoard();
        _sessionStarted = true;
        _message = restart
            ? 'Fase reiniciada. Respire e tente novamente.'
            : null;
        _tab = 0;
      });
      await _save();
    } finally {
      _openingLevel = false;
    }
  }

  Future<void> _check() async {
    if (_stageComplete) return;
    if (_grid.contains(0)) {
      setState(() => _message = 'Preencha todas as casas antes de conferir.');
      return;
    }
    if (_grid.asMap().entries.any((e) => e.value != _stageValue(e.key))) {
      if (_replay != null) {
        setState(() => _message = 'Ainda há números para revisar.');
        return;
      }
      if (!await _spendPlay()) {
        await _showPlaysDialog();
        return;
      }
      setState(
        () => _message =
            'Ainda há números para revisar. Uma jogada foi consumida.',
      );
      return;
    }
    if (_replay != null) {
      setState(() {
        _stageComplete = true;
        _message = 'Você concluiu a fase novamente!';
      });
      return;
    }
    if (_revealed.contains(_activeLevel)) {
      setState(() {
        _stageComplete = true;
        _sessionStarted = false;
        _message = 'Esta fase já foi concluída. O progresso da floresta foi preservado.';
      });
      await _save();
      return;
    }
    final previousChapter = ForestProgression.chapterFor(_completed);
    setState(() {
      _revealed.add(_activeLevel);
      _completed = math.max(_completed, _activeLevel + 1);
      if (_forestChapterView == previousChapter &&
          ForestProgression.chapterFor(_completed) != previousChapter) {
        _forestChapterView = 0;
      }
      _stageComplete = true;
      _sessionStarted = false;
      _message = 'Desafio concluído! Uma nova vida chegou à floresta.';
    });
    await _save();
  }

  void _newChallenge() {
    if (_replay != null || _completed == _levelCount) {
      _closeLevelPanel(tab: 2);
      return;
    }
    unawaited(_openLevel(_completed));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: !_loaded
        ? const Center(child: CircularProgressIndicator())
        : SafeArea(child: _buildForest()),
  );

  Widget _buildSudoku() => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= 700;
      final header = Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'FASE ${_activeLevel + 1}  ·  $_difficulty',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _leaf,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .6,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Toque numa casa vazia e escolha um número.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Color(0xffc7c8b4), fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _line),
            ),
            child: Text(
              '$_completed ✦',
              style: const TextStyle(color: _gold, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      );
      if (wide) {
        final size = math
            .min(box.maxHeight - 88, box.maxWidth - 360)
            .clamp(150.0, 540.0)
            .toDouble();
        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              header,
              const SizedBox(height: 6),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox.square(dimension: size, child: _board()),
                    const SizedBox(width: 24),
                    SizedBox(width: 280, child: _sudokuControls(compact: true)),
                  ],
                ),
              ),
            ],
          ),
        );
      }
      final maxBoard = math
          .min(box.maxWidth - 24, box.maxHeight - (kDebugMode ? 338 : 300))
          .clamp(0.0, 520.0)
          .toDouble();
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        child: Column(
          children: [
            header,
            const SizedBox(height: 4),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: maxBoard,
                      maxHeight: maxBoard,
                    ),
                    child: _board(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            _sudokuControls(compact: true),
          ],
        ),
      );
    },
  );

  Widget _sudokuControls({bool compact = false}) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        height: 96,
        child: Row(
          children: [
            Image.asset(
              'assets/images/forest/mage.png',
              width: 72,
              height: 96,
              filterQuality: FilterQuality.none,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Center(
                child: CustomPaint(
                  painter: const _MageSpeechBubblePainter(),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
                    child: Text(
                      _currentMageText,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xff343126),
                        fontSize: 11,
                        height: 1.15,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 6),
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _noteMode ? Icons.edit_note : Icons.touch_app_outlined,
              color: _noteMode ? _gold : _leaf,
              size: 15,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                _noteMode
                    ? 'LÁPIS · toque nos números para marcar ou remover'
                    : 'ESCOLHA UM NÚMERO',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _noteMode ? _gold : _leaf,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .6,
                ),
              ),
            ),
          ],
        ),
      ),
      Row(
        children: [
          for (var n = 1; n <= 9; n++)
            Expanded(child: _digitButton(n, compact)),
        ],
      ),
      const SizedBox(height: 6),
      Row(
        children: [
          Expanded(
            child: SizedBox(
              height: compact ? 38 : 46,
              child: FilledButton.icon(
                onPressed: _stageComplete ? null : _check,
                icon: const Icon(Icons.auto_awesome, size: 17),
                label: Text(_stageComplete ? 'Concluído' : 'Conferir'),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: compact ? 38 : 46,
              child: Tooltip(
                message: 'Assista ao anúncio premiado para anotar as possibilidades da casa selecionada',
                child: ValueListenableBuilder<bool>(
                  valueListenable: AdMobService.instance.hintReady,
                  builder: (context, ready, _) => FilledButton.icon(
                    onPressed: _stageComplete || !ready
                        ? null
                        : _requestHintWithAd,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xffe2bf69),
                      foregroundColor: const Color(0xff30291d),
                      disabledBackgroundColor: const Color(0xff776c52),
                      disabledForegroundColor: const Color(0xffd8d0bd),
                      elevation: 3,
                      shadowColor: const Color(0x88775b25),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: const BorderSide(color: Color(0xffffe6a0)),
                      ),
                    ),
                    icon: const Icon(Icons.lightbulb, size: 17),
                    label: Text(
                      ready ? 'Ver anúncio · Dica' : 'Dica · anúncio…',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 5),
      Row(
        children: [
          Expanded(
            child: SizedBox(
              height: compact ? 36 : 42,
              child: Tooltip(
                message: _noteMode
                    ? 'Desativar anotações a lápis'
                    : 'Ativar anotações a lápis',
                child: OutlinedButton.icon(
                  onPressed: _stageComplete
                      ? null
                      : () => setState(() => _noteMode = !_noteMode),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _noteMode ? _gold : _ink,
                    side: BorderSide(
                      color: _noteMode ? _gold : const Color(0xff68746a),
                      width: _noteMode ? 1.5 : 1,
                    ),
                    backgroundColor: _noteMode
                        ? const Color(0xff384b37)
                        : const Color(0xff202d28),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  icon: const Icon(Icons.edit_note, size: 18),
                  label: Text(_noteMode ? 'Anotando' : 'Anotar'),
                ),
              ),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: SizedBox(
              height: compact ? 36 : 42,
              child: OutlinedButton.icon(
                onPressed: _stageComplete ? _newChallenge : () => _enter(0),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _stageComplete ? _gold : _ink,
                  side: BorderSide(
                    color: _stageComplete ? _gold : const Color(0xff68746a),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                icon: Icon(
                  _stageComplete
                      ? Icons.navigate_next
                      : Icons.backspace_outlined,
                  size: 17,
                ),
                label: Text(
                  !_stageComplete
                      ? 'Apagar'
                      : _replay != null || _completed == _levelCount
                      ? 'Ver níveis'
                      : 'Próxima fase',
                ),
              ),
            ),
          ),
        ],
      ),
      if (kDebugMode) ...[
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          height: compact ? 32 : 36,
          child: Tooltip(
            message: 'Preenche a solução para testar a conclusão da fase.',
            child: OutlinedButton.icon(
              onPressed: _stageComplete ? null : _fillBoardForDevelopment,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xffc1b08a),
                disabledForegroundColor: const Color(0xff85877a),
                side: const BorderSide(color: Color(0xff756747)),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              icon: const Icon(Icons.auto_fix_high, size: 16),
              label: const Text('Preencher tudo'),
            ),
          ),
        ),
      ],
      if (_message != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            _message!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _leaf, fontSize: 11),
          ),
        ),
    ],
  );

  Widget _digitButton(int n, bool compact) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: SizedBox(
      height: compact ? 39 : 48,
      child: OutlinedButton(
        onPressed: _stageComplete ? null : () => _enter(n),
        child: Text(
          '$n',
          style: TextStyle(
            fontSize: compact ? 15 : 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );

  Widget _board() => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: _gold, width: 1.5),
      color: _panel,
      borderRadius: BorderRadius.circular(4),
      boxShadow: const [
        BoxShadow(
          color: Color(0x44000000),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 9,
      ),
      itemCount: 81,
      itemBuilder: (context, i) {
        final row = i ~/ 9, col = i % 9;
        final fixed = _isGiven(_sourceIndex(i));
        final selectedValue = _selected < 0 ? 0 : _grid[_selected];
        final related =
            _selected >= 0 &&
            (_selected ~/ 9 == row ||
                _selected % 9 == col ||
                (selectedValue != 0 && _grid[i] == selectedValue));
        return GestureDetector(
          onTap: fixed || _stageComplete
              ? null
              : () => setState(() => _selected = i),
          child: Container(
            decoration: BoxDecoration(
              color: _selected == i
                  ? const Color(0xff5c6247)
                  : related
                  ? const Color(0xff293a33)
                  : null,
              border: Border(
                left: BorderSide(
                  color: col == 0 ? _gold : _line,
                  width: col == 0 ? 1.2 : .8,
                ),
                top: BorderSide(
                  color: row == 0 ? _gold : _line,
                  width: row == 0 ? 1.2 : .8,
                ),
                right: BorderSide(
                  color: col == 8 ? _gold : (col % 3 == 2 ? _gold : _line),
                  width: col == 8 || col % 3 == 2 ? 1.2 : .8,
                ),
                bottom: BorderSide(
                  color: row == 8 ? _gold : (row % 3 == 2 ? _gold : _line),
                  width: row == 8 || row % 3 == 2 ? 1.2 : .8,
                ),
              ),
            ),
            alignment: Alignment.center,
            child: _grid[i] != 0
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${_grid[i]}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: fixed ? FontWeight.w800 : FontWeight.w500,
                        color: fixed ? _ink : _leaf,
                      ),
                    ),
                  )
                : CustomPaint(
                    size: Size.infinite,
                    painter: _CellNotesPainter(Set<int>.of(_notes[i])),
                  ),
          ),
        );
      },
    ),
  );

  Widget _buildForest() {
    final currentChapter = ForestProgression.chapterFor(_completed);
    final chapter = _forestChapterView == 0
        ? currentChapter
        : _forestChapterView;
    final isPastChapter = chapter < currentChapter;
    final localStage = isPastChapter
        ? 10
        : ForestProgression.chapterStage(_completed).clamp(0, 10).toInt();
    final progress = isPastChapter
        ? 1.0
        : ForestProgression.chapterProgress(_completed);
    const chapters = [
      'Clareira do Sussurro',
      'Bosque das Lanternas',
      'Vale das Brumas',
      'Santuário Lunar',
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final mapScale =
            math.max(box.maxWidth / 320, box.maxHeight / 224) * 1.12;
        final mapWidth = 320 * mapScale;
        final mapHeight = 224 * mapScale;
        final game = _forestGameFor(chapter, localStage);
        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: (box.maxWidth - mapWidth) / 2,
              top: (box.maxHeight - mapHeight) / 2,
              width: mapWidth,
              height: mapHeight,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (event) => _trackForestPointerDown(event),
                onPointerMove: (event) =>
                    _moveForestPointer(event, game: game, mapScale: mapScale),
                onPointerPanZoomStart: (_) {
                  _forestTrackpadStartZoom = game.camera.viewfinder.zoom;
                },
                onPointerPanZoomUpdate: (event) => _panZoomForestPointer(
                  event,
                  game: game,
                  mapScale: mapScale,
                ),
                onPointerSignal: (event) =>
                    _scrollForestPointer(event, game: game, mapScale: mapScale),
                onPointerUp: (event) => _trackForestPointerUp(
                  event,
                  game: game,
                  mapScale: mapScale,
                  mapWidth: mapWidth,
                  mapHeight: mapHeight,
                ),
                onPointerCancel: (event) => _removeForestPointer(event.pointer),
                child: _forestScene(game),
              ),
            ),
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xdd171d19),
                      Colors.transparent,
                      Colors.transparent,
                      const Color(0xaa171d19),
                    ],
                    stops: const [0, 0.25, 0.76, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: _forestPanel(
                    padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            const Text(
                              '✦',
                              style: TextStyle(color: _gold, fontSize: 22),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    chapters[chapter - 1],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _ink,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'CAPÍTULO $chapter${isPastChapter ? ' · ARQUIVO' : ''}  ·  $_completed/40 sementes',
                                    style: const TextStyle(
                                      color: _leaf,
                                      fontSize: 10,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            _forestActionControl(
                              tooltip: 'Gerar outra floresta',
                              icon: Icons.shuffle,
                              onTap: _regenerateForest,
                            ),
                            const SizedBox(width: 4),
                            _forestActionControl(
                              tooltip: 'Abrir desafio',
                              icon: Icons.grid_3x3,
                              onTap: () => setState(() => _tab = 0),
                            ),
                            const SizedBox(width: 4),
                            _forestActionControl(
                              tooltip: 'Ver níveis',
                              icon: Icons.auto_awesome_mosaic_outlined,
                              onTap: () => setState(() => _tab = 2),
                            ),
                            ValueListenableBuilder<bool>(
                              valueListenable:
                                  AdMobService.instance.privacyOptionsRequired,
                              builder: (context, required, _) => required
                                  ? _forestActionControl(
                                      tooltip: 'Privacidade dos anúncios',
                                      icon: Icons.privacy_tip_outlined,
                                      onTap: () => AdMobService.instance
                                          .showPrivacyOptions(),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            for (var i = 1; i <= 4; i++)
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: i == 4 ? 0 : 6,
                                  ),
                                  child: _forestChapterButton(
                                    i,
                                    currentChapter,
                                    chapter,
                                    chapters[i - 1],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: _forestPanel(
                    padding: const EdgeInsets.fromLTRB(14, 10, 8, 8),
                    child: Row(
                      children: [
                        const Text(
                          '❧',
                          style: TextStyle(color: _leaf, fontSize: 22),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _forestGrowthMeter(progress),
                              const SizedBox(height: 4),
                              InkWell(
                                onTap: () => _showPlaysDialog(),
                                child: Text(
                                  '⚡ $_plays/$_maxPlays jogadas  ·  ${_plays >= _maxPlays ? 'completo' : 'próxima em $_playCountdown'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xffffd77f),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                isPastChapter
                                    ? 'Capítulo florescido · 10 de 10 fases'
                                    : '$localStage de 10 fases · $_completed no total',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _ink,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        _forestActionControl(
                          tooltip: 'Centralizar mapa',
                          icon: Icons.center_focus_strong,
                          onTap: _resetForestView,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 18,
              bottom: 86,
              child: IgnorePointer(
                child: Text(
                  '✧  Toque num nível para jogar · arraste e pinça para explorar  ✧',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 10,
                    shadows: [Shadow(color: Color(0xcc10140f), blurRadius: 7)],
                  ),
                ),
              ),
            ),
            if (_tab != 1) ...[
              const Positioned.fill(
                child: ModalBarrier(
                  color: Color(0xb8000000),
                  dismissible: false,
                ),
              ),
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, overlayBox) {
                    final panelWidth = math.min(
                      overlayBox.maxWidth - 24,
                      820.0,
                    );
                    final panelHeight = math.min(
                      overlayBox.maxHeight - 24,
                      820.0,
                    );
                    return Center(
                      child: Container(
                        width: panelWidth,
                        height: panelHeight,
                        decoration: BoxDecoration(
                          color: const Color(0xff18231f),
                          border: Border.all(
                            color: const Color(0xffa78a55),
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xcc000000),
                              blurRadius: 24,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                              child: Row(
                                children: [
                                  const Text(
                                    '✦',
                                    style: TextStyle(color: _gold),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _tab == 0
                                          ? 'Fase ${_activeLevel + 1} · ${_replay == null ? 'Desafio' : 'Rejogar'}'
                                          : 'Livro de fases',
                                      style: const TextStyle(
                                        color: _ink,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Voltar à floresta',
                                    onPressed: () => _closeLevelPanel(),
                                    icon: const Icon(Icons.close, color: _gold),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1, color: Color(0xff6f6045)),
                            Expanded(
                              child: _tab == 0
                                  ? _buildSudoku()
                                  : _buildLevels(),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _forestPanel({required Widget child, required EdgeInsets padding}) =>
      CustomPaint(
        painter: const _WoodenPlaquePainter(),
        child: Padding(padding: padding, child: child),
      );

  Widget _forestActionControl({
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
  }) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      label: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox.square(
          dimension: 38,
          child: CustomPaint(
            painter: const _WaystonePainter(selected: true),
            child: Center(child: Icon(icon, color: _gold, size: 18)),
          ),
        ),
      ),
    ),
  );

  Widget _forestGrowthMeter(double progress) => SizedBox(
    height: 12,
    child: CustomPaint(painter: _GrowthMeterPainter(progress)),
  );

  void _resetForestView() {
    _forestPointers.clear();
    _forestPointerOrigins.clear();
    final currentChapter = ForestProgression.chapterFor(_completed);
    final selectedChapter = _forestChapterView == 0
        ? currentChapter
        : _forestChapterView;
    if (selectedChapter == currentChapter) {
      _forestGame?.centerOnPlayer();
      return;
    }
    final viewfinder = _forestGame?.camera.viewfinder;
    if (viewfinder == null) return;
    viewfinder.position = viewfinder.position.clone()
      ..x = 0
      ..y = 304;
    viewfinder.zoom = ForestGame.minimumZoom;
  }

  void _centerForestOnPlayerIfCurrent() {
    final currentChapter = ForestProgression.chapterFor(_completed);
    final selectedChapter = _forestChapterView == 0
        ? currentChapter
        : _forestChapterView;
    if (selectedChapter == currentChapter) _forestGame?.centerOnPlayer();
  }

  void _trackForestPointerDown(PointerDownEvent event) {
    _forestPointers[event.pointer] = event.localPosition;
    _forestPointerOrigins[event.pointer] = event.localPosition;
  }

  void _trackForestPointerUp(
    PointerUpEvent event, {
    required ForestGame game,
    required double mapScale,
    required double mapWidth,
    required double mapHeight,
  }) {
    final origin = _forestPointerOrigins.remove(event.pointer);
    final wasSinglePointer = _forestPointers.length == 1;
    _forestPointers.remove(event.pointer);
    if (origin == null ||
        !wasSinglePointer ||
        (event.localPosition - origin).distance > 10) {
      return;
    }
    _activateForestLevel(
      event.localPosition,
      game: game,
      mapScale: mapScale,
      mapWidth: mapWidth,
      mapHeight: mapHeight,
    );
  }

  void _removeForestPointer(int pointer) {
    _forestPointers.remove(pointer);
    _forestPointerOrigins.remove(pointer);
  }

  void _activateForestLevel(
    Offset mapPosition, {
    required ForestGame game,
    required double mapScale,
    required double mapWidth,
    required double mapHeight,
  }) {
    final viewfinder = game.camera.viewfinder;
    final worldPixels = mapScale * viewfinder.zoom;
    final worldX =
        viewfinder.position.x + (mapPosition.dx - mapWidth / 2) / worldPixels;
    final worldY =
        viewfinder.position.y + (mapPosition.dy - mapHeight / 2) / worldPixels;
    final nextChapter = game.chapterGateAt(worldX, worldY);
    if (nextChapter != null) {
      if (nextChapter <= ForestProgression.chapterFor(_completed)) {
        setState(() => _forestChapterView = nextChapter);
      }
      return;
    }
    final levelNumber = game.levelAt(worldX, worldY);
    if (levelNumber == null || levelNumber - 1 > _completed) return;
    _openLevel(levelNumber - 1);
  }

  void _moveForestPointer(
    PointerMoveEvent event, {
    required ForestGame game,
    required double mapScale,
  }) {
    final previous = Map<int, Offset>.of(_forestPointers);
    final oldPosition = previous[event.pointer];
    if (oldPosition == null) return;
    _forestPointers[event.pointer] = event.localPosition;

    var delta = event.localPosition - oldPosition;
    final previousIds = previous.keys.take(2).toList();
    if (previousIds.length >= 2) {
      final firstBefore = previous[previousIds[0]]!;
      final secondBefore = previous[previousIds[1]]!;
      final firstAfter = _forestPointers[previousIds[0]]!;
      final secondAfter = _forestPointers[previousIds[1]]!;
      final oldCenter = (firstBefore + secondBefore) / 2;
      final newCenter = (firstAfter + secondAfter) / 2;
      delta = newCenter - oldCenter;
      final oldDistance = (firstBefore - secondBefore).distance;
      final newDistance = (firstAfter - secondAfter).distance;
      if (oldDistance > 0) {
        final viewfinder = game.camera.viewfinder;
        viewfinder.zoom = (viewfinder.zoom * newDistance / oldDistance)
            .clamp(0.55, 3.0)
            .toDouble();
      }
    }

    final viewfinder = game.camera.viewfinder;
    final worldPixels = mapScale * viewfinder.zoom;
    final position = viewfinder.position.clone()
      ..x -= delta.dx / worldPixels
      ..y -= delta.dy / worldPixels;
    viewfinder.position = position;
  }

  void _scrollForestPointer(
    PointerSignalEvent event, {
    required ForestGame game,
    required double mapScale,
  }) {
    if (event is! PointerScrollEvent) return;
    final viewfinder = game.camera.viewfinder;
    final worldPixels = mapScale * viewfinder.zoom;
    final zoom = (viewfinder.zoom * math.exp(-event.scrollDelta.dy * 0.0015))
        .clamp(0.55, 3.0)
        .toDouble();
    viewfinder.zoom = zoom;
    final position = viewfinder.position.clone()
      ..x += event.scrollDelta.dx / worldPixels;
    viewfinder.position = position;
  }

  void _panZoomForestPointer(
    PointerPanZoomUpdateEvent event, {
    required ForestGame game,
    required double mapScale,
  }) {
    final viewfinder = game.camera.viewfinder;
    viewfinder.zoom = (_forestTrackpadStartZoom * event.scale)
        .clamp(0.55, 3.0)
        .toDouble();
    final worldPixels = mapScale * viewfinder.zoom;
    final position = viewfinder.position.clone()
      ..x -= event.panDelta.dx / worldPixels
      ..y -= event.panDelta.dy / worldPixels;
    viewfinder.position = position;
  }

  void _regenerateForest() {
    final nextSeed = math.Random().nextInt(0x7fffffff);
    setState(() {
      _forestSeed = nextSeed == _forestSeed ? nextSeed + 1 : nextSeed;
      _forestGame = null;
      _forestGameSignature = null;
    });
  }

  ForestGame _forestGameFor(int chapter, int stage) {
    final phrase = _currentMageText;
    final signature = (chapter, stage, _forestSeed, phrase);
    if (_forestGame == null || _forestGameSignature != signature) {
      _forestGame = ForestGame(
        completed: _completed,
        phrase: phrase,
        chapterOverride: chapter,
        stageOverride: stage,
        seed: _forestSeed,
      );
      if (chapter == ForestProgression.chapterFor(_completed)) {
        _forestGame!.centerOnPlayer();
      } else {
        _forestGame!.camera.viewfinder.position =
            _forestGame!.camera.viewfinder.position.clone()..y = 304;
      }
      _forestGame!.camera.viewfinder.zoom = ForestGame.minimumZoom;
      _forestGameSignature = signature;
    }
    return _forestGame!;
  }

  Widget _forestChapterButton(
    int chapter,
    int currentChapter,
    int selectedChapter,
    String name,
  ) {
    final unlocked = chapter <= currentChapter;
    final selected = chapter == selectedChapter;
    return Tooltip(
      message: unlocked ? 'Ver $name' : '$name ainda não descoberta',
      child: Semantics(
        button: true,
        enabled: unlocked,
        label: name,
        child: SizedBox(
          height: 32,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: unlocked
                ? () {
                    setState(() => _forestChapterView = chapter);
                    if (chapter == currentChapter) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _centerForestOnPlayerIfCurrent();
                      });
                    }
                  }
                : null,
            child: CustomPaint(
              painter: _WaystonePainter(
                selected: selected,
                disabled: !unlocked,
              ),
              child: Center(
                child: unlocked
                    ? Text(
                        '$chapter',
                        style: TextStyle(
                          color: selected ? _gold : _leaf,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      )
                    : const Icon(
                        Icons.lock_outline,
                        size: 13,
                        color: Color(0xff817966),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _forestScene(ForestGame game) =>
      GameWidget(key: ObjectKey(game), game: game);

  Widget _buildLevels() => LayoutBuilder(
    builder: (context, box) {
      const chapterNames = [
        'Clareira do Sussurro',
        'Bosque das Lanternas',
        'Vale das Brumas',
        'Santuário Lunar',
      ];
      final levelsPerRow = box.maxWidth >= 760 && box.maxHeight < 520 ? 10 : 5;
      const tileHeight = 44.0;
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Mapa dos níveis',
              style: TextStyle(
                color: _ink,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$_completed de $_levelCount fases concluídas. Toque em uma para rejogar.',
              style: const TextStyle(color: _leaf, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: ListView(
                children: [
                  for (var chapter = 0; chapter < 4; chapter++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'CAPÍTULO ${chapter + 1}  ·  ${chapterNames[chapter]}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _gold,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Icon(
                                _completed >= (chapter + 1) * 10
                                    ? Icons.check_circle_outline
                                    : _completed >= chapter * 10
                                    ? Icons.auto_awesome
                                    : Icons.lock_outline,
                                size: 15,
                                color: _completed >= chapter * 10
                                    ? _leaf
                                    : _line,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          for (
                            var row = 0;
                            row < 10 ~/ levelsPerRow;
                            row++
                          ) ...[
                            SizedBox(
                              height: tileHeight,
                              child: Row(
                                children: [
                                  for (
                                    var column = 0;
                                    column < levelsPerRow;
                                    column++
                                  )
                                    Expanded(
                                      child: Padding(
                                        padding: EdgeInsets.only(
                                          right: column == levelsPerRow - 1
                                              ? 0
                                              : 5,
                                        ),
                                        child: _levelTile(
                                          chapter * 10 +
                                              row * levelsPerRow +
                                              column,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (row < 10 ~/ levelsPerRow - 1)
                              const SizedBox(height: 4),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _levelTile(int index) {
    final unlocked = index <= _completed;
    final done = index < _completed;
    final current = index == _activeLevel;
    return Container(
      decoration: BoxDecoration(
        color: current ? const Color(0xff293a33) : _panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: current ? _gold : _line,
          width: current ? 1.3 : .8,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Tooltip(
              message: done ? 'Rejogar fase ${index + 1}' : 'Fase ${index + 1}',
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: unlocked ? () => _openLevel(index) : null,
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: done
                          ? _leaf
                          : unlocked
                          ? _ink
                          : _line,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (!done)
            IconButton(
              tooltip: unlocked
                  ? 'Reiniciar nível ${index + 1}'
                  : 'Nível bloqueado',
              onPressed: unlocked
                  ? () => _openLevel(index, restart: true)
                  : null,
              visualDensity: VisualDensity.compact,
              iconSize: 17,
              color: _gold,
              disabledColor: _line,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 28, height: 30),
              icon: const Icon(Icons.restart_alt),
            ),
        ],
      ),
    );
  }
}

class _CellNotesPainter extends CustomPainter {
  const _CellNotesPainter(this.notes);

  final Set<int> notes;

  @override
  void paint(Canvas canvas, Size size) {
    if (notes.isEmpty || size.isEmpty) return;
    final cellWidth = size.width / 3;
    final cellHeight = size.height / 3;
    final fontSize = math.min(cellWidth, cellHeight) * .68;
    for (final value in notes) {
      final row = (value - 1) ~/ 3;
      final column = (value - 1) % 3;
      final label = TextPainter(
        text: TextSpan(
          text: '$value',
          style: TextStyle(
            color: const Color(0xffc8c9ad),
            fontSize: fontSize,
            height: 1,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: cellWidth);
      label.paint(
        canvas,
        Offset(
          column * cellWidth + (cellWidth - label.width) / 2,
          row * cellHeight + (cellHeight - label.height) / 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CellNotesPainter oldDelegate) =>
      oldDelegate.notes.length != notes.length ||
      !oldDelegate.notes.containsAll(notes);
}

class _MageSpeechBubblePainter extends CustomPainter {
  const _MageSpeechBubblePainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final tailY = size.height / 2;
    final bubble = Path()
      ..moveTo(16, 1)
      ..lineTo(size.width - 9, 1)
      ..quadraticBezierTo(size.width - 1, 1, size.width - 1, 9)
      ..lineTo(size.width - 1, size.height - 9)
      ..quadraticBezierTo(
        size.width - 1,
        size.height - 1,
        size.width - 9,
        size.height - 1,
      )
      ..lineTo(16, size.height - 1)
      ..quadraticBezierTo(9, size.height - 1, 9, size.height - 9)
      ..lineTo(9, tailY + 7)
      ..lineTo(1, tailY)
      ..lineTo(9, tailY - 7)
      ..lineTo(9, 9)
      ..quadraticBezierTo(9, 1, 16, 1)
      ..close();
    canvas.drawShadow(bubble, const Color(0x88000000), 3, true);
    canvas.drawPath(bubble, Paint()..color = const Color(0xfff1e6c9));
    canvas.drawPath(
      bubble,
      Paint()
        ..color = const Color(0xff9b8050)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _MageSpeechBubblePainter oldDelegate) => false;
}

class _WoodenPlaquePainter extends CustomPainter {
  const _WoodenPlaquePainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final bounds = Offset.zero & size;
    final outer = Path()
      ..moveTo(8, 0)
      ..lineTo(size.width - 8, 0)
      ..lineTo(size.width, 8)
      ..lineTo(size.width, size.height - 8)
      ..lineTo(size.width - 8, size.height)
      ..lineTo(8, size.height)
      ..lineTo(0, size.height - 8)
      ..lineTo(0, 8)
      ..close();
    canvas.drawShadow(outer, const Color(0xaa000000), 9, true);
    final fill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xf03a3026), Color(0xf0272921)],
      ).createShader(bounds);
    canvas.drawPath(outer, fill);
    canvas.drawPath(
      outer,
      Paint()
        ..color = const Color(0xff806c49)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final inset = Path()
      ..moveTo(10, 5)
      ..lineTo(size.width - 10, 5)
      ..lineTo(size.width - 5, 10)
      ..lineTo(size.width - 5, size.height - 10)
      ..lineTo(size.width - 10, size.height - 5)
      ..lineTo(10, size.height - 5)
      ..lineTo(5, size.height - 10)
      ..lineTo(5, 10)
      ..close();
    canvas.drawPath(
      inset,
      Paint()
        ..color = const Color(0x556f8257)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    final grain = Paint()..color = const Color(0x997e6845);
    for (final point in <Offset>[
      const Offset(7, 7),
      Offset(size.width - 7, 7),
      Offset(7, size.height - 7),
      Offset(size.width - 7, size.height - 7),
    ]) {
      canvas.drawRect(Rect.fromLTWH(point.dx, point.dy, 2, 2), grain);
    }
  }

  @override
  bool shouldRepaint(covariant _WoodenPlaquePainter oldDelegate) => false;
}

class _WaystonePainter extends CustomPainter {
  const _WaystonePainter({this.selected = false, this.disabled = false});

  final bool selected;
  final bool disabled;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final cut = math.min(5.0, size.height / 4);
    final stone = Path()
      ..moveTo(cut, 0)
      ..lineTo(size.width - cut, 0)
      ..lineTo(size.width, cut)
      ..lineTo(size.width, size.height - cut)
      ..lineTo(size.width - cut, size.height)
      ..lineTo(cut, size.height)
      ..lineTo(0, size.height - cut)
      ..lineTo(0, cut)
      ..close();
    final color = disabled
        ? const Color(0xff302f29)
        : selected
        ? const Color(0xff4d5d40)
        : const Color(0xff39332b);
    canvas.drawShadow(stone, const Color(0x99000000), selected ? 3 : 1, true);
    canvas.drawPath(stone, Paint()..color = color);
    canvas.drawPath(
      stone,
      Paint()
        ..color = disabled
            ? const Color(0xff575144)
            : selected
            ? const Color(0xffc5aa70)
            : const Color(0xff776548)
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 1.4 : 1,
    );
    canvas.drawLine(
      Offset(cut + 2, 3),
      Offset(size.width - cut - 2, 3),
      Paint()
        ..color = const Color(0x559f936e)
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _WaystonePainter oldDelegate) =>
      oldDelegate.selected != selected || oldDelegate.disabled != disabled;
}

class _GrowthMeterPainter extends CustomPainter {
  const _GrowthMeterPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(2),
    );
    canvas.drawRRect(outer, Paint()..color = const Color(0xff171c17));
    canvas.drawRRect(
      outer,
      Paint()
        ..color = const Color(0xff726247)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    final inner = Rect.fromLTWH(
      2,
      2,
      math.max(0, size.width - 4) * progress.clamp(0, 1),
      math.max(0, size.height - 4),
    );
    canvas.drawRect(inner, Paint()..color = const Color(0xffbba36b));
    for (var segment = 1; segment < 10; segment++) {
      final x = 2 + (size.width - 4) * segment / 10;
      canvas.drawLine(
        Offset(x, 1),
        Offset(x, size.height - 1),
        Paint()..color = const Color(0x88564b36),
      );
    }
    if (progress > 0) {
      final glintX = inner.right - 2;
      canvas.drawRect(
        Rect.fromLTWH(glintX, 2, 2, math.max(1, size.height - 4)),
        Paint()..color = const Color(0xffe1ce91),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GrowthMeterPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
