import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/screens/puzzle/motive_art.dart';
import 'package:lernolino/screens/puzzle/motive_cache.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_repository.dart';

/// Regression auf Ursachenebene des Gerätemängels „Puzzleteile lassen sich
/// nicht ablegen“ (Owner, 20.11., nach Release 1.1.0-1).
///
/// Ursache: `MotiveAssets.load` gab auf dem **echten Dekodier-Pfad** einen
/// Future zurück, der **nie vollendete**. Der Cleanup-Callback
/// `whenComplete(() => _inFlight.remove(...))` war ausdrucksförmig und gab
/// damit den gespeicherten Future selbst zurück – `whenComplete` wartet aber
/// auf einen vom Callback zurückgegebenen Future, der Future wartete also auf
/// sich selbst (Deadlock). `PuzzleGame.loadPuzzle` hängt an diesem Future die
/// gesamte Runde auf: `session` blieb für immer `null` (Zustand „Runde noch
/// nicht geladen“), jeder Drop federte zurück – das Spiel war unspielbar.
///
/// In `flutter test` fiel das nicht auf, weil der Test-Modus das Motiv
/// deterministisch **malt** (`MotiveArt.paint`) und den Dekodier-Pfad nie
/// berührt. Diese Suite erzwingt den echten Pfad
/// ([MotiveAssets.debugUseRealDecode]) und sichert ihn ab.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Ursache: load vollendet auf dem echten Dekodier-Pfad', () {
    // Jeder Test nutzt ein eigenes, noch nicht gecachtes Motiv, damit sich
    // die statischen Cache/Einflug-Zustände nicht zwischen Tests mischen.

    test(
      'der zurückgegebene Future vollendet (kein Selbst-Warten)',
      () async {
        MotiveAssets.debugUseRealDecode = true;
        addTearDown(() => MotiveAssets.debugUseRealDecode = false);

        final image = await MotiveAssets.load(
          PuzzleRepository().all[4],
        ).timeout(const Duration(seconds: 5));
        expect(image.width, MotiveArt.size);
        expect(image.height, MotiveArt.size);
      },
    );

    test(
      'parallele Loads desselben Assets laufen zusammen und vollenden beide',
      () async {
        MotiveAssets.debugUseRealDecode = true;
        addTearDown(() => MotiveAssets.debugUseRealDecode = false);

        final spec = PuzzleRepository().all[5];
        final results = await Future.wait(
          <Future<ui.Image>>[MotiveAssets.load(spec), MotiveAssets.load(spec)],
        ).timeout(const Duration(seconds: 5));
        expect(identical(results[0], results[1]), isTrue);
      },
    );

    test('preload vollendet (Vorladen des nächsten Motivs)', () async {
      MotiveAssets.debugUseRealDecode = true;
      addTearDown(() => MotiveAssets.debugUseRealDecode = false);

      await MotiveAssets.preload(
        PuzzleRepository().all[6],
      ).timeout(const Duration(seconds: 5));
      expect(
        MotiveAssets.debugCache.get(PuzzleRepository().all[6].asset),
        isNotNull,
      );
    });

    test('ein Fehler beim Dekodieren wird gemeldet, nicht geschluckt', () async {
      MotiveAssets.debugUseRealDecode = true;
      addTearDown(() => MotiveAssets.debugUseRealDecode = false);

      // Ungültiges Asset: Der Future muss mit einem Fehler vollenden
      // (kein Hängen im Einflug-Zustand), sonst bliebe jede Runde dieses
      // Motivs für immer „noch nicht geladen“.
      final spec = PuzzleSpec(id: 99, asset: 'assets/motives/fehlt.png', hueSeed: 1);
      await expectLater(
        MotiveAssets.load(spec).timeout(const Duration(seconds: 5)),
        throwsA(anything),
      );
      // Und der Einflug-Zustand ist danach wieder frei: Ein erneuter Versuch
      // entscheidet sich sofort wieder (Fehler), statt zu hängen.
      await expectLater(
        MotiveAssets.load(spec).timeout(const Duration(seconds: 5)),
        throwsA(anything),
      );
    });
  });

  group('Wirkung: Runde lädt und Teile rasten ein', () {
    Future<ui.Image> decodeReal(WidgetTester tester, PuzzleSpec spec) =>
        _decodeRealMotive(tester, spec);

    testWidgets(
      'Echter Asset-Pfad: Dekodierung trifft NACH dem Mount ein – Teil rastet '
      'ein, Drop im Lade-Fenster federt nur zurück',
      (tester) async {
        final realImage = await decodeReal(
          tester,
          PuzzleRepository().all.first,
        );
        final gate = Completer<ui.Image>();
        final game = PuzzleGame(
          onPuzzleSolved: (_) {},
          motiveLoader: (_) => gate.future,
        );
        final loading = game.loadPuzzle(PuzzleRepository().all.first);
        await tester.pumpWidget(GameWidget(game: game));
        await tester.pump(const Duration(milliseconds: 400));

        // Zustand „Runde noch nicht geladen“: Drop federt zurück (gewollt).
        expect(game.session, isNull);
        await _dragFirstUnplacedPieceToItsSlot(tester, game);
        expect(game.placedCount, 0, reason: 'ohne geladene Runde kein Einrasten');

        // Die echte Dekodierung trifft ein.
        gate.complete(realImage);
        await tester.pump();
        await loading;
        await tester.pump(const Duration(milliseconds: 100));
        expect(game.session, isNotNull, reason: 'Runde muss nach Laden da sein');

        await _dragFirstUnplacedPieceToItsSlot(tester, game);
        expect(game.placedCount, 1, reason: 'Teil muss einrasten');
      },
    );

    testWidgets(
      'Echter Asset-Pfad: Dekodierung trifft WÄHREND des Mounts ein',
      (tester) async {
        final realImage = await decodeReal(
          tester,
          PuzzleRepository().all.first,
        );
        final gate = Completer<ui.Image>();
        final game = PuzzleGame(
          onPuzzleSolved: (_) {},
          motiveLoader: (_) => gate.future,
        );
        final loading = game.loadPuzzle(PuzzleRepository().all.first);
        await tester.pumpWidget(GameWidget(game: game));
        await tester.pump(const Duration(milliseconds: 1));
        gate.complete(realImage);
        await tester.pump(const Duration(milliseconds: 400));
        await loading;
        expect(game.session, isNotNull);

        await _dragFirstUnplacedPieceToItsSlot(tester, game);
        expect(game.placedCount, 1);
      },
    );

    testWidgets('Echter Asset-Pfad: Dekodierung trifft VOR dem Mount ein', (
      tester,
    ) async {
      final realImage = await decodeReal(
        tester,
        PuzzleRepository().all.first,
      );
      final gate = Completer<ui.Image>()..complete(realImage);
      final game = PuzzleGame(
        onPuzzleSolved: (_) {},
        motiveLoader: (_) => gate.future,
      );
      final loading = game.loadPuzzle(PuzzleRepository().all.first);
      await loading;
      await tester.pumpWidget(GameWidget(game: game));
      await tester.pump(const Duration(milliseconds: 400));

      await _dragFirstUnplacedPieceToItsSlot(tester, game);
      expect(game.placedCount, 1);
    });

    testWidgets(
      'Resilienz: Scheitert das Asset-Laden, lädt die Runde über die '
      'Malerei – das Spiel bleibt spielbar (kein Dauer-Zustand „nicht geladen“)',
      (tester) async {
        final game = PuzzleGame(
          onPuzzleSolved: (_) {},
          motiveLoader: (_) => Future<ui.Image>.error(
            StateError('Asset nicht lesbar'),
          ),
        );
        await tester.pumpWidget(GameWidget(game: game));
        await game.loadPuzzle(PuzzleRepository().all.first);
        await tester.pump(const Duration(milliseconds: 100));

        expect(game.session, isNotNull, reason: 'Fallback muss Runde laden');
        await _dragFirstUnplacedPieceToItsSlot(tester, game);
        expect(game.placedCount, 1, reason: 'Fallback-Runde ist spielbar');
      },
    );

    testWidgets(
      'ENDZUENDZU: App-Wurzel mit echter rootBundle-Dekodierung – Runde lädt, '
      'Drop rastet ein (Geräte-Ablauf inkl. Vorladen)',
      (tester) async {
        MotiveAssets.debugUseRealDecode = true;
        addTearDown(() => MotiveAssets.debugUseRealDecode = false);

        await tester.pumpWidget(const LernolinoApp());
        // Die App zeigt erst Inhalt, wenn die Ablage der Sticker-Welt gelesen
        // ist (AP11, „Erst Start, dann Inhalt“): Erst der nächste Frame
        // montiert den Puzzle-Screen und startet die echte Dekodierung.
        await tester.pump(const Duration(milliseconds: 1));
        // Echte Dekodierung läuft wie auf dem Gerät asynchron – nur in
        // runAsync kommt sie tatsächlich an.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        await tester.pump(const Duration(milliseconds: 400));
        // App startet auf dem Home-Screen (AP1): Karte „Puzzeln“ öffnet das
        // Spiel; das pausierte Spiel ist bereits montiert, der erste Zug
        // rastet direkt ein.
        await tester.tap(find.byKey(const ValueKey<String>('home-puzzle')));
        await tester.pump(const Duration(milliseconds: 800));

        final game = _gameOf(tester);
        expect(
          game.session,
          isNotNull,
          reason: 'Runde muss nach echter Dekodierung geladen sein',
        );

        await _dragFirstUnplacedPieceToItsSlot(tester, game);
        expect(game.placedCount, 1, reason: 'Teil muss einrasten');
      },
    );
  });
}

