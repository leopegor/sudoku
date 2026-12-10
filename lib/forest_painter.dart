import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

class ForestProgression {
  const ForestProgression._();
  static const chapterThresholds = <int>[10, 20, 30];

  static int chapterFor(int completed) {
    for (var i = 0; i < chapterThresholds.length; i++) {
      if (completed < chapterThresholds[i]) return i + 1;
    }
    return chapterThresholds.length + 1;
  }

  static int chapterStart(int completed) {
    final chapter = chapterFor(completed);
    return chapter == 1 ? 0 : chapterThresholds[chapter - 2];
  }

  static int chapterStage(int completed) => completed - chapterStart(completed);

  static double chapterProgress(int completed) {
    final chapter = chapterFor(completed);
    final start = chapterStart(completed);
    final end = chapter == chapterThresholds.length + 1
        ? 40
        : chapterThresholds[chapter - 1];
    return ((completed - start) / (end - start)).clamp(0.0, 1.0);
  }

  static int challengesToNextChapter(int completed) {
    final chapter = chapterFor(completed);
    if (chapter > chapterThresholds.length) return 0;
    return chapterThresholds[chapter - 1] - completed;
  }
}

class ForestGame extends FlameGame {
  static const minimumZoom = 0.55;

  ForestGame({
    required int completed,
    required String phrase,
    int? chapterOverride,
    int? stageOverride,
    int? seed,
  }) : super(
         world: ForestWorld(
           completed: completed,
           phrase: phrase,
           chapterOverride: chapterOverride,
           stageOverride: stageOverride,
           seed: seed ?? 0,
         ),
         camera: CameraComponent.withFixedResolution(width: 320, height: 224),
       );

  int? levelAt(double worldX, double worldY) =>
      (world as ForestWorld).levelAt(worldX, worldY);

  int? chapterGateAt(double worldX, double worldY) =>
      (world as ForestWorld).chapterGateAt(worldX, worldY);

  void centerOnPlayer() {
    camera.viewfinder.position = (world as ForestWorld).playerPosition;
    camera.viewfinder.zoom = minimumZoom;
  }
}

class ForestWorld extends World with HasGameReference<ForestGame> {
  ForestWorld({
    required this.completed,
    required this.phrase,
    required this.seed,
    this.chapterOverride,
    this.stageOverride,
  });

  final int completed;
  final String phrase;
  final int seed;
  final int? chapterOverride;
  final int? stageOverride;
  final Map<(int, int), ForestSceneComponent> _chunks = {};

  int get chapter => chapterOverride ?? ForestProgression.chapterFor(completed);

  Vector2 get playerPosition {
    final localLevel = (completed - (chapter - 1) * 10).clamp(0, 9).toInt();
    final globalRow = 1 + (9 - localLevel) * 3;
    final chunkY = globalRow ~/ 14;
    final worldSeed = seed + chapter * 1009;
    final generator = ForestMapGenerator(
      chapter: chapter,
      stage: stageOverride ?? ForestProgression.chapterStage(completed),
      completed: completed,
      phrase: phrase,
      seed: _forestHash(0, chunkY, worldSeed),
      pathSeed: _forestHash(0, 0, worldSeed + 17),
      chunkX: 0,
      chunkY: chunkY,
    );
    return generator.playerPositionForLevel(localLevel);
  }

  int? levelAt(double worldX, double worldY) {
    for (final chunk in _chunks.values) {
      final localX = worldX - chunk.position.x;
      final localY = worldY - chunk.position.y;
      final level = chunk.levelAt(localX, localY);
      if (level != null) return level;
    }
    return null;
  }

  int? chapterGateAt(double worldX, double worldY) {
    for (final chunk in _chunks.values) {
      final chapter = chunk.chapterGateAt(
        worldX - chunk.position.x,
        worldY - chunk.position.y,
      );
      if (chapter != null) return chapter;
    }
    return null;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _streamVisibleChunks();
  }

  void _streamVisibleChunks() {
    final cameraPosition = game.camera.viewfinder.position;
    final centerX = ((cameraPosition.x + 160) / 320).floor();
    final centerY = ((cameraPosition.y + 112) / 224).floor();
    final needed = <(int, int)>{
      for (var y = centerY - 1; y <= centerY + 1; y++)
        for (var x = centerX - 1; x <= centerX + 1; x++) (x, y),
    };

    for (final entry in _chunks.entries.toList()) {
      if (!needed.contains(entry.key)) {
        _chunks.remove(entry.key);
        entry.value.removeFromParent();
      }
    }
    for (final coordinate in needed) {
      if (_chunks.containsKey(coordinate)) continue;
      final chunk = ForestSceneComponent(
        completed: completed,
        phrase: phrase,
        chapterOverride: chapterOverride,
        stageOverride: stageOverride,
        seedOverride: seed,
        chunkX: coordinate.$1,
        chunkY: coordinate.$2,
      );
      _chunks[coordinate] = chunk;
      add(chunk);
    }
  }
}

enum ForestAsset {
  grass,
  path,
  tree,
  bush,
  flower,
  rock,
  log,
  stump,
  mushroom,
  reed,
  ancientGrove,
  lakeWater,
  lakeNorth,
  lakeSouth,
  lakeWest,
  lakeEast,
  lakeNorthWest,
  lakeNorthEast,
  lakeSouthWest,
  lakeSouthEast,
  lantern,
  moonstone,
  leaf,
  levelNode,
  chapterGate,
  hero,
  mage,
}

