import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';

import '../golden/golden_helfer.dart' show ladeBilderbuchSchriften;
import 'abnahme_helfer.dart' show erwarteHomeScreen;
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP1 (Issue 8 „Schwierigkeit springt schnell – bis ‚62 − 35‘“):
/// Aufstieg erst nach 16 richtigen der letzten 20; Abstieg unverändert.
///
/// Akzeptanzkriterien der Spezifikation:
///
/// 1. „Aufstieg erst nach 16 richtigen der letzten 20: Ein Abnahmetest
///    belegt, dass 15 richtige in Folge (und damit auch 8 von 10 nach alter
///    Regel) nicht aufsteigen und die 16. richtige den Aufstieg auslöst;
///    `fensterLaenge` ist 20, `aufstiegsSchwelle` ist 16.“
/// 2. „Die Abstiegsregel ist unverändert (Schwelle und Logik wie vor der
///    Änderung): Ein Abnahmetest belegt den Abstieg nach der bisherigen
///    Schwelle im 20er-Fenster.“
///
/// Gespielt wie ein Kind es erlebt: die echte App-Wurzel aus `main.dart`
/// (800 × 1280 dp, fester Startwert), Karte „Rechen-Duell“ oder „Schatzsuche“
/// antippen, die Aufgabe auf dem Band **lesen und selbst ausrechnen**, die
/// richtige Blase bzw. den richtigen Kristall antippen, daneben tippen,
/// „Zurück“ oder „Fertig“ – und auf dem Home **lesen, was die Stufen-Pille
/// zeigt**. Der Test zählt selbst mit (jede richtige, jede falsche Antwort)
/// und liest die Zahlen der Duell-Aufgaben vom Band (Zahlenraum 20 = Klasse 1,
/// Zahlenraum 100 = Klasse 2). Nur das Antwortfenster des Abstiegs-Tests ist
/// vorbelegt (Seam `progressController`, wie in AP9-22b/AP2-3) – der Abstieg
/// selbst wird über den Bildschirm gespielt.
///
/// - **AP1-1 (15 in Folge, die 16. richtige):** Drei gewonnene Duelle sind
///   15 richtige Antworten in Folge. Nach jedem Duell zeigt der Home weiter
///   „Stufe 1“ – auch nach dem zweiten (10 von 10: nach alter Regel ≥ 8 von 10
///   wäre die Klasse schon gestiegen, die vierte Runde rechnete „62 − 35“).
///   Das vierte Duell rechnet weiter im Zahlenraum 20; seine erste richtige
///   Antwort ist die 16. → „Stufe 2“, und das fünfte Duell rechnet im
///   Zahlenraum 100.
/// - **AP1-2 (volles Fenster):** 5 falsche und 12 richtige Antworten (zwei
///   Schatzsuche-Runden), dann drei Truhen: 20 Antworten, 15 richtig → kein
///   Aufstieg. Die 21. Antwort richtig lässt die älteste (falsche) aus dem
///   Fenster fallen: 16 von 20 → Aufstieg. Das Fenster gleitet bei 20.
/// - **AP1-3 (Abstieg unverändert):** Kind in „Stufe 3“ mit 19 Antworten im
///   Fenster (15 richtig, 4 falsch): drei falsche Tipps im Duell in Folge →
///   „Stufe 2“, Fenster leer, Zähler 0; zwei weitere falsche → weiter
///   „Stufe 2“; erst der dritte neue Fehler → „Stufe 1“. Die Schwelle 3 und
///   die Logik (eine Stufe, Zähler zurück) sind die von vor der Änderung –
///   jetzt im 20er-Fenster.
///
/// Zeit ist fake (Ticker der Spiele über `tester.pump`). Die Schriften
/// Fredoka und Nunito werden geladen, damit Text und Ziffern auf den
/// Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Logische Portrait-Größe des Lenovo M10 Plus.
  const Size zielGroesse = grossGeraet;

  /// Startet die echte App-Wurzel mit einem Kind im Lernstand [lernstand]
  /// (alles andere leer) – frischer Start oder mit vorbelegtem Fenster.
  Future<ProgressController> starteApp(
    WidgetTester tester, {
    Lernstand lernstand = const Lernstand(),
  }) async {
    final controller = ProgressController(
      initialState: ProgressState(lernstand: lernstand),
    );
    addTearDown(controller.dispose);
    await starteAppMitStand(tester, zielGroesse, controller);
    return controller;
  }

  /// Bildschirmfoto für den Owner (kein Kriterium).
  Future<void> foto(WidgetTester tester, String name) async {
    await ladeBilder(tester);
    await bildschirmfoto(tester, name);
  }

  /// Alle Zahlen eines Aufgabentexts („7 + 8“ → [7, 8]).
  List<int> zahlenIn(String text) =>
      RegExp(r'\d+')
          .allMatches(text)
          .map((m) => int.parse(m.group(0)!))
          .toList();

  // ---- Konstanten ----------------------------------------------------------

  test(
    'AP1-0 (Issue 8) Die Regel steht in lib/mathe/lernstand.dart: '
    'fensterLaenge 20, aufstiegsSchwelle 16, abstiegsSchwelle 3 (unverändert)',
    () {
      expect(Lernstand.fensterLaenge, 20);
      expect(Lernstand.aufstiegsSchwelle, 16);
      expect(Lernstand.abstiegsSchwelle, 3);
    },
  );

  // ---- Kriterium 1: Aufstieg erst nach 16 von 20 ----------------------------

  testWidgets('AP1-1 (800x1280 dp): 15 richtige in Folge (drei gewonnene Duelle) → Home '
      'zeigt nach jedem Duell weiter „Stufe 1“ (auch nach 10 von 10); das vierte '
      'Duell rechnet weiter im Zahlenraum 20; die 16. richtige Antwort → „Stufe 2“; '
      'das fünfte Duell rechnet im Zahlenraum 100', (tester) async {
    await starteApp(tester);
    erwarteKopfleiste(tester, wo: 'Home (frischer Start)', stufe: '1');

    // ---- Drei Duelle: 5 + 5 + 5 = 15 richtige Antworten in Folge ------
    for (var duellNr = 1; duellNr <= 3; duellNr++) {
      await oeffneDuell(tester);
      var aufgaben = 0;
      while (duellRundenEnde().evaluate().isEmpty) {
        // Klasse 1: „a + b“/„a − b“ im Zahlenraum 20.
        final spruch = duellSpruchVon(tester);
        expect(
          zahlenIn(spruch).every((zahl) => zahl <= 20),
          isTrue,
          reason: 'Duell $duellNr rechnet im Zahlenraum 20 („$spruch“)',
        );
        await loeseDuellFrage(tester);
        aufgaben++;
        if (aufgaben > 12) {
          fail('Das Duell wird nach 12 Aufgaben nicht beendet.');
        }
      }
      expect(aufgaben, 5, reason: 'Fünf richtige Antworten gewinnen das Duell');
      expect(
        find.text('Duell gewonnen!'),
        findsOneWidget,
        reason: 'Duell $duellNr gewonnen',
      );
      await duellFertig(tester);
      // Nach 5, 10 und 15 richtigen Antworten in Folge: keine Stufe höher.
      erwarteKopfleiste(
        tester,
        wo: 'Home nach Duell $duellNr (${duellNr * 5} richtige in Folge)',
        stufe: '1',
      );
      expect(
        find.descendant(
          of: find.byType(Kopfleiste),
          matching: find.text('Stufe 2'),
        ),
        findsNothing,
        reason:
            'Nach ${duellNr * 5} richtigen Antworten in Folge ist die Klasse '
            'nicht gestiegen (erst 16 von 20; nach alter Regel wären 8 von 10 '
            'nach Duell 2 gefallen)',
      );
    }
    await foto(tester, 'issue8-ap1-home-stufe-1-nach-15-richtigen');

    // ---- Viertes Duell: immer noch Klasse 1 ----------------------------
    await oeffneDuell(tester);
    final vierterSpruch = duellSpruchVon(tester);
    expect(
      zahlenIn(vierterSpruch).every((zahl) => zahl <= 20),
      isTrue,
      reason:
          'Das vierte Duell rechnet weiter im Zahlenraum 20 – keine Aufgabe '
          'wie „62 − 35“ nach 15 richtigen Antworten (gelesen: „$vierterSpruch“)',
    );
    await foto(tester, 'issue8-ap1-duell-viertes-zahlenraum-20');

    // Die 16. richtige Antwort in Folge: Jetzt steigt die Klasse.
    await loeseDuellFrage(tester);
    await duellZurueckLaufend(tester);
    erwarteKopfleiste(
      tester,
      wo: 'Home nach der 16. richtigen Antwort in Folge',
      stufe: '2',
    );
    await foto(tester, 'issue8-ap1-home-stufe-2-nach-16-richtigen');

    // ---- Fünftes Duell: Klasse 2 (Zahlenraum 100) ---------------------
    await oeffneDuell(tester);
    final fuenfterSpruch = duellSpruchVon(tester);
    expect(
      zahlenIn(fuenfterSpruch).any((zahl) => zahl > 20),
      isTrue,
      reason:
          'Das fünfte Duell rechnet in Klasse 2 (Zahlenraum 100) – gelesen: '
          '„$fuenfterSpruch“',
    );
    await foto(tester, 'issue8-ap1-duell-fuenftes-zahlenraum-100');
    await gewinneDuell(tester);
    await duellFertig(tester);
    // Nach dem Aufstieg ist das Fenster leer: fünf richtige Antworten im
    // fünften Duell heben die Klasse nicht erneut.
    erwarteKopfleiste(tester, wo: 'Home nach dem fünften Duell', stufe: '2');
    expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
  }, timeout: const Timeout(Duration(minutes: 8)));

  testWidgets(
    'AP1-2 (800x1280 dp): Volles Fenster – zwei Schatzsuche-Runden mit fünf '
    'falschen Tipps (12 richtig, 5 falsch), dann drei Truhen richtig: 15 von 20 → '
    'weiter „Stufe 1“; die nächste richtige Antwort (16 von 20, die älteste falsche '
    'fällt heraus) → „Stufe 2“',
    (tester) async {
      await starteApp(tester);
      erwarteKopfleiste(tester, wo: 'Home (frischer Start)', stufe: '1');

      // ---- Runde 1: an vier Truhen einmal daneben, dann richtig ------
      // 10 Antworten: 6 richtige, 4 falsche.
      await oeffneSchatzsuche(tester);
      await spieleTruhen(tester, truhen: 6, mitFehlversuch: 4);
      await schatzRundeBeenden(tester);
      erwarteKopfleiste(
        tester,
        wo: 'Home nach Runde 1 (6 richtig, 4 falsch)',
        stufe: '1',
      );

      // ---- Runde 2: an der ersten Truhe einmal daneben, dann richtig ----
      // 17 Antworten: 12 richtige, 5 falsche.
      await oeffneSchatzsuche(tester);
      await spieleTruhen(tester, truhen: 6, mitFehlversuch: 1);
      await schatzRundeBeenden(tester);
      erwarteKopfleiste(
        tester,
        wo: 'Home nach Runde 2 (12 richtig, 5 falsch)',
        stufe: '1',
      );

      // ---- Runde 3: drei Truhen richtig → 20 Antworten, 15 richtig ----
      // 15 richtige von 20 (volles Fenster) steigen nicht auf.
      await oeffneSchatzsuche(tester);
      await spieleTruhen(tester, truhen: 3);
      await schatzZurueckLaufend(tester);
      erwarteKopfleiste(
        tester,
        wo: 'Home nach 20 Antworten (15 richtig, 5 falsch)',
        stufe: '1',
      );
      await foto(tester, 'issue8-ap1-home-stufe-1-15-von-20');

      // ---- Runde 4: die nächste richtige Antwort → 16 von 20 ----------
      // Das Fenster ist voll; die älteste Antwort (falsch) fällt heraus,
      // 16 richtige bleiben: Aufstieg.
      await oeffneSchatzsuche(tester);
      await spieleTruhen(tester, truhen: 1);
      await schatzZurueckLaufend(tester);
      erwarteKopfleiste(
        tester,
        wo: 'Home nach der 21. Antwort (16 richtig von 20 im Fenster)',
        stufe: '2',
      );
      await foto(tester, 'issue8-ap1-home-stufe-2-16-von-20');
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );

  // ---- Kriterium 2: Abstieg unverändert im 20er-Fenster ---------------------

  testWidgets('AP1-3 (800x1280 dp): Abstieg unverändert – Kind in „Stufe 3“ mit 19 '
      'Antworten im Fenster (15 richtig, 4 falsch): im Duell dreimal daneben '
      'getippt → „Zurück“ → Home zeigt „Stufe 2“, das Fenster ist leer; zwei weitere '
      'falsche Tipps im Duell → weiter „Stufe 2“ (Zähler war zurückgesetzt); erst der '
      'dritte neue Fehler → „Stufe 1“', (tester) async {
    // 19 Antworten: 15 richtige, 4 falsche, die letzte richtig (kein Fehler in
    // Folge). Die Schwelle für den Aufstieg (16) ist nicht erreicht.
    const fenster = <bool>[
      false, true, true, true, true, //
      false, true, true, true, true, //
      false, true, true, true, true, //
      false, true, true, true,
    ];
    expect(fenster.where((r) => r).length, 15);
    expect(fenster.length, 19);
    final controller = await starteApp(
      tester,
      lernstand: const Lernstand(klasse: 3, fenster: fenster),
    );
    erwarteKopfleiste(tester, wo: 'Home vor dem Spielen', stufe: '3');

    // ---- Drei Fehler in Folge im Duell → eine Stufe hinunter ------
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
    erwarteKopfleiste(
      tester,
      wo: 'Home nach drei Fehlern in Folge im Duell',
      stufe: '2',
    );
    expect(
      find.descendant(
        of: find.byType(Kopfleiste),
        matching: find.text('Stufe 3'),
      ),
      findsNothing,
      reason: 'Der Abstieg ist sichtbar: nicht mehr „Stufe 3“',
    );
    // Gespeichert wie bisher: eine Stufe, Fenster leer, Zähler 0.
    expect(controller.state.klasse, 2, reason: 'Genau eine Stufe hinunter');
    expect(
      controller.state.lernstand.fenster,
      isEmpty,
      reason: 'Das Fenster wird wie bisher beim Abstieg geleert',
    );
    expect(controller.state.lernstand.fehlerInFolge, 0);
    await foto(tester, 'issue8-ap1-home-stufe-2-abstieg');

    // ---- Zwei weitere Fehler im selben Spiel: kein zweiter Abstieg --
    await oeffneDuell(tester);
    await verliereDuellAufgabe(tester);
    await verliereDuellAufgabe(tester);
    await duellZurueckLaufend(tester);
    erwarteKopfleiste(
      tester,
      wo: 'Home nach zwei weiteren Fehlern nach dem Abstieg',
      stufe: '2',
    );
    expect(controller.state.klasse, 2, reason: 'Zähler war nach dem Abstieg 0');
    expect(controller.state.lernstand.fehlerInFolge, 2);

    // ---- Der dritte neue Fehler in Folge senkt erneut ---------------
    await oeffneDuell(tester);
    await verliereDuellAufgabe(tester);
    await duellZurueckLaufend(tester);
    erwarteKopfleiste(
      tester,
      wo: 'Home nach drei neuen Fehlern in Folge im Duell',
      stufe: '1',
    );
    expect(controller.state.klasse, 1);
    expect(controller.state.lernstand.fehlerInFolge, 0);
    expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
  }, timeout: const Timeout(Duration(minutes: 8)));
}

