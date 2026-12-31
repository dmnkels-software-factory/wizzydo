import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/games/schatzsuche/screen.dart';
import 'package:lernolino/games/schatzsuche/welt.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/home_shell.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/screens/treasure_hunt/antwort_kristall.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/widgets/hinweis_banner.dart';
import 'package:material_ui/material_ui.dart';

import '../golden/golden_helfer.dart' show bildMitAsset;

/// Widget-Tests der Zahlen-Schatzsuche (N10): Erreichbarkeit über den
/// Home-Screen, Zauberspruch + Antwort-Kristalle, falsche Antwort ohne
/// Abzug, Rundenende mit XP/Sternen/Schatz-Sticker und Fortschritts-
/// Anbindung an lib/progress; seit Issue 86 zählt jede falsche Option pro
/// Aufgabe höchstens einmal (Mehrfach-Tipps: Hinweis-Banner statt
/// Fehlerreaktion, kein weiterer Fehler); seit Issue #2 kostet Nachdenken
/// keine Sterne (AP2: beliebig lange Zeitfenster-Abläufe, nur richtige
/// Tipps → 3 Sterne; falsche Tipps zählen weiter und zeigen den Hinweis).
void main() {
  ProgressController controller = ProgressController();

  Future<SchatzRunde> pumpe(
    WidgetTester tester, {
    SchatzRunde? runde,
    int klasse = 1,
  }) async {
    final eigene =
        runde ??
        SchatzRunde(
          klasse: klasse,
          rng: math.Random(42),
          antwortMelder: controller.erfasseMatheAntwort,
        );
    await tester.pumpWidget(
      ProgressScope(
        controller: controller,
        child: MaterialApp(home: SchatzsucheScreen(runde: eigene)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return eigene;
  }

  setUp(() {
    controller = ProgressController();
    addTearDown(controller.dispose);
  });

  testWidgets('Start: Zauberspruch und 3 Antwort-Kristalle (Klasse 1)', (
    tester,
  ) async {
    final runde = await pumpe(tester);

    expect(
      find.byKey(const ValueKey<String>('schatz-zauberspruch')),
      findsOneWidget,
    );
    expect(runde.aufgabe, isNotNull);
    expect(
      find.text(runde.aufgabe!.zauberspruch),
      findsOneWidget,
      reason: 'Der Zauberspruch steht auf dem Band',
    );
    // Klasse 1: 3 Optionen als Kristalle.
    for (var i = 0; i < 3; i++) {
      expect(find.byKey(ValueKey<String>('schatz-antwort-$i')), findsOneWidget);
    }
    expect(
      find.byKey(const ValueKey<String>('schatz-antwort-3')),
      findsNothing,
    );
  });

  testWidgets(
    'Falsche Antwort: freundlicher Hinweis, kein Abzug, neuer Versuch',
    (tester) async {
      final runde = await pumpe(tester);
      final frage = runde.aufgabe!;
      final falsch = frage.optionen.firstWhere((o) => o != frage.antwort);

      await tester.tap(find.text('$falsch'));
      await tester.pump(const Duration(milliseconds: 120));

      expect(
        find.text('Fast! Probier es nochmal.'),
        findsOneWidget,
        reason: 'Freundlicher Anreiz statt Bestrafung',
      );
      expect(
        find.text(frage.zauberspruch),
        findsOneWidget,
        reason: 'Aufgabe bleibt gestellt',
      );
      expect(runde.geoeffneteTruhen, 0);
      expect(controller.schatzSticker, 0);
      expect(controller.xp, 0);

      // Danach öffnet die richtige Antwort die Truhe trotzdem.
      await tester.tap(find.text('${frage.antwort}'));
      await tester.pump(const Duration(milliseconds: 120));
      expect(runde.geoeffneteTruhen, 1);
      expect(find.text('Super! Die Truhe ist offen!'), findsOneWidget);
    },
  );

  testWidgets('Runde durchspielen: Rundenende mit XP, Sternen, Sticker', (
    tester,
  ) async {
    final runde = await pumpe(tester);

    // Alle Truhen über den echten Antwort-Pfad lösen.
    while (runde.phase != SchatzRundenPhase.abgeschlossen) {
      if (runde.phase == SchatzRundenPhase.frage) {
        runde.debugLoeseTruhe();
        await tester.pump(const Duration(milliseconds: 100));
      } else {
        runde.tick(SchatzRunde.wechselDauer);
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    await tester.pump(const Duration(milliseconds: 200));

    // AP9: gemeinsames Rundenende im Bilderbuch-Stil (09_rundenende).
    expect(find.text('Runde geschafft!'), findsOneWidget);
    expect(
      find.text('+8 XP'),
      findsOneWidget,
      reason: '6 Truhen + 2 Rundenbonus',
    );
    expect(find.text('Neuer Sticker'), findsOneWidget);
    expect(
      find.text('Funkel-Juwel'),
      findsOneWidget,
      reason: 'Der neue Schatz-Sticker steht mit seinem Namen auf der Karte',
    );
    expect(find.byType(RundenEndeScreen), findsOneWidget);
    // Fortschritt wurde geschrieben: XP, Sticker, Lernstand (N10-3/N10-4).
    expect(controller.xp, 8);
    expect(controller.schatzSticker, 1);
    // Der frische Start beginnt in Klasse 1 (bisherige Startstufe); sechs
    // richtige Antworten reichen noch nicht zum Aufstieg (erst 16 von 20,
    // Issue 8).
    expect(controller.klasse, Lernstand.startStufe);
    expect(runde.ergebnis!.sterne, 3);
  });

  testWidgets('„Fertig“ beendet das Spiel, „Nochmal“ startet eine neue Runde', (
    tester,
  ) async {
    final runde = await pumpe(tester);
    while (runde.phase != SchatzRundenPhase.abgeschlossen) {
      runde.phase == SchatzRundenPhase.frage
          ? runde.debugLoeseTruhe()
          : runde.tick(SchatzRunde.wechselDauer);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('Nochmal'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.text('Runde geschafft!'),
      findsNothing,
      reason: 'Neue Runde läuft, kein Rundenende mehr',
    );
    expect(
      find.byKey(const ValueKey<String>('schatz-zauberspruch')),
      findsOneWidget,
    );
  });

  testWidgets('Erreichbar über den Home-Screen und wieder zurück (N10-1)', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeShell()));
    await tester.pump(const Duration(milliseconds: 300));

    final einstieg = find.byKey(const ValueKey<String>('home-schatzsuche'));
    expect(einstieg, findsOneWidget);
    expect(tester.getRect(einstieg).height, greaterThanOrEqualTo(48));

    await tester.tap(einstieg);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 300));
    // Seit dem Bilderbuch-Upgrade (AP5, Entwurf 05_schatzsuche) zeigt die
    // Kopfleiste statt des Titels die Fackel-Pille; offen ist der Screen
    // als Typ.
    expect(
      find.byType(SchatzsucheScreen),
      findsOneWidget,
      reason: 'Der Spiel-Screen ist offen',
    );
    expect(
      find.byKey(const ValueKey<String>('schatz-fackeln')),
      findsOneWidget,
      reason: 'Fackel-Pille zeigt den Truhen-Fortschritt',
    );

    await tester.tap(find.byKey(const ValueKey<String>('schatz-zurueck')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.byKey(const ValueKey<String>('schatz-zauberspruch')),
      findsNothing,
      reason: 'Zurück am Home-Screen',
    );
  });

  // muenzrakete-#11-Standard (beide Zielgerät-Auflösungen, Portrait):
  // keine Überlappung/kein Überlauf, Touch-Targets ≥ 48 dp.
  for (final groesse in <Size>[const Size(600, 960), const Size(800, 1280)]) {
    testWidgets(
      'UI-Standard ${groesse.width}×${groesse.height} dp: kein Überlauf, '
      'Touch-Targets ≥ 48 dp',
      (tester) async {
        tester.view.physicalSize = groesse * 2;
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);

        await pumpe(tester);
        expect(
          tester.takeException(),
          isNull,
          reason: 'Kein Überlauf/keine Überlappung',
        );

        final bildschirm = Offset.zero & groesse;
        final zurueck = tester.getRect(
          find.byKey(const ValueKey<String>('schatz-zurueck')),
        );
        expect(zurueck.width, greaterThanOrEqualTo(48));
        expect(zurueck.height, greaterThanOrEqualTo(48));
        expect(zurueck.overlaps(bildschirm), isTrue);

        final band = tester.getRect(
          find.byKey(const ValueKey<String>('schatz-zauberspruch')),
        );
        expect(band.left, greaterThanOrEqualTo(0));
        expect(band.right, lessThanOrEqualTo(groesse.width));

        for (var i = 0; i < 3; i++) {
          final kristall = tester.getRect(
            find.byKey(ValueKey<String>('schatz-antwort-$i')),
          );
          expect(
            kristall.width,
            greaterThanOrEqualTo(48),
            reason: 'Kristall $i Breite',
          );
          expect(
            kristall.height,
            greaterThanOrEqualTo(48),
            reason: 'Kristall $i Höhe',
          );
          expect(kristall.top, greaterThanOrEqualTo(0));
          expect(kristall.bottom, lessThanOrEqualTo(groesse.height));
          expect(
            kristall.overlaps(band),
            isFalse,
            reason: 'Kristall $i überlappt das Zauberspruch-Band nicht',
          );
        }
      },
    );
  }

  // ---- Mehrfach-Tipps zählen nicht als Fehler (Issue 86, AP2) ------------

  group('Issue 86 AP2: Mehrfach-Tipps zählen nicht als Fehler', () {
    /// Findet das Hinweis-Banner (Typ und Key sind in beiden Spielen gleich).
    final Finder banner = find.byType(HinweisBanner);
    final Finder bannerKey = find.byKey(
      const ValueKey<String>('hinweis_banner'),
    );

    /// Der Hinweis-Badge „Fast! Probier es nochmal.“ (bestehende Reaktion).
    final Finder hinweisBadge = find.byKey(SchatzKeys.hinweis);

    /// Setzt den Controller des Tests auf ein Kind in Stufe [klasse] (wie
    /// die Abstiegstests der Abnahme) und startet die Schatzsuche dort.
    Future<SchatzRunde> pumpeInStufe(WidgetTester tester, int klasse) async {
      controller = ProgressController(
        initialState: ProgressState(lernstand: Lernstand(klasse: klasse)),
      );
      addTearDown(controller.dispose);
      return pumpe(tester, klasse: klasse);
    }

    /// Die falschen Optionen der Aufgabe in Reihenfolge der Kristalle.
    List<int> falscheOptionen(SchatzRunde runde) {
      final frage = runde.aufgabe!;
      return frage.optionen.where((o) => o != frage.antwort).toList();
    }

    /// Tippt den Kristall mit der Zahl [zahl] wie ein Kind; danach läuft das
    /// Wackeln (der erste Frame startet es, der zweite zeigt es).
    Future<void> tippe(WidgetTester tester, int zahl) async {
      await tester.tap(find.text('$zahl').hitTestable());
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 120));
    }

    /// Der orangene Fehler-Filter auf dem Kristall mit [zahl] – die
    /// bestehende Fehlerreaktion (nur während des Fehler-Wackelns, 480 ms).
    Finder orangeAuf(int zahl) => find.descendant(
      of: find.ancestor(
        of: find.text('$zahl'),
        matching: find.byType(AntwortKristall),
      ),
      matching: find.byType(ColorFiltered),
    );

    int fehlerInFolge() => controller.state.lernstand.fehlerInFolge;

    testWidgets(
      'K5: Dieselbe falsche Option dreimal → ein Fehler, Stufe bleibt; '
      'nach dem ersten Tipp das Hinweis-Banner statt der Fehlerreaktion',
      (tester) async {
        final runde = await pumpeInStufe(tester, 2);
        final falsch = falscheOptionen(runde).first;

        // Erster Tipp: die bestehende Fehlerreaktion (orange Wackeln, Hinweis-
        // Badge), ein Fehler – kein Banner.
        await tippe(tester, falsch);
        expect(
          orangeAuf(falsch),
          findsOneWidget,
          reason: 'Erster Tipp auf eine falsche Option: Fehlerreaktion',
        );
        expect(hinweisBadge, findsOneWidget);
        expect(banner, findsNothing);
        expect(fehlerInFolge(), 1);
        expect(runde.versuche, 1);
        // Das Fehler-Wackeln läuft aus (480 ms), dann ist der Filter weg.
        await tester.pump(const Duration(milliseconds: 500));
        expect(orangeAuf(falsch), findsNothing);

        // Zweiter und dritter Tipp auf dieselbe Option: Hinweis-Banner mit dem
        // Satz des Entwurfs, kein Orange, kein weiterer Fehler, kein Versuch.
        for (var i = 2; i <= 3; i++) {
          await tippe(tester, falsch);
          expect(bannerKey, findsOneWidget, reason: 'Tipp $i: Banner per Key');
          expect(banner, findsOneWidget, reason: 'Tipp $i: Banner per Typ');
          expect(
            find.descendant(of: banner, matching: find.byType(Text)),
            findsOneWidget,
          );
          expect(
            tester
                .widget<Text>(
                  find.descendant(of: banner, matching: find.byType(Text)),
                )
                .data,
            SchatzTexte.hinweisWiederholt,
          );
          expect(
            orangeAuf(falsch),
            findsNothing,
            reason: 'Tipp $i: keine Fehlerreaktion',
          );
          expect(
            hinweisBadge,
            findsOneWidget,
            reason: 'Tipp $i: der Zustands-Hinweis der Badge-Zeile bleibt',
          );
          expect(fehlerInFolge(), 1, reason: 'Tipp $i: weiterhin ein Fehler');
          expect(runde.versuche, 1, reason: 'Tipp $i: kein Versuch');
          expect(runde.geoeffneteTruhen, 0);
          expect(controller.klasse, 2, reason: 'Stufe und Sterne sinken nicht');
        }

        // Die Aufgabe bleibt gestellt, die richtige Antwort öffnet die Truhe
        // und beendet das Banner.
        await tippe(tester, runde.aufgabe!.antwort);
        expect(runde.geoeffneteTruhen, 1);
        expect(banner, findsNothing, reason: 'Neue Eingabe beendet das Banner');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'K7: Die falsche Option bleibt bedienbar – der wiederholte Tipp '
      'reagiert sichtbar (sanftes Wackeln) und das Banner blendet von selbst '
      'aus',
      (tester) async {
        final runde = await pumpeInStufe(tester, 2);
        final falsch = falscheOptionen(runde).first;

        await tippe(tester, falsch);
        await tester.pump(const Duration(milliseconds: 500));
        expect(
          find.text('$falsch').hitTestable(),
          findsOneWidget,
          reason: 'Der Kristall ist nach dem Tipp weiter bedienbar',
        );

        await tippe(tester, falsch);
        expect(banner, findsOneWidget);
        // Sanftes Wackeln: die Kristallfläche ist kurz versetzt (das Fehler-
        // Wackeln mit Orange läuft nicht).
        final flaeche = find.byKey(
          ValueKey<String>(
            'touch-antwort-${runde.aufgabe!.optionen.indexOf(falsch)}',
          ),
        );
        final ruhig = tester.getRect(flaeche);
        await tester.pump(const Duration(milliseconds: 60));
        final verschoben = tester.getRect(flaeche);
        expect(
          verschoben.left,
          isNot(closeTo(ruhig.left, 0.01)),
          reason: 'Der wiederholte Tipp lässt den Kristall sichtbar wackeln',
        );
        expect(orangeAuf(falsch), findsNothing);

        // Nach 3 s Halt + Ausblenden ist das Banner von selbst weg.
        await tester.pump(const Duration(seconds: 4));
        expect(banner, findsNothing, reason: 'Banner blendet von selbst aus');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'K6: Andere falsche Option meldet einen neuen Fehler und beendet das '
      'Banner; Rückkehr zur ersten zählt nicht erneut',
      (tester) async {
        final runde = await pumpeInStufe(tester, 2);
        final falsche = falscheOptionen(runde);
        expect(falsche, hasLength(2), reason: 'Klasse 2 hat drei Optionen');

        await tippe(tester, falsche[0]);
        await tester.pump(const Duration(milliseconds: 500));
        await tippe(tester, falsche[0]);
        expect(banner, findsOneWidget);
        expect(fehlerInFolge(), 1);

        // Die andere falsche Option: neuer Fehler, Fehlerreaktion, Banner weg.
        await tippe(tester, falsche[1]);
        expect(
          fehlerInFolge(),
          2,
          reason: 'Andere falsche Option = neuer Fehler',
        );
        expect(
          orangeAuf(falsche[1]),
          findsOneWidget,
          reason: 'Neuer Fehler: die bestehende Fehlerreaktion',
        );
        expect(
          banner,
          findsNothing,
          reason: 'Der neue Fehler beendet das Banner',
        );
        expect(runde.versuche, 2);

        // Rückkehr zur ersten: nur das Banner, weiterhin zwei Fehler.
        await tester.pump(const Duration(milliseconds: 500));
        await tippe(tester, falsche[0]);
        expect(banner, findsOneWidget);
        expect(orangeAuf(falsche[0]), findsNothing);
        expect(fehlerInFolge(), 2);
        expect(runde.versuche, 2);
        expect(controller.klasse, 2, reason: 'Zwei Fehler: kein Abstieg');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'K8: Drei verschiedene falsche Optionen (Klasse 3, vier Optionen) '
      'senken die Stufe wie bisher – drei Fehlerreaktionen, kein Banner',
      (tester) async {
        final runde = await pumpeInStufe(tester, 3);
        final falsche = falscheOptionen(runde);
        expect(falsche, hasLength(3), reason: 'Klasse 3 hat vier Optionen');

        for (var i = 0; i < 3; i++) {
          await tippe(tester, falsche[i]);
          expect(
            orangeAuf(falsche[i]),
            findsOneWidget,
            reason: 'Fehler ${i + 1}: die bestehende Fehlerreaktion',
          );
          expect(banner, findsNothing, reason: 'Fehler ${i + 1}: kein Banner');
          // Nach dem dritten Fehler in Folge steigt der Stand ab und der Zähler
          // steht wieder auf 0 (Regel des Lernstands, unverändert).
          expect(fehlerInFolge(), (i + 1) % 3);
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(runde.versuche, 3);
        expect(
          controller.klasse,
          2,
          reason: 'Drei echte Fehler in Folge → Abstieg wie bisher',
        );
        expect(
          controller.state.lernstand.fehlerInFolge,
          0,
          reason: 'Der Zähler steht nach dem Abstieg wieder auf 0',
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Das Banner liegt über der Badge-Zeile und lässt den Zauberspruch '
      'frei (kein Überlauf, Kristalle bleiben Touch-Ziele)',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1280) * 2;
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);

        final runde = await pumpeInStufe(tester, 2);
        final falsch = falscheOptionen(runde).first;
        await tippe(tester, falsch);
        await tester.pump(const Duration(milliseconds: 500));
        await tippe(tester, falsch);

        final bannerRect = tester.getRect(banner);
        final band = tester.getRect(find.byKey(SchatzKeys.zauberspruch));
        expect(
          bannerRect.bottom,
          lessThanOrEqualTo(band.top),
          reason: 'Das Banner überdeckt den Zauberspruch nicht',
        );
        expect(bannerRect.left, greaterThanOrEqualTo(0));
        expect(bannerRect.right, lessThanOrEqualTo(800));
        expect(bannerRect.top, greaterThanOrEqualTo(0));
        expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
        for (var i = 0; i < runde.aufgabe!.optionen.length; i++) {
          expect(
            find.byKey(ValueKey<String>('touch-antwort-$i')).hitTestable(),
            findsOneWidget,
            reason: 'Kristall $i bleibt trotz Banner bedienbar (IgnorePointer)',
          );
        }
      },
    );
  });

  // ---- Trotz Nachdenken alle drei Sterne holen (Issue #2, AP2) --------------

  group('Issue #2 AP2: Trotz Nachdenken alle drei Sterne holen', () {
    /// Der Hinweis-Badge „Fast! Probier es nochmal.“ – steht nur nach einer
    /// falschen Antwort; Zeitablauf allein zeigt ihn nicht (Issue #2).
    final Finder hinweisBadge = find.byKey(SchatzKeys.hinweis);

    /// Sterne im Rundenende: `stern` (voll) oder `stern_leer`.
    Finder sternBild(String asset) => find.descendant(
      of: find.byType(RundenEndeScreen),
      matching: bildMitAsset(asset),
    );

    /// Zielgröße des Tablets wie in der Abnahme (physisch 2×).
    void stelleGroesseEin(WidgetTester tester, Size groesse) {
      tester.view.physicalSize = groesse * 2;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
    }

    /// Die Welt des Screens – über das GameWidget gelesen.
    SchatzWelt weltVon(WidgetTester tester) => tester
        .widget<GameWidget<SchatzWelt>>(
          find.byWidgetPredicate(
            (w) => w is GameWidget && w.game is SchatzWelt,
          ),
        )
        .game!;

    /// Das Kind denkt nach: Zeit vergeht Sekunde für Sekunde, erlebt über
    /// den Spiel-Loop der Welt (sie treibt `tick`), ohne einen Tipp – bis
    /// das Zeitfenster [neustarts] Mal abgelaufen und neu gestartet ist (am
    /// Sprung der Restzeit auf das volle Fenster erkannt; das Glühen der
    /// Truhe springt dabei auf voll).
    ///
    /// Nach jeder Sekunde gilt: dieselbe Aufgabe in Phase `frage`, kein
    /// Versuch dazu – und mit [erwarteKeinenHinweis] (Standard) steht kein
    /// Hinweis in der Badge-Zeile, sondern weiter „Zauberspruch“.
    Future<void> denkeNach(
      WidgetTester tester,
      SchatzRunde runde, {
      required int neustarts,
      bool erwarteKeinenHinweis = true,
    }) async {
      var gesehen = 0;
      var restVorher = runde.restZeit;
      final versuche = runde.versuche;
      final aufgabe = runde.aufgabe!.zauberspruch;
      final hoechstens = (neustarts + 1) * runde.fenster.ceil() + 10;
      for (var sekunde = 1; gesehen < neustarts; sekunde++) {
        if (sekunde > hoechstens) {
          fail(
            'Das Zeitfenster der Truhe ${runde.station} ist nach $sekunde s '
            'nur $gesehen statt $neustarts Mal neu gestartet '
            '(Fenster ${runde.fenster} s).',
          );
        }
        await tester.pump(const Duration(seconds: 1));
        final rest = runde.restZeit;
        if (rest > restVorher) {
          gesehen++;
          expect(
            weltVon(tester).ansicht.fackelAnteil,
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
          runde.aufgabe!.zauberspruch,
          aufgabe,
          reason: 'Sekunde $sekunde: Dieselbe Aufgabe bleibt gestellt',
        );
        expect(
          runde.versuche,
          versuche,
          reason: 'Sekunde $sekunde ohne Tipp: kein Versuch (Issue #2)',
        );
        if (erwarteKeinenHinweis) {
          expect(
            hinweisBadge,
            findsNothing,
            reason: 'Sekunde $sekunde ohne Tipp: kein Hinweis-Badge',
          );
          expect(
            find.text(SchatzTexte.hinweis),
            findsNothing,
            reason:
                'Sekunde $sekunde ohne Tipp: kein „Fast! Probier es '
                'nochmal.“',
          );
          expect(
            find.text(SchatzTexte.zauberspruch),
            findsOneWidget,
            reason:
                'Sekunde $sekunde: Die Badge-Zeile zeigt weiter '
                '„Zauberspruch“',
          );
        }
      }
    }

    /// Das Kind tippt den Kristall mit der Zahl [zahl].
    Future<void> tippe(WidgetTester tester, int zahl) async {
      await tester.tap(find.text('$zahl').hitTestable());
      await tester.pump(const Duration(milliseconds: 120));
    }

    /// Der Lob-Lauf zur nächsten Truhe ([SchatzRunde.wechselDauer]), Sekunde
    /// für Sekunde erlebt; beim letzten Loch führt er ins Rundenende.
    Future<void> laufeZurNaechstenTruhe(WidgetTester tester) async {
      for (var s = 0; s <= SchatzRunde.wechselDauer; s++) {
        await tester.pump(const Duration(seconds: 1));
      }
    }

    for (final (name, groesse) in const <(String, Size)>[
      ('800x1280', Size(800, 1280)),
      ('600x960', Size(600, 960)),
    ]) {
      testWidgets(
        'AK6 ($name dp): Das Kind denkt an jeder Truhe länger als zwei '
        'Zeitfenster – nur richtige Tipps → nirgends ein Hinweis, '
        '„Runde geschafft!“ mit 3 vollen Sternen',
        (tester) async {
          stelleGroesseEin(tester, groesse);
          final runde = await pumpe(tester);
          final truhen = runde.truhenZahl;
          final planDauer = SchatzRunde.rundenDauerSekunden(runde.klasse);

          for (var i = 0; i < truhen; i++) {
            expect(
              runde.phase,
              SchatzRundenPhase.frage,
              reason: 'Truhe $i ist gestellt',
            );
            expect(runde.station, i);
            final versucheVor = runde.versuche;
            // Nachdenken: zwei volle Zeitfenster laufen ab, ohne dass das
            // Kind tippt.
            await denkeNach(tester, runde, neustarts: 2);
            expect(
              runde.geoeffneteTruhen,
              i,
              reason: 'Truhe $i: Nachdenken öffnet keine Truhe',
            );
            expect(runde.versuche, versucheVor);
            // Jetzt tippt das Kind richtig – über den Kristall.
            await tippe(tester, runde.aufgabe!.antwort);
            expect(runde.geoeffneteTruhen, i + 1, reason: 'Truhe $i öffnet');
            expect(
              runde.versuche,
              versucheVor + 1,
              reason: 'Truhe $i: Nur die richtige Antwort zählt',
            );
            expect(hinweisBadge, findsNothing);
            expect(find.text(SchatzTexte.lob), findsOneWidget);
            expect(runde.phase, SchatzRundenPhase.wechsel);
            await laufeZurNaechstenTruhe(tester);
          }
          expect(runde.phase, SchatzRundenPhase.abgeschlossen);
          await tester.pump(const Duration(milliseconds: 200));

          // AK6: Das Rundenende zeigt 3 von 3 Sternen – die Nachdenkzeit
          // hat keinen Versuch gekostet.
          expect(find.text('Runde geschafft!'), findsOneWidget);
          expect(find.byType(RundenEndeScreen), findsOneWidget);
          final ergebnis = runde.ergebnis!;
          expect(ergebnis.geoeffneteTruhen, truhen);
          expect(
            ergebnis.versuche,
            truhen,
            reason:
                'Nur die richtigen Tipps zählen – je Truhe zwei '
                'abgelaufene Zeitfenster nicht',
          );
          expect(ergebnis.sterne, 3, reason: 'AK6: 3 von 3 Sternen');
          expect(ergebnis.xp, truhen + 2, reason: '1 je Truhe + 2 Bonus');
          expect(
            ergebnis.dauerSekunden,
            greaterThan(planDauer),
            reason:
                'Die Runde dauerte länger als der Plan – das Kind hat '
                'nachgedacht',
          );
          expect(find.text('+${truhen + 2} XP'), findsOneWidget);
          expect(
            sternBild(BilderbuchAssets.stern),
            findsNWidgets(3),
            reason: 'AK6: Drei volle Sterne im Rundenende',
          );
          expect(
            sternBild(BilderbuchAssets.sternLeer),
            findsNothing,
            reason: 'AK6: Kein leerer Stern',
          );
          expect(
            hinweisBadge,
            findsNothing,
            reason: 'Im Rundenende kein Hinweis',
          );
          expect(find.text(SchatzTexte.hinweis), findsNothing);
          // Die Belohnung ist wie bei einer schnellen Runde.
          expect(controller.xp, truhen + 2);
          expect(controller.schatzSticker, 1);
          expect(find.text('Neuer Sticker'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'AK7 ($name dp): Nach dem Zeitablauf getippte falsche Antwort zählt '
        'als Versuch und zeigt „Fast! Probier es nochmal.“ – ein Fehler '
        'ergibt am Ende 2 Sterne',
        (tester) async {
          stelleGroesseEin(tester, groesse);
          final runde = await pumpe(tester);
          final truhen = runde.truhenZahl;
          expect(
            truhen,
            6,
            reason: 'Klasse 1: 6 Truhen → 6/7 ≈ 86 % → 2 Sterne',
          );
          final frage = runde.aufgabe!;
          final falsch = frage.optionen.firstWhere((o) => o != frage.antwort);

          // Erst nachdenken: Das Fenster läuft ab – kein Hinweis, kein Versuch.
          await denkeNach(tester, runde, neustarts: 2);
          expect(runde.versuche, 0);
          expect(hinweisBadge, findsNothing);

          // Dann tippt das Kind falsch: Der Versuch zählt, der Hinweis steht.
          await tippe(tester, falsch);
          expect(
            runde.versuche,
            1,
            reason: 'AK7: Die falsche Antwort zählt als Versuch',
          );
          expect(
            hinweisBadge,
            findsOneWidget,
            reason: 'AK7: Der Hinweis-Badge steht in der Badge-Zeile',
          );
          expect(find.text(SchatzTexte.hinweis), findsOneWidget);
          expect(
            find.text(SchatzTexte.zauberspruch),
            findsNothing,
            reason: 'Der Hinweis ersetzt die Badge „Zauberspruch“',
          );
          expect(runde.geoeffneteTruhen, 0, reason: 'Die Truhe bleibt zu');
          expect(runde.phase, SchatzRundenPhase.frage);
          expect(
            runde.aufgabe!.zauberspruch,
            frage.zauberspruch,
            reason: 'Dieselbe Aufgabe bleibt gestellt',
          );
          expect(
            controller.state.lernstand.fehlerInFolge,
            1,
            reason: 'Der Fehler geht an den Lernstand',
          );

          // Weiter nachdenken: Der Hinweis bleibt bis zum Erfolg, das
          // Zeitfenster zählt nicht erneut.
          await denkeNach(
            tester,
            runde,
            neustarts: 1,
            erwarteKeinenHinweis: false,
          );
          expect(
            runde.versuche,
            1,
            reason: 'Zeitablauf nach dem Fehler zählt nicht',
          );
          expect(
            hinweisBadge,
            findsOneWidget,
            reason: 'Der Hinweis bleibt bis zum Erfolg',
          );

          // Richtig: Die Truhe öffnet, der Hinweis verschwindet.
          await tippe(tester, runde.aufgabe!.antwort);
          expect(runde.geoeffneteTruhen, 1);
          expect(runde.versuche, 2);
          expect(
            hinweisBadge,
            findsNothing,
            reason: 'Der Erfolg beendet den Hinweis',
          );
          expect(find.text(SchatzTexte.lob), findsOneWidget);
          await laufeZurNaechstenTruhe(tester);

          // Die übrigen Truhen löst das Kind nach weiterem Nachdenken.
          for (var i = 1; i < truhen; i++) {
            expect(runde.phase, SchatzRundenPhase.frage);
            await denkeNach(tester, runde, neustarts: 1);
            await tippe(tester, runde.aufgabe!.antwort);
            expect(runde.geoeffneteTruhen, i + 1);
            expect(hinweisBadge, findsNothing);
            await laufeZurNaechstenTruhe(tester);
          }
          expect(runde.phase, SchatzRundenPhase.abgeschlossen);
          await tester.pump(const Duration(milliseconds: 200));

          expect(find.text('Runde geschafft!'), findsOneWidget);
          final ergebnis = runde.ergebnis!;
          expect(
            ergebnis.versuche,
            truhen + 1,
            reason:
                'Die falsche Antwort zählt weiter (AK7) – die '
                'Zeitfenster nicht',
          );
          expect(ergebnis.sterne, 2, reason: '6/7 ≈ 86 % → 2 Sterne');
          expect(
            sternBild(BilderbuchAssets.stern),
            findsNWidgets(2),
            reason: 'Zwei volle Sterne',
          );
          expect(
            sternBild(BilderbuchAssets.sternLeer),
            findsOneWidget,
            reason:
                'Der dritte Stern ist leer – falsche Antworten zählen '
                'weiter',
          );
          expect(
            ergebnis.xp,
            truhen + 2,
            reason: 'XP bleiben 1 je Truhe + 2 Bonus, kein Abzug',
          );
          expect(controller.xp, truhen + 2);
          expect(
            hinweisBadge,
            findsNothing,
            reason: 'Im Rundenende kein Hinweis',
          );
          expect(find.text(SchatzTexte.hinweis), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
