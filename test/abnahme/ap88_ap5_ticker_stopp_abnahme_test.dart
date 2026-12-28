import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/core/pause/tick_zaehler.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/ui/round_end/round_end_view_data.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP5 (Issue #88 „Ticker in Markt und Duell beenden sich“).
///
/// Akzeptanzkriterien der Spezifikation:
/// 9.  „Nach Ende einer Duellrunde führt der Duell keine Tick-Callbacks mehr
///     aus.“
/// 10. „Nach Rundenende im Markt führt der Markt keine Tick-Callbacks mehr
///     aus.“
/// 11. „Im Hintergrund führen Markt und Duell keine Tick-Callbacks aus.“
///
/// Alle Tests starten die echte App-Wurzel (`LernolinoApp` aus `main.dart`)
/// in den Tablet-Zielgrößen (Fire HD 10: 600×960 dp, Lenovo M10 Plus:
/// 800×1280 dp), öffnen das Spiel über die Home-Karte und spielen es wie ein
/// Kind zu Ende: Blasen tippen, Münzen hinlegen, Bezahlen, „Nochmal“,
/// „Fertig“. Der Hintergrundwechsel läuft wie auf Android über die
/// Lifecycle-Kette (`inactive` → `hidden` → `paused`, 30 s, zurück über
/// `hidden` → `inactive` → `resumed`).
///
/// „Keine Tick-Callbacks“ ist am Bildschirm nicht zu sehen (Akku und Wärme
/// sind es, was das Issue meint) – die Spezifikation legt deshalb fest: „in
/// Tests über einen Tick-Zähler geprüft“. Der Zähler ist die Test-Seam
/// [TickZaehler] am State des jeweiligen Screens
/// (`tester.state(find.byType(DuellScreen)) as TickZaehler`): `tickAufrufe`
/// zählt jeden Aufruf des Ticker-Callbacks, auch einen, der das Spiel nicht
/// weiter treibt; `tickerAktiv` meldet, ob der Ticker noch Frames anfordert.
/// Gelesen wird nur dieser Zähler und das Sichtbare (Sterne, Blase, Lob-Band,
/// Rundenende) – keine inneren Felder der Runden.
///
/// Zur Vorstufe `inactive`: Flutter liefert in `inactive` noch Frames (erst
/// `hidden`/`paused` schaltet sie ab), die App pausiert aber schon dort. Ein
/// Ticker, der nur „stumm“ statt gestoppt wäre, würde in der Vorstufe also
/// weitergetickt und das Spiel sichtbar weiterlaufen – deshalb wird dort mit
/// echten Frames gepumpt; im eigentlichen Hintergrund (`paused`) liefert der
/// Testrahmen keine Frames mehr, dort prüft der Zähler den Zustand.
///
/// Ergänzt (Lauf zu PR #105, gleiche Kriterien): Die beiden Grenzfälle aus
/// Anforderung 8 („nach Rückkehr bzw. neuer Runde werden sie nur bei Bedarf
/// neu gestartet“) als Ablauf eines Kindes: (a) Rundenende → Home-Taste →
/// Rückkehr: der Ticker bleibt aus, erst „Nochmal“ tickt wieder (AP5-1b,
/// AP5-2b); (b) Home-Taste mitten im Feiern bzw. Lob unmittelbar vor dem
/// Rundenende: alles steht still, das Rundenende fällt nicht in den
/// Hintergrund, sondern kommt erst nach der Rückkehr und stoppt den Ticker
/// dann (AP5-3c, AP5-3d). Dazu das zweite Rundenende des Duells – die
/// Niederlage („Knapp!“): auch danach kein Tick-Callback mehr (AP5-1c).
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern auf
/// den gespeicherten Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Setzt den App-Lifecycle nach dem Test zuverlässig zurück auf `resumed`,
  /// damit nachfolgende Tests nie im Hintergrund starten.
  void resetLifecycle(WidgetTester tester) {
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
  }

  /// Startet die echte App-Wurzel in der Zielgröße [groesse] mit festem Seed
  /// (deterministische Aufgaben, Waren und Preise); der Home-Screen ist
  /// sichtbar.
  Future<void> starteApp(WidgetTester tester, Size groesse) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      LernolinoApp(
        key: UniqueKey(),
        schatzSeed: spielSeed,
        marktSeed: spielSeed,
        duellSeed: spielSeed,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
  }

  TickZaehler duellZaehler(WidgetTester tester) =>
      tester.state(duell()) as TickZaehler;

  TickZaehler marktZaehler(WidgetTester tester) =>
      tester.state(markt()) as TickZaehler;

  /// Dekodiert alle angezeigten Grafiken und speichert ein Bildschirmfoto
  /// nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> foto(WidgetTester tester, String name) async {
    await ladeBilder(tester);
    await bildschirmfoto(tester, name);
  }

  /// Lässt [gesamtdauer] in feinen, realistischen Frame-Schritten verstreichen
  /// (kein künstlicher Zeitsprung) – jeder Schritt ist ein Frame, sofern
  /// jemand einen anfordert.
  Future<void> lasseZeitVergehen(
    WidgetTester tester,
    Duration gesamtdauer, {
    Duration schritt = const Duration(milliseconds: 100),
  }) async {
    var restMs = gesamtdauer.inMilliseconds;
    final schrittMs = schritt.inMilliseconds;
    while (restMs > 0) {
      final jetzt = restMs < schrittMs ? restMs : schrittMs;
      await tester.pump(Duration(milliseconds: jetzt));
      restMs -= jetzt;
    }
  }

  /// Home-Taste wie auf Android: `inactive` (Vorstufe, Frames laufen noch) →
  /// Prüfung in der Vorstufe → `hidden` → `paused`.
  Future<void> androidInHintergrund(
    WidgetTester tester, {
    required Future<void> Function() inDerVorstufe,
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    await inDerVorstufe();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
  }

  /// Nach einer verlorenen Aufgabe (Funki freut sich, 1,4 s): feine Schritte,
  /// bis die nächste Aufgabe auf dem Band steht – dann wird sofort weiter
  /// gespielt, Funkis Uhr (8 s) läuft nicht ab.
  Future<void> warteAufNaechsteAufgabe(WidgetTester tester) async {
    for (var i = 0; i < 30 && duellSpruch().evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      duellSpruch(),
      findsOneWidget,
      reason: 'Nach der kurzen Darstellung steht die nächste Aufgabe',
    );
  }

  /// Rückkehr wie auf Android: `hidden` → `inactive` → `resumed`.
  Future<void> androidZurueck(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
  }

  /// Prüft am Sichtbaren, dass das Duell unverändert weiter steht: dieselbe
  /// Aufgabe auf dem Band, Funki überlegt, kein Stern, kein Rundenende.
  void erwarteDuellSteht(
    WidgetTester tester, {
    required String zeitpunkt,
    required String aufgabe,
  }) {
    expect(duell(), findsOneWidget, reason: '$zeitpunkt: Das Duell steht im Bild.');
    expect(
      duellSpruchVon(tester),
      aufgabe,
      reason: '$zeitpunkt: Es steht weiterhin dieselbe Aufgabe.',
    );
    expect(
      imDuell(find.byKey(DuellKeys.dracheDenkt)),
      findsOneWidget,
      reason: '$zeitpunkt: Funki überlegt noch – er hat nicht geantwortet.',
    );
    expect(
      imDuell(find.byKey(DuellKeys.dracheWahl)),
      findsNothing,
      reason: '$zeitpunkt: Funki hat seine Antwort-Blase nicht bekommen.',
    );
    expect(
      duellSterne(tester, DuellKeys.kindSterne),
      0,
      reason: '$zeitpunkt: Kein Stern für das Kind.',
    );
    expect(
      duellSterne(tester, DuellKeys.dracheSterne),
      0,
      reason: '$zeitpunkt: Kein Stern für Funki.',
    );
    expect(
      duellRundenEnde(),
      findsNothing,
      reason: '$zeitpunkt: Kein Rundenende.',
    );
  }

  /// Prüft am Sichtbaren, dass das Duell im Feiern nach dem fünften Stern
  /// steht: das Lob-Band statt des Spruch-Bands, fünf Sterne fürs Kind, kein
  /// Stern für Funki, kein Rundenende – das Feiern ist noch nicht aus.
  void erwarteDuellFeiert(WidgetTester tester, {required String zeitpunkt}) {
    expect(duell(), findsOneWidget, reason: '$zeitpunkt: Das Duell steht im Bild.');
    expect(
      imDuell(find.byKey(DuellKeys.lob)),
      findsOneWidget,
      reason: '$zeitpunkt: Das Lob-Band des Feierns steht.',
    );
    expect(
      find.text(DuellTexte.lob),
      findsOneWidget,
      reason: '$zeitpunkt: „${DuellTexte.lob}“ ist zu lesen.',
    );
    expect(
      duellSpruch(),
      findsNothing,
      reason: '$zeitpunkt: Keine neue Aufgabe – das Feiern ist noch nicht aus.',
    );
    expect(
      duellSterne(tester, DuellKeys.kindSterne),
      5,
      reason: '$zeitpunkt: Fünf Sterne für das Kind.',
    );
    expect(
      duellSterne(tester, DuellKeys.dracheSterne),
      0,
      reason: '$zeitpunkt: Kein Stern für Funki.',
    );
    expect(
      duellRundenEnde(),
      findsNothing,
      reason: '$zeitpunkt: Das Rundenende steht noch nicht – das Feiern steht '
          'still und ist nicht im Hintergrund ausgelaufen.',
    );
  }

  testWidgets(
    'AP5-1 (800x1280 dp, Kriterium 9): Duell über die Home-Karte starten → '
    'Ticker treibt Funkis Uhr → Kind löst fünf Aufgaben über die Blasen → '
    '„Duell gewonnen!“ → 30 s warten: kein Tick-Callback mehr, Ticker '
    'gestoppt, Rundenende bleibt → „Nochmal“: nur das neue Duell tickt → '
    'zurück → Home',
    (tester) async {
      await starteApp(tester, grossGeraet);
      await oeffneDuell(tester);
      final screen = duellZaehler(tester);
      expect(
        screen.tickerAktiv,
        isTrue,
        reason: 'Während des laufenden Duells fordert der Ticker Frames an.',
      );
      expect(screen.tickAufrufe, greaterThan(0));
      final vorSpiel = screen.tickAufrufe;
      await tester.pump(const Duration(seconds: 1));
      expect(
        screen.tickAufrufe,
        greaterThan(vorSpiel),
        reason: 'Der laufende Ticker treibt das Duell (Funkis Uhr) – '
            'der Zähler zählt wirklich',
      );
      await foto(tester, 'ap88-ap5-01-duell-laueft-800x1280');

      // Vier Aufgaben wie ein Kind lösen: Blase mit dem Ergebnis tippen, das
      // kurze Lob verstreichen lassen, die nächste Aufgabe steht.
      for (var stern = 1; stern < 5; stern++) {
        await loeseDuellFrage(tester);
        expect(
          duellSterne(tester, DuellKeys.kindSterne),
          stern,
          reason: 'Stern $stern geht an das Kind',
        );
        expect(
          duellRundenEnde(),
          findsNothing,
          reason: 'Nach Stern $stern läuft das Duell noch',
        );
        expect(duellSpruch(), findsOneWidget, reason: 'Die nächste Aufgabe steht');
      }

      // Fünfte Aufgabe: tippen und das Rundenende in feinen Schritten
      // erwarten – der Zähler wird sofort am Rundenende gelesen.
      final aufgabe = duellSpruchVon(tester);
      final antwort = rechneDuell(aufgabe);
      final blaseMit = blasen(tester).where((b) => b.$2 == antwort).toList();
      expect(
        blaseMit,
        hasLength(1),
        reason: 'Die Antwort $antwort steht genau einmal auf einer Blase – '
            'Blasen: ${blasen(tester).map((b) => b.$2).toList()}',
      );
      await tester.tap(blaseTouch(blaseMit.single.$1).hitTestable());
      for (var i = 0; i < 30 && duellRundenEnde().evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(
        duellRundenEnde(),
        findsOneWidget,
        reason: 'Nach dem fünften Stern endet die Duellrunde',
      );
      expect(find.text('Duell gewonnen!'), findsOneWidget);
      expect(duellSterne(tester, DuellKeys.kindSterne), 5);
      expect(duellSterne(tester, DuellKeys.dracheSterne), 0);

      // Kriterium 9: Nach Rundenende kein Tick-Callback mehr – trotz
      // beliebig langer Wartezeit.
      expect(
        screen.tickerAktiv,
        isFalse,
        reason: 'Mit dem Rundenende ist der Ticker gestoppt (fordert keine '
            'Frames mehr an)',
      );
      final vor = screen.tickAufrufe;
      await lasseZeitVergehen(tester, const Duration(seconds: 30));
      expect(
        screen.tickAufrufe,
        vor,
        reason: 'Nach Ende der Duellrunde führt der Duell keine Tick-Callbacks '
            'mehr aus (30 s gewartet)',
      );
      expect(screen.tickerAktiv, isFalse);
      expect(
        find.text('Duell gewonnen!'),
        findsOneWidget,
        reason: 'Das Rundenende bleibt stehen',
      );
      await foto(tester, 'ap88-ap5-02-duell-rundenende-800x1280');

      // „Nochmal“: Das neue Duell braucht seinen Ticker – nur das neue tickt,
      // das beendete bleibt stumm.
      await duellNochmal(tester);
      final neu = duellZaehler(tester);
      expect(neu, isNot(same(screen)), reason: '„Nochmal“ startet ein neues Duell');
      expect(
        neu.tickerAktiv,
        isTrue,
        reason: 'Die neue Runde startet den Ticker neu (nur bei Bedarf)',
      );
      final vorNeu = neu.tickAufrufe;
      await tester.pump(const Duration(seconds: 1));
      expect(
        neu.tickAufrufe,
        greaterThan(vorNeu),
        reason: 'Das neue Duell tickt wieder',
      );
      expect(
        screen.tickAufrufe,
        vor,
        reason: 'Das beendete Duell führt weiter keine Tick-Callbacks aus',
      );

      await duellZurueckLaufend(tester);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  testWidgets(
    'AP5-1c (600x960 dp, Kriterium 9, verlorene Runde): Duell über die '
    'Home-Karte starten → Kind tippt fünfmal daneben: Funki holt fünf Sterne → '
    '„Knapp!“ → 30 s warten: kein Tick-Callback mehr, Ticker gestoppt, '
    'Rundenende bleibt → „Fertig“ → Home',
    (tester) async {
      await starteApp(tester, kleinGeraet);
      await oeffneDuell(tester);
      final screen = duellZaehler(tester);
      expect(
        screen.tickerAktiv,
        isTrue,
        reason: 'Während des laufenden Duells fordert der Ticker Frames an.',
      );
      expect(screen.tickAufrufe, greaterThan(0));

      // Vier Fehltipps wie ein Kind: jede falsche Blase gibt Funki den Stern,
      // die kurze Darstellung verstreicht, die nächste Aufgabe steht.
      for (var stern = 1; stern < 5; stern++) {
        await tippeDuellFalsch(tester);
        expect(
          duellSterne(tester, DuellKeys.dracheSterne),
          stern,
          reason: 'Stern $stern geht an Funki',
        );
        await warteAufNaechsteAufgabe(tester);
        expect(
          duellRundenEnde(),
          findsNothing,
          reason: 'Nach Stern $stern läuft das Duell noch',
        );
      }

      // Fünfter Fehltipp: tippen und das Rundenende in feinen Schritten
      // erwarten – der Zähler wird sofort am Rundenende gelesen.
      final aufgabe = duellSpruchVon(tester);
      final richtig = rechneDuell(aufgabe);
      final falsche = blasen(tester).where((b) => b.$2 != richtig).toList();
      expect(falsche, isNotEmpty, reason: 'Es gibt Blasen mit falschen Zahlen');
      await tester.tap(blaseTouch(falsche.first.$1).hitTestable());
      for (var i = 0; i < 30 && duellRundenEnde().evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(
        duellRundenEnde(),
        findsOneWidget,
        reason: 'Nach Funkis fünftem Stern endet die Duellrunde',
      );
      expect(find.text(RundenEndeTexte.duellKnapp), findsOneWidget);
      expect(
        find.text(RundenEndeTexte.duellNiederlageZeile),
        findsOneWidget,
        reason: 'Die freundliche Niederlagen-Zeile des Rundenendes',
      );
      expect(find.text('Duell gewonnen!'), findsNothing);
      expect(duellSterne(tester, DuellKeys.dracheSterne), 5);
      expect(duellSterne(tester, DuellKeys.kindSterne), 0);

      // Kriterium 9 gilt für jedes Rundenende – auch die Niederlage: danach
      // kein Tick-Callback mehr, trotz beliebig langer Wartezeit.
      expect(
        screen.tickerAktiv,
        isFalse,
        reason: 'Mit dem Rundenende ist der Ticker gestoppt (fordert keine '
            'Frames mehr an)',
      );
      final vor = screen.tickAufrufe;
      await lasseZeitVergehen(tester, const Duration(seconds: 30));
      expect(
        screen.tickAufrufe,
        vor,
        reason: 'Nach Ende der verlorenen Duellrunde führt der Duell keine '
            'Tick-Callbacks mehr aus (30 s gewartet)',
      );
      expect(screen.tickerAktiv, isFalse);
      expect(
        find.text(RundenEndeTexte.duellKnapp),
        findsOneWidget,
        reason: 'Das Rundenende bleibt stehen',
      );

      await duellFertig(tester);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  testWidgets(
    'AP5-2 (600x960 dp, Kriterium 10): Markt über die Home-Karte starten → '
    'Ticker treibt das Lob → Kind löst alle Aufträge (Münzen, Blasen) → '
    'Rundenende „Runde geschafft!“ → 30 s warten: kein Tick-Callback mehr, '
    'Ticker gestoppt, Rundenende bleibt → „Nochmal“: der Ticker der neuen '
    'Runde läuft → Runde zu Ende → „Fertig“ → Home',
    (tester) async {
      await starteApp(tester, kleinGeraet);
      await oeffneMarkt(tester);
      final screen = marktZaehler(tester);
      expect(
        screen.tickerAktiv,
        isTrue,
        reason: 'Während der laufenden Markt-Runde fordert der Ticker Frames an.',
      );
      expect(screen.tickAufrufe, greaterThan(0));
      final vorSpiel = screen.tickAufrufe;
      await tester.pump(const Duration(seconds: 1));
      expect(
        screen.tickAufrufe,
        greaterThan(vorSpiel),
        reason: 'Der laufende Ticker treibt die Runde – der Zähler zählt wirklich',
      );
      await foto(tester, 'ap88-ap5-03-markt-laueft-600x960');

      // Aufträge wie ein Kind lösen, bis die Runde endet; das Lob des letzten
      // Auftrags in feinen Schritten auslaufen lassen – der Zähler wird sofort
      // am Rundenende gelesen.
      var auftraege = 0;
      while (marktRundenEnde().evaluate().isEmpty) {
        expect(
          marktSpruch(),
          findsOneWidget,
          reason: 'Der nächste Auftrag steht (Auftrag ${auftraege + 1})',
        );
        await loeseMarktAuftragBisLob(tester);
        auftraege++;
        for (var i = 0; i < 30 && marktRundenEnde().evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        if (auftraege > 12) fail('Die Markt-Runde endet nach 12 Aufträgen nicht.');
      }
      expect(auftraege, greaterThanOrEqualTo(3), reason: 'Eine Runde mit Aufträgen');
      expect(
        marktRundenEnde(),
        findsOneWidget,
        reason: 'Nach dem letzten Auftrag steht das Rundenende',
      );
      expect(find.text('Runde geschafft!'), findsOneWidget);

      // Kriterium 10: Nach Rundenende kein Tick-Callback mehr.
      expect(
        screen.tickerAktiv,
        isFalse,
        reason: 'Mit dem Rundenende ist der Ticker gestoppt (fordert keine '
            'Frames mehr an)',
      );
      final vor = screen.tickAufrufe;
      await lasseZeitVergehen(tester, const Duration(seconds: 30));
      expect(
        screen.tickAufrufe,
        vor,
        reason: 'Nach Rundenende führt der Markt keine Tick-Callbacks mehr aus '
            '(30 s gewartet)',
      );
      expect(screen.tickerAktiv, isFalse);
      expect(
        find.text('Runde geschafft!'),
        findsOneWidget,
        reason: 'Das Rundenende bleibt stehen',
      );
      await foto(tester, 'ap88-ap5-04-markt-rundenende-600x960');

      // „Nochmal“: eine frische Runde im selben Screen – der Ticker wird nur
      // für die neue Runde wieder gestartet.
      await tester.tap(find.byKey(const ValueKey<String>('markt-nochmal')));
      await tester.pump();
      expect(
        marktRundenEnde(),
        findsNothing,
        reason: 'Das Rundenende ist weg, der erste Auftrag der neuen Runde steht',
      );
      expect(
        screen.tickerAktiv,
        isTrue,
        reason: 'Die neue Runde startet den Ticker neu (nur bei Bedarf)',
      );
      final vorNeu = screen.tickAufrufe;
      await tester.pump(const Duration(seconds: 1));
      expect(
        screen.tickAufrufe,
        greaterThan(vorNeu),
        reason: 'Die neue Runde tickt wieder',
      );

      // Die neue Runde zu Ende spielen und über „Fertig“ zum Home.
      final (xp, muenzen) = await spieleMarktrundeBisEnde(tester);
      expect(xp, greaterThan(0));
      expect(muenzen, greaterThanOrEqualTo(0));
      expect(screen.tickerAktiv, isFalse, reason: 'Auch diese Runde stoppt den Ticker am Ende');
      await marktFertig(tester);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  testWidgets(
    'AP5-3a (800x1280 dp, Kriterium 11): Duell läuft → Home-Taste: in der '
    'Vorstufe `inactive` (noch Frames) 10 s lang kein Tick-Callback, Funki '
    'überlegt weiter → 30 s im Hintergrund: kein Tick-Callback → Rückkehr: '
    'Ticker läuft wieder, das Kind löst die Aufgabe → Stern → zurück → Home',
    (tester) async {
      resetLifecycle(tester);
      await starteApp(tester, grossGeraet);
      await oeffneDuell(tester);
      final screen = duellZaehler(tester);
      expect(screen.tickerAktiv, isTrue);
      expect(screen.tickAufrufe, greaterThan(0));
      // 2 s spielen: Funki (Klasse 1, Holz-Liga: 8 s) hat noch 6 s.
      await lasseZeitVergehen(tester, const Duration(seconds: 2));
      final aufgabe = duellSpruchVon(tester);
      erwarteDuellSteht(tester, zeitpunkt: '2 s in die erste Aufgabe', aufgabe: aufgabe);

      // Home-Taste. In der Vorstufe `inactive` liefert Flutter noch Frames –
      // ein nur stummer Ticker würde hier weitergetickt und Funki hätte nach
      // insgesamt 12 s (8 s + Puffer) geantwortet.
      await androidInHintergrund(
        tester,
        inDerVorstufe: () async {
          expect(
            screen.tickerAktiv,
            isFalse,
            reason: 'Schon in der Vorstufe des Hintergrundwechsels ist der Ticker gestoppt',
          );
          final vor = screen.tickAufrufe;
          await lasseZeitVergehen(tester, const Duration(seconds: 10));
          expect(
            screen.tickAufrufe,
            vor,
            reason: 'Im Hintergrund (Vorstufe inactive, Frames laufen noch) führt '
                'das Duell keine Tick-Callbacks aus',
          );
          erwarteDuellSteht(tester, zeitpunkt: 'Nach 10 s in der Vorstufe', aufgabe: aufgabe);
        },
      );

      // 30 s im eigentlichen Hintergrund (paused).
      final vor = screen.tickAufrufe;
      await lasseZeitVergehen(tester, const Duration(seconds: 30), schritt: const Duration(seconds: 1));
      expect(
        screen.tickAufrufe,
        vor,
        reason: 'Im Hintergrund führt das Duell keine Tick-Callbacks aus',
      );
      expect(screen.tickerAktiv, isFalse);
      erwarteDuellSteht(tester, zeitpunkt: 'Nach 30 s im Hintergrund', aufgabe: aufgabe);

      // Rückkehr: Der Ticker läuft wieder, das Duell an gleicher Stelle –
      // ohne Nachteil fürs Kind.
      await androidZurueck(tester);
      expect(screen.tickerAktiv, isTrue, reason: 'Nach Rückkehr läuft der Ticker wieder');
      final vorRueckkehr = screen.tickAufrufe;
      await tester.pump(const Duration(seconds: 1));
      expect(
        screen.tickAufrufe,
        greaterThan(vorRueckkehr),
        reason: 'Nach Rückkehr tickt das Duell wieder',
      );
      erwarteDuellSteht(tester, zeitpunkt: '1 s nach Rückkehr', aufgabe: aufgabe);
      expect(
        blaseTouch(0).hitTestable(),
        findsOneWidget,
        reason: 'Die Antwort-Blasen sind nach der Rückkehr bedienbar',
      );
      await foto(tester, 'ap88-ap5-05-duell-nach-hintergrund-800x1280');

      await loeseDuellFrage(tester);
      expect(
        duellSterne(tester, DuellKeys.kindSterne),
        1,
        reason: 'Das Kind löst die Aufgabe nach der Rückkehr – der Stern zählt',
      );
      expect(
        duellSterne(tester, DuellKeys.dracheSterne),
        0,
        reason: 'Funki hat keinen Stern aus der Hintergrundzeit',
      );

      await duellZurueckLaufend(tester);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  testWidgets(
    'AP5-3b (800x1280 dp, Kriterium 11): Markt läuft → Kind löst den ersten '
    'Auftrag, das Lob steht → Home-Taste: in der Vorstufe `inactive` (noch '
    'Frames) 10 s lang kein Tick-Callback, das Lob steht → 30 s im Hintergrund: '
    'kein Tick-Callback → Rückkehr: Ticker läuft, das Lob läuft nach seiner '
    'Restzeit aus, der nächste Auftrag steht → Runde zu Ende → „Fertig“ → Home',
    (tester) async {
      resetLifecycle(tester);
      await starteApp(tester, grossGeraet);
      await oeffneMarkt(tester);
      final screen = marktZaehler(tester);
      expect(screen.tickerAktiv, isTrue);
      expect(screen.tickAufrufe, greaterThan(0));
      final ersterSatz = marktSatzVon(tester);

      // Ersten Auftrag wie ein Kind lösen – das Lob (1,6 s) steht und wird vom
      // Ticker des Markts getrieben.
      await loeseMarktAuftragBisLob(tester);
      expect(find.text('Super! Die Kasse klingelt!').hitTestable(), findsOneWidget);

      // Home-Taste: In der Vorstufe `inactive` laufen noch Frames – ein nur
      // stummer Ticker hätte das Lob nach 1,6 s auslaufen lassen.
      await androidInHintergrund(
        tester,
        inDerVorstufe: () async {
          expect(
            screen.tickerAktiv,
            isFalse,
            reason: 'Schon in der Vorstufe des Hintergrundwechsels ist der Ticker gestoppt',
          );
          final vor = screen.tickAufrufe;
          await lasseZeitVergehen(tester, const Duration(seconds: 10));
          expect(
            screen.tickAufrufe,
            vor,
            reason: 'Im Hintergrund (Vorstufe inactive, Frames laufen noch) führt '
                'der Markt keine Tick-Callbacks aus',
          );
          expect(
            find.text('Super! Die Kasse klingelt!'),
            findsOneWidget,
            reason: 'Das Lob steht nach 10 s noch – die Runde steht still',
          );
          expect(
            marktRundenEnde(),
            findsNothing,
            reason: 'Kein Rundenende im Hintergrund',
          );
        },
      );

      // 30 s im eigentlichen Hintergrund (paused).
      final vor = screen.tickAufrufe;
      await lasseZeitVergehen(tester, const Duration(seconds: 30), schritt: const Duration(seconds: 1));
      expect(
        screen.tickAufrufe,
        vor,
        reason: 'Im Hintergrund führt der Markt keine Tick-Callbacks aus',
      );
      expect(screen.tickerAktiv, isFalse);
      expect(
        find.text('Super! Die Kasse klingelt!'),
        findsOneWidget,
        reason: 'Das Lob steht nach 30 s Hintergrund noch',
      );

      // Rückkehr: Der Ticker läuft wieder, das Lob läuft an gleicher Stelle
      // weiter – nach seiner Restzeit steht der nächste Auftrag.
      await androidZurueck(tester);
      expect(screen.tickerAktiv, isTrue, reason: 'Nach Rückkehr läuft der Ticker wieder');
      expect(
        find.text('Super! Die Kasse klingelt!'),
        findsOneWidget,
        reason: 'Unmittelbar nach Rückkehr steht das Lob noch',
      );
      await foto(tester, 'ap88-ap5-06-markt-lob-nach-hintergrund-800x1280');
      final vorRueckkehr = screen.tickAufrufe;
      await lasseZeitVergehen(tester, const Duration(milliseconds: 800));
      expect(
        screen.tickAufrufe,
        greaterThan(vorRueckkehr),
        reason: 'Nach Rückkehr tickt der Markt wieder',
      );
      expect(
        find.text('Super! Die Kasse klingelt!'),
        findsOneWidget,
        reason: 'Das Lob hat noch seine Restzeit (von 1,6 s waren 0,1 s verstrichen)',
      );
      await lasseZeitVergehen(tester, const Duration(seconds: 2));
      expect(
        find.text('Super! Die Kasse klingelt!'),
        findsNothing,
        reason: 'Nach der Restzeit ist das Lob verstrichen',
      );
      expect(
        marktSpruch(),
        findsOneWidget,
        reason: 'Der nächste Auftrag steht',
      );
      expect(
        marktSatzVon(tester),
        isNot(ersterSatz),
        reason: 'Es ist ein neuer Auftrag (nicht der gelöste)',
      );
      expect(marktRundenEnde(), findsNothing);

      // Die Runde normal zu Ende spielen und über „Fertig“ zum Home.
      final (xp, _) = await spieleMarktrundeBisEnde(tester);
      expect(xp, greaterThan(0));
      expect(screen.tickerAktiv, isFalse, reason: 'Am Rundenende ist der Ticker gestoppt');
      await marktFertig(tester);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  testWidgets(
    'AP5-1b (800x1280 dp, Kriterien 9 + 11): Duell gewonnen → Home-Taste: in '
    'der Vorstufe und 30 s im Hintergrund kein Tick-Callback, „Duell '
    'gewonnen!“ bleibt → Rückkehr: der Ticker bleibt aus (Neustart nur bei '
    'Bedarf), 10 s kein Tick-Callback → „Nochmal“: das neue Duell tickt, das '
    'alte bleibt stumm → zurück → Home',
    (tester) async {
      resetLifecycle(tester);
      await starteApp(tester, grossGeraet);
      await oeffneDuell(tester);
      await gewinneDuell(tester);
      final screen = duellZaehler(tester);
      expect(
        screen.tickerAktiv,
        isFalse,
        reason: 'Mit dem Rundenende ist der Ticker gestoppt',
      );
      final vor = screen.tickAufrufe;

      // Home-Taste: Das beendete Duell hat auch im Hintergrund nichts zu tun.
      await androidInHintergrund(
        tester,
        inDerVorstufe: () async {
          expect(screen.tickerAktiv, isFalse);
          await lasseZeitVergehen(tester, const Duration(seconds: 10));
          expect(
            screen.tickAufrufe,
            vor,
            reason: 'Im Hintergrund (Vorstufe inactive, Frames laufen noch) '
                'führt das beendete Duell keine Tick-Callbacks aus',
          );
          expect(
            find.text('Duell gewonnen!'),
            findsOneWidget,
            reason: 'Das Rundenende bleibt im Hintergrund stehen',
          );
        },
      );
      await lasseZeitVergehen(tester, const Duration(seconds: 30), schritt: const Duration(seconds: 1));
      expect(screen.tickAufrufe, vor);
      expect(screen.tickerAktiv, isFalse);

      // Rückkehr: Die Runde ist zu Ende – die Rückkehr darf den Ticker nicht
      // neu starten (nur eine neue Runde braucht ihn wieder).
      await androidZurueck(tester);
      expect(
        screen.tickerAktiv,
        isFalse,
        reason: 'Die Rückkehr startet den Ticker des beendeten Duells nicht',
      );
      await lasseZeitVergehen(tester, const Duration(seconds: 10));
      expect(
        screen.tickAufrufe,
        vor,
        reason: 'Auch nach der Rückkehr führt das beendete Duell keine '
            'Tick-Callbacks aus (10 s gewartet)',
      );
      expect(screen.tickerAktiv, isFalse);
      expect(
        find.text('Duell gewonnen!'),
        findsOneWidget,
        reason: 'Das Rundenende steht nach der Rückkehr unverändert',
      );
      await foto(tester, 'ap88-ap5-07-duell-rundenende-nach-rueckkehr-800x1280');

      // Bedarf: „Nochmal“ – nur das neue Duell tickt.
      await duellNochmal(tester);
      final neu = duellZaehler(tester);
      expect(neu, isNot(same(screen)), reason: '„Nochmal“ startet ein neues Duell');
      expect(neu.tickerAktiv, isTrue, reason: 'Das neue Duell startet den Ticker');
      final vorNeu = neu.tickAufrufe;
      await tester.pump(const Duration(seconds: 1));
      expect(neu.tickAufrufe, greaterThan(vorNeu), reason: 'Das neue Duell tickt');
      expect(screen.tickAufrufe, vor, reason: 'Das alte Duell bleibt stumm');

      await duellZurueckLaufend(tester);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  testWidgets(
    'AP5-2b (600x960 dp, Kriterien 10 + 11): Markt-Runde geschafft → '
    'Home-Taste: in der Vorstufe und 30 s im Hintergrund kein Tick-Callback, '
    '„Runde geschafft!“ bleibt → Rückkehr: der Ticker bleibt aus, 10 s kein '
    'Tick-Callback → „Nochmal“: die neue Runde tickt → Runde zu Ende → '
    '„Fertig“ → Home',
    (tester) async {
      resetLifecycle(tester);
      await starteApp(tester, kleinGeraet);
      await oeffneMarkt(tester);
      final screen = marktZaehler(tester);
      await spieleMarktrundeBisEnde(tester);
      expect(screen.tickerAktiv, isFalse, reason: 'Mit dem Rundenende ist der Ticker gestoppt');
      final vor = screen.tickAufrufe;

      await androidInHintergrund(
        tester,
        inDerVorstufe: () async {
          expect(screen.tickerAktiv, isFalse);
          await lasseZeitVergehen(tester, const Duration(seconds: 10));
          expect(
            screen.tickAufrufe,
            vor,
            reason: 'Im Hintergrund (Vorstufe inactive, Frames laufen noch) '
                'führt der beendete Markt keine Tick-Callbacks aus',
          );
          expect(
            find.text('Runde geschafft!'),
            findsOneWidget,
            reason: 'Das Rundenende bleibt im Hintergrund stehen',
          );
        },
      );
      await lasseZeitVergehen(tester, const Duration(seconds: 30), schritt: const Duration(seconds: 1));
      expect(screen.tickAufrufe, vor);
      expect(screen.tickerAktiv, isFalse);

      // Rückkehr: Die Runde ist zu Ende – der Ticker bleibt aus.
      await androidZurueck(tester);
      expect(
        screen.tickerAktiv,
        isFalse,
        reason: 'Die Rückkehr startet den Ticker der beendeten Markt-Runde nicht',
      );
      await lasseZeitVergehen(tester, const Duration(seconds: 10));
      expect(
        screen.tickAufrufe,
        vor,
        reason: 'Auch nach der Rückkehr führt der beendete Markt keine '
            'Tick-Callbacks aus (10 s gewartet)',
      );
      expect(screen.tickerAktiv, isFalse);
      expect(
        find.text('Runde geschafft!'),
        findsOneWidget,
        reason: 'Das Rundenende steht nach der Rückkehr unverändert',
      );

      // Bedarf: „Nochmal“ – die neue Runde im selben Screen tickt wieder.
      await tester.tap(find.byKey(const ValueKey<String>('markt-nochmal')));
      await tester.pump();
      expect(marktRundenEnde(), findsNothing, reason: 'Das Rundenende ist weg, der erste Auftrag steht');
      expect(screen.tickerAktiv, isTrue, reason: 'Die neue Runde startet den Ticker');
      final vorNeu = screen.tickAufrufe;
      await tester.pump(const Duration(seconds: 1));
      expect(screen.tickAufrufe, greaterThan(vorNeu), reason: 'Die neue Runde tickt');

      final (xp, muenzen) = await spieleMarktrundeBisEnde(tester);
      expect(xp, greaterThan(0));
      expect(muenzen, greaterThanOrEqualTo(0));
      expect(screen.tickerAktiv, isFalse, reason: 'Auch diese Runde stoppt den Ticker am Ende');
      await marktFertig(tester);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  testWidgets(
    'AP5-3c (800x1280 dp, Kriterien 11 + 9): Kind tippt die fünfte Antwort → '
    'das Feiern steht → sofort Home-Taste: in der Vorstufe `inactive` (noch '
    'Frames) 10 s lang kein Tick-Callback, das Feiern steht, kein Rundenende → '
    '30 s im Hintergrund: kein Tick-Callback → Rückkehr: das Feiern läuft aus → '
    '„Duell gewonnen!“ → Ticker gestoppt, 10 s kein Tick-Callback → „Fertig“ → '
    'Home',
    (tester) async {
      resetLifecycle(tester);
      await starteApp(tester, grossGeraet);
      await oeffneDuell(tester);
      final screen = duellZaehler(tester);
      expect(screen.tickerAktiv, isTrue);

      // Vier Aufgaben wie ein Kind lösen.
      for (var stern = 1; stern < 5; stern++) {
        await loeseDuellFrage(tester);
        expect(duellSterne(tester, DuellKeys.kindSterne), stern);
        expect(duellRundenEnde(), findsNothing);
      }

      // Fünfte Antwort tippen, 100 ms warten: Das Feiern (1,4 s) läuft über
      // den Ticker des Duells – das Rundenende steht noch nicht.
      final aufgabe = duellSpruchVon(tester);
      final antwort = rechneDuell(aufgabe);
      final blaseMit = blasen(tester).where((b) => b.$2 == antwort).toList();
      expect(blaseMit, hasLength(1), reason: 'Die Antwort $antwort steht genau einmal auf einer Blase');
      await tester.tap(blaseTouch(blaseMit.single.$1).hitTestable());
      await tester.pump(const Duration(milliseconds: 100));
      erwarteDuellFeiert(tester, zeitpunkt: '100 ms nach der fünften Antwort');
      expect(screen.tickerAktiv, isTrue, reason: 'Das Feiern läuft über den Ticker');

      // Home-Taste mitten im Feiern: In der Vorstufe laufen noch Frames – ein
      // nur stummer Ticker hätte das Feiern auslaufen und die Runde im
      // Hintergrund beenden lassen.
      await androidInHintergrund(
        tester,
        inDerVorstufe: () async {
          expect(screen.tickerAktiv, isFalse, reason: 'Schon in der Vorstufe ist der Ticker gestoppt');
          final vor = screen.tickAufrufe;
          await lasseZeitVergehen(tester, const Duration(seconds: 10));
          expect(
            screen.tickAufrufe,
            vor,
            reason: 'Im Hintergrund (Vorstufe inactive, Frames laufen noch) führt '
                'das Duell keine Tick-Callbacks aus',
          );
          erwarteDuellFeiert(tester, zeitpunkt: 'Nach 10 s in der Vorstufe');
        },
      );
      final vor = screen.tickAufrufe;
      await lasseZeitVergehen(tester, const Duration(seconds: 30), schritt: const Duration(seconds: 1));
      expect(screen.tickAufrufe, vor, reason: 'Im Hintergrund führt das Duell keine Tick-Callbacks aus');
      expect(screen.tickerAktiv, isFalse);
      erwarteDuellFeiert(tester, zeitpunkt: 'Nach 30 s im Hintergrund');

      // Rückkehr: Die Runde läuft noch (Feiern) – der Ticker läuft wieder, das
      // Feiern läuft aus, das Rundenende kommt jetzt und stoppt den Ticker.
      await androidZurueck(tester);
      expect(
        screen.tickerAktiv,
        isTrue,
        reason: 'Die Runde ist noch nicht zu Ende – nach Rückkehr läuft der Ticker weiter',
      );
      erwarteDuellFeiert(tester, zeitpunkt: 'Unmittelbar nach Rückkehr');
      await foto(tester, 'ap88-ap5-08-duell-feiern-nach-rueckkehr-800x1280');
      for (var i = 0; i < 30 && duellRundenEnde().evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(duellRundenEnde(), findsOneWidget, reason: 'Das Feiern läuft nach der Rückkehr aus und beendet die Runde');
      expect(find.text('Duell gewonnen!'), findsOneWidget);
      expect(screen.tickerAktiv, isFalse, reason: 'Mit dem Rundenende endet der Ticker');
      final nachEnde = screen.tickAufrufe;
      await lasseZeitVergehen(tester, const Duration(seconds: 10));
      expect(
        screen.tickAufrufe,
        nachEnde,
        reason: 'Nach dem (verspäteten) Rundenende führt das Duell keine Tick-Callbacks mehr aus',
      );

      await duellFertig(tester);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  testWidgets(
    'AP5-3d (800x1280 dp, Kriterien 11 + 10): Kind löst den letzten Auftrag → '
    'das Lob steht → sofort Home-Taste: in der Vorstufe `inactive` (noch '
    'Frames) 10 s lang kein Tick-Callback, das Lob steht, kein Rundenende → '
    '30 s im Hintergrund: kein Tick-Callback → Rückkehr: das Lob läuft aus → '
    '„Runde geschafft!“ → Ticker gestoppt, 10 s kein Tick-Callback → „Fertig“ → '
    'Home',
    (tester) async {
      resetLifecycle(tester);
      await starteApp(tester, grossGeraet);
      await oeffneMarkt(tester);
      final screen = marktZaehler(tester);
      expect(screen.tickerAktiv, isTrue);

      // Vier Aufträge wie ein Kind lösen (fünf je Runde): Das Lob verstreicht,
      // der nächste Auftrag steht – die Runde läuft noch.
      for (var auftrag = 1; auftrag <= 4; auftrag++) {
        expect(marktSpruch(), findsOneWidget, reason: 'Auftrag $auftrag steht');
        await loeseMarktAuftrag(tester);
        expect(marktRundenEnde(), findsNothing, reason: 'Nach Auftrag $auftrag läuft die Runde noch');
      }
      expect(marktSpruch(), findsOneWidget, reason: 'Der fünfte (letzte) Auftrag steht');

      // Letzten Auftrag lösen, das Lob (1,6 s) steht – über den Ticker des Markts.
      await loeseMarktAuftragBisLob(tester);
      expect(screen.tickerAktiv, isTrue, reason: 'Das Lob läuft über den Ticker');

      // Home-Taste mitten im Lob: In der Vorstufe laufen noch Frames – ein nur
      // stummer Ticker hätte das Lob auslaufen und die Runde im Hintergrund
      // beenden lassen.
      await androidInHintergrund(
        tester,
        inDerVorstufe: () async {
          expect(screen.tickerAktiv, isFalse, reason: 'Schon in der Vorstufe ist der Ticker gestoppt');
          final vor = screen.tickAufrufe;
          await lasseZeitVergehen(tester, const Duration(seconds: 10));
          expect(
            screen.tickAufrufe,
            vor,
            reason: 'Im Hintergrund (Vorstufe inactive, Frames laufen noch) führt '
                'der Markt keine Tick-Callbacks aus',
          );
          expect(find.text('Super! Die Kasse klingelt!'), findsOneWidget, reason: 'Das Lob steht nach 10 s noch');
          expect(marktRundenEnde(), findsNothing, reason: 'Kein Rundenende im Hintergrund');
        },
      );
      final vor = screen.tickAufrufe;
      await lasseZeitVergehen(tester, const Duration(seconds: 30), schritt: const Duration(seconds: 1));
      expect(screen.tickAufrufe, vor, reason: 'Im Hintergrund führt der Markt keine Tick-Callbacks aus');
      expect(screen.tickerAktiv, isFalse);
      expect(find.text('Super! Die Kasse klingelt!'), findsOneWidget, reason: 'Das Lob steht nach 30 s Hintergrund noch');
      expect(marktRundenEnde(), findsNothing);

      // Rückkehr: Die Runde läuft noch (Lob) – der Ticker läuft wieder, das
      // Lob läuft aus, das Rundenende kommt jetzt und stoppt den Ticker.
      await androidZurueck(tester);
      expect(
        screen.tickerAktiv,
        isTrue,
        reason: 'Die Runde ist noch nicht zu Ende – nach Rückkehr läuft der Ticker weiter',
      );
      expect(find.text('Super! Die Kasse klingelt!'), findsOneWidget, reason: 'Unmittelbar nach Rückkehr steht das Lob noch');
      await lasseZeitVergehen(tester, const Duration(seconds: 3));
      expect(marktRundenEnde(), findsOneWidget, reason: 'Das Lob läuft nach der Rückkehr aus und beendet die Runde');
      expect(find.text('Runde geschafft!'), findsOneWidget);
      expect(screen.tickerAktiv, isFalse, reason: 'Mit dem Rundenende endet der Ticker');
      final nachEnde = screen.tickAufrufe;
      await lasseZeitVergehen(tester, const Duration(seconds: 10));
      expect(
        screen.tickAufrufe,
        nachEnde,
        reason: 'Nach dem (verspäteten) Rundenende führt der Markt keine Tick-Callbacks mehr aus',
      );

      await marktFertig(tester);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