class ForestPlacement {
  ForestPlacement(
    this.asset,
    double x,
    double y,
    double width,
    double height, {
    this.layer = 2,
    this.variant = 0,
    this.levelNumber,
    this.speechText,
    this.speechOnRight = true,
  }) : position = Vector2(x, y),
       size = Vector2(width, height),
       sortY = y.round();

  final ForestAsset asset;
  final Vector2 position;
  final Vector2 size;
  final int layer;
  final int sortY;
  final int variant;
  final int? levelNumber;
  final String? speechText;
  final bool speechOnRight;
}

/// Procedurally composes reusable terrain and objects for one world chunk.
class ForestMapGenerator {
  ForestMapGenerator({
    required this.chapter,
    required this.stage,
    required this.completed,
    required this.phrase,
    required this.seed,
    required this.pathSeed,
    required this.chunkX,
    required this.chunkY,
  });

  final int chapter;
  final int stage;
  final int completed;
  final String phrase;
  final int seed;
  final int pathSeed;
  final int chunkX;
  final int chunkY;
  int _lakeLeft = 0;
  int _lakeWidth = 0;
  int _lakeFlowRow = 0;
  final Set<int> _pathCells = <int>{};
  final Set<int> _waterCells = <int>{};

  List<ForestPlacement> generate() {
    final placements = <ForestPlacement>[];
    for (var row = 0; row < 14; row++) {
      for (var col = 0; col < 20; col++) {
        final variant = _hash(col, row, seed + chapter * 11) % 3;
        placements.add(
          ForestPlacement(
            ForestAsset.grass,
            col * 16.0,
            row * 16.0,
            16,
            16,
            layer: 0,
            variant: variant,
          ),
        );
      }
    }

    _placePath(placements);
    _waterCells.clear();
    _placeLake();
    _placeRiver();
    _renderWater(placements);

    _placeProps(placements);
    _placeTrees(placements);
    _placeFlowers(placements);
    _placeChapterDetails(placements);
    _placeLevelNodes(placements);
    placements.sort((a, b) {
      final layerOrder = a.layer.compareTo(b.layer);
      return layerOrder == 0 ? a.sortY.compareTo(b.sortY) : layerOrder;
    });
    return placements;
  }

  void _placeLevelNodes(List<ForestPlacement> out) {
    if (chunkX != 0) return;
    for (var localLevel = 0; localLevel < 10; localLevel++) {
      final globalRow = 1 + (9 - localLevel) * 3;
      // A badge centered on the final tile row extends past the chunk edge.
      // Assign it to the following chunk so that its terrain cannot paint over it.
      final drawChunkY = globalRow ~/ 14 + (globalRow % 14 == 13 ? 1 : 0);
      if (drawChunkY != chunkY) continue;
      final row = globalRow - chunkY * 14;
      final column = _pathCenter(row);
      final levelNumber = (chapter - 1) * 10 + localLevel + 1;
      final state = levelNumber - 1 < completed
          ? 2
          : levelNumber - 1 == completed
          ? 1
          : 0;
      out.add(
        ForestPlacement(
          ForestAsset.levelNode,
          column * 16.0 - 5,
          row * 16.0 - 5,
          26,
          26,
          layer: 8,
          variant: state,
          levelNumber: levelNumber,
        ),
      );
      if (state == 1) {
        final heroOnRight = column <= 10;
        final heroX = column * 16.0 + (heroOnRight ? 24 : -36);
        out.add(
          ForestPlacement(
            ForestAsset.hero,
            heroX,
            row * 16.0 - 12,
            28,
            36,
            layer: 9,
          ),
        );
        out.add(
          ForestPlacement(
            ForestAsset.mage,
            heroX + (heroOnRight ? 30 : -30),
            row * 16.0 - 12,
            28,
            36,
            layer: 10,
            speechText: phrase,
            speechOnRight: heroOnRight,
          ),
        );
      }
    }
    if (chapter < 4 && chunkY == -1) {
      const gateGlobalRow = -2;
      final localRow = gateGlobalRow - chunkY * 14;
      final column = _pathCenter(localRow);
      final isOpen = completed >= chapter * 10;
      out.add(
        ForestPlacement(
          ForestAsset.chapterGate,
          column * 16.0 - 16,
          localRow * 16.0 - 24,
          48,
          64,
          layer: 9,
          variant: isOpen ? 1 : 0,
        ),
      );
    }
  }

  Vector2 playerPositionForLevel(int localLevel) {
    final globalRow = 1 + (9 - localLevel) * 3;
    final row = globalRow - chunkY * 14;
    final column = _pathCenter(row);
    final heroX = column * 16.0 + (column <= 10 ? 24 : -31);
    return Vector2(
      chunkX * 320 - 160 + heroX + 12,
      chunkY * 224 - 112 + row * 16.0 + 8,
    );
  }

