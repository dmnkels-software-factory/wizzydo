import 'dart:io';
import 'dart:math' as math;

import 'package:flame/game.dart' show GameWidget;
import 'package:flutter/rendering.dart' show OffsetLayer;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/games/schatzsuche/welt.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/screens/treasure_hunt/fackel_pille.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_karte.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_slots.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatzsuche_screen.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';

import '../golden/golden_helfer.dart';
import '../helfer/sperre_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahme Issue #11 – Truhe-Öffnung und Edelsteinflug (Variante B des
/// Owners: Deckel klappt auf, Münzen und Edelsteine kommen zum Vorschein,
/// ein Edelstein entzündet die nächste Flamme). Kriterien der Spezifikation
/// (alle [test], geprüft wie ein Kind die Schatzsuche erlebt):
///
/// AP1 – „Truhe wackelt und klappt bei richtiger Antwort sichtbar auf“
/// 1.  „Nach richtiger Antwort wackelt die Truhe, dann klappt der Deckel nach
///     oben und man sieht Münzen und Edelsteine.“
/// 3a. „Bei falscher Antwort bleibt die Truhe zu: kein Deckel und kein Schatz
///     werden sichtbar.“
/// 4.  „Die Truhe bleibt offen und voll, wenn die Karte weiterrückt.“
/// 5a. „Bei abgeschalteten Animationen (`MediaQuery.disableAnimationsOf`) ist
///     die Truhe sofort offen.“
/// 7a. „Kein Overflow bei 800x1280, 600x960 und 411x891 durch die offene
///     Truhe; die offene Truhe überdeckt weder Kopfleiste noch Wizzy.“
///
/// AP2 – „Edelstein fliegt zur nächsten Flamme und entzündet sie“
/// 2.  „Ein Edelstein fliegt von der Truhe zur nächsten Flamme. Die Flamme
///     brennt erst, wenn er ankommt (1,5 s nach der Antwort).“ – dazu der
///     Flug in der Pause (Eltern-Bereich): steht still, läuft danach weiter
///     (Fall 4 der Tests im Issue).
/// 3b. „Bei falscher Antwort fliegt kein Edelstein und keine Flamme brennt
///     neu.“
/// 5b. „Bei abgeschalteten Animationen (`MediaQuery.disableAnimationsOf`)
///     brennt die Flamme sofort, ohne Flug.“
/// 6.  „Alles läuft innerhalb der heutigen 5 Sekunden bis zur nächsten
///     Aufgabe, auch bei der letzten Truhe: Der Flug läuft fertig, danach
///     erscheint das Rundenende.“
/// 7b. „Auch während des Edelsteinflugs gibt es bei 800x1280, 600x960 und
///     411x891 keinen Overflow.“
///
/// Gespielt über die echte App-Wurzel aus `main.dart` (Seed 42 über die Test-
/// Seam `schatzSeed`, damit die Aufgaben feststehen): App öffnen, auf dem Home
/// die Karte „Schatzsuche“ antippen, den Zauberspruch vom Band lesen und
/// ausrechnen, den Kristall antippen. Die Zeit verstreicht über
/// `tester.pump` – alles hängt am Spiel-Loop der Welt, den jeder Frame
/// weitertreibt. Die Maße im Entwurf 800 × 1280: aktuelle Truhe 180 breit mit
/// Mitte (310, 525), beim Öffnen wächst sie auf 255 (Unterkante bleibt
/// stehen), offene Truhe oben 200 breit mit Mitte (400, 300); Öffnen 0,8 s
/// (Wackeln bis 0,4 = 320 ms, dann Deckel, Strahlen, Schatz, Kiste); Lauf zur
/// nächsten Truhe 5 s, Nachrücken der Karte 0,3 s. Edelsteinflug (AP2): mit
/// dem Öffnen startet der Edelstein (48 breit) über der offenen Truhe und
/// fliegt in 0,7 s in einem Bogen nach rechts zur neuen Flamme der Fackel-
/// Pille (24 breit) – Ankunft 1,5 s nach der Antwort, erst dann brennt die
/// Flamme; Wizzy läuft erst ab 2 s los.
///
/// Sichtbarkeit wird am gerenderten Bild geprüft (Farbe am Bildschirmpunkt,
/// Muster `captureImage`): Münzen und Edelsteine der offenen Truhe müssen
/// Farbe auf dem Bildschirm zeigen, die geschlossene Truhe dort braunes Holz;
/// eine brennende Flamme ist orange, eine verloschene grau und blass. Die
/// Ebenen der Truhe trägt die App mit den Keys `SchatzKeys.truhe*` (je
/// Truhe ihr Index) – nur im Baum, wenn sie sichtbar sind; der fliegende
/// Edelstein (`SchatzKeys.edelstein`) nur, solange der Flug läuft, die
/// Flammen als `SchatzKeys.fackel(index)` (brennend: kein Grau-Filter).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Logische Hochformat-Größen (Entwurf, Fire HD 10, Pixel 7 Pro).
  const geraete = <(String, Size)>[
    ('800x1280', Size(800, 1280)),
    ('600x960', Size(600, 960)),
    ('411x891', Size(411, 891)),
  ];
  const gross = Size(800, 1280);

  /// Startwert der Test-Seam `LernolinoApp(schatzSeed:)`.
  const seed = 42;

  /// Truhen einer Klasse-1-Runde.
  const truhenDerRunde = 6;

  /// Öffnen der Truhe: 0,8 s, davon bis 0,4 (320 ms) Wackeln (Spezifikation).
  const oeffnen = BilderbuchMasse.truheOeffnenDauer;
  const wackelnBis = 0.4;

  /// Muster einer ±-Rechenaufgabe der Klasse 1: „7 + 8“, „13 − 5“.
  final rechenMuster = RegExp(r'^(\d+)\s*([+−])\s*(\d+)$');

  Finder inScreen(Finder matching) =>
      find.descendant(of: find.byType(SchatzsucheScreen), matching: matching);
  Finder karte() => find.byType(SchatzKarte);
  Finder key(String id) => inScreen(find.byKey(ValueKey<String>(id)));
  Finder touchAntwort(int i) => key('touch-antwort-$i');
  Finder zauberspruch() => key('schatz-zauberspruch');

  // Ebenen der Truhe [i] auf der Karte (SchatzKeys) – nur im Baum, wenn
  // sichtbar: geschlossene Grafik (unter dem Wackel-Transform), Glühen
  // (Opacity der Silhouette), offene Truhe: Strahlen (Opacity), Deckel
  // (Transform.scale um die Scharnierlinie), Schatz (Transform.translate über
  // einer Opacity), Kiste (Bild).
  Finder ebene(Key k) => find.descendant(of: karte(), matching: find.byKey(k));
  Finder geschlossen(int i) => ebene(SchatzKeys.truheGeschlossen(i));
  Finder gluehen(int i) => ebene(SchatzKeys.truheGluehen(i));
  Finder strahlen(int i) => ebene(SchatzKeys.truheStrahlen(i));
  Finder deckel(int i) => ebene(SchatzKeys.truheDeckel(i));
  Finder schatz(int i) => ebene(SchatzKeys.truheSchatz(i));
  Finder koerper(int i) => ebene(SchatzKeys.truheKoerper(i));

  /// Die vier Ebenen der offenen Truhe [i] (Strahlen, Deckel, Schatz, Kiste).
  Finder offeneEbenen(int i) => find.descendant(
    of: karte(),
    matching: find.byWidgetPredicate((w) => <Key>{
      SchatzKeys.truheStrahlen(i),
      SchatzKeys.truheDeckel(i),
      SchatzKeys.truheSchatz(i),
      SchatzKeys.truheKoerper(i),
    }.contains(w.key)),
  );

  Finder wizzy() =>
      find.descendant(of: karte(), matching: bildMitAsset(BilderbuchAssets.wizzy));

  /// Rahmen der Truhe [i]: das Bild `truhe.png` der Glühen-Silhouette – es
  /// liegt bei geschlossener und offener Truhe in der Breite ihres Platzes.
  Finder rahmenBild(int i) => find.descendant(
    of: gluehen(i),
    matching: bildMitAsset(BilderbuchAssets.truhe),
  );

  /// Das Bild unter einer Ebene (Keys sitzen auf `Transform`/`Opacity`):
  /// `tester.getRect` des Bildes enthält die eigene Drehung, Skalierung und
  /// den Versatz der Ebene – den Rahmen, den der Nutzer sieht.
  Finder bildUnter(Finder ebene) =>
      find.descendant(of: ebene, matching: find.byType(Image));

  double winkelGrad(WidgetTester tester, int i) {
    final m = tester.widget<Transform>(geschlossen(i)).transform;
    return math.atan2(m.entry(1, 0), m.entry(0, 0)) * 180 / math.pi;
  }

  Transform deckelTransform(WidgetTester tester, int i) =>
      tester.widget<Transform>(deckel(i));

  /// Höhen-Skalierung des Deckels (1 = voll aufgeklappt, 0,12 = fast zu).
  double deckelSkala(WidgetTester tester, int i) =>
      deckelTransform(tester, i).transform.entry(1, 1);

  double schatzDeckkraft(WidgetTester tester, int i) => tester
      .widget<Opacity>(
        find.descendant(of: schatz(i), matching: find.byType(Opacity)),
      )
      .opacity;

  /// Versatz des Schatzes nach unten (kommt aus der Kiste hoch; 0 = oben).
  double schatzVersatz(WidgetTester tester, int i) =>
      tester.widget<Transform>(schatz(i)).transform.getTranslation().y;

  double strahlenDeckkraft(WidgetTester tester, int i) =>
      tester.widget<Opacity>(strahlen(i)).opacity;

  double gluehenDeckkraft(WidgetTester tester, int i) =>
      tester.widget<Opacity>(gluehen(i)).opacity;

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Lässt die Grafiken dekodieren (Image.asset dekodiert asynchron – in
  /// Tests nur über runAsync + precacheImage), damit Karte, Truhen, Wizzy,
  /// Flammen und Kristalle im Bildschirmfoto und in den Farbproben sichtbar
  /// sind. Verstreicht 100 ms Spielzeit.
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

  /// Wie [ladeBilder], aber ohne Spielzeit (nur Frames der Länge 0) – für
  /// Momentaufnahmen und Farbproben mitten im Edelsteinflug, der sonst
  /// weiterliefe.
  Future<void> dekodiereOhneZeit(WidgetTester tester) async {
    await tester.pump();
    for (final element in find.byType(Image).evaluate().toList()) {
      final provider = (element.widget as Image).image;
      await tester.runAsync(
        () => precacheImage(provider, element, onError: (_, _) {}),
      );
    }
    await tester.pump();
    await tester.pump();
  }

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße mit
  /// geseedeter Schatzsuche; der Home-Screen ist sichtbar.
  Future<void> starteApp(WidgetTester tester, Size groesse) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(const LernolinoApp(schatzSeed: seed));
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    await ladeBilder(tester);
  }

  /// Öffnet die Schatzsuche wie ein Kind: Karte „Schatzsuche“ auf dem
  /// Home-Screen antippen, bis der erste Zauberspruch steht und die Truhen
  /// auf der Karte sind.
  Future<void> oeffneSchatzsuche(WidgetTester tester) async {
    final einstieg = find.byKey(homeSchatzsuche).hitTestable();
    expect(einstieg, findsOneWidget);
    await tester.tap(einstieg);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.byType(SchatzsucheScreen).hitTestable(),
      findsOneWidget,
      reason: 'Die Karte „Schatzsuche“ muss die Schatzsuche öffnen.',
    );
    expect(zauberspruch(), findsOneWidget);
    // Die Welt füllt die Zahl der Truhen erst nach dem Laden (onLoad): bis
    // je Truhe Glühen-Silhouette und geschlossene Grafik im Baum stehen.
    for (var i = 0; i < 30 && geschlossen(truhenDerRunde - 1).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (var i = 0; i < truhenDerRunde; i++) {
      expect(geschlossen(i), findsOneWidget, reason: 'Truhe $i auf der Karte');
    }
    await ladeBilder(tester);
  }

  SchatzWelt weltVon(WidgetTester tester) => tester
      .widget<GameWidget>(
        inScreen(find.byWidgetPredicate((w) => w is GameWidget)),
      )
      .game! as SchatzWelt;

  SchatzRunde rundeVon(WidgetTester tester) => weltVon(tester).runde;

  String zauberspruchVon(WidgetTester tester) => tester
      .widget<Text>(
        find.descendant(of: zauberspruch(), matching: find.byType(Text)),
      )
      .data!;

  /// Löst die Aufgabe wie ein Kind: Bandtext lesen und ausrechnen; steht
  /// kein ±-Zauberspruch auf dem Band, die Antwort der Runde (nur Lenken).
  int rechneAufgabe(WidgetTester tester) {
    final text = zauberspruchVon(tester);
    final match = rechenMuster.firstMatch(text);
    if (match == null) return rundeVon(tester).aufgabe!.antwort;
    final a = int.parse(match.group(1)!);
    final b = int.parse(match.group(3)!);
    return match.group(2) == '+' ? a + b : a - b;
  }

  int kristallMit(WidgetTester tester, int zahl) {
    final optionen = rundeVon(tester).aufgabe!.optionen;
    for (var i = 0; i < optionen.length; i++) {
      if (optionen[i] == zahl) return i;
    }
    return -1;
  }

  /// Tippt den richtigen Kristall an (die Antwort steht auf keinem Kristall:
  /// Testfehler).
  Future<void> tippeRichtig(WidgetTester tester) async {
    final index = kristallMit(tester, rechneAufgabe(tester));
    expect(index, greaterThanOrEqualTo(0), reason: 'Ergebnis auf einem Kristall');
    expect(touchAntwort(index).hitTestable(), findsOneWidget);
    await tester.tap(touchAntwort(index));
  }

  /// Tippt einen falschen Kristall an und gibt seine Zahl zurück.
  Future<int> tippeFalsch(WidgetTester tester) async {
    final runde = rundeVon(tester);
    final optionen = runde.aufgabe!.optionen;
    var falsch = 0;
    while (optionen[falsch] == runde.aufgabe!.antwort) {
      falsch++;
    }
    expect(touchAntwort(falsch).hitTestable(), findsOneWidget);
    await tester.tap(touchAntwort(falsch));
    return optionen[falsch];
  }

  /// Lässt den Lauf zur nächsten Truhe (5 s) und das Nachrücken der Karte
  /// (0,3 s) in Schritten „erleben“ (wie echte Frames): 6 s insgesamt.
  Future<void> laufeZurNaechstenTruhe(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/<paket>-<ablauf>.png` (kein
  /// Prüfkriterium); [paket] trennt die Bilder der Arbeitspakete („ap1“,
  /// „ap2“), eine Nummer vor dem Ablauf hält die Schrittfolge im Paket.
  Future<void> bildschirmfoto(
    WidgetTester tester,
    String name, {
    String paket = 'ap1',
  }) async {
    Directory('build/abnahme-bilder').createSync(recursive: true);
    final vorher = autoUpdateGoldenFiles;
    autoUpdateGoldenFiles = true;
    try {
      await expectLater(
        find.byType(LernolinoApp),
        matchesGoldenFile('../../build/abnahme-bilder/$paket-$name.png'),
      );
    } finally {
      autoUpdateGoldenFiles = vorher;
    }
  }

  /// Farbe des Bildschirms an [punkt] (logische Koordinaten) – das, was ein
  /// Nutzer dort sieht (Muster `captureImage` aus flutter_test).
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
        final x = (punkt.dx * massstab).floor();
        final y = (punkt.dy * massstab).floor();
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

  (int, int, int, int) kanaele(Color c) {
    final argb = c.toARGB32();
    return ((argb >> 16) & 0xFF, (argb >> 8) & 0xFF, argb & 0xFF, (argb >> 24) & 0xFF);
  }

  /// Punkt in [rechteck] am relativen Platz (0..1, 0..1).
  Offset relativ(Rect rechteck, double fx, double fy) => Offset(
    rechteck.left + rechteck.width * fx,
    rechteck.top + rechteck.height * fy,
  );

  /// Bildfläche der Ebenen der offenen Truhe [i] (Deckel, Schatz, Kiste
  /// liegen übereinander; 160 × 168 auf 140 Truhenbreite) – die Bildpunkte
  /// der Grafiken liegen darin proportional (640 × 672).
  Rect ebenenFlaeche(WidgetTester tester, int i) =>
      tester.getRect(bildUnter(koerper(i)));

  /// Münzen und Edelsteine der offenen Truhe [i] sind auf dem Bildschirm
  /// sichtbar: Gold auf zwei Münzen, der lila und der mintfarbene Edelstein,
  /// der helle Stern – und darüber der dunkle Innenraum des aufgeklappten
  /// Deckels. Die Bildpunkte (relativ zur Bildfläche) liegen in der Quelle
  /// `docs/design/quellen/truhe/truhe_schatz.png` auf Münzrand (340, 357)
  /// und (220, 357), lila Edelstein (192, 302), mintfarbener Edelstein
  /// (458, 296), Stern (325, 190); Innenraum in `truhe_deckel_offen.png`
  /// (320, 134).
  Future<void> erwarteSchatzSichtbar(WidgetTester tester, int i, String wann) async {
    final flaeche = ebenenFlaeche(tester, i);
    Future<Color> an(int x, int y) =>
        farbeAmPunkt(tester, relativ(flaeche, x / 640, y / 672));
    final muenze = <String, Color>{
      'Münze (Mitte)': await an(340, 357),
      'Münze (links)': await an(220, 357),
      'Münze (rechts)': await an(420, 315),
    };
    final lila = await an(192, 302);
    final mint = await an(458, 296);
    final stern = await an(325, 190);
    final innen = await an(320, 134);
    for (final eintrag in muenze.entries) {
      final was = eintrag.key;
      final c = eintrag.value;
      final (r, g, b, _) = kanaele(c);
      expect(r, greaterThanOrEqualTo(235), reason: '$wann: $was ist sichtbar (Gold): $c');
      expect(g, inInclusiveRange(170, 230), reason: '$wann: $was ist sichtbar (Gold): $c');
      expect(b, lessThanOrEqualTo(140), reason: '$wann: $was ist sichtbar (Gold): $c');
      expect(r - b, greaterThanOrEqualTo(110), reason: '$wann: $was ist sichtbar (Gold): $c');
    }
    final (lr, lg, lb, _) = kanaele(lila);
    expect(lb, greaterThan(190), reason: '$wann: lila Edelstein sichtbar: $lila');
    expect(lr, lessThan(170), reason: '$wann: lila Edelstein sichtbar: $lila');
    expect(lg, lessThan(130), reason: '$wann: lila Edelstein sichtbar: $lila');
    final (mr, mg, mb, _) = kanaele(mint);
    expect(mg, greaterThan(170), reason: '$wann: mintfarbener Edelstein sichtbar: $mint');
    expect(mr, lessThan(110), reason: '$wann: mintfarbener Edelstein sichtbar: $mint');
    expect(mb, greaterThan(120), reason: '$wann: mintfarbener Edelstein sichtbar: $mint');
    final (sr, sg, sb, _) = kanaele(stern);
    expect(sr, greaterThan(235), reason: '$wann: Stern sichtbar: $stern');
    expect(sg, greaterThan(215), reason: '$wann: Stern sichtbar: $stern');
    expect(sb, inInclusiveRange(120, 200), reason: '$wann: Stern sichtbar: $stern');
    // Der aufgeklappte Deckel zeigt über dem Schatz seinen dunklen Innenraum
    // (die geschlossene Truhe zeigt dort braunes Holz oder Karte).
    final (ir, ig, ib, _) = kanaele(innen);
    expect(ir, inInclusiveRange(90, 150), reason: '$wann: Deckel-Innenraum sichtbar: $innen');
    expect(ig, lessThan(70), reason: '$wann: Deckel-Innenraum sichtbar: $innen');
    expect(ib, inInclusiveRange(50, 100), reason: '$wann: Deckel-Innenraum sichtbar: $innen');
  }

  /// Die offene Truhe [i]: alle vier Ebenen im Baum, keine geschlossene
  /// Grafik mehr, kein Glühen; Deckel voll aufgeklappt (Höhen-Skalierung 1)
  /// um die Scharnierlinie (58,3 % der Bildhöhe), Schatz vollständig sichtbar
  /// (Deckkraft 1, kein Versatz), Strahlen mit 75 %. Mit [breite] (Entwurf,
  /// × [skala]): Kiste 160/140 und Rahmen genau so breit.
  void pruefeOffen(WidgetTester tester, int i, {double? breite, required double skala}) {
    expect(geschlossen(i), findsNothing, reason: 'Truhe $i zeigt keine geschlossene Grafik mehr');
    for (final (name, f) in <(String, Finder)>[
      ('Strahlen', strahlen(i)),
      ('Deckel', deckel(i)),
      ('Schatz', schatz(i)),
      ('Kiste', koerper(i)),
    ]) {
      expect(f, findsOneWidget, reason: 'Truhe $i: Ebene $name im Baum');
    }
    expect(deckelSkala(tester, i), closeTo(1, 1e-9), reason: 'Truhe $i: Deckel voll aufgeklappt');
    expect(deckelTransform(tester, i).alignment, const Alignment(0, 0.167), reason: 'Truhe $i: Drehpunkt die Scharnierlinie');
    expect(schatzDeckkraft(tester, i), closeTo(1, 1e-9), reason: 'Truhe $i: Schatz vollständig sichtbar');
    expect(schatzVersatz(tester, i), closeTo(0, 1e-6), reason: 'Truhe $i: Schatz oben angekommen');
    expect(strahlenDeckkraft(tester, i), closeTo(0.75, 1e-9), reason: 'Truhe $i: Strahlen');
    expect(gluehenDeckkraft(tester, i), 0, reason: 'Truhe $i: Glühen aus');
    // Der Deckel deckt die ganze Bildfläche (Kiste) ab – nichts hängt unten
    // über die Scharnierlinie hinaus.
    expect(
      tester.getRect(bildUnter(deckel(i))),
      rectMoreOrLessEquals(ebenenFlaeche(tester, i), epsilon: 0.5),
      reason: 'Truhe $i: Deckel deckt die Bildfläche',
    );
    if (breite != null) {
      expect(
        ebenenFlaeche(tester, i).width,
        closeTo(breite * 160 / 140 * skala, 0.5),
        reason: 'Truhe $i: Ebenen 160/140 der Breite $breite',
      );
      expect(
        tester.getRect(rahmenBild(i)).width,
        closeTo(breite * skala, 0.5),
        reason: 'Truhe $i: Rahmen $breite breit',
      );
    }
  }

  /// Die geschlossene Truhe [i]: nur die geschlossene Grafik (`truhe.png`,
  /// gerade stehend), keine der offenen Ebenen.
  void pruefeZu(WidgetTester tester, int i) {
    expect(geschlossen(i), findsOneWidget, reason: 'Truhe $i ist zu (geschlossene Grafik)');
    expect(
      find.descendant(of: geschlossen(i), matching: bildMitAsset(BilderbuchAssets.truhe)),
      findsOneWidget,
      reason: 'Truhe $i: geschlossene Grafik ist truhe.png',
    );
    expect(offeneEbenen(i), findsNothing, reason: 'Truhe $i: kein Deckel, kein Schatz');
    expect(winkelGrad(tester, i), closeTo(0, 1e-6), reason: 'Truhe $i steht gerade');
  }

  /// Kein Overflow, und die offene Truhe [i] (Deckel, Schatz, Kiste – ihre
  /// sichtbaren Rahmen) bleibt im Bild und unter der Kopfleiste; mit
  /// [wizzyStrikt] überdeckt keine Ebene Wizzy (Rahmen). Beim Öffnen selbst
  /// (Rahmen der Bildebenen wächst mit dem Aufklappen) ragt nur der
  /// durchsichtige Rand der Bildebenen hinter Wizzy – sichtbar überdeckt ihn
  /// nichts (Wizzy ist die oberste Ebene der Karte) –, deshalb prüft der
  /// offene Zustand die Überdeckung streng.
  void pruefeLage(
    WidgetTester tester,
    String wann,
    Size groesse, {
    int truhe = 0,
    required bool wizzyStrikt,
  }) {
    expect(tester.takeException(), isNull, reason: '$wann: kein Overflow');
    final kopf = tester.getRect(inScreen(find.byType(Kopfleiste)));
    final w = tester.getRect(wizzy());
    for (final (name, f) in <(String, Finder)>[
      ('Deckel', deckel(truhe)),
      ('Schatz', schatz(truhe)),
      ('Kiste', koerper(truhe)),
    ]) {
      final rect = tester.getRect(bildUnter(f));
      expect(rect.top, greaterThanOrEqualTo(kopf.bottom - 0.5), reason: '$wann: $name unter der Kopfleiste ($rect, Kopfleiste $kopf)');
      if (wizzyStrikt) {
        expect(
          rect.right <= w.left + 0.5 || rect.bottom <= w.top + 0.5 || w.bottom <= rect.top + 0.5 || w.right <= rect.left + 0.5,
          isTrue,
          reason: '$wann: $name überdeckt Wizzy nicht ($rect, Wizzy $w)',
        );
      }
      expect(rect.left, greaterThanOrEqualTo(-0.5), reason: '$wann: $name beginnt am Bildschirm');
      expect(rect.right, lessThanOrEqualTo(groesse.width + 0.5), reason: '$wann: $name endet am Bildschirmrand');
      expect(rect.bottom, lessThanOrEqualTo(groesse.height + 0.5), reason: '$wann: $name vollständig im Bild');
    }
    expect(w.right, lessThanOrEqualTo(groesse.width + 0.5), reason: '$wann: Wizzy ganz im Bild ($w)');
  }

  setUpAll(ladeBilderbuchSchriften);

  // ---- Kriterium 1: Wackeln → Deckel klappt auf → Münzen und Edelsteine ----

  testWidgets(
    'AP1-1: Richtige Antwort → die Truhe wackelt (nur truhe.png, Drehung um die Mitte wechselt die Richtung), dann klappen Strahlen, Deckel und Kiste auf und der Schatz kommt aus der Kiste hoch → nach 1 s ist die Truhe offen, nach oben gewachsen, und Münzen und Edelsteine sind auf dem Bildschirm sichtbar (800x1280 dp, echte App)',
    (tester) async {
      await starteApp(tester, gross);
      await oeffneSchatzsuche(tester);
      final welt = weltVon(tester);
      const skala = 1.0;

      // Vor der Antwort: geschlossen, 180 breit bei (310, 525), glüht; dort,
      // wo die offene Truhe Münzen zeigt, braunes Holz.
      pruefeZu(tester, 0);
      final zu = tester.getRect(geschlossen(0));
      expect(zu.width, closeTo(BilderbuchMasse.truheAktuell, 0.5));
      expect(zu.center, offsetMoreOrLessEquals(BilderbuchMasse.truhePlatzAktuell, epsilon: 0.5));
      expect(gluehenDeckkraft(tester, 0), greaterThan(0.2), reason: 'Aktuelle Truhe glüht');
      final holzVor = await farbeAmPunkt(tester, relativ(zu, 0.5, 0.4));
      final (hr, hg, hb, _) = kanaele(holzVor);
      expect(hr, inInclusiveRange(110, 215), reason: 'Geschlossene Truhe zeigt braunes Holz: $holzVor');
      expect(hg, lessThan(hr), reason: 'Holz ist braun: $holzVor');
      expect(hb, lessThan(hg), reason: 'Holz ist braun: $holzVor');

      await tippeRichtig(tester);

      // Wackeln (0–320 ms): nur die geschlossene Grafik, um die Mitte
      // gedreht – 100 ms: −3,5°, 200 ms: +5°, 300 ms: −3,5°, 320 ms: 0°.
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(SchatzTexte.lob).hitTestable(), findsOneWidget, reason: 'Lob-Band nach der richtigen Antwort');
      expect(welt.ansicht.offen[0], closeTo(0.125, 0.01));
      expect(geschlossen(0), findsOneWidget, reason: 'Wackeln: nur die geschlossene Grafik');
      expect(offeneEbenen(0), findsNothing, reason: 'Wackeln: noch kein Deckel, kein Schatz');
      expect(winkelGrad(tester, 0), closeTo(-3.54, 1.0));
      await tester.pump(const Duration(milliseconds: 100));
      expect(winkelGrad(tester, 0), closeTo(5, 1.0));
      expect(offeneEbenen(0), findsNothing);
      await bildschirmfoto(tester, 'wackeln');
      await tester.pump(const Duration(milliseconds: 100));
      expect(winkelGrad(tester, 0), closeTo(-3.54, 1.0));
      expect(offeneEbenen(0), findsNothing);
      await tester.pump(const Duration(milliseconds: 20));
      expect(welt.ansicht.offen[0], closeTo(wackelnBis, 0.01));
      expect(gluehenDeckkraft(tester, 0), 0, reason: 'Ab dem Wackeln glüht die Truhe nicht mehr');
      // Ab 320 ms (Wackeln zu Ende) weicht die geschlossene Grafik den vier
      // Ebenen – das Wackeln endet stehen (keine gedrehte Grafik mehr im Baum).
      expect(geschlossen(0), findsNothing, reason: 'Wackeln zu Ende: geschlossene Grafik weg');
      expect(offeneEbenen(0), findsNWidgets(4), reason: 'Wackeln zu Ende: Ebenen der offenen Truhe da');

      // Aufklappen (ab 320 ms): vier Ebenen statt der geschlossenen Grafik;
      // 360 ms: Deckel beginnt (fast zu), Schatz taucht aus der Kiste auf.
      await tester.pump(const Duration(milliseconds: 40));
      expect(welt.ansicht.offen[0], closeTo(0.45, 0.01));
      expect(geschlossen(0), findsNothing, reason: 'Aufklappen: keine geschlossene Grafik mehr');
      expect(offeneEbenen(0), findsNWidgets(4));
      expect(deckelSkala(tester, 0), inInclusiveRange(0.12, 0.6), reason: 'Deckel beginnt aufzuklappen');
      expect(schatzDeckkraft(tester, 0), lessThan(0.5), reason: 'Schatz blendet ein');
      expect(schatzVersatz(tester, 0), greaterThan(5), reason: 'Schatz kommt aus der Kiste von unten');
      expect(strahlenDeckkraft(tester, 0), lessThan(0.2));
      // Der Deckel ist flach zusammengedrückt und dreht um die Scharnierlinie
      // (58,3 % der Bildhöhe – dort, wo er auf der Kiste sitzt).
      final deckelFrueh = tester.getRect(bildUnter(deckel(0)));
      final flaecheFrueh = ebenenFlaeche(tester, 0);
      expect(deckelFrueh.height, lessThan(0.6 * flaecheFrueh.height), reason: 'Deckel noch fast zu');
      expect(
        deckelFrueh.top + 0.583 * deckelFrueh.height,
        closeTo(flaecheFrueh.top + 0.583 * flaecheFrueh.height, 0.5),
        reason: 'Deckel dreht um die Scharnierlinie auf der Kiste',
      );
      // 560 ms: Deckel weit oben (federt nach), Schatz voll sichtbar, die
      // Strahlen mit 0,75 · q (q = 0,5 → 0,375) eingeblendet.
      await tester.pump(const Duration(milliseconds: 200));
      expect(welt.ansicht.offen[0], closeTo(0.7, 0.01));
      expect(deckelSkala(tester, 0), greaterThan(0.9), reason: 'Deckel klappt nach oben');
      expect(schatzDeckkraft(tester, 0), closeTo(1, 1e-9));
      expect(
        strahlenDeckkraft(tester, 0),
        closeTo(
          BilderbuchMasse.truheStrahlenDeckkraft *
              SchatzSlots.oeffnenQ(welt.ansicht.offen[0]),
          1e-6,
        ),
        reason: 'Strahlen blenden mit 0,75 · q ein',
      );
      final deckelMitte = tester.getRect(bildUnter(deckel(0)));
      expect(deckelMitte.top, lessThan(deckelFrueh.top - 1), reason: 'Deckel-Oberkante wandert nach oben');
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'aufklappen');

      // Offen (800 ms): Deckel voll aufgeklappt um die Scharnierlinie, Schatz
      // oben, Truhe auf 255 gewachsen – die Unterkante steht, sie wächst nach
      // oben.
      await tester.pump(const Duration(milliseconds: 400));
      expect(welt.ansicht.offen[0], closeTo(1, 1e-9), reason: 'Nach ${oeffnen.inMilliseconds} ms vollständig offen');
      expect(welt.ansicht.offen[1], 0, reason: 'Die nächste Truhe bleibt zu');
      pruefeOffen(tester, 0, breite: BilderbuchMasse.truheOffenGross, skala: skala);
      final rahmen = tester.getRect(rahmenBild(0));
      expect(rahmen.width, closeTo(BilderbuchMasse.truheOffenGross, 0.5), reason: 'Truhe 255 breit');
      expect(rahmen.center.dx, closeTo(BilderbuchMasse.truhePlatzAktuell.dx, 0.5), reason: 'waagerecht bleibt die Truhe stehen');
      expect(rahmen.bottom, closeTo(zu.bottom, 0.5), reason: 'Unterkante bleibt beim Wachsen stehen');
      expect(rahmen.top, lessThan(zu.top - 60), reason: 'Die Truhe wächst nach oben');
      await ladeBilder(tester);
      // Sichtbar: Münzen (Gold), lila und mintfarbener Edelstein, Stern.
      await erwarteSchatzSichtbar(tester, 0, 'offen');
      await bildschirmfoto(tester, 'offen');
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  // ---- Kriterium 3a: Falsche Antwort → Truhe bleibt zu --------------------

  testWidgets(
    'AP1-3a: Falsche Antwort → Hinweis, die Truhe bleibt zu: nach 2 s kein Deckel, kein Schatz, keine Strahlen, keine Drehung, die geschlossene Grafik steht gerade mit Glühen und braunem Holz (800x1280 dp, echte App)',
    (tester) async {
      await starteApp(tester, gross);
      await oeffneSchatzsuche(tester);
      final welt = weltVon(tester);
      final runde = rundeVon(tester);
      final falscheZahl = await tippeFalsch(tester);

      // Zwei Sekunden – länger als Wackeln (320 ms) und Aufklappen (800 ms)
      // zusammen: nichts davon beginnt.
      await tester.pump(const Duration(seconds: 2));
      expect(runde.versuche, 1, reason: 'Die falsche Antwort wurde gezählt');
      expect(find.text(SchatzTexte.hinweis).hitTestable(), findsOneWidget, reason: 'Hinweis nach der falschen Antwort');
      expect(find.text(SchatzTexte.lob), findsNothing, reason: 'Kein Lob ohne Erfolg');
      expect(touchAntwort(0).hitTestable(), findsOneWidget, reason: 'Die Kristalle bleiben');
      expect(welt.ansicht.offen, everyElement(0), reason: 'Keine Truhe öffnet sich');
      for (var i = 0; i < truhenDerRunde; i++) {
        expect(offeneEbenen(i), findsNothing, reason: 'Truhe $i: nach der falschen Antwort kein Deckel und kein Schatz');
      }
      pruefeZu(tester, 0);
      expect(gluehenDeckkraft(tester, 0), greaterThanOrEqualTo(BilderbuchMasse.truheGlowMinDeckkraft), reason: 'Die aktuelle Truhe glüht weiter');
      // Sichtbar: braunes Holz statt Gold an der Stelle der Münzen.
      final zu = tester.getRect(geschlossen(0));
      expect(zu.width, closeTo(BilderbuchMasse.truheAktuell, 0.5), reason: 'Truhe nicht gewachsen');
      final holz = await farbeAmPunkt(tester, relativ(zu, 0.5, 0.4));
      final (hr, hg, hb, _) = kanaele(holz);
      expect(hr, inInclusiveRange(110, 215), reason: 'Geschlossene Truhe zeigt braunes Holz, kein Gold: $holz');
      expect(hg, lessThan(hr), reason: 'Holz ist braun: $holz');
      expect(hb, lessThan(hg), reason: 'Holz ist braun: $holz');
      expect(falscheZahl, isNot(runde.aufgabe!.antwort));
      await bildschirmfoto(tester, 'falsche-antwort');
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  // ---- Kriterium 4: Truhe bleibt offen und voll beim Weiterrücken ----------

  testWidgets(
    'AP1-4: Richtige Antwort → Wizzy läuft, die Karte rückt weiter → die Truhe bleibt beim Nachrücken offen und steht oben weiter offen und voll (Münzen und Edelsteine sichtbar); nach der zweiten Truhe ist auch die zweite oben offen und voll (800x1280 dp, echte App)',
    (tester) async {
      await starteApp(tester, gross);
      await oeffneSchatzsuche(tester);
      final welt = weltVon(tester);
      final runde = rundeVon(tester);
      const skala = 1.0;

      // Erste Truhe öffnen (0,8 s).
      await tippeRichtig(tester);
      await tester.pump(const Duration(milliseconds: 1000));
      expect(welt.ansicht.offen[0], 1);
      pruefeOffen(tester, 0, breite: BilderbuchMasse.truheOffenGross, skala: skala);

      // Lauf zur nächsten Truhe (5 s): die Karte rückt weiter (0,3 s). Der
      // Wechsel fällt auf den Tipp bei genau 5,0 s (4,5 s + 0,4 s + 0,1 s),
      // damit das Nachrücken in kleinen Schritten sichtbar wird.
      for (var i = 0; i < 7; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.pump(const Duration(milliseconds: 400));
      expect(runde.phase, SchatzRundenPhase.wechsel, reason: 'Noch im Lauf zur nächsten Truhe');
      pruefeOffen(tester, 0, breite: BilderbuchMasse.truheOffenGross, skala: skala);
      await tester.pump(const Duration(milliseconds: 100));
      expect(runde.station, 1, reason: 'Wechsel zur nächsten Station');
      // Beim Nachrücken (0,3 s): offen, volle Deckkraft – und die Breite
      // schrumpft weich, Schritt für Schritt von 255 auf 200, ohne Sprung.
      final breiten = <double>[];
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        pruefeOffen(tester, 0, skala: skala);
        breiten.add(tester.getRect(rahmenBild(0)).width);
      }
      expect(
        breiten.first,
        inInclusiveRange(BilderbuchMasse.truheOffen, BilderbuchMasse.truheOffenGross),
        reason: 'Beim Nachrücken schrumpft die offene Truhe weich von 255 richtung 200: $breiten',
      );
      for (var i = 1; i < breiten.length; i++) {
        expect(
          breiten[i],
          lessThanOrEqualTo(breiten[i - 1] + 1e-6),
          reason: 'Beim Nachrücken wird die offene Truhe nie breiter (weiches Schrumpfen): $breiten',
        );
      }
      expect(
        breiten
            .where(
              (b) =>
                  b > BilderbuchMasse.truheOffen + 0.5 &&
                  b < BilderbuchMasse.truheOffenGross - 0.5,
            )
            .length,
        greaterThanOrEqualTo(2),
        reason: 'Das Schrumpfen geht über Zwischenwerte zwischen 255 und 200: $breiten',
      );
      expect(
        breiten.last,
        closeTo(BilderbuchMasse.truheOffen, 0.5),
        reason: 'Am Ende des Nachrückens ist die offene Truhe 200 breit: $breiten',
      );
      await ladeBilder(tester);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));
      expect(runde.phase, SchatzRundenPhase.frage, reason: 'Die nächste Aufgabe steht');
      expect(zauberspruch(), findsOneWidget);
      // Oben: offen (200 breit, Mitte (400, 300)) und voll.
      pruefeOffen(tester, 0, breite: BilderbuchMasse.truheOffen, skala: skala);
      final oben = tester.getRect(rahmenBild(0));
      expect(oben.center, offsetMoreOrLessEquals(BilderbuchMasse.truhePlatzOben, epsilon: 0.5), reason: 'Offene Truhe oben (400, 300)');
      expect(welt.ansicht.offen[1], 0, reason: 'Die neue aktuelle Truhe ist zu');
      pruefeZu(tester, 1);
      await erwarteSchatzSichtbar(tester, 0, 'oben nachgerückt');
      await bildschirmfoto(tester, 'oben-nachgerueckt');

      // Zweite Truhe: auch sie bleibt nach dem Lauf oben offen und voll; die
      // erste steht eine Station weiter oben (ausgeblendet) und ist noch
      // immer offen.
      await tippeRichtig(tester);
      await tester.pump(const Duration(milliseconds: 1000));
      pruefeOffen(tester, 1, breite: BilderbuchMasse.truheOffenGross, skala: skala);
      await laufeZurNaechstenTruhe(tester);
      expect(runde.station, 2);
      expect(runde.phase, SchatzRundenPhase.frage);
      await ladeBilder(tester);
      pruefeOffen(tester, 1, breite: BilderbuchMasse.truheOffen, skala: skala);
      expect(
        tester.getRect(rahmenBild(1)).center,
        offsetMoreOrLessEquals(BilderbuchMasse.truhePlatzOben, epsilon: 0.5),
        reason: 'Zweite Truhe oben (400, 300)',
      );
      pruefeZu(tester, 2);
      for (final f in [strahlen(0), deckel(0), schatz(0), koerper(0)]) {
        expect(f, findsOneWidget, reason: 'Die erste Truhe ist weiter oben noch offen');
      }
      expect(deckelSkala(tester, 0), closeTo(1, 1e-9));
      expect(schatzDeckkraft(tester, 0), 1);
      await erwarteSchatzSichtbar(tester, 1, 'zweite Truhe oben');
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  // ---- Kriterium 5a: Abgeschaltete Animationen → sofort offen --------------

  testWidgets(
    'AP1-5a: Abgeschaltete Animationen (MediaQuery.disableAnimations, wie „Animationen entfernen“ im System) → nach der richtigen Antwort ist die Truhe sofort offen: kein Wackeln, kein Aufklappen, Deckel und Schatz vom ersten Frame an (800x1280 dp, echte App)',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await starteApp(tester, gross);
      await oeffneSchatzsuche(tester);
      final welt = weltVon(tester);
      expect(
        MediaQuery.disableAnimationsOf(tester.element(find.byType(SchatzsucheScreen))),
        isTrue,
        reason: 'Die System-Einstellung erreicht die Schatzsuche',
      );
      pruefeZu(tester, 0);

      await tippeRichtig(tester);
      // Erster Frame nach dem Tipp: offen – ohne Wackeln und Aufklappen.
      await tester.pump(const Duration(milliseconds: 16));
      expect(welt.ansicht.offen[0], 1, reason: 'Sofort offen');
      pruefeOffen(tester, 0, breite: BilderbuchMasse.truheOffenGross, skala: 1.0);
      expect(find.text(SchatzTexte.lob), findsOneWidget);
      // Kein Zwischenzustand: in den folgenden Frames (innerhalb der 0,8 s,
      // in der die Truhe sonst wackelt und aufklappt) bleibt sie voll offen.
      for (final ms in const <int>[50, 100, 150, 154, 100, 200]) {
        await tester.pump(Duration(milliseconds: ms));
        pruefeOffen(tester, 0, breite: BilderbuchMasse.truheOffenGross, skala: 1.0);
      }
      await ladeBilder(tester);
      await erwarteSchatzSichtbar(tester, 0, 'ohne Animationen');
      await bildschirmfoto(tester, 'ohne-animation');
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  // ---- Kriterium 7a: Kein Overflow, keine Überdeckung – drei Größen --------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP1-7a: Bei $name dp kein Overflow durch die offene Truhe – beim Öffnen, beim Nachfedern des Deckels, voll offen (255 breit) und nach dem Weiterrücken überdeckt sie weder Kopfleiste noch Wizzy (echte App)',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffneSchatzsuche(tester);
        final welt = weltVon(tester);
        final skala = BilderbuchSkala.fuer(groesse);
        expect(tester.takeException(), isNull, reason: 'Kein Overflow beim Start ($name)');
        expect(geschlossen(0), findsOneWidget);

        await tippeRichtig(tester);
        // Öffnen beginnt (360 ms): Deckel fast zu, Strahlen blenden ein.
        await tester.pump(const Duration(milliseconds: 360));
        expect(welt.ansicht.offen[0], closeTo(0.45, 0.01));
        pruefeLage(tester, 'Öffnen beginnt (360 ms, $name)', groesse, wizzyStrikt: false);
        // Nachfedern (560 ms) und Überschwingen (620 ms): der Deckel ragt
        // am höchsten.
        await tester.pump(const Duration(milliseconds: 200));
        expect(deckelSkala(tester, 0), greaterThan(0.9));
        pruefeLage(tester, 'Deckel federt nach (560 ms, $name)', groesse, wizzyStrikt: false);
        await tester.pump(const Duration(milliseconds: 60));
        expect(deckelSkala(tester, 0), greaterThan(1.0), reason: 'Deckel schwingt über');
        pruefeLage(tester, 'Deckel schwingt über (620 ms, $name)', groesse, wizzyStrikt: false);
        // Voll offen (1000 ms): 255 breit, Deckel und Schatz decken Wizzy
        // nicht.
        await tester.pump(const Duration(milliseconds: 380));
        expect(welt.ansicht.offen[0], 1);
        pruefeOffen(tester, 0, breite: BilderbuchMasse.truheOffenGross, skala: skala);
        pruefeLage(tester, 'offen (1000 ms, $name)', groesse, wizzyStrikt: true);
        await ladeBilder(tester);
        pruefeLage(tester, 'offen, Bilder dekodiert ($name)', groesse, wizzyStrikt: true);
        if (name != '800x1280') await bildschirmfoto(tester, 'offen-$name');

        // Weiterrücken: die offene Truhe steht oben – unter der Kopfleiste,
        // Wizzy an der neuen Truhe, nichts überdeckt.
        await laufeZurNaechstenTruhe(tester);
        expect(welt.runde.station, 1);
        pruefeOffen(tester, 0, breite: BilderbuchMasse.truheOffen, skala: skala);
        expect(
          tester.getRect(rahmenBild(0)).center.dx,
          closeTo(BilderbuchMasse.truhePlatzOben.dx * skala, 0.5),
          reason: 'Offene Truhe oben mittig ($name)',
        );
        pruefeZu(tester, 1);
        pruefeLage(tester, 'oben nachgerückt ($name)', groesse, wizzyStrikt: true);
        expect(tester.takeException(), isNull, reason: 'Kein Overflow nach dem Weiterrücken ($name)');
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ===========================================================================
  // AP2 – Edelstein fliegt zur nächsten Flamme und entzündet sie
  // ===========================================================================

  /// Dauer des Edelsteinflugs (Spezifikation: 700 ms); er startet mit dem
  /// Ende des Öffnens (800 ms) – Ankunft 1,5 s nach der Antwort.
  const flug = BilderbuchMasse.edelsteinFlugDauer;

  Finder fackelPille() =>
      inScreen(find.byKey(const ValueKey<String>('schatz-fackeln')));
  Finder fackel(int i) => inScreen(find.byKey(SchatzKeys.fackel(i)));

  /// Das Bild der Flamme [i] unter ihrem `Transform.scale` (Puls) – sein
  /// Rahmen ist der, den der Nutzer sieht.
  Finder fackelBild(int i) => find.descendant(
    of: fackel(i),
    matching: bildMitAsset(BilderbuchAssets.flamme),
  );

  /// Der fliegende Edelstein – nur im Baum, solange der Flug läuft.
  Finder edelstein() => inScreen(find.byKey(SchatzKeys.edelstein));
  Finder rundenEnde() =>
      inScreen(find.byKey(const ValueKey<String>('schatz-rundenende')));

  /// Grau-Filter über den verloschenen Flammen der Pille.
  Finder grauFilter() =>
      find.descendant(of: fackelPille(), matching: find.byType(ColorFiltered));

  /// Sichtbar brennend: über dem Bild der Flamme [i] liegt kein Grau-Filter.
  bool brennt(int i) =>
      find
          .descendant(of: fackel(i), matching: find.byType(ColorFiltered))
          .evaluate()
          .isEmpty;

  /// Zahl der brennenden Flammen, wie die Pille sie zeigt.
  int brennendeFlammen(WidgetTester tester) =>
      truhenDerRunde - grauFilter().evaluate().length;

  /// Puls-Skalierung der Flamme [i] (1 = ruhig; nach dem Entzünden einmal
  /// 1 → 1,5 → 1).
  double fackelSkala(WidgetTester tester, int i) =>
      tester.widget<Transform>(fackel(i)).transform.entry(0, 0);

  Future<Color> flammeFarbe(WidgetTester tester, int i) => farbeAmPunkt(
    tester,
    relativ(tester.getRect(fackelBild(i)), 0.25, 0.5),
  );

  Future<void> erwarteFlammeBrennt(WidgetTester tester, int i, String wann) async {
    expect(brennt(i), isTrue, reason: '$wann: Flamme ${i + 1} brennt (kein Grau-Filter)');
    final c = await flammeFarbe(tester, i);
    final (r, _, b, _) = kanaele(c);
    expect(r - b, greaterThan(80), reason: '$wann: Flamme ${i + 1} in Orange: $c');
  }

  Future<void> erwarteFlammeGrau(WidgetTester tester, int i, String wann) async {
    expect(brennt(i), isFalse, reason: '$wann: Flamme ${i + 1} ist verloschen (Grau-Filter)');
    final c = await flammeFarbe(tester, i);
    final (r, g, b, _) = kanaele(c);
    expect((r - b).abs(), lessThan(30), reason: '$wann: Flamme ${i + 1} ist grau, nicht orange: $c');
    expect(r, greaterThan(170), reason: '$wann: Verloschene Flamme ist blass (40 % Deckkraft): $c');
    expect(g, closeTo(r, 12), reason: '$wann: Verloschene Flamme ist grau: $c');
  }

  // ---- Kriterium 2: Edelstein fliegt zur Flamme, die erst bei Ankunft brennt

  testWidgets(
    'AP2-2: Richtige Antwort → die Truhe klappt auf, ein Edelstein steigt über ihr auf und fliegt in einem Bogen zur nächsten Flamme der Kopfleiste → unterwegs (1,2 s, 1,45 s) ist die Flamme noch grau → 1,5 s nach der Antwort kommt er an: der Edelstein ist weg, die Flamme brennt orange (800x1280 dp, echte App)',
    (tester) async {
      await starteApp(tester, gross);
      await oeffneSchatzsuche(tester);
      final welt = weltVon(tester);
      const skala = 1.0;
      expect(edelstein(), findsNothing, reason: 'Vor der Antwort fliegt nichts');
      expect(grauFilter(), findsNWidgets(truhenDerRunde), reason: 'Alle Flammen sind verloschen');
      await erwarteFlammeGrau(tester, 0, 'Vor der Antwort');
      final flamme0 = tester.getRect(fackelBild(0));

      await tippeRichtig(tester);

      // 800 ms: Die Truhe ist offen – der Edelstein startet über ihrer Mitte,
      // etwas oberhalb (über dem Schatz), weit unter der Flamme.
      await tester.pump(oeffnen);
      expect(welt.ansicht.offen[0], 1, reason: 'Truhe offen nach ${oeffnen.inMilliseconds} ms');
      expect(edelstein(), findsOneWidget, reason: 'Mit dem Öffnen startet der Edelstein');
      final start = tester.getRect(edelstein());
      expect(
        start.center,
        offsetMoreOrLessEquals(SchatzSlots.edelsteinStart() * skala, epsilon: 0.5),
        reason: 'Start: Mitte der offenen Truhe, etwas oberhalb',
      );
      expect(start.width, closeTo(BilderbuchMasse.edelsteinStart * skala, 0.5), reason: 'Edelstein 48 breit am Start');
      expect(
        start.center.dx,
        closeTo(BilderbuchMasse.truhePlatzAktuell.dx * skala, 0.5),
        reason: 'Der Edelstein startet über der Truhe',
      );
      final truheMitte = SchatzSlots.truhe(0, 1).mitte * skala;
      expect(
        start.center.dy,
        lessThan(truheMitte.dy - 20),
        reason: 'Der Edelstein startet über dem Schatz: Mitte der offenen Truhe ($truheMitte), etwas oberhalb',
      );
      expect(
        start.center.dy,
        greaterThan(tester.getRect(rahmenBild(0)).top),
        reason: 'Der Edelstein startet innerhalb der offenen Truhe, über dem Schatz',
      );
      expect(
        start.center.dy - flamme0.center.dy,
        greaterThan(200),
        reason: 'Der Edelstein startet weit unter der Flamme in der Kopfleiste',
      );
      await dekodiereOhneZeit(tester);
      await erwarteFlammeGrau(tester, 0, 'Flugstart (800 ms)');
      expect(brennendeFlammen(tester), 0, reason: 'Beim Start brennt noch keine Flamme');
      expect(
        find.bySemanticsLabel('Truhe 2 von $truhenDerRunde'),
        findsOneWidget,
        reason: 'Der Vorlesetext zählt die geöffnete Truhe („offen“)',
      );

      // 1200 ms: mitten im Flug – der Edelstein ist nach oben gewandert, im
      // Bogen nach rechts ausgeschwungen (die Flamme liegt links) und wird
      // kleiner; die Flamme ist noch grau.
      await tester.pump(const Duration(milliseconds: 400));
      expect(welt.ansicht.edelstein, closeTo(400 / flug.inMilliseconds, 0.01));
      expect(edelstein(), findsOneWidget, reason: 'Nach 1,2 s ist der Edelstein unterwegs');
      final mitte = tester.getRect(edelstein());
      expect(
        mitte.center.dy,
        lessThan(start.center.dy - 100),
        reason: 'Der Edelstein fliegt der Kopfleiste entgegen: $start → $mitte',
      );
      expect(
        mitte.center.dx,
        greaterThan(start.center.dx + 20),
        reason: 'Der Flug schwingt in einem Bogen nach rechts aus (die Flamme liegt links): $mitte',
      );
      expect(
        mitte.width,
        inInclusiveRange(BilderbuchMasse.edelsteinZiel * skala, start.width - 1),
        reason: 'Der Edelstein wird auf dem Flug kleiner (48 → 24)',
      );
      expect(
        find.descendant(of: edelstein(), matching: bildMitAsset(BilderbuchAssets.edelstein)),
        findsOneWidget,
        reason: 'Der fliegende Edelstein ist das Bild edelstein.png',
      );
      await dekodiereOhneZeit(tester);
      await erwarteFlammeGrau(tester, 0, 'mitten im Flug (1,2 s)');
      expect(brennendeFlammen(tester), 0, reason: 'Während des Flugs brennt die neue Flamme noch nicht');
      expect(
        tester.widget<FackelPille>(inScreen(find.byType(FackelPille))).brennend,
        0,
        reason: 'Die Pille zeigt 0 brennende Flammen (1 weniger als offen)',
      );
      // Sichtbar: An der Stelle, wo der Edelstein steht, ist er gemalt –
      // nach der Ankunft zeigt der Bildschirm dort etwas anderes.
      final edelsteinFarbe = await farbeAmPunkt(tester, mitte.center);
      await bildschirmfoto(tester, '01-edelsteinflug', paket: 'ap2');

      // 1450 ms: kurz vor der Ankunft – dicht an der Flamme, fast auf Zielgröße
      // geschrumpft; die Flamme brennt noch nicht (1,5 s nicht erreicht).
      await tester.pump(const Duration(milliseconds: 250));
      expect(edelstein(), findsOneWidget, reason: 'Kurz vor 1,5 s ist der Edelstein noch unterwegs');
      final knapp = tester.getRect(edelstein());
      expect(
        (knapp.center - flamme0.center).distance,
        lessThan(25),
        reason: 'Kurz vor der Ankunft ist der Edelstein an der Flamme: $knapp, Flamme $flamme0',
      );
      expect(
        knapp.width,
        closeTo(BilderbuchMasse.edelsteinZiel * skala, 2),
        reason: 'Der Edelstein ist auf 24 geschrumpft (Zielgröße)',
      );
      await erwarteFlammeGrau(tester, 0, 'kurz vor der Ankunft (1,45 s)');

      // 1600 ms: angekommen (1,5 s) – der Edelstein ist weg, die Flamme brennt.
      await tester.pump(const Duration(milliseconds: 150));
      expect(welt.ansicht.edelstein, 1, reason: 'Der Edelstein ist angekommen');
      expect(edelstein(), findsNothing, reason: 'Nach der Ankunft ist der Edelstein nicht mehr im Bild');
      await erwarteFlammeBrennt(tester, 0, 'nach der Ankunft (1,6 s)');
      expect(brennendeFlammen(tester), 1, reason: 'Genau die erste Flamme brennt');
      expect(grauFilter(), findsNWidgets(truhenDerRunde - 1), reason: 'Die übrigen Flammen bleiben grau');
      expect(
        find.bySemanticsLabel('Truhe 2 von $truhenDerRunde'),
        findsOneWidget,
        reason: 'Der Vorlesetext bleibt „Truhe 2 von 6“',
      );
      expect(
        await farbeAmPunkt(tester, mitte.center),
        isNot(edelsteinFarbe),
        reason: 'Der Edelstein war auf dem Flug sichtbar gemalt ($edelsteinFarbe) – nach der Ankunft nicht mehr',
      );
      expect(fackelSkala(tester, 0), greaterThan(1), reason: 'Die neu entzündete Flamme wird einmal kurz größer (Puls)');
      await dekodiereOhneZeit(tester);
      await bildschirmfoto(tester, '02-flamme-brennt', paket: 'ap2');
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  // ---- Kriterium 2 (Fall 4 des Issues): Pause während des Flugs ------------

  testWidgets(
    'AP2-2 (Pause): Edelstein unterwegs → Eltern-Bereich öffnen (langer Druck auf den Lautsprecher, Erwachsenen-Sperre, Eltern-Sheet) → der Edelstein steht mitten im Flug still, die Flamme bleibt grau, 4 s lang → Eltern-Bereich schließen → der Flug läuft von derselben Stelle weiter, der Edelstein kommt an, die Flamme brennt, nach dem Lauf steht die nächste Aufgabe (800x1280 dp, echte App)',
    (tester) async {
      await starteApp(tester, gross);
      await oeffneSchatzsuche(tester);
      final welt = weltVon(tester);
      await tippeRichtig(tester);
      await tester.pump(oeffnen);
      expect(welt.ansicht.offen[0], 1);
      expect(edelstein(), findsOneWidget, reason: 'Der Edelstein ist gestartet');
      // 200 ms in den Flug hinein: Der Edelstein ist aufgestiegen.
      await tester.pump(const Duration(milliseconds: 200));
      expect(welt.ansicht.edelstein, closeTo(200 / flug.inMilliseconds, 0.01));

      // Eltern-Bereich wie ein Elternteil öffnen: langer Druck auf den
      // Lautsprecher → Erwachsenen-Sperre. Ab dem langen Druck pausiert das
      // Spiel (Issue #88): Der Edelstein steht, wo er gerade ist.
      await tester.longPress(key('touch-ton').hitTestable());
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(SperreKeys.dialog), findsOneWidget, reason: 'Langer Druck auf den Lautsprecher bringt die Erwachsenen-Sperre');
      expect(edelstein(), findsOneWidget, reason: 'Der Edelstein ist mitten im Flug stehen geblieben');
      final gestellt = tester.getRect(edelstein());
      final gestelltTeil = welt.ansicht.edelstein;
      expect(gestelltTeil, inExclusiveRange(0, 1), reason: 'Der Flug ist erst teilweise gelaufen');
      expect(gestellt.center.dy, lessThan(SchatzSlots.edelsteinStart().dy - 1), reason: 'Der Edelstein ist schon aufgestiegen');

      // 2 s Sperre offen: nichts bewegt sich – weder Edelstein noch Flamme,
      // keine neue Aufgabe, kein Rundenende.
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(edelstein(), findsOneWidget, reason: 'Nach 2 s Sperre ist der Edelstein noch unterwegs');
      expect(
        tester.getRect(edelstein()),
        rectMoreOrLessEquals(gestellt, epsilon: 1e-6),
        reason: 'Während der Pause bleibt der Edelstein an derselben Stelle',
      );
      expect(welt.ansicht.edelstein, gestelltTeil, reason: 'Der Flug steht still');
      expect(brennt(0), isFalse, reason: 'Die Flamme brennt in der Pause nicht');
      expect(find.text(SchatzTexte.lob), findsOneWidget, reason: 'In der Pause kommt keine neue Aufgabe');
      expect(zauberspruch(), findsNothing);
      expect(rundenEnde(), findsNothing);

      // Sperre bestehen → Eltern-Sheet fährt hoch (Spiel bleibt pausiert),
      // 2 s offen: der Edelstein steht weiter still.
      await loeseSperre(tester);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(SperreKeys.dialog), findsNothing, reason: 'Nach bestandener Sperre schließt der Dialog');
      expect(find.byType(ElternBereichSheet).hitTestable(), findsOneWidget, reason: 'Das Eltern-Sheet ist über der Schatzsuche offen');
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(
        tester.getRect(edelstein()),
        rectMoreOrLessEquals(gestellt, epsilon: 1e-6),
        reason: 'Auch bei offenem Eltern-Bereich (insgesamt 4 s) steht der Edelstein still',
      );
      expect(brennt(0), isFalse, reason: 'Die Flamme brennt bei offenem Eltern-Bereich nicht');
      await dekodiereOhneZeit(tester);
      await bildschirmfoto(tester, '03-pause-elternbereich', paket: 'ap2');

      // Schließen durch Tipp neben das Sheet: Das Spiel läuft ab dem Tipp
      // weiter (das Sheet blendet nur noch aus) – der Edelstein fliegt von
      // derselben Stelle weiter und kommt an, die Flamme brennt.
      await tester.tapAt(const Offset(30, 40));
      final schritte = <Rect>[];
      for (var i = 0; i < 40 && edelstein().evaluate().isNotEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        if (edelstein().evaluate().isNotEmpty) schritte.add(tester.getRect(edelstein()));
      }
      expect(find.byType(ElternBereichSheet), findsNothing, reason: 'Tipp neben das Sheet schließt den Eltern-Bereich');
      expect(edelstein(), findsNothing, reason: 'Nach dem Fortsetzen kommt der Edelstein an');
      expect(schritte, isNotEmpty, reason: 'Der Flug lief nach der Pause weiter, statt zu springen');
      expect(
        schritte.any((r) => (r.center - gestellt.center).distance > 1),
        isTrue,
        reason: 'Der Edelstein bewegt sich nach dem Fortsetzen weiter: $gestellt → $schritte',
      );
      for (var i = 1; i < schritte.length; i++) {
        expect(
          schritte[i].center.dy,
          lessThanOrEqualTo(schritte[i - 1].center.dy + 1e-6),
          reason: 'Nach der Pause fliegt der Edelstein weiter Richtung Kopfleiste: $schritte',
        );
      }
      expect(welt.ansicht.edelstein, 1);
      await erwarteFlammeBrennt(tester, 0, 'nach der Pause');

      // Der Lauf zur nächsten Truhe läuft normal weiter.
      await laufeZurNaechstenTruhe(tester);
      expect(welt.runde.station, 1, reason: 'Lauf zur nächsten Station beendet');
      expect(zauberspruch(), findsOneWidget, reason: 'Die nächste Aufgabe steht');
      expect(brennt(0), isTrue, reason: 'Die erste Flamme brennt weiter');
      expect(edelstein(), findsNothing);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  // ---- Kriterium 3b: Falsche Antwort → kein Edelstein, keine Flamme neu ----

  testWidgets(
    'AP2-3b: Falsche Antwort → 2 s lang fliegt kein Edelstein (nirgends im Bild), alle 6 Flammen bleiben grau, keine brennt neu, kein Puls → erst die richtige Antwort lässt den Edelstein zur Flamme fliegen und sie nach der Ankunft entzünden (800x1280 dp, echte App)',
    (tester) async {
      await starteApp(tester, gross);
      await oeffneSchatzsuche(tester);
      final welt = weltVon(tester);
      final runde = rundeVon(tester);
      await erwarteFlammeGrau(tester, 0, 'Vor der Antwort');
      final falscheZahl = await tippeFalsch(tester);

      // In den 2 s, in denen nach einer richtigen Antwort Wackeln (320 ms),
      // Öffnen (800 ms) und Flug (bis 1,5 s) lägen: nichts davon beginnt.
      var verstrichen = 0;
      for (final ms in const <int>[100, 400, 500, 500, 500]) {
        await tester.pump(Duration(milliseconds: ms));
        verstrichen += ms;
        expect(edelstein(), findsNothing, reason: 'Nach $verstrichen ms: nach einer falschen Antwort fliegt kein Edelstein');
      }
      expect(runde.versuche, 1);
      expect(welt.ansicht.offen, everyElement(0), reason: 'Keine Truhe öffnet sich');
      expect(welt.ansicht.edelstein, 1, reason: 'Kein Flug gestartet');
      expect(welt.ansicht.puls, 1, reason: 'Kein Puls');
      expect(grauFilter(), findsNWidgets(truhenDerRunde), reason: 'Alle Flammen sind noch verloschen');
      expect(
        tester.widget<FackelPille>(inScreen(find.byType(FackelPille))).brennend,
        0,
        reason: 'Keine Flamme brennt',
      );
      for (var i = 0; i < truhenDerRunde; i++) {
        expect(fackelSkala(tester, i), 1, reason: 'Flamme ${i + 1} pulsiert nicht');
      }
      await erwarteFlammeGrau(tester, 0, '2 s nach der falschen Antwort');
      expect(find.bySemanticsLabel('Truhe 1 von $truhenDerRunde'), findsOneWidget, reason: 'Kein Fortschritt');
      expect(find.text(SchatzTexte.hinweis), findsOneWidget, reason: 'Der Hinweis steht weiter');
      await bildschirmfoto(tester, '04-falsche-antwort', paket: 'ap2');
      expect(falscheZahl, isNot(runde.aufgabe!.antwort));

      // Jetzt die richtige Antwort: Der Edelstein fliegt, die Flamme brennt
      // erst nach der Ankunft – der Flug hängt also an der richtigen Antwort.
      await tippeRichtig(tester);
      await tester.pump(const Duration(milliseconds: 1200));
      expect(edelstein(), findsOneWidget, reason: 'Nach der richtigen Antwort fliegt der Edelstein');
      expect(brennt(0), isFalse, reason: 'Unterwegs brennt die Flamme noch nicht');
      await tester.pump(const Duration(milliseconds: 400));
      expect(edelstein(), findsNothing);
      await erwarteFlammeBrennt(tester, 0, 'nach der richtigen Antwort');
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  // ---- Kriterium 5b: Abgeschaltete Animationen → Flamme sofort, kein Flug --

  testWidgets(
    'AP2-5b: Abgeschaltete Animationen (MediaQuery.disableAnimations, wie „Animationen entfernen“ im System) → nach der richtigen Antwort brennt die Flamme vom ersten Frame an, ohne Flug: kein Edelstein im Bild, kein Puls, auch 1,6 s später nicht (800x1280 dp, echte App)',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await starteApp(tester, gross);
      await oeffneSchatzsuche(tester);
      final welt = weltVon(tester);
      expect(
        MediaQuery.disableAnimationsOf(tester.element(find.byType(SchatzsucheScreen))),
        isTrue,
        reason: 'Die System-Einstellung erreicht die Schatzsuche',
      );
      await erwarteFlammeGrau(tester, 0, 'Vor der Antwort');

      await tippeRichtig(tester);
      // Erster Frame nach dem Tipp: Flamme brennt, kein Edelstein.
      await tester.pump(const Duration(milliseconds: 16));
      expect(
        tester.widget<FackelPille>(inScreen(find.byType(FackelPille))).brennend,
        1,
        reason: 'Ab dem ersten Frame brennt die Flamme (brennend = offen)',
      );
      await erwarteFlammeBrennt(tester, 0, 'erster Frame nach der Antwort');
      expect(edelstein(), findsNothing, reason: 'Ohne Flug ist kein Edelstein im Bild');
      expect(welt.ansicht.offen[0], 1, reason: 'Die Truhe ist sofort offen');

      // In den 1,6 s, in denen der Edelstein sonst öffnet und fliegt: bleibt
      // alles beim Endzustand – kein Edelstein, die Flamme brennt, ohne Puls.
      var verstrichen = 16;
      for (final ms in const <int>[100, 300, 184, 500, 500]) {
        await tester.pump(Duration(milliseconds: ms));
        verstrichen += ms;
        expect(edelstein(), findsNothing, reason: 'Nach $verstrichen ms: kein Edelstein (kein Flug)');
        expect(brennt(0), isTrue, reason: 'Nach $verstrichen ms brennt die Flamme weiter');
        expect(fackelSkala(tester, 0), 1, reason: 'Nach $verstrichen ms pulsiert die Flamme nicht (reduzierte Bewegung)');
      }
      expect(welt.ansicht.edelstein, 1, reason: 'Der Edelstein ist sofort „angekommen“');
      expect(welt.ansicht.puls, 1);
      expect(brennendeFlammen(tester), 1);
      expect(grauFilter(), findsNWidgets(truhenDerRunde - 1));
      await erwarteFlammeBrennt(tester, 0, '1,6 s nach der Antwort');
      expect(find.bySemanticsLabel('Truhe 2 von $truhenDerRunde'), findsOneWidget);
      await bildschirmfoto(tester, '05-ohne-animation-flamme', paket: 'ap2');
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  // ---- Kriterium 6: Alles innerhalb der 5 s, auch bei der letzten Truhe ----

  testWidgets(
    'AP2-6: Sechs Truhen nacheinander lösen → nach jeder Antwort ist der Edelsteinflug (1,5 s) fertig und die Flamme brennt, bevor nach 5 s die nächste Aufgabe steht → auch bei der letzten Truhe fliegt der Edelstein fertig und entzündet die sechste Flamme, während des Flugs ist die Runde noch nicht zu Ende; erst nach dem Lauf erscheint das Rundenende (800x1280 dp, echte App)',
    (tester) async {
      await starteApp(tester, gross);
      await oeffneSchatzsuche(tester);
      final welt = weltVon(tester);
      final runde = welt.runde;
      expect(runde.truhenZahl, truhenDerRunde);

      // Truhen 1–5: Flug (1,5 s) und Flamme lange vor der nächsten Aufgabe (5 s).
      for (var truhe = 0; truhe < truhenDerRunde - 1; truhe++) {
        expect(zauberspruch(), findsOneWidget, reason: 'Aufgabe ${truhe + 1} steht');
        expect(edelstein(), findsNothing, reason: 'Vor der Antwort ${truhe + 1} fliegt nichts');
        expect(brennt(truhe), isFalse, reason: 'Flamme ${truhe + 1} ist noch grau');
        await tippeRichtig(tester);

        // 1,2 s: Der Edelstein ist zur Flamme ${truhe + 1} unterwegs, noch
        // keine neue Aufgabe (der Lauf dauert 5 s).
        await tester.pump(const Duration(milliseconds: 1200));
        expect(edelstein(), findsOneWidget, reason: 'Truhe ${truhe + 1}: Edelstein unterwegs');
        expect(brennt(truhe), isFalse, reason: 'Truhe ${truhe + 1}: Flamme brennt erst bei Ankunft');
        expect(zauberspruch(), findsNothing, reason: 'Truhe ${truhe + 1}: noch im Lauf, keine neue Aufgabe');

        // 1,6 s: Flug fertig, Flamme brennt – 3,4 s bevor die nächste
        // Aufgabe kommt.
        await tester.pump(const Duration(milliseconds: 400));
        expect(edelstein(), findsNothing, reason: 'Truhe ${truhe + 1}: Flug nach 1,6 s fertig');
        await erwarteFlammeBrennt(tester, truhe, 'Truhe ${truhe + 1}: Flamme brennt nach 1,6 s');
        expect(brennendeFlammen(tester), truhe + 1, reason: 'Truhe ${truhe + 1}: ${truhe + 1} Flammen brennen');
        expect(grauFilter(), findsNWidgets(truhenDerRunde - truhe - 1));
        expect(find.text(SchatzTexte.lob).hitTestable(), findsOneWidget, reason: 'Truhe ${truhe + 1}: noch im Lob (Lauf zur nächsten Truhe)');
        expect(rundenEnde(), findsNothing, reason: 'Truhe ${truhe + 1}: kein Rundenende mitten in der Runde');

        // Rest des Laufs (bis 5,1 s) und Nachrücken: nächste Aufgabe, alle
        // bisherigen Flammen brennen, kein Edelstein mehr im Bild.
        await tester.pump(const Duration(milliseconds: 3500));
        expect(zauberspruch(), findsOneWidget, reason: 'Truhe ${truhe + 1}: nach 5,1 s steht die nächste Aufgabe');
        expect(runde.station, truhe + 1, reason: 'Truhe ${truhe + 1}: Wechsel zur nächsten Station');
        expect(find.text(SchatzTexte.lob), findsNothing);
        await tester.pump(const Duration(milliseconds: 400));
        expect(edelstein(), findsNothing);
        for (var f = 0; f <= truhe; f++) {
          expect(brennt(f), isTrue, reason: 'Flamme ${f + 1} brennt weiter');
        }
      }

      // Letzte Truhe: Der Flug läuft fertig und entzündet die letzte Flamme –
      // das Rundenende erscheint erst danach (nach dem Lauf von 5 s).
      expect(runde.station, truhenDerRunde - 1);
      expect(zauberspruch(), findsOneWidget, reason: 'Die letzte Aufgabe steht');
      expect(grauFilter(), findsOneWidget, reason: 'Nur die letzte Flamme ist noch grau');
      expect(rundenEnde(), findsNothing);
      await tippeRichtig(tester);
      await tester.pump(const Duration(milliseconds: 1200));
      expect(edelstein(), findsOneWidget, reason: 'Letzte Truhe: Der Edelstein fliegt zur letzten Flamme');
      expect(brennt(truhenDerRunde - 1), isFalse, reason: 'Letzte Flamme brennt erst bei Ankunft');
      expect(rundenEnde(), findsNothing, reason: 'Während des Flugs ist die Runde noch nicht zu Ende');
      expect(find.text(SchatzTexte.lob), findsOneWidget);
      await dekodiereOhneZeit(tester);
      await bildschirmfoto(tester, '06-letzte-truhe-flug', paket: 'ap2');

      await tester.pump(const Duration(milliseconds: 400));
      expect(edelstein(), findsNothing, reason: 'Letzte Truhe: Flug nach 1,6 s fertig');
      await erwarteFlammeBrennt(tester, truhenDerRunde - 1, 'letzte Flamme brennt nach der Ankunft');
      expect(brennendeFlammen(tester), truhenDerRunde, reason: 'Alle 6 Flammen brennen');
      expect(grauFilter(), findsNothing);
      expect(rundenEnde(), findsNothing, reason: 'Das Rundenende erscheint erst nach dem Lauf (5 s), nicht mit der Ankunft');
      expect(find.text(SchatzTexte.lob), findsOneWidget, reason: 'Noch im Lob-Band bis zum Laufende');

      // 4,9 s: noch im Lauf; 5,2 s: Rundenende – nach dem fertigen Flug.
      await tester.pump(const Duration(milliseconds: 3300));
      expect(rundenEnde(), findsNothing, reason: 'Nach 4,9 s steht das Rundenende noch nicht (Lauf läuft)');
      expect(edelstein(), findsNothing);
      await tester.pump(const Duration(milliseconds: 300));
      expect(runde.phase, SchatzRundenPhase.abgeschlossen, reason: 'Nach dem Lauf ist die Runde abgeschlossen');
      expect(rundenEnde().hitTestable(), findsOneWidget, reason: 'Nach dem Lauf erscheint das Rundenende');
      expect(find.text('Runde geschafft!'), findsOneWidget);
      expect(edelstein(), findsNothing, reason: 'Am Rundenende fliegt nichts mehr');
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  // ---- Kriterium 7b: Kein Overflow während des Edelsteinflugs --------------

  for (final (nr, (name, groesse)) in geraete.indexed) {
    testWidgets(
      'AP2-7b: Bei $name dp kein Overflow während des Edelsteinflugs – am Start über der Truhe, im Bogen, kurz vor der Flamme und nach der Ankunft mit Puls; der Edelstein bleibt im Bild und überdeckt Wizzy nicht (echte App)',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffneSchatzsuche(tester);
        final welt = weltVon(tester);
        final skala = BilderbuchSkala.fuer(groesse);
        await tippeRichtig(tester);
        await tester.pump(oeffnen);
        expect(welt.ansicht.offen[0], 1);

        /// Der Edelstein ist unterwegs, vollständig im Bild, in seiner Größe
        /// (48 → 24 im Entwurf × Maßstab) und überdeckt Wizzy nicht – und
        /// nichts läuft über.
        void pruefeFlug(String wann) {
          expect(tester.takeException(), isNull, reason: '$wann ($name): kein Overflow');
          expect(edelstein(), findsOneWidget, reason: '$wann ($name): Edelstein unterwegs');
          final rect = tester.getRect(edelstein());
          final w = tester.getRect(wizzy());
          expect(rect.left, greaterThanOrEqualTo(-0.5), reason: '$wann ($name): Edelstein beginnt am Bildschirm: $rect');
          expect(rect.right, lessThanOrEqualTo(groesse.width + 0.5), reason: '$wann ($name): Edelstein endet am Bildschirmrand: $rect');
          expect(rect.top, greaterThanOrEqualTo(-0.5), reason: '$wann ($name): Edelstein beginnt am Bildschirm: $rect');
          expect(rect.bottom, lessThanOrEqualTo(groesse.height + 0.5), reason: '$wann ($name): Edelstein vollständig im Bild: $rect');
          expect(
            rect.width,
            inInclusiveRange(BilderbuchMasse.edelsteinZiel * skala - 0.5, BilderbuchMasse.edelsteinStart * skala + 0.5),
            reason: '$wann ($name): Edelstein zwischen 24 und 48 × Maßstab breit: $rect',
          );
          expect(rect.overlaps(w), isFalse, reason: '$wann ($name): Edelstein überdeckt Wizzy nicht ($rect, Wizzy $w)');
          expect(brennt(0), isFalse, reason: '$wann ($name): Flamme brennt erst bei Ankunft');
        }

        pruefeFlug('Flugstart (800 ms)');
        await tester.pump(const Duration(milliseconds: 200));
        pruefeFlug('aufgestiegen (1,0 s)');
        await tester.pump(const Duration(milliseconds: 200));
        pruefeFlug('im Bogen (1,2 s)');
        await dekodiereOhneZeit(tester);
        pruefeFlug('im Bogen, Bilder dekodiert (1,2 s)');
        // 800x1280 zeigt schon „ap2-01-edelsteinflug“; hier die zwei kleinen
        // Größen (Nr. 07, 08 – höchstens 8 Bilder je Paket).
        if (name != '800x1280') {
          await bildschirmfoto(tester, '0${nr + 6}-edelsteinflug-$name', paket: 'ap2');
        }
        await tester.pump(const Duration(milliseconds: 200));
        pruefeFlug('kurz vor der Flamme (1,4 s)');

        // Ankunft: Der Edelstein ist weg, die Flamme brennt und pulsiert –
        // auch das läuft bei $name nicht über.
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull, reason: 'Nach der Ankunft (1,6 s, $name): kein Overflow');
        expect(edelstein(), findsNothing);
        expect(fackelSkala(tester, 0), greaterThan(1), reason: 'Die Flamme pulsiert ($name)');
        await erwarteFlammeBrennt(tester, 0, 'nach der Ankunft (1,6 s, $name)');
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull, reason: 'Puls (1,8 s, $name): kein Overflow');
        expect(rundenEnde(), findsNothing);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}
