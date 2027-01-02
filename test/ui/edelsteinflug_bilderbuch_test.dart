import 'dart:io';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/core/pause/pausen_scope.dart';
import 'package:lernolino/core/pause/pausen_steuerung.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/games/schatzsuche/welt.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/ui/screens/treasure_hunt/fackel_pille.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_slots.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatzsuche_screen.dart';
import 'package:lernolino/ui/widgets/skala.dart';

import '../golden/golden_helfer.dart';

/// Issue #11 AP2 – „Edelstein fliegt zur nächsten Flamme und entzündet sie“
/// (Entwurf „Truhe-Öffnung und Edelsteinflug“, Variante B). Die Maße im
/// Theme, die Bahn des Edelsteins ([SchatzSlots.edelstein]) und der Puls der
/// Flamme ([SchatzSlots.fackelPuls]), die Fackel-Pille mit `brennend`, Keys
/// und Puls, der Zeitverlauf im Spiel-Loop der Welt (Flug erst, wenn die
/// Truhe offen ist; 700 ms; Ankunft → Puls; Reduce Motion; Pause) und der
/// fliegende Edelstein im Screen bis in die echte App. Die Abnahmetests der
/// sieben Fälle aus dem Issue schreibt die Rolle Test in
/// `test/abnahme/truhe_oeffnen_abnahme_test.dart`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Home-Karte „Schatzsuche“ (Key wie in der Abnahme).
  const Key homeSchatzsuche = ValueKey<String>('home-schatzsuche');

  /// Truhen einer Klasse-1-Runde.
  const truhen = 6;

  const gross = Size(800, 1280);

  /// Zeitachse (Entwurf): Öffnen 800 ms, Flug 700 ms, Puls 350 ms.
  const oeffnen = BilderbuchMasse.truheOeffnenDauer;
  const flug = BilderbuchMasse.edelsteinFlugDauer;
  const pulsDauer = BilderbuchMasse.fackelPulsDauer;

  double flugDauerS = flug.inMilliseconds / 1000;
  double pulsDauerS = pulsDauer.inMilliseconds / 1000;

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Lässt die Grafiken dekodieren, damit der Edelstein und die Flammen im
  /// Bildschirmfoto sichtbar sind; verstreicht 100 ms Spielzeit.
  Future<void> ladeBilder(WidgetTester tester) async {
    await tester.pump();
    for (final element in find.byType(Image).evaluate().toList()) {
      final provider = (element.widget as Image).image;
      await tester.runAsync(
        () => precacheImage(provider, element, onError: (_, _) {}),
      );
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  Finder inScreen(Finder matching) =>
      find.descendant(of: find.byType(SchatzsucheScreen), matching: matching);

  Finder fackelPille() => find.byType(FackelPille);

  Finder flamme(int i) => find.byKey(SchatzKeys.fackel(i));

  /// Verloschene (grau gefilterte) Flammen der Pille.
  Finder grau() =>
      find.descendant(of: fackelPille(), matching: find.byType(ColorFiltered));

  Finder edelstein() => inScreen(find.byKey(SchatzKeys.edelstein));

  /// Skalierung der Flamme [i] (1 = ruhend, 1,5 = Höhepunkt des Puls).
  double flammenSkala(WidgetTester tester, int i) =>
      tester.widget<Transform>(flamme(i)).transform.entry(0, 0);

  int brennend(WidgetTester tester) =>
      tester.widget<FackelPille>(fackelPille()).brennend;

  SchatzWelt weltVon(WidgetTester tester) => tester
      .widget<GameWidget<SchatzWelt>>(
        find.byWidgetPredicate(
          (w) => w is GameWidget && w.game is SchatzWelt,
        ),
      )
      .game!;

  // ---- Maße im Theme ------------------------------------------------------

  group('Maße im Theme (Issue #11 AP2)', () {
    test('Flug 700 ms, Breite 48 → 24, Bogen 175, Start 12 % über der Truhemitte, Puls 1,5 in 350 ms', () {
      expect(BilderbuchMasse.truheOeffnenDauer, const Duration(milliseconds: 800));
      expect(flug, const Duration(milliseconds: 700));
      expect(BilderbuchMasse.edelsteinStart, 48);
      expect(BilderbuchMasse.edelsteinZiel, 24);
      expect(BilderbuchMasse.edelsteinBogen, 175);
      expect(BilderbuchMasse.edelsteinStartUeber, 0.12);
      expect(pulsDauer, const Duration(milliseconds: 350));
      expect(BilderbuchMasse.fackelPulsSkala, 1.5);
    });

    test('Wizzy läuft erst nach der Ankunft des Edelsteins: zwischen 40 % und 90 % des Wechsels', () {
      expect(BilderbuchMasse.wizzyLaufVon, 0.4);
      expect(BilderbuchMasse.wizzyLaufBis, 0.9);
      final ankunftMs = oeffnen.inMilliseconds + flug.inMilliseconds;
      expect(ankunftMs, 1500, reason: 'Edelstein kommt 1,5 s nach der Antwort an');
      expect(
        BilderbuchMasse.wizzyLaufVon * SchatzRunde.wechselDauer * 1000,
        greaterThan(ankunftMs),
        reason: 'Wizzy startet nach der Ankunft',
      );
      // Alles läuft innerhalb der 5 s bis zur nächsten Aufgabe – auch der
      // Puls der Flamme.
      expect(ankunftMs + pulsDauer.inMilliseconds, lessThan(SchatzRunde.wechselDauer * 1000));
    });
  });

  // ---- SchatzSlots: Bahn und Puls ------------------------------------------

  group('SchatzSlots – Bahn des Edelsteins und Puls der Flamme', () {
    const start = Offset(310, 459);
    const ziel = Offset(120, 50);

    test('Start: Mitte der offenen Truhe (255 breit), 12 % ihrer Breite darüber – im Bild, über der Mitte', () {
      final s = SchatzSlots.edelsteinStart();
      final truhe = SchatzSlots.truhe(0, 1);
      expect(s.dx, closeTo(truhe.mitte.dx, 1e-9));
      expect(
        s.dy,
        closeTo(truhe.mitte.dy - 0.12 * truhe.breite, 1e-9),
        reason: '12 % der Breite der offenen Truhe über ihrer Mitte',
      );
      expect(s.dy, lessThan(truhe.mitte.dy), reason: 'über der Mitte');
      expect(
        s.dy,
        greaterThan(truhe.mitte.dy - truhe.breite * SchatzSlots.truheVerhaeltnis / 2),
        reason: 'innerhalb des Rahmens der Truhe',
      );
    });

    test('Bahn: t = 0 am Start (48 breit), t = 1 am Ziel (24 breit), auf halbem Weg 175 nach rechts', () {
      final s = SchatzSlots.edelstein(start, ziel, 0);
      expect(s.mitte, offsetMoreOrLessEquals(start, epsilon: 1e-9));
      expect(s.breite, closeTo(48, 1e-9));
      final e = SchatzSlots.edelstein(start, ziel, 1);
      expect(e.mitte, offsetMoreOrLessEquals(ziel, epsilon: 1e-9));
      expect(e.breite, closeTo(24, 1e-9));
      final mitte = SchatzSlots.edelstein(start, ziel, 0.5);
      expect(mitte.mitte.dx, closeTo((start.dx + ziel.dx) / 2 + 175, 1e-9));
      expect(mitte.mitte.dy, closeTo((start.dy + ziel.dy) / 2, 1e-9));
      expect(mitte.breite, closeTo(36, 1e-9));
    });

    test('Bahn: mit easeInOut – Höhe y fällt monoton, Breite schrumpft monoton, x geht mit dem Bogen nach rechts', () {
      Offset? vorige;
      double? vorigeBreite;
      for (final t in <double>[0, 0.1, 0.25, 0.5, 0.75, 0.9, 1]) {
        final ort = SchatzSlots.edelstein(start, ziel, t);
        final e = Curves.easeInOut.transform(t);
        expect(ort.mitte.dy, closeTo(start.dy + (ziel.dy - start.dy) * e, 1e-9));
        expect(ort.breite, closeTo(48 + (24 - 48) * e, 1e-9));
        if (vorige != null) {
          expect(ort.mitte.dy, lessThanOrEqualTo(vorige.dy));
          expect(ort.breite, lessThanOrEqualTo(vorigeBreite!));
        }
        // Der Bogen liegt immer rechts der geraden Verbindung.
        expect(
          ort.mitte.dx - (start.dx + (ziel.dx - start.dx) * e),
          closeTo(math.sin(e * math.pi) * 175, 1e-9),
        );
        vorige = ort.mitte;
        vorigeBreite = ort.breite;
      }
      // Außerhalb von 0 … 1 geklemmt.
      expect(SchatzSlots.edelstein(start, ziel, -0.3).mitte, offsetMoreOrLessEquals(start, epsilon: 1e-9));
      expect(SchatzSlots.edelstein(start, ziel, 1.7).mitte, offsetMoreOrLessEquals(ziel, epsilon: 1e-9));
    });

    test('Puls der Flamme: 1 → 1,5 → 1 über 0 … 1, außerhalb geklemmt', () {
      expect(SchatzSlots.fackelPuls(0), 1);
      expect(SchatzSlots.fackelPuls(0.5), 1.5);
      expect(SchatzSlots.fackelPuls(1), 1);
      expect(SchatzSlots.fackelPuls(0.25), closeTo(1 + 0.5 * math.sin(math.pi / 4), 1e-9));
      expect(SchatzSlots.fackelPuls(1.4), 1, reason: 'inaktiv bleibt 1');
      expect(SchatzSlots.fackelPuls(-0.2), 1);
    });
  });

  // ---- FackelPille: brennend, Keys, Puls ------------------------------------

  group('FackelPille – brennend, Keys je Flamme, Puls', () {
    Future<void> pumpe(WidgetTester tester, Widget kind) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: kind))));
    }

    testWidgets('brennend 0 bei offen 1 (Flug läuft): alle Flammen grau, Vorlesetext zählt weiter offen', (tester) async {
      await pumpe(tester, const FackelPille(anzahl: 6, offen: 1, brennend: 0));
      expect(
        find.descendant(of: fackelPille(), matching: find.byType(Image)),
        findsNWidgets(6),
      );
      expect(grau(), findsNWidgets(6), reason: 'noch keine Flamme brennt');
      expect(find.bySemanticsLabel('Truhe 2 von 6'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ohne brennend brennen die geöffneten (offen 4 → 4 brennen, 2 grau)', (tester) async {
      await pumpe(tester, const FackelPille(anzahl: 6, offen: 4));
      expect(grau(), findsNWidgets(2));
      expect(tester.widget<FackelPille>(fackelPille()).brennend, 4);
      expect(tester.takeException(), isNull);
    });

    testWidgets('brennend über offen ist nicht erlaubt', (tester) async {
      expect(() => FackelPille(anzahl: 6, offen: 0, brennend: 1), throwsAssertionError);
    });

    testWidgets('Keys schatz-fackel-<index> je Flamme (Transform, Skalierung 1 ohne Puls)', (tester) async {
      await pumpe(tester, const FackelPille(anzahl: 6, offen: 2, brennend: 1));
      for (var i = 0; i < 6; i++) {
        expect(flamme(i), findsOneWidget, reason: 'Flamme $i hat ihren Key');
        expect(flammenSkala(tester, i), 1, reason: 'Flamme $i ohne Puls');
      }
      expect(flamme(6), findsNothing);
      // Der Rahmen unter dem Key ist die Flamme: 34 breit, Skalierung 1.
      expect(tester.getRect(flamme(0)).width, closeTo(BilderbuchMasse.fackelBreite, 0.01));
      expect(grau(), findsNWidgets(5), reason: 'nur Flamme 0 brennt');
    });

    testWidgets('Puls: nur die neu entzündete Flamme wird größer (1,5 auf dem Höhepunkt), die Mitte bleibt', (tester) async {
      await pumpe(tester, const FackelPille(anzahl: 6, offen: 1, brennend: 1, pulsIndex: 0, puls: 0.5));
      expect(grau(), findsNWidgets(5));
      expect(flammenSkala(tester, 0), 1.5, reason: 'Flamme 0 auf dem Höhepunkt des Puls');
      for (var i = 1; i < 6; i++) {
        expect(flammenSkala(tester, i), 1, reason: 'Flamme $i ruhend');
      }
      // Der Rahmen unter dem Key ist die Flame (34 breit); die Skalierung steht
      // im Transform darunter (der Key trägt das Transform).
      final pulsierend = tester.getRect(flamme(0));
      final ruhend = tester.getRect(flamme(1));
      expect(pulsierend.width, closeTo(BilderbuchMasse.fackelBreite, 0.01));
      expect(ruhend.width, closeTo(BilderbuchMasse.fackelBreite, 0.01));
      // Skalierung um die Mitte: der Abstand der Mitten bleibt, wie ohne Puls.
      expect(
        tester.getCenter(flamme(0)).dx - tester.getCenter(flamme(1)).dx,
        closeTo(-(BilderbuchMasse.fackelBreite + BilderbuchMasse.fackelGap), 0.01),
      );
      await pumpe(tester, const FackelPille(anzahl: 6, offen: 1, brennend: 1, pulsIndex: 0, puls: 0.25));
      expect(flammenSkala(tester, 0), closeTo(1 + 0.5 * math.sin(math.pi / 4), 1e-9));
      await pumpe(tester, const FackelPille(anzahl: 6, offen: 1, brennend: 1, pulsIndex: 0, puls: 1));
      expect(flammenSkala(tester, 0), 1, reason: 'Puls zu Ende');
      expect(tester.takeException(), isNull);
    });
  });

  // ---- Welt: Flug und Puls im Spiel-Loop ------------------------------------

  group('Welt – Edelsteinflug und Puls im Spiel-Loop', () {
    Future<SchatzWelt> pumpeWelt(WidgetTester tester) async {
      final runde = SchatzRunde(klasse: 1, rng: math.Random(42));
      final welt = SchatzWelt(runde: runde);
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: GameWidget(game: welt))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(welt.ansicht.offen.length, runde.truhenZahl, reason: 'Welt geladen');
      expect(welt.ansicht.edelstein, 1, reason: 'kein Flug vor der Antwort');
      expect(welt.ansicht.puls, 1, reason: 'kein Puls vor der Antwort');
      expect(SchatzWelt.edelsteinDauer, 0.7);
      expect(SchatzWelt.pulsDauer, 0.35);
      return welt;
    }

    test('aktualisieren meldet auch Edelsteinflug und Puls allein – jeden Schritt neu', () {
      final a = SchatzKarteAnsicht()..offen.addAll(<double>[0, 0, 0]);
      var aufrufe = 0;
      a.addListener(() => aufrufe++);
      void melden() => a.aktualisieren(
        station: 0,
        anschluss: 1,
        laufFortschritt: 0.5,
        fackelAnteil: 1,
        phase: SchatzRundenPhase.wechsel,
      );
      melden();
      expect(aufrufe, 1, reason: 'erster Zustand');
      melden();
      expect(aufrufe, 1, reason: 'ohne Änderung keine Meldung');
      a.edelstein = 0.3;
      melden();
      expect(aufrufe, 2, reason: 'Flug allein löst eine Meldung aus');
      melden();
      expect(aufrufe, 2);
      a.edelstein = 1;
      a.puls = 0;
      melden();
      expect(aufrufe, 3, reason: 'Ankunft und Puls melden');
      a.puls = 0.5;
      melden();
      expect(aufrufe, 4, reason: 'Puls allein löst eine Meldung aus');
      expect(a.fliegtZu(0), isFalse, reason: 'angekommen');
      a.edelstein = 0.5;
      a.edelsteinTruhe = 0;
      expect(a.fliegtZu(0), isFalse, reason: 'Truhe noch zu');
      a.offen[0] = 1;
      expect(a.fliegtZu(0), isTrue, reason: 'Truhe offen, Flug läuft');
      expect(a.fliegtZu(1), isFalse, reason: 'nicht die Truhe des Flugs');
      expect(a.fliegtZu(-1), isFalse);
      a.edelstein = 1;
      expect(a.fliegtZu(0), isFalse, reason: 'kein Flug');
      a.edelstein = 0.5;
      a.edelsteinTruhe = 1;
      expect(a.fliegtZu(0), isFalse, reason: 'die erste Truhe ist längst offen');
    });

    test('edelsteinUnterwegs: vor dem Start und während des Flugs wartet die Flamme, nach der Ankunft brennt sie', () {
      final a = SchatzKarteAnsicht()..offen.addAll(<double>[0, 0, 0]);
      expect(a.edelsteinUnterwegs(0), isFalse, reason: 'noch nichts offen');
      // Frame der Antwort: Die Runde zählt schon 1 offene Truhe, der Spiel-Loop
      // hat den Flug noch nicht gestartet (edelstein 1, edelsteinTruhe −1).
      expect(a.edelsteinUnterwegs(1), isTrue, reason: 'der noch nicht gestartete Flug zählt mit');
      a.edelstein = 0;
      a.edelsteinTruhe = 0;
      expect(a.edelsteinUnterwegs(1), isTrue, reason: 'Flug läuft');
      a.edelstein = 1;
      expect(a.edelsteinUnterwegs(1), isFalse, reason: 'angekommen');
      expect(a.edelsteinUnterwegs(2), isTrue, reason: 'zweite Truhe: noch kein Flug gestartet');
      a.edelstein = 0;
      a.edelsteinTruhe = 1;
      expect(a.edelsteinUnterwegs(2), isTrue, reason: 'Flug zur zweiten Flamme läuft');
      a.edelstein = 1;
      expect(a.edelsteinUnterwegs(2), isFalse, reason: 'zweite Flamme brennt');
    });

    test('brennendeFlammen: die Flamme der neuesten Truhe wartet auf den Edelstein – bei abgeschalteten Animationen brennt sie sofort', () {
      // Ohne Laden (onLoad) geprüft: Die Methode liest nur den Flug-Zustand
      // der Ansicht, nicht die Truhenliste.
      final welt = SchatzWelt(runde: SchatzRunde(klasse: 1, rng: math.Random(42)));
      expect(welt.brennendeFlammen(0), 0, reason: 'noch nichts offen');
      // Frame der Antwort (ohne Spielzeit): Die Runde zählt 1 offene Truhe,
      // der Loop hat den Flug noch nicht gestartet – die Flamme wartet.
      welt.runde.debugLoeseTruhe();
      expect(welt.brennendeFlammen(1), 0, reason: 'Flamme grau bis zur Ankunft');
      // Der Loop startet den Flug (edelstein 0, Zielflamme 0) und er kommt an.
      welt.ansicht.edelstein = 0;
      welt.ansicht.edelsteinTruhe = 0;
      expect(welt.brennendeFlammen(1), 0, reason: 'während des Flugs grau');
      welt.ansicht.edelstein = 0.4;
      expect(welt.brennendeFlammen(1), 0, reason: 'während des Flugs grau');
      welt.ansicht.edelstein = 1;
      expect(welt.brennendeFlammen(1), 1, reason: 'nach der Ankunft brennt sie');
      expect(welt.brennendeFlammen(2), 1, reason: 'zweite Truhe: noch kein Flug gestartet');
      // Abgeschaltete Animationen: kein Flug, die Flamme brennt sofort – auch
      // im Frame der Antwort und während die Truhe „aufklappt“.
      welt.animationenAus = true;
      expect(welt.brennendeFlammen(2), 2, reason: 'sofort, ohne Flug');
      welt.ansicht.edelstein = 0;
      welt.ansicht.edelsteinTruhe = 1;
      expect(welt.brennendeFlammen(2), 2, reason: 'auch mit gestartetem Flug sofort');
      expect(welt.brennendeFlammen(0), 0);
    });

    testWidgets('injizierte Runde mit schon geöffneter Truhe: kein Flug, die Flamme brennt', (tester) async {
      final runde = SchatzRunde(klasse: 1, rng: math.Random(42));
      runde.debugLoeseTruhe();
      expect(runde.geoeffneteTruhen, 1);
      final welt = SchatzWelt(runde: runde);
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: GameWidget(game: welt))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(welt.ansicht.offen.length, runde.truhenZahl, reason: 'Welt geladen');
      expect(welt.ansicht.edelstein, 1, reason: 'kein Flug zu einer schon offenen Truhe');
      expect(welt.ansicht.edelsteinTruhe, 0);
      expect(welt.ansicht.edelsteinUnterwegs(1), isFalse, reason: 'die Flamme brennt');
      expect(welt.ansicht.fliegtZu(0), isFalse);
      expect(welt.ansicht.puls, 1);
    });

    testWidgets('Flug beginnt erst, wenn die Truhe offen ist, dauert 700 ms, Ankunft → Puls 350 ms', (tester) async {
      final welt = await pumpeWelt(tester);
      final ansicht = welt.ansicht;
      welt.runde.debugLoeseTruhe();
      await tester.pump(const Duration(milliseconds: 16));
      expect(ansicht.offen[0], closeTo(0.02, 0.001));
      expect(ansicht.edelstein, 0, reason: 'Flug mit der Antwort gestartet');
      expect(ansicht.fliegtZu(0), isFalse, reason: 'bewegt sich noch nicht');
      expect(ansicht.puls, 1);

      // Öffnen (800 ms): der Edelstein wartet.
      await tester.pump(const Duration(milliseconds: 784));
      expect(ansicht.offen[0], 1, reason: 'nach 800 ms offen');
      expect(ansicht.edelstein, closeTo(0, 1e-9), reason: 'bei offen 1 beginnt der Flug');
      expect(ansicht.fliegtZu(0), isTrue);

      await tester.pump(const Duration(milliseconds: 350));
      expect(ansicht.edelstein, closeTo(0.5, 0.01), reason: 'halb nach 350 ms');
      expect(ansicht.puls, 1, reason: 'noch kein Puls');
      await tester.pump(const Duration(milliseconds: 350));
      expect(ansicht.edelstein, 1, reason: 'nach 700 ms angekommen (1,5 s nach der Antwort)');
      expect(ansicht.fliegtZu(0), isFalse);
      expect(ansicht.puls, 0, reason: 'Ankunft: Puls beginnt');
      await tester.pump(const Duration(milliseconds: 175));
      expect(ansicht.puls, closeTo(0.5, 0.01));
      await tester.pump(const Duration(milliseconds: 175));
      expect(ansicht.puls, 1, reason: 'Puls nach 350 ms zu Ende');
    });

    testWidgets('Zeitsprünge wie in der Abnahme: 1000 ms offen und in Flight, 1200 ms unterwegs, 1600 ms angekommen', (tester) async {
      final welt = await pumpeWelt(tester);
      final ansicht = welt.ansicht;
      welt.runde.debugLoeseTruhe();
      await tester.pump(const Duration(milliseconds: 1000));
      expect(ansicht.offen[0], 1);
      // Die 200 ms nach dem Öffnen zählen für den Flug.
      expect(ansicht.edelstein, closeTo(0.2 / flugDauerS, 0.01));
      await tester.pump(const Duration(milliseconds: 200));
      expect(ansicht.edelstein, closeTo(0.4 / flugDauerS, 0.01));
      expect(ansicht.puls, 1);
      await tester.pump(const Duration(milliseconds: 400));
      expect(ansicht.edelstein, 1, reason: 'nach 1600 ms angekommen');
      expect(ansicht.puls, closeTo(0.1 / pulsDauerS, 0.01), reason: 'die 100 ms nach der Ankunft zählen für den Puls');
      await tester.pump(const Duration(milliseconds: 250));
      expect(ansicht.puls, 1);
    });

    testWidgets('abgeschaltete Animationen: kein Flug, kein Puls – sofort angekommen', (tester) async {
      final welt = await pumpeWelt(tester);
      welt.animationenAus = true;
      welt.runde.debugLoeseTruhe();
      await tester.pump(const Duration(milliseconds: 16));
      expect(welt.ansicht.offen[0], 1);
      expect(welt.ansicht.edelstein, 1, reason: 'ohne Flug');
      expect(welt.ansicht.fliegtZu(0), isFalse);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(welt.ansicht.edelstein, 1);
      expect(welt.ansicht.puls, 1, reason: 'kein Puls');
    });

    testWidgets('falsche Antwort: kein Flug, kein Puls', (tester) async {
      final welt = await pumpeWelt(tester);
      final falsch = welt.runde.aufgabe!.optionen.firstWhere((o) => o != welt.runde.aufgabe!.antwort);
      welt.runde.antworten(falsch);
      await tester.pump(const Duration(milliseconds: 2000));
      expect(welt.ansicht.offen, everyElement(0));
      expect(welt.ansicht.edelstein, 1);
      expect(welt.ansicht.puls, 1);
    });

    testWidgets('zweite Truhe: neuer Flug zur zweiten Flamme', (tester) async {
      final welt = await pumpeWelt(tester);
      final ansicht = welt.ansicht;
      welt.runde.debugLoeseTruhe();
      await tester.pump(const Duration(milliseconds: 1600));
      expect(ansicht.edelstein, 1);
      // Lauf zur nächsten Truhe (5 s) und Nachrücken.
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(welt.runde.station, 1);
      expect(ansicht.edelstein, 1, reason: 'kein Flug zwischen den Truhen');
      welt.runde.debugLoeseTruhe();
      await tester.pump(const Duration(milliseconds: 16));
      expect(ansicht.edelstein, 0, reason: 'zweiter Flug gestartet');
      // Nach insgesamt 1016 ms: die Truhe ist nach 800 ms offen, seitdem
      // sind 216 ms geflogen.
      await tester.pump(const Duration(milliseconds: 1000));
      expect(ansicht.edelstein, closeTo(0.216 / flugDauerS, 0.01));
      expect(ansicht.fliegtZu(1), isTrue);
      expect(ansicht.fliegtZu(0), isFalse, reason: 'die erste Truhe ist längst offen');
      await tester.pump(const Duration(milliseconds: 600));
      expect(ansicht.edelstein, 1);
      expect(ansicht.puls, lessThan(1), reason: 'die zweite Flamme pulsiert');
    });

    testWidgets('letzte Truhe der Runde: Flug läuft fertig, Puls zu Ende, dann erscheint das Rundenende (innerhalb 5 s)', (tester) async {
      final welt = await pumpeWelt(tester);
      final runde = welt.runde;
      for (var i = 0; i < runde.truhenZahl - 1; i++) {
        runde.debugLoeseTruhe();
        for (var j = 0; j < 12; j++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
      }
      expect(runde.station, runde.truhenZahl - 1);
      expect(welt.ansicht.edelstein, 1);
      runde.debugLoeseTruhe();
      expect(runde.phase, SchatzRundenPhase.wechsel);
      await tester.pump(const Duration(milliseconds: 1600));
      expect(runde.phase, SchatzRundenPhase.wechsel, reason: 'noch im Wechsel');
      expect(welt.ansicht.edelstein, 1, reason: 'Flug nach 1,5 s fertig');
      expect(welt.ansicht.fliegtZu(runde.truhenZahl - 1), isFalse);
      await tester.pump(const Duration(milliseconds: 400));
      expect(welt.ansicht.puls, 1, reason: 'Puls nach 1,85 s zu Ende');
      expect(runde.phase, SchatzRundenPhase.wechsel);
      await tester.pump(const Duration(milliseconds: 3000));
      expect(runde.phase, SchatzRundenPhase.abgeschlossen, reason: 'Rundenende nach dem Flug');
    });
  });

  // ---- Screen: Edelstein, Flammen, Pause ------------------------------------

  group('Schatzsuche-Screen – Edelstein auf dem Weg zur Flamme', () {
    Future<SchatzRunde> pumpeScreen(WidgetTester tester, {Size groesse = gross}) async {
      stelleGroesseEin(tester, groesse);
      final runde = SchatzRunde(klasse: 1, rng: math.Random(42));
      await tester.pumpWidget(MaterialApp(home: SchatzsucheScreen(runde: runde)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));
      expect(weltVon(tester).ansicht.offen.length, runde.truhenZahl, reason: 'Welt geladen');
      return runde;
    }

    /// Erwartete Mitte und Breite des Edelsteins auf der Bahn (dp).
    ({Offset mitte, double breite}) erwartet(WidgetTester tester, double t, Size groesse) {
      final skala = BilderbuchSkala.fuer(groesse);
      final ziel = tester.getCenter(flamme(0)) / skala;
      final ort = SchatzSlots.edelstein(SchatzSlots.edelsteinStart(), ziel, t);
      return (mitte: ort.mitte * skala, breite: ort.breite * skala);
    }

    testWidgets('nach der Antwort: kein Edelstein beim Öffnen; nach 1 s fliegt er, die Flamme bleibt grau; nach 1,6 s ist er weg, sie brennt und pulsiert',
        (tester) async {
      final runde = await pumpeScreen(tester);
      final ansicht = weltVon(tester).ansicht;
      expect(edelstein(), findsNothing);
      expect(grau(), findsNWidgets(truhen), reason: 'vor der Antwort brennt nichts');
      expect(flammenSkala(tester, 0), 1);

      runde.debugLoeseTruhe();
      await tester.pump(const Duration(milliseconds: 500));
      expect(ansicht.offen[0], closeTo(0.625, 0.01), reason: 'beim Aufklappen');
      expect(edelstein(), findsNothing, reason: 'während des Öffnens fliegt nichts');
      expect(brennend(tester), 0, reason: 'die Flamme wartet auf den Edelstein');
      expect(grau(), findsNWidgets(truhen));

      await tester.pump(const Duration(milliseconds: 500));
      expect(ansicht.offen[0], 1);
      expect(ansicht.edelstein, closeTo(0.2 / flugDauerS, 0.01));
      expect(edelstein(), findsOneWidget, reason: 'Edelstein fliegt');
      final rect1000 = tester.getRect(edelstein());
      final soll1000 = erwartet(tester, ansicht.edelstein, gross);
      expect(rect1000.center, offsetMoreOrLessEquals(soll1000.mitte, epsilon: 0.5));
      expect(rect1000.width, closeTo(soll1000.breite, 0.5));
      expect(rect1000.height, closeTo(rect1000.width, 0.01), reason: 'quadratisch (256 × 256)');
      expect(rect1000.width, inInclusiveRange(24, 48));
      // Er liegt unter einem IgnorePointer und in einem Transform (nur
      // Repaint); das Bild ist edelstein.png.
      expect(
        find.ancestor(of: edelstein(), matching: find.byType(IgnorePointer)),
        findsWidgets,
      );
      expect(
        find.descendant(of: edelstein(), matching: find.byType(Image)),
        findsOneWidget,
      );
      final transform = tester.widget<Transform>(
        find.ancestor(of: edelstein(), matching: find.byType(Transform)),
      );
      expect(transform.transform.entry(0, 0), closeTo(rect1000.width / 48, 1e-6), reason: 'Breite über Skalierung des 48 breiten Bildes');
      // Die Flamme ist noch grau, obwohl die Truhe offen ist.
      expect(brennend(tester), 0);
      expect(grau(), findsNWidgets(truhen));
      expect(flammenSkala(tester, 0), 1, reason: 'noch kein Puls');
      expect(find.bySemanticsLabel('Truhe 2 von $truhen'), findsOneWidget, reason: 'Vorlesetext zählt die geöffnete Truhe');
      expect(find.text(SchatzTexte.lob), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 200));
      expect(ansicht.edelstein, closeTo(0.4 / flugDauerS, 0.01));
      expect(edelstein(), findsOneWidget, reason: 'nach 1,2 s noch unterwegs');
      final rect1200 = tester.getRect(edelstein());
      final soll1200 = erwartet(tester, ansicht.edelstein, gross);
      expect(rect1200.center, offsetMoreOrLessEquals(soll1200.mitte, epsilon: 0.5));
      expect(rect1200.top, lessThan(rect1000.top - 100), reason: 'der Edelstein steigt auf');
      expect(rect1200.width, lessThan(rect1000.width), reason: 'und wird kleiner');
      expect(grau(), findsNWidgets(truhen), reason: 'die neue Flamme noch grau');
      expect(brennend(tester), 0);

      await tester.pump(const Duration(milliseconds: 400));
      expect(ansicht.edelstein, 1, reason: 'nach 1,6 s angekommen');
      expect(edelstein(), findsNothing, reason: 'Edelstein weg');
      expect(brennend(tester), 1);
      expect(grau(), findsNWidgets(truhen - 1), reason: 'die neue Flamme brennt');
      expect(find.descendant(of: flamme(0), matching: find.byType(ColorFiltered)), findsNothing);
      expect(flammenSkala(tester, 0), greaterThan(1), reason: 'die neu entzündete Flamme pulsiert');
      for (var i = 1; i < truhen; i++) {
        expect(flammenSkala(tester, i), 1, reason: 'Flamme $i ruhend');
      }
      // Puls zu Ende (350 ms nach Ankunft): Skalierung 1, Flamme brennt weiter.
      await tester.pump(const Duration(milliseconds: 250));
      expect(ansicht.puls, 1);
      expect(flammenSkala(tester, 0), 1);
      expect(brennend(tester), 1);
      expect(edelstein(), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('im Frame der Antwort (ohne Spielzeit) ist die neue Flamme schon grau – sie brennt nie vor dem Flug', (tester) async {
      final runde = await pumpeScreen(tester);
      final ansicht = weltVon(tester).ansicht;
      expect(brennend(tester), 0);
      runde.debugLoeseTruhe();
      expect(runde.geoeffneteTruhen, 1);
      // Ein Frame ohne Spielzeit: Der Loop hat noch nicht gerechnet (edelstein
      // noch 1), die Flamme darf trotzdem nicht schon brennen.
      await tester.pump();
      expect(ansicht.edelstein, 1, reason: 'der Loop hat noch nicht gestartet');
      expect(brennend(tester), 0, reason: 'Flamme wartet auch im Frame der Antwort');
      expect(grau(), findsNWidgets(truhen));
      expect(edelstein(), findsNothing);
      // Erster Tick: Flug gestartet, Flamme weiter grau, bis er ankommt.
      await tester.pump(const Duration(milliseconds: 16));
      expect(ansicht.edelstein, 0);
      expect(brennend(tester), 0);
      expect(grau(), findsNWidgets(truhen));
      await tester.pump(const Duration(milliseconds: 1600));
      expect(ansicht.edelstein, 1);
      expect(brennend(tester), 1, reason: 'nach der Ankunft brennt sie');
      expect(grau(), findsNWidgets(truhen - 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Pause im Eltern-Bereich während des Flugs: Position bleibt, danach geht es weiter (alles am Spiel-Loop)', (tester) async {
      stelleGroesseEin(tester, gross);
      final runde = SchatzRunde(klasse: 1, rng: math.Random(42));
      final steuerung = PausenSteuerung();
      addTearDown(steuerung.dispose);
      await tester.pumpWidget(
        PausenScope(
          steuerung: steuerung,
          child: MaterialApp(home: SchatzsucheScreen(key: UniqueKey(), runde: runde)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final welt = weltVon(tester);
      expect(welt.ansicht.offen.length, truhen, reason: 'Welt geladen');

      runde.debugLoeseTruhe();
      await tester.pump(const Duration(milliseconds: 1200));
      expect(edelstein(), findsOneWidget);
      final vorher = tester.getRect(edelstein());
      final tVorher = welt.ansicht.edelstein;

      steuerung.setzeGrund(PausenGrund.elternbereich, true);
      await tester.pump();
      expect(welt.paused, isTrue);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(edelstein(), findsOneWidget, reason: 'Edelstein bleibt im Baum');
      expect(tester.getRect(edelstein()), rectMoreOrLessEquals(vorher, epsilon: 1e-6), reason: 'Position unverändert');
      expect(welt.ansicht.edelstein, tVorher, reason: 'Flug steht still');
      expect(grau(), findsNWidgets(truhen), reason: 'Flamme noch grau');

      steuerung.setzeGrund(PausenGrund.elternbereich, false);
      await tester.pump();
      expect(welt.paused, isFalse);
      await tester.pump(const Duration(milliseconds: 400));
      expect(welt.ansicht.edelstein, 1, reason: 'Flug läuft nach der Restdauer fertig');
      expect(edelstein(), findsNothing);
      expect(grau(), findsNWidgets(truhen - 1), reason: 'Flamme brennt');
      expect(tester.takeException(), isNull);
    });

    testWidgets('abgeschaltete Animationen (MediaQuery.disableAnimations): kein Edelstein, Flamme brennt sofort, kein Puls', (tester) async {
      stelleGroesseEin(tester, gross);
      final runde = SchatzRunde(klasse: 1, rng: math.Random(42));
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(home: SchatzsucheScreen(runde: runde)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final ansicht = weltVon(tester).ansicht;
      expect(ansicht.offen.length, truhen, reason: 'Welt geladen');
      expect(grau(), findsNWidgets(truhen));

      runde.debugLoeseTruhe();
      // Schon im Frame der Antwort (ohne Spielzeit, der Loop hat noch nicht
      // gerechnet) brennt die Flamme – sie wartet auf keinen Edelstein.
      await tester.pump();
      expect(brennend(tester), 1, reason: 'Flamme brennt ab dem ersten Frame');
      expect(grau(), findsNWidgets(truhen - 1));
      expect(edelstein(), findsNothing, reason: 'kein Flug');
      await tester.pump(const Duration(milliseconds: 16));
      expect(ansicht.offen[0], 1);
      expect(brennend(tester), 1, reason: 'Flamme brennt sofort');
      expect(grau(), findsNWidgets(truhen - 1));
      expect(edelstein(), findsNothing, reason: 'kein Flug');
      for (final ms in const <int>[50, 150, 300, 500, 500, 500]) {
        await tester.pump(Duration(milliseconds: ms));
        expect(edelstein(), findsNothing, reason: 'nach $ms ms: kein Edelstein');
        expect(brennend(tester), 1);
        expect(flammenSkala(tester, 0), 1, reason: 'kein Puls');
      }
      expect(ansicht.edelstein, 1);
      expect(ansicht.puls, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('falsche Antwort: nach 2 s kein Edelstein, alle Flammen grau, kein Puls', (tester) async {
      final runde = await pumpeScreen(tester);
      final falsch = runde.aufgabe!.optionen.firstWhere((o) => o != runde.aufgabe!.antwort);
      await tester.tap(inScreen(find.text('$falsch')).hitTestable());
      await tester.pump(const Duration(milliseconds: 2000));
      expect(runde.versuche, 1);
      expect(edelstein(), findsNothing, reason: 'kein Edelstein');
      expect(brennend(tester), 0);
      expect(grau(), findsNWidgets(truhen), reason: 'keine Flamme brennt neu');
      expect(weltVon(tester).ansicht.edelstein, 1);
      expect(flammenSkala(tester, 0), 1);
      expect(find.text(SchatzTexte.lob), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('letzte Truhe: Edelstein fliegt zur letzten Flamme, alle brennen, dann erscheint das Rundenende', (tester) async {
      final runde = await pumpeScreen(tester);
      for (var i = 0; i < truhen - 1; i++) {
        runde.debugLoeseTruhe();
        for (var j = 0; j < 12; j++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
      }
      expect(runde.station, truhen - 1);
      expect(grau(), findsOneWidget, reason: 'noch die letzte Flamme grau');

      runde.debugLoeseTruhe();
      await tester.pump(const Duration(milliseconds: 1000));
      expect(edelstein(), findsOneWidget, reason: 'Edelstein fliegt zur letzten Flamme');
      final ziel = tester.getCenter(flamme(truhen - 1));
      expect(ziel.dx, greaterThan(tester.getCenter(flamme(0)).dx), reason: 'die letzte Flamme liegt rechts in der Pille');
      expect(
        tester.getRect(edelstein()).center.dy,
        lessThan(SchatzSlots.edelsteinStart().dy),
        reason: 'schon auf dem Weg nach oben',
      );
      expect(grau(), findsOneWidget, reason: 'letzte Flamme noch grau');
      await tester.pump(const Duration(milliseconds: 600));
      expect(edelstein(), findsNothing, reason: 'nach 1,6 s angekommen');
      expect(grau(), findsNothing, reason: 'alle Flammen brennen');
      expect(brennend(tester), truhen);
      expect(flammenSkala(tester, truhen - 1), greaterThan(1), reason: 'die letzte Flamme pulsiert');
      expect(find.text('Runde geschafft!'), findsNothing, reason: 'Rundenende erst nach dem Lauf');

      await tester.pump(const Duration(milliseconds: 4000));
      expect(runde.phase, SchatzRundenPhase.abgeschlossen);
      expect(find.text('Runde geschafft!'), findsOneWidget, reason: 'Rundenende nach dem Flug');
      expect(edelstein(), findsNothing);
      expect(tester.takeException(), isNull);
    });

    for (final (name, groesse) in const <(String, Size)>[
      ('800x1280', Size(800, 1280)),
      ('600x960', Size(600, 960)),
      ('411x891', Size(411, 891)),
    ]) {
      testWidgets('kein Overflow während des Flugs bei $name dp; Edelstein bleibt im Bild und landet auf der Flamme', (tester) async {
        await pumpeScreen(tester, groesse: groesse);
        final ansicht = weltVon(tester).ansicht;
        final skala = BilderbuchSkala.fuer(groesse);
        weltVon(tester).runde.debugLoeseTruhe();
        await tester.pump(const Duration(milliseconds: 1000));
        expect(ansicht.offen[0], 1);
        expect(edelstein(), findsOneWidget, reason: 'Flug läuft bei $name');
        expect(tester.takeException(), isNull, reason: 'kein Overflow bei $name');
        var rect = tester.getRect(edelstein());
        final soll = erwartet(tester, ansicht.edelstein, groesse);
        expect(rect.center, offsetMoreOrLessEquals(soll.mitte, epsilon: 0.5), reason: 'auf der Bahn (× Maßstab $skala)');
        expect(rect.width, closeTo(soll.breite, 0.5));
        expect(rect.left, greaterThanOrEqualTo(-0.5));
        expect(rect.top, greaterThanOrEqualTo(-0.5));
        expect(rect.right, lessThanOrEqualTo(groesse.width + 0.5));
        expect(rect.bottom, lessThanOrEqualTo(groesse.height + 0.5));
        await tester.pump(const Duration(milliseconds: 200));
        rect = tester.getRect(edelstein());
        expect(rect.center, offsetMoreOrLessEquals(erwartet(tester, ansicht.edelstein, groesse).mitte, epsilon: 0.5));
        await tester.pump(const Duration(milliseconds: 400));
        expect(edelstein(), findsNothing);
        expect(grau(), findsNWidgets(truhen - 1));
        expect(tester.takeException(), isNull, reason: 'kein Overflow nach der Ankunft bei $name');
      });
    }
  });

  // ---- Echte App ---------------------------------------------------------------

  group('Echte App (LernolinoApp, Seed 42)', () {
    setUpAll(ladeBilderbuchSchriften);

    Future<void> foto(WidgetTester tester, String name) async {
      Directory('build/abnahme-bilder').createSync(recursive: true);
      final vorher = autoUpdateGoldenFiles;
      autoUpdateGoldenFiles = true;
      try {
        await expectLater(
          find.byType(LernolinoApp),
          matchesGoldenFile('../../build/abnahme-bilder/issue11-ap2-edelstein-$name.png'),
        );
      } finally {
        autoUpdateGoldenFiles = vorher;
      }
    }

    for (final (name, groesse) in const <(String, Size)>[
      ('800x1280', Size(800, 1280)),
      ('411x891', Size(411, 891)),
    ]) {
      testWidgets('Edelstein fliegt von der Truhe zur Flamme und entzündet sie bei $name dp – Bildschirmfotos', (tester) async {
        stelleGroesseEin(tester, groesse);
        await tester.pumpWidget(const LernolinoApp(schatzSeed: 42));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(homeSchatzsuche).hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(SchatzsucheScreen).hitTestable(), findsOneWidget);
        final welt = weltVon(tester);
        for (var i = 0; i < 30 && welt.ansicht.offen.length < truhen; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(welt.ansicht.offen.length, truhen, reason: 'Welt geladen ($name)');
        await ladeBilder(tester);
        expect(edelstein(), findsNothing);

        await tester.tap(inScreen(find.text('${welt.runde.aufgabe!.antwort}')).hitTestable());
        await tester.pump(const Duration(milliseconds: 1000));
        expect(edelstein(), findsOneWidget, reason: 'nach 1 s fliegt der Edelstein ($name)');
        await ladeBilder(tester);
        // ladeBilder verstreicht 100 ms – der Edelstein ist noch unterwegs.
        expect(edelstein(), findsOneWidget);
        await foto(tester, 'flug-$name');
        expect(grau(), findsNWidgets(truhen), reason: 'Flamme noch grau ($name)');

        await tester.pump(const Duration(milliseconds: 600));
        expect(edelstein(), findsNothing, reason: 'nach 1,7 s angekommen ($name)');
        expect(grau(), findsNWidgets(truhen - 1), reason: 'Flamme brennt ($name)');
        expect(flammenSkala(tester, 0), greaterThan(1), reason: 'Puls ($name)');
        await foto(tester, 'flamme-$name');
        expect(tester.takeException(), isNull, reason: 'kein Overflow ($name)');
      });
    }
  });
}
