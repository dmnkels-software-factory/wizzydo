import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/audio/audio_scope.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/audio/sound_backend.dart';
import 'package:lernolino/core/pause/app_bottom_sheet.dart';
import 'package:lernolino/core/pause/app_lifecycle_beobachter.dart';
import 'package:lernolino/core/pause/pausen_scope.dart';
import 'package:lernolino/core/pause/pausen_steuerung.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/games/schatzsuche/screen.dart';
import 'package:lernolino/games/schatzsuche/welt.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:material_ui/material_ui.dart';

import '../helfer/sperre_helfer.dart';

/// Der Stand der Runde: Restzeit des Fensters, Spielzeit und das Glühen
/// der Truhe (Sicht-Seite der Restzeit).
typedef Stand = ({double rest, double dauer, double gluehen});

/// Issue #88 AP2 – „Schatzsuche pausiert, Truhen-Zeitfenster frieren ein“
/// (Kriterien 4 und 5):
///
/// 4. Ist während der Schatzsuche der Eltern-Bereich oder ein Bottom-Sheet
///    offen, laufen die Truhen-Zeitfenster nicht ab.
/// 5. Wechselt die App während der Schatzsuche in den Hintergrund, stehen
///    Spielzeit und Truhen-Zeitfenster still.
///
/// Die Schatzsuche hängt an der zentralen [PausenSteuerung] der App: Der
/// Eltern-Bereich (`showElternBereich`, ab dem langen Druck inklusive
/// Erwachsenen-Sperre), jedes modale Bottom-Sheet ([AppBottomSheet.zeigen]
/// bzw. der Navigator-Beobachter der Wurzel) und der Hintergrundwechsel
/// ([AppLifecycleBeobachter]) melden dort ihren Grund; die Welt
/// ([SchatzWelt], Flame) stoppt ihren Spiel-Loop, sodass kein `tick` mehr
/// läuft. Alle Fristen der Runde sind Restdauern (`restZeit`, `wechselRest`,
/// `dauerSekunden`) – sie bleiben während der Pause unverändert, und nach
/// dem Fortsetzen läuft das Fenster genau so lange weiter, wie es beim
/// Öffnen offen war. Die Tests pumpen den Screen einmal mit Scope (wie in
/// der App-Wurzel), einmal allein (eigene Steuerung des Screens) und
/// zuletzt in der echten App-Wurzel.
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

  /// Klasse 1, erste Truhe: Zeitfenster 26 s (Entwurf, Abschnitt 4).
  final fenster = SchatzRunde.fensterFuerTruhe(index: 0, klasse: 1);

  SchatzRunde neueRunde() => SchatzRunde(
    klasse: 1,
    rng: math.Random(42),
    antwortMelder: controller.erfasseMatheAntwort,
  );

  /// Die Welt des Screens – über das GameWidget gelesen (der Screen hat
  /// keinen öffentlichen Zugang zur Welt; in der echten Wurzel ebenso).
  SchatzWelt weltVon(WidgetTester tester) =>
      tester
              .widget<GameWidget<SchatzWelt>>(
                find.byWidgetPredicate(
                  (w) => w is GameWidget && w.game is SchatzWelt,
                ),
              )
              .game!;

  /// Schatzsuche-Screen unter einem [PausenScope] – wie in der App-Wurzel;
  /// die Steuerung gehört dem Testfall (statt der App-Wurzel).
  Future<(SchatzRunde, PausenSteuerung)> pumpeMitPausenScope(
    WidgetTester tester, {
    bool mitLifecycleBeobachter = false,
  }) async {
    final runde = neueRunde();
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
            home: SchatzsucheScreen(key: UniqueKey(), runde: runde),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return (runde, steuerung);
  }

  /// Schatzsuche-Screen allein (ohne App-Wurzel): Der Screen bringt seine
  /// eigene Steuerung mit und beobachtet den Lifecycle selbst. Mit Ton-Dienst,
  /// damit die Kopfleiste den Lautsprecher-Knopf (Zugang zum Eltern-Bereich)
  /// trägt.
  Future<SchatzRunde> pumpeIsoliert(WidgetTester tester) async {
    final runde = neueRunde();
    final audio = AudioService(backend: NoopSoundBackend.instance);
    addTearDown(audio.dispose);
    await tester.pumpWidget(
      AudioScope(
        service: audio,
        child: ProgressScope(
          controller: controller,
          child: MaterialApp(
            home: SchatzsucheScreen(key: UniqueKey(), runde: runde),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return runde;
  }

  Stand stand(WidgetTester tester, SchatzRunde runde) => (
    rest: runde.restZeit,
    dauer: runde.dauerSekunden,
    gluehen: weltVon(tester).ansicht.fackelAnteil,
  );

  /// Lässt 1 s verstreichen und prüft den Ausgangszustand: Die Frage läuft,
  /// das Fenster ist weit offen, nichts ist abgelaufen.
  Future<Stand> startposition(WidgetTester tester, SchatzRunde runde) async {
    await warteSekunden(tester, 1);
    expect(runde.phase, SchatzRundenPhase.frage);
    expect(
      runde.restZeit,
      inExclusiveRange(fenster - 2, fenster),
      reason: 'Voraussetzung: das erste Fenster läuft',
    );
    expect(runde.dauerSekunden, inExclusiveRange(0, 2));
    return stand(tester, runde);
  }

  /// Lässt das Zeitfenster fast ablaufen: genau 0,5 s Rest.
  Future<Stand> knappeRestzeit(WidgetTester tester, SchatzRunde runde) async {
    await startposition(tester, runde);
    await tester.pump(
      Duration(milliseconds: ((runde.restZeit - 0.5) * 1000).round()),
    );
    expect(runde.restZeit, closeTo(0.5, 0.001));
    expect(runde.versuche, 0);
    return stand(tester, runde);
  }

  /// Prüft, dass die Runde während der Pause nicht weitergelaufen ist:
  /// Zeitfenster, Spielzeit, Glühen, Versuche – und dass der Loop der Welt
  /// wirklich gestoppt ist (keine stille Weiternutzung von Frames).
  void erwarteEingefroren(WidgetTester tester, SchatzRunde runde, Stand stand) {
    final welt = weltVon(tester);
    expect(welt.paused, isTrue, reason: 'Der Spiel-Loop der Welt ist gestoppt');
    expect(
      runde.restZeit,
      stand.rest,
      reason: 'Das Zeitfenster der Truhe läuft nicht ab',
    );
    expect(
      runde.dauerSekunden,
      stand.dauer,
      reason: 'Die Spielzeit steht still',
    );
    expect(
      welt.ansicht.fackelAnteil,
      stand.gluehen,
      reason: 'Das Glühen der Truhe zeigt unverändert die Restzeit',
    );
    expect(runde.versuche, 0, reason: 'Kein Zeitfenster ist abgelaufen');
    expect(runde.phase, SchatzRundenPhase.frage);
    expect(runde.station, 0);
    expect(runde.geoeffneteTruhen, 0);
    expect(
      find.text(SchatzTexte.hinweis),
      findsNothing,
      reason: 'Kein „Fackel aus“-Hinweis während der Pause',
    );
  }

  /// Nach dem Fortsetzen: Restzeit unverändert (kein Nachteil, keine
  /// Verkürzung, kein Nachholjagd), dann läuft das Fenster nach genau der
  /// Restzeit ab – dieselbe Aufgabe kommt mit neuem Fenster erneut.
  Future<void> erwarteWeiterlaufMitRest(
    WidgetTester tester,
    SchatzRunde runde, {
    required double rest,
  }) async {
    final beimFortsetzen = runde.restZeit;
    expect(
      beimFortsetzen,
      greaterThanOrEqualTo(rest - 0.001),
      reason: 'Restzeit bleibt (kein Nachteil, keine Verkürzung)',
    );
    expect(weltVon(tester).paused, isFalse, reason: 'Der Loop läuft wieder');
    final ganz = (rest - 0.6).floor();
    await warteSekunden(tester, ganz);
    expect(
      runde.versuche,
      0,
      reason: 'Noch ${rest - ganz} s übrig: Fenster nicht abgelaufen',
    );
    await tester.pump(
      Duration(milliseconds: ((rest - ganz + 0.2) * 1000).round()),
    );
    expect(
      runde.restZeit,
      closeTo(fenster, 0.001),
      reason: 'Fenster nach genau der Restzeit abgelaufen: dieselbe Aufgabe '
          'kommt mit neuem Fenster erneut',
    );
    expect(
      runde.versuche,
      0,
      reason: 'Der Zeitablauf zählt nicht als Versuch (Issue #2)',
    );
    expect(
      find.text(SchatzTexte.hinweis),
      findsNothing,
      reason: 'Nach dem Zeitablauf steht kein „Fast! Probier es nochmal.“ '
          '(Issue #2)',
    );
  }

  /// Nach dem Fortsetzen mit knapper Restzeit (0,5 s): 0,3 s nichts, dann
  /// läuft das Fenster nach genau der Restzeit ab – dieselbe Aufgabe kommt
  /// mit einem vollen neuen Fenster; das kostet keinen Versuch (Issue #2).
  Future<void> erwarteAblaufNachKnappeRest(
    WidgetTester tester,
    SchatzRunde runde,
  ) async {
    await tester.pump(const Duration(milliseconds: 300));
    expect(runde.restZeit, closeTo(0.2, 0.01),
        reason: '0,3 s nach dem Fortsetzen: noch offen');
    expect(runde.versuche, 0);
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      runde.restZeit,
      fenster,
      reason: 'Nach 0,6 s: Fenster abgelaufen, das neue beginnt voll – die '
          'Pause zählt nicht',
    );
    expect(
      runde.versuche,
      0,
      reason: 'Der Zeitablauf zählt nicht als Versuch (Issue #2)',
    );
    expect(
      find.text(SchatzTexte.hinweis),
      findsNothing,
      reason: 'Kein „Fast! Probier es nochmal.“ nach dem Zeitablauf (Issue #2)',
    );
  }

  group(
    'Kriterium 4: Eltern-Bereich offen – Truhen-Zeitfenster läuft nicht ab',
    () {
      testWidgets(
        'Grund Eltern-Bereich an der zentralen Steuerung: 120 s lang keine '
        'Änderung an Fenster, Spielzeit und Glühen; nach dem Schließen läuft '
        'das Fenster nach genau der Restzeit ab',
        (tester) async {
          final (runde, steuerung) = await pumpeMitPausenScope(tester);
          final vor = await startposition(tester, runde);

          steuerung.setzeGrund(PausenGrund.elternbereich, true);
          await tester.pump();
          await warteSekunden(tester, 120);
          erwarteEingefroren(tester, runde, vor);

          steuerung.setzeGrund(PausenGrund.elternbereich, false);
          await tester.pump();
          await erwarteWeiterlaufMitRest(tester, runde, rest: vor.rest);
        },
      );

      testWidgets(
        'Knappe Restzeit (0,5 s): 60 s Eltern-Bereich, das Fenster läuft '
        'nicht ab; nach dem Schließen genau 0,5 s offen',
        (tester) async {
          final (runde, steuerung) = await pumpeMitPausenScope(tester);
          final vor = await knappeRestzeit(tester, runde);

          steuerung.setzeGrund(PausenGrund.elternbereich, true);
          await warteSekunden(tester, 60);
          erwarteEingefroren(tester, runde, vor);

          steuerung.setzeGrund(PausenGrund.elternbereich, false);
          await tester.pump();
          await erwarteAblaufNachKnappeRest(tester, runde);
        },
      );

      testWidgets(
        'Pause während des Laufs zur nächsten Truhe: Der Lauf steht still, '
        'die nächste Station kommt erst nach dem Schließen',
        (tester) async {
          final (runde, steuerung) = await pumpeMitPausenScope(tester);
          await tester.pump(const Duration(milliseconds: 500));
          runde.debugLoeseTruhe();
          await tester.pump(const Duration(milliseconds: 400));
          expect(runde.phase, SchatzRundenPhase.wechsel);
          expect(
            runde.wechselRest,
            closeTo(SchatzRunde.wechselDauer - 0.4, 0.05),
          );
          expect(runde.geoeffneteTruhen, 1);
          final wechselRest = runde.wechselRest;
          final dauer = runde.dauerSekunden;
          final offen = weltVon(tester).ansicht.offen.first;

          steuerung.setzeGrund(PausenGrund.elternbereich, true);
          await tester.pump();
          await warteSekunden(tester, 60);
          expect(
            runde.phase,
            SchatzRundenPhase.wechsel,
            reason: 'Der Lauf zur nächsten Truhe läuft nicht ab',
          );
          expect(runde.wechselRest, wechselRest);
          expect(runde.dauerSekunden, dauer);
          expect(runde.station, 0);
          expect(
            weltVon(tester).ansicht.offen.first,
            offen,
            reason: 'Die Öffnungs-Animation der Truhe steht ebenfalls still',
          );

          steuerung.setzeGrund(PausenGrund.elternbereich, false);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(
            runde.phase,
            SchatzRundenPhase.wechsel,
            reason: 'Der Lauf setzt bei der Restdauer fort, nicht von vorn',
          );
          expect(runde.wechselRest, closeTo(wechselRest - 0.4, 0.001));
          await tester.pump(
            Duration(milliseconds: (wechselRest * 1000).round()),
          );
          expect(runde.phase, SchatzRundenPhase.frage);
          expect(
            runde.station,
            1,
            reason: 'Der Lauf endet an der nächsten Truhe',
          );
          expect(
            runde.restZeit,
            SchatzRunde.fensterFuerTruhe(index: 1, klasse: 1),
            reason: 'Das Fenster der zweiten Truhe (24 s) beginnt frisch',
          );
          expect(find.text(SchatzTexte.lob), findsNothing);
        },
      );

      testWidgets(
        'Eltern-Bereich-Grund weg, ohne dass die Schatzsuche pausierte: '
        'Zeit läuft normal weiter',
        (tester) async {
          final (runde, steuerung) = await pumpeMitPausenScope(tester);
          final vor = await startposition(tester, runde);

          steuerung.setzeGrund(PausenGrund.elternbereich, false);
          await tester.pump();
          expect(steuerung.pausiert, isFalse);
          expect(weltVon(tester).paused, isFalse);
          await erwarteWeiterlaufMitRest(tester, runde, rest: vor.rest);
        },
      );
    },
  );

  group(
    'Kriterium 4: Bottom-Sheet offen – Truhen-Zeitfenster läuft nicht ab',
    () {
      testWidgets(
        'AppBottomSheet.zeigen über der Schatzsuche: 60 s keine Änderung; '
        'nach dem Schließen Restzeit unverändert, dann läuft das Fenster ab',
        (tester) async {
          final (runde, steuerung) = await pumpeMitPausenScope(tester);
          final vor = await startposition(tester, runde);

          final context = tester.element(find.byType(SchatzsucheScreen));
          final offen = AppBottomSheet.zeigen<void>(
            context,
            builder: (_) => const SizedBox(height: 240, child: Text('Sheet')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text('Sheet'), findsOneWidget);
          expect(steuerung.aktiveGruende, {PausenGrund.bottomSheet});

          await warteSekunden(tester, 60);
          erwarteEingefroren(tester, runde, vor);

          tester.state<NavigatorState>(find.byType(Navigator)).pop();
          await offen;
          await tester.pump();
          expect(steuerung.aktiveGruende, isEmpty);
          await erwarteWeiterlaufMitRest(tester, runde, rest: vor.rest);
          expect(
            find.text('Sheet'),
            findsNothing,
            reason: 'Das Sheet ist geschlossen',
          );
        },
      );

      testWidgets(
        'Fremdes showModalBottomSheet (ohne AppBottomSheet) zählt der '
        'Navigator-Beobachter: Fenster steht still, Tipp daneben setzt fort',
        (tester) async {
          final (runde, steuerung) = await pumpeMitPausenScope(tester);
          final vor = await startposition(tester, runde);

          final context = tester.element(find.byType(SchatzsucheScreen));
          final offen = showModalBottomSheet<void>(
            context: context,
            builder: (_) => const SizedBox(height: 240, child: Text('roh')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(
            steuerung.pausiert,
            isTrue,
            reason: 'Jedes offene Sheet pausiert – auch ohne den Einstieg',
          );
          await warteSekunden(tester, 30);
          erwarteEingefroren(tester, runde, vor);

          await tester.tapAt(const Offset(10, 10));
          await offen;
          await tester.pump();
          expect(steuerung.pausiert, isFalse);
          await erwarteWeiterlaufMitRest(tester, runde, rest: vor.rest);
        },
      );
    },
  );

  group('Kriterium 5: Hintergrundwechsel über die zentrale Steuerung', () {
    testWidgets(
      'Mit App-Wurzel: Der Lifecycle-Beobachter pausiert die Schatzsuche '
      '30 s (inactive → hidden → paused) – Spielzeit und Fenster stehen '
      'still; Rückkehr ohne Nachteil',
      (tester) async {
        resetLifecycleNachTest(tester);
        final (runde, steuerung) = await pumpeMitPausenScope(
          tester,
          mitLifecycleBeobachter: true,
        );
        final vor = await startposition(tester, runde);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(steuerung.aktiveGruende, {PausenGrund.hintergrund});
        await warteSekunden(tester, 30);
        erwarteEingefroren(tester, runde, vor);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(steuerung.aktiveGruende, isEmpty);
        expect(
          runde.restZeit,
          vor.rest,
          reason: 'Der erste Frame nach der Rückkehr zieht keine Zeit ab',
        );
        await erwarteWeiterlaufMitRest(tester, runde, rest: vor.rest);
      },
    );

    testWidgets(
      'Knappe Restzeit im Hintergrund: nach Rückkehr läuft das Fenster '
      'nach genau der Restzeit ab',
      (tester) async {
        resetLifecycleNachTest(tester);
        final (runde, steuerung) = await pumpeMitPausenScope(
          tester,
          mitLifecycleBeobachter: true,
        );
        final vor = await knappeRestzeit(tester, runde);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await warteSekunden(tester, 30);
        erwarteEingefroren(tester, runde, vor);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(steuerung.aktiveGruende, isEmpty);
        await erwarteAblaufNachKnappeRest(tester, runde);
      },
    );

    testWidgets(
      'Eltern-Bereich offen, App geht in den Hintergrund und kehrt zurück, '
      'dann schließt der Eltern-Bereich: durchgehend pausiert, erst dann '
      'läuft das Fenster weiter',
      (tester) async {
        resetLifecycleNachTest(tester);
        final (runde, steuerung) = await pumpeMitPausenScope(
          tester,
          mitLifecycleBeobachter: true,
        );
        final vor = await knappeRestzeit(tester, runde);

        steuerung.setzeGrund(PausenGrund.elternbereich, true);
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await warteSekunden(tester, 30);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(steuerung.aktiveGruende, {PausenGrund.elternbereich});
        expect(
          runde.restZeit,
          vor.rest,
          reason: 'Mit noch offenem Eltern-Bereich läuft nichts weiter',
        );

        await warteSekunden(tester, 30);
        erwarteEingefroren(tester, runde, vor);

        steuerung.setzeGrund(PausenGrund.elternbereich, false);
        await tester.pump();
        expect(steuerung.pausiert, isFalse);
        await erwarteAblaufNachKnappeRest(tester, runde);
      },
    );
  });

  group('Rundenende und neue Runde', () {
    /// Spielt die Runde zu Ende (alle Truhen über den echten Antwort-Pfad).
    Future<void> rundeZuEnde(WidgetTester tester, SchatzRunde runde) async {
      while (runde.phase != SchatzRundenPhase.abgeschlossen) {
        if (runde.phase == SchatzRundenPhase.frage) {
          runde.debugLoeseTruhe();
        } else {
          runde.tick(SchatzRunde.wechselDauer);
        }
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Runde geschafft!'), findsOneWidget);
    }

    testWidgets('„Nochmal“ während einer Pause: Die neue Runde übernimmt den '
        'Pausenzustand und startet erst mit dem Fortsetzen', (tester) async {
      final (runde, steuerung) = await pumpeMitPausenScope(tester);
      await rundeZuEnde(tester, runde);

      steuerung.setzeGrund(PausenGrund.elternbereich, true);
      await tester.pump();
      await tester.tap(find.text('Nochmal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Runde geschafft!'), findsNothing);
      final welt = weltVon(tester);
      expect(welt.paused, isTrue, reason: 'Die neue Welt startet pausiert');
      expect(welt.runde.station, 0);

      await warteSekunden(tester, 30);
      expect(
        welt.runde.restZeit,
        fenster,
        reason: 'Das erste Fenster der neuen Runde steht noch voll',
      );
      expect(welt.runde.dauerSekunden, 0);

      steuerung.setzeGrund(PausenGrund.elternbereich, false);
      await tester.pump();
      expect(welt.paused, isFalse);
      await warteSekunden(tester, 1);
      expect(
        welt.runde.restZeit,
        closeTo(fenster - 1, 0.05),
        reason: 'Nach dem Fortsetzen läuft das Fenster',
      );
      // Das Kind kann die neue Runde spielen.
      welt.runde.debugLoeseTruhe();
      await tester.pump(const Duration(milliseconds: 200));
      expect(welt.runde.geoeffneteTruhen, 1);
      expect(find.text(SchatzTexte.lob), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Isolierter Screen ohne App-Wurzel (eigene Steuerung)', () {
    testWidgets(
      'Lifecycle weiter wie bisher: paused stoppt die Welt, resumed setzt '
      'sie mit unveränderter Restzeit fort',
      (tester) async {
        resetLifecycleNachTest(tester);
        final runde = await pumpeIsoliert(tester);
        final vor = await knappeRestzeit(tester, runde);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump(const Duration(seconds: 30));
        erwarteEingefroren(tester, runde, vor);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        await erwarteAblaufNachKnappeRest(tester, runde);
      },
    );

    testWidgets('Eltern-Bereich wie ein Erwachsener: Langer Druck auf den '
        'Lautsprecher → Sperre 30 s offen → Aufgabe gelöst → Sheet 60 s offen '
        '→ Schließen: Das Zeitfenster bleibt genau so lange offen wie beim '
        'Öffnen', (tester) async {
      final runde = await pumpeIsoliert(tester);
      final vor = await startposition(tester, runde);

      // Langer Druck auf den Lautsprecher: Erst die Erwachsenen-Sperre.
      await tester.longPress(find.byKey(touchKey('ton')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(SperreKeys.dialog), findsOneWidget);
      expect(
        weltVon(tester).paused,
        isTrue,
        reason: 'Schon während der Sperre steht die Schatzsuche still',
      );

      // 30 s Sperre: Der Erwachsene rechnet – das Zeitfenster steht still.
      await warteSekunden(tester, 30);
      erwarteEingefroren(tester, runde, vor);

      // Aufgabe gelöst: Das Eltern-Sheet öffnet.
      await loeseSperre(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(SperreKeys.dialog), findsNothing);
      expect(
        find.text('Lautstärke'),
        findsOneWidget,
        reason: 'Das Eltern-Sheet ist offen',
      );

      // 60 s im Eltern-Bereich: keine Änderung am Zeitfenster.
      await warteSekunden(tester, 60);
      erwarteEingefroren(tester, runde, vor);

      // Schließen (Zurück-Taste): Restzeit bleibt, kein Nachteil.
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pump();
      await erwarteWeiterlaufMitRest(tester, runde, rest: vor.rest);
      expect(
        find.text('Lautstärke'),
        findsNothing,
        reason: 'Das Eltern-Sheet ist geschlossen',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Abbruch der Sperre mit X: Das Zeitfenster läuft an gleicher Stelle '
      'weiter',
      (tester) async {
        final runde = await pumpeIsoliert(tester);
        final vor = await startposition(tester, runde);

        await tester.longPress(find.byKey(touchKey('ton')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byKey(SperreKeys.dialog), findsOneWidget);
        await warteSekunden(tester, 20);
        erwarteEingefroren(tester, runde, vor);

        await tester.tap(find.byKey(SperreKeys.schliessen));
        await tester.pump();
        await erwarteWeiterlaufMitRest(tester, runde, rest: vor.rest);
        expect(find.byKey(SperreKeys.dialog), findsNothing);
        expect(
          find.text('Lautstärke'),
          findsNothing,
          reason: 'Ohne bestandene Sperre öffnet das Sheet nicht',
        );
      },
    );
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
      await tester.tap(find.byKey(const ValueKey<String>('home-schatzsuche')));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.byType(SchatzsucheScreen).hitTestable(), findsOneWidget);
      expect(
        find.byKey(SchatzKeys.zauberspruch),
        findsOneWidget,
        reason: 'Die erste Aufgabe steht als Zauberspruch auf dem Band',
      );
    }

    /// Löst die aktuelle Aufgabe wie ein Kind: Zauberspruch lesen
    /// („a + b“, „a − b“), ausrechnen, den Kristall tippen.
    Future<void> loeseAktuelleAufgabe(WidgetTester tester) async {
      final text = tester
          .widget<Text>(
            find.descendant(
              of: find.byKey(SchatzKeys.zauberspruch),
              matching: find.byType(Text),
            ),
          )
          .data!;
      final m = RegExp(r'^(\d+)\s*([+−])\s*(\d+)$').firstMatch(text)!;
      final loesung = m.group(2) == '+'
          ? int.parse(m.group(1)!) + int.parse(m.group(3)!)
          : int.parse(m.group(1)!) - int.parse(m.group(3)!);
      await tester.tap(find.text('$loesung').hitTestable());
      await tester.pump(const Duration(milliseconds: 200));
    }

    testWidgets(
      'Eltern-Bereich über der laufenden Schatzsuche (Sperre 30 s + Sheet '
      '60 s): Das Zeitfenster läuft nicht ab; nach dem Schließen läuft die '
      'Runde weiter',
      (tester) async {
        await starteApp(tester);
        await tester.pump(const Duration(milliseconds: 500));
        final welt = weltVon(tester);
        final runde = welt.runde;
        expect(runde.phase, SchatzRundenPhase.frage);
        expect(
          runde.restZeit,
          inExclusiveRange(fenster - 2, fenster),
          reason: 'Voraussetzung: das erste Fenster läuft',
        );

        await tester.longPress(find.byKey(touchKey('ton')).hitTestable());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byKey(SperreKeys.dialog).hitTestable(), findsOneWidget);
        final vor = stand(tester, runde);

        await warteSekunden(tester, 30);
        expect(
          runde.restZeit,
          vor.rest,
          reason: '30 s Sperre offen: Fenster still',
        );

        await loeseSperre(tester);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Lautstärke').hitTestable(), findsOneWidget);
        await warteSekunden(tester, 60);
        expect(
          runde.restZeit,
          vor.rest,
          reason: '60 s Eltern-Sheet offen: Fenster still',
        );
        expect(runde.dauerSekunden, vor.dauer, reason: 'Spielzeit steht still');
        expect(runde.versuche, 0);
        expect(welt.paused, isTrue);

        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pump();
        expect(welt.paused, isFalse);
        expect(
          runde.restZeit,
          vor.rest,
          reason: 'Unmittelbar nach dem Schließen: Restzeit bleibt',
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Lautstärke'), findsNothing);
        // Das Fenster läuft nach genau der Restzeit ab und startet neu (seit
        // Issue #2 ohne Versuch und ohne Hinweis „Fast! Probier es nochmal.“),
        // die Aufgabe bleibt gestellt.
        final restJetzt = runde.restZeit;
        expect(
          restJetzt,
          closeTo(vor.rest - 0.4, 0.001),
          reason: 'Seit dem Schließen ist genau die Spielzeit vergangen',
        );
        await tester.pump(
          Duration(milliseconds: (restJetzt * 1000).round() + 100),
        );
        expect(
          runde.restZeit,
          closeTo(fenster, 0.001),
          reason: 'Das Zeitfenster ist nach der Restzeit neu gestartet',
        );
        expect(
          runde.versuche,
          0,
          reason: 'Der Zeitablauf zählt nicht als Versuch (Issue #2)',
        );
        expect(find.text(SchatzTexte.hinweis), findsNothing);
        // Kontrolle des Weiterlaufs: Das Kind löst die Aufgabe, die Truhe geht
        // auf.
        await loeseAktuelleAufgabe(tester);
        expect(runde.geoeffneteTruhen, 1);
        expect(find.text(SchatzTexte.lob), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Hintergrundwechsel in der echten Wurzel: Schatzsuche steht 30 s '
      'still, Rückkehr ohne Nachteil',
      (tester) async {
        resetLifecycleNachTest(tester);
        await starteApp(tester);
        await tester.pump(const Duration(milliseconds: 500));
        final welt = weltVon(tester);
        final runde = welt.runde;
        final vor = stand(tester, runde);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump(const Duration(seconds: 30));
        expect(welt.paused, isTrue);
        expect(
          runde.restZeit,
          vor.rest,
          reason: '30 s im Hintergrund: Fenster still',
        );
        expect(runde.dauerSekunden, vor.dauer, reason: 'Spielzeit steht still');
        expect(runde.versuche, 0);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(welt.paused, isFalse);
        expect(
          runde.restZeit,
          greaterThanOrEqualTo(vor.rest - 0.001),
          reason: 'Rückkehr ohne Nachteil',
        );
        await tester.pump(const Duration(seconds: 1));
        expect(
          runde.restZeit,
          closeTo(vor.rest - 1, 0.05),
          reason: 'Nach der Rückkehr läuft das Fenster normal weiter',
        );
        await loeseAktuelleAufgabe(tester);
        expect(runde.geoeffneteTruhen, 1);
        expect(find.text(SchatzTexte.lob), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
