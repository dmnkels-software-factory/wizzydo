import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';

import '../golden/golden_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP1 (Issue #2 „Schatzsuche: verstecktes Zeitlimit, langsame Kinder
/// sehen ‚Fast!' und verlieren Sterne“): Zeitablauf ohne Antwort kostet keinen
/// Versuch.
///
/// Akzeptanzkriterien der Spezifikation (AP1, Prüfart test):
///
/// - AK1: „In Phase `frage` vergeht ohne Antwort die volle Zeit (100 s):
///   `versuche` bleibt 0.“
/// - AK2: „Nach dem Zeitablauf ist kein Fehlerhinweis zu sehen, insbesondere
///   nicht ‚Fast! Probier es nochmal.'.“
/// - AK3: „Nach dem Zeitablauf startet das Zeitfenster neu; das Glühen der
///   Truhe bleibt.“
///
/// Anforderung 6 verlangt von diesem Test beides: „`tick` mit 100 s ohne
/// Antwort lässt `versuche` auf 0; alles richtig ergibt 3 Sterne“ – deshalb
/// löst das Kind nach den 100 Sekunden jede Truhe und zählt die Sterne im
/// Rundenende. Mit dem alten Verhalten scheitert der Test gleich zweimal: Beim
/// ersten Ablauf des Fensters (nach rund 26 s) zählte die Runde einen Versuch
/// und die Badge-Zeile zeigte „Fast! Probier es nochmal.“.
///
/// Gespielt wird wie ein Kind es erlebt: die echte App-Wurzel aus `main.dart`
/// (Home, Karte „Schatzsuche“), dann **100 Sekunden nicht tippen** – jede
/// gepumpte Sekunde ist eine erlebte Spielsekunde – und nach jeder Sekunde auf
/// den Bildschirm sehen: steht ein Hinweis in der Badge-Zeile? Brennt die
/// Truhe weiter (ihr Glühen)? Springt das Glühen beim Ablauf des Fensters auf
/// voll zurück? Danach jede Truhe lösen (Zauberspruch vom Band lesen und selbst
/// ausrechnen, den Kristall mit dem Ergebnis antippen) und im Rundenende die
/// Sterne zählen.
///
/// `versuche` (AK1) und die Restzeit des Fensters (AK3) liest der Test an der
/// laufenden Runde hinter dem Spiel-Screen – dieselbe Stelle, über die die
/// Abnahme schon beim Lenken erfährt, welcher Kristall richtig ist; alles
/// Übrige ist am Bildschirm sichtbar. `versuche` ist dabei kein
/// Zwischenwert: Der Screen leitet daraus den Hinweis her (`versuche` größer
/// als beim letzten Erfolg), das Rundenende die Sterne (Quote geöffnete Truhen
/// / Versuche).
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern
/// auf den Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> foto(WidgetTester tester, String name) async {
    await ladeBilder(tester);
    await bildschirmfoto(tester, name);
  }

  /// Die gefüllten Sterne im Rundenende (Stern-Grafik statt leerem Stern).
  Finder sternBild(String asset) => find.descendant(
    of: find.byType(RundenEndeScreen),
    matching: bildMitAsset(asset),
  );

  for (final (groesse, geraet) in const <(Size, String)>[
    (grossGeraet, '800x1280'),
    (kleinGeraet, '600x960'),
  ]) {
    testWidgets(
      'AP1 ($geraet dp): Das Kind tippt 100 s nicht – kein Hinweis, kein '
      'Versuch, das Zeitfenster startet neu und die Truhe glüht weiter; dann '
      'alles richtig → „Runde geschafft!“ mit 3 Sternen',
      (tester) async {
        final controller = ProgressController();
        addTearDown(controller.dispose);
        await starteAppMitStand(tester, groesse, controller);
        await oeffneSchatzsuche(tester);
        // Die Truhe steht erst, nachdem die Welt geladen hat (onLoad): bis
        // das Glühen sichtbar ist (gleiche Lesart wie `warteBisZeitfensterNeu`).
        for (var i = 0; i < 30 && schatzGluehen(tester) == 0; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }

        final runde = schatzRundeVon(tester);
        final aufgabe = zauberspruchVon(tester);
        final fenster = runde.fenster;
        final dauerVorher = runde.dauerSekunden;
        expect(runde.versuche, 0, reason: 'Zu Beginn steht kein Versuch');
        expect(
          imSchatz(find.byKey(SchatzKeys.hinweis)),
          findsNothing,
          reason: 'Zu Beginn steht kein Hinweis',
        );
        expect(
          schatzGluehen(tester),
          greaterThan(0),
          reason: 'Die erste Truhe glüht – ihr Zeitfenster läuft',
        );

        // Das Kind denkt nach: 100 Sekunden, Sekunde für Sekunde, ohne Tipp.
        var restVorher = runde.restZeit;
        var gluehenVorher = schatzGluehen(tester);
        var gluehenGesunken = false;
        var neustarts = 0;
        var gluehenSpruenge = 0;
        for (var sekunde = 1; sekunde <= 100; sekunde++) {
          await tester.pump(const Duration(seconds: 1));
          // AK2: kein Fehlerhinweis – jede Sekunde.
          expect(
            imSchatz(find.byKey(SchatzKeys.hinweis)),
            findsNothing,
            reason:
                'AK2: Nach $sekunde s ohne Tipp steht kein Hinweis in der '
                'Badge-Zeile',
          );
          expect(
            find.text('Fast! Probier es nochmal.'),
            findsNothing,
            reason:
                'AK2: Nach $sekunde s ohne Tipp ist „Fast! Probier es '
                'nochmal.“ nirgends zu sehen',
          );
          // AK1: kein Versuch – jede Sekunde.
          expect(
            runde.versuche,
            0,
            reason:
                'AK1: Nach $sekunde s ohne Tipp zählt die Runde keinen '
                'Versuch',
          );
          // AK3: Läuft das Fenster ab, startet es neu – die Restzeit springt
          // auf das volle Fenster, das Glühen der Truhe auf voll zurück.
          final rest = runde.restZeit;
          final gluehen = schatzGluehen(tester);
          if (rest > restVorher) {
            neustarts++;
            expect(
              imSchatz(find.text('Zauberspruch')),
              findsOneWidget,
              reason:
                  'AK2: Nach dem Ablauf (Sekunde $sekunde) steht weiter die '
                  '„Zauberspruch“-Badge in der Badge-Zeile – kein Hinweis',
            );
            expect(
              rest,
              closeTo(fenster, 0.001),
              reason:
                  'AK3: Das Zeitfenster ist nach dem Ablauf (Sekunde '
                  '$sekunde) neu gestartet – volle Restzeit',
            );
            expect(
              gluehen,
              greaterThanOrEqualTo(0.999),
              reason:
                  'AK3: Beim Neustart des Fensters glüht die Truhe auf '
                  'voll (Sekunde $sekunde)',
            );
            expect(
              zauberspruchVon(tester),
              aufgabe,
              reason:
                  'Nach dem Ablauf steht dieselbe Aufgabe (Sekunde '
                  '$sekunde)',
            );
            expect(
              runde.phase,
              SchatzRundenPhase.frage,
              reason: 'Die Runde ist weiter in Phase frage',
            );
            expect(
              runde.geoeffneteTruhen,
              0,
              reason: 'Der Ablauf allein öffnet keine Truhe',
            );
          }
          // Innerhalb eines Fensters brennt das Glühen nur ab: ein Anstieg
          // ist der Neustart (gleiche Lesart wie `warteBisZeitfensterNeu`).
          if (gluehen > gluehenVorher &&
              (gluehenGesunken || gluehen >= 0.999)) {
            gluehenSpruenge++;
          }
          if (gluehen < gluehenVorher) gluehenGesunken = true;
          restVorher = rest;
          gluehenVorher = gluehen;
        }

        // Die volle Zeit ist vergangen – im Zeitmaß der Runde.
        expect(
          runde.dauerSekunden - dauerVorher,
          closeTo(100, 0.001),
          reason: 'AK1: In Phase frage sind ohne Antwort 100 s vergangen',
        );
        expect(
          neustarts,
          inInclusiveRange(3, 4),
          reason:
              'AK3: Das ${fenster.toStringAsFixed(0)}-s-Fenster der '
              'ersten Truhe ist in 100 s mehrfach abgelaufen und jeweils neu '
              'gestartet ($neustarts Neustarts)',
        );
        expect(
          gluehenSpruenge,
          neustarts,
          reason:
              'AK3: Jeder Neustart des Fensters ist am Bildschirm zu '
              'sehen – das Glühen der Truhe springt zurück auf voll',
        );
        expect(
          schatzGluehen(tester),
          greaterThan(0),
          reason: 'AK3: Nach dem Zeitablauf glüht die Truhe weiter',
        );
        expect(
          runde.restZeit,
          inInclusiveRange(0, fenster),
          reason: 'AK3: Ein frisches Zeitfenster läuft',
        );
        expect(runde.versuche, 0, reason: 'AK1: versuche bleibt 0');
        expect(runde.geoeffneteTruhen, 0);
        expect(
          zauberspruchVon(tester),
          aufgabe,
          reason: 'Nach 100 s steht immer noch dieselbe Aufgabe',
        );
        expect(
          imSchatz(find.byKey(SchatzKeys.hinweis)),
          findsNothing,
          reason: 'AK2: Nach 100 s ohne Tipp steht kein Hinweis',
        );
        expect(
          find.text('Fast! Probier es nochmal.'),
          findsNothing,
          reason: 'AK2: „Fast! Probier es nochmal.“ ist nirgends zu sehen',
        );
        expect(
          imSchatz(find.text('Zauberspruch')),
          findsOneWidget,
          reason:
              'AK2: Nach 100 s ohne Tipp zeigt die Badge-Zeile weiter den '
              '„Zauberspruch“ – den Normalzustand, keinen Fehlerhinweis',
        );
        expect(
          kristallTouch(0).hitTestable(),
          findsOneWidget,
          reason: 'Die Antwort-Kristalle sind weiter bedienbar',
        );
        await foto(tester, 'issue2-ap1-01-zeitablauf-kein-hinweis-$geraet');

        // Jetzt löst das Kind jede Truhe auf Anhieb – und holt alle Sterne.
        final (_, truhen) = await spieleSchatzrundeBisEnde(tester);
        expect(
          imSchatz(find.byKey(SchatzKeys.hinweis)),
          findsNothing,
          reason: 'AK2: Auch im Rundenende steht kein Hinweis',
        );
        expect(find.text('Fast! Probier es nochmal.'), findsNothing);
        expect(
          sternBild(BilderbuchAssets.stern),
          findsNWidgets(3),
          reason:
              'Alles richtig → Quote 100 % → 3 Sterne: Nachdenken kostet '
              'keine Sterne ($truhen Truhen)',
        );
        expect(
          sternBild(BilderbuchAssets.sternLeer),
          findsNothing,
          reason: 'Kein leerer Stern im Rundenende',
        );
        expect(
          runde.ergebnis?.versuche,
          truhen,
          reason:
              'Nur die $truhen richtigen Antworten zählen als Versuche – '
              'die $neustarts abgelaufenen Zeitfenster nicht',
        );
        expect(runde.ergebnis?.sterne, 3);
        await foto(tester, 'issue2-ap1-02-rundenende-drei-sterne-$geraet');
      },
      timeout: const Timeout(Duration(minutes: 8)),
    );
  }
}
