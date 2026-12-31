import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_scope.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/audio/sound_backend.dart';
import 'package:lernolino/core/pause/app_bottom_sheet.dart';
import 'package:lernolino/core/pause/app_lifecycle_beobachter.dart';
import 'package:lernolino/core/pause/pausen_scope.dart';
import 'package:lernolino/core/pause/pausen_steuerung.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/duell/runde.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/market/antwort_blase.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:material_ui/material_ui.dart';

import '../helfer/sperre_helfer.dart';

/// Deterministischer Zufall: `nextDouble` 0.0 → Funki trifft immer, sobald
/// seine Zeit abläuft (so fällt ein „heimlicher Sieg“ sofort auf).
class _ImmerTreffer implements math.Random {
  @override
  double nextDouble() => 0.0;

  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => false;
}

/// Asset-Pfad eines Bild-Widgets (`Image.asset`, ggf. in einer `ResizeImage`).
String? _assetVon(Image image) {
  final provider = image.image;
  if (provider is AssetImage) return provider.assetName;
  if (provider is ResizeImage && provider.imageProvider is AssetImage) {
    return (provider.imageProvider as AssetImage).assetName;
  }
  return null;
}

/// Issue #88 AP1 – „Duell pausiert bei Eltern-Bereich, Bottom-Sheet und
/// Hintergrund“ (Kriterien 1–3):
///
/// 1. Ist während eines laufenden Duells der Eltern-Bereich offen, ändern sich
///    Funkis Fortschritt und die Duell-Uhr trotz beliebig langer Wartezeit
///    nicht; Funki gewinnt nicht.
/// 2. Ist während eines laufenden Duells ein Bottom-Sheet offen, ändert sich
///    der Duell-Zustand nicht; Funki gewinnt nicht.
/// 3. Wechselt die App während des Duells in den Hintergrund, steht das Duell
///    still; nach Rückkehr läuft es ohne Nachteil weiter.
///
/// Das Duell hängt an der zentralen [PausenSteuerung] der App: Der
/// Eltern-Bereich (`showElternBereich`, ab dem langen Druck inklusive
/// Erwachsenen-Sperre), jedes modale Bottom-Sheet ([AppBottomSheet.zeigen]
/// bzw. der Navigator-Beobachter der Wurzel) und der Hintergrundwechsel
/// ([AppLifecycleBeobachter]) melden dort ihren Grund. Die Tests pumpen den
/// Screen einmal mit Scope (wie in der App-Wurzel), einmal allein (eigene
/// Steuerung des Screens) und zuletzt in der echten App-Wurzel.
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

  DuellRunde neuesDuell() => DuellRunde(
    klasse: 1,
    ligaIndex: 0,
    rng: _ImmerTreffer(),
    antwortMelder: controller.erfasseMatheAntwort,
  );

  /// Duell-Screen unter einem [PausenScope] – wie in der App-Wurzel; die
  /// Steuerung gehört dem Testfall (statt der App-Wurzel).
  Future<(DuellRunde, PausenSteuerung)> pumpeMitPausenScope(
    WidgetTester tester, {
    bool mitLifecycleBeobachter = false,
  }) async {
    final duell = neuesDuell();
    final steuerung = PausenSteuerung();
    addTearDown(steuerung.dispose);
    if (mitLifecycleBeobachter) {
      final beobachter = AppLifecycleBeobachter(steuerung)..anmelden();
      addTearDown(beobachter.abmelden);
    }
    await tester.pumpWidget(
      PausenScope(
        steuerung: steuerung,
        child: ProgressScope(
          controller: controller,
          child: MaterialApp(
            navigatorObservers: <NavigatorObserver>[
              PausenNavigatorBeobachter(steuerung),
            ],
            home: DuellScreen(key: UniqueKey(), runde: duell),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return (duell, steuerung);
  }

  /// Duell-Screen allein (ohne App-Wurzel): Der Screen bringt seine eigene
  /// Steuerung mit und beobachtet den Lifecycle selbst. Mit Ton-Dienst, damit
  /// die Kopfleiste den Lautsprecher-Knopf (Zugang zum Eltern-Bereich) trägt.
  Future<DuellRunde> pumpeIsoliert(WidgetTester tester) async {
    final duell = neuesDuell();
    final audio = AudioService(backend: NoopSoundBackend.instance);
    addTearDown(audio.dispose);
    await tester.pumpWidget(
      AudioScope(
        service: audio,
        child: ProgressScope(
          controller: controller,
          child: MaterialApp(home: DuellScreen(key: UniqueKey(), runde: duell)),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return duell;
  }

  /// Funkis Bedenkzeit im Duell dieser Tests (Klasse 1, Holz-Liga) – über
  /// die Formel abgelesen statt fest eingeschrieben, seit Issue 9 AP1
  /// (`max(8 s, [12, 12, 14, 18][Stufe − 1] − Liga)`): 12 s, vorher 8 s.
  final funkiZeit = DuellRunde.drachenVerzoegerung(klasse: 1, ligaIndex: 0);

  /// Lässt 1 s verstreichen (Restzeit = Bedenkzeit − 0,3 s − 1 s, heute
  /// 10,7 s) und prüft den Ausgangszustand: Funki rechnet, niemand hat einen
  /// Stern.
  Future<double> startposition(WidgetTester tester, DuellRunde duell) async {
    await warteSekunden(tester, 1);
    expect(duell.phase, DuellPhase.frage);
    expect(duell.dracheRest, closeTo(funkiZeit - 1.3, 0.05));
    return duell.dracheRest;
  }

  /// Lässt die Drachen-Zeit fast ablaufen (0,7 s Rest): heute 11 s nach dem
  /// Start (Bedenkzeit 12 s − 0,3 s Anlauf − 11 s).
  Future<double> knappeRestzeit(WidgetTester tester, DuellRunde duell) async {
    await warteSekunden(tester, funkiZeit.round() - 1);
    expect(duell.dracheRest, closeTo(0.7, 0.05));
    expect(duell.dracheWahl, isNull);
    return duell.dracheRest;
  }

  /// Prüft, dass das Duell während der Pause nicht weitergelaufen ist: Uhr,
  /// Phase, Blase, Sterne.
  void erwarteEingefroren(WidgetTester tester, DuellRunde duell, double rest) {
    expect(duell.dracheRest, closeTo(rest, 0.001),
        reason: 'Die Duell-Uhr steht still');
    expect(duell.phase, DuellPhase.frage);
    expect(duell.dracheWahl, isNull, reason: 'Funki hat nicht geantwortet');
    expect(duell.dracheSterne, 0, reason: 'Funki hat keinen Stern geholt');
    expect(duell.kindSterne, 0);
    expect(find.byKey(DuellKeys.dracheWahl), findsNothing);
    expect(find.byKey(DuellKeys.dracheDenkt), findsOneWidget);
  }

  /// Nach dem Fortsetzen mit langer Restzeit: unverändert (mindestens
  /// [mindestRest], Toleranz für den Frame des Schließens), dann antwortet
  /// Funki erst nach genau dieser Restzeit.
  Future<void> erwarteWeiterlaufMitRest(
    WidgetTester tester,
    DuellRunde duell, {
    required double mindestRest,
  }) async {
    final rest = duell.dracheRest;
    expect(rest, greaterThanOrEqualTo(mindestRest - 0.05),
        reason: 'Restzeit bleibt (kein Nachteil, keine Verkürzung)');
    final ganz = rest.floor();
    await warteSekunden(tester, ganz);
    expect(duell.dracheWahl, isNull,
        reason: 'Noch ${(rest - ganz).toStringAsFixed(1)} s übrig');
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byKey(DuellKeys.dracheWahl), findsOneWidget,
        reason: 'Funki antwortet nach Ablauf seiner Restzeit');
    expect(duell.dracheSterne, 1);
  }

  /// Nach dem Fortsetzen mit knapper Restzeit: 2 s Schonfrist (AP7), dann
  /// antwortet Funki – von der aktuellen Restzeit an gerechnet.
  Future<void> erwarteSchonfrist(WidgetTester tester, DuellRunde duell) async {
    final rest = duell.dracheRest;
    expect(
      rest,
      closeTo(DuellScreen.mindestWartezeitNachRueckkehr, 0.01),
      reason: 'Dem Kind sind nach der Pause mindestens 2 s sicher',
    );
    await tester.pump(Duration(milliseconds: (rest * 1000).round() - 100));
    expect(find.byKey(DuellKeys.dracheWahl), findsNothing,
        reason: 'Kurz vor Ablauf der Schonfrist: keine Antwort');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(DuellKeys.dracheWahl), findsOneWidget);
    expect(duell.dracheSterne, 1);
  }

  group('Kriterium 1: Eltern-Bereich offen – Duell steht beliebig lange still',
      () {
    testWidgets('Grund Eltern-Bereich an der zentralen Steuerung: 120 s lang '
        'keine Änderung, Funki gewinnt nicht; nach dem Schließen läuft das '
        'Duell mit unveränderter Restzeit weiter', (tester) async {
      final (duell, steuerung) = await pumpeMitPausenScope(tester);
      final rest = await startposition(tester, duell);

      steuerung.setzeGrund(PausenGrund.elternbereich, true);
      await tester.pump();
      await warteSekunden(tester, 120);
      erwarteEingefroren(tester, duell, rest);

      steuerung.setzeGrund(PausenGrund.elternbereich, false);
      await tester.pump();
      await erwarteWeiterlaufMitRest(tester, duell, mindestRest: rest);
    });

    testWidgets('Knappe Restzeit (0,7 s): 60 s Eltern-Bereich, Funki gewinnt '
        'nicht; nach dem Schließen 2 s Schonfrist', (tester) async {
      final (duell, steuerung) = await pumpeMitPausenScope(tester);
      final rest = await knappeRestzeit(tester, duell);

      steuerung.setzeGrund(PausenGrund.elternbereich, true);
      await warteSekunden(tester, 60);
      erwarteEingefroren(tester, duell, rest);

      steuerung.setzeGrund(PausenGrund.elternbereich, false);
      await tester.pump();
      await erwarteSchonfrist(tester, duell);
    });

    testWidgets('Pause während des kurzen Feierns: Feier läuft erst nach dem '
        'Schließen weiter, nächste Aufgabe mit voller Antwortzeit',
        (tester) async {
      final (duell, steuerung) = await pumpeMitPausenScope(tester);
      duell.debugAntworteRichtig();
      await tester.pump(const Duration(milliseconds: 400));
      expect(duell.phase, DuellPhase.erfolg);
      expect(duell.erfolgsRest, closeTo(1.0, 0.05));

      steuerung.setzeGrund(PausenGrund.elternbereich, true);
      await warteSekunden(tester, 60);
      expect(duell.phase, DuellPhase.erfolg,
          reason: 'Feier-Phase läuft bei offenem Eltern-Bereich nicht ab');
      expect(duell.kindSterne, 1);
      expect(duell.dracheSterne, 0);

      steuerung.setzeGrund(PausenGrund.elternbereich, false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1100));
      expect(duell.phase, DuellPhase.frage);
      expect(duell.level, 2);
      expect(duell.dracheRest, closeTo(funkiZeit, 0.05),
          reason: 'Die neue Aufgabe startet mit voller Antwortzeit');
    });

    testWidgets('Eltern-Bereich-Grund weg, ohne dass das Duell pausierte: '
        'Restzeit unverändert', (tester) async {
      final (duell, steuerung) = await pumpeMitPausenScope(tester);
      final rest = await startposition(tester, duell);

      steuerung.setzeGrund(PausenGrund.elternbereich, false);
      await tester.pump();
      expect(steuerung.pausiert, isFalse);
      await erwarteWeiterlaufMitRest(tester, duell, mindestRest: rest);
    });
  });

  group('Kriterium 2: Bottom-Sheet offen – Duell-Zustand ändert sich nicht', () {
    testWidgets('AppBottomSheet.zeigen über dem Duell: 60 s keine Änderung; '
        'nach dem Schließen Restzeit unverändert, dann antwortet Funki',
        (tester) async {
      final (duell, steuerung) = await pumpeMitPausenScope(tester);
      final rest = await startposition(tester, duell);

      final context = tester.element(find.byType(DuellScreen));
      final offen = AppBottomSheet.zeigen<void>(
        context,
        builder: (_) => const SizedBox(height: 240, child: Text('Sheet')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Sheet'), findsOneWidget);
      expect(steuerung.aktiveGruende, {PausenGrund.bottomSheet});

      await warteSekunden(tester, 60);
      erwarteEingefroren(tester, duell, rest);

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await offen;
      await tester.pump();
      expect(steuerung.aktiveGruende, isEmpty);
      await erwarteWeiterlaufMitRest(tester, duell, mindestRest: rest);
      expect(find.text('Sheet'), findsNothing,
          reason: 'Das Sheet ist geschlossen');
    });

    testWidgets('Knappe Restzeit im Sheet: nach dem Schließen 2 s Schonfrist',
        (tester) async {
      final (duell, steuerung) = await pumpeMitPausenScope(tester);
      final rest = await knappeRestzeit(tester, duell);

      final context = tester.element(find.byType(DuellScreen));
      final offen = AppBottomSheet.zeigen<void>(
        context,
        builder: (_) => const SizedBox(height: 240, child: Text('Sheet')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await warteSekunden(tester, 30);
      erwarteEingefroren(tester, duell, rest);

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await offen;
      await tester.pump();
      expect(steuerung.aktiveGruende, isEmpty);
      await erwarteSchonfrist(tester, duell);
    });

    testWidgets('Fremdes showModalBottomSheet (ohne AppBottomSheet) zählt der '
        'Navigator-Beobachter: Duell steht still, Tipp daneben setzt fort',
        (tester) async {
      final (duell, steuerung) = await pumpeMitPausenScope(tester);
      final rest = await startposition(tester, duell);

      final context = tester.element(find.byType(DuellScreen));
      final offen = showModalBottomSheet<void>(
        context: context,
        builder: (_) => const SizedBox(height: 240, child: Text('roh')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(steuerung.pausiert, isTrue,
          reason: 'Jedes offene Sheet pausiert – auch ohne den Einstieg');
      await warteSekunden(tester, 30);
      erwarteEingefroren(tester, duell, rest);

      await tester.tapAt(const Offset(10, 10));
      await offen;
      await tester.pump();
      expect(steuerung.pausiert, isFalse);
      await erwarteWeiterlaufMitRest(tester, duell, mindestRest: rest);
    });
  });

  group('Kriterium 3: Hintergrundwechsel über die zentrale Steuerung', () {
    testWidgets('Mit App-Wurzel: Der Lifecycle-Beobachter der Steuerung pausiert '
        'das Duell 30 s; nach Rückkehr gleiche Restzeit, kein Nachteil',
        (tester) async {
      resetLifecycleNachTest(tester);
      final (duell, steuerung) = await pumpeMitPausenScope(
        tester,
        mitLifecycleBeobachter: true,
      );
      await tester.pump(const Duration(milliseconds: 500));
      // 0,3 s Anlauf + 0,5 s: Bedenkzeit − 0,8 s (heute 11,2 s).
      final nachStart = funkiZeit - 0.8;
      expect(duell.dracheRest, closeTo(nachStart, 0.05));

      tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.inactive,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(steuerung.aktiveGruende, {PausenGrund.hintergrund});
      await warteSekunden(tester, 30);
      erwarteEingefroren(tester, duell, nachStart);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(steuerung.aktiveGruende, isEmpty);
      await erwarteWeiterlaufMitRest(tester, duell, mindestRest: nachStart);
    });

    testWidgets('Knappe Restzeit im Hintergrund: nach Rückkehr mindestens 2 s '
        'Schonfrist (AP7 weiter über die Steuerung)', (tester) async {
      resetLifecycleNachTest(tester);
      final (duell, steuerung) = await pumpeMitPausenScope(
        tester,
        mitLifecycleBeobachter: true,
      );
      final rest = await knappeRestzeit(tester, duell);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await warteSekunden(tester, 30);
      erwarteEingefroren(tester, duell, rest);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await erwarteSchonfrist(tester, duell);
    });

    testWidgets('Eltern-Bereich offen, App geht in den Hintergrund und kehrt '
        'zurück, dann schließt der Eltern-Bereich: durchgehend pausiert, erst '
        'dann läuft es weiter', (tester) async {
      resetLifecycleNachTest(tester);
      final (duell, steuerung) = await pumpeMitPausenScope(
        tester,
        mitLifecycleBeobachter: true,
      );
      final rest = await knappeRestzeit(tester, duell);

      steuerung.setzeGrund(PausenGrund.elternbereich, true);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await warteSekunden(tester, 30);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(steuerung.aktiveGruende, {PausenGrund.elternbereich});
      expect(duell.dracheRest, closeTo(rest, 0.001),
          reason: 'Mit noch offenem Eltern-Bereich läuft nichts weiter');

      await warteSekunden(tester, 30);
      erwarteEingefroren(tester, duell, rest);

      steuerung.setzeGrund(PausenGrund.elternbereich, false);
      await tester.pump();
      expect(steuerung.pausiert, isFalse);
      await erwarteSchonfrist(tester, duell);
    });
  });

  group('Isolierter Screen ohne App-Wurzel (eigene Steuerung)', () {
    testWidgets('Lifecycle weiter wie AP7: paused stoppt, resumed sichert 2 s',
        (tester) async {
      resetLifecycleNachTest(tester);
      final duell = await pumpeIsoliert(tester);
      final rest = await knappeRestzeit(tester, duell);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 30));
      erwarteEingefroren(tester, duell, rest);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await erwarteSchonfrist(tester, duell);
    });

    testWidgets('Eltern-Bereich wie ein Erwachsener: Langer Druck auf den '
        'Lautsprecher → Sperre 30 s offen → Aufgabe gelöst → Sheet 60 s offen → '
        'Schließen: Funki hat nie geantwortet, Restzeit bleibt', (tester) async {
      final duell = await pumpeIsoliert(tester);
      await startposition(tester, duell);

      // Langer Druck auf den Lautsprecher: Erst die Erwachsenen-Sperre.
      await tester.longPress(find.byKey(touchKey('ton')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(SperreKeys.dialog), findsOneWidget);
      // Stand beim Öffnen der Sperre (der lange Druck selbst kostet Zeit).
      final rest = duell.dracheRest;
      expect(rest, greaterThan(5), reason: 'Voraussetzung: lange Restzeit');

      // 30 s Sperre: Der Erwachsene rechnet – das Duell steht schon still.
      await warteSekunden(tester, 30);
      erwarteEingefroren(tester, duell, rest);

      // Aufgabe gelöst: Das Eltern-Sheet öffnet.
      await loeseSperre(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(SperreKeys.dialog), findsNothing);
      expect(find.text('Lautstärke'), findsOneWidget,
          reason: 'Das Eltern-Sheet ist offen');

      // 60 s im Eltern-Bereich: keine Änderung am Duell.
      await warteSekunden(tester, 60);
      erwarteEingefroren(tester, duell, rest);

      // Schließen (Zurück-Taste): Restzeit bleibt, kein Nachteil.
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pump();
      await erwarteWeiterlaufMitRest(tester, duell, mindestRest: rest);
      expect(find.text('Lautstärke'), findsNothing,
          reason: 'Das Eltern-Sheet ist geschlossen');
      expect(tester.takeException(), isNull);
    });

    testWidgets('Eltern-Bereich bei knapper Restzeit: nach dem Schließen 2 s '
        'Schonfrist statt sofortigem Treffer', (tester) async {
      final duell = await pumpeIsoliert(tester);
      // Bis auf 1,7 s Rest spielen (Bedenkzeit − 0,3 s Anlauf − 2 s, heute
      // 10 s): Beim Öffnen der Sperre ist die Restzeit kürzer als die
      // Schonfrist – nach dem Schließen müsste Funki ohne Schonfrist sofort
      // treffen.
      await warteSekunden(tester, funkiZeit.round() - 2);
      expect(duell.dracheRest, closeTo(1.7, 0.05));

      await tester.longPress(find.byKey(touchKey('ton')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(SperreKeys.dialog), findsOneWidget);
      final rest = duell.dracheRest;
      expect(rest, inInclusiveRange(1.0, 1.9),
          reason: 'Weniger als 2 s Rest, als die Sperre öffnet');
      await warteSekunden(tester, 30);
      erwarteEingefroren(tester, duell, rest);

      await loeseSperre(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Lautstärke'), findsOneWidget);

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pump();
      await erwarteSchonfrist(tester, duell);
    });

    testWidgets('Abbruch der Sperre mit X: Das Duell läuft an gleicher Stelle '
        'weiter', (tester) async {
      final duell = await pumpeIsoliert(tester);
      await startposition(tester, duell);

      await tester.longPress(find.byKey(touchKey('ton')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(SperreKeys.dialog), findsOneWidget);
      final rest = duell.dracheRest;
      await warteSekunden(tester, 20);
      erwarteEingefroren(tester, duell, rest);

      await tester.tap(find.byKey(SperreKeys.schliessen));
      await tester.pump();
      await erwarteWeiterlaufMitRest(tester, duell, mindestRest: rest);
      expect(find.byKey(SperreKeys.dialog), findsNothing);
      expect(find.text('Lautstärke'), findsNothing,
          reason: 'Ohne bestandene Sperre öffnet das Sheet nicht');
    });
  });

  group('Echte App-Wurzel (LernolinoApp)', () {
    Future<void> starteApp(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        LernolinoApp(
          key: UniqueKey(),
          progressController: controller,
          duellSeed: 3,
          schatzSeed: 3,
          marktSeed: 3,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const ValueKey<String>('home-duell')));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.byType(DuellScreen).hitTestable(), findsOneWidget);
      expect(find.byKey(DuellKeys.dracheDenkt), findsOneWidget);
    }

    /// Gefüllte Sterne (Grafik `stern`) einer Spielerkarte – so liest ein Kind
    /// den Punktestand.
    int sterne(WidgetTester tester, Key karte) => find
        .descendant(
          of: find.byKey(karte),
          matching: find.byWidgetPredicate(
            (w) => w is Image && _assetVon(w) == BilderbuchAssets.stern,
          ),
        )
        .evaluate()
        .length;

    /// Prüft am Sichtbaren, dass Funki noch überlegt und niemand einen Stern
    /// hat.
    void erwarteFunkiDenktNoch(WidgetTester tester, String text) {
      expect(find.byKey(DuellKeys.dracheWahl), findsNothing,
          reason: '$text: Funki hat nicht geantwortet');
      expect(find.byKey(DuellKeys.dracheDenkt), findsOneWidget,
          reason: '$text: Funki überlegt noch');
      expect(sterne(tester, DuellKeys.kindSterne), 0,
          reason: '$text: Kein Stern fürs Kind');
      expect(sterne(tester, DuellKeys.dracheSterne), 0,
          reason: '$text: Funki hat keinen Stern');
    }

    /// Wartet in 100-ms-Schritten, bis Funki antwortet, und liefert die
    /// verstrichene Dauer; nach [hoechstens] ohne Antwort scheitert der Test.
    Future<Duration> warteBisFunkiAntwortet(
      WidgetTester tester, {
      Duration hoechstens = const Duration(seconds: 10),
    }) async {
      var verstrichen = Duration.zero;
      while (find.byKey(DuellKeys.dracheWahl).evaluate().isEmpty) {
        if (verstrichen >= hoechstens) {
          fail('Funki hat auch nach ${hoechstens.inSeconds} s nicht geantwortet.');
        }
        await tester.pump(const Duration(milliseconds: 100));
        verstrichen += const Duration(milliseconds: 100);
      }
      return verstrichen;
    }

    /// Löst die aktuelle Aufgabe wie ein Kind (Kontrolle des Stern-Zählers):
    /// wartet auf bedienbare Antwort-Blasen, liest den Zauberspruch
    /// („a + b“, „a − b“, „a × b“, „a ÷ b“), tippt die passende Blase.
    Future<void> loeseAktuelleAufgabe(WidgetTester tester) async {
      AntwortBlase? richtige;
      var index = -1;
      for (var versuch = 0; versuch < 60 && richtige == null; versuch++) {
        final text = tester
            .widget<Text>(
              find.descendant(
                of: find.byKey(DuellKeys.zauberspruch),
                matching: find.byType(Text),
              ),
            )
            .data!;
        final m = RegExp(r'^(\d+)\s*([+−×÷])\s*(\d+)$').firstMatch(text)!;
        final a = int.parse(m.group(1)!);
        final b = int.parse(m.group(3)!);
        final loesung = switch (m.group(2)) {
          '+' => a + b,
          '−' => a - b,
          '×' => a * b,
          _ => a ~/ b,
        };
        for (var i = 0; i < 6; i++) {
          final finder = find.descendant(
            of: find.byKey(DuellKeys.antwort(i)),
            matching: find.byType(AntwortBlase),
          );
          if (finder.evaluate().isEmpty) continue;
          final blase = tester.widget<AntwortBlase>(finder);
          if (blase.enabled && blase.zahl == loesung) {
            richtige = blase;
            index = i;
            break;
          }
        }
        if (richtige == null) await tester.pump(const Duration(milliseconds: 100));
      }
      expect(richtige, isNotNull, reason: 'Eine bedienbare Blase mit der Lösung');
      await tester.tap(find.byKey(ValueKey<String>('touch-antwort-duell-$index')));
      await tester.pump(const Duration(milliseconds: 200));
    }

    testWidgets('Eltern-Bereich über dem laufenden Duell (Sperre 30 s + Sheet '
        '60 s): Funki gewinnt nicht, nach dem Schließen läuft das Duell weiter',
        (tester) async {
      await starteApp(tester);
      await tester.pump(const Duration(milliseconds: 500));
      erwarteFunkiDenktNoch(tester, 'Vor dem Eltern-Bereich');

      await tester.longPress(find.byKey(touchKey('ton')).hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(SperreKeys.dialog).hitTestable(), findsOneWidget);
      await warteSekunden(tester, 30);
      erwarteFunkiDenktNoch(tester, '30 s Sperre offen');

      await loeseSperre(tester);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Lautstärke').hitTestable(), findsOneWidget);
      await warteSekunden(tester, 60);
      erwarteFunkiDenktNoch(tester, '60 s Eltern-Sheet offen');

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Lautstärke'), findsNothing);
      erwarteFunkiDenktNoch(tester, 'Unmittelbar nach dem Schließen');
      await tester.pump(const Duration(milliseconds: 1900));
      erwarteFunkiDenktNoch(tester, '1,9 s nach dem Schließen');
      await warteBisFunkiAntwortet(tester);
      // Kontrolle des Stern-Zählers und des Weiterlaufs: Das Kind löst die
      // (ggf. nächste) Aufgabe selbst und bekommt den Stern.
      await loeseAktuelleAufgabe(tester);
      expect(sterne(tester, DuellKeys.kindSterne), 1,
          reason: 'Der Stern-Zähler lässt sich lesen; das Duell läuft weiter');
      expect(tester.takeException(), isNull);
    });

    testWidgets('Hintergrundwechsel in der echten Wurzel: Duell steht 30 s, '
        'Rückkehr ohne Nachteil', (tester) async {
      resetLifecycleNachTest(tester);
      await starteApp(tester);
      await tester.pump(const Duration(milliseconds: 500));

      tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.inactive,
      );
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 30));
      erwarteFunkiDenktNoch(tester, '30 s im Hintergrund');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      erwarteFunkiDenktNoch(tester, 'Unmittelbar nach Rückkehr');
      await tester.pump(const Duration(milliseconds: 1900));
      erwarteFunkiDenktNoch(tester, '1,9 s nach Rückkehr');
      await warteBisFunkiAntwortet(tester);
      expect(find.byKey(DuellKeys.dracheWahl), findsOneWidget,
          reason: 'Nach Rückkehr antwortet Funki normal');
      await loeseAktuelleAufgabe(tester);
      expect(sterne(tester, DuellKeys.kindSterne), 1,
          reason: 'Das Duell läuft nach der Rückkehr normal weiter');
      expect(tester.takeException(), isNull);
    });
  });
}