  void _placePath(List<ForestPlacement> out) {
    _pathCells.clear();
    var previousCenter = _pathCenter(0);
    for (var row = 0; row < 14; row++) {
      final desired = _pathCenter(row);
      final center = row == 0
          ? desired
          : desired.clamp(previousCenter - 1, previousCenter + 1).toInt();
      final globalRow = chunkY * 14 + row;
      final width = _pathWidth(globalRow);
      for (var col = center; col < center + width; col++) {
        _addPathCell(col, row);
      }
      // Add a bridge tile whenever the route changes columns. This turns a
      // diagonal step into a connected elbow instead of two touching corners.
      if (row > 0 && center != previousCenter) {
        _addPathCell(previousCenter, row);
      }
      if (row == 0) {
        _addExternalPathRow(row, globalRow - 1);
      }
      if (row == 13) {
        _addExternalPathRow(row, globalRow + 1);
      }
      previousCenter = center;
    }

    for (var row = 0; row < 14; row++) {
      for (var col = 0; col < 20; col++) {
        if (!_hasPathCell(col, row)) continue;
        final globalRow = chunkY * 14 + row;
        final mask =
            (_hasPathCell(col, row - 1) ||
                    (row == 0 && _globalPathCell(col, globalRow - 1))
                ? 1
                : 0) |
            (_hasPathCell(col + 1, row) ? 2 : 0) |
            (_hasPathCell(col, row + 1) ||
                    (row == 13 && _globalPathCell(col, globalRow + 1))
                ? 4
                : 0) |
            (_hasPathCell(col - 1, row) ? 8 : 0);
        final variant = mask * 2 + _hash(col, row, pathSeed + chapter * 23) % 2;
        out.add(
          ForestPlacement(
            ForestAsset.path,
            col * 16.0,
            row * 16.0,
            16,
            16,
            layer: 4,
            variant: variant,
          ),
        );
      }
    }
  }

  void _addExternalPathRow(int row, int globalRow) {
    for (var col = 0; col < 20; col++) {
      if (_globalPathCell(col, globalRow)) _addPathCell(col, row);
    }
  }

  bool _globalPathCell(int col, int globalRow) {
    final center = _pathCenterAtGlobal(globalRow);
    final width = _pathWidth(globalRow);
    return (col >= center && col < center + width) ||
        (center != _pathCenterAtGlobal(globalRow - 1) &&
            col == _pathCenterAtGlobal(globalRow - 1));
  }

  int _pathWidth(int globalRow) =>
      _hash(globalRow, chapter, pathSeed + 701) % 5 == 0 ? 2 : 1;

  void _addPathCell(int col, int row) {
    if (col >= 0 && col < 20 && row >= 0 && row < 14) {
      _pathCells.add(row * 20 + col);
    }
  }

  bool _hasPathCell(int col, int row) =>
      col >= 0 &&
      col < 20 &&
      row >= 0 &&
      row < 14 &&
      _pathCells.contains(row * 20 + col);

  void _placeProps(List<ForestPlacement> out) {
    final count = 8 + stage;
    for (var i = 0; i < count; i++) {
      final x = 8 + _hash(i, 3, seed + 71) % 294;
      final y = 16 + _hash(i, 5, seed + 97) % 188;
      if (_nearPath(x, y) || _nearWater(x, y)) continue;
      final kind = i % 5;
      final asset = switch (kind) {
        0 => ForestAsset.rock,
        1 => ForestAsset.stump,
        2 => ForestAsset.log,
        _ => ForestAsset.bush,
      };
      final variantCount = switch (asset) {
        ForestAsset.bush => 10,
        ForestAsset.log => 3,
        ForestAsset.stump => 4,
        _ => 4,
      };
      final variant = _hash(i, chapter, seed) % variantCount;
      final size = switch (asset) {
        ForestAsset.bush => const Size(26, 24),
        ForestAsset.rock => switch (variant) {
          0 => const Size(28, 28),
          1 => const Size(24, 24),
          2 => const Size(20, 20),
          _ => const Size(16, 16),
        },
        ForestAsset.stump => const Size(20, 22),
        ForestAsset.log => switch (variant) {
          0 => const Size(34, 18),
          1 => const Size(20, 24),
          _ => const Size(26, 18),
        },
        _ => const Size(20, 20),
      };
      out.add(
        ForestPlacement(
          asset,
          x.toDouble(),
          y.toDouble(),
          size.width,
          size.height,
          layer: 5,
          variant: variant,
        ),
      );
    }
  }

  void _placeTrees(List<ForestPlacement> out) {
    final count = math.min(22, stage * 2 + 3);
    final bases = <Offset>[];
    for (var i = 0; i < count; i++) {
      for (var attempt = 0; attempt < 200; attempt++) {
        final baseX = 30 + _hash(i, attempt, seed + chapter * 211) % 260;
        final baseY = 48 + _hash(attempt, i, seed + chapter * 307) % 158;
        if (_nearPath(
              baseX,
              baseY - 20,
              horizontalPadding: 28,
              verticalPadding: 22,
            ) ||
            _nearWater(baseX, baseY)) {
          continue;
        }
        if (bases.any(
          (p) => (p.dx - baseX).abs() < 38 && (p.dy - baseY).abs() < 30,
        )) {
          continue;
        }
        bases.add(Offset(baseX.toDouble(), baseY.toDouble()));
        final age = math.max(0, stage - i ~/ 3);
        final sizeIndex = age < 2
            ? 0
            : age < 4
            ? 1
            : 2;
        final spriteSize = const <Size>[
          Size(18, 24),
          Size(26, 32),
          Size(34, 40),
        ][sizeIndex];
        out.add(
          ForestPlacement(
            ForestAsset.tree,
            baseX - spriteSize.width / 2,
            baseY - spriteSize.height,
            spriteSize.width,
            spriteSize.height,
            layer: 6 + baseY ~/ 100,
            variant: sizeIndex * 2 + _hash(i, chapter, seed) % 2,
          ),
        );
        break;
      }
    }
  }

