import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';

import 'audio_test_doubles.dart';

/// Soundeffekte am echten Spielablauf (N7, Anforderung 8): Die App-Wurzel aus
/// `main.dart` läuft mit dem Recording-Backend; gesteuert wird ausschließlich
/// per echtem Touch (Ziehen von Teilen), geprüft am Backend-Log – jede
/// Auslösung ist damit headless und ohne Audiogerät deterministisch.
///
/// Seit dem Bilderbuch-Upgrade (AP1) startet die App auf dem Home-Screen;
/// das Puzzle öffnet die Karte „Puzzeln“, der Lautsprecher ist der Knopf
/// `touch-ton` der Kopfleiste.
void main() {
  late RecordingSoundBackend backend;

  const Key tonKnopf = ValueKey<String>('touch-ton');
  const Key homePuzzle = ValueKey<String>('home-puzzle');
  const Key navBuch = ValueKey<String>('touch-nav-buch');
  const Key navSpielen = ValueKey<String>('touch-nav-spielen');

  /// Startet die App und öffnet das Puzzle (Karte „Puzzeln“).
  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(520 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(LernolinoApp(soundBackend: backend));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(homePuzzle));
    await tester.pump(const Duration(milliseconds: 800));
  }

  PuzzleGame gameOf(WidgetTester tester) {
    final widget = tester.widget<GameWidget>(
      find.byWidgetPredicate((w) => w is GameWidget),
    );
    return widget.game! as PuzzleGame;
  }

  /// Zieht das Teil [pieceId] per Touch an die Mitte des Felds [slotIndex].
  Future<void> zieheTeilZuSlot(
    WidgetTester tester,
    PuzzleGame game,
    int pieceId,
    int slotIndex,
  ) async {
    final piece = game.pieces[pieceId];
    final slot = game.slots[slotIndex];
    final renderBox =
        tester.renderObject(
          find.byWidgetPredicate((w) => w is GameWidget),
        ) as RenderBox;
    final origin = renderBox.localToGlobal(Offset.zero);
    final from = origin + piece.absoluteCenter.toOffset();
    final to = origin + slot.slotCenter.toOffset();
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveBy(to - from);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 80));
  }

  setUp(() {
    backend = RecordingSoundBackend();
  });

  testWidgets(
    'N7-1: Beim Einrasten im richtigen Feld ertönt der kurze positive Ton',
    (tester) async {
      await pumpApp(tester);
      final game = gameOf(tester);

      await zieheTeilZuSlot(tester, game, 0, 0);

      expect(game.pieces[0].placed, isTrue, reason: 'Vorbedingung: Teil eingerastet');
      final plays = backend.plays;
      expect(plays, hasLength(1));
      expect(plays.single.asset, AudioService.snapAsset);
      expect(plays.single.volume, AudioService.effectVolume);
    },
  );

  testWidgets(
    'N7-2: Bei Fehlablage ertönt beim Zurückfedern der weiche Klang',
    (tester) async {
      await pumpApp(tester);
      final game = gameOf(tester);

      // Teil 0 landet bewusst auf dem falschen Feld 8.
      await zieheTeilZuSlot(tester, game, 0, 8);

      expect(game.pieces[0].placed, isFalse, reason: 'Fehlablage rastet nicht ein');
      final plays = backend.plays;
      expect(plays, hasLength(1));
      expect(plays.single.asset, AudioService.wrongAsset);
      expect(plays.single.volume, AudioService.effectVolume);
    },
  );

  testWidgets(
    'N7-3: Beim Lösen (9/9) ertönt der Erfolgsklang genau einmal – synchron zum Erfolgsmoment',
    (tester) async {
      await pumpApp(tester);
      final game = gameOf(tester);

      for (var i = 0; i < game.pieces.length; i++) {
        final piece = game.pieces.firstWhere((p) => !p.placed);
        await zieheTeilZuSlot(tester, game, piece.pieceId, piece.pieceId);
      }

      expect(game.phase.value, RoundPhase.celebrating, reason: 'Vorbedingung: Erfolgsmoment läuft');
      final solvedPlays = backend.plays
          .where((call) => call.asset == AudioService.solvedAsset)
          .toList();
      expect(solvedPlays, hasLength(1), reason: 'Genau ein Erfolgsklang pro Runde');
      // Synchron zum 9. Einrasten: snap → solved sind die letzten beiden.
      expect(backend.plays.last.asset, AudioService.solvedAsset);
      expect(backend.plays[backend.plays.length - 2].asset, AudioService.snapAsset);
      // Alle 9 Einrast-Momente waren hörbar.
      expect(
        backend.plays.where((call) => call.asset == AudioService.snapAsset),
        hasLength(9),
      );
    },
  );

  testWidgets(
    'N7-4: Schalter aus – weder Musik noch irgendein Effekt; Schalter an – alles wie gewohnt',
    (tester) async {
      await pumpApp(tester);
      final game = gameOf(tester);

      // Schalter ausschalten (Standard: an).
      await tester.tap(find.byKey(tonKnopf));
      await tester.pump(const Duration(milliseconds: 200));
      expect(backend.callsOf('stopLoop'), hasLength(1));
      final logLengthAfterToggle = backend.calls.length;

      // Richtige Ablage, Fehlablage und vollständiges Lösen – alles stumm.
      await zieheTeilZuSlot(tester, game, 0, 0);
      await zieheTeilZuSlot(tester, game, 1, 8);
      while (game.pieces.any((p) => !p.placed)) {
        final piece = game.pieces.firstWhere((p) => !p.placed);
        await zieheTeilZuSlot(tester, game, piece.pieceId, piece.pieceId);
      }
      expect(game.phase.value, RoundPhase.celebrating, reason: 'Spiel löst sich auch ohne Sound');
      expect(
        backend.calls.length,
        logLengthAfterToggle,
        reason: 'Im Aus-Zustand erreicht keine Musik und kein Effekt das '
            'Backend – auch nicht beim Einrasten, Lösen oder bei Fehlablage.',
      );

      // Wieder einschalten: Musik sofort, Effekte wie gewohnt. Dazu die
      // laufende Runde beenden (Overlay weg) und die nächste spielen.
      await tester.pump(const Duration(milliseconds: 700));
      await tester.tap(find.text('Weiter'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(tonKnopf));
      await tester.pump(const Duration(milliseconds: 200));

      expect(backend.callsOf('startLoop'), hasLength(2), reason: 'Musik sofort wieder an');
      final next = gameOf(tester);
      await zieheTeilZuSlot(tester, next, 0, 0);
      expect(
        backend.plays.where((call) => call.asset == AudioService.snapAsset),
        hasLength(1),
        reason: 'Nach dem Einschalten ertönt der Einrast-Ton wieder.',
      );
    },
  );

  testWidgets(
    'N6-1: Hintergrundmusik läuft ab App-Start und über alle Bereiche weiter',
    (tester) async {
      await pumpApp(tester);

      expect(backend.callsOf('startLoop'), hasLength(1));

      await tester.tap(find.byKey(navBuch));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(navSpielen));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(homePuzzle));
      await tester.pump(const Duration(milliseconds: 800));

      expect(
        backend.callsOf('startLoop'),
        hasLength(1),
        reason: 'Reiterwechsel und pausiertes Game dürfen die Musik nicht '
            'anfassen (Entwurf N6, Abschnitt 1).',
      );
      expect(backend.callsOf('stopLoop'), isEmpty);
      expect(backend.callsOf('pauseLoop'), isEmpty);
    },
  );
}
