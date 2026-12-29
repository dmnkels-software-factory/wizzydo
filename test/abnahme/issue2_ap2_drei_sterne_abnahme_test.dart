import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/round_end/round_end_view_data.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';

import '../golden/golden_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP2 (Issue #2 „Schatzsuche: verstecktes Zeitlimit, langsame Kinder
/// sehen ‚Fast!' und verlieren Sterne“): Trotz Nachdenken alle drei Sterne
/// holen.
///
/// Akzeptanzkriterien der Spezifikation (AP2, Prüfart test):
///
/// - AK6: „Eine Runde, in der das Kind beliebig lange nachdenkt und nur richtig
///   antwortet, endet mit 3 von 3 Sternen.“
/// - AK7: „Falsche Antworten zählen weiter als Versuch und zeigen weiterhin den
///   Fehlerhinweis.“
///
/// (AK8 – README und Golden-Sichtung – ist manuell.)
///
/// Gespielt wird wie ein Kind es erlebt: die echte App-Wurzel aus `main.dart`
/// (Home, Karte „Schatzsuche“), jede gepumpte Sekunde ist eine erlebte
/// Spielsekunde. Das Kind liest den Zauberspruch vom Band, rechnet selbst, liest
/// die Zahlen auf den Kristallen und tippt den Kristall an. „Beliebig lange
/// nachdenken“ heißt hier: an **jeder** Truhe laufen zwei volle Zeitfenster ab,
/// ohne dass das Kind tippt (die AP1-Abnahme prüfte das nur an der ersten
/// Truhe) – erst dann tippt es. Nach jeder Sekunde steht weiter die
/// „Zauberspruch“-Badge in der Badge-Zeile, nie „Fast! Probier es nochmal.“.
///
/// AK7 dreht den Ablauf um: Erst läuft ein Zeitfenster ab (kein Hinweis),
/// **dann** tippt das Kind falsch – der Hinweis steht und zählt als Versuch;
/// er bleibt über einen weiteren Zeitablauf stehen, bis die richtige Antwort
/// kommt. Am Ende zeigt das Rundenende zwei volle und einen leeren Stern.
///
/// `versuche`, `restZeit` und `ergebnis` liest der Test an der laufenden Runde
/// hinter dem Spiel-Screen (dieselbe Stelle, über die die Abnahme beim Lenken
/// erfährt, welcher Kristall richtig ist); die Sichtbarkeit des Hinweises, des
/// Lob-Bands und der Sterne prüft er am Bildschirm. Mit dem alten Verhalten
/// (`_versuche++` im Zweig `_restZeit <= 0`) scheitern beide Tests schon in der
/// ersten Nachdenk-Sekunde nach Ablauf des Fensters („kein Versuch“).
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern auf
/// den Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium); im
  /// Rundenende lässt das Konfetti vorher vollständig einfallen.
  Future<void> foto(
    WidgetTester tester,
    String name, {
    bool rundenEnde = false,
  }) async {
    if (rundenEnde) {
      await rundenEndeZurRuhe(tester);
    } else {
      await ladeBilder(tester);
    }
    await bildschirmfoto(tester, name);
  }

  /// Die gefüllten bzw. leeren Sterne im Rundenende (Stern-Grafik).
  Finder sternBild(String asset) => find.descendant(
    of: find.byType(RundenEndeScreen),
    matching: bildMitAsset(asset),
  );

  /// Der Hinweis-Badge „Fast! Probier es nochmal.“ in der Badge-Zeile.
  Finder hinweisBadge() => imSchatz(find.byKey(SchatzKeys.hinweis));

  /// Die „Zauberspruch“-Badge in der Badge-Zeile – der Normalzustand.
  Finder zauberspruchBadge() => imSchatz(find.text(SchatzTexte.zauberspruch));

  /// Die Zahlen auf den drei Antwort-Kristallen – vom Bildschirm gelesen.
  List<int> kristallZahlen(WidgetTester tester) => <int>[
    for (var i = 0; i < 3; i++)
      int.parse(
        tester
            .widget<Text>(
              find.descendant(
                of: kristallTouch(i),
                matching: find.byType(Text),
              ),
            )
            .data!,
      ),
  ];

  /// Die Aufgabe vom Band lesen, selbst ausrechnen und den Kristall mit dem
  /// Ergebnis suchen – wie ein Kind.
  int richtigerKristall(WidgetTester tester, String wo) {
    final spruch = zauberspruchVon(tester);
    final ergebnis = rechneSchatz(tester);
    final zahlen = kristallZahlen(tester);
    final index = zahlen.indexOf(ergebnis);
    expect(
      index,
      greaterThanOrEqualTo(0),
      reason:
          '$wo: Das Ergebnis $ergebnis von „$spruch“ steht auf einem '
          'Kristall (gelesen: $zahlen)',
    );
    return index;
  }

  /// Tippt den Kristall [index] an; nach einer falschen Antwort läuft das
  /// Fehler-Wackeln (480 ms) aus – der Hinweis bleibt stehen.
  Future<void> tippeKristall(WidgetTester tester, int index) async {
    expect(
      kristallTouch(index).hitTestable(),
      findsOneWidget,
      reason: 'Antwort-Kristall $index ist greifbar.',
    );
    await tester.tap(kristallTouch(index));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Das Kind denkt nach: Zeit vergeht Sekunde für Sekunde, ohne Tipp, bis das
  /// Zeitfenster der aktuellen Truhe [neustarts] Mal abgelaufen und neu
  /// gestartet ist – am Sprung der Restzeit auf das volle Fenster erkannt; am
  /// Bildschirm springt dabei das Glühen der Truhe auf voll. Nach jeder Sekunde
  /// gilt: dieselbe Aufgabe auf dem Band, Phase `frage`, kein Versuch dazu;
  /// und mit [erwarteKeinenHinweis] (Standard) steht kein Hinweis in der
  /// Badge-Zeile, sondern weiter „Zauberspruch“.
  Future<void> denkeNach(
    WidgetTester tester,
    SchatzRunde runde, {
    required int neustarts,
    bool erwarteKeinenHinweis = true,
  }) async {
    var gesehen = 0;
    var restVorher = runde.restZeit;
    final versuche = runde.versuche;
    final aufgabe = zauberspruchVon(tester);
    final fenster = runde.fenster;
    final hoechstens = (neustarts + 1) * fenster.ceil() + 10;
    for (var sekunde = 1; gesehen < neustarts; sekunde++) {
      if (sekunde > hoechstens) {
        fail(
          'Das Zeitfenster der Truhe ${runde.station + 1} ist nach $sekunde s '
          'nur $gesehen statt $neustarts Mal neu gestartet '
          '(Fenster ${fenster.toStringAsFixed(1)} s).',
        );
      }
      await tester.pump(const Duration(seconds: 1));
      final rest = runde.restZeit;
      if (rest > restVorher) {
        gesehen++;
        expect(
          rest,
          closeTo(fenster, 0.001),
          reason:
              'Sekunde $sekunde: Das Zeitfenster ist neu gestartet – '
              'volle Restzeit',
        );
        expect(
          schatzGluehen(tester),
          greaterThanOrEqualTo(0.999),
          reason: 'Sekunde $sekunde: Beim Neustart glüht die Truhe auf voll',
        );
      }
      restVorher = rest;
      expect(
        runde.phase,
        SchatzRundenPhase.frage,
        reason: 'Sekunde $sekunde: Nachdenken beendet die Frage nicht',
      );
      expect(
        zauberspruchVon(tester),
        aufgabe,
        reason: 'Sekunde $sekunde: Dieselbe Aufgabe bleibt auf dem Band',
      );
      expect(
        runde.versuche,
        versuche,
        reason: 'Sekunde $sekunde ohne Tipp: kein Versuch (Issue #2)',
      );
      if (erwarteKeinenHinweis) {
        expect(
          hinweisBadge(),
          findsNothing,
          reason: 'Sekunde $sekunde ohne Tipp: kein Hinweis in der Badge-Zeile',
        );
        expect(
          find.text(SchatzTexte.hinweis),
          findsNothing,
          reason:
              'Sekunde $sekunde ohne Tipp: kein „${SchatzTexte.hinweis}“ '
              'irgendwo',
        );
        expect(
          zauberspruchBadge(),
          findsOneWidget,
          reason:
              'Sekunde $sekunde: Die Badge-Zeile zeigt weiter '
              '„${SchatzTexte.zauberspruch}“',
        );
      }
    }
  }

  /// Der Lob-Lauf zur nächsten Truhe ([SchatzRunde.wechselDauer]), Sekunde für
  /// Sekunde erlebt; nach der letzten Truhe führt er ins Rundenende.
  Future<void> laufeWeiter(WidgetTester tester, SchatzRunde runde) async {
    for (
      var s = 0;
      s <= SchatzRunde.wechselDauer + 1 &&
          runde.phase == SchatzRundenPhase.wechsel;
      s++
    ) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(
      runde.phase,
      isNot(SchatzRundenPhase.wechsel),
      reason: 'Der Lauf zur nächsten Truhe ist vorbei',
    );
  }

  /// Öffnet die Schatzsuche über die Home-Karte und wartet, bis der Spiel-Loop
  /// läuft: Die erste Truhe glüht und die Rundenzeit vergeht.
  Future<SchatzRunde> starteRunde(WidgetTester tester, Size groesse) async {
    final controller = ProgressController();
    addTearDown(controller.dispose);
    await starteAppMitStand(tester, groesse, controller);
    await oeffneSchatzsuche(tester);
    final runde = schatzRundeVon(tester);
    for (
      var i = 0;
      i < 30 && (schatzGluehen(tester) == 0 || runde.dauerSekunden == 0);
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      schatzGluehen(tester),
      greaterThan(0),
      reason: 'Die erste Truhe glüht – ihr Zeitfenster läuft',
    );
    expect(runde.dauerSekunden, greaterThan(0), reason: 'Der Spiel-Loop läuft');
    expect(runde.versuche, 0, reason: 'Zu Beginn steht kein Versuch');
    expect(
      hinweisBadge(),
      findsNothing,
      reason: 'Zu Beginn steht kein Hinweis',
    );
    expect(zauberspruchBadge(), findsOneWidget);
    return runde;
  }

  for (final (groesse, geraet) in const <(Size, String)>[
    (grossGeraet, '800x1280'),
    (kleinGeraet, '600x960'),
  ]) {
    testWidgets('AP2 ($geraet dp): Das Kind denkt an jeder Truhe länger als zwei '
        'Zeitfenster – nirgends ein Hinweis, kein Versuch – und tippt dann '
        'richtig → „Runde geschafft!“ mit 3 vollen Sternen → „Fertig“ → Home '
        'zeigt die Belohnung', (tester) async {
      final runde = await starteRunde(tester, groesse);
      final truhen = runde.truhenZahl;
      final planDauer = SchatzRunde.rundenDauerSekunden(runde.klasse);
      final dauerVorher = runde.dauerSekunden;

      for (var i = 0; i < truhen; i++) {
        expect(
          runde.phase,
          SchatzRundenPhase.frage,
          reason: 'Truhe ${i + 1} ist gestellt',
        );
        expect(runde.station, i);
        final richtig = richtigerKristall(tester, 'Truhe ${i + 1}');

        // Nachdenken: zwei volle Zeitfenster laufen ab, ohne dass das Kind
        // tippt – jede Sekunde ohne Hinweis, ohne Versuch.
        await denkeNach(tester, runde, neustarts: 2);
        expect(
          runde.geoeffneteTruhen,
          i,
          reason: 'Truhe ${i + 1}: Nachdenken öffnet keine Truhe',
        );
        expect(
          runde.versuche,
          i,
          reason: 'Truhe ${i + 1}: Nachdenken kostet keinen Versuch',
        );
        expect(
          hinweisBadge(),
          findsNothing,
          reason: 'Truhe ${i + 1}: Nach dem Nachdenken steht kein Hinweis',
        );

        // Jetzt tippt das Kind richtig – über den Kristall.
        await tippeKristall(tester, richtig);
        expect(runde.geoeffneteTruhen, i + 1, reason: 'Truhe ${i + 1} öffnet');
        expect(
          runde.versuche,
          i + 1,
          reason: 'Truhe ${i + 1}: Nur die richtige Antwort zählt',
        );
        expect(
          imSchatz(find.byKey(SchatzKeys.lob)),
          findsOneWidget,
          reason: 'Truhe ${i + 1}: Das Lob-Band steht',
        );
        expect(find.text(SchatzTexte.lob), findsOneWidget);
        expect(
          hinweisBadge(),
          findsNothing,
          reason: 'Truhe ${i + 1}: Auch nach dem Erfolg kein Hinweis',
        );
        await laufeWeiter(tester, runde);
      }
      expect(runde.phase, SchatzRundenPhase.abgeschlossen);
      await tester.pump(const Duration(milliseconds: 200));

      // Das Rundenende: 3 von 3 Sternen – die Nachdenkzeit hat keinen
      // Versuch gekostet.
      expect(
        schatzRundenEnde().hitTestable(),
        findsOneWidget,
        reason: 'Rundenende nach der letzten Truhe',
      );
      expect(find.text('Runde geschafft!'), findsOneWidget);
      expect(
        sternBild(BilderbuchAssets.stern),
        findsNWidgets(3),
        reason: 'AK6: 3 von 3 Sternen im Rundenende',
      );
      expect(
        sternBild(BilderbuchAssets.sternLeer),
        findsNothing,
        reason: 'AK6: Kein leerer Stern im Rundenende',
      );
      expect(find.text('+${truhen + 2} XP'), findsOneWidget);
      expect(
        find.text(RundenEndeTexte.neuerSticker),
        findsOneWidget,
        reason: 'Die Belohnung der Runde: ein neuer Sticker',
      );
      expect(
        hinweisBadge(),
        findsNothing,
        reason: 'Im Rundenende steht kein Hinweis',
      );
      expect(find.text(SchatzTexte.hinweis), findsNothing);
      final ergebnis = runde.ergebnis!;
      expect(ergebnis.geoeffneteTruhen, truhen);
      expect(
        ergebnis.versuche,
        truhen,
        reason:
            'Nur die richtigen Tipps zählen – je Truhe zwei abgelaufene '
            'Zeitfenster nicht',
      );
      expect(ergebnis.sterne, 3, reason: 'AK6: 3 von 3 Sternen');
      expect(ergebnis.xp, truhen + 2, reason: '1 je Truhe + 2 Bonus');
      expect(
        ergebnis.dauerSekunden - dauerVorher,
        greaterThan(planDauer),
        reason:
            'Die Runde dauerte länger als der Plan (${planDauer.toStringAsFixed(0)} s) '
            '– das Kind hat an jeder Truhe nachgedacht',
      );
      await foto(
        tester,
        'issue2-ap2-01-rundenende-drei-sterne-nach-nachdenken-$geraet',
        rundenEnde: true,
      );

      // „Fertig“ → Home: Die Belohnung ist dort angekommen (Stern-Pille,
      // Zähler der Karte „Schatzsuche“).
      await schatzFertig(tester);
      erwarteKopfleiste(tester, wo: 'Home nach der Runde', sterne: truhen + 2);
      erwarteHomeKarten(
        tester,
        wo: 'Home nach der Runde',
        puzzle: 0,
        schaetze: 1,
        markt: 0,
        urkunden: 0,
      );
      expect(tester.takeException(), isNull);
    }, timeout: const Timeout(Duration(minutes: 8)));

    testWidgets(
      'AP2 ($geraet dp): Erst läuft ein Zeitfenster ab (kein Hinweis), dann '
      'tippt das Kind falsch → „Fast! Probier es nochmal.“ steht und zählt als '
      'Versuch, bleibt über weiteren Zeitablauf; richtig tippen beendet den '
      'Hinweis → am Ende 2 von 3 Sternen → „Fertig“ → Home',
      (tester) async {
        final runde = await starteRunde(tester, groesse);
        final truhen = runde.truhenZahl;
        final spruch = zauberspruchVon(tester);
        final ergebnis = rechneSchatz(tester);

        // Erst nachdenken: Ein Zeitfenster läuft ab – kein Hinweis, kein
        // Versuch; dieselbe Aufgabe, dieselbe Kristalle.
        await denkeNach(tester, runde, neustarts: 1);
        expect(runde.versuche, 0);
        expect(hinweisBadge(), findsNothing);
        final zahlen = kristallZahlen(tester);
        final richtig = zahlen.indexOf(ergebnis);
        final falsch = zahlen.indexWhere((z) => z != ergebnis);
        expect(
          richtig,
          greaterThanOrEqualTo(0),
          reason: 'Kristall mit dem Ergebnis $ergebnis',
        );
        expect(
          falsch,
          greaterThanOrEqualTo(0),
          reason: 'Ein falscher Kristall',
        );

        // Dann tippt das Kind falsch: Der Versuch zählt, der Hinweis steht.
        await tippeKristall(tester, falsch);
        expect(
          hinweisBadge().hitTestable(),
          findsOneWidget,
          reason:
              'AK7: Nach der falschen Antwort steht der Hinweis in der '
              'Badge-Zeile',
        );
        expect(find.text(SchatzTexte.hinweis), findsOneWidget);
        expect(
          zauberspruchBadge(),
          findsNothing,
          reason: 'Der Hinweis ersetzt die Badge „Zauberspruch“',
        );
        expect(
          runde.versuche,
          1,
          reason: 'AK7: Die falsche Antwort zählt als Versuch',
        );
        expect(runde.geoeffneteTruhen, 0, reason: 'Die Truhe bleibt zu');
        expect(runde.phase, SchatzRundenPhase.frage);
        expect(
          zauberspruchVon(tester),
          spruch,
          reason: 'Dieselbe Aufgabe bleibt gestellt',
        );
        expect(
          kristallTouch(richtig).hitTestable(),
          findsOneWidget,
          reason: 'Die Kristalle bleiben bedienbar',
        );
        await foto(
          tester,
          'issue2-ap2-02-falsche-antwort-hinweis-nach-zeitablauf-$geraet',
        );

        // Weiter nachdenken: Der Hinweis bleibt bis zum Erfolg; das Zeitfenster
        // zählt nicht erneut.
        await denkeNach(
          tester,
          runde,
          neustarts: 1,
          erwarteKeinenHinweis: false,
        );
        expect(
          runde.versuche,
          1,
          reason: 'Zeitablauf nach dem Fehler zählt nicht erneut',
        );
        expect(
          hinweisBadge(),
          findsOneWidget,
          reason: 'AK7: Der Hinweis bleibt, bis die Aufgabe gelöst ist',
        );
        expect(find.text(SchatzTexte.hinweis), findsOneWidget);

        // Richtig: Die Truhe öffnet, der Hinweis verschwindet, das Lob steht.
        await tippeKristall(tester, richtig);
        expect(runde.geoeffneteTruhen, 1);
        expect(runde.versuche, 2);
        expect(
          hinweisBadge(),
          findsNothing,
          reason: 'Der Erfolg beendet den Hinweis',
        );
        expect(find.text(SchatzTexte.lob), findsOneWidget);
        await laufeWeiter(tester, runde);

        // Die übrigen Truhen löst das Kind nach weiterem Nachdenken richtig.
        for (var i = 1; i < truhen; i++) {
          expect(runde.phase, SchatzRundenPhase.frage);
          expect(
            zauberspruchBadge(),
            findsOneWidget,
            reason:
                'Truhe ${i + 1}: Die Badge-Zeile zeigt „Zauberspruch“, '
                'keinen Hinweis',
          );
          await denkeNach(tester, runde, neustarts: 1);
          final naechster = richtigerKristall(tester, 'Truhe ${i + 1}');
          await tippeKristall(tester, naechster);
          expect(
            runde.geoeffneteTruhen,
            i + 1,
            reason: 'Truhe ${i + 1} öffnet',
          );
          expect(hinweisBadge(), findsNothing);
          await laufeWeiter(tester, runde);
        }
        expect(runde.phase, SchatzRundenPhase.abgeschlossen);
        await tester.pump(const Duration(milliseconds: 200));

        // Das Rundenende: Die falsche Antwort zählt weiter – zwei volle Sterne
        // und ein leerer; XP unverändert.
        expect(find.text('Runde geschafft!'), findsOneWidget);
        expect(
          sternBild(BilderbuchAssets.stern),
          findsNWidgets(2),
          reason: 'AK7: Zwei volle Sterne',
        );
        expect(
          sternBild(BilderbuchAssets.sternLeer),
          findsOneWidget,
          reason:
              'AK7: Der dritte Stern ist leer – falsche Antworten zählen '
              'weiter',
        );
        expect(
          find.text('+${truhen + 2} XP'),
          findsOneWidget,
          reason: 'XP bleiben 1 je Truhe + 2 Bonus, kein Abzug',
        );
        expect(
          hinweisBadge(),
          findsNothing,
          reason: 'Im Rundenende steht kein Hinweis',
        );
        expect(find.text(SchatzTexte.hinweis), findsNothing);
        final rundenErgebnis = runde.ergebnis!;
        expect(rundenErgebnis.geoeffneteTruhen, truhen);
        expect(
          rundenErgebnis.versuche,
          truhen + 1,
          reason:
              'AK7: Die falsche Antwort zählt weiter – die abgelaufenen '
              'Zeitfenster nicht',
        );
        expect(
          rundenErgebnis.sterne,
          2,
          reason:
              '$truhen/${truhen + 1} ≈ ${(truhen / (truhen + 1) * 100).round()} % → 2 Sterne',
        );
        expect(rundenErgebnis.xp, truhen + 2);
        await foto(
          tester,
          'issue2-ap2-03-rundenende-zwei-sterne-nach-fehler-$geraet',
          rundenEnde: true,
        );

        await schatzFertig(tester);
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 8)),
    );
  }
}
