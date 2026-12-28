import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../app_theme.dart';
import '../../fehlerberichte/fehler_melder.dart';
import 'board_card.dart';
import 'board_slot.dart';
import 'confetti.dart';
import 'motive_art.dart';
import 'motive_cache.dart';
import 'puzzle_piece.dart';
import 'puzzle_repository.dart';

/// Phase einer Puzzle-Runde (N1).
///
/// Die einzige Brücke zum Flutter-Teil ist der [PuzzleGame.phase]-Notifier:
/// Der Screen reagiert auf `celebrating` (Erfolgsmoment läuft im Spiel,
/// Overlay nach 600 ms) und setzt auf `awaitingNext`, bis `loadPuzzle` die
/// nächste Runde mit `playing` startet. Ein [ValueNotifier] gibt seinen Wert
/// an jeden späteren Subscriber weiter – die Kette hängt damit nicht am
/// Zeitpunkt eines Callback-Abos.
enum RoundPhase {
  /// Runde läuft: Teile dürfen gezogen und platziert werden.
  playing,

  /// Alle 9 Teile eingerastet: Erfolgsmoment läuft (Konfetti + Brett-Hüpfer).
  celebrating,

  /// Belohnungs-Overlay ist sichtbar; „Weiter“ startet die nächste Runde.
  awaitingNext,
}

/// Reine Lösungserkennung (N1): Ab 9 von 9 platzierten Teilen ist das Puzzle
/// gelöst – unabhängig davon, in welchem Pfad ein Teil platziert wurde.
bool isBoardSolved(int placedCount) =>
    placedCount >= PuzzleRepository.piecesPerPuzzle;

/// Akustische Hinweise des Spiels (N7, Entwurf Abschnitt 3).
///
/// Das Game feuert die Cues **immer** – das Gating (Schalter an/aus)
/// übernimmt allein der `AudioService`. Ohne Verdrahtung durch den
/// Puzzle-Screen ist jedes Cue ein No-Op: Das Spiel bleibt dadurch ohne
/// Sound voll funktionsfähig und alle Bestandstests laufen unangetastet
/// (Anforderung 8 der Nachtrag-3-Spezifikation).
class AudioCues {
  const AudioCues({this._onPlaced, this._onReturned, this._onSolved});

  /// No-Op-Default: alle Cues ohne Wirkung.
  static const AudioCues none = AudioCues();

  /// Positiver Ton beim Einrasten eines Teils (N7-1) – gefeuert in der
  /// Platzierungs-Mutation, dort wo der Snap-Bounce startet.
  final void Function()? _onPlaced;

  /// Weicher Klang bei Fehlablage (N7-2) – gefeuert im Rückforderungspfad,
  /// beim Start der Rückfederung.
  final void Function()? _onReturned;

  /// Erfolgsklang beim gelösten Puzzle (N7-3) – gefeuert im Phase-Übergang
  /// `playing → celebrating`, exakt einmal pro Runde, im selben Tick wie
  /// Konfetti und Brett-Hüpfer.
  final void Function()? _onSolved;

  void onPlaced() => _onPlaced?.call();

  void onReturned() => _onReturned?.call();

  void onSolved() => _onSolved?.call();
}

/// Das Bild-Puzzle als Flame-Game (AP3), im Bilderbuch-Stil (Entwurf 02).
///
/// Eine Instanz wird für alle Puzzles wiederverwendet – `loadPuzzle` tauscht
/// nur das Motiv (Entwurf, Abschnitt 1). Das Spiel hält die weiße Karte mit
/// dem 3×3-Brett (leere Felder gestrichelt), die Ablage darunter (zwei
/// Reihen à fünf bzw. vier Teile mit weißem Stanzrand, leicht gedreht) und
/// den Erfolgsmoment (Brett-Hüpfer
/// + Konfetti). Die Belohnungslogik selbst bleibt in `ProgressState` (AP2);
/// das Spiel meldet nur [onPuzzleSolved].
///
/// N1: Die Lösungserkennung hängt an keinem Zufalls-/Zeitpfad mehr. Der
/// Zähler [placedCount] ist eine reine Invariante der platzierten Teile und
/// wird **nach jeder Platzierungs-Mutation** über [isBoardSolved] geprüft.
/// Der Übergang zu [RoundPhase.celebrating] passiert genau einmal pro Runde
/// (Guard über die Phase) und im selben Tick wie das Einrasten – nicht erst
/// nach einem Countdown, der bei pausiertem Loop stehen bleiben kann.
class PuzzleGame extends FlameGame {
  PuzzleGame({
    required this.onPuzzleSolved,
    PuzzleRepository? repository,
    Future<ui.Image> Function(PuzzleSpec spec)? motiveLoader,
    AudioCues? audioCues,
    this.onBereit,
  }) : repository = repository ?? PuzzleRepository(),
       _motiveLoader = motiveLoader ?? MotiveAssets.load,
       audioCues = audioCues ?? AudioCues.none;

