import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_screen.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';

import 'fortschritt_helfer.dart';

/// AP1 auf dem Weg durch die echte Oberfläche: Mit gesammelten Mathe-
/// Belohnungen (Liga, Sticker, Klasse) im Controller wird ein Puzzle per
/// echter Touch-Drags gelöst – der Controller-Zustand und die Zähler der
/// Kopfleiste zeigen danach unverändert den gesammelten Fortschritt; nur der
/// Puzzle-Fortschritt rückt weiter und die Stern-Pille zählt genau 1 weiter
/// (Issue 5: „+1“ mit Stern der Belohnung ist der Stern-Zähler oben).
void main() {
  testWidgets(
    'Puzzle per Touch gelöst: Mathe-Belohnungen bleiben in Zustand und Kopfleiste, die Stern-Pille zählt +1',
    (tester) async {
      final gesammelt = sammleMatheBelohnungen();
      final controller = ProgressController(initialState: gesammelt);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        ProgressScope(
          controller: controller,
          child: MaterialApp(home: PuzzleScreen(active: true)),
        ),
      );
      // Game mounten und erstes Motiv laden lassen.
      await tester.pump(const Duration(milliseconds: 400));

      Finder pille(String text) => find.descendant(
        of: find.byType(Kopfleiste),
        matching: find.text(text),
      );
      expect(
        pille('${gesammelt.xp}'),
        findsOneWidget,
        reason: 'Stern-Pille zeigt die gesammelten XP',
      );
      expect(
        pille('${gesammelt.muenzen}'),
        findsOneWidget,
        reason: 'Münz-Pille zeigt den gesammelten Beutel',
      );
      expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);

      final game =
          tester
                  .widget<GameWidget>(
                    find.byWidgetPredicate((w) => w is GameWidget),
                  )
                  .game!
              as PuzzleGame;
      expect(game.session, isNotNull, reason: 'Runde muss geladen sein');

      // Neun echte Touch-Drags: jedes Teil in sein Feld.
      for (var i = 0; i < 9; i++) {
        final piece = game.pieces.firstWhere((p) => !p.placed);
        final slot = game.slots[piece.pieceId];
        final origin = (tester.renderObject(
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

      expect(game.placedCount, 9);
      expect(game.phase.value, RoundPhase.celebrating);
      expect(controller.state.solvedPuzzles, 1);
      expect(controller.xp, gesammelt.xp + 1, reason: 'Genau 1 Stern dazu');
      expectErhalten(
        gesammelt,
        controller.state,
        geaendert: {'solvedPuzzles', 'xp'},
      );

      // Belohnung nach dem 600-ms-Erfolgsmoment; die Stern-Pille zählt +1,
      // alle übrigen Zähler stehen weiter.
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Super gemacht!'), findsOneWidget);
      expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);
      expect(find.text('+10 Punkte'), findsNothing);
      expect(
        pille('${gesammelt.xp + 1}'),
        findsOneWidget,
        reason: 'Stern-Pille zeigt den Stern der Belohnung (+1)',
      );
      expect(pille('${gesammelt.xp}'), findsNothing);
      expect(pille('${gesammelt.muenzen}'), findsOneWidget);
      expectErhalten(
        gesammelt,
        controller.state,
        geaendert: {'solvedPuzzles', 'xp'},
      );
      expect(controller.duellLigaWert, gesammelt.duellLigaWert);
      expect(controller.duellUrkunden, gesammelt.duellUrkunden);
      expect(controller.schatzSticker, gesammelt.schatzSticker);
      expect(controller.marktSticker, gesammelt.marktSticker);
      expect(controller.klasse, gesammelt.klasse);
    },
  );
}
