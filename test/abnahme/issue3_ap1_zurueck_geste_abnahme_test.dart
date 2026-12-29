import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/main.dart';
import 'package:lernolino/stickerbuch/stickerbuch_screen.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP1 zu Issue #3 „Puzzle: Zurück-Geste beendet die App“.
///
/// Akzeptanzkriterien der Spezifikation (Prüfart test):
/// - A1: „Im Puzzle führt die Android-Zurück-Geste zur Startseite: die
///   Startseite ist sichtbar, das Puzzle nicht mehr.“
/// - A2: „Im Stickerbuch führt die Android-Zurück-Geste zur Startseite.“
/// - A3: „Auf der Startseite bleibt die Startseite sichtbar; die Zurück-Geste
///   wechselt nicht in Puzzle oder Stickerbuch.“
///
/// Gespielt wie ein Kind es erlebt: App öffnen (echte Wurzel `LernolinoApp`
/// aus `main.dart`), auf dem Home-Screen die Karte „Puzzeln“ antippen bzw.
/// über die untere Navigation den Reiter „Stickerbuch“ wählen – und dann die
/// Android-Zurück-Geste auslösen. Die Geste simuliert der Widget-Test über
/// `tester.binding.handlePopRoute()`: Genau dieser Pfad läuft auf dem Gerät,
/// wenn das System der App „Zurück“ meldet; kein Observer, der ihn behandelt,
/// bedeutet `SystemNavigator.pop()` – die App wird geschlossen.
///
/// Geprüft wird nur am Sichtbaren: der Home-Screen mit seiner Begrüßung und
/// seinen vier Karten (antippbar), die Spielfläche und die Fortschritts-Karte
/// des Puzzles, die Buch-Seite mit dem Sticker-Raster – und ob die App das
/// System gebeten hat, sie zu schließen. Interne Zustände der Shell werden
/// nicht gelesen. Die Schriften Fredoka und Nunito werden geladen, damit die
/// Bildschirmfotos lesbar sind (nur für das große Zielgerät, höchstens 8 je
/// Paket).
/// Text der Fortschritts-Karte des Puzzles bei leerem Spielstand
/// (Entwurf 02_puzzle: „Sticker N · Teil T von 3“).
const puzzleFortschritt = 'Sticker 1 · Teil 0 von 3';

/// Zählt, wie oft die App das System bittet, sie zu schließen
/// (`SystemNavigator.pop`) – auf dem Gerät ist das „Zurück beendet die
/// App“. Im Widget-Test bleibt der Baum danach stehen; der Zähler macht
/// das gewünschte Schließen trotzdem sichtbar.
class VerlassenZaehler {
  int anfragen = 0;

