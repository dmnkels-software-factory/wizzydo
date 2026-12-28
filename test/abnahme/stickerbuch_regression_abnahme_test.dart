import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/stickerbuch/stickerbuch_screen.dart';
import 'package:lernolino/ui/screens/book_complete/buch_voll_feier.dart';

import '../helfer/sperre_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahme-Regressionstests zu den bereits ausgelieferten Arbeitspaketen
/// AP1–AP5 (Spezifikation „Prototyp“, Abschnitt 4) auf dem Stand von PR #7.
///
/// Alles aus Nutzersicht über die echte App: Navigation, Touch-Ziehen,
/// Belohnung, Stickerbuch, Abschluss und App-Neustart. Seit dem Bilderbuch-
/// Upgrade startet die App auf dem Home-Screen; das Puzzle öffnet die Karte
/// „Puzzeln“ (Option A des Owners, `abnahme_helfer.dart`).
///
/// Seit AP3 (PR #28, Entwurf 04_stickerbuch) zeigt das Stickerbuch den
/// Fortschritt nicht mehr als Text „Sticker N: T/3 Teile“ mit „?“-
/// Platzhaltern, sondern als Buch-Seite (Key `buch-seite`): komplette Sticker
/// mit Semantik „Sticker N komplett“, der aktuelle Slot mit „Aktueller Sticker
/// N, Teil T von 3“, verborgene Slots mit „Noch verborgener Sticker N“ und
/// Schloss, dazu der Zähler „N / 5“. Die geprüften Abläufe (Fortschritt im
/// Buch ablesbar, Play-Fläche, Abschluss bei vollem Buch, Reset) gelten
/// unverändert.
///
/// Seit AP3 des Auftrags „Puzzle löscht Fortschritt; versteckten
/// Entwickler-Zugang entfernen“ (PR #42) gibt es den versteckten 5-s-
/// Vorschau-Haltegriff auf der Buch-Seite nicht mehr: Die Abschluss-Feier
/// öffnet nur noch „Weiter“ nach dem letzten Puzzle. „AP4/Anforderung 9“
/// füllt das Buch deshalb über den regulären Weg (14 gelöst vorbelegt → 15.
/// Puzzle per Touch → „Weiter“) statt über den Haltegriff.
///
/// Seit Issue #85 (PR #91) liegt „Nochmal von vorn“ hinter der
/// Erwachsenen-Sperre: Ein Tipp öffnet den Sperren-Dialog (Key
/// `sperre_dialog`), erst nach bestandener Rechenaufgabe (Aufgabe vom Text
/// `sperre_aufgabe` lesen, Produkt über `sperre_ziffer_*` eintippen,
/// `sperre_bestatigen`) leert der Knopf das Buch. Die Feier und der Reset
/// selbst laufen unverändert weiter.
///
/// Stand Issue #37 (AP1/AP11): Der frühere Test „AP2/Anforderung 11:
/// Fortschritt nur im Speicher – nach App-Neustart beginnt das Stickerbuch
/// leer“ widerspricht der dauerhaften Speicherung aus AP1 (PR #50, geprüft in
/// `ap37_ap1_fortschritt_persistenz_abnahme_test.dart`) und ist entfernt;
/// `CelebrationScreen` wird direkt über `lib/ui/screens/book_complete/buch_voll_feier.dart`
/// statt über die in AP11 entfernte Alt-Weiterleitung importiert.

/// Die Buch-Seite des Stickerbuchs (Entwurf 04_stickerbuch, Key `buch-seite`):
/// Rahmen der Slots und Zähler „N / 5“.
Finder buchSeite() => find.byKey(const ValueKey<String>('buch-seite'));

