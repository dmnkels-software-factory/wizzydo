import 'dart:math';

/// Ein Puzzle-Motiv (AP3, Assets in AP5).
///
/// Die 15 Puzzles des Prototyps unterscheiden sich nur im Motiv, nicht in der
/// Mechanik (Spezifikation, Annahme 3). [asset] zeigt auf das PNG-Asset
/// (1024 px; seit Issue #44 die bytegleich übernommenen Owner-Bilder);
/// [hueSeed] steuert die Streu-Deko der Malerei (Not-Fallback-Pfad).
class PuzzleSpec {
  const PuzzleSpec({required this.id, required this.asset, required this.hueSeed});

  /// Fortlaufende Nummer des Motivs: 1..15.
  final int id;

  /// Pfad des Motiv-Assets.
  final String asset;

  /// Seed der Kunst-Malerei (Determinismus in Tests/Fallback).
  final int hueSeed;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is PuzzleSpec && other.id == id;

  @override
  int get hashCode => id;

  @override
  String toString() => 'PuzzleSpec(id: $id, asset: $asset)';
}

/// UI-unabhängige Logik einer laufenden Puzzle-Runde (AP3).
///
/// Reiner Dart-Zustand ohne Flutter-/Flame-Importe: Lösungserkennung und
/// Ablage-Reihenfolge sind damit direkt unit-testbar (Entwurf, Abschnitt 7).
/// Die Sitzung stirbt mit dem Puzzle – der Buch-Fortschritt lebt separat in
/// `ProgressState` (AP2).
class PuzzleSession {
  /// Neue Runde über [spec]; [trayOrder] legt die Ablage-Reihenfolge fest
  /// (für Tests injizierbar, sonst zufällig gemischt).
  PuzzleSession({required this.spec, List<int>? trayOrder})
    : trayOrder = List<int>.unmodifiable(
        trayOrder ?? PuzzleRepository.shuffledTrayOrder(),
      ),
      assert(
        trayOrder == null || _isValidTrayOrder(trayOrder),
        'trayOrder muss jede Teile-Nummer genau einmal enthalten.',
      );

  /// Motiv der Runde.
  final PuzzleSpec spec;

  /// Reihenfolge der 9 Teile in der Ablage (unten im Spielbildschirm).
  final List<int> trayOrder;

  final Set<int> _placedPieces = <int>{};

  /// Anzahl der Teile pro Puzzle (3×3-Raster, Entwurfsentscheidung).
  int get pieceCount => PuzzleRepository.piecesPerPuzzle;

  /// Lösungserkennung: genau 9 von 9 Teilen richtig platziert (Anforderung 4).
  bool get isSolved => _placedPieces.length == pieceCount;

  /// Ob [pieceId) bereits im Brett sitzt.
  bool isPlaced(int pieceId) => _placedPieces.contains(pieceId);

  /// Noch nicht platzierte Teile in Ablage-Reihenfolge.
  List<int> get unplacedPieces =>
      trayOrder.where((pieceId) => !_placedPieces.contains(pieceId)).toList();

  /// Platziert [pieceId] (nur die Spielmechanik ruft das mit dem richtigen
  /// Feld). Liefert `true`, wenn das Teil dadurch neu platziert wurde.
  bool place(int pieceId) {
    RangeError.checkValueInInterval(
      pieceId,
      0,
      pieceCount - 1,
      'pieceId',
    );
    return _placedPieces.add(pieceId);
  }

  static bool _isValidTrayOrder(List<int> order) {
    if (order.length != PuzzleRepository.piecesPerPuzzle) return false;
    final seen = <int>{};
    for (final pieceId in order) {
      if (pieceId < 0 || pieceId >= PuzzleRepository.piecesPerPuzzle) {
        return false;
      }
      if (!seen.add(pieceId)) return false;
    }
    return true;
  }
}

