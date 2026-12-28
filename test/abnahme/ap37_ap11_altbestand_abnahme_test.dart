import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/duell/liga_screen.dart';
import 'package:lernolino/games/markt/stand_screen.dart';
import 'package:lernolino/games/schatzsuche/screen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/puzzle/puzzle_screen.dart';
import 'package:lernolino/ui/screens/book_complete/buch_voll_feier.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/duel/liga_keys.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/ui/widgets/untere_navigation.dart';
import 'package:material_ui/material_ui.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP11 (Issue 37 – „Altbestand entfernen“, PR #64).
///
/// Geprüfte Akzeptanzkriterien der Spezifikation:
/// 25. „book_screen, celebration_screen, sticker_slot, star_progress und
///     kid_nav_bar samt zugehöriger Tests sind entfernt.“
///     (`[schritt:flutter analyze]`; der Wachtest ergänzt die vollständige
///     Prüfung über `lib/` und das gesamte `test/`-Verzeichnis einschließlich
///     `test/abnahme/`.)
/// 26. „Die App startet und alle bestehenden Spiele sind erreichbar.“
///     (`[test]`)
///
/// Gespielt wie ein Kind es erlebt über die echte App-Wurzel (`LernolinoApp`)
/// in beiden Zielgrößen (Fire HD 10 600×960 dp, Lenovo M10 Plus 800×1280 dp)
/// mit geladenen Schriften Fredoka, Nunito und MaterialIcons:
/// - App starten → alle vier bestehenden Spiele (Puzzeln, Zahlen-Schatzsuche,
///   Mathe-Markt, Blitz-Rechen-Duell inkl. Liga-Übersicht) öffnen, jeweils
///   echt anspielen und sauber zurückkehren; dazu das kanonische Stickerbuch
///   mit allen vier Reitern und der Sprung über „Weiter puzzeln“ ins Puzzle.
/// - Erster Start ohne gewählte Sticker-Welt → Welt wählen → Home-Screen mit
///   allen vier Spielkarten und Erreichbarkeit jedes Spiels.
/// - Regulärer Puzzle-Abschluss (15. Puzzle per Touch → Belohnung → „Weiter“
///   → kanonische Vollbild-Feier `CelebrationScreen` → „Stickerbuch ansehen“
///   mit 5 / 5 → zurück zu Home) als End-to-End-Nachweis für die kanonischen
///   Nachfolger von `book_screen`, `celebration_screen`, `sticker_slot`,
///   `star_progress` und `kid_nav_bar`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  const entfernteAltDateien = <String>[
    'lib/screens/book/book_screen.dart',
    'lib/screens/book/celebration_screen.dart',
    'lib/screens/book/sticker_slot.dart',
    'lib/widgets/star_progress.dart',
    'lib/widgets/kid_nav_bar.dart',
  ];

  const entfernteDateinamen = <String>{
    'book_screen.dart',
    'celebration_screen.dart',
    'sticker_slot.dart',
    'star_progress.dart',
    'kid_nav_bar.dart',
  };

  const entfernteAltTests = <String>[
    'test/book_screen_test.dart',
    'test/celebration_screen_test.dart',
    'test/sticker_slot_test.dart',
    'test/star_progress_test.dart',
    'test/kid_nav_bar_test.dart',
    'test/golden/book_screen_golden_test.dart',
  ];

  const entfernteImportFragmente = <String>[
    'screens/book/book_screen.dart',
    'screens/book/celebration_screen.dart',
    'screens/book/sticker_slot.dart',
    'widgets/star_progress.dart',
    'widgets/kid_nav_bar.dart',
  ];

  const entfernteAltKlassen = <String>[
    'BookScreen',
    'StickerSlot',
    'StarProgress',
    'KidNavBar',
  ];

  const feierRuhezeit = Duration(milliseconds: 1300);

  setUpAll(ladeBilderbuchSchriften);

  // ---- Kriterium 25: Altbestand samt zugehöriger Tests vollständig weg ----

  group(
    'AP11-25 (Issue 37) book_screen, celebration_screen, sticker_slot, '
    'star_progress und kid_nav_bar samt zugehöriger Tests sind entfernt',
    () {
      test(
        'AP11-25a: Die fünf Alt-Dateien und ihre Alt-Tests existieren nirgends '
        'mehr unter lib/ oder test/, und keine Datei in lib/ oder ganz test/ '
        '(einschließlich test/abnahme/) importiert oder nutzt sie',
        () {
          for (final pfad in entfernteAltDateien) {
            expect(
              File(pfad).existsSync(),
              isFalse,
              reason: 'Alt-Datei $pfad muss entfernt sein (AP11, Kriterium 25).',
            );
          }

          for (final pfad in entfernteAltTests) {
            expect(
              File(pfad).existsSync(),
              isFalse,
              reason:
                  'Alt-Testdatei $pfad muss entfernt sein (AP11, Kriterium 25).',
            );
          }

          // Nirgends unter lib/ darf eine der fünf Dateinamen wieder auftauchen.
          final verboteneLibFunde = <String>[];
          for (final datei in _alleDartDateienUnter('lib')) {
            final pfad = _norm(datei.path);
            final name = pfad.split('/').last;
            if (entfernteDateinamen.contains(name)) {
              verboteneLibFunde.add(pfad);
            }
          }
          expect(
            verboteneLibFunde,
            isEmpty,
            reason:
                'Keine der fünf Alt-Dateien darf unter lib/ liegen: '
                '$verboteneLibFunde',
          );

          // Nirgends unter test/ darf eine dedizierte Testdatei zu den fünf
          // Alt-Screens mehr liegen.
          final verboteneTestDateien = <String>[];
          final altTestMuster = RegExp(
            r'(?:^|/)(?:book_screen|celebration_screen|sticker_slot|'
            r'star_progress|kid_nav_bar)(?:_golden)?_test\.dart$',
          );
          for (final datei in _alleDartDateienUnter('test')) {
            final pfad = _norm(datei.path);
            if (altTestMuster.hasMatch(pfad)) {
              verboteneTestDateien.add(pfad);
            }
          }
          expect(
            verboteneTestDateien,
            isEmpty,
            reason:
                'Alt-Tests der fünf entfernten Screens gefunden: '
                '$verboteneTestDateien',
          );

          // Keine einzige Datei in lib/ oder ganz test/ (inkl. test/abnahme/)
          // darf die entfernten Pfade importieren oder die entfernten Klassen
          // im Code referenzieren.
          const selbst = <String>{
            'test/altbestand_entfernt_test.dart',
            'test/abnahme/ap37_ap11_altbestand_abnahme_test.dart',
            'test/abnahme/ap37_ap10_testsuite_abnahme_test.dart',
          };
          final verstoesse = <String>[];
          for (final wurzel in const <String>['lib', 'test']) {
            for (final datei in _alleDartDateienUnter(wurzel)) {
              final pfad = _norm(datei.path);
              if (selbst.contains(pfad)) continue;
              final code = _ohneKommentare(datei.readAsStringSync());
              for (final fragment in entfernteImportFragmente) {
                if (code.contains(fragment)) {
                  verstoesse.add('$pfad importiert $fragment');
                }
              }
              for (final klasse in entfernteAltKlassen) {
                if (RegExp('\\b$klasse\\b').hasMatch(code)) {
                  verstoesse.add('$pfad referenziert Alt-Klasse $klasse');
                }
              }
            }
          }
          expect(
            verstoesse,
            isEmpty,
            reason:
                'Verbliebene Referenzen auf den entfernten Altbestand '
                'gefunden: $verstoesse',
          );

          // Kanonische Nachfolger bleiben vorhanden.
          for (final kanonisch in const <String>[
            'lib/screens/home_shell.dart',
            'lib/ui/screens/home/home_screen.dart',
            'lib/ui/screens/sticker_book/stickerbuch_screen.dart',
            'lib/ui/screens/book_complete/buch_voll_feier.dart',
            'lib/ui/widgets/untere_navigation.dart',
          ]) {
            expect(
              File(kanonisch).existsSync(),
              isTrue,
              reason: 'Kanonischer Baustein $kanonisch muss erhalten bleiben.',
            );
          }
        },
      );
    },
  );

  // ---- Kriterium 26: App startet und alle bestehenden Spiele erreichbar ---

  group(
    'AP11-26 (Issue 37) Die App startet und alle bestehenden Spiele sind '
    'erreichbar',
    () {
      for (final (name, groesse) in geraete) {
        testWidgets(
          'AP11-26a ($name dp): App startet auf dem Home-Screen → alle vier '
          'Spiele (Puzzeln, Zahlen-Schatzsuche, Mathe-Markt, '
          'Blitz-Rechen-Duell inkl. Liga) öffnen, jeweils echt anspielen und '
          'sauber zurückkehren → Stickerbuch (4 Reiter) über die untere '
          'Navigation erreichen und per „Weiter puzzeln“ zurück ins Puzzle',
          (tester) async {
            stelleGroesseEin(tester, groesse);
            await tester.pumpWidget(
              const LernolinoApp(
                schatzSeed: spielSeed,
                marktSeed: spielSeed,
                duellSeed: spielSeed,
              ),
            );
            await tester.pump(const Duration(milliseconds: 400));
            erwarteHomeScreen(tester);
            expect(
              find.byType(UntereNavigation),
              findsOneWidget,
              reason: 'Kanonische untere Navigation ersetzt kid_nav_bar.',
            );
            expect(tester.takeException(), isNull);
            await ladeBilder(tester);
            await bildschirmfoto(tester, 'ap11-home-$name');

            // 1. Spiel: Puzzeln (Shell-Bereich) – öffnen, ein Teil per Touch
            //    einrasten lassen, über die untere Navigation zurück zum Home.
            await oeffnePuzzle(tester);
            expect(find.byType(PuzzleScreen), findsOneWidget);
            expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
            final game = spielVon(tester);
            expect(game.pieces, hasLength(9));
            await zieheTeilZuSlot(tester, game, 0, 0);
            expect(
              game.placedCount,
              1,
              reason: 'Im Puzzle lässt sich ein Teil per Touch einrasten.',
            );
            expect(tester.takeException(), isNull);
            if (groesse == grossGeraet) {
              await ladeBilder(tester);
              await bildschirmfoto(tester, 'ap11-puzzle-$name');
            }

            await zurueckZumHome(tester);

            // 2. Spiel: Zahlen-Schatzsuche (Route) – öffnen, erste Station per
            //    Touch lösen (Fackel-Pille rückt von Truhe 1 auf Truhe 2 vor),
            //    über „Zurück“ zurück zum Home.
            await oeffneSchatzsuche(tester);
            expect(find.byType(SchatzsucheScreen), findsOneWidget);
            expect(
              find.bySemanticsLabel(RegExp(r'^Truhe 1 von \d+$')),
              findsOneWidget,
              reason: 'Schatzsuche startet an Truhe 1.',
            );
            await loeseStation(tester);
            expect(
              find.bySemanticsLabel(RegExp(r'^Truhe 2 von \d+$')),
              findsOneWidget,
              reason:
                  'Nach Lösen der ersten Schatzsuche-Station steht die '
                  'Fackel-Pille auf Truhe 2.',
            );
            if (groesse == grossGeraet) {
              await ladeBilder(tester);
              await bildschirmfoto(tester, 'ap11-schatzsuche-$name');
            }
            expect(tester.takeException(), isNull);

            await tester.tap(imSchatz(key('touch-zurueck')).hitTestable());
            await warteBisWeg(tester, schatz());
            erwarteHomeScreen(tester);

            // 3. Spiel: Mathe-Markt (Route) – öffnen, ersten Auftrag wie ein
            //    Kind lösen (Lob „Super! Die Kasse klingelt!“, danach steht der
            //    nächste Auftrag), über „Zurück“ zurück zum Home.
            await oeffneMarkt(tester);
            expect(find.byType(MarktScreen), findsOneWidget);
            if (groesse == grossGeraet) {
              await ladeBilder(tester);
              await bildschirmfoto(tester, 'ap11-markt-$name');
            }
            await loeseMarktAuftrag(tester);
            expect(
              find.text('Super! Die Kasse klingelt!'),
              findsNothing,
              reason: 'Nach dem Lob wechselt der Markt zum nächsten Auftrag.',
            );
            expect(
              marktSpruch(),
              findsOneWidget,
              reason: 'Der nächste Auftrag des Mathe-Markts ist sichtbar.',
            );
            expect(tester.takeException(), isNull);

            await tester.tap(imMarkt(key('touch-zurueck')).hitTestable());
            await warteBisWeg(tester, markt());
            erwarteHomeScreen(tester);

            // 4. Spiel: Blitz-Rechen-Duell (Route) – öffnen, erste Aufgabe
            //    lösen (Kind gewinnt den ersten Stern), Liga-Übersicht öffnen
            //    und schließen, über „Zurück“ zurück zum Home.
            await oeffneDuell(tester);
            expect(find.byType(DuellScreen), findsOneWidget);
            expect(find.byKey(DuellKeys.drache), findsOneWidget);
            if (groesse == grossGeraet) {
              await ladeBilder(tester);
              await bildschirmfoto(tester, 'ap11-duell-$name');
            }
            await loeseDuellFrage(tester);
            expect(
              duellSterne(tester, DuellKeys.kindSterne),
              1,
              reason: 'Im Duell bringt die gelöste Aufgabe dem Kind 1 Stern.',
            );
            expect(tester.takeException(), isNull);

            await tester.tap(key('touch-liga-info').hitTestable());
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 500));
            expect(find.byType(LigaScreen), findsOneWidget);
            expect(find.text(LigaTexte.titel), findsOneWidget);
            expect(tester.takeException(), isNull);

            await tester.tap(
              find.descendant(
                of: find.byType(LigaScreen),
                matching: key('touch-zurueck'),
              ).hitTestable(),
            );
            await warteBisWeg(tester, find.byType(LigaScreen));
            expect(duell().hitTestable(), findsOneWidget);

            await duellZurueckLaufend(tester);

            // Kanonisches 15-Slot-Stickerbuch (ersetzt book_screen +
            // sticker_slot; seit Issue #38 AP3 auch für Fahrzeuge das
            // 15-Slot-Welt-Buch): öffnen, 0 von 15 Stickern prüfen, über den
            // Zurück-Knopf zurück zum Home.
            await oeffneBuchUndPruefeWeltSlots(
              tester,
              wo: 'AP11-26a ($name)',
              buchSticker: 0,
              schaetze: 0,
              markt: 0,
              urkunden: 0,
            );
            if (groesse == grossGeraet) {
              await ladeBilder(tester);
              await bildschirmfoto(tester, 'ap11-stickerbuch-$name');
            }

            await tester.tap(find.byKey(zurueckKnopf).hitTestable());
            await tester.pump(const Duration(milliseconds: 400));
            erwarteHomeScreen(tester);
            expect(tester.takeException(), isNull);
          },
          timeout: const Timeout(Duration(minutes: 5)),
        );
      }

      testWidgets(
        'AP11-26b (800x1280 dp): Erster Start ohne gespeicherte Sticker-Welt '
        '→ Sticker-Welt „Fahrzeuge“ wählen → Home-Screen zeigt alle vier '
        'Spielkarten und jedes Spiel lässt sich öffnen und wieder verlassen',
        (tester) async {
          stelleGroesseEin(tester, grossGeraet);
          await tester.pumpWidget(
            LernolinoApp(
              stickerWeltStore: InMemoryStickerWeltStore(),
              schatzSeed: spielSeed,
              marktSeed: spielSeed,
              duellSeed: spielSeed,
            ),
          );
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byType(WeltwahlScreen), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(WeltwahlScreen),
              matching: find.byType(Text),
            ),
            findsNothing,
          );

          await tester.tap(
            find.byKey(WeltwahlKeys.karteTouch(StickerWelt.fahrzeuge)),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 1200));
          await tester.pump();
          expect(find.byType(WeltwahlScreen), findsNothing);
          erwarteHomeScreen(tester);

          // Alle vier Spiele sind nach dem Erststart erreichbar.
          await oeffnePuzzle(tester);
          expect(find.byType(PuzzleScreen), findsOneWidget);
          await zurueckZumHome(tester);

          await oeffneSchatzsuche(tester);
          await tester.tap(imSchatz(key('touch-zurueck')).hitTestable());
          await warteBisWeg(tester, schatz());

          await oeffneMarkt(tester);
          await tester.tap(imMarkt(key('touch-zurueck')).hitTestable());
          await warteBisWeg(tester, markt());

          await oeffneDuell(tester);
          await duellZurueckLaufend(tester);

          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 3)),
      );

      testWidgets(
        'AP11-26c (800x1280 dp): Nach dem 15. Sticker (14/15 Slots → 15. '
        'Puzzle) öffnet „Weiter“ die kanonische Abschluss-Feier '
        '(buch_voll_feier.dart) → „Stickerbuch ansehen“ zeigt 15 von 15 '
        'Stickern → zurück zu Home sind weiter alle Spiele erreichbar',
        (tester) async {
          final controller = ProgressController(
            initialState: const ProgressState(
              solvedPuzzles: 14,
              schatzSticker: 4,
              marktSticker: 4,
              duellUrkunden: 2,
            ),
          );
          addTearDown(controller.dispose);
          await starteAppMitStand(tester, grossGeraet, controller);

          await oeffnePuzzle(tester);
          expect(find.text('Sticker 5 · Teil 2 von 3'), findsOneWidget);
          await lostPuzzleDurchTouch(tester, spielVon(tester));
          await erwarteBelohnungsOverlay(tester, erwartetesTeil: 3);
          expect(find.text('Alle Sticker gesammelt!'), findsOneWidget);

          await tippeWeiter(tester);
          expect(
            find.byType(CelebrationScreen).hitTestable(),
            findsOneWidget,
            reason:
                'Nach Entfernung der Alt-Weiterleitung öffnet die kanonische '
                'Abschluss-Feier (lib/ui/screens/book_complete/buch_voll_feier.dart).',
          );
          expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsOneWidget);
          await tester.pump(feierRuhezeit);
          expect(find.text('Buch voll!').hitTestable(), findsOneWidget);
          expect(
            find.text('Du hast alle 15 Sticker gesammelt.').hitTestable(),
            findsOneWidget,
          );
          await ladeBilder(tester);
          await bildschirmfoto(tester, 'ap11-buch-voll-feier-800x1280');

          await tester.tap(find.text('Stickerbuch ansehen').hitTestable());
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byType(CelebrationScreen), findsNothing);
          expect(find.byType(StickerbuchScreen).hitTestable(), findsOneWidget);
          expect(
            tester
                .widget<Semantics>(
                  find.byKey(StickerbuchKeys.fortschrittSterne),
                )
                .properties
                .label,
            '15 von 15 Stickern',
          );

          await zurueckZumHome(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );
    },
  );
}

Iterable<File> _alleDartDateienUnter(String wurzel) sync* {
  final ordner = Directory(wurzel);
  if (!ordner.existsSync()) return;
  for (final datei in ordner.listSync(recursive: true).whereType<File>()) {
    final pfad = _norm(datei.path);
    if (pfad.endsWith('.dart')) yield datei;
  }
}

String _norm(String pfad) => pfad.replaceAll('\\', '/');

String _ohneKommentare(String quelle) {
  final ohneBlock = quelle.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
  final zeilen = <String>[];
  for (final zeile in ohneBlock.split('\n')) {
    final pos = zeile.indexOf('//');
    zeilen.add(pos == -1 ? zeile : zeile.substring(0, pos));
  }
  return zeilen.join('\n');
}