void main() {
  testWidgets(
    'AP1/Anforderung 3: App startet auf dem Home-Screen, die Karte „Puzzeln“ '
    'öffnet das Puzzle, das Stickerbuch ist über die untere Navigation '
    'jederzeit erreichbar – und zurück',
    (tester) async {
      stellePixelDarstellungEin(tester);
      await starteApp(tester);
      await oeffnePuzzle(tester);

      // Puzzle offen: Spielfläche sichtbar, Fortschritt ablesbar (Text der
      // Fortschritts-Karte seit AP2, Entwurf 02_puzzle).
      expect(
        find.byWidgetPredicate((w) => w is GameWidget),
        findsOneWidget,
        reason: 'Karte „Puzzeln“ öffnet das Puzzle',
      );
      expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);

      // Beide Bereiche über die untere Navigation erreichbar (seit Issue #38
      // AP3 das textfreie 15-Slot-Welt-Stickerbuch).
      await wechsleReiter(tester, 'Stickerbuch');
      expect(find.byKey(StickerbuchKeys.raster), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is GameWidget),
        findsNothing,
        reason: 'Spielfläche nur im aktiven Bereich sichtbar',
      );

      await wechsleReiter(tester, 'Puzzeln');
      expect(
        find.byWidgetPredicate((w) => w is GameWidget),
        findsOneWidget,
        reason: 'Zurück zum Puzzeln jederzeit möglich',
      );
    },
  );

  testWidgets(
    'AP3: Das Puzzle ist per Touch bedienbar und lösbar – ein Fehlversuch '
    'federt weich zurück, danach bleibt das Puzzle lösbar',
    (tester) async {
      stellePixelDarstellungEin(tester);
      await starteApp(tester);
      await oeffnePuzzle(tester);
      final game = spielVon(tester);

      // Teil 0 absichtlich auf ein falsches Feld ziehen (ganz anderes Eck).
      await zieheTeilZuSlot(tester, game, 0, 8);
      expect(game.placedCount, 0, reason: 'Falsches Feld darf nicht einrasten');
      // Das Teil federt in die Ablage zurück (weiches Feedback, kein Raster).
      await tester.pump(const Duration(milliseconds: 600));
      final teil = game.pieces[0];
      expect(teil.isAnimating, isFalse);
      expect(teil.position.x, closeTo(teil.home.x, 1.0));
      expect(teil.position.y, closeTo(teil.home.y, 1.0));

      // Danach das Puzzle vollständig per Touch lösen.
      await lostPuzzleDurchTouch(tester, game);
      expect(game.placedCount, 9);
      expect(game.phase.value, RoundPhase.celebrating);
      await erwarteBelohnungsOverlay(tester, erwartetesTeil: 1);
    },
  );

  testWidgets(
    'AP2/AP4: Jedes gelöste Puzzle schaltet genau 1 Teil frei, der Fortschritt '
    'ist auf beiden Bereichen ablesbar („Sticker 1 · Teil 1 von 3“ → '
    '„Sticker 1 · Teil 2 von 3“)',
    (tester) async {
      stellePixelDarstellungEin(tester);
      await starteApp(tester);
      await oeffnePuzzle(tester);
      final game = spielVon(tester);

      // Erstes Puzzle lösen → genau Teil 1 von 3.
      await lostPuzzleDurchTouch(tester, game);
      await erwarteBelohnungsOverlay(tester, erwartetesTeil: 1);
      await tippeWeiter(tester);
      expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);

      // Zweites Puzzle lösen → genau Teil 2 von 3 (nicht mehr).
      await lostPuzzleDurchTouch(tester, game);
      await erwarteBelohnungsOverlay(tester, erwartetesTeil: 2);
      await tippeWeiter(tester);
      expect(find.text('Sticker 1 · Teil 2 von 3'), findsOneWidget);

      // Im 15-Slot-Welt-Stickerbuch (Issue #38 AP3) zählt jeder vollständige
      // Sticker als freigeschalteter Slot (nach 2 Puzzles noch 0 von 15).
      await wechsleReiter(tester, 'Stickerbuch');
      expect(
        tester
            .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
            .properties
            .label,
        '0 von 15 Stickern',
        reason: 'Noch kein Sticker komplett (2 von 3 Puzzle-Teilen)',
      );
      expect(
        find.descendant(
          of: find.byKey(StickerbuchKeys.raster),
          matching: find.byIcon(Icons.lock_rounded),
        ),
        findsNWidgets(15),
      );
    },
  );

  testWidgets(
    'AP4/Anforderung 7: Das 15-Slot-Stickerbuch zeigt freigeschaltete Sticker '
    'sichtbar als Bilder und ungesammelte als verdeckte Slots mit Schloss',
    (tester) async {
      stellePixelDarstellungEin(tester);
      await starteApp(tester);

      // Ausgangslage im Buch: 15 verdeckte Slots mit Schloss.
      await wechsleReiter(tester, 'Stickerbuch');
      expect(
        tester
            .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
            .properties
            .label,
        '0 von 15 Stickern',
      );
      expect(
        find.descendant(
          of: find.byKey(StickerbuchKeys.raster),
          matching: find.byIcon(Icons.lock_rounded),
        ),
        findsNWidgets(15),
      );

      // 4 Puzzles lösen: Sticker 1 (Slot 0) komplett (3 Teile), Sticker 2 hat 1 Teil.
      await wechsleReiter(tester, 'Puzzeln');
      final game = spielVon(tester);
      for (var runde = 1; runde <= 4; runde++) {
        await lostPuzzleDurchTouch(tester, game);
        await erwarteBelohnungsOverlay(
          tester,
          erwartetesTeil: ((runde - 1) % 3) + 1,
        );
        await tippeWeiter(tester);
      }
      expect(find.text('Sticker 2 · Teil 1 von 3'), findsOneWidget);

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
        reason: 'Slot 0 zeigt den freigeschalteten Fahrzeug-Sticker',
      );
      expect(
        find.descendant(
          of: find.byKey(StickerbuchKeys.raster),
          matching: find.byIcon(Icons.lock_rounded),
        ),
        findsNWidgets(14),
        reason: 'Vierzehn verborgene Slots zeigen das Schloss',
      );
      expect(
        find.descendant(of: buchSeite(), matching: find.text('?')),
        findsNothing,
        reason: 'Der „?“-Platzhalter ist entfallen',
      );
    },
  );

  testWidgets(
    'AP4/Anforderung 9: Bei vollem 15-Slot-Stickerbuch (15/15) wird der '
    'Abschluss deutlich angezeigt, das Buch bleibt erreichbar, „Nochmal von '
    'vorn“ leert es – hinter der Erwachsenen-Sperre (Issue 85)',
    (tester) async {
      stellePixelDarstellungEin(tester);
      // 14/15 Welt-Slots vorbelegt: das 15. Puzzle füllt Slot 4 → 15/15.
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
      expect(find.text('Sticker 5 · Teil 2 von 3'), findsOneWidget);
      await lostPuzzleDurchTouch(tester, spielVon(tester));
      await erwarteBelohnungsOverlay(tester, erwartetesTeil: 3);
      expect(find.text('Alle Sticker gesammelt!'), findsOneWidget);
      expect(find.byType(CelebrationScreen), findsNothing);
      await tippeWeiter(tester);

      // Deutliche Vollbild-Abschluss-Anzeige der Fahrzeug-Welt (15/15).
      expect(find.byType(CelebrationScreen), findsOneWidget);
      expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsOneWidget);
      expect(find.text('Buch voll!'), findsOneWidget);
      expect(find.text('Du hast alle 15 Sticker gesammelt.'), findsOneWidget);

      // „Nochmal von vorn“ öffnet die Erwachsenen-Sperre (Issue #85, Anforderung
      // 9): Ein Tipp löscht nichts; erst nach bestandener Rechenaufgabe leert
      // der Knopf das Buch (Reset).
      await tester.tap(find.text('Nochmal von vorn').hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(SperreKeys.dialog), findsOneWidget);
      expect(find.byType(CelebrationScreen), findsOneWidget);
      await loeseSperre(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(SperreKeys.dialog), findsNothing);
      expect(find.byType(CelebrationScreen), findsNothing);
      expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
      await wechsleReiter(tester, 'Stickerbuch');
      expect(
        tester
            .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
            .properties
            .label,
        '0 von 15 Stickern',
        reason: 'Nach „Nochmal von vorn“ ist das Buch leer',
      );

      // Buch erneut voll (15/15 Slots): über den Feier-Knopf im Stickerbuch
      // erscheint die Feier erneut, „Stickerbuch ansehen“ führt zurück ins
      // volle 15-Slot-Buch.
      final voll = ProgressController(
        initialState: ProgressState.mitFreigeschaltetenSlots(
          List<int>.generate(15, (i) => i),
          solvedPuzzles: ProgressState.totalPuzzles,
          schatzSticker: 4,
          marktSticker: 4,
          duellUrkunden: 2,
        ),
      );
      addTearDown(voll.dispose);
      await starteAppMitFortschritt(
        tester,
        voll,
        schluessel: const ValueKey('neustart-voll'),
      );
      await wechsleReiter(tester, 'Stickerbuch');
      await tester.tap(find.byKey(StickerbuchKeys.feierKnopf).hitTestable());
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CelebrationScreen), findsOneWidget);

      await tester.tap(find.text('Stickerbuch ansehen'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CelebrationScreen), findsNothing);
      expect(
        tester
            .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
            .properties
            .label,
        '15 von 15 Stickern',
      );
      expect(find.byIcon(Icons.lock_rounded), findsNothing);
    },
  );
}