  void _placeFlowers(List<ForestPlacement> out) {
    if (stage < 2) return;
    final count = math.min(42, stage * 5 + 5);
    for (var i = 0; i < count; i++) {
      final x = 8 + _hash(i, 9, seed + 9) % 296;
      final y = 8 + _hash(i, 10, seed + 29) % 200;
      if (_nearPath(x, y) || _nearWater(x, y)) continue;
      out.add(
        ForestPlacement(
          ForestAsset.flower,
          x.toDouble(),
          y.toDouble(),
          16,
          16,
          layer: 7,
          variant: (i + chapter) % 3,
        ),
      );
    }
  }

  void _placeChapterDetails(List<ForestPlacement> out) {
    if (chapter == 1) {
      for (var i = 0; i < 8; i++) {
        final x = i * 42;
        final y = 188 + (i.isEven ? 0 : 6);
        if (_nearPath(x, y) || _nearWater(x, y)) continue;
        out.add(
          ForestPlacement(
            ForestAsset.reed,
            x.toDouble(),
            y.toDouble(),
            20,
            26,
            layer: 7,
            variant: i % 3,
          ),
        );
      }
    } else if (chapter == 2) {
      for (var i = 0; i < 7; i++) {
        final x = 20 + i * 43;
        final y = 25 + (i % 3) * 54;
        if (_nearPath(x, y) || _nearWater(x, y)) continue;
        out.add(
          ForestPlacement(
            ForestAsset.lantern,
            x.toDouble(),
            y.toDouble(),
            16,
            28,
            layer: 7,
          ),
        );
      }
      for (var i = 0; i < math.min(8, stage * 2); i++) {
        final x = _hash(i, chapter, seed + 127) % 290;
        final y = _hash(chapter, i, seed + 163) % 200;
        if (!_nearPath(x, y) && !_nearWater(x, y)) {
          out.add(
            ForestPlacement(
              ForestAsset.mushroom,
              x.toDouble(),
              y.toDouble(),
              20,
              18,
              layer: 7,
              variant: i % 3,
            ),
          );
        }
      }
    } else if (chapter == 3) {
      for (var i = 0; i < math.min(20, stage * 2); i++) {
        final x = _hash(i, 17, seed + 43) % 300;
        final y = _hash(i, 19, seed + 67) % 210;
        if (!_nearPath(x, y) && !_nearWater(x, y)) {
          out.add(
            ForestPlacement(
              ForestAsset.leaf,
              x.toDouble(),
              y.toDouble(),
              8,
              6,
              layer: 7,
            ),
          );
        }
      }
    } else if (chapter == 4) {
      if (stage >= 3 && !_nearPath(46, 122) && !_nearWater(46, 122)) {
        out.add(
          ForestPlacement(
            ForestAsset.ancientGrove,
            18,
            94,
            56,
            56,
            layer: 6,
            variant: (stage ~/ 3) % 4,
          ),
        );
      }
      for (final point in <Offset>[
        const Offset(28, 28),
        const Offset(274, 42),
        const Offset(52, 174),
        const Offset(258, 176),
        const Offset(202, 88),
      ]) {
        if (_nearPath(point.dx.round(), point.dy.round()) ||
            _nearWater(point.dx.round(), point.dy.round())) {
          continue;
        }
        out.add(
          ForestPlacement(
            ForestAsset.moonstone,
            point.dx,
            point.dy,
            20,
            24,
            layer: 7,
          ),
        );
      }
    }
  }

  void _placeLake() {
    const shapes = <List<String>>[
      ['01110', '11111', '11111', '01110'],
      ['00100', '01110', '11111', '11111', '01110'],
      ['0110', '1111', '1111', '0110'],
    ];
    final shape = shapes[_hash(chapter, 0, seed + 809) % shapes.length];
    final candidates = <(int, int)>[];
    for (final top in const [0, 1, 9, 10]) {
      if (chapter == 1 && top >= 9) continue;
      for (final left in const [0, 1, 14, 15]) {
        if (left + shape.first.length > 20 || top + shape.length > 14) {
          continue;
        }
        var clearOfPath = true;
        for (var row = 0; row < shape.length; row++) {
          for (var col = 0; col < shape[row].length; col++) {
            if (shape[row][col] != '1') continue;
            if (_isNearPathCell(left + col, top + row)) {
              clearOfPath = false;
            }
          }
        }
        if (clearOfPath) candidates.add((left, top));
      }
    }
    if (candidates.isEmpty) return;
    final (left, top) =
        candidates[_hash(chapter, stage, seed + 887) % candidates.length];
    _lakeLeft = left;
    _lakeWidth = shape.first.length;
    _lakeFlowRow = top + shape.length ~/ 2;
    bool contains(int col, int row) =>
        row >= 0 &&
        row < shape.length &&
        col >= 0 &&
        col < shape[row].length &&
        shape[row][col] == '1';

    for (var row = 0; row < shape.length; row++) {
      for (var col = 0; col < shape[row].length; col++) {
        if (!contains(col, row)) continue;
        _waterCells.add((top + row) * 20 + left + col);
      }
    }
  }