  /// Feuert genau einmal pro gelöster Runde (automatische Lösungserkennung,
  /// Anforderung 4) – synchron beim Übergang in [RoundPhase.celebrating].
  final void Function(PuzzleSpec spec) onPuzzleSolved;

  /// Akustische Cues der Runde (N7): Default No-Op; der Puzzle-Screen
  /// verdrahtet sie mit dem AudioService aus dem AudioScope.
  AudioCues audioCues;

  final PuzzleRepository repository;

  /// Lädt das Motiv einer Runde. Produktionspfad ist [MotiveAssets.load]
  /// (echte, asynchrone Asset-Dekodierung); Tests können hier den
  /// Geräte-Ablauf nachstellen (spät ankommendes Bild, siehe
  /// `test/puzzle_real_asset_path_test.dart`).
  final Future<ui.Image> Function(PuzzleSpec spec) _motiveLoader;

  /// Phase der laufenden Runde (N1): einziger Übergang `playing →
  /// celebrating` pro Runde; `loadPuzzle` resettet auf `playing`.
  final ValueNotifier<RoundPhase> phase = ValueNotifier<RoundPhase>(
    RoundPhase.playing,
  );

  /// Mindestabstand von Brett und Ablage zum Rand der Spielfläche.
  static const double boardMargin = 16;

  /// Maximale Brettkante (Entwurf 02: 3 × 200 dp).
  static const double boardMaxEdge =
      BilderbuchMasse.brettZelle * PuzzleRepository.boardColumns;

  /// Abstand zwischen Teilen einer Ablage-Reihe (dp in Entwurfsgröße).
  static const double _trayItemGap = 6;

  /// Freiraum unter der untersten Ablage-Reihe (deckt die Drehung der Teile).
  static const double _trayBottomInset = 12;

  /// Teile in der ersten Ablage-Reihe (5 + 4, Entwurf Abschnitt 4).
  static const int _trayFirstRow = BilderbuchMasse.ablageProReihe;

  /// Laufende Runde – `null` vor dem ersten `loadPuzzle` und während einer
  /// Runde lädt (N1: in dem Fenster springen Drops nur zurück).
  PuzzleSession? session;

  ui.Image? _motive;

  final List<BoardSlot> slots = <BoardSlot>[];
  final List<PuzzlePiece> pieces = <PuzzlePiece>[];

  late final ConfettiBurst confetti = ConfettiBurst();
  final BoardCard _card = BoardCard();

  double _cell = 0;
  double _trayScale = BilderbuchMasse.ablageTeilFaktor;
  double _trayTop = 0;

  /// Maßstab des Bilderbuch-Layouts (1,0 = Entwurfsgröße 800 × 1280); der
  /// Screen setzt ihn aus [BilderbuchSkala]. Eine Änderung rechnet das
  /// Layout neu.
  double get skala => _skala;
  double _skala = 1;

  set skala(double wert) {
    if (wert == _skala) return;
    _skala = wert;
    // Vor dem ersten Layout der Spielfläche rechnet erst `onGameResize`.
    if (_hatLayout) _applyLayout();
  }

  /// Ob die Spielfläche schon eine Größe hat (vorher hat `size` keinen Wert).
  bool _hatLayout = false;

  /// Countdown bis zum Brett-Hüpfer (nach dem Snap-Bounce des letzten Teils).
  double _hopDelay = -1;

  /// Fortschritt des Hüpfers 0..1.
  double _hopProgress = 0;
  bool _hopActive = false;

  /// Reine Invariante (N1): Anzahl der im Brett eingerasteten Teile, 0..9.
  /// Abgeleitet aus den Teilen selbst – es gibt keinen zweiten Zähler, der
  /// driftet oder während des asynchronen Motiv-Ladens still steht.
  int get placedCount => pieces.where((piece) => piece.placed).length;