PuzzleGame _gameOf(WidgetTester tester) {
  final widget = tester.widget<GameWidget>(
    find.byWidgetPredicate((w) => w is GameWidget),
  );
  return widget.game! as PuzzleGame;
}

/// Dekodiert ein echtes Motiv-Asset aus dem Bundle (realer Geräte-Pfad).
Future<ui.Image> _decodeRealMotive(
  WidgetTester tester,
  PuzzleSpec spec,
) async {
  final Completer<ui.Image> done = Completer<ui.Image>();
  unawaited(
    tester.runAsync(() async {
      final data = await rootBundle.load(spec.asset);
      final codec = await ui.instantiateImageCodec(
        Uint8List.sublistView(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        ),
        targetWidth: MotiveArt.size,
        targetHeight: MotiveArt.size,
      );
      final frame = await codec.getNextFrame();
      done.complete(frame.image);
    }).timeout(const Duration(seconds: 5)),
  );
  final image = await done.future.timeout(const Duration(seconds: 5));
  addTearDown(image.dispose);
  return image;
}

/// Zieht das erste unplatzierte Teil per echtem Touch in die Mitte seines
/// Feldes (gleicher Ablauf wie abnahme_helfer.dart/zieheTeilZuSlot).
Future<void> _dragFirstUnplacedPieceToItsSlot(
  WidgetTester tester,
  PuzzleGame game,
) async {
  final piece = game.pieces.firstWhere((p) => !p.placed);
  final slot = game.slots[piece.pieceId];
  final origin =
      tester.renderObject(
        find.byWidgetPredicate((w) => w is GameWidget),
      ) as RenderBox;
  final base = origin.localToGlobal(Offset.zero);
  final from = base + piece.absoluteCenter.toOffset();
  final to = base + slot.slotCenter.toOffset();
  final gesture = await tester.startGesture(from);
  await tester.pump(const Duration(milliseconds: 50));
  await gesture.moveBy(to - from);
  await tester.pump(const Duration(milliseconds: 50));
  await gesture.up();
  await tester.pump(const Duration(milliseconds: 120));
}