/// Stellt die 15 Puzzle-Motive bereit und mischt die Ablage (AP3).
class PuzzleRepository {
  /// Erzeugt die Repository; [random] macht das Mischen deterministisch
  /// (Tests) – ohne Angabe wird echt gemischt.
  PuzzleRepository({this.random});

  final Random? random;

  /// Anzahl der Puzzle-Motive im Prototyp (Spezifikation: 15 Puzzles).
  static const int motiveCount = 15;

  /// Teile pro Puzzle: 3×3-Raster (Entwurf, Abschnitt 4).
  static const int piecesPerPuzzle = 9;

  /// Spalten des Bretts.
  static const int boardColumns = 3;

  static final List<PuzzleSpec> _motives = List<PuzzleSpec>.unmodifiable(<PuzzleSpec>[
    PuzzleSpec(id: 1, asset: 'assets/motives/motive_01.png', hueSeed: 12),
    PuzzleSpec(id: 2, asset: 'assets/motives/motive_02.png', hueSeed: 32),
    PuzzleSpec(id: 3, asset: 'assets/motives/motive_03.png', hueSeed: 52),
    PuzzleSpec(id: 4, asset: 'assets/motives/motive_04.png', hueSeed: 88),
    PuzzleSpec(id: 5, asset: 'assets/motives/motive_05.png', hueSeed: 118),
    PuzzleSpec(id: 6, asset: 'assets/motives/motive_06.png', hueSeed: 148),
    PuzzleSpec(id: 7, asset: 'assets/motives/motive_07.png', hueSeed: 168),
    PuzzleSpec(id: 8, asset: 'assets/motives/motive_08.png', hueSeed: 192),
    PuzzleSpec(id: 9, asset: 'assets/motives/motive_09.png', hueSeed: 212),
    PuzzleSpec(id: 10, asset: 'assets/motives/motive_10.png', hueSeed: 235),
    PuzzleSpec(id: 11, asset: 'assets/motives/motive_11.png', hueSeed: 262),
    PuzzleSpec(id: 12, asset: 'assets/motives/motive_12.png', hueSeed: 288),
    PuzzleSpec(id: 13, asset: 'assets/motives/motive_13.png', hueSeed: 312),
    PuzzleSpec(id: 14, asset: 'assets/motives/motive_14.png', hueSeed: 336),
    PuzzleSpec(id: 15, asset: 'assets/motives/motive_15.png', hueSeed: 358),
  ]);

  /// Alle 15 Motive (unveränderlich).
  List<PuzzleSpec> get all => _motives;

  /// Motiv zur Puzzle-Nummer (1-basiert). Nach dem 15. Puzzle geht es
  /// round-robin weiter – bei vollem Buch gibt es keine Belohnung mehr
  /// (Anforderung 6), das Puzzeln selbst darf aber weitergehen.
  PuzzleSpec specForPuzzleNumber(int puzzleNumber) {
    assert(
      puzzleNumber >= 1,
      'Puzzle-Nummern sind 1-basiert ($puzzleNumber).',
    );
    final index = (puzzleNumber - 1) % motiveCount;
    return _motives[index];
  }

  /// Neue gemischte Ablage für eine Runde (nutzt das Repository-[Random]).
  List<int> nextTrayOrder() => shuffledTrayOrder(random);

  /// Mischt die Ablage: jede der 9 Teile-Nummern genau einmal (Entwurf,
  /// Abschnitt 7). Die Reihenfolge ist garantiert nicht die sortierte Folge,
  /// damit die Ablage nie zufällig „fertig sortiert“ wirkt.
  static List<int> shuffledTrayOrder([Random? random]) {
    final order = List<int>.generate(piecesPerPuzzle, (i) => i);
    final rng = random ?? Random();
    do {
      order.shuffle(rng);
    } while (_isSorted(order));
    return order;
  }

  static bool _isSorted(List<int> order) {
    for (var i = 0; i < order.length; i++) {
      if (order[i] != i) return false;
    }
    return true;
  }
}
