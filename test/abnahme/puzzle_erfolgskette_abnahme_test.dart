import 'package:flutter/widgets.dart' show Image, Semantics;
import 'package:flutter_test/flutter_test.dart';

import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_screen.dart';
import 'package:lernolino/stickerbuch/stickerbuch_screen.dart';
import 'package:lernolino/ui/screens/book_complete/buch_voll_feier.dart';

import 'abnahme_helfer.dart';

/// Abnahmetests N1 – Fehlerbehebung „Puzzle fertig gestellt → nichts
/// passiert“ (PR #7).
///
/// Ablauf wie ihn ein Nutzer erlebt: App starten, alle 9 Teile per Touch in
/// das Brett ziehen, Erfolgsmoment und Belohnung mitverfolgen, „Weiter“
/// drücken – über drei Puzzles bis zum Sticker-Komplett und zum 15. Puzzle in
/// die Abschluss-Feier.
void main() {
  testWidgets(
    'App starten, Puzzle per Touch lösen: 9. Teil rastet ein → sofort '
    'Konfetti und Brett-Animation, danach Belohnungs-Overlay „1/3“, '
    '„Weiter“ lädt das nächste Puzzle',
    (tester) async {
      stellePixelDarstellungEin(tester);
      await starteApp(tester);
      await oeffnePuzzle(tester);
      final game = spielVon(tester);

      // Ausgangslage: Puzzle über die Karte „Puzzeln“ geöffnet, Fortschritt 0
      // (Text der Fortschritts-Karte nach Entwurf 02_puzzle).
      expect(game.session, isNotNull, reason: 'Runde muss geladen sein');
      expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
      expect(find.byType(StickerRewardOverlay), findsNothing);

      // 8 der 9 Teile richtig einrasten – noch kein Erfolgsmoment.
      for (var i = 0; i < 8; i++) {
        final piece = game.pieces.firstWhere((p) => !p.placed);
        await zieheTeilZuSlot(tester, game, piece.pieceId, piece.pieceId);
      }
      expect(game.placedCount, 8);
      expect(game.phase.value, RoundPhase.playing);

      // 9. und letztes Teil: Konfetti starten sofort mit dem Einrasten …
      final konfettiVorher = game.confetti.activeParticleCount;
      final letztes = game.pieces.firstWhere((p) => !p.placed);
      await zieheTeilZuSlot(tester, game, letztes.pieceId, letztes.pieceId);
      await tester.pump(const Duration(milliseconds: 50));

      expect(game.placedCount, 9);
      expect(game.phase.value, RoundPhase.celebrating);
      expect(
        game.confetti.activeParticleCount,
        greaterThan(konfettiVorher),
        reason: 'Konfetti müssen mit dem 9. Teil sofort starten',
      );
      // … das Overlay kommt erst nach dem Erfolgsmoment (600 ms), nicht davor.
      expect(find.byType(StickerRewardOverlay), findsNothing);

      // Brett-Animation (Hüpfer) läuft unmittelbar danach: Das Brett skaliert
      // während des Erfolgsmoments kurz über 1,0 (400-ms-Hüpfer).
      var brettHuepft = false;
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        if (game.slots.first.scale.x > 1.0) {
          brettHuepft = true;
          break;
        }
      }
      expect(
        brettHuepft,
        isTrue,
        reason: 'Brett-Hüpfer muss unmittelbar nach dem 9. Teil laufen',
      );

      // Belohnungs-Overlay mit dem neuen Sticker-Teil: „Super gemacht!“, ein
      // gefüllter Teile-Balken, Zeile „Noch 2 Puzzles bis zum Sticker!“
      // (Entwurf 03_puzzle_geschafft, AP2).
      await erwarteBelohnungsOverlay(
        tester,
        erwartetesTeil: 1,
        erwarteterTitel: 'Super gemacht!',
      );
      expect(find.text('Noch 2 Puzzles bis zum Sticker!'), findsOneWidget);
      expect(game.phase.value, RoundPhase.awaitingNext);

      // „Weiter“ lädt das nächste Motiv – neue Runde ist spielbar.
      await tippeWeiter(tester);
      expect(find.byType(StickerRewardOverlay), findsNothing);
      expect(find.text('Super gemacht!'), findsNothing);
      expect(game.session!.spec.id, 2, reason: 'nächstes Motiv geladen');
      expect(game.phase.value, RoundPhase.playing);
      expect(game.placedCount, 0);
      expect(game.pieces.where((p) => !p.placed), hasLength(9));
      // Fortschritt nach dem ersten gelösten Puzzle: genau 1 Teil frei.
      expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);
    },
  );

  testWidgets(
    'Drei Puzzles hintereinander lösen: Erfolgsmoment und Overlay jedes Mal '
    'zuverlässig, beim dritten Sticker-Komplett-Feier, danach beginnt der '
    'nächste Sticker',
    (tester) async {
      stellePixelDarstellungEin(tester);
      await starteApp(tester);
      await oeffnePuzzle(tester);
      final game = spielVon(tester);

      for (var runde = 1; runde <= 3; runde++) {
        await lostPuzzleDurchTouch(tester, game);

        // Erfolgsmoment kommt in jeder Runde zuverlässig.
        expect(game.placedCount, 9, reason: 'Runde $runde gelöst');
        expect(
          game.phase.value,
          RoundPhase.celebrating,
          reason: 'Runde $runde',
        );
        expect(
          game.confetti.activeParticleCount,
          greaterThan(0),
          reason: 'Konfetti in Runde $runde',
        );

        // Overlay zeigt das jeweilige Teil: 1, 2 bzw. 3 gefüllte Teile-Balken;
        // „Sticker komplett!“ steht beim dritten Teil unter den Balken.
        await erwarteBelohnungsOverlay(
          tester,
          erwartetesTeil: runde,
          erwarteterTitel: 'Super gemacht!',
        );
        expect(
          find.text('Sticker komplett!'),
          runde == 3 ? findsOneWidget : findsNothing,
          reason: '„Sticker komplett!“ nur beim dritten Teil (Runde $runde)',
        );

        await tippeWeiter(tester);
      }

      // Nach 3 gelösten Puzzles ist Sticker 1 vollständig (3 Teile), der
      // nächste Sticker beginnt – der Fortschritt bleibt ablesbar.
      expect(find.text('Sticker 2 · Teil 0 von 3'), findsOneWidget);

      // Auch im 15-Slot-Stickerbuch ist Slot 0 jetzt sichtbar freigeschaltet.
      await wechsleReiter(tester, 'Stickerbuch');
      expect(
        tester
            .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
            .properties
            .label,
        '1 von 15 Stickern',
      );
      expect(
        find.descendant(
          of: find.byKey(StickerbuchKeys.slot(0)),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Nach dem 15. gelösten Puzzle (14/15 Welt-Slots vorbelegt) erscheint die '
    'Abschluss-Feier – Belohnung zuerst, Feier nach „Weiter“',
    (tester) async {
      stellePixelDarstellungEin(tester);
      // 14/15 Welt-Slots vorbelegt: das 15. Puzzle schaltet Slot 4 (15/15) frei.
      final controller = ProgressController(
        initialState: const ProgressState(
          solvedPuzzles: 14,
          schatzSticker: 4,
          marktSticker: 4,
          duellUrkunden: 2,
        ),
      );
      addTearDown(controller.dispose);
      await starteAppMitFortschritt(tester, controller);
      await oeffnePuzzle(tester);
      final game = spielVon(tester);

      expect(find.text('Sticker 5 · Teil 2 von 3'), findsOneWidget);
      expect(find.byType(CelebrationScreen), findsNothing);

      // 15. Puzzle per Touch lösen.
      await lostPuzzleDurchTouch(tester, game);
      expect(game.phase.value, RoundPhase.celebrating);

      // Erst die Belohnung: „Super gemacht!“, drei gefüllte Teile-Balken,
      // Zeile „Alle Sticker gesammelt!“ (Welt-Buch voll) – noch keine Feier.
      await erwarteBelohnungsOverlay(
        tester,
        erwartetesTeil: 3,
        erwarteterTitel: 'Super gemacht!',
      );
      expect(find.text('Alle Sticker gesammelt!'), findsOneWidget);
      expect(find.byType(CelebrationScreen), findsNothing);

      // „Weiter“ führt in die Vollbild-Abschluss-Feier der Fahrzeug-Welt
      // (15/15 Sticker, Issue #38 AP3).
      await tippeWeiter(tester);
      expect(find.byType(CelebrationScreen), findsOneWidget);
      expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsOneWidget);
      expect(find.text('Buch voll!'), findsOneWidget);
      expect(find.text('Du hast alle 15 Sticker gesammelt.'), findsOneWidget);
      expect(find.text('Stickerbuch ansehen'), findsOneWidget);
      expect(find.text('Nochmal von vorn'), findsOneWidget);
    },
  );

  testWidgets(
    'Ganzer Puzzle-Sammelweg ohne Vorbelegung: 15 Puzzles per Touch lösen '
    'schaltet alle 5 Puzzle-Slots (0..4) im 15-Slot-Stickerbuch frei',
    (tester) async {
      stellePixelDarstellungEin(tester);
      await starteApp(tester);
      await oeffnePuzzle(tester);
      final game = spielVon(tester);

      for (var runde = 1; runde <= 15; runde++) {
        await lostPuzzleDurchTouch(tester, game);
        expect(
          game.phase.value,
          RoundPhase.celebrating,
          reason: 'Erfolgsmoment muss in Runde $runde kommen',
        );

        final teil = ((runde - 1) % 3) + 1;
        final letzterSticker = runde % 3 == 0;
        await erwarteBelohnungsOverlay(
          tester,
          erwartetesTeil: teil,
          erwarteterTitel: 'Super gemacht!',
        );
        expect(
          find.text(
            letzterSticker
                ? 'Sticker komplett!'
                : 'Noch ${3 - teil} Puzzle${3 - teil == 1 ? '' : 's'} bis zum '
                      'Sticker!',
          ),
          findsOneWidget,
          reason: 'Zeile unter den Teile-Balken in Runde $runde',
        );
        await tippeWeiter(tester);
      }

      // Nach 15 Puzzles sind alle 5 Puzzle-Slots (Slots 0..4) im
      // 15-Slot-Stickerbuch freigeschaltet; die 15/15-Buch-voll-Feier startet
      // erst, wenn auch die übrigen Slots gesammelt sind.
      expect(find.byType(CelebrationScreen), findsNothing);
      await wechsleReiter(tester, 'Stickerbuch');
      expect(
        tester
            .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
            .properties
            .label,
        '5 von 15 Stickern',
      );
      for (var i = 0; i < 5; i++) {
        expect(
          find.descendant(
            of: find.byKey(StickerbuchKeys.slot(i)),
            matching: find.byType(Image),
          ),
          findsOneWidget,
          reason: 'Puzzle-Slot $i muss nach 15 Puzzles freigeschaltet sein.',
        );
      }
    },
  );
}