// ---- Schatzsuche ------------------------------------------------------------

/// Die Zahlen auf den Antwort-Kristallen, wie sie dastehen: (Index, Zahl).
List<(int, int)> kristallZahlen(WidgetTester tester) {
  final liste = <(int, int)>[];
  for (var i = 0; i < 6; i++) {
    final kristall = imSchatz(find.byKey(SchatzKeys.antwort(i)));
    if (kristall.evaluate().isEmpty) break;
    final text = tester
        .widgetList<Text>(
          find.descendant(of: kristall, matching: find.byType(Text)),
        )
        .map((t) => t.data ?? '')
        .firstWhere(RegExp(r'^\d+$').hasMatch, orElse: () => '');
    if (text.isEmpty) break;
    liste.add((i, int.parse(text)));
  }
  return liste;
}

/// Tippt wie ein Kind daneben: die Aufgabe vom Band rechnen und einen
/// Kristall mit einer anderen Zahl antippen. Dieselbe Aufgabe bleibt gestellt
/// und zeigt den Hinweis „Fast! Probier es nochmal.“.
Future<void> tippeSchatzDaneben(WidgetTester tester) async {
  final ergebnis = rechneSchatz(tester);
  final daneben = kristallZahlen(tester)
      .where((k) => k.$2 != ergebnis)
      .toList();
  expect(
    daneben,
    isNotEmpty,
    reason:
        'Es gibt einen falschen Kristall (andere Zahl als $ergebnis) – '
        'gefunden: ${kristallZahlen(tester).map((k) => k.$2).toList()}',
  );
  final spruch = zauberspruchVon(tester);
  await tester.tap(kristallTouch(daneben.first.$1).hitTestable());
  await tester.pump(const Duration(milliseconds: 300));
  expect(
    imSchatz(find.byKey(SchatzKeys.hinweis)).hitTestable(),
    findsOneWidget,
    reason:
        'Nach dem daneben getippten Kristall steht der Hinweis „Fast! Probier '
        'es nochmal.“ – der Tipp wurde als falsch gesehen',
  );
  expect(
    zauberspruchVon(tester),
    spruch,
    reason: 'Nach dem falschen Tipp bleibt dieselbe Aufgabe gestellt',
  );
}