  /// Bremse der Meldungen fehlgeschlagenen Motiv-Ladens: höchstens drei
  /// verschiedene Motive je Spiel – fällt ein Gerät bei jedem Motiv auf die
  /// Malerei zurück, ist die Ursache nach der ersten Meldung bekannt.
  final Fehlermeldebremse _ladeBremse = Fehlermeldebremse();

  /// Lädt das Motiv [spec] (PNG-Asset, AP5) und startet eine neue Runde
  /// (gleiche Instanz!).
  ///
  /// Die Phase wird **sofort** (vor dem asynchronen Dekodieren) auf `playing`
  /// zurückgesetzt und die laufende Session weggeräumt: Solange keine Runde
  /// geladen ist, springen Drops sanft zurück, statt still zu verfallen.
  ///
  /// Scheitert das Laden des Assets, fällt die Runde auf die deterministische
  /// Malerei ([MotiveArt]) zurück – ein defektes/fehlendes Asset darf das
  /// Spiel nie dauerhaft im Zustand „Runde noch nicht geladen“ lassen
  /// (N1-Grundsatz: kein Zustand, in dem nichts passiert). Der Fehlschlag
  /// wird an die Fehlerberichte gemeldet (AP3), mit dem Asset-Pfad als
  /// technischem Kontext – ein nur auf dem Gerät auftretender Dekodierfehler
  /// bleibt so nicht unbemerkt.
  Future<void> loadPuzzle(PuzzleSpec spec) async {
    _resetRound();
    ui.Image image;
    try {
      image = await _motiveLoader(spec);
    } on Object catch (fehler, stackTrace) {
      _ladeBremse.melde(
        FehlerMitKontext(
          kontext: 'Puzzlemotiv laden ${spec.asset}',
          ursache: fehler,
        ),
        stackTrace,
        quelle: spec.asset,
      );
      image = await MotiveArt.paint(spec);
    }
    if (isRemoved) return;
    _motive = image;
    session = PuzzleSession(spec: spec, trayOrder: repository.nextTrayOrder());
    if (isMounted) {
      _syncRound();
    }
  }

  /// Startet die nächste Runde (N1): Motiv nach der laufenden Session,
  /// Round-Robin über alle 15 Motive (Anforderung 6).
  Future<void> loadNextPuzzle() {
    final nextId = (session?.spec.id ?? 0) + 1;
    return loadPuzzle(repository.specForPuzzleNumber(nextId));
  }

  /// Setzt die Runde zurück: Phase `playing`, Board-/Hüpfer-Zustand sauber.
  void _resetRound() {
    phase.value = RoundPhase.playing;
    session = null;
    _hopDelay = -1;
    _hopActive = false;
    _hopProgress = 0;
    _setBoardScale(1);
    for (final slot in slots) {
      slot.occupied = false;
    }
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await _addStaticComponents();
  }

  /// Die Spielfläche malt keine eigene Farbe: Das GameWidget füllt seinen
  /// Hintergrund mit `backgroundColor()` – Flames Standard ist undurchsichtiges
  /// Schwarz und würde den Bilderbuch-Hintergrund (Wiese `bg_wiese`) um Brett
  /// und Ablage verdecken. Transparent lässt die Wiese durchscheinen, wie in
  /// Entwurf 02/03 (die weiße Brettkarte zeichnet [BoardCard] selbst).
  @override
  Color backgroundColor() => BilderbuchFarben.durchsichtig;

  /// Ob alle Bauteile (Teile samt Drag-Erkennung, Konfetti) montiert sind.
  ///
  /// Flame hängt neu hinzugefügte Komponenten an die Lebenszyklus-Wartes-
  /// schlange und montiert sie erst im nächsten Update. Erst dann ist die
  /// Drag-Erkennung beim GameWidget angemeldet. Das GameWidget ruft nach dem
  /// Laden einmal `update(0)` aus – aber nur, wenn das Spiel nicht pausiert
  /// ist. Startet die App auf dem Home-Screen (UI-Upgrade AP1), darf das
  /// Spiel deshalb erst pausiert werden, wenn es so weit ist; darüber
  /// informiert [onBereit] (genau einmal).
  bool get bereit => _bereit;
  bool _bereit = false;

  /// Feuert genau einmal, sobald das Spiel zum ersten Mal montiert ist.
  final void Function()? onBereit;

  void _meldeBereit() {
    if (_bereit || pieces.isEmpty) return;
    if (pieces.any((p) => !p.isMounted)) return;
    _bereit = true;
    onBereit?.call();
  }

