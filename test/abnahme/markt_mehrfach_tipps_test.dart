import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/widgets/hinweis_banner.dart';
import 'package:material_ui/material_ui.dart';

import '../golden/golden_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP1 (Issue 86 „Mehrfach-Tipps zählen nicht als Fehler“): Mathe-Markt.
///
/// Akzeptanzkriterien der Spezifikation (AP1):
///
/// 1. „Markt: Wiederholtes „Bezahlen“ mit unveränderter falscher Summe meldet
///    höchstens einen Fehler pro Aufgabe; Stufe und Sterne sinken durch die
///    Wiederholungen nicht.“
/// 2. „Markt: „Bezahlen“ bei leerem Tisch meldet keinen Fehler an den
///    Lernstand, zählt nicht als Versuch und zeigt das im Entwurf festgelegte
///    Hinweis-Feedback statt einer Fehlerreaktion.“
/// 3. „Markt: „Bezahlen“ mit einer geänderten, weiter falschen Summe meldet
///    einen neuen Fehler; eine bereits gezählte falsche Summe zählt bei
///    Rückkehr nicht erneut.“
/// 4. „Markt: Einzelne echte Fehlversuche zählen weiterhin; drei echte Fehler
///    mit verschiedenen falschen Summen senken weiterhin Stufe und Sterne wie
///    bisher.“
///
/// Gespielt wird wie ein Kind es erlebt: die echte App-Wurzel aus `main.dart`
/// (Home, Karte „Mathe-Markt“), Wizzys Auftrag lesen, die Preise von den
/// Schildern lesen, Geld auf den Tisch legen, „Bezahlen“ drücken – und dann
/// auf den Bildschirm sehen: Zeigt die Tisch-Karte ihre Fehlerreaktion (der
/// orangefarbene Hinweis „Fast! Zähl die Münzen nochmal.“), oder steht der
/// Hinweis im gelben Banner über dem Knopf („Schon probiert! Rechne noch
/// mal.“ / „Leg erst Geld auf den Tisch!“)? Danach die Runde zu Ende spielen,
/// die Sterne im Rundenende zählen, „Fertig“ und die Stufen-Pille auf dem
/// Home lesen („Stufe 2“ oder „Stufe 1“).
///
/// Was „ein Fehler“ heißt, liest der Test zusätzlich am Lernstand der App
/// (Hinweis der Spezifikation an die Rolle Test): `fehlerInFolge` ist der
/// Zähler, nach dessen drittem Fehler die Stufe sinkt. Er steht über den
/// Fortschritt der App (Seam `progressController`) fest – mehr wird nicht
/// ausgelesen. Die Runde hat fünf Aufträge (1 XP je gelöstem Auftrag); die
/// Sterne des Rundenendes folgen der Quote gelöst/Versuche: 5/6 → 2 Sterne,
/// 5/7 und 5/8 → 1 Stern, 5/5 → 3 Sterne. Würden die Wiederholungen oder
/// die Tipps auf den leeren Tisch weiterhin zählen, läge die Quote bei 5/8
/// oder darunter – sichtbar an weniger Sternen.
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern
/// auf den Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  const Timeout dauer = Timeout(Duration(minutes: 8));

  /// Das Hinweis-Banner (Typ und Key sind in beiden Spielen gleich); es hängt
  /// in einem `IgnorePointer`, daher ohne `hitTestable()`.
  final Finder banner = find.byType(HinweisBanner);
  final Finder bannerKey = find.byKey(HinweisBanner.schluessel);

  /// Die Fehlerreaktion der Tisch-Karte (der orangefarbene Hinweis).
  Finder tischHinweis() => imMarkt(find.byKey(MarktKeys.hinweis));

  /// Die Zeile der Tisch-Karte („Auf dem Tisch“), solange kein Hinweis steht.
  Finder tischZeile() => imMarkt(find.text(MarktTexte.tisch));

  /// Die Summe auf dem Tisch („0 €“), wie das Kind sie liest.
  String tischSumme(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(MarktKeys.summe)).data!;

  /// Liest die Stufen-Pille der Kopfleiste auf dem Home wie ein Kind.
  void erwarteStufe(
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
      find.descendant(of: find.byType(Kopfleiste), matching: find.text(text)),
      findsOneWidget,
      reason: '$wo: Die Stufen-Pille zeigt „$text“',
    );
    for (final alt in nicht) {
      expect(
        find.descendant(of: find.byType(Kopfleiste), matching: find.text(alt)),
        findsNothing,
        reason: '$wo: Die Stufen-Pille zeigt nicht „$alt“',
      );
    }
  }

  /// Startet die App mit einem Kind in „Stufe 2“ – nur von dort ist ein
  /// Abstieg auf dem Home sichtbar („Stufe 2“ → „Stufe 1“).
  Future<ProgressController> starteStufe2(WidgetTester tester) async {
    final controller = ProgressController(
      initialState: const ProgressState(lernstand: Lernstand(klasse: 2)),
    );
    addTearDown(controller.dispose);
    await starteAppMitStand(tester, grossGeraet, controller);
    erwarteStufe(tester, 'Home vor dem Spielen', 'Stufe 2', nicht: ['Stufe 1']);
    return controller;
  }

  /// Der Zielbetrag des Kunden-Auftrags, der gerade steht: die Preise der
  /// beiden Waren aus Wizzys Satz, von den Preisschildern gelesen.
  int kundenSumme(WidgetTester tester) {
    final satz = marktSatzVon(tester);
    final m = kundenSatz.firstMatch(satz);
    expect(
      m,
      isNotNull,
      reason: 'Der Auftrag ist ein Kunden-Auftrag mit Kasse – gelesen: „$satz“',
    );
    expect(
      find.byKey(MarktKeys.bezahlen).hitTestable(),
      findsOneWidget,
      reason: 'Der Auftrag hat eine Kasse („Bezahlen“)',
    );
    return preisDerWare(tester, m!.group(2)!) +
        preisDerWare(tester, m.group(4)!);
  }

  /// „Zurück“ räumt den Tisch ab – die Summe steht wieder auf „0 €“.
  Future<void> raeumeTisch(WidgetTester tester) async {
    await tester.tap(find.byKey(MarktKeys.zuruecklegen).hitTestable());
    await tester.pump(const Duration(milliseconds: 80));
    expect(tischSumme(tester), '0 €', reason: '„Zurück“ räumt den Tisch ab');
  }

  /// Legt [betrag] hin (der Tisch ist vorher leer) und drückt „Bezahlen“ –
  /// wie ein Kind, das daneben liegt. Der Betrag bleibt liegen.
  Future<void> legeHinUndBezahle(WidgetTester tester, int betrag) async {
    await raeumeTisch(tester);
    await legeBetragHin(tester, betrag);
    expect(
      tischSumme(tester),
      '$betrag €',
      reason: 'Der Betrag liegt sichtbar auf dem Tisch',
    );
    await tippeBezahlen(tester);
    await tester.pump(const Duration(milliseconds: 150));
  }

  /// Drückt „Bezahlen“ mit dem Geld, das schon liegt (Summe unverändert).
  Future<void> bezahleNochmal(WidgetTester tester) async {
    await tippeBezahlen(tester);
    await tester.pump(const Duration(milliseconds: 150));
  }

  /// Die gefüllten Sterne des Rundenendes (Stern-Grafik statt leerer Stern).
  int sterne(WidgetTester tester) => find
      .descendant(
        of: find.byType(RundenEndeScreen),
        matching: bildMitAsset(BilderbuchAssets.stern),
      )
      .evaluate()
      .length;

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> foto(WidgetTester tester, String name) async {
    await ladeBilder(tester);
    await bildschirmfoto(tester, name);
  }

  /// Der Fehlerzähler des Lernstands (0..2; nach dem Abstieg wieder 0).
  int fehlerInFolge(ProgressController controller) =>
      controller.state.lernstand.fehlerInFolge;

  // ---- K1 -------------------------------------------------------------------

  testWidgets(
    'AP1 K1: Dreimal „Bezahlen“ mit demselben falschen Geld – einmal die '
    'Fehlerreaktion, dann zweimal das Hinweis-Banner; die Runde endet mit '
    '2 Sternen, der Home zeigt weiter „Stufe 2“',
    (tester) async {
      final controller = await starteStufe2(tester);
      await oeffneMarkt(tester);
      final ziel = kundenSumme(tester);
      final falsch = ziel + 1;

      // Erster Tipp: ein echter Fehler – die Tisch-Karte reagiert wie bisher.
      await legeHinUndBezahle(tester, falsch);
      expect(
        tischHinweis(),
        findsOneWidget,
        reason: 'Neuer Fehler: die Tisch-Karte zeigt ihren Hinweis',
      );
      expect(
        find.text(MarktTexte.hinweis),
        findsOneWidget,
        reason: '„Fast! Zähl die Münzen nochmal.“ steht auf der Tisch-Karte',
      );
      expect(banner, findsNothing, reason: 'Beim ersten Fehler kein Banner');
      expect(fehlerInFolge(controller), 1, reason: 'Ein Fehler gemeldet');
      await foto(tester, 'ap1-markt-erster-fehler-tisch-karte');

      // Zweiter und dritter Druck – dasselbe Geld liegt noch: nur der
      // Hinweis, keine Fehlerreaktion, kein weiterer Fehler.
      for (var wiederholung = 2; wiederholung <= 3; wiederholung++) {
        await bezahleNochmal(tester);
        expect(
          tischSumme(tester),
          '$falsch €',
          reason: 'Wiederholung $wiederholung: die Summe ist unverändert',
        );
        expect(
          banner,
          findsOneWidget,
          reason: 'Wiederholung $wiederholung: das Hinweis-Banner erscheint',
        );
        expect(
          bannerKey,
          findsOneWidget,
          reason: 'Wiederholung $wiederholung: mit dem Key hinweis_banner',
        );
        expect(
          find.text(MarktTexte.hinweisWiederholt),
          findsOneWidget,
          reason: 'Wiederholung $wiederholung: „Schon probiert! Rechne noch '
              'mal.“',
        );
        expect(
          tischHinweis(),
          findsNothing,
          reason: 'Wiederholung $wiederholung: keine Fehlerreaktion der '
              'Tisch-Karte',
        );
        expect(
          tischZeile(),
          findsOneWidget,
          reason: 'Wiederholung $wiederholung: die Zeile „Auf dem Tisch“ '
              'steht statt des Hinweises',
        );
        if (wiederholung == 2) {
          await foto(tester, 'ap1-markt-wiederholt-banner');
        }
      }
      expect(
        fehlerInFolge(controller),
        1,
        reason: 'Nach drei Drücken genau ein Fehler statt drei',
      );
      expect(controller.klasse, 2, reason: 'Kein Abstieg durch Wiederholungen');
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');

      // Das Banner blendet nach 3 s von selbst aus.
      await tester.pump(const Duration(seconds: 4));
      expect(banner, findsNothing, reason: 'Das Banner ist ausgeblendet');

      // Das Kind rechnet neu und bezahlt richtig → Lob; die Runde wird
      // richtig zu Ende gespielt.
      await raeumeTisch(tester);
      await loeseMarktAuftrag(tester);
      final (xp, _) = await spieleMarktrundeBisEnde(tester);
      expect(xp, 5, reason: 'Fünf Aufträge gelöst');
      expect(
        sterne(tester),
        2,
        reason: '5 gelöste Aufträge, 1 gezählter Versuch (Quote 5/6) → '
            '2 Sterne; mit drei gezählten Versuchen (5/8) wäre es nur 1 Stern',
      );
      expect(find.bySemanticsLabel('2 von 3 Sternen'), findsOneWidget);
      await foto(tester, 'ap1-markt-rundenende-zwei-sterne');

      await marktFertig(tester);
      erwarteStufe(
        tester,
        'Home nach drei Drücken mit demselben falschen Geld',
        'Stufe 2',
        nicht: ['Stufe 1'],
      );
      await foto(tester, 'ap1-home-stufe-2-nach-wiederholungen');
      expect(tester.takeException(), isNull);
    },
    timeout: dauer,
  );

  // ---- K2 -------------------------------------------------------------------

  testWidgets(
    'AP1 K2: „Bezahlen“ bei leerem Tisch – Hinweis-Banner statt '
    'Fehlerreaktion, kein Versuch: die Runde endet mit 3 Sternen, der Home '
    'zeigt weiter „Stufe 2“',
    (tester) async {
      final controller = await starteStufe2(tester);
      await oeffneMarkt(tester);
      expect(tischSumme(tester), '0 €', reason: 'Der Tisch ist leer');
      kundenSumme(tester);

      // Dreimal „Bezahlen“ ohne Geld: jedes Mal der Hinweis im Banner, nie
      // die Fehlerreaktion.
      for (var tipp = 1; tipp <= 3; tipp++) {
        await tippeBezahlen(tester);
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          banner,
          findsOneWidget,
          reason: 'Tipp $tipp: das Hinweis-Banner erscheint',
        );
        expect(
          bannerKey,
          findsOneWidget,
          reason: 'Tipp $tipp: mit dem Key hinweis_banner',
        );
        expect(
          find.text(MarktTexte.hinweisLeererTisch),
          findsOneWidget,
          reason: 'Tipp $tipp: „Leg erst Geld auf den Tisch!“',
        );
        expect(
          find.byIcon(Icons.lightbulb),
          findsOneWidget,
          reason: 'Tipp $tipp: das Glühbirnen-Icon für Nichtleser',
        );
        expect(
          tischHinweis(),
          findsNothing,
          reason: 'Tipp $tipp: keine Fehlerreaktion der Tisch-Karte',
        );
        expect(
          tischZeile(),
          findsOneWidget,
          reason: 'Tipp $tipp: die Zeile „Auf dem Tisch“ bleibt stehen',
        );
        expect(tischSumme(tester), '0 €', reason: 'Tipp $tipp: Tisch leer');
        if (tipp == 1) await foto(tester, 'ap1-markt-leerer-tisch-banner');
      }
      expect(
        fehlerInFolge(controller),
        0,
        reason: 'Nichts an den Lernstand gemeldet',
      );
      expect(controller.klasse, 2);
      expect(
        find.byKey(MarktKeys.bezahlen).hitTestable(),
        findsOneWidget,
        reason: 'Der Knopf bleibt aktiv und tippt durch das Banner',
      );
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');

      // Das Banner blendet nach 3 s von selbst aus.
      await tester.pump(const Duration(seconds: 4));
      expect(banner, findsNothing, reason: 'Das Banner ist ausgeblendet');

      // Die Runde wird richtig zu Ende gespielt: kein einziger Versuch wurde
      // durch die drei Drücke gezählt – drei Sterne.
      final (xp, _) = await spieleMarktrundeBisEnde(tester);
      expect(xp, 5, reason: 'Fünf Aufträge gelöst');
      expect(
        sterne(tester),
        3,
        reason: '5 gelöste Aufträge, kein Fehlversuch → 3 Sterne; hätten die '
            'drei Drücke gezählt (5/8), wäre es nur 1 Stern',
      );
      expect(find.bySemanticsLabel('3 von 3 Sternen'), findsOneWidget);

      await marktFertig(tester);
      erwarteStufe(
        tester,
        'Home nach dreimal „Bezahlen“ mit leerem Tisch',
        'Stufe 2',
        nicht: ['Stufe 1'],
      );
      expect(fehlerInFolge(controller), 0);
      expect(tester.takeException(), isNull);
    },
    timeout: dauer,
  );

  // ---- K3 -------------------------------------------------------------------

  testWidgets(
    'AP1 K3: Geänderte falsche Summe ist ein neuer Fehler; Rückkehr zur '
    'ersten Summe zeigt nur das Hinweis-Banner – zwei Fehler, kein Abstieg: '
    'der Home zeigt weiter „Stufe 2“',
    (tester) async {
      final controller = await starteStufe2(tester);
      await oeffneMarkt(tester);
      final ziel = kundenSumme(tester);
      final falsch1 = ziel + 1;
      final falsch2 = ziel + 2;

      // Erste falsche Summe: ein Fehler.
      await legeHinUndBezahle(tester, falsch1);
      expect(tischHinweis(), findsOneWidget, reason: 'Erster Fehler');
      expect(banner, findsNothing);
      expect(fehlerInFolge(controller), 1);

      // Geändert – weiter falsch: ein neuer Fehler, wieder die Fehlerreaktion.
      await legeHinUndBezahle(tester, falsch2);
      expect(
        tischHinweis(),
        findsOneWidget,
        reason: 'Geänderte falsche Summe: wieder die Fehlerreaktion',
      );
      expect(
        banner,
        findsNothing,
        reason: 'Bei einer neuen falschen Summe kein Banner',
      );
      expect(
        fehlerInFolge(controller),
        2,
        reason: 'Zwei verschiedene falsche Summen → zwei Fehler',
      );

      // Rückkehr zur ersten Summe: bereits gezählt – nur der Hinweis.
      await legeHinUndBezahle(tester, falsch1);
      expect(
        banner,
        findsOneWidget,
        reason: 'Rückkehr zu einer gezählten Summe: Hinweis-Banner',
      );
      expect(
        find.text(MarktTexte.hinweisWiederholt),
        findsOneWidget,
        reason: '„Schon probiert! Rechne noch mal.“',
      );
      expect(
        tischHinweis(),
        findsNothing,
        reason: 'Rückkehr: keine Fehlerreaktion',
      );
      expect(
        fehlerInFolge(controller),
        2,
        reason: 'Weiterhin zwei Fehler – kein dritter, kein Abstieg',
      );
      expect(controller.klasse, 2);
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');

      // Richtig bezahlen, Runde zu Ende, „Fertig“ – die Stufe steht.
      await raeumeTisch(tester);
      await loeseMarktAuftrag(tester);
      await spieleMarktrundeBisEnde(tester);
      expect(
        sterne(tester),
        1,
        reason: '5 gelöste Aufträge, 2 gezählte Versuche (Quote 5/7) → 1 Stern',
      );
      await marktFertig(tester);
      erwarteStufe(
        tester,
        'Home nach zwei falschen Summen und der Rückkehr',
        'Stufe 2',
        nicht: ['Stufe 1'],
      );
      expect(tester.takeException(), isNull);
    },
    timeout: dauer,
  );

  // ---- K4 -------------------------------------------------------------------

  testWidgets(
    'AP1 K4: Drei echte Fehler mit drei verschiedenen falschen Summen – '
    'dreimal die Fehlerreaktion; das Rundenende zeigt 1 Stern, der Home '
    'zeigt „Stufe 1“',
    (tester) async {
      final controller = await starteStufe2(tester);
      await oeffneMarkt(tester);
      final ziel = kundenSumme(tester);
      final falsche = <int>[ziel + 1, ziel + 2, ziel + 3];

      for (var i = 0; i < 3; i++) {
        await legeHinUndBezahle(tester, falsche[i]);
        expect(
          tischHinweis(),
          findsOneWidget,
          reason: 'Fehler ${i + 1} (${falsche[i]} €): die Fehlerreaktion der '
              'Tisch-Karte wie bisher',
        );
        expect(
          banner,
          findsNothing,
          reason: 'Fehler ${i + 1}: kein Banner – ein echter neuer Fehler',
        );
        expect(
          fehlerInFolge(controller),
          i < 2 ? i + 1 : 0,
          reason: i < 2
              ? 'Fehler ${i + 1} von 3 gezählt'
              : 'Nach dem dritten Fehler ist der Zähler zurückgesetzt '
                  '(Abstieg)',
        );
        if (i == 2) await foto(tester, 'ap1-markt-dritter-echter-fehler');
      }
      expect(
        controller.klasse,
        1,
        reason: 'Abstieg nach drei echten Fehlern (Stufe 2 → Stufe 1) wie bisher',
      );
      expect(
        marktRundenEnde(),
        findsNothing,
        reason: 'Der Auftrag bleibt gestellt, die Runde läuft',
      );
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');

      // Die Runde wird zu Ende gespielt: drei gezählte Versuche → 1 Stern.
      await raeumeTisch(tester);
      await loeseMarktAuftrag(tester);
      await spieleMarktrundeBisEnde(tester);
      expect(
        sterne(tester),
        1,
        reason: '5 gelöste Aufträge, 3 gezählte Versuche (Quote 5/8) → 1 Stern '
            '– die Sterne sinken wie bisher',
      );
      expect(find.bySemanticsLabel('1 von 3 Sternen'), findsOneWidget);

      await marktFertig(tester);
      erwarteStufe(
        tester,
        'Home nach drei echten Fehlern im Mathe-Markt',
        'Stufe 1',
        nicht: ['Stufe 2'],
      );
      await foto(tester, 'ap1-home-stufe-1-drei-fehler');
      expect(tester.takeException(), isNull);
    },
    timeout: dauer,
  );
}
