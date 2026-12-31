import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/rendering.dart' show OffsetLayer;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/schatzsuche/runde.dart' show SchatzRunde;
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/screens/parents/eltern_keys.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart' hide assetVon;
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP5 (Issue 37 „Lernstand fair einstufen und absenken“).
///
/// Akzeptanzkriterien der Spezifikation:
///
/// 11. „Der Lernstand sinkt bei drei aufeinanderfolgenden Fehlern innerhalb
///     eines Spiels um eine Stufe.“
/// 12. „Es gibt eine Einstiegsstufe für Vorschulkinder (Zählen, Plus bis
///     10); Vorschulkinder beginnen dort.“
/// 13. „In der Schatzsuche zählt ein abgelaufenes Zeitfenster nicht als
///     Fehler für den Lernstand.“
///
/// Gespielt wird wie ein Kind es erlebt: die echte App-Wurzel aus `main.dart`
/// (Start auf dem Home, feste Startwerte), Karte „Schatzsuche“, „Mathe-Markt“
/// oder „Rechen-Duell“ antippen, die Aufgabe auf dem Band **lesen und selbst
/// ausrechnen**, die Zahlen auf den Kristallen, Blasen und Preisschildern
/// lesen, daneben bzw. richtig tippen, warten, bis die Fackel (das
/// Zeitfenster) abgebrannt ist, die Runde zu Ende spielen, „Fertig“ – und
/// dann auf dem Home **lesen, was die Stufen-Pille zeigt**: „Stufe N“ oder
/// „Zählen bis 10“. Geprüft wird allein am Sichtbaren; der Test rechnet
/// selbst und zählt selbst (die Äpfel auf dem Stapel zählt er als Bilder).
/// AP5-12d ist der ganze erste Tag eines Vorschulkindes – mit Eltern-Bereich
/// (langes Drücken auf den Lautsprecher), Taskkill und Neustart; die App
/// startet dort genau wie auf dem Gerät (`main()` lädt den Fortschritt vor
/// `runApp` aus der lokalen SQLite-Datei, `LernolinoApp(progressController:
/// …)`), nur der Ablageort ist ein Testverzeichnis.
///
/// Was die Kriterien für den Test heißen (Lesart):
///
/// - **Um eine Stufe:** Aus „Stufe 2“ wird „Stufe 1“, aus „Stufe 3“ wird
///   „Stufe 2“ – nicht mehr als eine Stufe, und nie unter die Einstiegsstufe.
/// - **Aufeinanderfolgend:** Ein richtiger Tipp dazwischen bricht die Folge
///   ab; zwei Fehler, ein Treffer, zwei Fehler senken nichts.
/// - **Innerhalb eines Spiels:** Der Fehlerzähler gilt je Spiel (Anforderung
///   9 der Spezifikation: „Ein Wechsel des Spiels setzt den Fehlerzähler
///   zurück“) – zwei Fehler in der Schatzsuche und einer im Duell senken
///   nichts.
/// - **Abgelaufenes Zeitfenster:** Das Kind tippt nicht, die Fackel brennt
///   ab, dieselbe Aufgabe kommt erneut – seit Issue #2 ohne Hinweis „Fast!
///   Probier es nochmal.“ und ohne Versuch (der Ablauf ist nur am Glühen der
///   Truhe zu sehen, das beim Neustart des Fensters auf voll zurückspringt;
///   eine Runde mit nur richtigen Antworten endet mit 3 Sternen). Zeitfenster
///   senken den Lernstand nie – weder allein (drei in Folge) noch zusammen mit
///   ein oder zwei falschen Tipps.
/// - **Einstiegsstufe:** Unter „Stufe 1“ liegt „Zählen bis 10“: Plus mit
///   Ergebnissen bis 10 (Schatzsuche, Rechen-Duell), im Mathe-Markt Kunden
///   bis 10 € und „Wie viele Äpfel hat der Stapel? Zähl sie!“ – die Anzahl
///   steht nirgends geschrieben, das Kind zählt die Äpfel auf dem Bild.
/// - **Vorschulkinder beginnen dort:** Die App fragt weder Alter noch Klasse
///   ab – die Eltern wählen im Eltern-Bereich (lange drücken auf den
///   Lautsprecher) im Abschnitt „Rechen-Start“ die „Vorschule“: Der Home
///   zeigt „Zählen bis 10“, die Spiele stellen Aufgaben der Einstiegsstufe,
///   und die Wahl überlebt Taskkill und Neustart. Ohne Wahl beginnt ein
///   Kind wie bisher in „Stufe 1“ (Anforderung 10: „Grundschüler starten in
///   der bisherigen Startstufe ihrer Klasse“).
///
/// Zeit ist fake: die Antwortzeit des Drachen, das Zeitfenster der
/// Schatzsuche (Entwurf 05: `max(10 s, 26 s − 2 s · Truhe − 1,5 s ·
/// (Klasse − 1))`), der Lauf zur nächsten Truhe und das kurze Feiern laufen
/// über die Ticker der Spiele und werden allein über `tester.pump(<Dauer>)`
/// angetrieben. Die Schriften Fredoka und Nunito werden geladen, damit Text
/// und Ziffern auf den Bildschirmfotos lesbar sind.
///
/// Seit „Mehrfach-Tipps zählen nicht als Fehler“ (Issue 86, Anforderung 4/5)
/// zählt in der Schatzsuche jede falsche Option pro Aufgabe nur einmal als
/// Fehler. Die Schatzsuche-Abläufe tippen deshalb für mehrere echte Fehler
/// **verschiedene** falsche Kristalle (`tippeSchatzDaneben(andere: …)`); drei
/// echte Fehler in einer Aufgabe gehen nur ab Klasse 3 (vier Optionen) – in
/// Klasse 1–2 gibt es nur zwei falsche Optionen je Aufgabe, der dritte Fehler
/// in Folge folgt dort nach „Zurück“ in einer neuen Runde (der Fehlerzähler
/// gilt je Spiel weiter, siehe AP5-11a). Die geprüften Kriterien (Abstieg
/// nach drei echten Fehlern in Folge, Einstiegsstufe, Zeitfenster) sind
/// unverändert.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  // ---- AP5-11: Abstieg -------------------------------------------------------

  group(
    'AP5-11 (Issue 37) Der Lernstand sinkt bei drei aufeinanderfolgenden '
    'Fehlern innerhalb eines Spiels um eine Stufe',
    () {
      testWidgets(
        'AP5-11a (800x1280 dp): Schatzsuche – Kind in „Stufe 2“ tippt zweimal '
        'daneben (zwei verschiedene falsche Kristalle) → „Zurück“: Home zeigt '
        'noch „Stufe 2“; wieder in der Schatzsuche der dritte Fehler in Folge → '
        'Runde zu Ende spielen → „Fertig“ → Home zeigt „Stufe 1“',
        (tester) async {
          await starteApp(tester, klasse: 2);
          erwarteStufenPille(tester, 'Home vor dem Spielen', 'Stufe 2');

          await oeffneSchatzsuche(tester);
          final aufgabe = zauberspruchVon(tester);
          await tippeSchatzDaneben(tester);
          expect(
            imSchatz(find.byKey(SchatzKeys.hinweis)),
            findsOneWidget,
            reason: 'Nach dem daneben getippten Kristall steht der Hinweis '
                '„Fast! Probier es nochmal.“ – der Tipp wurde als falsch gesehen',
          );
          // Seit Issue 86 zählt dieselbe falsche Option nur einmal: der
          // zweite echte Fehler ist der andere falsche Kristall.
          await tippeSchatzDaneben(tester, andere: 1);
          expect(
            zauberspruchVon(tester),
            aufgabe,
            reason: 'Nach zwei falschen Tipps bleibt dieselbe Aufgabe gestellt',
          );
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach zwei Fehlern in Folge',
            'Stufe 2',
            nicht: ['Stufe 1'],
          );

          // Wieder im selben Spiel: der dritte Fehler in Folge – ohne richtigen
          // Tipp dazwischen – senkt den Stand. Die neue Runde stellt eine neue
          // Aufgabe; ihr erster falscher Kristall zählt (Issue 86: die Merkliste
          // gilt je Aufgabe).
          await oeffneSchatzsuche(tester);
          await tippeSchatzDaneben(tester);
          expect(
            imSchatz(find.byKey(SchatzKeys.hinweis)),
            findsOneWidget,
            reason: 'Der dritte Tipp war falsch (Hinweis steht)',
          );
          await foto(tester, 'ap37-ap5-schatzsuche-dritter-fehler');

          // Das Kind spielt die Runde weiter und zu Ende – Belohnung gibt es
          // wie immer.
          final (xp, _) = await spieleSchatzrundeBisEnde(tester);
          await schatzFertig(tester);
          erwarteStufenPille(
            tester,
            'Home nach drei Fehlern in Folge in der Schatzsuche',
            'Stufe 1',
            nicht: ['Stufe 2'],
          );
          erwarteKopfleiste(
            tester,
            wo: 'Home nach der Runde',
            sterne: xp,
          );
          await foto(tester, 'ap37-ap5-home-stufe-1');
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP5-11b (800x1280 dp): Rechen-Duell – Kind in „Stufe 3“ verliert drei '
        'Aufgaben in Folge durch einen falschen Tipp → „Zurück“ → Home zeigt '
        'genau eine Stufe weniger: „Stufe 2“',
        (tester) async {
          await starteApp(tester, klasse: 3);
          erwarteStufenPille(tester, 'Home vor dem Spielen', 'Stufe 3');

          await oeffneDuell(tester);
          for (var fehler = 1; fehler <= 3; fehler++) {
            await verliereDuellAufgabe(tester);
          }
          expect(
            duellRundenEnde(),
            findsNothing,
            reason: 'Das Duell läuft nach drei verlorenen Aufgaben noch',
          );
          await duellZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach drei Fehlern in Folge im Duell',
            'Stufe 2',
            nicht: ['Stufe 3', 'Stufe 1'],
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP5-11c (800x1280 dp): Mathe-Markt – Kind in „Stufe 2“ zahlt dreimal '
        'in Folge drei verschiedene falsche Beträge → „Zurück“ → Home zeigt '
        '„Stufe 1“',
        (tester) async {
          await starteApp(tester, klasse: 2);
          erwarteStufenPille(tester, 'Home vor dem Spielen', 'Stufe 2');

          await oeffneMarkt(tester);
          // Seit Issue 86 zählt jede falsche Summe pro Auftrag nur einmal als
          // Fehler (Kriterium 1); drei echte Fehler in Folge brauchen also
          // drei verschiedene falsche Beträge – dazwischen räumt „Zurück“ den
          // Tisch (Kriterium 4).
          for (var fehler = 1; fehler <= 3; fehler++) {
            await bezahleDaneben(tester, daneben: fehler);
            expect(
              imMarkt(find.byKey(MarktKeys.hinweis)).hitTestable(),
              findsOneWidget,
              reason: 'Nach dem falschen Betrag $fehler zeigt die Tisch-Karte '
                  'ihren Hinweis – die Kasse hat den Betrag als falsch gesehen',
            );
          }
          expect(
            marktRundenEnde(),
            findsNothing,
            reason: 'Der erste Auftrag ist nach drei Fehlversuchen noch '
                'nicht gelöst, die Runde läuft',
          );
          expect(
            imMarkt(find.byKey(MarktKeys.hinweis)).hitTestable(),
            findsOneWidget,
            reason: 'Der Auftrag ist weiter fehlgeschlagen (Hinweis steht)',
          );
          await marktZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach drei Fehlern in Folge im Mathe-Markt',
            'Stufe 1',
            nicht: ['Stufe 2'],
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP5-11d (800x1280 dp): Nicht in Folge – Schatzsuche, Kind in '
        '„Stufe 3“: daneben, daneben (zwei verschiedene Kristalle), richtig '
        '(Truhe öffnet), daneben, daneben, richtig → „Zurück“: Home zeigt '
        'weiter „Stufe 3“; danach drei Fehler in Folge (drei verschiedene '
        'Kristalle – ab Klasse 3 möglich) → „Stufe 2“',
        (tester) async {
          // Seit Issue 86 zählt jede falsche Option pro Aufgabe nur einmal;
          // drei echte Fehler in Folge innerhalb einer Aufgabe brauchen die
          // drei falschen Optionen der Klasse 3 (Klasse 1–2 haben nur zwei).
          await starteApp(tester, klasse: 3);
          erwarteStufenPille(tester, 'Home vor dem Spielen', 'Stufe 3');

          await oeffneSchatzsuche(tester);
          await tippeSchatzDaneben(tester);
          await tippeSchatzDaneben(tester, andere: 1);
          // Ein Treffer: die Truhe öffnet sich, die Karte rückt weiter.
          await loeseStationVomBildschirm(tester);
          await tippeSchatzDaneben(tester);
          await tippeSchatzDaneben(tester, andere: 1);
          await loeseStationVomBildschirm(tester);
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach zweimal zwei Fehlern mit Treffer dazwischen',
            'Stufe 3',
            nicht: ['Stufe 2'],
          );

          // Erst drei Fehler ohne Treffer dazwischen senken den Stand.
          await oeffneSchatzsuche(tester);
          await tippeSchatzDaneben(tester);
          await tippeSchatzDaneben(tester, andere: 1);
          await tippeSchatzDaneben(tester, andere: 2);
          await spieleSchatzrundeBisEnde(tester);
          await schatzFertig(tester);
          erwarteStufenPille(
            tester,
            'Home nach drei Fehlern in Folge',
            'Stufe 2',
            nicht: ['Stufe 3'],
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP5-11e (800x1280 dp): Je Spiel – zwei Fehler in der Schatzsuche, '
        'dann ein Fehler im Rechen-Duell → kein Abstieg („Stufe 2“); zwei '
        'weitere Fehler im Duell in Folge → „Stufe 1“',
        (tester) async {
          await starteApp(tester, klasse: 2);
          erwarteStufenPille(tester, 'Home vor dem Spielen', 'Stufe 2');

          await oeffneSchatzsuche(tester);
          await tippeSchatzDaneben(tester);
          await tippeSchatzDaneben(tester, andere: 1);
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach zwei Fehlern in der Schatzsuche',
            'Stufe 2',
          );

          // Anderes Spiel: Der Fehler zählt für das Duell, nicht für die
          // Schatzsuche.
          await oeffneDuell(tester);
          await verliereDuellAufgabe(tester);
          await duellZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach zwei Fehlern in der Schatzsuche und einem im Duell',
            'Stufe 2',
            nicht: ['Stufe 1'],
          );

          // Im Duell folgen zwei weitere Fehler: der erste von eben und diese
          // zwei sind drei in Folge im selben Spiel.
          await oeffneDuell(tester);
          await verliereDuellAufgabe(tester);
          await verliereDuellAufgabe(tester);
          await duellZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach drei Fehlern in Folge im Duell',
            'Stufe 1',
            nicht: ['Stufe 2'],
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP5-11f (800x1280 dp): Nie unter die Einstiegsstufe – Kind in „Zählen '
        'bis 10“ tippt in der Schatzsuche dreimal daneben (zwei verschiedene '
        'Kristalle, nach „Zurück“ in neuer Runde der dritte), spielt die Runde '
        'zu Ende → „Fertig“ → Home zeigt weiter „Zählen bis 10“',
        (tester) async {
          await starteApp(tester, klasse: Lernstand.einstiegsStufe);
          erwarteStufenPille(tester, 'Home in der Einstiegsstufe', 'Zählen bis 10');

          // Seit Issue 86 zählt jede falsche Option pro Aufgabe nur einmal; in
          // der Einstiegsstufe gibt es zwei falsche Optionen je Aufgabe. Der
          // dritte Fehler in Folge kommt in einer neuen Runde (der Fehlerzähler
          // gilt je Spiel weiter, AP5-11a).
          await oeffneSchatzsuche(tester);
          await tippeSchatzDaneben(tester);
          await tippeSchatzDaneben(tester, andere: 1);
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach zwei Fehlern in Folge in der Einstiegsstufe',
            'Zählen bis 10',
          );

          await oeffneSchatzsuche(tester);
          await tippeSchatzDaneben(tester);
          await spieleSchatzrundeBisEnde(tester);
          await schatzFertig(tester);
          erwarteStufenPille(
            tester,
            'Home nach drei Fehlern in Folge in der Einstiegsstufe',
            'Zählen bis 10',
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP5-11g (800x1280 dp): Zähler-Reset nach dem Abstieg – Kind in '
        '„Stufe 3“ verliert im Duell drei Aufgaben in Folge → „Stufe 2“; zwei '
        'weitere Fehler in Folge im Duell → weiter „Stufe 2“ (Zähler war '
        'zurückgesetzt); erst der nächste (dritte neue) Fehler senkt auf '
        '„Stufe 1“',
        (tester) async {
          await starteApp(tester, klasse: 3);
          erwarteStufenPille(tester, 'Home vor dem Spielen', 'Stufe 3');

          await oeffneDuell(tester);
          for (var fehler = 1; fehler <= 3; fehler++) {
            await verliereDuellAufgabe(tester);
          }
          await duellZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach dem ersten Abstieg (drei Fehler in Folge)',
            'Stufe 2',
            nicht: ['Stufe 3', 'Stufe 1'],
          );

          // Zwei weitere Fehler im selben Spiel: Da der Zähler nach dem
          // Abstieg auf 0 steht, bleibt „Stufe 2“.
          await oeffneDuell(tester);
          await verliereDuellAufgabe(tester);
          await verliereDuellAufgabe(tester);
          await duellZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach zwei weiteren Fehlern nach dem Abstieg',
            'Stufe 2',
            nicht: ['Stufe 1'],
          );

          // Erst der dritte neue Fehler in Folge senkt erneut um eine Stufe.
          await oeffneDuell(tester);
          await verliereDuellAufgabe(tester);
          await duellZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach drei neuen Fehlern in Folge',
            'Stufe 1',
            nicht: ['Stufe 2'],
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP5-11h (800x1280 dp): Spielwechsel setzt den Fehlerzähler zurück – '
        'zwei Fehler in der Schatzsuche, Wechsel ins Rechen-Duell (ein Fehler), '
        'zurück in die Schatzsuche: zwei weitere Fehler senken noch nicht '
        '(„Stufe 2“); erst der dritte neue Fehler in Folge senkt auf „Stufe 1“',
        (tester) async {
          await starteApp(tester, klasse: 2);
          erwarteStufenPille(tester, 'Home vor dem Spielen', 'Stufe 2');

          await oeffneSchatzsuche(tester);
          await tippeSchatzDaneben(tester);
          await tippeSchatzDaneben(tester, andere: 1);
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach zwei Fehlern in der Schatzsuche',
            'Stufe 2',
          );

          // Spielwechsel ins Duell mit einer Antwort setzt den Zähler zurück.
          await oeffneDuell(tester);
          await verliereDuellAufgabe(tester);
          await duellZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach Wechsel ins Duell (ein Fehler)',
            'Stufe 2',
            nicht: ['Stufe 1'],
          );

          // Zurück in die Schatzsuche: Der frühere Stand (zwei Fehler) ist
          // vergessen – zwei neue Fehler (zwei verschiedene Kristalle der
          // neuen Aufgabe, Issue 86) senken nicht.
          await oeffneSchatzsuche(tester);
          await tippeSchatzDaneben(tester);
          await tippeSchatzDaneben(tester, andere: 1);
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach Rückkehr in die Schatzsuche und zwei neuen Fehlern',
            'Stufe 2',
            nicht: ['Stufe 1'],
          );

          // Erst der dritte neue Fehler in Folge senkt auf „Stufe 1“.
          await oeffneSchatzsuche(tester);
          await tippeSchatzDaneben(tester);
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach drei neuen Fehlern in Folge in der Schatzsuche',
            'Stufe 1',
            nicht: ['Stufe 2'],
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP5-11i (800x1280 dp): Fehlerzähler ist Sitzungszustand, Abstieg '
        'bleibt gespeichert – Kind in „Stufe 2“ tippt in der Schatzsuche '
        'zweimal daneben → Taskkill und Neustart → ein Fehler senkt noch nicht '
        '(„Stufe 2“); zwei weitere Fehler → „Stufe 1“ → Taskkill und Neustart → '
        'Home zeigt weiter „Stufe 1“',
        (tester) async {
          final tempOrdner = Directory.systemTemp.createTempSync(
            'wizzydo_ap37_ap5_11i_',
          );
          addTearDown(() {
            if (tempOrdner.existsSync()) {
              tempOrdner.deleteSync(recursive: true);
            }
          });
          final warnungVorher = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
          driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
          addTearDown(
            () =>
                driftRuntimeOptions.dontWarnAboutMultipleDatabases = warnungVorher,
          );
          final datei = File(
            '${tempOrdner.path}/${DriftProgressStore.dateiName}',
          );
          final vorbereitung = DriftProgressStore.datei(datei);
          await vorbereitung.speichern(
            const ProgressState(lernstand: Lernstand(klasse: 2)),
          );
          await vorbereitung.schliessen();

          final weltStore = InMemoryStickerWeltStore(
            initial: StickerWelt.prinzessinnen,
          );

          var controller = await starteAppVonDatei(
            tester,
            datei,
            weltStore: weltStore,
          );
          erwarteStufenPille(tester, 'Home aus Datei geladen', 'Stufe 2');

          await oeffneSchatzsuche(tester);
          await tippeSchatzDaneben(tester);
          await tippeSchatzDaneben(tester, andere: 1);
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(tester, 'Home nach zwei Fehlern', 'Stufe 2');

          // Taskkill und Neustart: Der Fehlerzähler ist Sitzungszustand und
          // startet danach wieder bei 0.
          await controller.ausstehendeSpeicherungen;
          await tester.pumpWidget(const SizedBox.shrink());
          controller = await starteAppVonDatei(
            tester,
            datei,
            weltStore: weltStore,
          );
          erwarteStufenPille(tester, 'Home nach Neustart', 'Stufe 2');

          await oeffneSchatzsuche(tester);
          await tippeSchatzDaneben(tester);
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach einem Fehler nach dem Neustart (kein Abstieg)',
            'Stufe 2',
            nicht: ['Stufe 1'],
          );

          // Zwei weitere Fehler in Folge (zwei verschiedene Kristalle, Issue
          // 86) machen drei in dieser Sitzung voll.
          await oeffneSchatzsuche(tester);
          await tippeSchatzDaneben(tester);
          await tippeSchatzDaneben(tester, andere: 1);
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach drei Fehlern in Folge in der neuen Sitzung',
            'Stufe 1',
            nicht: ['Stufe 2'],
          );

          // Taskkill und Neustart: Der Abstieg selbst bleibt dauerhaft.
          await controller.ausstehendeSpeicherungen;
          await tester.pumpWidget(const SizedBox.shrink());
          controller = await starteAppVonDatei(
            tester,
            datei,
            weltStore: weltStore,
          );
          erwarteStufenPille(
            tester,
            'Home nach Taskkill und Neustart nach Abstieg',
            'Stufe 1',
            nicht: ['Stufe 2'],
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );
    },
  );

  // ---- AP5-12: Einstiegsstufe -----------------------------------------------

  group(
    'AP5-12 (Issue 37) Es gibt eine Einstiegsstufe für Vorschulkinder (Zählen, '
    'Plus bis 10); Vorschulkinder beginnen dort',
    () {
      testWidgets(
        'AP5-12a (800x1280 dp): Einstiegsstufe „Zählen bis 10“ – frischer Start '
        'in „Stufe 1“, drei Fehler in der Schatzsuche (zwei verschiedene '
        'Kristalle, nach „Zurück“ in neuer Runde der dritte) → „Zurück“ → Home '
        'zeigt „Zählen bis 10“; die nächste Runde stellt an jeder Truhe nur '
        '„a + b“ mit Ergebnis bis 10',
        (tester) async {
          await starteApp(tester);
          erwarteStufenPille(tester, 'Home (frischer Start)', 'Stufe 1');

          // Seit Issue 86 zählt jede falsche Option pro Aufgabe nur einmal; in
          // Klasse 1 gibt es zwei falsche Optionen je Aufgabe. Der dritte
          // Fehler in Folge kommt deshalb in einer neuen Runde (der
          // Fehlerzähler gilt je Spiel weiter, AP5-11a).
          await oeffneSchatzsuche(tester);
          await tippeSchatzDaneben(tester);
          await tippeSchatzDaneben(tester, andere: 1);
          // Das Kind verlässt die Runde (ohne richtigen Tipp): noch kein
          // Abstieg.
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach zwei Fehlern in der Schatzsuche (noch kein Abstieg)',
            'Stufe 1',
            nicht: ['Zählen bis 10'],
          );

          await oeffneSchatzsuche(tester);
          await tippeSchatzDaneben(tester);
          // Das Kind verlässt die Runde (ohne richtigen Tipp) und sieht auf
          // dem Home seine neue Stufe.
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach dem Abstieg aus Stufe 1',
            'Zählen bis 10',
            nicht: ['Stufe 1'],
          );
          await foto(tester, 'ap37-ap5-home-zaehlen-bis-10');

          // Die nächste Runde: an jeder Truhe Plus mit Ergebnis bis 10. Eine
          // Runde mit sechs Truhen füllt das Beobachtungsfenster des Aufstiegs
          // (zehn Antworten) nicht – danach steht der Stand noch.
          await oeffneSchatzsuche(tester);
          final truhen = await spieleSchatzrundeVomBildschirm(
            tester,
            pruefe: pruefePlusBis10,
            fotoErsteAufgabe: 'ap37-ap5-schatzsuche-einstiegsstufe',
          );
          expect(truhen, greaterThanOrEqualTo(4), reason: 'Eine ganze Runde gespielt');
          await schatzFertig(tester);
          erwarteStufenPille(
            tester,
            'Home nach der Runde in der Einstiegsstufe',
            'Zählen bis 10',
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP5-12b (800x1280 dp): Einstiegsstufe im Mathe-Markt – Kunden zahlen '
        'höchstens 10 €, „Wie viele Äpfel hat der Stapel? Zähl sie!“: die Äpfel '
        'auf dem Bild zählen und die Blase tippen → Rundenende → „Fertig“ → '
        'Home zeigt weiter „Zählen bis 10“',
        (tester) async {
          await starteApp(tester, klasse: Lernstand.einstiegsStufe);
          erwarteStufenPille(tester, 'Home in der Einstiegsstufe', 'Zählen bis 10');

          await oeffneMarkt(tester);
          final (auftraege, gezaehlt) = await spieleMarktrundeEinstieg(tester);
          expect(gezaehlt, greaterThanOrEqualTo(1), reason: 'Die Runde enthält Zähl-Aufträge');
          expect(auftraege, greaterThanOrEqualTo(3), reason: 'Eine Runde mit Aufträgen');
          await marktFertig(tester);
          erwarteStufenPille(
            tester,
            'Home nach der Markt-Runde in der Einstiegsstufe',
            'Zählen bis 10',
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP5-12c (800x1280 dp): Einstiegsstufe im Rechen-Duell – jede Aufgabe '
        'ist „a + b“ mit Ergebnis bis 10, die Blasen zeigen nur Zahlen bis 10; '
        'Duell gewonnen → „Fertig“ → Home zeigt weiter „Zählen bis 10“',
        (tester) async {
          await starteApp(tester, klasse: Lernstand.einstiegsStufe);
          erwarteStufenPille(tester, 'Home in der Einstiegsstufe', 'Zählen bis 10');

          await oeffneDuell(tester);
          var aufgaben = 0;
          while (duellRundenEnde().evaluate().isEmpty) {
            final spruch = duellSpruchVon(tester);
            pruefePlusBis10(spruch, blasen(tester));
            if (aufgaben == 0) await foto(tester, 'ap37-ap5-duell-einstiegsstufe');
            await loeseDuellFrage(tester);
            aufgaben++;
            if (aufgaben > 12) fail('Das Duell wird nach 12 Aufgaben nicht beendet.');
          }
          expect(
            find.text('Duell gewonnen!'),
            findsOneWidget,
            reason: 'Das Kind gewinnt das Duell in der Einstiegsstufe',
          );
          await duellFertig(tester);
          erwarteStufenPille(
            tester,
            'Home nach dem Duell in der Einstiegsstufe',
            'Zählen bis 10',
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      // Die App fragt weder Alter noch Klasse ab: Eltern wählen im
      // Eltern-Bereich „Vorschule“ – dann beginnt das Kind in der
      // Einstiegsstufe, ohne erst drei Fehler machen zu müssen. Ohne Wahl
      // gilt der Standard „Stufe 1“ (Anforderung 10: Grundschüler starten in
      // der bisherigen Startstufe).
      testWidgets(
        'AP5-12d (800x1280 dp): Vorschulkinder beginnen in der Einstiegsstufe – '
        'erster Start: Sticker-Welt wählen → Home zeigt „Stufe 1“ (Start der '
        'Grundschüler); Elternteil: Lautsprecher lange drücken → Abschnitt '
        '„Rechen-Start“, „Grundschule“ gewählt → „Vorschule“ tippen → Sheet '
        'schließen → Home zeigt „Zählen bis 10“; Taskkill und Neustart → Home '
        'zeigt weiter „Zählen bis 10“, „Vorschule“ bleibt gewählt; die '
        'Schatzsuche stellt an jeder Truhe nur „a + b“ bis 10; Elternteil '
        'wählt „Grundschule“ → Home zeigt „Stufe 1“',
        (tester) async {
          final tempOrdner = Directory.systemTemp.createTempSync(
            'wizzydo_ap37_ap5_',
          );
          addTearDown(() {
            if (tempOrdner.existsSync()) {
              tempOrdner.deleteSync(recursive: true);
            }
          });
          // Nach einem Taskkill liest die neue Instanz die Datei neben der
          // noch offenen alten Verbindung – drift warnt vor zwei Verbindungen
          // auf dieselbe Datei (nur eine Ausgabe, kein Fehler).
          final warnungVorher = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
          driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
          addTearDown(
            () =>
                driftRuntimeOptions.dontWarnAboutMultipleDatabases = warnungVorher,
          );
          final datei = File(
            '${tempOrdner.path}/${DriftProgressStore.dateiName}',
          );
          // Die gewählte Sticker-Welt bleibt über den Neustart gewählt (auf
          // dem Gerät: Datei-Store).
          final weltStore = InMemoryStickerWeltStore();

          // ---- Erster Start: Sticker-Welt wählen --------------------------
          var controller = await starteAppVonDatei(
            tester,
            datei,
            weltStore: weltStore,
          );
          expect(
            find.byType(WeltwahlScreen).hitTestable(),
            findsOneWidget,
            reason: 'Erster Start: Die Auswahl der Sticker-Welt erscheint',
          );
          expect(
            find.descendant(
              of: find.byType(WeltwahlScreen),
              matching: find.byType(Text),
            ),
            findsNothing,
          );
          await tester.tap(
            find.byKey(WeltwahlKeys.karteTouch(StickerWelt.prinzessinnen)).hitTestable(),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 1200));
          await tester.pump();
          erwarteHomeScreen(tester);
          expect(
            find.byType(WeltwahlScreen),
            findsNothing,
            reason: 'Mit der Wahl verschwindet die Auswahl',
          );
          erwarteStufenPille(
            tester,
            'Home beim ersten Start (Standard)',
            'Stufe 1',
            nicht: ['Zählen bis 10'],
          );

          // ---- Elternteil: im Eltern-Bereich „Vorschule“ wählen ------------
          await oeffneElternbereich(tester);
          expect(
            imSheet(find.text('Rechen-Start')).hitTestable(),
            findsOneWidget,
            reason: 'Der Eltern-Bereich hat den Abschnitt „Rechen-Start“',
          );
          for (final text in <String>[
            'Vorschule',
            'Zählen bis 10',
            'Grundschule',
            'Ab Stufe 1',
          ]) {
            expect(
              imSheet(find.text(text)).hitTestable(),
              findsOneWidget,
              reason: 'Der Text „$text“ steht im Eltern-Bereich',
            );
          }
          expect(
            gewaehlt(tester, RechenStart.grundschule),
            isTrue,
            reason: 'Ein Kind in „Stufe 1“ hat „Grundschule“ gewählt',
          );
          expect(gewaehlt(tester, RechenStart.vorschule), isFalse);
          // Sichtbar: Der Ring (5 dp) markiert „Grundschule“ in Lila.
          await erwarteRing(tester, RechenStart.grundschule, BilderbuchFarben.lila);
          await erwarteKeinRing(tester, RechenStart.vorschule);
          expect(
            stufenPille('Stufe 1'),
            findsOneWidget,
            reason: 'Das bloße Öffnen des Eltern-Bereichs ändert nichts',
          );

          await tester.tap(
            find.byKey(ElternKeys.rechenStartTouch(RechenStart.vorschule)).hitTestable(),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(
            gewaehlt(tester, RechenStart.vorschule),
            isTrue,
            reason: '„Vorschule“ ist gewählt',
          );
          expect(gewaehlt(tester, RechenStart.grundschule), isFalse);
          // Sichtbar: Der Ring ist auf „Vorschule“ gewandert (Gelb-Dunkel).
          await erwarteRing(
            tester,
            RechenStart.vorschule,
            BilderbuchFarben.gelbDunkel,
          );
          await erwarteKeinRing(tester, RechenStart.grundschule);
          expect(
            stufenPille('Zählen bis 10'),
            findsOneWidget,
            reason: 'Die Pille auf dem Home hinter dem Sheet folgt sofort',
          );
          // Bildschirmfoto für den Owner (kein Kriterium).
          await foto(tester, 'ap37-ap5-eltern-rechen-start-vorschule');
          await schliesseElternbereich(tester);
          erwarteStufenPille(
            tester,
            'Home nach der Wahl „Vorschule“',
            'Zählen bis 10',
            nicht: ['Stufe 1'],
          );

          // ---- Taskkill und Neustart ---------------------------------------
          await controller.ausstehendeSpeicherungen;
          // Fire OS schließt die App: Der Widget-Baum verschwindet, nichts
          // wird geschlossen.
          await tester.pumpWidget(const SizedBox.shrink());
          controller = await starteAppVonDatei(
            tester,
            datei,
            weltStore: weltStore,
          );
          erwarteStufenPille(
            tester,
            'Home nach Taskkill und Neustart',
            'Zählen bis 10',
            nicht: ['Stufe 1'],
          );
          await oeffneElternbereich(tester);
          expect(
            gewaehlt(tester, RechenStart.vorschule),
            isTrue,
            reason: 'Die Wahl „Vorschule“ steht nach dem Neustart noch',
          );
          expect(gewaehlt(tester, RechenStart.grundschule), isFalse);
          await erwarteRing(
            tester,
            RechenStart.vorschule,
            BilderbuchFarben.gelbDunkel,
          );
          await schliesseElternbereich(tester);

          // ---- Das Vorschulkind spielt: nur „a + b“ bis 10 -----------------
          await oeffneSchatzsuche(tester);
          final truhen = await spieleSchatzrundeVomBildschirm(
            tester,
            pruefe: pruefePlusBis10,
          );
          expect(truhen, greaterThanOrEqualTo(4), reason: 'Eine ganze Runde gespielt');
          await schatzFertig(tester);
          erwarteStufenPille(
            tester,
            'Home nach der Runde in der Einstiegsstufe',
            'Zählen bis 10',
          );

          // ---- Elternteil: zurück in die Grundschule ------------------------
          await oeffneElternbereich(tester);
          await tester.tap(
            find.byKey(ElternKeys.rechenStartTouch(RechenStart.grundschule)).hitTestable(),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(
            gewaehlt(tester, RechenStart.grundschule),
            isTrue,
            reason: '„Grundschule“ ist gewählt',
          );
          expect(gewaehlt(tester, RechenStart.vorschule), isFalse);
          await erwarteRing(tester, RechenStart.grundschule, BilderbuchFarben.lila);
          await schliesseElternbereich(tester);
          erwarteStufenPille(
            tester,
            'Home nach der Wahl „Grundschule“',
            'Stufe 1',
            nicht: ['Zählen bis 10'],
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP5-12e (600x960 dp): Kleines Tablet – Vorschulkind wählt über den '
        'Eltern-Bereich „Vorschule“, Home zeigt „Zählen bis 10“ ohne Überlauf, '
        'spielt drei Schatzsuche-Runden fehlerfrei (nur Plus bis 10) → steigt '
        'mit der 16. richtigen Antwort aus der Einstiegsstufe in „Stufe 1“ auf '
        'und im Eltern-Bereich steht der Ring auf „Grundschule“',
        (tester) async {
          await starteApp(tester, groesse: kleinGeraet);
          erwarteStufenPille(tester, 'Home 600x960 vor Wahl', 'Stufe 1');

          await oeffneElternbereich(tester);
          await tester.tap(
            find
                .byKey(ElternKeys.rechenStartTouch(RechenStart.vorschule))
                .hitTestable(),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(gewaehlt(tester, RechenStart.vorschule), isTrue);
          await schliesseElternbereich(tester);
          erwarteStufenPille(
            tester,
            'Home 600x960 nach Wahl „Vorschule“',
            'Zählen bis 10',
            nicht: ['Stufe 1'],
          );

          // Runde 1 (6 Truhen Plus bis 10): noch nicht 16 Antworten → bleibt
          // in „Zählen bis 10“ (Issue 8: Aufstieg erst nach 16 von 20).
          await oeffneSchatzsuche(tester);
          final runde1 = await spieleSchatzrundeVomBildschirm(
            tester,
            pruefe: pruefePlusBis10,
          );
          expect(runde1, greaterThanOrEqualTo(6));
          await schatzFertig(tester);
          erwarteStufenPille(
            tester,
            'Home nach Runde 1 in der Einstiegsstufe',
            'Zählen bis 10',
          );

          // Runde 2 (weitere 6 Truhen Plus bis 10, 12 richtige): noch nicht
          // 16 → bleibt in „Zählen bis 10“.
          await oeffneSchatzsuche(tester);
          final runde2 = await spieleSchatzrundeVomBildschirm(
            tester,
            pruefe: pruefePlusBis10,
          );
          expect(runde2, greaterThanOrEqualTo(6));
          await schatzFertig(tester);
          erwarteStufenPille(
            tester,
            'Home nach Runde 2 in der Einstiegsstufe',
            'Zählen bis 10',
            nicht: ['Stufe 1'],
          );

          // Runde 3 (weitere 6 Truhen Plus bis 10): mit der 16. richtigen
          // Antwort steigt das Kind regulär in „Stufe 1“ auf.
          await oeffneSchatzsuche(tester);
          final runde3 = await spieleSchatzrundeVomBildschirm(
            tester,
            pruefe: pruefePlusBis10,
          );
          expect(runde3, greaterThanOrEqualTo(6));
          await schatzFertig(tester);
          erwarteStufenPille(
            tester,
            'Home nach Aufstieg aus der Einstiegsstufe',
            'Stufe 1',
            nicht: ['Zählen bis 10'],
          );

          await oeffneElternbereich(tester);
          expect(
            gewaehlt(tester, RechenStart.grundschule),
            isTrue,
            reason: 'Nach dem Aufstieg in Stufe 1 zeigt der Eltern-Bereich „Grundschule“',
          );
          expect(gewaehlt(tester, RechenStart.vorschule), isFalse);
          await schliesseElternbereich(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );
    },
  );

  // ---- AP5-13: Zeitfenster --------------------------------------------------

  group(
    'AP5-13 (Issue 37) In der Schatzsuche zählt ein abgelaufenes Zeitfenster '
    'nicht als Fehler für den Lernstand',
    () {
      testWidgets(
        'AP5-13a (800x1280 dp): Schatzsuche in „Stufe 1“ – das Kind tippt '
        'nicht, drei Zeitfenster in Folge laufen ab (dieselbe Aufgabe kommt '
        'ohne Hinweis erneut); dann alle Truhen geöffnet → „Runde geschafft!“ → '
        '„Fertig“ → Home zeigt weiter „Stufe 1“',
        (tester) async {
          await starteApp(tester);
          erwarteStufenPille(tester, 'Home vor dem Spielen', 'Stufe 1');

          await oeffneSchatzsuche(tester);
          final aufgabe = zauberspruchVon(tester);
          expect(
            imSchatz(find.byKey(SchatzKeys.hinweis)),
            findsNothing,
            reason: 'Ohne Fehlversuch steht kein Hinweis',
          );
          // Das Kind rechnet zu lange: Die Fackel der ersten Truhe brennt ab,
          // das Zeitfenster startet neu (Entwurf 05: 26 s für die erste Truhe
          // in Klasse 1) – drei Fenster in Folge. Seit Issue #2 zeigt der
          // Ablauf keinen Hinweis „Fast! Probier es nochmal.“ mehr; zu sehen
          // ist er nur am Glühen der Truhe, das beim Neustart auf voll
          // zurückspringt (`warteBisFackelAus`).
          for (var fensterNr = 1; fensterNr <= 3; fensterNr++) {
            await warteBisFackelAus(tester);
            expect(
              zauberspruchVon(tester),
              aufgabe,
              reason: 'Nach dem $fensterNr. abgelaufenen Zeitfenster steht '
                  'dieselbe Aufgabe',
            );
          }
          expect(
            imSchatz(find.byKey(SchatzKeys.hinweis)),
            findsNothing,
            reason: 'Issue #2: Nach den abgelaufenen Zeitfenstern steht kein '
                'Hinweis „${SchatzTexte.hinweis}“ – Nachdenken ist kein Fehler',
          );
          expect(find.text(SchatzTexte.hinweis), findsNothing);
          await foto(tester, 'ap37-ap5-schatzsuche-zeitfenster-abgelaufen');

          // Jetzt löst das Kind jede Truhe auf Anhieb.
          final (_, truhen) = await spieleSchatzrundeBisEnde(tester);
          // Dass die Zeitfenster abgelaufen sind, belegen die drei gezählten
          // Neustarts oben; das Rundenende zeigt seit Issue #2, dass sie nicht
          // als Versuche zählen: $truhen richtige Antworten → Quote 100 %.
          expect(
            find.descendant(
              of: find.byType(RundenEndeScreen),
              matching: bildMitAsset(BilderbuchAssets.stern),
            ),
            findsNWidgets(3),
            reason: 'Die drei abgelaufenen Zeitfenster zählen beim Rundenende '
                'nicht als Versuche (Issue #2): $truhen richtige Antworten → '
                'Quote 100 % → alle drei Sterne',
          );
          expect(
            find.descendant(
              of: find.byType(RundenEndeScreen),
              matching: bildMitAsset(BilderbuchAssets.sternLeer),
            ),
            findsNothing,
            reason: 'Kein leerer Stern – Nachdenken kostet keine Sterne',
          );
          await schatzFertig(tester);
          erwarteStufenPille(
            tester,
            'Home nach der Schatzsuche mit drei abgelaufenen Zeitfenstern',
            'Stufe 1',
            nicht: ['Zählen bis 10'],
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP5-13b (800x1280 dp): Schatzsuche in „Stufe 1“ – zweimal daneben '
        'getippt (zwei verschiedene Kristalle), dann läuft das Zeitfenster ab → '
        '„Zurück“: Home zeigt weiter „Stufe 1“ (das Zeitfenster ist kein '
        'dritter Fehler)',
        (tester) async {
          await starteApp(tester);
          erwarteStufenPille(tester, 'Home vor dem Spielen', 'Stufe 1');

          await oeffneSchatzsuche(tester);
          final aufgabe = zauberspruchVon(tester);
          await tippeSchatzDaneben(tester);
          await tippeSchatzDaneben(tester, andere: 1);
          // Das Kind rechnet jetzt zu lange: Mindestens ein ganzes Zeitfenster
          // der ersten Truhe (Entwurf 05: 26 s in Klasse 1) verstreicht.
          final fenster = SchatzRunde.fensterFuerTruhe(index: 0, klasse: 1);
          await warte(tester, fenster + 2);
          expect(zauberspruchVon(tester), aufgabe, reason: 'Dieselbe Aufgabe bleibt gestellt');
          expect(
            imSchatz(find.byKey(SchatzKeys.hinweis)).hitTestable(),
            findsOneWidget,
            reason: 'Der Hinweis steht wegen der falschen Tipps – das '
                'abgelaufene Zeitfenster zeigt seit Issue #2 keinen Hinweis, '
                'nimmt den bestehenden aber nicht weg',
          );
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach zwei Fehlern und einem abgelaufenen Zeitfenster',
            'Stufe 1',
            nicht: ['Zählen bis 10'],
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP5-13c (800x1280 dp): Schatzsuche in „Stufe 1“ – erst läuft das '
        'Zeitfenster ab, dann zweimal daneben getippt (zwei verschiedene '
        'Kristalle) → „Zurück“: Home zeigt weiter „Stufe 1“',
        (tester) async {
          await starteApp(tester);
          erwarteStufenPille(tester, 'Home vor dem Spielen', 'Stufe 1');

          await oeffneSchatzsuche(tester);
          await warteBisFackelAus(tester);
          expect(
            imSchatz(find.byKey(SchatzKeys.hinweis)),
            findsNothing,
            reason: 'Issue #2: Ohne Tipp ist die Fackel abgebrannt – kein Hinweis',
          );
          await tippeSchatzDaneben(tester);
          expect(
            imSchatz(find.byKey(SchatzKeys.hinweis)).hitTestable(),
            findsOneWidget,
            reason: 'Nach dem falschen Tipp steht der Hinweis wie bisher',
          );
          await tippeSchatzDaneben(tester, andere: 1);
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach einem abgelaufenen Zeitfenster und zwei Fehlern',
            'Stufe 1',
            nicht: ['Zählen bis 10'],
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP5-13d (800x1280 dp): Zeitfenster schützen nicht vor dem Abstieg – '
        'nach einem abgelaufenen Zeitfenster dreimal daneben getippt (zwei '
        'verschiedene Kristalle, nach „Zurück“ in neuer Runde der dritte) → '
        '„Zurück“ → Home zeigt „Zählen bis 10“ (drei echte Fehler in Folge)',
        (tester) async {
          await starteApp(tester);
          erwarteStufenPille(tester, 'Home vor dem Spielen', 'Stufe 1');

          // Seit Issue 86 zählt jede falsche Option pro Aufgabe nur einmal; in
          // Klasse 1 gibt es zwei falsche Optionen je Aufgabe. Der dritte
          // Fehler in Folge kommt deshalb in einer neuen Runde (der
          // Fehlerzähler gilt je Spiel weiter, AP5-11a).
          await oeffneSchatzsuche(tester);
          await warteBisFackelAus(tester);
          await tippeSchatzDaneben(tester);
          await tippeSchatzDaneben(tester, andere: 1);
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach einem Zeitfenster und zwei Fehlern in Folge',
            'Stufe 1',
            nicht: ['Zählen bis 10'],
          );

          await oeffneSchatzsuche(tester);
          await tippeSchatzDaneben(tester);
          await schatzZurueckLaufend(tester);
          erwarteStufenPille(
            tester,
            'Home nach einem Zeitfenster und drei Fehlern in Folge',
            'Zählen bis 10',
            nicht: ['Stufe 1'],
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP5-13e (800x1280 dp): Abgelaufene Zeitfenster zählen auch im '
        'Beobachtungsfenster nicht als Fehler – Kind in „Stufe 1“ löst eine '
        'Schatzsuche fehlerfrei (6 Truhen); in der zweiten Runde laufen an der '
        'ersten Truhe drei Zeitfenster ab, dann löst es alle Truhen, die dritte '
        'Runde wieder fehlerfrei → „Fertig“ → Home zeigt „Stufe 2“ (Aufstieg '
        'mit der 16. richtigen Antwort nicht durch Zeitfenster verhindert)',
        (tester) async {
          await starteApp(tester);
          erwarteStufenPille(tester, 'Home vor dem Spielen', 'Stufe 1');

          // Runde 1: 6 richtige Antworten (noch keine 16, Issue 8).
          await oeffneSchatzsuche(tester);
          final (_, truhen1) = await spieleSchatzrundeBisEnde(tester);
          expect(truhen1, 6, reason: 'Runde 1 in Klasse 1 hat 6 Truhen');
          await schatzFertig(tester);
          erwarteStufenPille(tester, 'Home nach Runde 1', 'Stufe 1');

          // Runde 2: An der ersten Truhe laufen drei Zeitfenster ab, danach
          // werden alle 6 Truhen fehlerfrei gelöst. Wären die drei Zeitfenster
          // als Fehler ins 20er-Fenster gezählt worden, stünden nach der
          // dritten Runde höchstens 15 von 18 richtig im Fenster und der
          // Aufstieg auf „Stufe 2“ (16 von 20, Issue 8) bliebe aus.
          await oeffneSchatzsuche(tester);
          final aufgabe2 = zauberspruchVon(tester);
          // Drei Neustarts des Fensters an der ersten Truhe – ohne Hinweis
          // (Issue #2), derselbe Zauberspruch bleibt stehen.
          for (var fensterNr = 1; fensterNr <= 3; fensterNr++) {
            await warteBisFackelAus(tester);
            expect(
              zauberspruchVon(tester),
              aufgabe2,
              reason: 'Nach dem $fensterNr. abgelaufenen Zeitfenster steht '
                  'dieselbe Aufgabe',
            );
          }
          expect(
            imSchatz(find.byKey(SchatzKeys.hinweis)),
            findsNothing,
            reason: 'Issue #2: Die abgelaufenen Zeitfenster zeigen keinen Hinweis',
          );
          final (_, truhen2) = await spieleSchatzrundeBisEnde(tester);
          expect(
            find.descendant(
              of: find.byType(RundenEndeScreen),
              matching: bildMitAsset(BilderbuchAssets.stern),
            ),
            findsNWidgets(3),
            reason: 'Drei Sterne bei $truhen2 Truhen: Die drei abgelaufenen '
                'Zeitfenster zählen nicht als Versuche (Issue #2)',
          );
          await schatzFertig(tester);
          erwarteStufenPille(
            tester,
            'Home nach zwei Runden mit drei abgelaufenen Zeitfenstern',
            'Stufe 1',
            nicht: ['Stufe 2'],
          );

          // Runde 3: weitere 6 richtige Antworten – die 16. richtige löst den
          // Aufstieg aus, sofern die drei abgelaufenen Zeitfenster der zweiten
          // Runde nicht als Fehler im Fenster stehen.
          await oeffneSchatzsuche(tester);
          final (_, truhen3) = await spieleSchatzrundeBisEnde(tester);
          expect(truhen3, 6, reason: 'Runde 3 läuft noch in Klasse 1 (6 Truhen)');
          await schatzFertig(tester);
          erwarteStufenPille(
            tester,
            'Home nach drei Runden mit drei abgelaufenen Zeitfenstern',
            'Stufe 2',
            nicht: ['Stufe 1'],
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );
    },
  );
}

// ---- Texte und Muster -------------------------------------------------------

/// Name der Einstiegsstufe, wie das Kind ihn auf dem Home liest.
const String einstiegsStufe = 'Zählen bis 10';

/// Der Zähl-Auftrag des Mathe-Markts (Einstiegsstufe): Die Anzahl steht
/// nirgends im Satz.
const String zaehlSatz = 'Wie viele Äpfel hat der Stapel? Zähl sie!';

/// „a + b“ auf dem Band.
final RegExp plusMuster = RegExp(r'^(\d+)\s*\+\s*(\d+)$');

// ---- App, Home und Bildschirmfotos ------------------------------------------

/// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße
/// 800 × 1280 dp mit festen Startwerten und einem Kind in Stufe [klasse]
/// (vorbelegter Fortschritt über die Seam `progressController`, alles andere
/// leer); mit [stickerWeltStore] = frische Ablage ist es der erste Start mit
/// der Auswahl der Sticker-Welt. Über [controller] steht der Fortschritt der
/// App fest (AP5-12d: wie auf dem Gerät aus einer Datei geladen). Der
/// Home-Screen (oder die Auswahl davor) ist sichtbar.
Future<ProgressController> starteApp(
  WidgetTester tester, {
  int klasse = Lernstand.startStufe,
  StickerWeltStore? stickerWeltStore,
  ProgressController? controller,
  Size groesse = grossGeraet,
}) async {
  final app = controller ??
      ProgressController(
        initialState: ProgressState(lernstand: Lernstand(klasse: klasse)),
      );
  if (controller == null) addTearDown(app.dispose);
  stelleGroesseEin(tester, groesse);
  await tester.pumpWidget(
    LernolinoApp(
      soundBackend: RecordingSoundBackend(),
      progressController: app,
      stickerWeltStore: stickerWeltStore,
      schatzSeed: spielSeed,
      marktSeed: spielSeed,
      duellSeed: spielSeed,
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
  return app;
}

/// Startet die App wie auf dem Gerät (AP5-12d): `main()` lädt den Fortschritt
/// vor `runApp` aus der lokalen SQLite-Datei [datei]
/// (`ProgressController.ladenAusStore(DriftProgressStore…)`), die Wurzel ist
/// `LernolinoApp(progressController: …)`. Nur der Ablageort ist ein
/// Testverzeichnis. Nach einem Taskkill (Widget-Baum weg, nichts geschlossen)
/// liest der nächste Start die Datei neben der noch offenen alten
/// Verbindung – wie ein neuer Prozess nach dem Kill.
Future<ProgressController> starteAppVonDatei(
  WidgetTester tester,
  File datei, {
  required StickerWeltStore weltStore,
}) async {
  final store = DriftProgressStore.datei(datei);
  addTearDown(store.schliessen);
  final controller = await ProgressController.ladenAusStore(store);
  addTearDown(controller.dispose);
  return starteApp(tester, controller: controller, stickerWeltStore: weltStore);
}

/// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
Future<void> foto(WidgetTester tester, String name) async {
  await ladeBilder(tester);
  await bildschirmfoto(tester, name);
}

// ---- Eltern-Bereich ---------------------------------------------------------

/// Das Eltern-Sheet (Route über dem laufenden Screen).
Finder sheet() => find.byType(ElternBereichSheet);

/// [matching] innerhalb des Eltern-Sheets.
Finder imSheet(Finder matching) =>
    find.descendant(of: sheet(), matching: matching);

/// Die Karte des Rechen-Starts [start] („Vorschule“ / „Grundschule“).
Finder startKarte(RechenStart start) => find.byWidgetPredicate(
  (w) => w is ElternStartKarte && w.start == start,
);

/// Trägt die Karte des Rechen-Starts [start] den Ring (ist gewählt)?
bool gewaehlt(WidgetTester tester, RechenStart start) =>
    tester.widget<ElternStartKarte>(startKarte(start)).ausgewaehlt;

/// Öffnet den Eltern-Bereich wie ein Elternteil: langes Drücken auf den
/// Lautsprecher-Knopf der Kopfleiste öffnet seit Issue #85 AP2 zuerst die
/// Erwachsenen-Sperre; nach bestandener Sperre ist das Sheet offen.
Future<void> oeffneElternbereich(WidgetTester tester) async {
  expect(
    sheet(),
    findsNothing,
    reason: 'Vor dem langen Drücken ist kein Eltern-Sheet offen.',
  );
  await tester.longPress(find.byKey(tonKnopf).hitTestable());
  await bestaetigeErwachsenenSperre(tester);
  expect(
    sheet(),
    findsOneWidget,
    reason:
        'Langes Drücken auf den Lautsprecher öffnet nach bestandener '
        'Erwachsenen-Sperre den Eltern-Bereich.',
  );
}

/// Schließt das Sheet wie ein Elternteil: Tipp neben das Sheet (oben auf
/// den abgedunkelten Screen).
Future<void> schliesseElternbereich(WidgetTester tester) async {
  await tester.tapAt(const Offset(30, 40));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  expect(
    sheet(),
    findsNothing,
    reason: 'Tipp neben das Sheet schließt den Eltern-Bereich.',
  );
}

/// Die Farbe am Bildschirmpunkt [punkt] (logische Koordinaten) – das, was
/// dort zu sehen ist (Muster `captureImage` aus flutter_test).
Future<Color> farbeAmPunkt(WidgetTester tester, Offset punkt) async {
  final wurzel = tester.binding.renderViews.first;
  final ebene = wurzel.debugLayer! as OffsetLayer;
  final farbe = await tester.runAsync(() async {
    final image = await ebene.toImage(wurzel.paintBounds);
    try {
      final bytes = await image.toByteData();
      final massstab =
          image.width /
          (tester.view.physicalSize.width / tester.view.devicePixelRatio);
      final x = (punkt.dx * massstab).floor().clamp(0, image.width - 1);
      final y = (punkt.dy * massstab).floor().clamp(0, image.height - 1);
      final i = (y * image.width + x) * 4;
      return Color.fromARGB(
        bytes!.getUint8(i + 3),
        bytes.getUint8(i),
        bytes.getUint8(i + 1),
        bytes.getUint8(i + 2),
      );
    } finally {
      image.dispose();
    }
  });
  return farbe!;
}

/// Farbabweichung (größter Kanalunterschied).
int farbAbstand(Color a, Color b) {
  final ar = a.toARGB32();
  final br = b.toARGB32();
  return <int>[
    ((ar >> 16) & 0xFF) - ((br >> 16) & 0xFF),
    ((ar >> 8) & 0xFF) - ((br >> 8) & 0xFF),
    (ar & 0xFF) - (br & 0xFF),
  ].map((d) => d.abs()).reduce((x, y) => x > y ? x : y);
}

/// Prüft, dass an [punkt] die Farbe [ziel] zu sehen ist.
Future<void> erwarteFarbe(
  WidgetTester tester,
  Offset punkt,
  Color ziel, {
  required String was,
}) async {
  final c = await farbeAmPunkt(tester, punkt);
  expect(
    farbAbstand(c, ziel),
    lessThanOrEqualTo(10),
    reason: '$was bei $punkt zeigt $c, erwartet $ziel.',
  );
}

/// Die Karte des Rechen-Starts [start] trägt sichtbar den Ring (5 dp) in
/// [ringFarbe]: oben an der Mitte ihrer Oberkante und links an der Mitte
/// ihrer linken Kante.
Future<void> erwarteRing(
  WidgetTester tester,
  RechenStart start,
  Color ringFarbe,
) async {
  final r = tester.getRect(startKarte(start));
  final name = ElternStartKarte.titel(start);
  await erwarteFarbe(
    tester,
    Offset(r.center.dx, r.top - 3),
    ringFarbe,
    was: 'Ring der Karte „$name“ oben',
  );
  await erwarteFarbe(
    tester,
    Offset(r.left - 3, r.center.dy),
    ringFarbe,
    was: 'Ring der Karte „$name“ links',
  );
}

/// Die Karte des Rechen-Starts [start] trägt keinen Ring: Direkt über ihrer
/// Oberkante und direkt links neben ihr ist das weiße Sheet zu sehen.
Future<void> erwarteKeinRing(WidgetTester tester, RechenStart start) async {
  final r = tester.getRect(startKarte(start));
  final name = ElternStartKarte.titel(start);
  await erwarteFarbe(
    tester,
    Offset(r.center.dx, r.top - 3),
    BilderbuchFarben.karte,
    was: 'Über der Karte „$name“ (kein Ring)',
  );
  await erwarteFarbe(
    tester,
    Offset(r.left - 3, r.center.dy),
    BilderbuchFarben.karte,
    was: 'Links neben der Karte „$name“ (kein Ring)',
  );
}

/// Der Text der Stufen-Pille der Kopfleiste („Stufe N“ / „Zählen bis 10“).
Finder stufenPille(String text) =>
    find.descendant(of: find.byType(Kopfleiste), matching: find.text(text));

/// Liest die Stufen-Pille auf dem Home wie ein Kind: Sie zeigt [text] – und
/// keines der [nicht] genannten.
void erwarteStufenPille(
  WidgetTester tester,
  String wo,
  String text, {
  List<String> nicht = const <String>[],
}) {
  expect(find.byType(HomeScreen), findsOneWidget, reason: '$wo: Home');
  expect(
    find.byType(Kopfleiste),
    findsOneWidget,
    reason: '$wo: genau eine sichtbare Kopfleiste (die des Homes)',
  );
  expect(
    stufenPille(text),
    findsOneWidget,
    reason: '$wo: Die Stufen-Pille zeigt „$text“',
  );
  for (final alt in nicht) {
    expect(
      stufenPille(alt),
      findsNothing,
      reason: '$wo: Die Stufen-Pille zeigt nicht „$alt“',
    );
  }
}

/// Lässt [sekunden] verstreichen (fake, in Schritten von einer Sekunde).
Future<void> warte(WidgetTester tester, double sekunden) async {
  final schritte = sekunden.ceil();
  for (var i = 0; i < schritte; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
}

// ---- Schatzsuche ------------------------------------------------------------

/// Die Zahlen auf den Antwort-Kristallen, wie sie dastehen: (Index, Zahl).
List<(int, int)> kristallZahlen(WidgetTester tester) {
  final liste = <(int, int)>[];
  for (var i = 0; i < 6; i++) {
    final kristall = imSchatz(find.byKey(SchatzKeys.antwort(i)));
    if (kristall.evaluate().isEmpty) break;
    final text = tester
        .widgetList<Text>(find.descendant(of: kristall, matching: find.byType(Text)))
        .map((t) => t.data ?? '')
        .firstWhere(RegExp(r'^\d+$').hasMatch, orElse: () => '');
    if (text.isEmpty) break;
    liste.add((i, int.parse(text)));
  }
  return liste;
}

/// Tippt wie ein Kind daneben: die Aufgabe vom Band rechnen, einen Kristall
/// mit einer anderen Zahl antippen. Dieselbe Aufgabe bleibt gestellt.
///
/// Seit Issue 86 zählt jede falsche Option pro Aufgabe nur einmal als Fehler:
/// Für einen weiteren echten Fehler an derselben Aufgabe tippt [andere] den
/// wievielten falschen Kristallen (0 = der erste) – ein wiederholter Tipp auf
/// dieselbe Option meldet nichts mehr.
Future<void> tippeSchatzDaneben(WidgetTester tester, {int andere = 0}) async {
  final ergebnis = rechneSchatz(tester);
  final daneben = kristallZahlen(tester)
      .where((k) => k.$2 != ergebnis)
      .skip(andere)
      .toList();
  expect(
    daneben,
    isNotEmpty,
    reason: 'Es gibt einen ${andere + 1}. falschen Kristall (andere Zahl als '
        '$ergebnis) – gefunden: '
        '${kristallZahlen(tester).map((k) => k.$2).toList()}',
  );
  await tester.tap(kristallTouch(daneben.first.$1).hitTestable());
  await tester.pump(const Duration(milliseconds: 300));
}

/// Spielt die stehende Truhe wie ein Kind: Band lesen, selbst ausrechnen, den
/// Kristall mit dem Ergebnis antippen, den Lauf zur nächsten Truhe (5 s)
/// verstreichen lassen.
Future<void> loeseStationVomBildschirm(WidgetTester tester) async {
  final ergebnis = rechneSchatz(tester);
  final treffer = kristallZahlen(tester).where((k) => k.$2 == ergebnis).toList();
  expect(
    treffer,
    isNotEmpty,
    reason: 'Das Ergebnis $ergebnis steht auf einem Kristall – gefunden: '
        '${kristallZahlen(tester).map((k) => k.$2).toList()}',
  );
  await tester.tap(kristallTouch(treffer.first.$1).hitTestable());
  await tester.pump(const Duration(milliseconds: 150));
  await tester.pump(const Duration(milliseconds: 50));
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

/// Spielt die Runde zu Ende und liest dabei jede Aufgabe vom Bildschirm:
/// [pruefe] bekommt den Zauberspruch und die Zahlen auf den Kristallen. Gibt
/// die Zahl der geöffneten Truhen zurück; das Rundenende steht.
Future<int> spieleSchatzrundeVomBildschirm(
  WidgetTester tester, {
  required void Function(String spruch, List<(int, int)> kristalle) pruefe,
  String? fotoErsteAufgabe,
}) async {
  var truhen = 0;
  for (var i = 0; i < 14 && schatzRundenEnde().evaluate().isEmpty; i++) {
    expect(
      zauberspruch(),
      findsOneWidget,
      reason: 'Die nächste Aufgabe steht auf dem Band (Truhe ${truhen + 1})',
    );
    final kristalle = kristallZahlen(tester);
    pruefe(zauberspruchVon(tester), kristalle);
    if (truhen == 0 && fotoErsteAufgabe != null) await foto(tester, fotoErsteAufgabe);
    await loeseStationVomBildschirm(tester);
    truhen++;
    await tester.pump(const Duration(milliseconds: 1600));
  }
  expect(
    schatzRundenEnde().hitTestable(),
    findsOneWidget,
    reason: 'Rundenende nach der letzten Truhe',
  );
  expect(find.text('Runde geschafft!'), findsOneWidget);
  return truhen;
}

/// Prüft eine Aufgabe der Einstiegsstufe „Zählen und Plus bis 10“: Der
/// Zauberspruch ist „a + b“ mit Ergebnis höchstens 10, alle Zahlen auf den
/// Kristallen liegen im Zahlenraum bis 10 und das Ergebnis ist dabei.
void pruefePlusBis10(String spruch, List<(int, int)> kristalle) {
  final m = plusMuster.firstMatch(spruch);
  expect(
    m,
    isNotNull,
    reason: 'Eine Aufgabe der Einstiegsstufe ist „a + b“ – gelesen: „$spruch“',
  );
  final a = int.parse(m!.group(1)!);
  final b = int.parse(m.group(2)!);
  expect(
    a + b,
    lessThanOrEqualTo(10),
    reason: 'Plus bis 10: „$spruch“',
  );
  final zahlen = kristalle.map((k) => k.$2).toList();
  expect(zahlen, isNotEmpty, reason: 'Antwort-Kristalle mit Zahlen – „$spruch“');
  for (final zahl in zahlen) {
    expect(
      zahl,
      inInclusiveRange(0, 10),
      reason: 'Zahlenraum der Einstiegsstufe (bis 10): „$spruch“ – Kristalle $zahlen',
    );
  }
  expect(zahlen, contains(a + b), reason: 'Das Ergebnis steht auf einem Kristall – „$spruch“');
}

/// Verlässt die laufende Schatzsuche über den Zurück-Knopf der Kopfleiste.
Future<void> schatzZurueckLaufend(WidgetTester tester) async {
  expect(
    imSchatz(key('touch-zurueck')).hitTestable(),
    findsOneWidget,
    reason: 'Zurück-Knopf der laufenden Schatzsuche',
  );
  await tester.tap(imSchatz(key('touch-zurueck')).hitTestable());
  await warteBisWeg(tester, schatz());
  erwarteHomeScreen(tester);
}

/// Das Kind tippt nicht: wartet, bis das Zeitfenster der aktuellen Truhe
/// abläuft und neu startet – erkennbar am Glühen der Truhe, das beim Neustart
/// des Fensters auf voll zurückspringt (`warteBisZeitfensterNeu`). Seit
/// Issue #2 steht dabei kein Hinweis „Fast! Probier es nochmal.“ (der Helfer
/// prüft das nach jedem Ablauf). Gibt die Zahl der verstrichenen Sekunden
/// zurück.
Future<int> warteBisFackelAus(WidgetTester tester) async =>
    (await warteBisZeitfensterNeu(tester)).inSeconds;

// ---- Rechen-Duell -----------------------------------------------------------

/// Verliert die laufende Duell-Aufgabe durch einen falschen Tipp (seit AP3
/// holt Funki den Stern, dargestellt wie nach Time-out) und wartet, bis die
/// nächste Aufgabe steht.
Future<void> verliereDuellAufgabe(WidgetTester tester) async {
  await tippeDuellFalsch(tester);
  await tester.pump(const Duration(milliseconds: 1500));
  expect(
    duellSpruch(),
    findsOneWidget,
    reason: 'Nach der verlorenen Aufgabe steht die nächste auf dem Band',
  );
}

// ---- Mathe-Markt ------------------------------------------------------------

/// Verlässt den laufenden Mathe-Markt über den Zurück-Knopf der Kopfleiste.
Future<void> marktZurueckLaufend(WidgetTester tester) async {
  expect(
    imMarkt(key('touch-zurueck')).hitTestable(),
    findsOneWidget,
    reason: 'Zurück-Knopf des laufenden Mathe-Markts',
  );
  await tester.tap(imMarkt(key('touch-zurueck')).hitTestable());
  await warteBisWeg(tester, markt());
  erwarteHomeScreen(tester);
}

/// Zahlt wie ein Kind daneben: Der Kunden-Auftrag nennt zwei Waren, das Kind
/// legt die Summe ihrer Preisschilder **plus [daneben] €** hin und kassiert.
/// Der Betrag bleibt auf dem Tisch liegen (der Auftrag ist nicht gelöst).
/// Vorher räumt „Zurück“ den Tisch – seit Issue 86 zählt jede falsche Summe
/// pro Auftrag nur einmal, ein weiterer echter Fehler braucht eine andere
/// falsche Summe (anderes [daneben]).
Future<void> bezahleDaneben(WidgetTester tester, {int daneben = 1}) async {
  final satz = marktSatzVon(tester);
  final m = kundenSatz.firstMatch(satz);
  expect(
    m,
    isNotNull,
    reason: 'Der erste Auftrag ist ein Kunden-Auftrag – gelesen: „$satz“',
  );
  final summe =
      preisDerWare(tester, m!.group(2)!) + preisDerWare(tester, m.group(4)!);
  await tester.tap(find.byKey(MarktKeys.zuruecklegen).hitTestable());
  await tester.pump(const Duration(milliseconds: 100));
  await legeBetragHin(tester, summe + daneben);
  await tippeBezahlen(tester);
  await tester.pump(const Duration(milliseconds: 300));
}

/// Die Äpfel auf dem Stapel des Zähl-Auftrags, wie das Kind sie zählt: die
/// Apfel-Bilder der Stapel-Karte.
int aepfelAufDemStapel(WidgetTester tester) => find
    .descendant(
      of: imMarkt(find.byKey(MarktKeys.stapelA)),
      matching: find.byWidgetPredicate(
        (w) => w is Image && assetVon(w) == BilderbuchAssets.apfel,
      ),
    )
    .evaluate()
    .length;

/// Löst den stehenden Auftrag der Einstiegsstufe wie ein Kind und lässt das
/// kurze Lob verstreichen. Gibt `true` zurück, wenn es ein Zähl-Auftrag war.
Future<bool> loeseMarktAuftragEinstieg(WidgetTester tester) async {
  final satz = marktSatzVon(tester);
  if (satz == zaehlSatz) {
    // Zählen: Die Anzahl steht nirgends – das Kind zählt die Äpfel.
    expect(
      schildZahl(tester, MarktKeys.stapelA),
      '?',
      reason: 'Beim Zählen zeigt das Schild kein Zahl („?“)',
    );
    final anzahl = aepfelAufDemStapel(tester);
    expect(
      anzahl,
      inInclusiveRange(1, 10),
      reason: 'Der Stapel zeigt 1 bis 10 Äpfel',
    );
    final antworten = marktAntworten(tester);
    for (final antwort in antworten) {
      expect(
        antwort.$2,
        inInclusiveRange(0, 10),
        reason: 'Antwort-Blasen im Zahlenraum der Einstiegsstufe (bis 10)',
      );
    }
    final blase = antworten.where((a) => a.$2 == anzahl).toList();
    expect(
      blase,
      isNotEmpty,
      reason: 'Die gezählte Anzahl $anzahl steht auf einer Antwort-Blase – '
          'Blasen: ${antworten.map((a) => a.$2).toList()}',
    );
    await tester.tap(marktAntwort(blase.first.$1).hitTestable());
  } else {
    // Kunde: zwei Waren aus dem Satz, Preise von den Schildern lesen.
    final m = kundenSatz.firstMatch(satz);
    expect(
      m,
      isNotNull,
      reason: 'Ein Auftrag der Einstiegsstufe ist Zählen oder Kunde – '
          'gelesen: „$satz“',
    );
    final summe =
        preisDerWare(tester, m!.group(2)!) + preisDerWare(tester, m.group(4)!);
    expect(
      summe,
      inInclusiveRange(1, 10),
      reason: 'Plus bis 10: Der Kunde zahlt höchstens 10 € („$satz“)',
    );
    await legeBetragHin(tester, summe);
    await tippeBezahlen(tester);
  }
  await tester.pump(const Duration(milliseconds: 120));
  expect(
    find.text('Super! Die Kasse klingelt!').hitTestable(),
    findsOneWidget,
    reason: 'Der gelöste Auftrag wird gefeiert (Lob-Zeile)',
  );
  await tester.pump(const Duration(milliseconds: 1900));
  return satz == zaehlSatz;
}

/// Spielt die Markt-Runde der Einstiegsstufe zu Ende (das Rundenende steht).
/// Gibt zurück: (Aufträge, davon Zähl-Aufträge).
Future<(int, int)> spieleMarktrundeEinstieg(WidgetTester tester) async {
  var auftraege = 0;
  var gezaehlt = 0;
  for (var i = 0; i < 12 && marktRundenEnde().evaluate().isEmpty; i++) {
    expect(marktSpruch(), findsOneWidget, reason: 'Der nächste Auftrag');
    final fotografieren = auftraege > 0 && marktSatzVon(tester) == zaehlSatz && gezaehlt == 0;
    if (fotografieren) await foto(tester, 'ap37-ap5-markt-zaehlen');
    if (await loeseMarktAuftragEinstieg(tester)) gezaehlt++;
    auftraege++;
  }
  await tester.pump(const Duration(milliseconds: 300));
  expect(
    marktRundenEnde().hitTestable(),
    findsOneWidget,
    reason: 'Rundenende nach den Aufträgen',
  );
  return (auftraege, gezaehlt);
}