  Future<void> _addStaticComponents() async {
    _card.priority = 1;
    await add(_card);
    for (var i = 0; i < PuzzleRepository.piecesPerPuzzle; i++) {
      final slot = BoardSlot(slotIndex: i)..priority = 5 + i;
      slots.add(slot);
      await add(slot);
    }
    for (var i = 0; i < PuzzleRepository.piecesPerPuzzle; i++) {
      final piece = PuzzlePiece(
        pieceId: i,
        motiveImage: _motive ?? await MotiveArt.paint(_fallbackSpec),
        srcRect: _srcRectFor(i),
        onDrop: _handleDrop,
      );
      piece.priority = 10 + i;
      pieces.add(piece);
      await add(piece);
    }
    confetti.priority = 200;
    await add(confetti);
    _syncRound();
    _applyLayout();
  }

  static const PuzzleSpec _fallbackSpec = PuzzleSpec(
    id: 0,
    asset: 'assets/motives/motive_01.webp',
    hueSeed: 32,
  );

  Rect _srcRectFor(int pieceId) {
    final cell = _motive?.width ?? MotiveArt.size;
    final pieceEdge = cell / PuzzleRepository.boardColumns;
    final col = pieceId % PuzzleRepository.boardColumns;
    final row = pieceId ~/ PuzzleRepository.boardColumns;
    return Rect.fromLTWH(
      col * pieceEdge,
      row * pieceEdge,
      pieceEdge,
      pieceEdge,
    );
  }

  /// Setzt Teile und Felder für die aktuelle Runde zurück (neues Motiv).
  ///
  /// Aufrufer: `_addStaticComponents` (erster Mount) und `loadPuzzle` (nach
  /// dem Dekodieren). Die Session selbst bleibt unangetastet – sie wurde von
  /// `loadPuzzle` gesetzt, `_resetRound` räumt sie nur zu Rundenbeginn weg.
  void _syncRound() {
    final image = _motive;
    if (image == null || session == null) return;
    for (final piece in pieces) {
      piece.updateMotive(
        image,
        _srcRectFor(piece.pieceId),
        _trayHomeFor(piece.pieceId),
      );
      piece.priority = 10 + piece.pieceId;
    }
    _applyLayout();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _applyLayout();
  }

