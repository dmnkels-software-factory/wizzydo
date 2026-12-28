import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_screen.dart';
import 'package:lernolino/ui/screens/puzzle_done/puzzle_belohnung.dart';
import 'package:lernolino/ui/widgets/teile_balken.dart';

/// N1 – Erfolgskette „9/9 platziert → Erfolgsmoment → Belohnungs-Overlay →
/// Weiter → nächstes Puzzle → Abschluss-Feier“ mit echten Touch-Drags.
///
/// Regressionstests auf Ursachenebene des gemeldeten Fehlers („Puzzle fertig
/// gestellt – nichts passiert“):
/// * Kette hängt nicht am Abo-Zeitpunkt eines Callbacks (Phase-Notifier,
///   Ursachen b/e),
/// * Kette über Reiterwechsel/Pause hinweg ohne Verlust (Timer beim Screen,
///   Ursache c),
/// * Dispose während der Kette reißt nichts.
void main() {
  ProgressController controller = ProgressController();
  var celebrations = 0;

  Future<void> pumpScreen(
    WidgetTester tester, {
    bool active = true,
    ProgressController? progress,
  }) async {
    await tester.pumpWidget(
      ProgressScope(
        controller: progress ?? controller,
        child: MaterialApp(
          home: PuzzleScreen(
            active: active,
            onCelebration: () => celebrations++,
          ),
        ),
      ),
    );
    // Game mounten und erstes Motiv laden lassen.
    await tester.pump(const Duration(milliseconds: 400));
  }

  PuzzleGame gameOf(WidgetTester tester) {
    final widget = tester.widget<GameWidget>(
      find.byWidgetPredicate((w) => w is GameWidget),
    );
    return widget.game! as PuzzleGame;
  }

  /// Zieht ein noch nicht platziertes Teil per echtem Touch in sein Feld.
  Future<void> dragOnePiece(WidgetTester tester, PuzzleGame game) async {
    final piece = game.pieces.firstWhere((p) => !p.placed);
    final slot = game.slots[piece.pieceId];
    final origin =
        (tester.renderObject(
          find.byWidgetPredicate((w) => w is GameWidget),
        ) as RenderBox).localToGlobal(Offset.zero);
    final from = origin + piece.absoluteCenter.toOffset();
    final to = origin + slot.slotCenter.toOffset();
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveBy(to - from);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 80));
  }

  Future<void> solveByDrag(WidgetTester tester, PuzzleGame game) async {
    for (var i = 0; i < 9; i++) {
      await dragOnePiece(tester, game);
    }
  }

  void resetAll() {
    controller = ProgressController();
    celebrations = 0;
  }

  setUp(resetAll);

  testWidgets(
    'Anforderung 10: 9 echte Touch-Drags → Erfolgsmoment sofort, '
    'Belohnungs-Overlay erscheint',
    (tester) async {
      await pumpScreen(tester);
      final game = gameOf(tester);
      expect(game.session, isNotNull, reason: 'Runde muss geladen sein');
      expect(game.confetti.activeParticleCount, 0);

      await solveByDrag(tester, game);

      // Lösungserkennung und Belohnungsteil passieren mit dem 9. Teil selbst.
      expect(game.session!.isSolved, isTrue);
      expect(game.placedCount, 9);
      expect(game.phase.value, RoundPhase.celebrating);
      expect(game.confetti.activeParticleCount, greaterThan(0));
      expect(controller.state.solvedPuzzles, 1);
      expect(controller.state.partsOfCurrent, 1);

      // Overlay nach dem 600-ms-Erfolgsmoment (N1: Timer beim Screen).
      expect(find.text('Super gemacht!'), findsNothing);
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Super gemacht!'), findsOneWidget);
      expect(
        tester.widget<PuzzleBelohnung>(find.byType(PuzzleBelohnung)).teile,
        1,
      );
      expect(game.phase.value, RoundPhase.awaitingNext);

      // „Weiter“ lädt das nächste Puzzle – erneut spielbar.
      await tester.tap(find.text('Weiter'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Super gemacht!'), findsNothing);
      expect(game.session!.spec.id, 2);
      expect(game.phase.value, RoundPhase.playing);
      expect(game.placedCount, 0);
    },
  );

  testWidgets('drei Puzzles hintereinander: jedes Mal Overlay, beim dritten '
      'Sticker-Komplett-Feier', (tester) async {
    await pumpScreen(tester);
    final game = gameOf(tester);

    for (var round = 1; round <= 3; round++) {
      await solveByDrag(tester, game);
      expect(
        game.phase.value,
        RoundPhase.celebrating,
        reason: 'Runde $round muss feiern',
      );
      await tester.pump(const Duration(milliseconds: 700));
      expect(
        find.byType(PuzzleBelohnung),
        findsOneWidget,
        reason: 'Overlay in Runde $round',
      );
      // Titel immer „Super gemacht!“ (Entwurf 03); die Zeile darunter heißt
      // in Runde 3 „Sticker komplett!“.
      expect(find.text('Super gemacht!'), findsOneWidget,
          reason: 'Overlay-Titel in Runde $round');
      expect(
        find.text('Sticker komplett!'),
        round < 3 ? findsNothing : findsOneWidget,
        reason: 'Overlay-Text in Runde $round',
      );
      final overlay = tester.widget<PuzzleBelohnung>(
        find.byType(PuzzleBelohnung),
      );
      expect(overlay.teile, round);
      expect(overlay.stickerKomplett, round == 3);
      expect(
        tester.widget<TeileBalken>(find.byType(TeileBalken)).teile,
        round,
      );

      await tester.tap(find.text('Weiter'));
      await tester.pump(const Duration(milliseconds: 400));
    }

    expect(controller.state.solvedPuzzles, 3);
    expect(controller.state.completedStickers, 1);
  });

  testWidgets('15. Puzzle (vorbelegter Fortschritt): Abschluss-Feier', (
    tester,
  ) async {
    final seeded = ProgressController(
      initialState: const ProgressState(
        solvedPuzzles: ProgressState.totalPuzzles - 1,
      ),
    );
    await pumpScreen(tester, progress: seeded);
    final game = gameOf(tester);

    await solveByDrag(tester, game);
    await tester.pump(const Duration(milliseconds: 700));

    expect(seeded.state.bookComplete, isTrue);
    expect(find.text('Alle Sticker gesammelt!'), findsOneWidget);
    expect(celebrations, 0, reason: 'Feier erst nach „Weiter“');

    await tester.tap(find.text('Weiter'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(celebrations, 1, reason: '„Weiter“ leitet zur Abschluss-Feier');
  });

  // Ursachen b/e: Die Kette hängt am Zustand (Phase-Notifier), nicht am
  // Zeitpunkt eines Callback-Aufrufs innerhalb eines Frames.
  testWidgets('Overlay kommt auch, wenn zwischen Lösung und Pump Framework-Rahmen liegen', (
    tester,
  ) async {
    await pumpScreen(tester);
    final game = gameOf(tester);

    // Lösung ohne jeden Zwischen-Pump: kein Frame, kein Callback-Fenster.
    game.debugCompletePuzzle();
    expect(game.phase.value, RoundPhase.celebrating);
    expect(controller.state.solvedPuzzles, 1);

    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Super gemacht!'), findsOneWidget);
    expect(game.phase.value, RoundPhase.awaitingNext);
  });

  // Ursache c: Timer der Kette über Reiterwechsel/Pause hinweg, ohne Verlust
  // und ohne doppeltes Overlay.
  testWidgets('Belohnungs-Kette über Pause/Resume ohne Verlust', (
    tester,
  ) async {
    await pumpScreen(tester);
    final game = gameOf(tester);

    await solveByDrag(tester, game);
    expect(game.phase.value, RoundPhase.celebrating);
    await tester.pump(const Duration(milliseconds: 200));

    // Reiter wechselt weg (HomeShell setzt active=false, Game pausiert).
    await pumpScreen(tester, active: false);
    expect(game.paused, isTrue);
    await tester.pump(const Duration(milliseconds: 800));
    expect(
      find.text('Super gemacht!'),
      findsNothing,
      reason: 'unsichtbarer Bereich zeigt kein Overlay',
    );
    expect(game.phase.value, RoundPhase.celebrating);

    // Zurück zum Puzzeln: Die Kette läuft weiter, genau einmal.
    await pumpScreen(tester, active: true);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Super gemacht!'), findsOneWidget);
    expect(game.phase.value, RoundPhase.awaitingNext);
    expect(controller.state.solvedPuzzles, 1);
  });

  // Ursache c (Dispose): Screen-Entfernung während des Belohnungs-Fensters
  // darf nicht nach-feuern oder crashen.
  testWidgets('Dispose während des Belohnungs-Fensters ist sauber', (
    tester,
  ) async {
    await pumpScreen(tester);
    final game = gameOf(tester);

    await solveByDrag(tester, game);
    await tester.pump(const Duration(milliseconds: 300));

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(controller.state.solvedPuzzles, 1);
  });
}