  void _placeRiver() {
    // Some maps have a creek that flows from the lake across the trail.
    if (_hash(chapter, 0, seed + 1087) % 3 == 0) return;
    var previous = _lakeFlowRow;
    final direction = _hash(chapter, 1, seed + 1091) % 2 == 0 ? 1 : -1;
    for (var step = 0; step < 20; step++) {
      final col = direction == 1 ? step : 19 - step;
      final withinLake = col >= _lakeLeft && col < _lakeLeft + _lakeWidth;
      final jitter = _hash(step, chapter, seed + 1097) % 3 - 1;
      final center = withinLake
          ? _lakeFlowRow
          : (previous + jitter)
                .clamp(_lakeFlowRow - 3, _lakeFlowRow + 3)
                .clamp(previous - 1, previous + 1)
                .clamp(0, 13)
                .toInt();
      final width = _hash(step, chapter, seed + 1103) % 5 == 0 ? 2 : 1;
      for (var offset = 0; offset < width; offset++) {
        final row = (center + offset).clamp(0, 13).toInt();
        _waterCells.add(row * 20 + col);
      }
      if (step > 0 && center != previous) {
        _waterCells.add(previous * 20 + col);
      }
      previous = center;
    }
  }

  void _renderWater(List<ForestPlacement> out) {
    final cells = _waterCells.toList()..sort();
    for (final cell in cells) {
      final col = cell % 20;
      final row = cell ~/ 20;
      final x = col * 16.0;
      final y = row * 16.0;
      out.add(
        ForestPlacement(
          ForestAsset.lakeWater,
          x,
          y,
          16,
          16,
          layer: 2,
          variant: _hash(col, row, seed + chapter * 53) % 4,
        ),
      );

      final north = _hasWaterCell(col, row - 1);
      final south = _hasWaterCell(col, row + 1);
      final west = _hasWaterCell(col - 1, row);
      final east = _hasWaterCell(col + 1, row);
      if (north && south && west && east) continue;
      final shore = switch ((north, south, west, east)) {
        (false, _, false, _) => ForestAsset.lakeNorthWest,
        (false, _, _, false) => ForestAsset.lakeNorthEast,
        (_, false, false, _) => ForestAsset.lakeSouthWest,
        (_, false, _, false) => ForestAsset.lakeSouthEast,
        (false, _, _, _) => ForestAsset.lakeNorth,
        (_, false, _, _) => ForestAsset.lakeSouth,
        (_, _, false, _) => ForestAsset.lakeWest,
        (_, _, _, false) => ForestAsset.lakeEast,
        _ => null,
      };
      if (shore != null) {
        out.add(ForestPlacement(shore, x, y, 16, 16, layer: 3));
      }
    }
  }

  bool _hasWaterCell(int col, int row) {
    if (col < 0 || col >= 20 || row < 0 || row >= 14) return false;
    return _waterCells.contains(row * 20 + col);
  }

  int _pathCenter(int row) {
    return _pathCenterAtGlobal(chunkY * 14 + row);
  }

  int _pathCenterAtGlobal(int globalRow) {
    final phase = (_hash(chapter, chunkX, pathSeed + 919) % 628) / 100;
    final base = switch (chapter) {
      1 => 9 + (math.sin(globalRow * .15 + phase) * 3).round(),
      2 => 10 + (math.sin(globalRow * .12 + phase) * 3).round(),
      3 =>
        9 +
            (math.sin(globalRow * .19 + phase) * 3).round() +
            (math.sin(globalRow * .065 + phase / 2) * 2).round(),
      _ =>
        9 +
            (math.sin(globalRow * .11 + phase) * 4).round() +
            (math.sin(globalRow * .045 + phase / 2) * 2).round(),
    };
    return base.clamp(4, 15);
  }

  bool _isNearPathCell(int col, int row) {
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        if (_hasPathCell(col + dx, row + dy)) return true;
      }
    }
    return false;
  }

  bool _nearPath(
    int x,
    int y, {
    int horizontalPadding = 12,
    int verticalPadding = 10,
  }) {
    final left = x - horizontalPadding;
    final right = x + horizontalPadding;
    final top = y - verticalPadding;
    final bottom = y + verticalPadding;
    final firstCol = (left / 16).floor();
    final lastCol = (right / 16).floor();
    final firstRow = (top / 16).floor();
    final lastRow = (bottom / 16).floor();
    for (var row = firstRow; row <= lastRow; row++) {
      for (var col = firstCol; col <= lastCol; col++) {
        if (_hasPathCell(col, row)) return true;
      }
    }
    return false;
  }

  bool _nearWater(int x, int y) {
    final col = (x / 16).floor();
    final row = (y / 16).floor();
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        final neighborCol = col + dx;
        final neighborRow = row + dy;
        if (neighborCol >= 0 &&
            neighborCol < 20 &&
            neighborRow >= 0 &&
            neighborRow < 14 &&
            _waterCells.contains(neighborRow * 20 + neighborCol)) {
          return true;
        }
      }
    }
    return false;
  }

  int _hash(int a, int b, int salt) {
    return _forestHash(a, b, salt);
  }
}

int _forestHash(int a, int b, int salt) {
  var value = (a * 374761393 + b * 668265263 + salt * 1442695041) & 0x7fffffff;
  value = ((value ^ (value >> 13)) * 1274126177) & 0x7fffffff;
  return (value ^ (value >> 16)) & 0x7fffffff;
}

class ForestSceneComponent extends PositionComponent {
  ForestSceneComponent({
    required this.completed,
    required this.phrase,
    required this.chunkX,
    required this.chunkY,
    this.chapterOverride,
    this.stageOverride,
    this.seedOverride,
  }) : super(
         position: Vector2(chunkX * 320 - 160, chunkY * 224 - 112),
         size: Vector2(320, 224),
         // Keep streamed chunks in a stable north-to-south draw order. Without
         // this, chunks re-added while scrolling can cover edge level markers.
         priority: chunkY,
       );