  /// Berechnet Brett/Ablage neu und positioniert Karte, Felder sowie Teile
  /// (Entwurf 02_puzzle, Maße in [BilderbuchMasse], skaliert über [skala]).
  ///
  /// Die Zellenkante ist so groß wie möglich, sodass Brett (mit Karte und
  /// Abstand) und zwei Ablage-Reihen (fünf Teile à 0,85 der Kante) in die
  /// Fläche passen; die Brettkante bleibt über die Runde fest, damit sich
  /// das Brett während des Spiels nicht verschiebt. Reicht die Höhe für
  /// 0,85-Teile nicht, bleiben die Teile mindestens 72 dp und das Brett
  /// schrumpft.
  void _applyLayout() {
    final w = size.x;
    final h = size.y;
    if (w <= 0 || h <= 0) return;
    _hatLayout = true;
    if (pieces.isEmpty) return;

    final s = _skala;
    final rand = math.max(boardMargin, BilderbuchMasse.ablageAussen * s);
    final f = BilderbuchMasse.ablageTeilFaktor;
    const zeilen = 2;

    // Alles in Entwurfs-Einheiten (Bildschirm / Skala) rechnen.
    final breite = w / s;
    final hoehe = h / s;
    final fest =
        BilderbuchMasse.brettAbstand +
        2 * BilderbuchMasse.brettKartePadding +
        2 * BilderbuchMasse.brettZellGap +
        BilderbuchMasse.ablageAbstand +
        (zeilen - 1) * BilderbuchMasse.ablageZeilenGap +
        _trayBottomInset;
    var cell = math.min(
      BilderbuchMasse.brettZelle,
      math.min(
        (hoehe - fest) / (PuzzleRepository.boardColumns + zeilen * f),
        math.min(
          (breite -
                  2 * BilderbuchMasse.fortschrittAussen -
                  2 * BilderbuchMasse.brettKartePadding -
                  2 * BilderbuchMasse.brettZellGap) /
              PuzzleRepository.boardColumns,
          (breite - 2 * rand / s - (_trayFirstRow - 1) * _trayItemGap) /
              (_trayFirstRow * f),
        ),
      ),
    );
    var trayScale = f;
    final minTeil = BilderbuchMasse.touchMin / s;
    if (cell * f < minTeil) {
      cell = math.max(
        1.0,
        math.min(
          cell,
          (hoehe - fest - zeilen * minTeil) / PuzzleRepository.boardColumns,
        ),
      );
      trayScale = minTeil / cell;
    }

    _cell = cell * s;
    _trayScale = trayScale;
    final gap = BilderbuchMasse.brettZellGap * s;
    final pad = BilderbuchMasse.brettKartePadding * s;
    final edge =
        PuzzleRepository.boardColumns * _cell +
        (PuzzleRepository.boardColumns - 1) * gap;
    final boardX = (w - edge) / 2;
    final boardTop = BilderbuchMasse.brettAbstand * s;

    _card
      ..skala = s
      ..position = Vector2(boardX - pad, boardTop)
      ..size = Vector2(edge + 2 * pad, edge + 2 * pad);

    for (final slot in slots) {
      final col = slot.slotIndex % PuzzleRepository.boardColumns;
      final row = slot.slotIndex ~/ PuzzleRepository.boardColumns;
      slot.setzeLayout(
        skala: s,
        position: Vector2(
          boardX + col * (_cell + gap),
          boardTop + pad + row * (_cell + gap),
        ),
        size: Vector2.all(_cell),
      );
    }

    _trayTop = boardTop + edge + 2 * pad + BilderbuchMasse.ablageAbstand * s;

    for (final piece in pieces) {
      // Basisgröße der Teile = Feldgröße: Skalierung 1.0 (platziert) deckt das
      // Feld exakt ab, 1.08 (gegriffen) und _trayScale (Ablage) bauen darauf
      // auf. Die natürliche Motiv-Kante (z. B. 300 px) wird nie dargestellt.
      piece.size = Vector2.all(_cell);
      piece.homeScale = _trayScale;
      piece.skala = s;
      final home = _trayHomeFor(piece.pieceId);
      piece.home = home;
      piece.homeAngle = _trayAngleFor(piece.pieceId);
      if (!piece.placed && !piece.dragging) {
        piece.position = home.clone();
        piece.scale = Vector2.all(_trayScale);
        piece.angle = piece.homeAngle;
      }
    }
  }

  /// Reihenfolge der Ablage der laufenden Runde; vor der ersten Runde die
  /// natürliche Reihenfolge 0..8.
  List<int> get _ablageReihenfolge =>
      session?.trayOrder ??
      List<int>.generate(PuzzleRepository.piecesPerPuzzle, (i) => i);

  /// Wohnort (Mitte) des Teils [pieceId]: fester Platz in der Ablage der
  /// Runde – erste Reihe fünf Teile, zweite Reihe vier, beide mittig
  /// (Entwurf 02). Die Plätze bleiben über die Runde fest, eingelegte Teile
  /// hinterlassen eine Lücke; ein Zusammenrücken der Rest-Teile ist nicht
  /// Teil dieses Pakets.
  Vector2 _trayHomeFor(int pieceId) {
    final index = _ablageReihenfolge.indexOf(pieceId).clamp(0, pieces.length - 1);
    final row = index ~/ _trayFirstRow;
    final col = index % _trayFirstRow;
    final rowLength = row == 0
        ? _trayFirstRow
        : PuzzleRepository.piecesPerPuzzle - _trayFirstRow;
    final pieceEdge = _cell * _trayScale;
    final gap = _trayItemGap * _skala;
    final rowWidth = rowLength * pieceEdge + (rowLength - 1) * gap;
    final x = (size.x - rowWidth) / 2 + col * (pieceEdge + gap) + pieceEdge / 2;
    final y =
        _trayTop +
        row * (pieceEdge + BilderbuchMasse.ablageZeilenGap * _skala) +
        pieceEdge / 2;
    return Vector2(x, y);
  }

  /// Ruhe-Winkel des Teils nach seinem Platz in der Ablage (leicht gedreht,
  /// wie im Entwurf).
  double _trayAngleFor(int pieceId) {
    final index = _ablageReihenfolge.indexOf(pieceId);
    if (index < 0) return 0;
    final grad = BilderbuchMasse.ablageWinkel[index % BilderbuchMasse.ablageWinkel.length];
    return grad * math.pi / 180;
  }

