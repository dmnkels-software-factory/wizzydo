import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/core/pause/app_bottom_sheet.dart';
import 'package:lernolino/core/pause/pausen_scope.dart';
import 'package:lernolino/core/pause/pausen_steuerung.dart';
import 'package:lernolino/core/pause/tick_zaehler.dart';
import 'package:lernolino/games/markt/runde.dart';
import 'package:lernolino/games/markt/stand_screen.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../golden/golden_helfer.dart';

/// Issue #88 AP5 – „Ticker in Markt und Duell beenden sich“ (Markt-Teil):
///
/// 10. Nach Rundenende im Markt führt der Markt keine Tick-Callbacks mehr aus.
/// 11. Im Hintergrund führen Markt ... keine Tick-Callbacks aus.
///
/// Dazu die Pause-Kopplung des Markts (Entwurf: „Ticker-Start bei
/// Rundenbeginn, Stopp bei Rundenende und bei Pause; Neustart nur bei
/// Bedarf“): Ein offenes Bottom-Sheet stoppt den Ticker, das Lob steht still
/// und läuft nach dem Schließen an gleicher Stelle weiter; „Nochmal“ startet
/// den Ticker der neuen Runde. Der Screen zählt seine Ticker-Callbacks über
/// die Test-Seam [TickZaehler] (`tester.state(find.byType(MarktScreen)) as
/// TickZaehler`) – jeder Aufruf des Ticker-Callbacks zählt, „läuft nicht
/// weiter“ heißt: Der Ticker ist wirklich gestoppt, nicht nur stumm.
///
/// Wie `stand_screen_test` laufen die Abläufe im kleinsten Zielgerät
/// (600 × 960 dp) mit den Schriften der App, damit nichts überläuft.
void main() {
  setUpAll(ladeBilderbuchSchriften);

  const Size zielGroesse = Size(600, 960);

  ProgressController controller = ProgressController();

  setUp(() {
    controller = ProgressController();
    addTearDown(controller.dispose);
  });

  void setzeGroesse(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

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
      tester.state(find.byType(MarktScreen)) as TickZaehler;

  MarktRunde neueRunde() => MarktRunde(
    klasse: 1,
    rng: math.Random(42),
    antwortMelder: controller.erfasseMatheAntwort,
  );

  /// Markt-Screen allein (ohne App-Wurzel): Der Screen bringt seine eigene
  /// Pausensteuerung mit und beobachtet den Lifecycle selbst.
  Future<MarktRunde> pumpeIsoliert(WidgetTester tester) async {
    setzeGroesse(tester, zielGroesse);
    final runde = neueRunde();
    await tester.pumpWidget(
      ProgressScope(
        controller: controller,
        child: MaterialApp(
          theme: AppTheme.bilderbuch,
          home: MarktScreen(key: UniqueKey(), runde: runde),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return runde;
  }

  /// Markt-Screen unter einem [PausenScope] – wie in der App-Wurzel; die
  /// Steuerung gehört dem Testfall.
  Future<(MarktRunde, PausenSteuerung)> pumpeMitPausenScope(
    WidgetTester tester,
  ) async {
    setzeGroesse(tester, zielGroesse);
    final runde = neueRunde();
    final steuerung = PausenSteuerung();
    addTearDown(steuerung.dispose);
    await tester.pumpWidget(
      PausenScope(
        steuerung: steuerung,
        child: ProgressScope(
          controller: controller,
          child: MaterialApp(
            theme: AppTheme.bilderbuch,
            navigatorObservers: <NavigatorObserver>[
              PausenNavigatorBeobachter(steuerung),
            ],
            home: MarktScreen(key: UniqueKey(), runde: runde),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return (runde, steuerung);
  }

  /// Löst den aktuellen Auftrag wie ein Kind und lässt das Lob über den
  /// Ticker des Screens verstreichen (2 s > [MarktRunde.lobDauer]).
  Future<void> loeseAuftrag(WidgetTester tester, MarktRunde runde) async {
    runde.debugLoeseAuftrag();
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets(
    'Kriterium 10: Nach Rundenende führt der Markt keine Tick-Callbacks mehr '
    'aus; der Ticker ist gestoppt, das Rundenende bleibt',
    (tester) async {
      final runde = await pumpeIsoliert(tester);
      final screen = zaehler(tester);
      expect(screen.tickerAktiv, isTrue, reason: 'Die Runde läuft');
      expect(screen.tickAufrufe, greaterThan(0));

      for (var auftrag = 0; auftrag < runde.auftraegeZahl; auftrag++) {
        await loeseAuftrag(tester, runde);
      }
      expect(runde.phase, MarktRundenPhase.abgeschlossen);
      expect(find.byType(RundenEndeScreen), findsOneWidget);
      expect(find.text('Runde geschafft!'), findsOneWidget);

      expect(screen.tickerAktiv, isFalse,
          reason: 'Der Ticker ist mit dem Rundenende gestoppt');
      final vor = screen.tickAufrufe;
      await warteSekunden(tester, 30);
      expect(screen.tickAufrufe, vor,
          reason: 'Nach Rundenende führt der Markt keine Tick-Callbacks mehr aus');
      expect(screen.tickerAktiv, isFalse);
      expect(find.text('Runde geschafft!'), findsOneWidget);
    },
  );

  testWidgets(
    '„Nochmal“ nach Rundenende: Der Ticker der neuen Runde läuft wieder und '
    'treibt das Lob',
    (tester) async {
      final alte = await pumpeIsoliert(tester);
      for (var auftrag = 0; auftrag < alte.auftraegeZahl; auftrag++) {
        await loeseAuftrag(tester, alte);
      }
      final screen = zaehler(tester);
      expect(screen.tickerAktiv, isFalse);

      await tester.tap(find.byKey(const ValueKey<String>('markt-nochmal')));
      await tester.pump();
      expect(screen.tickerAktiv, isTrue, reason: 'Neue Runde – Ticker neu gestartet');
      expect(alte.phase, MarktRundenPhase.abgeschlossen,
          reason: 'Die alte Runde bleibt abgeschlossen');
      expect(find.byType(RundenEndeScreen), findsNothing,
          reason: 'Das Rundenende ist weg, der erste Auftrag der neuen Runde steht');

      final vor = screen.tickAufrufe;
      await tester.pump(const Duration(seconds: 1));
      expect(screen.tickAufrufe, greaterThan(vor), reason: 'Die neue Runde tickt');
    },
  );

  testWidgets(
    'Kriterium 11: Im Hintergrund führt der Markt keine Tick-Callbacks aus; '
    'das Lob steht still und läuft nach Rückkehr an gleicher Stelle weiter',
    (tester) async {
      resetLifecycleNachTest(tester);
      final runde = await pumpeIsoliert(tester);
      final screen = zaehler(tester);
      expect(screen.tickerAktiv, isTrue);

      // Lob anstoßen und 0,5 s davon ablaufen lassen (Rest 1,1 s).
      runde.debugLoeseAuftrag();
      await tester.pump(const Duration(milliseconds: 500));
      expect(runde.phase, MarktRundenPhase.lob);
      expect(runde.lobRest, closeTo(1.1, 0.01));
      final rest = runde.lobRest;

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
      expect(screen.tickAufrufe, vor,
          reason: 'Im Hintergrund führt der Markt keine Tick-Callbacks aus');
      expect(runde.phase, MarktRundenPhase.lob);
      expect(runde.lobRest, closeTo(rest, 0.001), reason: 'Das Lob steht still');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(screen.tickerAktiv, isTrue, reason: 'Nach Rückkehr läuft der Ticker wieder');
      await tester.pump(const Duration(seconds: 1));
      expect(screen.tickAufrufe, greaterThan(vor));
      expect(runde.phase, MarktRundenPhase.lob, reason: 'Restzeit läuft weiter');
      await tester.pump(const Duration(milliseconds: 200));
      expect(runde.phase, MarktRundenPhase.einkauf);
      expect(runde.auftragIndex, 1, reason: 'Der zweite Auftrag steht');
    },
  );

  testWidgets(
    'Kriterium 11 (nach Rundenende im Hintergrund): Der Ticker bleibt aus; '
    'die Rückkehr startet ihn nicht',
    (tester) async {
      resetLifecycleNachTest(tester);
      final runde = await pumpeIsoliert(tester);
      for (var auftrag = 0; auftrag < runde.auftraegeZahl; auftrag++) {
        await loeseAuftrag(tester, runde);
      }
      final screen = zaehler(tester);
      expect(screen.tickerAktiv, isFalse);
      final vor = screen.tickAufrufe;

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      await warteSekunden(tester, 10);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await warteSekunden(tester, 10);

      expect(screen.tickerAktiv, isFalse,
          reason: 'Nach Rundenende wird der Ticker nur bei Bedarf gestartet');
      expect(screen.tickAufrufe, vor);
    },
  );

  testWidgets(
    'Fällt der Hintergrundwechsel in das Lob vor dem Rundenende, steht der '
    'Markt still; das Rundenende kommt erst nach der Rückkehr und stoppt den '
    'Ticker dann',
    (tester) async {
      resetLifecycleNachTest(tester);
      final runde = await pumpeIsoliert(tester);
      final screen = zaehler(tester);
      // Alle Aufträge außer dem letzten lösen (Lob jeweils über den Ticker).
      for (var auftrag = 1; auftrag < runde.auftraegeZahl; auftrag++) {
        await loeseAuftrag(tester, runde);
      }
      expect(runde.phase, MarktRundenPhase.einkauf);
      // Letzter Auftrag: Das Lob (1,6 s) ist erst zu einem Drittel gelaufen …
      runde.debugLoeseAuftrag();
      expect(runde.phase, MarktRundenPhase.lob);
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
      final rest = runde.lobRest;
      await warteSekunden(tester, 30);
      expect(screen.tickAufrufe, vor);
      expect(runde.phase, MarktRundenPhase.lob,
          reason: 'Das Lob steht still – das Rundenende fällt nicht in den '
              'Hintergrund');
      expect(runde.lobRest, closeTo(rest, 0.001));
      expect(find.text('Runde geschafft!'), findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(screen.tickerAktiv, isTrue,
          reason: 'Die Runde läuft noch – nach der Rückkehr läuft der Ticker '
              'weiter');
      await tester.pump(const Duration(seconds: 2));
      expect(runde.phase, MarktRundenPhase.abgeschlossen,
          reason: 'Das Lob läuft nach Rückkehr aus und beendet die Runde');
      expect(find.text('Runde geschafft!'), findsOneWidget);
      expect(screen.tickerAktiv, isFalse,
          reason: 'Mit dem Rundenende endet der Ticker');
      final nachEnde = screen.tickAufrufe;
      await warteSekunden(tester, 10);
      expect(screen.tickAufrufe, nachEnde);
    },
  );

  testWidgets(
    'Offenes Bottom-Sheet (App BottomSheet.zeigen): Der Ticker stoppt, das Lob '
    'steht still; nach dem Schließen läuft es an gleicher Stelle weiter',
    (tester) async {
      final (runde, steuerung) = await pumpeMitPausenScope(tester);
      final screen = zaehler(tester);
      runde.debugLoeseAuftrag();
      await tester.pump(const Duration(milliseconds: 500));
      final rest = runde.lobRest;

      final context = tester.element(find.byType(MarktScreen));
      final offen = AppBottomSheet.zeigen<void>(
        context,
        builder: (_) => const SizedBox(height: 240, child: Text('Sheet')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Sheet'), findsOneWidget);
      expect(steuerung.aktiveGruende, {PausenGrund.bottomSheet});
      expect(screen.tickerAktiv, isFalse, reason: 'Der Ticker ist im Sheet gestoppt');
      final vor = screen.tickAufrufe;
      await warteSekunden(tester, 20);
      expect(screen.tickAufrufe, vor);
      expect(runde.lobRest, closeTo(rest, 0.001), reason: 'Das Lob steht still');
      expect(runde.phase, MarktRundenPhase.lob);

      // Tipp daneben schließt das Sheet (Barriere) – Fortsetzen.
      await tester.tapAt(const Offset(20, 20));
      await offen;
      await tester.pump();
      expect(steuerung.aktiveGruende, isEmpty);
      expect(screen.tickerAktiv, isTrue, reason: 'Nach dem Schließen läuft der Ticker wieder');
      await tester.pump(const Duration(seconds: 2));
      expect(screen.tickAufrufe, greaterThan(vor));
      expect(runde.phase, MarktRundenPhase.einkauf);
      expect(runde.auftragIndex, 1, reason: 'Das Lob ist nach seiner Restzeit zu Ende');
    },
  );
}