/// Spielt [truhen] Truhen der laufenden Runde wie ein Kind: Band lesen, selbst
/// ausrechnen, den richtigen Kristall antippen, den Lauf zur nächsten Truhe
/// verstreichen lassen. An den ersten [mitFehlversuch] Truhen tippt das Kind
/// vorher einmal daneben (Issue 86: derselbe falsche Kristall zählt je Aufgabe
/// nur einmal – ein Tipp genügt für einen echten Fehler).
Future<void> spieleTruhen(
  WidgetTester tester, {
  required int truhen,
  int mitFehlversuch = 0,
}) async {
  for (var truhe = 0; truhe < truhen; truhe++) {
    expect(
      zauberspruch(),
      findsOneWidget,
      reason: 'Die nächste Aufgabe steht auf dem Band (Truhe ${truhe + 1})',
    );
    expect(
      kristallTouch(0).hitTestable(),
      findsOneWidget,
      reason: 'Die Antwort-Kristalle sind greifbar (Truhe ${truhe + 1})',
    );
    if (truhe < mitFehlversuch) await tippeSchatzDaneben(tester);
    await loeseStation(tester);
  }
}

/// Das Rundenende einer zu Ende gespielten Runde: „Runde geschafft!“ steht,
/// dann „Fertig“ zurück zum Home (die Belohnung ist kassiert).
Future<void> schatzRundeBeenden(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 1600));
  expect(
    schatzRundenEnde().hitTestable(),
    findsOneWidget,
    reason: 'Rundenende nach der letzten Truhe',
  );
  expect(find.text('Runde geschafft!'), findsOneWidget);
  await schatzFertig(tester);
}

/// Verlässt die laufende Schatzsuche über den Zurück-Knopf der Kopfleiste.
Future<void> schatzZurueckLaufend(WidgetTester tester) async {
  expect(
    schatzRundenEnde(),
    findsNothing,
    reason: 'Die Runde läuft noch (kein Rundenende)',
  );
  expect(
    imSchatz(key('touch-zurueck')).hitTestable(),
    findsOneWidget,
    reason: 'Zurück-Knopf der laufenden Schatzsuche',
  );
  await tester.tap(imSchatz(key('touch-zurueck')).hitTestable());
  await warteBisWeg(tester, schatz());
  erwarteHomeScreen(tester);
}

/// Verliert die laufende Duell-Aufgabe durch einen falschen Tipp und wartet,
/// bis die nächste Aufgabe steht.
Future<void> verliereDuellAufgabe(WidgetTester tester) async {
  await tippeDuellFalsch(tester);
  await tester.pump(const Duration(milliseconds: 1500));
  expect(
    duellSpruch(),
    findsOneWidget,
    reason: 'Nach der verlorenen Aufgabe steht die nächste auf dem Band',
  );
}
