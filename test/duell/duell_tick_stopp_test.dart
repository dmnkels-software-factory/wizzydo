import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/core/pause/app_bottom_sheet.dart';
import 'package:lernolino/core/pause/app_lifecycle_beobachter.dart';
import 'package:lernolino/core/pause/pausen_scope.dart';
import 'package:lernolino/core/pause/pausen_steuerung.dart';
import 'package:lernolino/core/pause/tick_zaehler.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/duell/runde.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:material_ui/material_ui.dart';

/// Issue #88 AP5 – „Ticker in Markt und Duell beenden sich“ (Duell-Teil):
///
/// 9.  Nach Ende einer Duellrunde führt der Duell keine Tick-Callbacks mehr
///     aus.
/// 11. Im Hintergrund führt das Duell keine Tick-Callbacks aus.
///
/// Der Screen zählt seine Ticker-Callbacks über die Test-Seam [TickZaehler]
/// (`tester.state(find.byType(DuellScreen)) as TickZaehler`) – gezählt wird
/// jeder Aufruf des Ticker-Callbacks, auch einer, der das Duell nicht weiter
/// treibt; „läuft nicht weiter“ heißt deshalb: Der Ticker ist wirklich
/// gestoppt (keine Frames mehr angefordert), nicht nur stumm.

/// Deterministischer Zufall: `nextDouble` 0,0 → Funki trifft immer, sobald
/// seine Zeit abläuft (gleiche Form wie `_ImmerTreffer` in duell_pause_test).
class _ImmerTreffer implements math.Random {
  @override
  double nextDouble() => 0.0;

  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ProgressController controller = ProgressController();

  setUp(() {
    controller = ProgressController();
    addTearDown(controller.dispose);
  });

  /// Setzt den App-Lifecycle nach dem Test zuverlässig zurück auf `resumed`.
  void resetLifecycleNachTest(WidgetTester tester) {
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
  }

