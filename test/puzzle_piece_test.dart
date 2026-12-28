import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_piece.dart';
import 'package:lernolino/screens/puzzle/puzzle_repository.dart';
import 'package:lernolino/screens/puzzle/puzzle_screen.dart';

/// AP8 – Ein-Finger-Regel auf Puzzle-Teilen (`lib/screens/puzzle/puzzle_piece.dart`):
/// Zwei Finger auf demselben Puzzle-Teil bewegen es nicht doppelt und legen es
/// beim ersten Loslassen nicht ab; abgelegt wird erst, wenn der letzte noch
/// aufliegende Finger losgelassen (oder abgebrochen) wird.
void main() {
  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
  }

  Future<PuzzleGame> pumpPuzzleScreen(
    WidgetTester tester, {
    Size groesse = const Size(800, 1280),
    ProgressController? controller,
  }) async {
    stelleGroesseEin(tester, groesse);
    final progress = controller ?? ProgressController();
    if (controller == null) {
      addTearDown(progress.dispose);
    }
    await tester.pumpWidget(
      ProgressScope(
        controller: progress,
        child: const MaterialApp(home: PuzzleScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    final widget = tester.widget<GameWidget>(
      find.byWidgetPredicate((w) => w is GameWidget),
    );
    final game = widget.game! as PuzzleGame;
    expect(game.session, isNotNull, reason: 'Runde muss geladen sein');
    return game;
  }

  Future<({PuzzleGame game, List<String> cues})> pumpDirectGame(
    WidgetTester tester, {
    Size groesse = const Size(800, 1280),
  }) async {
    stelleGroesseEin(tester, groesse);
    final cues = <String>[];
    final game = PuzzleGame(
      onPuzzleSolved: (_) {},
      audioCues: AudioCues(
        onPlaced: () => cues.add('placed'),
        onReturned: () => cues.add('returned'),
        onSolved: () => cues.add('solved'),
      ),
    );
    await game.loadPuzzle(PuzzleRepository().all.first);
    await tester.pumpWidget(MaterialApp(home: GameWidget(game: game)));
    await tester.pump(const Duration(milliseconds: 400));
    expect(game.session, isNotNull, reason: 'Runde muss geladen sein');
    return (game: game, cues: cues);
  }

  Offset gameOrigin(WidgetTester tester) {
    final box =
        tester.renderObject(find.byWidgetPredicate((w) => w is GameWidget))
            as RenderBox;
    return box.localToGlobal(Offset.zero);
  }

  Offset pieceGlobalCenter(WidgetTester tester, PuzzlePiece piece) =>
      gameOrigin(tester) + piece.absoluteCenter.toOffset();

  Offset slotGlobalCenter(WidgetTester tester, PuzzleGame game, int id) =>
      gameOrigin(tester) + game.slots[id].slotCenter.toOffset();

  group('AP8 – Kriterium 19: keine doppelte Bewegung mit zwei Fingern', () {
    testWidgets(
      'zwei Finger bewegen sich gemeinsam: Teil verschiebt sich nur einfach',
      (tester) async {
        final game = await pumpPuzzleScreen(tester);
        final piece = game.pieces[4];
        final startPos = piece.position.clone();
        final center = pieceGlobalCenter(tester, piece);

        final g1 = await tester.startGesture(center);
        await tester.pump(const Duration(milliseconds: 20));
        final g2 = await tester.startGesture(center + const Offset(10, 8));
        await tester.pump(const Duration(milliseconds: 20));

        const delta = Offset(30, -90);
        await g1.moveBy(delta);
        await g2.moveBy(delta);
        await tester.pump(const Duration(milliseconds: 20));

        expect(
          piece.position.x,
          closeTo(startPos.x + delta.dx, 0.5),
          reason: 'Kein doppeltes Verschieben in X',
        );
        expect(
          piece.position.y,
          closeTo(startPos.y + delta.dy, 0.5),
          reason: 'Kein doppeltes Verschieben in Y',
        );

        await g2.up();
        await g1.up();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets('nur der zweite Finger bewegt sich: Teil bleibt stehen', (
      tester,
    ) async {
      final game = await pumpPuzzleScreen(tester);
      final piece = game.pieces[2];
      final startPos = piece.position.clone();
      final center = pieceGlobalCenter(tester, piece);

      final g1 = await tester.startGesture(center);
      await tester.pump(const Duration(milliseconds: 20));
      final g2 = await tester.startGesture(center + const Offset(-12, 6));
      await tester.pump(const Duration(milliseconds: 20));

      await g2.moveBy(const Offset(80, -110));
      await tester.pump(const Duration(milliseconds: 20));

      expect(
        piece.position.x,
        closeTo(startPos.x, 0.5),
        reason: 'Zweiter Finger darf das Teil nicht verschieben',
      );
      expect(
        piece.position.y,
        closeTo(startPos.y, 0.5),
        reason: 'Zweiter Finger darf das Teil nicht verschieben',
      );

      await g2.up();
      await g1.up();
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets(
      'beide Finger ziehen in unterschiedliche Richtungen: nur Finger 1 zählt',
      (tester) async {
        final game = await pumpPuzzleScreen(tester);
        final piece = game.pieces[0];
        final startPos = piece.position.clone();
        final center = pieceGlobalCenter(tester, piece);

        final g1 = await tester.startGesture(center);
        await tester.pump(const Duration(milliseconds: 20));
        final g2 = await tester.startGesture(center + const Offset(8, -8));
        await tester.pump(const Duration(milliseconds: 20));

        const delta1 = Offset(45, -120);
        const delta2 = Offset(-95, 70);
        await g1.moveBy(delta1);
        await g2.moveBy(delta2);
        await tester.pump(const Duration(milliseconds: 20));

        expect(piece.position.x, closeTo(startPos.x + delta1.dx, 0.5));
        expect(piece.position.y, closeTo(startPos.y + delta1.dy, 0.5));

        await g2.up();
        await g1.up();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      'zweiter Finger legt während eines laufenden Zugs auf und bewegt sich: '
      'wird ignoriert',
      (tester) async {
        final game = await pumpPuzzleScreen(tester);
        final piece = game.pieces[5];
        final startCenter = pieceGlobalCenter(tester, piece);

        final g1 = await tester.startGesture(startCenter);
        await tester.pump(const Duration(milliseconds: 20));
        await g1.moveBy(const Offset(0, -100));
        await tester.pump(const Duration(milliseconds: 20));

        final posNachErstemZug = piece.position.clone();
        final neueMitte = pieceGlobalCenter(tester, piece);

        final g2 = await tester.startGesture(neueMitte + const Offset(6, 6));
        await tester.pump(const Duration(milliseconds: 20));
        await g2.moveBy(const Offset(75, -60));
        await tester.pump(const Duration(milliseconds: 20));

        expect(piece.position.x, closeTo(posNachErstemZug.x, 0.5));
        expect(piece.position.y, closeTo(posNachErstemZug.y, 0.5));

        await g2.up();
        await g1.up();
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets('drei Finger auf demselben Teil: nur der erste bewegt', (
      tester,
    ) async {
      final game = await pumpPuzzleScreen(tester);
      final piece = game.pieces[6];
      final startPos = piece.position.clone();
      final center = pieceGlobalCenter(tester, piece);

      final g1 = await tester.startGesture(center);
      final g2 = await tester.startGesture(center + const Offset(8, 0));
      final g3 = await tester.startGesture(center + const Offset(-8, 0));
      await tester.pump(const Duration(milliseconds: 20));

      const delta1 = Offset(20, -80);
      await g1.moveBy(delta1);
      await g2.moveBy(const Offset(50, -50));
      await g3.moveBy(const Offset(-40, 30));
      await tester.pump(const Duration(milliseconds: 20));

      expect(piece.position.x, closeTo(startPos.x + delta1.dx, 0.5));
      expect(piece.position.y, closeTo(startPos.y + delta1.dy, 0.5));

      await g3.up();
      await g2.up();
      await g1.up();
      await tester.pump(const Duration(milliseconds: 50));
    });
  });

  group('AP8 – Kriterium 20: kein Ablegen beim Loslassen des ersten Fingers', () {
    testWidgets(
      'über Ziel-Slot: Loslassen des ersten Fingers legt nicht ab; '
      'erst der zweite (letzte) Finger rastet ein',
      (tester) async {
        final setup = await pumpDirectGame(tester);
        final game = setup.game;
        final cues = setup.cues;
        final piece = game.pieces[4];
        final from = pieceGlobalCenter(tester, piece);
        final to = slotGlobalCenter(tester, game, 4);

        final g1 = await tester.startGesture(from);
        await tester.pump(const Duration(milliseconds: 20));
        final g2 = await tester.startGesture(from + const Offset(10, 10));
        await tester.pump(const Duration(milliseconds: 20));

        await g1.moveBy(to - from);
        await tester.pump(const Duration(milliseconds: 20));

        // Ersten Finger loslassen, während zweiter Finger noch aufliegt.
        await g1.up();
        await tester.pump(const Duration(milliseconds: 200));

        expect(
          piece.dragging,
          isTrue,
          reason: 'Zweiter Finger hält das Teil weiterhin fest',
        );
        expect(piece.isDragged, isTrue);
        expect(
          piece.placed,
          isFalse,
          reason: 'Kein Einrasten vor dem Loslassen des letzten Fingers',
        );
        expect(game.slots[4].occupied, isFalse);
        expect(game.placedCount, 0);
        expect(cues, isEmpty, reason: 'Kein Drop-Audio beim ersten Loslassen');
        expect(piece.priority, 100);
        expect(piece.position.x, closeTo(game.slots[4].slotCenter.x, 1.0));
        expect(piece.position.y, closeTo(game.slots[4].slotCenter.y, 1.0));

        // Zweiten (letzten) Finger loslassen: jetzt rastet das Teil ein.
        await g2.up();
        await tester.pump(const Duration(milliseconds: 250));

        expect(piece.dragging, isFalse);
        expect(piece.isDragged, isFalse);
        expect(piece.placed, isTrue);
        expect(game.slots[4].occupied, isTrue);
        expect(game.placedCount, 1);
        expect(cues, <String>['placed']);
      },
    );

    testWidgets(
      'abseits des Ziel-Slots: Loslassen des ersten Fingers federt nicht '
      'zurück; erst der zweite (letzte) Finger löst Rückfederung aus',
      (tester) async {
        final setup = await pumpDirectGame(tester);
        final game = setup.game;
        final cues = setup.cues;
        final piece = game.pieces[1];
        final from = pieceGlobalCenter(tester, piece);
        // Bewusst weg vom richtigen Slot (Slot 1 liegt oben mittig, wir
        // ziehen weit nach links unten).
        const abseitsDelta = Offset(-60, -70);

        final g1 = await tester.startGesture(from);
        await tester.pump(const Duration(milliseconds: 20));
        final g2 = await tester.startGesture(from + const Offset(8, -8));
        await tester.pump(const Duration(milliseconds: 20));

        await g1.moveBy(abseitsDelta);
        await tester.pump(const Duration(milliseconds: 20));
        final gehaltenPos = piece.position.clone();

        // Ersten Finger loslassen: kein Zurückfedern, kein Fehlton.
        await g1.up();
        await tester.pump(const Duration(milliseconds: 250));

        expect(piece.dragging, isTrue);
        expect(piece.placed, isFalse);
        expect(cues, isEmpty);
        expect(piece.position.x, closeTo(gehaltenPos.x, 0.5));
        expect(piece.position.y, closeTo(gehaltenPos.y, 0.5));

        // Zweiten Finger loslassen: jetzt federt das Teil in die Ablage zurück.
        await g2.up();
        await tester.pump(const Duration(milliseconds: 450));

        expect(piece.dragging, isFalse);
        expect(piece.placed, isFalse);
        expect(cues, <String>['returned']);
        expect(piece.position.x, closeTo(piece.home.x, 0.5));
        expect(piece.position.y, closeTo(piece.home.y, 0.5));
      },
    );

    testWidgets(
      'zweiter Finger lässt zuerst los: Teil bleibt am ersten Finger und '
      'legt erst bei dessen Loslassen ab',
      (tester) async {
        final setup = await pumpDirectGame(tester);
        final game = setup.game;
        final cues = setup.cues;
        final piece = game.pieces[3];
        final from = pieceGlobalCenter(tester, piece);
        final to = slotGlobalCenter(tester, game, 3);

        final g1 = await tester.startGesture(from);
        await tester.pump(const Duration(milliseconds: 20));
        final g2 = await tester.startGesture(from + const Offset(10, -6));
        await tester.pump(const Duration(milliseconds: 20));

        await g1.moveBy(to - from);
        await tester.pump(const Duration(milliseconds: 20));

        // Zweiten Finger zuerst loslassen: kein Ablegen.
        await g2.up();
        await tester.pump(const Duration(milliseconds: 150));

        expect(piece.dragging, isTrue);
        expect(piece.placed, isFalse);
        expect(cues, isEmpty);

        // Ersten Finger loslassen: jetzt rastet das Teil ein.
        await g1.up();
        await tester.pump(const Duration(milliseconds: 250));

        expect(piece.dragging, isFalse);
        expect(piece.placed, isTrue);
        expect(cues, <String>['placed']);
      },
    );

    testWidgets(
      'Umgreifen ohne Sprung: nach Loslassen des ersten Fingers zieht der '
      'zweite Finger das Teil weiter ins Ziel-Feld und rastet ein',
      (tester) async {
        final setup = await pumpDirectGame(tester);
        final game = setup.game;
        final piece = game.pieces[7];
        final from = pieceGlobalCenter(tester, piece);
        final to = slotGlobalCenter(tester, game, 7);
        final halbweg = (to - from) * 0.5;
        final restweg = (to - from) - halbweg;

        final g1 = await tester.startGesture(from);
        await tester.pump(const Duration(milliseconds: 20));
        await g1.moveBy(halbweg);
        await tester.pump(const Duration(milliseconds: 20));

        final uebergabePos = piece.position.clone();
        final aktuelleMitte = pieceGlobalCenter(tester, piece);
        final g2 = await tester.startGesture(
          aktuelleMitte + const Offset(12, 8),
        );
        await tester.pump(const Duration(milliseconds: 20));

        // Ersten Finger heben: kein Sprung, kein Ablegen.
        await g1.up();
        await tester.pump(const Duration(milliseconds: 50));
        expect(piece.dragging, isTrue);
        expect(piece.position.x, closeTo(uebergabePos.x, 0.5));
        expect(piece.position.y, closeTo(uebergabePos.y, 0.5));

        // Zweiter Finger übernimmt und schiebt den Rest ins Feld.
        await g2.moveBy(restweg);
        await tester.pump(const Duration(milliseconds: 20));
        expect(piece.position.x, closeTo(game.slots[7].slotCenter.x, 1.0));
        expect(piece.position.y, closeTo(game.slots[7].slotCenter.y, 1.0));

        await g2.up();
        await tester.pump(const Duration(milliseconds: 250));
        expect(piece.dragging, isFalse);
        expect(piece.placed, isTrue);
        expect(game.slots[7].occupied, isTrue);
      },
    );

    testWidgets('drei Finger: Ablegen erst beim Loslassen des dritten Fingers', (
      tester,
    ) async {
      final setup = await pumpDirectGame(tester);
      final game = setup.game;
      final piece = game.pieces[8];
      final from = pieceGlobalCenter(tester, piece);
      final to = slotGlobalCenter(tester, game, 8);

      final g1 = await tester.startGesture(from);
      final g2 = await tester.startGesture(from + const Offset(8, 0));
      final g3 = await tester.startGesture(from + const Offset(-8, 0));
      await tester.pump(const Duration(milliseconds: 20));

      await g1.moveBy(to - from);
      await tester.pump(const Duration(milliseconds: 20));

      await g1.up();
      await tester.pump(const Duration(milliseconds: 80));
      expect(piece.dragging, isTrue);
      expect(piece.placed, isFalse);

      await g2.up();
      await tester.pump(const Duration(milliseconds: 80));
      expect(piece.dragging, isTrue);
      expect(piece.placed, isFalse);

      await g3.up();
      await tester.pump(const Duration(milliseconds: 250));
      expect(piece.dragging, isFalse);
      expect(piece.placed, isTrue);
    });
  });

  group('AP8 – Randfälle und Zusammenspiel', () {
    testWidgets(
      'Abbruch (cancel) des ersten Fingers bei aufliegendem zweitem Finger '
      'legt weder ab noch federt er zurück',
      (tester) async {
        final setup = await pumpDirectGame(tester);
        final game = setup.game;
        final cues = setup.cues;
        final piece = game.pieces[2];
        final from = pieceGlobalCenter(tester, piece);
        final to = slotGlobalCenter(tester, game, 2);

        final g1 = await tester.startGesture(from);
        final g2 = await tester.startGesture(from + const Offset(6, 6));
        await tester.pump(const Duration(milliseconds: 20));

        await g1.moveBy(to - from);
        await tester.pump(const Duration(milliseconds: 20));

        await g1.cancel();
        await tester.pump(const Duration(milliseconds: 150));

        expect(piece.dragging, isTrue);
        expect(piece.placed, isFalse);
        expect(cues, isEmpty);
        expect(piece.position.x, closeTo(game.slots[2].slotCenter.x, 1.0));
        expect(piece.position.y, closeTo(game.slots[2].slotCenter.y, 1.0));

        await g2.up();
        await tester.pump(const Duration(milliseconds: 250));
        expect(piece.dragging, isFalse);
        expect(piece.placed, isTrue);
        expect(cues, <String>['placed']);
      },
    );

    testWidgets(
      'Abbruch (cancel) des letzten Fingers über Ziel-Slot rastet nicht ein, '
      'sondern federt sauber zurück',
      (tester) async {
        final setup = await pumpDirectGame(tester);
        final game = setup.game;
        final cues = setup.cues;
        final piece = game.pieces[0];
        final from = pieceGlobalCenter(tester, piece);
        final to = slotGlobalCenter(tester, game, 0);

        final g1 = await tester.startGesture(from);
        await tester.pump(const Duration(milliseconds: 20));
        await g1.moveBy(to - from);
        await tester.pump(const Duration(milliseconds: 20));

        await g1.cancel();
        await tester.pump(const Duration(milliseconds: 450));

        expect(piece.dragging, isFalse);
        expect(piece.placed, isFalse);
        expect(game.slots[0].occupied, isFalse);
        expect(cues, isEmpty, reason: 'Cancel ist kein onDrop');
        expect(piece.position.x, closeTo(piece.home.x, 0.5));
        expect(piece.position.y, closeTo(piece.home.y, 0.5));
      },
    );

    testWidgets(
      'zwei verschiedene Teile lassen sich unabhängig gleichzeitig ziehen',
      (tester) async {
        final setup = await pumpDirectGame(tester);
        final game = setup.game;
        final pieceA = game.pieces[0];
        final pieceB = game.pieces[8];
        final fromA = pieceGlobalCenter(tester, pieceA);
        final fromB = pieceGlobalCenter(tester, pieceB);
        final toA = slotGlobalCenter(tester, game, 0);
        final toB = slotGlobalCenter(tester, game, 8);

        final gA = await tester.startGesture(fromA);
        final gB = await tester.startGesture(fromB);
        await tester.pump(const Duration(milliseconds: 20));

        await gA.moveBy(toA - fromA);
        await gB.moveBy(toB - fromB);
        await tester.pump(const Duration(milliseconds: 20));

        await gA.up();
        await tester.pump(const Duration(milliseconds: 100));
        expect(pieceA.placed, isTrue);
        expect(pieceB.placed, isFalse);
        expect(pieceB.dragging, isTrue);

        await gB.up();
        await tester.pump(const Duration(milliseconds: 250));
        expect(pieceB.placed, isTrue);
        expect(game.placedCount, 2);
      },
    );

    testWidgets('bereits platziertes Teil ignoriert weitere Berührungen', (
      tester,
    ) async {
      final setup = await pumpDirectGame(tester);
      final game = setup.game;
      final cues = setup.cues;
      final piece = game.pieces[4];
      final from = pieceGlobalCenter(tester, piece);
      final to = slotGlobalCenter(tester, game, 4);

      final g = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 20));
      await g.moveBy(to - from);
      await tester.pump(const Duration(milliseconds: 20));
      await g.up();
      await tester.pump(const Duration(milliseconds: 300));
      expect(piece.placed, isTrue);
      cues.clear();

      final slotPos = piece.position.clone();
      final g1 = await tester.startGesture(to);
      final g2 = await tester.startGesture(to + const Offset(5, 5));
      await tester.pump(const Duration(milliseconds: 20));
      await g1.moveBy(const Offset(60, 60));
      await g2.moveBy(const Offset(-40, 30));
      await tester.pump(const Duration(milliseconds: 20));
      await g1.up();
      await g2.up();
      await tester.pump(const Duration(milliseconds: 100));

      expect(piece.dragging, isFalse);
      expect(piece.position.x, closeTo(slotPos.x, 0.5));
      expect(piece.position.y, closeTo(slotPos.y, 0.5));
      expect(cues, isEmpty);
    });

    testWidgets(
      'Motivwechsel während zwei Finger aufliegen löst danach keinen '
      'Geister-Drop aus',
      (tester) async {
        final setup = await pumpDirectGame(tester);
        final game = setup.game;
        final cues = setup.cues;
        final piece = game.pieces[3];
        final from = pieceGlobalCenter(tester, piece);

        final g1 = await tester.startGesture(from);
        final g2 = await tester.startGesture(from + const Offset(6, 6));
        await tester.pump(const Duration(milliseconds: 20));
        await g1.moveBy(const Offset(0, -80));
        await tester.pump(const Duration(milliseconds: 20));

        await game.loadNextPuzzle();
        await tester.pump(const Duration(milliseconds: 100));
        expect(piece.dragging, isFalse);

        await g1.up();
        await g2.up();
        await tester.pump(const Duration(milliseconds: 100));

        expect(piece.dragging, isFalse);
        expect(cues, isEmpty);
      },
    );

    testWidgets(
      'Layout-Neuberechnung nach Loslassen des ersten Fingers setzt das vom '
      'zweiten Finger gehaltene Teil nicht an seinen Wohnort zurück',
      (tester) async {
        final setup = await pumpDirectGame(tester);
        final game = setup.game;
        final piece = game.pieces[5];
        final from = pieceGlobalCenter(tester, piece);

        final g1 = await tester.startGesture(from);
        final g2 = await tester.startGesture(from + const Offset(8, 8));
        await tester.pump(const Duration(milliseconds: 20));
        await g1.moveBy(const Offset(40, -140));
        await tester.pump(const Duration(milliseconds: 20));

        await g1.up();
        await tester.pump(const Duration(milliseconds: 20));
        expect(piece.dragging, isTrue);
        final posVorLayout = piece.position.clone();

        // Größenwechsel stößt `_applyLayout` an.
        game.onGameResize(game.size.clone());
        await tester.pump(const Duration(milliseconds: 20));

        expect(
          piece.position.x,
          closeTo(posVorLayout.x, 0.5),
          reason: 'Gehaltenes Teil bleibt beim Layout-Pass am Finger',
        );
        expect(piece.position.y, closeTo(posVorLayout.y, 0.5));

        await g2.up();
        await tester.pump(const Duration(milliseconds: 100));
      },
    );

    testWidgets(
      'End-to-End im PuzzleScreen: 9. Teil mit zwei Fingern ins Feld – '
      'Lösung und Belohnung erst nach Loslassen des letzten Fingers',
      (tester) async {
        final controller = ProgressController();
        addTearDown(controller.dispose);
        final game = await pumpPuzzleScreen(tester, controller: controller);

        // Erste acht Teile per einfachem Zug einrasten.
        for (var i = 0; i < 8; i++) {
          final p = game.pieces[i];
          final from = pieceGlobalCenter(tester, p);
          final to = slotGlobalCenter(tester, game, i);
          final g = await tester.startGesture(from);
          await tester.pump(const Duration(milliseconds: 20));
          await g.moveBy(to - from);
          await tester.pump(const Duration(milliseconds: 20));
          await g.up();
          await tester.pump(const Duration(milliseconds: 60));
        }
        expect(game.placedCount, 8);
        expect(game.phase.value, RoundPhase.playing);

        // Neuntes Teil mit zwei Fingern über das letzte Feld ziehen.
        final letztes = game.pieces[8];
        final from = pieceGlobalCenter(tester, letztes);
        final to = slotGlobalCenter(tester, game, 8);
        final g1 = await tester.startGesture(from);
        final g2 = await tester.startGesture(from + const Offset(8, 8));
        await tester.pump(const Duration(milliseconds: 20));
        await g1.moveBy(to - from);
        await tester.pump(const Duration(milliseconds: 20));

        // Erster Finger lässt los: noch nicht gelöst, kein Fortschritt.
        await g1.up();
        await tester.pump(const Duration(milliseconds: 200));
        expect(letztes.dragging, isTrue);
        expect(game.placedCount, 8);
        expect(game.phase.value, RoundPhase.playing);
        expect(controller.state.solvedPuzzles, 0);

        // Zweiter (letzter) Finger lässt los: Puzzle gelöst → Belohnung.
        await g2.up();
        await tester.pump(const Duration(milliseconds: 50));
        expect(game.placedCount, 9);
        expect(game.phase.value, RoundPhase.celebrating);
        expect(controller.state.solvedPuzzles, 1);

        await tester.pump(const Duration(milliseconds: 700));
        expect(find.text('Super gemacht!'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    for (final (name, groesse) in const <(String, Size)>[
      ('600x960', Size(600, 960)),
      ('800x1280', Size(800, 1280)),
    ]) {
      testWidgets('echter PuzzleScreen bei $name dp: Zwei-Finger-Zug und '
          'Ablegen erst beim zweiten Finger ohne Fehler', (tester) async {
        final game = await pumpPuzzleScreen(tester, groesse: groesse);
        final piece = game.pieces[4];
        final startPos = piece.position.clone();
        final from = pieceGlobalCenter(tester, piece);
        final to = slotGlobalCenter(tester, game, 4);

        final g1 = await tester.startGesture(from);
        await tester.pump(const Duration(milliseconds: 20));
        final g2 = await tester.startGesture(from + const Offset(8, 8));
        await tester.pump(const Duration(milliseconds: 20));

        // Zweiter Finger bewegt nicht, erster zieht ins Feld.
        await g2.moveBy(const Offset(50, -50));
        await tester.pump(const Duration(milliseconds: 20));
        expect(piece.position.x, closeTo(startPos.x, 0.5));
        expect(piece.position.y, closeTo(startPos.y, 0.5));

        await g1.moveBy(to - from);
        await tester.pump(const Duration(milliseconds: 20));

        // Erster Finger lässt los → noch nicht abgelegt.
        await g1.up();
        await tester.pump(const Duration(milliseconds: 100));
        expect(piece.dragging, isTrue);
        expect(piece.placed, isFalse);

        // Zweiter Finger lässt los → rastet ein.
        await g2.up();
        await tester.pump(const Duration(milliseconds: 300));
        expect(piece.dragging, isFalse);
        expect(piece.placed, isTrue);
        expect(game.placedCount, 1);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