  void _handleDrop(PuzzlePiece piece) {
    // Keine halb geladene Runde und keine laufende Feier: Drops federn sanft
    // zurück, statt still zu verfallen (N1, Diagnose a).
    if (session == null || phase.value != RoundPhase.playing) {
      piece.springHome();
      return;
    }
    final slot = slots[piece.pieceId];
    if (!slot.occupied && slot.acceptsPieceAt(piece.absoluteCenter)) {
      _placePiece(piece);
    } else {
      // Daneben: sanft zurückfedern + oranger Puls – kein rotes X. Der
      // weiche Fehlton (N7-2) startet mit der Rückfederung.
      audioCues.onReturned();
      piece.springHome();
    }
  }

  void _placePiece(PuzzlePiece piece) {
    final slot = slots[piece.pieceId];
    slot.occupied = true;
    slot.flash();
    session?.place(piece.pieceId);
    piece.snapToSlot(slot.slotCenter);
    confetti.burst(slot.slotCenter, count: 12, sparkle: true);
    // Positiver Einrast-Ton (N7-1) im Moment des Einrastens.
    audioCues.onPlaced();
    // N1: Lösungserkennung nach JEDEM Platzieren – synchron, ohne Countdown.
    _checkSolved();
  }

  /// Lösungserkennung (N1): genau ein Übergang `playing → celebrating` pro
  /// Runde, im selben Tick wie das Einrasten des letzten Teils. [onPuzzleSolved]
  /// feuert sofort (ein Schreiber, AP2); das Overlay steuert der Screen per
  /// Phase-Listener (600 ms Erfolgsmoment davor).
  void _checkSolved() {
    if (phase.value != RoundPhase.playing) return;
    if (!isBoardSolved(placedCount)) return;
    phase.value = RoundPhase.celebrating;
    _startSuccessMoment();
    // Erfolgsklang (N7-3) synchron zum Erfolgsmoment – derselbe Tick wie
    // Konfetti und Brett-Hüpfer, genau einmal pro Runde (Phase-Guard).
    audioCues.onSolved();
    final spec = session?.spec;
    if (spec != null) {
      onPuzzleSolved(spec);
    }
  }

  /// Erfolgsmoment: Konfetti sofort, Brett-Hüpfer nach dem Snap-Bounce
  /// (400 ms, Entwurf Abschnitt 4). Das Overlay zeigt der Screen 600 ms nach
  /// dem Übergang in `celebrating` (Timer beim Screen-Widget, N1).
  void _startSuccessMoment() {
    final boardCenter = slots.first.slotCenter + Vector2(0, _cell);
    confetti.burst(boardCenter);
    _hopDelay = 0.25;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _meldeBereit();
    if (_hopDelay > 0) {
      _hopDelay -= dt;
      if (_hopDelay <= 0) {
        _hopDelay = -1;
        _hopActive = true;
        _hopProgress = 0;
      }
    } else if (_hopActive) {
      _hopProgress += dt / 0.4;
      if (_hopProgress >= 1) {
        _hopProgress = 0;
        _hopActive = false;
        _setBoardScale(1);
      } else {
        // Hüpfer: hoch mit easeOutBack, runter mit easeIn.
        final t = _hopProgress;
        final lift = t < 0.5 ? _hopUp(t / 0.5) : 1 - (t - 0.5) / 0.5;
        _setBoardScale(1 + 0.05 * lift);
      }
    }
  }

  static double _hopUp(double t) => 1 - (1 - t) * (1 - t);

  /// Brett-Hüpfer: Die Felder und die eingelegten Teile wachsen um bis zu 5 %
  /// um ihre Mitte – der Maßstab steht auf den Feldern ([BoardSlot.scale],
  /// 1,0 in Ruhe) und auf den Teilen. Die Karte bleibt liegen, die Teile
  /// decken ihre Felder weiter ab, nichts verschiebt sich.
  void _setBoardScale(double s) {
    for (final slot in slots) {
      slot.huepfMassstab = s;
    }
    for (final piece in pieces) {
      if (piece.placed && !piece.isAnimating) {
        piece.scale = Vector2.all(s);
      }
    }
  }

  /// Nur für Tests: löst die aktuelle Runde über den echten Platzierpfad
  /// (Snap, Lösungserkennung, Erfolgsmoment).
  @visibleForTesting
  void debugCompletePuzzle() {
    final remaining = session?.unplacedPieces.toList();
    if (remaining == null) return;
    for (final pieceId in remaining) {
      _placePiece(pieces[pieceId]);
    }
  }

  @override
  void onDispose() {
    phase.dispose();
    super.onDispose();
  }
}