  Future<void> warteSekunden(WidgetTester tester, int sekunden) async {
    for (var i = 0; i < sekunden; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  }

  TickZaehler zaehler(WidgetTester tester) =>
      tester.state(find.byType(DuellScreen)) as TickZaehler;

  /// Duell-Screen unter einem [PausenScope] – wie in der App-Wurzel; die
  /// Steuerung gehört dem Testfall.
  Future<(DuellRunde, PausenSteuerung)> pumpeMitPausenScope(
    WidgetTester tester, {
    DuellRunde? duell,
  }) async {
    final eigene =
        duell ??
        DuellRunde(
          klasse: 1,
          ligaIndex: 0,
          rng: math.Random(7),
          antwortMelder: controller.erfasseMatheAntwort,
        );
    final steuerung = PausenSteuerung();
    addTearDown(steuerung.dispose);
    await tester.pumpWidget(
      PausenScope(
        steuerung: steuerung,
        child: ProgressScope(
          controller: controller,
          child: MaterialApp(
            navigatorObservers: <NavigatorObserver>[
              PausenNavigatorBeobachter(steuerung),
            ],
            home: DuellScreen(key: UniqueKey(), runde: eigene),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return (eigene, steuerung);
  }

  /// Lässt das Duell über den echten Weg des Screens enden: Das Kind tippt
  /// fünfmal richtig, das kurze Feiern läuft jeweils über den Ticker des
  /// Screens ab (nicht über `runde.tick`), bis die Runde abschließt.
  Future<void> gewinneDuell(WidgetTester tester, DuellRunde duell) async {
    for (var stern = 0; stern < DuellRunde.punkteZiel; stern++) {
      expect(duell.phase, DuellPhase.frage);
      duell.debugAntworteRichtig();
      await tester.pump(const Duration(milliseconds: 1500));
    }
    expect(duell.phase, DuellPhase.abgeschlossen);
    expect(duell.ergebnis?.sieg, isTrue);
    expect(find.text('Duell gewonnen!'), findsOneWidget);
  }

  testWidgets(
    'Kriterium 9: Nach Ende der Duellrunde (Sieg) keine Tick-Callbacks mehr, '
    'Ticker gestoppt; Rundenende bleibt sichtbar',
    (tester) async {
      final (duell, _) = await pumpeMitPausenScope(tester);
      final screen = zaehler(tester);
      expect(screen.tickerAktiv, isTrue, reason: 'Während des Duells läuft der Ticker');
      final vorSpiel = screen.tickAufrufe;
      expect(vorSpiel, greaterThan(0));

      await gewinneDuell(tester, duell);

      expect(screen.tickerAktiv, isFalse,
          reason: 'Der Ticker ist mit dem Rundenende gestoppt');
      final vor = screen.tickAufrufe;
      await warteSekunden(tester, 30);
      expect(screen.tickAufrufe, vor,
          reason: 'Nach Rundenende führt der Duell keine Tick-Callbacks mehr aus');
      expect(screen.tickerAktiv, isFalse);
      expect(find.text('Duell gewonnen!'), findsOneWidget,
          reason: 'Das Rundenende bleibt unverändert stehen');
    },
  );

  testWidgets(
    'Kriterium 9 (Niederlage): Auch wenn Funki gewinnt, endet der Ticker mit '
    'der Runde',
    (tester) async {
      // Funki trifft immer und holt jeden Stern nach seiner Zeit (12 s je
      // Aufgabe in Klasse 1, Holz-Liga – Issue 9 AP1), das Feiern läuft über
      // den Ticker.
      final (duell, _) = await pumpeMitPausenScope(
        tester,
        duell: DuellRunde(
          klasse: 1,
          ligaIndex: 0,
          rng: _ImmerTreffer(),
          antwortMelder: controller.erfasseMatheAntwort,
        ),
      );
      // 5 Sterne je Bedenkzeit + Feiern, mit Marge, aus der Formel abgelesen.
      final dauer =
          (DuellRunde.punkteZiel *
                  (DuellRunde.drachenVerzoegerung(klasse: 1, ligaIndex: 0) +
                      DuellRunde.erfolgDauer))
              .ceil() +
          5;
      await warteSekunden(tester, dauer);
      expect(duell.phase, DuellPhase.abgeschlossen,
          reason: 'Funki gewinnt von selbst (5 × 12 s + Feiern < $dauer s)');
      expect(duell.ergebnis?.sieg, isFalse);
      expect(find.text('Knapp!'), findsOneWidget);
      final screen = zaehler(tester);
      expect(screen.tickerAktiv, isFalse,
          reason: 'Der Ticker ist mit dem Rundenende gestoppt');
      final vor = screen.tickAufrufe;
      await warteSekunden(tester, 30);
      expect(screen.tickAufrufe, vor);
    },
  );

  testWidgets(
    'Nach Rundenende startet der Ticker auch dann nicht wieder, wenn ein '
    'Eltern-Bereich/Bottom-Sheet geschlossen wird (Neustart nur bei Bedarf)',
    (tester) async {
      final (duell, steuerung) = await pumpeMitPausenScope(tester);
      await gewinneDuell(tester, duell);
      final screen = zaehler(tester);
      final vor = screen.tickAufrufe;

      steuerung.setzeGrund(PausenGrund.elternbereich, true);
      await tester.pump();
      steuerung.setzeGrund(PausenGrund.elternbereich, false);
      await tester.pump();
      await warteSekunden(tester, 10);

      expect(screen.tickerAktiv, isFalse,
          reason: 'Das Duell ist beendet – der Ticker bleibt aus');
      expect(screen.tickAufrufe, vor);
    },
  );

  testWidgets(
    '„Nochmal“ nach Rundenende: Das frische Duell tickt wieder',
    (tester) async {
      final (duell, _) = await pumpeMitPausenScope(tester);
      await gewinneDuell(tester, duell);

      await tester.tap(find.byKey(const ValueKey<String>('duell-nochmal')));
      // Die ersetzte Route blendet über mehrere Frames aus.
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(find.byType(DuellScreen), findsOneWidget);
      expect(duell.phase, DuellPhase.abgeschlossen,
          reason: 'Das alte Duell bleibt abgeschlossen');
      final neu = zaehler(tester);
      expect(neu.tickerAktiv, isTrue, reason: 'Das neue Duell läuft');
      final vor = neu.tickAufrufe;
      await tester.pump(const Duration(seconds: 1));
      expect(neu.tickAufrufe, greaterThan(vor));
    },
  );

  testWidgets(
    'Kriterium 11: Im Hintergrund führt das Duell keine Tick-Callbacks aus; '
    'nach Rückkehr läuft es an gleicher Stelle weiter',
    (tester) async {
      resetLifecycleNachTest(tester);
      final (duell, steuerung) = await pumpeMitPausenScope(tester);
      // Wie die App-Wurzel meldet der Lifecycle-Beobachter den Hintergrund
      // an die Steuerung des Testfalls (der Screen allein tut das nur ohne
      // PausenScope).
      final beobachter = AppLifecycleBeobachter(steuerung)..anmelden();
      addTearDown(beobachter.abmelden);
      await tester.pump(const Duration(milliseconds: 500));
      final screen = zaehler(tester);
      final rest = duell.dracheRest;
      expect(screen.tickerAktiv, isTrue);
      expect(screen.tickAufrufe, greaterThan(0));

      tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.inactive,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(steuerung.aktiveGruende, {PausenGrund.hintergrund});
      expect(screen.tickerAktiv, isFalse,
          reason: 'Der Ticker ist im Hintergrund gestoppt');
      final vor = screen.tickAufrufe;
      await warteSekunden(tester, 30);
      expect(screen.tickAufrufe, vor,
          reason: 'Im Hintergrund führt das Duell keine Tick-Callbacks aus');
      expect(duell.dracheRest, closeTo(rest, 0.001));
      expect(duell.dracheWahl, isNull);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(steuerung.aktiveGruende, isEmpty);
      expect(screen.tickerAktiv, isTrue, reason: 'Nach Rückkehr läuft der Ticker wieder');
      await tester.pump(const Duration(seconds: 1));
      expect(screen.tickAufrufe, greaterThan(vor));
      expect(duell.dracheRest, lessThan(rest), reason: 'Die Uhr läuft weiter');
    },
  );

  testWidgets(
    'Kriterium 9 + 11 (nach Rundenende im Hintergrund): Der Ticker bleibt aus; '
    'die Rückkehr startet ihn nicht, erst das neue Duell („Nochmal“) tickt '
    'wieder',
    (tester) async {
      resetLifecycleNachTest(tester);
      final (duell, steuerung) = await pumpeMitPausenScope(tester);
      final beobachter = AppLifecycleBeobachter(steuerung)..anmelden();
      addTearDown(beobachter.abmelden);
      await gewinneDuell(tester, duell);
      final screen = zaehler(tester);
      expect(screen.tickerAktiv, isFalse);
      final vor = screen.tickAufrufe;

      tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.inactive,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(steuerung.aktiveGruende, {PausenGrund.hintergrund});
      await warteSekunden(tester, 30);
      expect(screen.tickAufrufe, vor,
          reason: 'Im Hintergrund führt das Duell keine Tick-Callbacks aus');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(steuerung.aktiveGruende, isEmpty);
      await warteSekunden(tester, 10);
      expect(screen.tickerAktiv, isFalse,
          reason: 'Das Duell ist beendet – die Rückkehr startet den Ticker '
              'nicht (Neustart nur bei Bedarf)');
      expect(screen.tickAufrufe, vor);
      expect(find.text('Duell gewonnen!'), findsOneWidget,
          reason: 'Das Rundenende bleibt stehen');

      // Bedarf: die neue Runde über „Nochmal“ – nur sie tickt wieder.
      await tester.tap(find.byKey(const ValueKey<String>('duell-nochmal')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(find.byType(DuellScreen), findsOneWidget);
      final neu = zaehler(tester);
      expect(neu.tickerAktiv, isTrue, reason: 'Das neue Duell läuft');
      final vorNeu = neu.tickAufrufe;
      await tester.pump(const Duration(seconds: 1));
      expect(neu.tickAufrufe, greaterThan(vorNeu));
    },
  );

  testWidgets(
    'Fällt der Hintergrundwechsel in das Feiern vor dem Rundenende, steht das '
    'Duell still; das Rundenende kommt erst nach der Rückkehr und stoppt den '
    'Ticker dann',
    (tester) async {
      resetLifecycleNachTest(tester);
      final (duell, steuerung) = await pumpeMitPausenScope(tester);
      final beobachter = AppLifecycleBeobachter(steuerung)..anmelden();
      addTearDown(beobachter.abmelden);
      final screen = zaehler(tester);
      // Vier Sterne; das Feiern läuft jeweils über den Ticker des Screens ab.
      for (var stern = 1; stern < DuellRunde.punkteZiel; stern++) {
        expect(duell.phase, DuellPhase.frage);
        duell.debugAntworteRichtig();
        await tester.pump(const Duration(milliseconds: 1500));
      }
      // Fünfter Stern: Das Feiern (1,4 s) ist erst zur Hälfte gelaufen …
      expect(duell.phase, DuellPhase.frage);
      duell.debugAntworteRichtig();
      expect(duell.phase, DuellPhase.erfolg);
      await tester.pump(const Duration(milliseconds: 500));
      expect(screen.tickerAktiv, isTrue);

      // … dann geht die App in den Hintergrund.
      tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.inactive,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(screen.tickerAktiv, isFalse,
          reason: 'Der Ticker ist im Hintergrund gestoppt');
      final vor = screen.tickAufrufe;
      await warteSekunden(tester, 30);
      expect(screen.tickAufrufe, vor);
      expect(duell.phase, DuellPhase.erfolg,
          reason: 'Das Feiern steht still – das Rundenende fällt nicht in den '
              'Hintergrund');
      expect(find.text('Duell gewonnen!'), findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(screen.tickerAktiv, isTrue,
          reason: 'Die Runde läuft noch – nach der Rückkehr läuft der Ticker '
              'weiter');
      await tester.pump(const Duration(milliseconds: 1200));
      expect(duell.phase, DuellPhase.abgeschlossen,
          reason: 'Das Feiern läuft nach Rückkehr aus und beendet die Runde');
      expect(duell.ergebnis?.sieg, isTrue);
      expect(find.text('Duell gewonnen!'), findsOneWidget);
      expect(screen.tickerAktiv, isFalse,
          reason: 'Mit dem Rundenende endet der Ticker');
      final nachEnde = screen.tickAufrufe;
      await warteSekunden(tester, 10);
      expect(screen.tickAufrufe, nachEnde);
    },
  );

  testWidgets(
    'Ein Duell, das schon beendet injiziert wird, startet keinen Ticker',
    (tester) async {
      final duell = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        antwortMelder: controller.erfasseMatheAntwort,
      );
      while (duell.phase != DuellPhase.abgeschlossen) {
        duell.phase == DuellPhase.frage
            ? duell.debugAntworteRichtig()
            : duell.tick(DuellRunde.erfolgDauer);
      }
      await pumpeMitPausenScope(tester, duell: duell);
      final screen = zaehler(tester);
      expect(screen.tickerAktiv, isFalse);
      expect(screen.tickAufrufe, 0);
      await warteSekunden(tester, 5);
      expect(screen.tickAufrufe, 0);
    },
  );
}
