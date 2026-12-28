import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/home_shell.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_screen.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/ui/screens/book_complete/buch_voll_feier.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';

import 'helfer/sperre_helfer.dart';

/// App-Gerüst seit dem Bilderbuch-Upgrade (UI-Upgrade AP1): Die Shell startet
/// auf dem Home-Screen (01_home); die Karte „Puzzeln“ öffnet den Puzzle-
/// Bereich, die Reiter der unteren Navigation führen zum Stickerbuch und
/// zurück (Keys `touch-nav-buch`, `touch-nav-spielen`).
void main() {
  // Portrait-Zielgröße wie in der Abnahme (stellePixelDarstellungEin): Die
  // App ist hochkant fixiert; der 800×600-Standard-Viewport der Testumgebung
  // ist kein Zielgerät – seit N13 (2×2-Spieleauswahl + Navigation) passt das
  // Stickerbuch dort nicht mehr ohne Überlauf.
  void stellePortraitEin(WidgetTester tester) {
    tester.view.physicalSize = const Size(520 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  const Key homePuzzle = ValueKey<String>('home-puzzle');
  const Key navSpielen = ValueKey<String>('touch-nav-spielen');
  const Key navBuch = ValueKey<String>('touch-nav-buch');
  const Key zurueck = ValueKey<String>('touch-zurueck');

  Future<void> pumpShell(WidgetTester tester) async {
    stellePortraitEin(tester);
    await tester.pumpWidget(const MaterialApp(home: HomeShell()));
    // Feste Pumpen statt pumpAndSettle: Das Flame-Game läuft im aktiven
    // Bereich weiter (Ticker), pumpAndSettle würde auf Ruhe warten. Zwei
    // Pumpen, damit das pausierte Spiel montiert (Motiv dekodiert, Teile
    // samt Drag-Erkennung angemeldet) und dann pausiert ist.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> pumpShellWithProgress(
    WidgetTester tester,
    ProgressController controller,
  ) async {
    stellePortraitEin(tester);
    await tester.pumpWidget(
      ProgressScope(
        controller: controller,
        child: const MaterialApp(home: HomeShell()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Öffnet das Puzzle wie ein Kind: Karte „Puzzeln“ antippen.
  Future<void> oeffnePuzzle(WidgetTester tester) async {
    await tester.tap(find.byKey(homePuzzle));
    await tester.pump(const Duration(milliseconds: 800));
  }

  PuzzleGame gameOf(WidgetTester tester) {
    // Das GameWidget lebt auch im unsichtbaren Bereich (IndexedStack) –
    // dort ist es offstage, der Finder muss es trotzdem finden.
    final widget = tester.widget<GameWidget>(
      find.byWidgetPredicate((w) => w is GameWidget, skipOffstage: false),
    );
    return widget.game! as PuzzleGame;
  }

  testWidgets('Startet auf dem Home-Screen (01_home)', (tester) async {
    await pumpShell(tester);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Was spielen wir heute?'), findsOneWidget);
    for (final key in const <Key>[
      homePuzzle,
      ValueKey<String>('home-schatzsuche'),
      ValueKey<String>('home-markt'),
      ValueKey<String>('home-duell'),
    ]) {
      expect(find.byKey(key), findsOneWidget, reason: 'Karte $key fehlt');
    }
    // Alle Bereiche leben im IndexedStack – die unsichtbaren sind offstage.
    expect(find.byType(PuzzleScreen, skipOffstage: false), findsOneWidget);
    expect(find.byType(StickerbuchScreen, skipOffstage: false), findsOneWidget);
    expect(find.text('Sticker 1 · Teil 0 von 3'), findsNothing);
    expect(find.text('Mein Stickerbuch'), findsNothing);
    // Das Game startet pausiert, ist aber sofort montiert (Teile, Drag).
    final game = gameOf(tester);
    expect(game.paused, isTrue, reason: 'Unsichtbares Game ist pausiert.');
    expect(game.bereit, isTrue, reason: 'Spiel ist nach dem Start montiert.');
    expect(game.pieces, hasLength(9));
  });

  testWidgets('Karte „Puzzeln“ öffnet den Puzzle-Bereich', (tester) async {
    await pumpShell(tester);
    await oeffnePuzzle(tester);

    expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) => widget is GameWidget),
      findsOneWidget,
    );
    expect(find.byType(HomeScreen), findsNothing);
    expect(gameOf(tester).paused, isFalse);
    // Entwurf 02_puzzle: kein Zurück-Knopf im Puzzeln – zurück führt der
    // Reiter „Spielen“ der unteren Navigation.
    expect(find.byKey(zurueck), findsNothing);
    await tester.tap(find.byKey(navSpielen));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(gameOf(tester).paused, isTrue);
  });

  testWidgets('Reiter „Stickerbuch“ wechselt den Bereich, „Spielen“ zurück',
      (tester) async {
    await pumpShell(tester);

    await tester.tap(find.byKey(navBuch));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Mein Stickerbuch'), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
    // Die Flame-Spielfläche ist nur im Puzzle-Bereich sichtbar. (Der
    // Fortschrittstext steht auch im Buch-Header, deshalb prüfen wir hier
    // die Spielfläche selbst.)
    expect(
      find.byWidgetPredicate((widget) => widget is GameWidget),
      findsNothing,
    );

    await tester.tap(find.byKey(navSpielen));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Mein Stickerbuch'), findsNothing);
  });

  testWidgets('Bereichswechsel pausiert das Flame-Game', (tester) async {
    await pumpShell(tester);
    final game = gameOf(tester);
    expect(game.paused, isTrue);

    await oeffnePuzzle(tester);
    expect(game.paused, isFalse, reason: 'Sichtbares Game läuft.');

    await tester.tap(find.byKey(navBuch));
    await tester.pump(const Duration(milliseconds: 400));
    expect(game.paused, isTrue, reason: 'Unsichtbares Game muss pausieren.');

    await tester.tap(find.byKey(navSpielen));
    await tester.pump(const Duration(milliseconds: 400));
    expect(game.paused, isTrue, reason: 'Auf dem Home läuft das Game nicht.');

    await oeffnePuzzle(tester);
    expect(game.paused, isFalse);
  });

  // AP4: Abschluss-Feier bei vollem Stickerbuch (Anforderung 9).
  testWidgets(
    '15. Puzzle → Belohnung → Weiter → Abschluss-Feier → „Nochmal von vorn“',
    (tester) async {
      final controller = ProgressController(
        initialState: const ProgressState(solvedPuzzles: 14),
      );
      addTearDown(controller.dispose);
      await pumpShellWithProgress(tester, controller);
      await oeffnePuzzle(tester);
      final game = gameOf(tester);

      expect(find.byType(CelebrationScreen), findsNothing);

      game.debugCompletePuzzle();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(controller.state.bookComplete, isTrue);
      // Erst Belohnungs-Overlay (5. Sticker, 3/3), noch keine Feier.
      expect(find.text('Alle Sticker gesammelt!'), findsOneWidget);
      expect(find.byType(CelebrationScreen), findsNothing);

      await tester.tap(find.text('Weiter'));
      await tester.pump(const Duration(milliseconds: 400));

      // Vollbild-Feier über allem (10_buch_voll), inklusive Buttons.
      expect(find.byType(CelebrationScreen), findsOneWidget);
      expect(find.text('Buch voll!'), findsOneWidget);
      expect(
        find.text('Du hast alle 5 Sticker gesammelt.'),
        findsOneWidget,
      );

      // Issue #85 AP1: Ein Tipp auf „Nochmal von vorn“ löscht nichts – er
      // öffnet die Erwachsenen-Sperre (Sperren-Dialog mit Rechenaufgabe).
      final vorher = controller.state;
      await tester.tap(find.text('Nochmal von vorn'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(SperreKeys.dialog), findsOneWidget);
      expect(find.text(SperreTexte.titel), findsOneWidget);
      expect(controller.state, vorher,
          reason: 'Ein Tipp allein darf den Fortschritt nicht verändern.');
      expect(find.byType(CelebrationScreen), findsOneWidget,
          reason: 'Die Feier bleibt unverändert stehen.');

      // Erst nach bestandener Sperre läuft der bisherige Ablauf weiter.
      await loeseSperre(tester);

      expect(find.byKey(SperreKeys.dialog), findsNothing);
      expect(find.byType(CelebrationScreen), findsNothing);
      expect(
        controller.state.solvedPuzzles,
        0,
        reason: '„Nochmal von vorn“ leert das Buch (reset).',
      );
      expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
    },
  );

  // Issue #85 AP1, Kriterium 3: Eine falsche Antwort, das Schließen (X) und
  // drei falsche Antworten lassen Sticker, XP, Münzen, Liga, Urkunden und
  // Lernstand unverändert – die Feier bleibt stehen, der Knopf ist wieder
  // frei; nach drei falschen Antworten schließt der Dialog ohne Aktion.
  testWidgets(
    'Sperre vor „Nochmal von vorn“: falsche Antwort, Schließen und drei falsche Antworten ändern den Fortschritt nicht',
    (tester) async {
      final controller = ProgressController(
        initialState: const ProgressState(
          solvedPuzzles: 14,
          xp: 120,
          muenzen: 64,
          duellSiege: 2,
          duellLiga: 2,
          duellUrkunden: 2,
          lernstand: Lernstand(klasse: 3, fenster: <bool>[true, true]),
        ),
      );
      addTearDown(controller.dispose);
      await pumpShellWithProgress(tester, controller);
      await oeffnePuzzle(tester);
      gameOf(tester).debugCompletePuzzle();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      await tester.tap(find.text('Weiter'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CelebrationScreen), findsOneWidget);
      final vorher = controller.state;

      // (a) Falsche Antwort: neue Aufgabe, Fortschritt und Feier unverändert.
      await tester.tap(find.text('Nochmal von vorn'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(SperreKeys.dialog), findsOneWidget);
      await tippeFalscheSperreAntwort(tester);
      expect(find.byKey(SperreKeys.dialog), findsOneWidget,
          reason: 'Nach einer falschen Antwort bleibt die Sperre offen.');
      expect(find.textContaining('noch 2 Versuche'), findsOneWidget);
      expect(controller.state, vorher,
          reason: 'Eine falsche Antwort darf den Fortschritt nicht verändern.');
      expect(find.byType(CelebrationScreen), findsOneWidget);

      // (b) Schließen (X): Dialog weg, nichts geändert, Feier steht weiter.
      await tester.tap(find.byKey(SperreKeys.schliessen));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(SperreKeys.dialog), findsNothing);
      expect(controller.state, vorher,
          reason: 'Schließen darf den Fortschritt nicht verändern.');
      expect(find.byType(CelebrationScreen), findsOneWidget);

      // (c) Erneut öffnen und drei falsche Antworten: Dialog schließt ohne
      // Aktion, der Fortschritt steht weiter.
      await tester.tap(find.text('Nochmal von vorn'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(SperreKeys.dialog), findsOneWidget,
          reason: 'Nach dem Abbruch ist der Knopf erneut frei.');
      await tippeFalscheSperreAntwort(tester);
      await tippeFalscheSperreAntwort(tester);
      expect(find.byKey(SperreKeys.dialog), findsOneWidget);
      expect(find.textContaining('noch 1 Versuch'), findsOneWidget);
      await tippeFalscheSperreAntwort(tester);
      expect(find.byKey(SperreKeys.dialog), findsNothing,
          reason: 'Nach drei falschen Antworten schließt die Sperre ohne Aktion.');
      expect(controller.state, vorher,
          reason: 'Drei falsche Antworten dürfen den Fortschritt nicht verändern.');
      expect(find.byType(CelebrationScreen), findsOneWidget);
    },
  );

  testWidgets('Abschluss-Feier: „Stickerbuch ansehen“ wechselt den Bereich',
      (tester) async {
    final controller = ProgressController(
      initialState: const ProgressState(solvedPuzzles: 14),
    );
    addTearDown(controller.dispose);
    await pumpShellWithProgress(tester, controller);
    await oeffnePuzzle(tester);
    final game = gameOf(tester);

    game.debugCompletePuzzle();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await tester.tap(find.text('Weiter'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CelebrationScreen), findsOneWidget);

    await tester.tap(find.text('Stickerbuch ansehen'));
    await tester.pump(const Duration(milliseconds: 400));

    // Feier zu, Stickerbuch-Bereich aktiv (04_stickerbuch): Zähler 5 / 5,
    // alle 5 Sticker sichtbar, kein Play-Knopf mehr.
    expect(find.byType(CelebrationScreen), findsNothing);
    expect(find.text('Mein Stickerbuch'), findsOneWidget);
    expect(find.text('5 / 5'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Sticker \\d komplett')), findsNWidgets(5));
    expect(find.bySemanticsLabel('Weiter puzzeln'), findsNothing,
        reason: 'Anforderung 9: Stickerbuch bleibt erreichbar.');
  });

  // AP3 zum Auftrag „Puzzle löscht Fortschritt; versteckten Entwickler-Zugang
  // entfernen“: Der frühere 5-s-Haltegriff auf der Buch-Seite ist ersatzlos
  // weg. Halten füllt nichts und zeigt keine Feier – auch unmittelbar vor
  // dem letzten Puzzle; die Feier kommt nur noch vom letzten Puzzle selbst.
  testWidgets(
    'Halten im Stickerbuch (10 s) füllt nichts und zeigt keine Feier – auch '
    'bei 14 gelösten Puzzles; danach löst nur das 15. Puzzle die Feier aus',
    (tester) async {
      final controller = ProgressController(
        initialState: const ProgressState(solvedPuzzles: 14),
      );
      addTearDown(controller.dispose);
      await pumpShellWithProgress(tester, controller);

      // Stickerbuch wie ein Kind öffnen und auf der Buch-Seite halten.
      await tester.tap(find.byKey(navBuch));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(StickerbuchScreen).hitTestable(), findsOneWidget);
      expect(find.text('4 / 5'), findsOneWidget);
      expect(find.byType(CelebrationScreen), findsNothing);
      final vorher = controller.state;

      final halt = await tester.startGesture(
        tester.getCenter(find.byKey(StickerbuchScreen.seiteKey)),
      );
      await tester.pump(const Duration(seconds: 10));
      expect(controller.state, vorher,
          reason: 'Halten darf den Fortschritt nicht verändern');
      expect(find.byType(CelebrationScreen), findsNothing,
          reason: 'Halten zeigt keine „Buch voll“-Feier');
      await halt.up();
      await tester.pump(const Duration(milliseconds: 400));
      expect(controller.state, vorher);
      expect(find.text('4 / 5'), findsOneWidget);
      expect(find.byType(CelebrationScreen), findsNothing);
      expect(tester.takeException(), isNull);

      // Der reguläre Weg führt weiter zur Feier: 15. Puzzle → Belohnung →
      // „Weiter“.
      await tester.tap(find.byKey(navSpielen));
      await tester.pump(const Duration(milliseconds: 400));
      await oeffnePuzzle(tester);
      gameOf(tester).debugCompletePuzzle();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(controller.state.bookComplete, isTrue);
      expect(find.byType(CelebrationScreen), findsNothing);
      await tester.tap(find.text('Weiter'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CelebrationScreen), findsOneWidget);
      expect(find.text('Buch voll!'), findsOneWidget);
    },
  );

  testWidgets('Play-Pfeil im Stickerbuch springt zum Puzzeln', (tester) async {
    await pumpShell(tester);

    await tester.tap(find.byKey(navBuch));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.bySemanticsLabel('Weiter puzzeln'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.byWidgetPredicate((widget) => widget is GameWidget),
      findsOneWidget,
      reason: 'Zurück im Puzzle-Bereich.',
    );
    expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
  });
}
