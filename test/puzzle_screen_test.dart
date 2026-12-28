import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/book/sticker_repository.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_repository.dart';
import 'package:lernolino/screens/puzzle/puzzle_screen.dart';
import 'package:lernolino/ui/screens/puzzle_done/puzzle_belohnung.dart';
import 'package:lernolino/ui/widgets/teile_balken.dart';

void main() {
  Future<void> pumpScreen(
    WidgetTester tester, {
    required ProgressController controller,
    VoidCallback? onCelebration,
  }) async {
    await tester.pumpWidget(
      ProgressScope(
        controller: controller,
        child: MaterialApp(home: PuzzleScreen(onCelebration: onCelebration)),
      ),
    );
    // Game mounten und Platzhalter-Motiv zeichnen lassen.
    await tester.pump(const Duration(milliseconds: 400));
  }

  PuzzleGame gameOf(WidgetTester tester) {
    final widget = tester.widget<GameWidget>(
      find.byWidgetPredicate((w) => w is GameWidget),
    );
    return widget.game! as PuzzleGame;
  }

  /// Pumpt die Erfolgsmoment-Sequenz (600 ms Verzögerung) in Einzelschritten.
  Future<void> pumpSolveSequence(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  testWidgets('zeigt Fortschritt im Header und Flame-Spielfläche', (
    tester,
  ) async {
    final controller = ProgressController();
    await pumpScreen(tester, controller: controller);

    expect(
      find.byWidgetPredicate((widget) => widget is GameWidget),
      findsOneWidget,
    );
    expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
    expect(find.text('Super gemacht!'), findsNothing);
    expect(gameOf(tester).session, isNotNull);
  });

  testWidgets(
    'gelöstes Puzzle vergibt genau 1 Teil und zeigt den Erfolgsmoment',
    (tester) async {
      final controller = ProgressController();
      await pumpScreen(tester, controller: controller);
      final game = gameOf(tester);

      game.debugCompletePuzzle();
      await pumpSolveSequence(tester);

      // Anforderung 5: genau 1 Teil pro gelöstem Puzzle.
      expect(controller.state.solvedPuzzles, 1);
      expect(controller.state.partsOfCurrent, 1);
      expect(find.text('Super gemacht!'), findsOneWidget);
      expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);
    },
  );

  testWidgets('Weiter-Button lädt das nächste Motiv', (tester) async {
    final controller = ProgressController();
    await pumpScreen(tester, controller: controller);
    final game = gameOf(tester);
    expect(game.session!.spec.id, 1);

    game.debugCompletePuzzle();
    await pumpSolveSequence(tester);
    await tester.tap(find.text('Weiter'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Super gemacht!'), findsNothing);
    expect(game.session!.spec.id, 2);
    expect(game.session!.isSolved, isFalse);
    // Fortschritt bleibt beim Weiter-Puzzeln erhalten (ein Schreiber: AP2).
    expect(controller.state.solvedPuzzles, 1);
  });

  testWidgets('bei vollem Buch bleibt der Fortschritt bei 5/5 stehen', (
    tester,
  ) async {
    var celebrations = 0;
    final controller = ProgressController(
      initialState: const ProgressState(
        solvedPuzzles: ProgressState.totalPuzzles - 1,
      ),
    );
    await pumpScreen(
      tester,
      controller: controller,
      onCelebration: () => celebrations++,
    );
    final game = gameOf(tester);

    game.debugCompletePuzzle();
    await pumpSolveSequence(tester);

    expect(controller.state.bookComplete, isTrue);
    expect(find.text('Stickerbuch voll: 5/5'), findsOneWidget);
    expect(find.text('Alle Sticker gesammelt!'), findsOneWidget);

    // Noch ein Puzzle: keine Vergabe über 15 hinaus (Anforderung 6).
    await tester.tap(find.text('Weiter'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      celebrations,
      1,
      reason: 'Bei vollem Buch leitet „Weiter“ zur Abschluss-Feier.',
    );
    game.debugCompletePuzzle();
    await pumpSolveSequence(tester);
    expect(controller.state.solvedPuzzles, ProgressState.totalPuzzles);
  });

  // AP4 / UI-Upgrade AP2: Belohnung nach jedem gelösten Puzzle (Entwurf
  // 03_puzzle_geschafft) – Teile-Balken statt „X/3“.
  testWidgets(
    'Belohnung zeigt nach dem 1. Puzzle Sticker 1 mit Teil 1 von 3',
    (tester) async {
      final controller = ProgressController();
      await pumpScreen(tester, controller: controller);
      final game = gameOf(tester);

      game.debugCompletePuzzle();
      await pumpSolveSequence(tester);

      expect(find.text('Super gemacht!'), findsOneWidget);
      expect(
        find.text('Noch 2 Puzzles bis zum Sticker!'),
        findsOneWidget,
      );
      // Overlay zeigt den Sticker, der das Teil bekommen hat (Sticker 1).
      final overlay = tester.widget<PuzzleBelohnung>(
        find.byType(PuzzleBelohnung),
      );
      expect(overlay.stickerId, 1);
      expect(overlay.teile, 1);
      expect(overlay.stickerKomplett, isFalse);
      expect(overlay.buchVoll, isFalse);
      expect(find.byType(TeileBalken), findsOneWidget);
      expect(tester.widget<TeileBalken>(find.byType(TeileBalken)).teile, 1);
    },
  );

  testWidgets(
    'Belohnung nach dem 3. Puzzle: Sticker 1 komplett (3 von 3)',
    (tester) async {
      final controller = ProgressController(
        initialState: const ProgressState(solvedPuzzles: 2),
      );
      await pumpScreen(tester, controller: controller);
      final game = gameOf(tester);

      game.debugCompletePuzzle();
      await pumpSolveSequence(tester);
      // Einblenden der Karte ausspielen lassen.
      await tester.pump(const Duration(seconds: 2));

      expect(controller.state.completedStickers, 1);
      final overlay = tester.widget<PuzzleBelohnung>(
        find.byType(PuzzleBelohnung),
      );
      expect(overlay.teile, 3);
      expect(
        overlay.stickerKomplett,
        isTrue,
        reason: 'Nach 3 Teilen ist der Sticker vollständig.',
      );
      expect(find.text('Sticker komplett!'), findsOneWidget);
      // Overlay-Beschreibung (Text-Kinder werden per „\n“ in das Semantics-
      // Label gemischt, deshalb Regexp mit dotAll).
      expect(
        find.bySemanticsLabel(
          RegExp(
            'Belohnung: Sticker 1, Teil 3 von 3, Sticker komplett.*',
            dotAll: true,
          ),
        ),
        findsOneWidget,
      );
      expect(tester.widget<TeileBalken>(find.byType(TeileBalken)).teile, 3);
    },
  );

  testWidgets(
    'Belohnung beim 15. Puzzle: Buch voll, Abschluss-Texte',
    (tester) async {
      final controller = ProgressController(
        initialState: const ProgressState(
          solvedPuzzles: ProgressState.totalPuzzles - 1,
        ),
      );
      await pumpScreen(tester, controller: controller);
      final game = gameOf(tester);

      game.debugCompletePuzzle();
      await pumpSolveSequence(tester);
      await tester.pump(const Duration(seconds: 2));

      final overlay = tester.widget<PuzzleBelohnung>(
        find.byType(PuzzleBelohnung),
      );
      expect(
        overlay.stickerId,
        StickerRepository.stickerCount,
        reason: 'Der 5. Sticker bekommt sein letztes Teil.',
      );
      expect(overlay.teile, 3);
      expect(overlay.buchVoll, isTrue);
      expect(find.text('Alle Sticker gesammelt!'), findsOneWidget);
    },
  );

  testWidgets('Teile lassen sich per Touch ziehen und einrasten', (
    tester,
  ) async {
    final controller = ProgressController();
    await pumpScreen(tester, controller: controller);
    final game = gameOf(tester);

    // Bildschirm-Position des gewünschten Ablage-Teils berechnen.
    final gameBox = tester.renderObject(
      find.byWidgetPredicate((w) => w is GameWidget),
    );
    final origin = (gameBox as RenderBox).localToGlobal(Offset.zero);
    final piece = game.pieces[4];
    final slot = game.slots[4];

    final from = origin + piece.absoluteCenter.toOffset();
    final to = origin + slot.slotCenter.toOffset();

    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveBy(to - from);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 300));

    expect(game.session!.isPlaced(4), isTrue, reason: 'Teil muss einrasten');
    expect(game.slots[4].occupied, isTrue);
    expect(game.session!.isSolved, isFalse);
    expect(controller.state.solvedPuzzles, 0, reason: 'Erst 1 von 9 Teilen');
  });

  // Geometrie: Basisgröße der Teile = Feldgröße (Review AP3). Nur wenn
  // Skalierung 1.0 exakt der Zellkante entspricht, stimmen platzierte (1.0),
  // gegriffene (1.08) und Ablage-Darstellung (_trayScale) mit dem Brett überein.
  testWidgets(
    'Basisgröße jedes Teils entspricht bei Skalierung 1.0 exakt der Feldgröße',
    (tester) async {
      final controller = ProgressController();
      await pumpScreen(tester, controller: controller);
      final game = gameOf(tester);

      expect(game.pieces.length, PuzzleRepository.piecesPerPuzzle);
      final cell = game.slots.first.size;
      expect(cell.x, greaterThan(0), reason: 'Layout muss gelaufen sein');
      expect(cell.y, closeTo(cell.x, 0.001), reason: 'Felder sind quadratisch');
      expect(cell.x, lessThanOrEqualTo(PuzzleGame.boardMaxEdge / 3 + 0.01));

      for (final piece in game.pieces) {
        expect(
          piece.size.x,
          closeTo(cell.x, 0.001),
          reason:
              'Basisbreite von Teil ${piece.pieceId} muss der Zellkante '
              'entsprechen, nicht der natürlichen Motivkante',
        );
        expect(piece.size.y, closeTo(cell.y, 0.001));
        expect(
          piece.size.x * 1.0,
          closeTo(game.slots[piece.pieceId].size.x, 0.001),
        );
      }
    },
  );

  testWidgets('eingerastetes Teil deckt sein Feld exakt ab', (tester) async {
    final controller = ProgressController();
    await pumpScreen(tester, controller: controller);
    final game = gameOf(tester);

    final gameBox = tester.renderObject(
      find.byWidgetPredicate((w) => w is GameWidget),
    );
    final origin = (gameBox as RenderBox).localToGlobal(Offset.zero);
    final piece = game.pieces[7];
    final slot = game.slots[7];

    final from = origin + piece.absoluteCenter.toOffset();
    final to = origin + slot.slotCenter.toOffset();
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveBy(to - from);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    // Snap-Bounce (220 ms) vollständig ausspielen lassen.
    await tester.pump(const Duration(milliseconds: 400));

    expect(piece.placed, isTrue);
    expect(piece.scale.x, closeTo(1, 0.001));
    expect(piece.scale.y, closeTo(1, 0.001));
    expect(piece.size.x * piece.scale.x, closeTo(slot.size.x, 0.001));
    expect(piece.size.y * piece.scale.y, closeTo(slot.size.y, 0.001));
    // Anker des Teils ist die Mitte: es sitzt exakt auf der Feldmitte.
    expect(piece.position.x, closeTo(slot.slotCenter.x, 0.001));
    expect(piece.position.y, closeTo(slot.slotCenter.y, 0.001));
  });

  // Geometrie in einem Pixel-7-Pro-Portrait-Fenster (412 × 915 logisch):
  // Beide Ablage-Reihen müssen komplett in der Spielfläche unterhalb des
  // Bretts liegen, sich nicht überlappen und ≥ 64 dp Touch-Fläche behalten.
  testWidgets('Ablage-Reihen passen komplett in die Spielfläche', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final controller = ProgressController();
    await pumpScreen(tester, controller: controller);
    final game = gameOf(tester);

    final width = game.size.x;
    final height = game.size.y;
    expect(width, greaterThan(0));
    expect(height, greaterThan(0));

    final boardBottom =
        game.slots.last.position.y + game.slots.last.size.y;
    final rects = <Rect>[];
    for (final piece in game.pieces) {
      expect(piece.placed, isFalse, reason: 'Runde muss ungelöst starten');
      final edge = piece.size.x * piece.scale.x;
      expect(edge, greaterThanOrEqualTo(64), reason: 'Touch-Fläche ≥ 64 dp');
      // position ist die Mitte des Teils (Anker Mitte).
      final rect = Rect.fromCenter(
        center: piece.position.toOffset(),
        width: edge,
        height: edge,
      );
      rects.add(rect);
      expect(
        rect.left,
        greaterThanOrEqualTo(PuzzleGame.boardMargin - 0.01),
        reason: 'Teil ${piece.pieceId} ragt links aus der Fläche',
      );
      expect(
        rect.right,
        lessThanOrEqualTo(width - PuzzleGame.boardMargin + 0.01),
        reason: 'Teil ${piece.pieceId} ragt rechts aus der Fläche',
      );
      expect(
        rect.top,
        greaterThan(boardBottom),
        reason: 'Teil ${piece.pieceId} liegt im Brett',
      );
      expect(
        rect.bottom,
        lessThanOrEqualTo(height + 0.01),
        reason: 'Teil ${piece.pieceId} ragt unten aus der Fläche',
      );
    }

    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        expect(
          rects[i].overlaps(rects[j]),
          isFalse,
          reason: 'Ablage-Teile $i und $j überlappen sich',
        );
      }
    }
  });
}
