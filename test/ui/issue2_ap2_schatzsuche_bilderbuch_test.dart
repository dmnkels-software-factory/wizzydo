import 'dart:io';

import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/games/schatzsuche/screen.dart';
import 'package:lernolino/games/schatzsuche/welt.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';

import '../golden/golden_helfer.dart';

/// Bildschirmfotos zu Issue #2 AP2 („Trotz Nachdenken alle drei Sterne
/// holen“) für die Sichtprüfung durch den Owner (AK8, manuell): die echte
/// App vom Home-Screen aus, in beiden Zielgrößen, mit geladenen Schriften.
///
/// Jeder Test prüft zuerst, was das Bild zeigt (kein Prüfkriterium der
/// Abnahme, aber kein blindes Foto): Das Kind denkt an jeder Truhe länger
/// als zwei Zeitfenster und tippt dann richtig → das Rundenende zeigt drei
/// volle Sterne; tippt es einmal falsch → der Hinweis „Fast! Probier es
/// nochmal.“ steht in der Badge-Zeile, und das Rundenende zeigt zwei volle
/// und einen leeren Stern. Die Fotos liegen in `build/abnahme-bilder/`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  const Key homeSchatzsuche = ValueKey<String>('home-schatzsuche');

  /// Setzt die Zielgröße des Tablets (physisch 2×, wie die Abnahme).
  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> oeffneSchatzsuche(WidgetTester tester) async {
    await tester.pumpWidget(const LernolinoApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(homeSchatzsuche));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SchatzsucheScreen), findsOneWidget);
  }

  /// Die Welt der laufenden Schatzsuche – über das GameWidget gelesen.
  SchatzWelt weltVon(WidgetTester tester) =>
      tester
              .widget<GameWidget>(
                find.descendant(
                  of: find.byType(SchatzsucheScreen),
                  matching: find.byWidgetPredicate((w) => w is GameWidget),
                ),
              )
              .game!
          as SchatzWelt;

  /// Wartet, bis der Spiel-Loop der Welt läuft (die Rundenzeit vergeht).
  Future<SchatzRunde> warteAufSpielLoop(WidgetTester tester) async {
    final runde = weltVon(tester).runde;
    for (var i = 0; i < 30 && runde.dauerSekunden == 0; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(runde.dauerSekunden, greaterThan(0), reason: 'Der Spiel-Loop läuft');
    return runde;
  }

  Finder spielText(String text) => find.descendant(
    of: find.byType(SchatzsucheScreen),
    matching: find.text(text),
  );

  /// Das Kind denkt nach: Sekunde für Sekunde ohne Tipp, bis das Zeitfenster
  /// [neustarts] Mal neu gestartet ist; dabei steht nie ein Hinweis und die
  /// Versuche bleiben, wo sie waren.
  Future<void> denkeNach(
    WidgetTester tester,
    SchatzRunde runde,
    int neustarts,
  ) async {
    var gesehen = 0;
    var restVorher = runde.restZeit;
    final versuche = runde.versuche;
    final hoechstens = (neustarts + 1) * runde.fenster.ceil() + 10;
    for (var sekunde = 1; gesehen < neustarts; sekunde++) {
      if (sekunde > hoechstens) fail('Zeitfenster nicht abgelaufen');
      await tester.pump(const Duration(seconds: 1));
      if (runde.restZeit > restVorher) gesehen++;
      restVorher = runde.restZeit;
      expect(runde.phase, SchatzRundenPhase.frage);
      expect(
        runde.versuche,
        versuche,
        reason: 'Sekunde $sekunde: kein Versuch',
      );
      expect(
        find.byKey(SchatzKeys.hinweis),
        findsNothing,
        reason: 'Sekunde $sekunde ohne Tipp: kein Hinweis',
      );
    }
  }

  /// Das Kind tippt den Kristall mit der Zahl [zahl].
  Future<void> tippe(WidgetTester tester, int zahl) async {
    await tester.tap(spielText('$zahl').hitTestable());
    await tester.pump(const Duration(milliseconds: 120));
  }

  /// Lob-Lauf zur nächsten Truhe (oder ins Rundenende), Sekunde für Sekunde.
  Future<void> laufeWeiter(WidgetTester tester) async {
    for (var s = 0; s <= SchatzRunde.wechselDauer; s++) {
      await tester.pump(const Duration(seconds: 1));
    }
  }

  Finder sternBild(String asset) => find.descendant(
    of: find.byType(RundenEndeScreen),
    matching: bildMitAsset(asset),
  );

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> bildschirmfoto(WidgetTester tester, String name) async {
    Directory('build/abnahme-bilder').createSync(recursive: true);
    final vorher = autoUpdateGoldenFiles;
    autoUpdateGoldenFiles = true;
    try {
      await expectLater(
        find.byType(LernolinoApp),
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } finally {
      autoUpdateGoldenFiles = vorher;
    }
  }

  for (final (name, groesse) in const <(String, Size)>[
    ('800x1280', Size(800, 1280)),
    ('600x960', Size(600, 960)),
  ]) {
    testWidgets(
      'Bild AP2-01 ($name dp): An jeder Truhe zwei Zeitfenster abgelaufen, '
      'dann richtig getippt → Rundenende mit drei vollen Sternen',
      (tester) async {
        stelleGroesseEin(tester, groesse);
        await oeffneSchatzsuche(tester);
        final runde = await warteAufSpielLoop(tester);

        for (var i = 0; i < runde.truhenZahl; i++) {
          await denkeNach(tester, runde, 2);
          expect(runde.versuche, i, reason: 'Truhe $i: Nachdenken zählt nicht');
          expect(runde.geoeffneteTruhen, i);
          await tippe(tester, runde.aufgabe!.antwort);
          expect(runde.geoeffneteTruhen, i + 1, reason: 'Truhe $i öffnet');
          await laufeWeiter(tester);
        }
        expect(runde.phase, SchatzRundenPhase.abgeschlossen);
        await rundenEndeZurRuhe(tester);

        expect(find.text('Runde geschafft!'), findsOneWidget);
        expect(runde.ergebnis!.sterne, 3);
        expect(runde.ergebnis!.versuche, runde.truhenZahl);
        expect(sternBild(BilderbuchAssets.stern), findsNWidgets(3));
        expect(sternBild(BilderbuchAssets.sternLeer), findsNothing);
        expect(find.byKey(SchatzKeys.hinweis), findsNothing);
        expect(tester.takeException(), isNull);
        await bildschirmfoto(
          tester,
          'issue2-ap2-01-rundenende-drei-sterne-nach-nachdenken-$name',
        );
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );

    testWidgets(
      'Bild AP2-02/03 ($name dp): Nach dem Zeitablauf falsch getippt → '
      'Hinweis „Fast! Probier es nochmal.“; am Ende zwei Sterne',
      (tester) async {
        stelleGroesseEin(tester, groesse);
        await oeffneSchatzsuche(tester);
        final runde = await warteAufSpielLoop(tester);
        final frage = runde.aufgabe!;
        final falsch = frage.optionen.firstWhere((o) => o != frage.antwort);

        // Nachdenken: kein Hinweis. Dann der falsche Tipp: der Hinweis steht.
        await denkeNach(tester, runde, 2);
        expect(find.byKey(SchatzKeys.hinweis), findsNothing);
        await tippe(tester, falsch);
        // Das Fehler-Wackeln (480 ms) läuft aus, der Hinweis bleibt.
        await tester.pump(const Duration(milliseconds: 500));
        expect(runde.versuche, 1, reason: 'Die falsche Antwort zählt');
        expect(find.text(SchatzTexte.hinweis), findsOneWidget);
        expect(runde.geoeffneteTruhen, 0);
        await dekodiereBilder(tester);
        await bildschirmfoto(
          tester,
          'issue2-ap2-02-falsche-antwort-hinweis-nach-zeitablauf-$name',
        );

        // Der richtige Tipp öffnet die Truhe, der Hinweis verschwindet.
        await tippe(tester, frage.antwort);
        expect(runde.geoeffneteTruhen, 1);
        expect(find.byKey(SchatzKeys.hinweis), findsNothing);
        await laufeWeiter(tester);
        for (var i = 1; i < runde.truhenZahl; i++) {
          await denkeNach(tester, runde, 1);
          await tippe(tester, runde.aufgabe!.antwort);
          expect(runde.geoeffneteTruhen, i + 1);
          await laufeWeiter(tester);
        }
        expect(runde.phase, SchatzRundenPhase.abgeschlossen);
        await rundenEndeZurRuhe(tester);

        expect(find.text('Runde geschafft!'), findsOneWidget);
        expect(runde.ergebnis!.sterne, 2, reason: '6/7 ≈ 86 % → 2 Sterne');
        expect(runde.ergebnis!.versuche, runde.truhenZahl + 1);
        expect(sternBild(BilderbuchAssets.stern), findsNWidgets(2));
        expect(sternBild(BilderbuchAssets.sternLeer), findsOneWidget);
        expect(find.byKey(SchatzKeys.hinweis), findsNothing);
        expect(tester.takeException(), isNull);
        await bildschirmfoto(
          tester,
          'issue2-ap2-03-rundenende-zwei-sterne-nach-fehler-$name',
        );
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}