  final int completed;
  final String phrase;
  final int chunkX;
  final int chunkY;
  final int? chapterOverride;
  final int? stageOverride;
  final int? seedOverride;
  final Map<ForestAsset, List<Sprite>> _sprites = {};
  late final List<ForestPlacement> _placements;
  double _elapsed = 0;

  int get chapter => chapterOverride ?? ForestProgression.chapterFor(completed);
  int get stage => (stageOverride ?? ForestProgression.chapterStage(completed))
      .clamp(0, 10)
      .toInt();

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
  }

  @override
  Future<void> onLoad() async {
    Future<List<Sprite>> variants(String prefix, int count) async =>
        Future.wait([
          for (var i = 0; i < count; i++)
            Sprite.load('forest/${prefix}_$i.png'),
        ]);

    _sprites[ForestAsset.grass] = await variants('grass_$chapter', 3);
    _sprites[ForestAsset.path] = await Future.wait([
      for (var mask = 0; mask < 16; mask++)
        for (var variation = 0; variation < 2; variation++)
          Sprite.load('forest/path_${chapter}_${mask}_$variation.png'),
    ]);
    final treeSprites = <Sprite>[];
    for (final size in ['small', 'medium', 'large']) {
      for (var variant = 0; variant < 2; variant++) {
        treeSprites.add(
          await Sprite.load('forest/tree_${chapter}_${size}_$variant.png'),
        );
      }
    }
    _sprites[ForestAsset.tree] = treeSprites;
    _sprites[ForestAsset.bush] = await variants('bush', 10);
    _sprites[ForestAsset.flower] = await variants('flower', 3);
    _sprites[ForestAsset.rock] = await variants('rock', 4);
    _sprites[ForestAsset.log] = await variants('log', 3);
    _sprites[ForestAsset.stump] = await variants('stump', 4);
    _sprites[ForestAsset.mushroom] = await variants('mushroom', 3);
    _sprites[ForestAsset.reed] = await variants('reed', 3);
    _sprites[ForestAsset.ancientGrove] = await variants('ancient_grove', 4);
    _sprites[ForestAsset.lakeWater] = await Future.wait([
      for (var variant = 0; variant < 4; variant++)
        Sprite.load('forest/lake_water_${chapter}_$variant.png'),
    ]);
    for (final entry in <ForestAsset, String>{
      ForestAsset.lakeNorth: 'n',
      ForestAsset.lakeSouth: 's',
      ForestAsset.lakeWest: 'w',
      ForestAsset.lakeEast: 'e',
      ForestAsset.lakeNorthWest: 'nw',
      ForestAsset.lakeNorthEast: 'ne',
      ForestAsset.lakeSouthWest: 'sw',
      ForestAsset.lakeSouthEast: 'se',
    }.entries) {
      _sprites[entry.key] = [
        await Sprite.load('forest/lake_${entry.value}_$chapter.png'),
      ];
    }
    _sprites[ForestAsset.lantern] = [await Sprite.load('forest/lantern.png')];
    _sprites[ForestAsset.moonstone] = [
      await Sprite.load('forest/moonstone.png'),
    ];
    _sprites[ForestAsset.leaf] = [await Sprite.load('forest/leaf.png')];
    _sprites[ForestAsset.chapterGate] = [
      await Sprite.load('forest/chapter_gate_${chapter}_closed.png'),
      await Sprite.load('forest/chapter_gate_${chapter}_open.png'),
    ];
    _sprites[ForestAsset.hero] = [await Sprite.load('forest/hero.png')];
    _sprites[ForestAsset.mage] = [await Sprite.load('forest/mage.png')];
    final worldSeed = (seedOverride ?? 0) + chapter * 1009;
    _placements = ForestMapGenerator(
      chapter: chapter,
      stage: stage,
      completed: completed,
      phrase: phrase,
      seed: _forestHash(chunkX, chunkY, worldSeed),
      pathSeed: _forestHash(chunkX, 0, worldSeed + 17),
      chunkX: chunkX,
      chunkY: chunkY,
    ).generate();
    await super.onLoad();
  }

  int? levelAt(double localX, double localY) {
    for (final placement in _placements) {
      if (placement.asset != ForestAsset.levelNode) continue;
      final centerX = placement.position.x + placement.size.x / 2;
      final centerY = placement.position.y + placement.size.y / 2;
      final dx = localX - centerX;
      final dy = localY - centerY;
      if (dx * dx + dy * dy <= 12 * 12) return placement.levelNumber;
    }
    return null;
  }

  int? chapterGateAt(double localX, double localY) {
    for (final placement in _placements) {
      if (placement.asset != ForestAsset.chapterGate) continue;
      if (localX >= placement.position.x - 4 &&
          localX <= placement.position.x + placement.size.x + 4 &&
          localY >= placement.position.y - 4 &&
          localY <= placement.position.y + placement.size.y + 4) {
        return chapter + 1;
      }
    }
    return null;
  }

  @override
  void render(Canvas canvas) {
    for (final placement in _placements) {
      if (placement.asset == ForestAsset.levelNode) {
        _renderLevelNode(canvas, placement);
        continue;
      }
      final sprites = _sprites[placement.asset]!;
      final sprite = sprites[placement.variant % sprites.length];
      if (placement.asset == ForestAsset.tree) {
        _renderSwayingTree(canvas, placement, sprite);
      } else if (placement.asset == ForestAsset.hero) {
        _renderBreathingHero(canvas, placement, sprite);
      } else if (placement.asset == ForestAsset.lakeWater) {
        sprite.render(
          canvas,
          position: placement.position,
          size: placement.size,
        );
        _renderWaterGlint(canvas, placement);
      } else if (placement.asset == ForestAsset.mage) {
        _renderMage(canvas, placement, sprite);
      } else {
        sprite.render(
          canvas,
          position: placement.position,
          size: placement.size,
        );
      }
    }
  }

  void _renderSwayingTree(
    Canvas canvas,
    ForestPlacement placement,
    Sprite sprite,
  ) {
    final pivot = Offset(
      placement.position.x + placement.size.x / 2,
      placement.position.y + placement.size.y,
    );
    final phase =
        _forestHash(
          placement.position.x.round(),
          placement.position.y.round(),
          chapter * 53,
        ) %
        628 /
        100;
    final angle = math.sin(_elapsed * 1.15 + phase) * 0.032;
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(angle);
    sprite.render(
      canvas,
      position: Vector2(-placement.size.x / 2, -placement.size.y),
      size: placement.size,
    );
    canvas.restore();
  }

  void _renderBreathingHero(
    Canvas canvas,
    ForestPlacement placement,
    Sprite sprite,
  ) {
    final phase =
        _forestHash(
          placement.position.x.round(),
          placement.position.y.round(),
          chapter * 131,
        ) %
        628 /
        100;
    final breath = 1 + math.sin(_elapsed * (math.pi * 2 / 3.4) + phase) * 0.018;
    canvas.save();
    canvas.translate(
      placement.position.x + placement.size.x / 2,
      placement.position.y + placement.size.y,
    );
    canvas.scale(1, breath);
    sprite.render(
      canvas,
      position: Vector2(-placement.size.x / 2, -placement.size.y),
      size: placement.size,
    );
    canvas.restore();
  }

  void _renderWaterGlint(Canvas canvas, ForestPlacement placement) {
    final phase =
        _forestHash(
          placement.position.x.round(),
          placement.position.y.round(),
          chapter * 97,
        ) %
        628 /
        100;
    final wave = (_elapsed * 1.05 + phase) % (math.pi * 2);
    final x = placement.position.x + 3 + (math.sin(wave) + 1) * 4.5;
    final y = placement.position.y + 4 + (math.cos(wave * 0.7) + 1) * 3.5;
    final opacity = (0.28 + (math.sin(wave) + 1) * 0.16).clamp(0.0, 0.65);
    final paint = Paint()
      ..color = Color.fromARGB((opacity * 255).round(), 182, 233, 221)
      ..strokeWidth = 0.8
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(Offset(x, y), Offset(x + 3, y), paint);
    if (math.sin(wave + 2.1) > 0.82) {
      canvas.drawLine(
        Offset(placement.position.x + 10, placement.position.y + 12),
        Offset(placement.position.x + 12, placement.position.y + 12),
        paint,
      );
    }
  }

  void _renderMage(Canvas canvas, ForestPlacement placement, Sprite sprite) {
    _renderIdleMage(canvas, placement, sprite);
    const maximumBubbleWidth = 112.0;
    final bubbleLeft = placement.speechOnRight
        ? placement.position.x + placement.size.x + 3
        : math.max(4.0, placement.position.x - maximumBubbleWidth - 3);
    final bubbleRight = placement.speechOnRight
        ? math.min(316.0, bubbleLeft + maximumBubbleWidth)
        : placement.position.x - 3;
    final bubbleWidth = bubbleRight - bubbleLeft;
    final bubble = Rect.fromLTWH(
      bubbleLeft,
      placement.position.y - 17,
      bubbleWidth,
      54,
    );
    final tail = Path()
      ..moveTo(
        placement.speechOnRight ? bubble.left + 1 : bubble.right - 1,
        bubble.center.dy - 7,
      )
      ..lineTo(
        placement.speechOnRight ? bubble.left + 1 : bubble.right - 1,
        bubble.center.dy + 7,
      )
      ..lineTo(
        placement.speechOnRight
            ? placement.position.x + placement.size.x
            : placement.position.x,
        bubble.center.dy,
      )
      ..close();
    final fill = Paint()..color = const Color(0xfff1e6c9);
    final outline = Paint()
      ..color = const Color(0xff746044)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawShadow(
      Path()
        ..addRRect(RRect.fromRectAndRadius(bubble, const Radius.circular(7))),
      const Color(0xb0000000),
      3,
      true,
    );
    canvas.drawPath(tail, fill);
    canvas.drawPath(tail, outline);
    final bubbleShape = RRect.fromRectAndRadius(
      bubble,
      const Radius.circular(7),
    );
    canvas.drawRRect(bubbleShape, fill);
    canvas.drawRRect(bubbleShape, outline);

    final text = TextPainter(
      text: TextSpan(
        text: '“${placement.speechText ?? ''}”',
        style: const TextStyle(
          color: Color(0xff343126),
          fontSize: 7,
          height: 1.12,
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 7,
      ellipsis: '…',
    )..layout(maxWidth: math.max(24, bubble.width - 14));
    text.paint(
      canvas,
      Offset(bubble.left + 7, bubble.top + (bubble.height - text.height) / 2),
    );
  }

  void _renderIdleMage(
    Canvas canvas,
    ForestPlacement placement,
    Sprite sprite,
  ) {
    final phase =
        _forestHash(
          placement.position.x.round(),
          placement.position.y.round(),
          chapter * 173,
        ) %
        628 /
        100;
    final cycle = _elapsed * (math.pi * 2 / 3.8) + phase;
    final breathing = 1 + math.sin(cycle) * 0.012;
    final bob = math.sin(cycle + 0.8) * 0.45;
    final sway = math.sin(cycle * 0.5) * 0.016;
    final pivot = Offset(
      placement.position.x + placement.size.x / 2,
      placement.position.y + placement.size.y,
    );

    canvas.save();
    canvas.translate(pivot.dx, pivot.dy + bob);
    canvas.rotate(sway);
    canvas.scale(1, breathing);
    sprite.render(
      canvas,
      position: Vector2(-placement.size.x / 2, -placement.size.y),
      size: placement.size,
    );
    canvas.restore();
  }

  void _renderLevelNode(Canvas canvas, ForestPlacement placement) {
    final center = Offset(
      placement.position.x + placement.size.x / 2,
      placement.position.y + placement.size.y / 2,
    );
    final completed = placement.variant == 2;
    final current = placement.variant == 1;
    final fill = completed
        ? const Color(0xff6e7950)
        : current
        ? const Color(0xff947641)
        : const Color(0xff55594c);
    final rim = completed || current
        ? const Color(0xffe4c77d)
        : const Color(0xff92917c);
    final x = placement.position.x;
    final y = placement.position.y;
    if (current) {
      _drawSteppedBadge(canvas, x - 1, y - 1, 28, const Color(0x5576e1ad));
    }
    _drawSteppedBadge(canvas, x + 1, y + 2, 26, const Color(0xbb11140f));
    _drawSteppedBadge(canvas, x, y, 26, const Color(0xff302d25));
    _drawSteppedBadge(canvas, x + 2, y + 2, 22, rim);
    _drawSteppedBadge(canvas, x + 4, y + 4, 18, fill);

    final pixelPaint = Paint()..isAntiAlias = false;
    // A short stepped bevel gives the stone badge a raised, pixel-art edge.
    pixelPaint.color = completed || current
        ? const Color(0xffffe6a4)
        : const Color(0xffb2b09a);
    canvas.drawRect(Rect.fromLTWH(x + 8, y + 5, 8, 1.5), pixelPaint);
    canvas.drawRect(Rect.fromLTWH(x + 5, y + 8, 1.5, 7), pixelPaint);
    pixelPaint.color = const Color(0x5530271f);
    canvas.drawRect(Rect.fromLTWH(x + 8, y + 20, 10, 1.5), pixelPaint);

    _drawPixelLevelNumber(canvas, center, placement.levelNumber!);

    if (completed) {
      _drawPixelGlyph(
        canvas,
        const ['010', '111', '010'],
        Offset(center.dx + 6, center.dy - 11),
        1,
        const Color(0xffffe39a),
      );
    }
  }

  void _drawPixelLevelNumber(Canvas canvas, Offset center, int number) {
    const digits = <String, List<String>>{
      '0': ['111', '101', '101', '101', '111'],
      '1': ['010', '110', '010', '010', '111'],
      '2': ['111', '001', '111', '100', '111'],
      '3': ['111', '001', '111', '001', '111'],
      '4': ['101', '101', '111', '001', '001'],
      '5': ['111', '100', '111', '001', '111'],
      '6': ['111', '100', '111', '101', '111'],
      '7': ['111', '001', '010', '010', '010'],
      '8': ['111', '101', '111', '101', '111'],
      '9': ['111', '101', '111', '001', '111'],
    };
    final text = '$number';
    final pixel = text.length == 1 ? 1.5 : 1.2;
    final gap = pixel;
    final glyphWidth = 3 * pixel;
    final totalWidth = text.length * glyphWidth + (text.length - 1) * gap;
    final origin = Offset(center.dx - totalWidth / 2, center.dy - 2.5 * pixel);
    for (var index = 0; index < text.length; index++) {
      _drawPixelGlyph(
        canvas,
        digits[text[index]]!,
        Offset(origin.dx + index * (glyphWidth + gap), origin.dy),
        pixel,
        const Color(0xfff7f0d9),
      );
    }
  }

  void _drawPixelGlyph(
    Canvas canvas,
    List<String> rows,
    Offset origin,
    double pixel,
    Color color,
  ) {
    final paint = Paint()..isAntiAlias = false;
    for (var row = 0; row < rows.length; row++) {
      for (var column = 0; column < rows[row].length; column++) {
        if (rows[row][column] != '1') continue;
        final rect = Rect.fromLTWH(
          origin.dx + column * pixel,
          origin.dy + row * pixel,
          pixel,
          pixel,
        );
        paint.color = const Color(0xaa211b13);
        canvas.drawRect(rect.shift(const Offset(.65, .65)), paint);
        paint.color = color;
        canvas.drawRect(rect, paint);
      }
    }
  }

  void _drawSteppedBadge(
    Canvas canvas,
    double x,
    double y,
    double size,
    Color color,
  ) {
    final scale = size / 26;
    final paint = Paint()
      ..isAntiAlias = false
      ..color = color;
    canvas.drawRect(
      Rect.fromLTWH(x + 6 * scale, y, 14 * scale, 2 * scale),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(x + 2 * scale, y + 2 * scale, 22 * scale, 2 * scale),
      paint,
    );
    canvas.drawRect(Rect.fromLTWH(x, y + 4 * scale, size, 18 * scale), paint);
    canvas.drawRect(
      Rect.fromLTWH(x + 2 * scale, y + 22 * scale, 22 * scale, 2 * scale),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(x + 6 * scale, y + 24 * scale, 14 * scale, 2 * scale),
      paint,
    );
  }
}