  Future<Object?>? handler(MethodCall call) async {
    if (call.method == 'SystemNavigator.pop') anfragen++;
    return null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Der Home-Screen 01_home ist sichtbar: Begrüßung, vier Karten, und die
  /// Karte „Puzzeln“ lässt sich antippen.
  void erwarteStartseite(String wo) {
    expect(
      find.byType(HomeScreen),
      findsOneWidget,
      reason: '$wo: Der Home-Screen (01_home) muss sichtbar sein.',
    );
    expect(
      find.text(HomeTexte.begruessung),
      findsOneWidget,
      reason:
          '$wo: Die Begrüßung „${HomeTexte.begruessung}“ des '
          'Home-Screens muss sichtbar sein.',
    );
    for (final key in const <Key>[
      homePuzzle,
      homeSchatzsuche,
      homeMarkt,
      homeDuell,
    ]) {
      expect(
        find.byKey(key).hitTestable(),
        findsOneWidget,
        reason:
            '$wo: Die Karte $key des Home-Screens muss sichtbar und '
            'antippbar sein.',
      );
    }
  }

  /// Das Puzzle (02_puzzle) ist sichtbar: Spielfläche und Fortschritts-Karte.
  void erwartePuzzle(String wo) {
    expect(
      spielFlaeche(),
      findsOneWidget,
      reason: '$wo: Die Spielfläche des Puzzles muss sichtbar sein.',
    );
    expect(
      find.text(puzzleFortschritt),
      findsOneWidget,
      reason: '$wo: Die Fortschritts-Karte des Puzzles muss sichtbar sein.',
    );
  }

  /// Kein Puzzle mehr im Bild: weder Spielfläche noch Fortschritts-Karte.
  void erwarteKeinPuzzle(String wo) {
    expect(
      spielFlaeche(),
      findsNothing,
      reason:
          '$wo: Die Spielfläche des Puzzles darf nicht mehr sichtbar '
          'sein.',
    );
    expect(
      find.text(puzzleFortschritt),
      findsNothing,
      reason:
          '$wo: Die Fortschritts-Karte des Puzzles darf nicht mehr '
          'sichtbar sein.',
    );
  }

  /// Das Stickerbuch (04_stickerbuch) ist sichtbar: Screen, Buch-Seite und
  /// Sticker-Raster.
  void erwarteStickerbuch(String wo) {
    expect(
      find.byType(StickerbuchScreen),
      findsOneWidget,
      reason: '$wo: Das Stickerbuch muss sichtbar sein.',
    );
    expect(
      find.byKey(StickerbuchKeys.seite),
      findsOneWidget,
      reason: '$wo: Die Buch-Seite des Stickerbuchs muss sichtbar sein.',
    );
    expect(
      find.byKey(StickerbuchKeys.raster),
      findsOneWidget,
      reason: '$wo: Das Sticker-Raster des Stickerbuchs muss sichtbar sein.',
    );
  }

  /// Kein Stickerbuch mehr im Bild.
  void erwarteKeinStickerbuch(String wo) {
    expect(
      find.byType(StickerbuchScreen),
      findsNothing,
      reason: '$wo: Das Stickerbuch darf nicht sichtbar sein.',
    );
    expect(
      find.byKey(StickerbuchKeys.raster),
      findsNothing,
      reason: '$wo: Das Sticker-Raster darf nicht sichtbar sein.',
    );
  }

  /// Löst die Android-Zurück-Geste aus und lässt den Bildschirm einschwingen.
  Future<void> zurueckGeste(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium); nur
  /// auf dem großen Zielgerät, damit das Paket bei höchstens 8 Bildern bleibt.
  Future<void> foto(WidgetTester tester, Size groesse, String name) async {
    if (groesse != grossGeraet) return;
    await ladeBilder(tester);
    await bildschirmfoto(tester, name);
  }

  /// Startet die echte App-Wurzel (entspricht `runApp(LernolinoApp())`) in
  /// der Zielgröße [groesse] mit festen Seeds der Spiele; der Home-Screen ist
  /// sichtbar. [verlassen] zählt ab jetzt die Schließen-Anfragen an das
  /// System.
  Future<void> starteApp(
    WidgetTester tester,
    Size groesse,
    VerlassenZaehler verlassen,
  ) async {
    stelleGroesseEin(tester, groesse);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      verlassen.handler,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      LernolinoApp(
        key: UniqueKey(),
        schatzSeed: spielSeed,
        marktSeed: spielSeed,
        duellSeed: spielSeed,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteStartseite('Nach dem Start');
    expect(
      verlassen.anfragen,
      0,
      reason: 'Beim Start darf die App das Schließen nicht anfordern.',
    );
  }

  for (final (String name, Size groesse) in geraete) {
    group(name, () {
      testWidgets(
        'A1: Im Puzzle führt die Android-Zurück-Geste zur Startseite – die '
        'Startseite ist sichtbar, das Puzzle nicht mehr',
        (tester) async {
          final verlassen = VerlassenZaehler();
          await starteApp(tester, groesse, verlassen);
          await foto(tester, groesse, 'issue3-ap1-startseite');

          // Ein Kind tippt auf dem Home-Screen die Karte „Puzzeln“ an.
          await oeffnePuzzle(tester);
          erwartePuzzle('Puzzle offen');
          expect(
            find.byType(HomeScreen),
            findsNothing,
            reason: 'Bei offenem Puzzle ist der Home-Screen verdeckt.',
          );
          await foto(tester, groesse, 'issue3-ap1-puzzle');

          // Das Kind wischt versehentlich die Android-Zurück-Geste.
          await zurueckGeste(tester);

          // Ergebnis: Die Startseite ist da, das Puzzle nicht mehr.
          erwarteStartseite('Nach der Zurück-Geste im Puzzle');
          erwarteKeinPuzzle('Nach der Zurück-Geste im Puzzle');
          erwarteKeinStickerbuch('Nach der Zurück-Geste im Puzzle');
          expect(
            verlassen.anfragen,
            0,
            reason:
                'Die Zurück-Geste im Puzzle darf die App nicht '
                'beenden (SystemNavigator.pop wurde angefragt).',
          );
          expect(
            tester.takeException(),
            isNull,
            reason: 'Kein Fehler beim Wechsel zur Startseite.',
          );
          await foto(tester, groesse, 'issue3-ap1-puzzle-zurueck-startseite');

          // Die App bleibt bedienbar: Das Puzzle lässt sich erneut öffnen.
          await oeffnePuzzle(tester);
          erwartePuzzle('Erneut geöffnetes Puzzle');
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );

      testWidgets(
        'A2: Im Stickerbuch führt die Android-Zurück-Geste zur Startseite',
        (tester) async {
          final verlassen = VerlassenZaehler();
          await starteApp(tester, groesse, verlassen);

          // Wie im Bildschirmfoto des Issues: Das Kind puzzelt eerst und
          // wechselt dann über die untere Navigation zum „Stickerbuch“.
          await oeffnePuzzle(tester);
          erwartePuzzle('Puzzle offen');
          await wechsleReiter(tester, 'Stickerbuch');
          erwarteStickerbuch('Stickerbuch offen');
          erwarteKeinPuzzle('Stickerbuch offen');
          expect(
            find.byType(HomeScreen),
            findsNothing,
            reason: 'Bei offenem Stickerbuch ist der Home-Screen verdeckt.',
          );
          expect(verlassen.anfragen, 0);
          await foto(tester, groesse, 'issue3-ap1-stickerbuch');

          // Das Kind wischt versehentlich die Android-Zurück-Geste.
          await zurueckGeste(tester);

          // Ergebnis: Die Startseite ist da, das Stickerbuch nicht mehr.
          erwarteStartseite('Nach der Zurück-Geste im Stickerbuch');
          erwarteKeinStickerbuch('Nach der Zurück-Geste im Stickerbuch');
          erwarteKeinPuzzle('Nach der Zurück-Geste im Stickerbuch');
          expect(
            verlassen.anfragen,
            0,
            reason:
                'Die Zurück-Geste im Stickerbuch darf die App nicht '
                'beenden (SystemNavigator.pop wurde angefragt).',
          );
          expect(
            tester.takeException(),
            isNull,
            reason: 'Kein Fehler beim Wechsel zur Startseite.',
          );
          await foto(
            tester,
            groesse,
            'issue3-ap1-stickerbuch-zurueck-startseite',
          );

          // Die App bleibt bedienbar: Der Reiter „Stickerbuch“ öffnet das
          // Buch erneut.
          await wechsleReiter(tester, 'Stickerbuch');
          erwarteStickerbuch('Erneut geöffnetes Stickerbuch');
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );

      testWidgets('A3: Auf der Startseite bleibt die Startseite sichtbar; die '
          'Zurück-Geste wechselt nicht in Puzzle oder Stickerbuch', (
        tester,
      ) async {
        final verlassen = VerlassenZaehler();
        await starteApp(tester, groesse, verlassen);

        // Zurück-Geste direkt auf der Startseite.
        await zurueckGeste(tester);

        // Ergebnis: Weiterhin die Startseite – kein Bereichswechsel.
        erwarteStartseite('Nach der Zurück-Geste auf der Startseite');
        erwarteKeinPuzzle('Nach der Zurück-Geste auf der Startseite');
        erwarteKeinStickerbuch('Nach der Zurück-Geste auf der Startseite');
        expect(
          tester.takeException(),
          isNull,
          reason: 'Kein Fehler bei der Zurück-Geste auf der Startseite.',
        );
        await foto(tester, groesse, 'issue3-ap1-startseite-zurueck-geste');

        // Nur hier bittet die App das System, sie zu schließen
        // („Nur auf der Startseite verlässt Zurück die App“).
        expect(
          verlassen.anfragen,
          1,
          reason:
              'Auf der Startseite muss die Zurück-Geste die App '
              'verlassen (genau eine SystemNavigator.pop-Anfrage).',
        );

        // Die App bleibt bedienbar: Puzzle und Stickerbuch lassen sich
        // weiterhin öffnen.
        await oeffnePuzzle(tester);
        erwartePuzzle('Nach der Geste geöffnetes Puzzle');
        await wechsleReiter(tester, 'Stickerbuch');
        erwarteStickerbuch('Danach geöffnetes Stickerbuch');
      }, timeout: const Timeout(Duration(minutes: 5)));
    });
  }
}
