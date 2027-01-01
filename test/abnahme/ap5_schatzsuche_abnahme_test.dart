import 'dart:io';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/games/schatzsuche/welt.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/treasure_hunt/antwort_kristall.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_karte.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_slots.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatzsuche_screen.dart';
import 'package:lernolino/ui/widgets/badge.dart';
import 'package:lernolino/ui/widgets/karte.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/widgets/spruch_band.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahme AP5 – Schatzsuche im Bilderbuch-Stil (UI-Upgrade, PR #31).
/// Kriterien der Spezifikation:
///
/// 1. „Die Schatzsuche öffnet sich gemäß Entwurf 05_schatzsuche mit Karte
///    und Truhen.“
/// 2. „Antwort-Kristalle und Truhen entsprechen dem Entwurf.“
/// 3. „Golden-Test für 05_schatzsuche in 800×1280 und 600×960 ist grün,
///    kein Überlauf.“
/// 4. „Touch-Ziele sind mindestens 72 dp groß.“
///
/// Gespielt wie ein Kind es erlebt: App öffnen (echte App-Wurzel aus
/// `main.dart`, Seed 42 über die Test-Seam `schatzSeed` – die Aufgaben stehen
/// damit fest, die Goldens sind pixelstabil), auf dem Home die Karte
/// „Schatzsuche“ antippen, den Zauberspruch lesen und ausrechnen, einen
/// falschen Kristall antippen (freundlicher Hinweis, Kristall wackelt, Truhe
/// bleibt zu), den richtigen antippen (Truhe wackelt, klappt auf und zeigt
/// Münzen und Edelsteine – Issue #11 –, der Edelstein fliegt zur Flamme und
/// entzündet sie 1,5 s nach der Antwort – Issue #11 AP2 –, Lob-Band), nach
/// dem Lauf zur nächsten Truhe weiterspielen – nach vier
/// Truhen steht der Entwurfs-Stand (offene Truhe oben, aktuelle Truhe mit
/// Wizzy, nächste Truhe, vier Flammen an) –, die Runde zu Ende spielen und
/// über „Fertig“ zum Home zurück. Alles auf beiden Zielgeräten (Fire HD 10
/// 600×960 dp, Lenovo M10 Plus 800×1280 dp) und mit geladenen Schriften
/// Fredoka und Nunito, damit Text und Ziffern lesbar sind.
///
/// Maßgeblich ist der Entwurf `docs/design/entwuerfe/05_schatzsuche.png`
/// (Quelle `docs/design/quellen/build.py`, Abschnitt „05 Schatzsuche“, und
/// `screens.css`), Maße im 800×1280-Rahmen, skaliert mit dem Bilderbuch-Maßstab
/// (0,75 bei 600×960; Touch-Ziele nie unter 72 dp):
/// - Kopfleiste (`.top`, Außenabstand 28, Lücke 14): runder weißer Zurück-
///   Knopf 72 links, Fackel-Pille (60 hoch, Innenabstand 18, Flammen 34 breit
///   im Abstand 4, eine je Truhe – offen brennen, Rest grau mit 40 %), runder
///   weißer Lautsprecher 72 rechts; kein Titel, keine Stern-/Münz-Pille.
/// - Karte `bg_karte` mit Truhen: offene Truhe 200 breit bei (300, 200), die
///   aktuelle 180 bei (220, 440) mit warmem Glühen, Wizzy 120 bei (400, 470)
///   rechts daneben, die nächste 150 bei (290, 650) mit 85 % Deckkraft.
/// - Unten: Badge „Zauberspruch“ (Lila, weißer Text, Unterrand 5 in Lila-
///   Dunkel, 52 hoch, Fredoka 600/26, 8 über dem Band, mittig), Spruch-Band
///   (Außenabstand 40, 132 hoch, Radius 36, Verlauf Weiß → F6F3FF, Unterrand
///   7 #D2C8FA, Fredoka 700/76 Tinte, Rechenzeichen in Lila, Lücke 108 × 96
///   mit 5 gestrichelt Lila, „?“ Fredoka 700/60 Lila, Lücke 22 dazwischen).
/// - 34 darunter die Antwort-Kristalle (150 hoch, Außenabstand 40, Abstand
///   18, Reihenfolge Lila, Mint, Gelb, Pink; Zahl Fredoka 700/52 Weiß mit
///   Schatten 0 3px rgba(0,0,0,.22), 6 nach unten), 46 zum unteren Rand.
///
/// Sichtbarkeit wird am gerenderten Bild geprüft (Farbe am Bildschirmpunkt
/// aus der Wurzel-Ebene, Muster `captureImage`), nicht nur an Widget-
/// Eigenschaften: Ein Knopf ohne sichtbare Füllfarbe, eine Truhe oder ein
/// Kristall ohne Farbe auf dem Bild widerspricht dem Entwurf.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final goldensAn = goldensAktiv();

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const kleinGeraet = Size(600, 960);
  const grossGeraet = Size(800, 1280);
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Lauf zur nächsten Truhe: 5 s (Rundenlogik). 6 s pumpen lassen die
  /// Öffnungs-Animation (0,8 s, Issue #11), Wizzys Lauf, das Nachrücken der
  /// Karte (0,3 s) und das Konfetti (0,6 s) vollständig ablaufen.
  const laufZurNaechstenTruhe = Duration(seconds: 6);

  /// Startwert der Test-Seam `LernolinoApp(schatzSeed:)` – die Aufgaben der
  /// Runde stehen damit fest (pixelstabile Goldens).
  const seed = 42;

  /// Truhen einer Klasse-1-Runde.
  const truhenDerRunde = 6;

  /// Muster einer ±-Rechenaufgabe der Klasse 1: „7 + 8“, „13 − 5“
  /// (Minus ist das typografische Zeichen U+2212).
  final rechenMuster = RegExp(r'^(\d+)\s*([+−])\s*(\d+)$');

  Finder key(String id) => find.byKey(ValueKey<String>(id));
  Finder screen() => find.byType(SchatzsucheScreen);
  Finder inScreen(Finder matching) =>
      find.descendant(of: screen(), matching: matching);
  Finder zurueckKnopf() => inScreen(key('touch-zurueck'));
  Finder tonKnopf() => inScreen(key('touch-ton'));
  Finder fackelPille() => inScreen(key('schatz-fackeln'));
  Finder zauberspruch() => inScreen(key('schatz-zauberspruch'));
  Finder hinweis() => inScreen(key('schatz-hinweis'));
  Finder lobBand() => inScreen(key('schatz-lob'));
  Finder antwort(int i) => inScreen(key('schatz-antwort-$i'));
  Finder touchAntwort(int i) => inScreen(key('touch-antwort-$i'));
  Finder rundenEnde() => inScreen(key('schatz-rundenende'));
  Finder knopfNochmal() => inScreen(key('schatz-nochmal'));
  Finder knopfFertig() => inScreen(key('schatz-fertig'));
  Finder spielText(String text) => inScreen(find.text(text));

  /// Asset-Pfad eines Bild-Widgets (Image.asset ggf. mit ResizeImage).
  String? assetVon(Image image) {
    final provider = image.image;
    if (provider is AssetImage) return provider.assetName;
    if (provider is ResizeImage && provider.imageProvider is AssetImage) {
      return (provider.imageProvider as AssetImage).assetName;
    }
    return null;
  }

  Finder bild(String asset) =>
      find.byWidgetPredicate((w) => w is Image && assetVon(w) == asset);

  Finder bilderIn(Finder von, String asset) =>
      find.descendant(of: von, matching: bild(asset));

  Finder karte() => find.byType(SchatzKarte);

  /// Ebenen der Truhe [i] auf der Karte (Issue #11): Die Keys `SchatzKeys.truhe*`
  /// sitzen auf dem äußersten Widget je Ebene und sind nur im Baum, wenn die
  /// Ebene sichtbar ist – die Glühen-Silhouette immer (Opacity, bei offener
  /// Truhe mit Deckkraft 0), die geschlossene Grafik (`truhe.png` unter dem
  /// Wackel-`Transform`) nur bei geschlossener Truhe, die vier Ebenen der
  /// offenen Truhe (Strahlen, Deckel, Schatz, Kiste) nur bei offener.
  Finder ebene(Key k) => find.descendant(of: karte(), matching: find.byKey(k));
  Finder geschlossen(int i) => ebene(SchatzKeys.truheGeschlossen(i));
  Finder gluehen(int i) => ebene(SchatzKeys.truheGluehen(i));
  Finder deckel(int i) => ebene(SchatzKeys.truheDeckel(i));
  Finder schatz(int i) => ebene(SchatzKeys.truheSchatz(i));
  Finder koerper(int i) => ebene(SchatzKeys.truheKoerper(i));

  /// Das Bild unter einer Ebene (die Keys sitzen auf `Transform`/`Opacity`):
  /// `tester.getRect` des Bildes enthält Drehung, Skalierung und Versatz der
  /// Ebene – den Rahmen, den der Nutzer sieht.
  Finder bildUnter(Finder ebene) =>
      find.descendant(of: ebene, matching: find.byType(Image));

  /// Rahmen der Truhe [i] (bei geschlossener und offener Truhe im Baum): das
  /// `truhe.png` der Glühen-Silhouette – so breit wie ihr Platz; seine nächste
  /// `Opacity` ist das Glühen, die übernächste die Deckkraft des Platzes.
  Finder rahmenBild(int i) =>
      find.descendant(of: gluehen(i), matching: bild(BilderbuchAssets.truhe));

  /// Bildfläche der Ebenen der offenen Truhe [i] (Deckel, Schatz, Kiste liegen
  /// übereinander; 160 × 168 auf 140 Truhenbreite) – die Bildpunkte der
  /// Grafiken liegen darin proportional (640 × 672).
  Rect ebenenFlaeche(WidgetTester tester, int i) =>
      tester.getRect(bildUnter(koerper(i)));

  /// Die vier Ebenen der offenen Truhe [i] (Strahlen, Deckel, Schatz, Kiste).
  Finder offeneEbenen(int i) => find.descendant(
    of: karte(),
    matching: find.byWidgetPredicate(
      (w) => <Key>{
        SchatzKeys.truheStrahlen(i),
        SchatzKeys.truheDeckel(i),
        SchatzKeys.truheSchatz(i),
        SchatzKeys.truheKoerper(i),
      }.contains(w.key),
    ),
  );

  Finder wizzy() => bilderIn(karte(), BilderbuchAssets.wizzy);

  /// Die dem Bild nächste `Opacity` (Deckkraft, mit der es sichtbar ist).
  double deckkraftVon(WidgetTester tester, Finder einBild) => tester
      .widget<Opacity>(
        find.ancestor(of: einBild, matching: find.byType(Opacity)).first,
      )
      .opacity;

  /// Die übernächste `Opacity` über dem Bild: beim Truhen-Bild die Deckkraft
  /// des ganzen Platzes (nächste Truhe 85 %, weiter entfernte 0), beim
  /// offenen Bild die der geöffneten Truhe.
  double platzDeckkraft(WidgetTester tester, Finder einBild) => tester
      .widget<Opacity>(
        find.ancestor(of: einBild, matching: find.byType(Opacity)).at(1),
      )
      .opacity;

  /// Ob über dem Bild ein `ColorFiltered` liegt (Glühen-Silhouette der Truhe,
  /// Orange-Wobble eines Kristalls).
  bool farbFilter(WidgetTester tester, Finder einBild) => find
      .ancestor(of: einBild, matching: find.byType(ColorFiltered))
      .evaluate()
      .isNotEmpty;

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Lässt die Grafiken dekodieren (Image.asset dekodiert asynchron – in
  /// Tests nur über runAsync + precacheImage), damit Karte, Truhen, Wizzy,
  /// Flammen und Kristalle im Golden/Bildschirmfoto sichtbar sind.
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
  /// Home-Screen antippen, bis der erste Zauberspruch steht.
  Future<void> oeffneSchatzsuche(WidgetTester tester) async {
    final einstieg = find.byKey(homeSchatzsuche).hitTestable();
    expect(
      einstieg,
      findsOneWidget,
      reason:
          'Zum Schatzsuchen muss der Home-Screen mit der Karte „Schatzsuche“ '
          'sichtbar sein.',
    );
    await tester.tap(einstieg);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      screen().hitTestable(),
      findsOneWidget,
      reason: 'Die Karte „Schatzsuche“ muss die Schatzsuche öffnen.',
    );
    expect(
      zauberspruch(),
      findsOneWidget,
      reason: 'Die erste Aufgabe steht als Zauberspruch auf dem Band.',
    );
    // Die Welt füllt die Zahl der Truhen erst nach dem Laden (onLoad): bis
    // je Truhe Glühen-Silhouette und geschlossene Grafik im Baum stehen
    // (`truhe.png` zweimal je Truhe, solange sie zu ist – Issue #11).
    final truhen = find.descendant(
      of: karte(),
      matching: bild(BilderbuchAssets.truhe),
    );
    for (var i = 0; i < 30 && geschlossen(truhenDerRunde - 1).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      truhen,
      findsNWidgets(2 * truhenDerRunde),
      reason: 'Die Truhen der Runde stehen auf der Karte',
    );
    for (var i = 0; i < truhenDerRunde; i++) {
      expect(geschlossen(i), findsOneWidget, reason: 'Truhe $i ist zu');
      expect(offeneEbenen(i), findsNothing, reason: 'Truhe $i: kein Deckel, kein Schatz');
    }
    await ladeBilder(tester);
  }

  /// Die laufende Runde hinter dem GameWidget der Schatzsuche (nur zum
  /// Lenken: welche Kristalle falsch und richtig sind).
  SchatzRunde rundeVon(WidgetTester tester) =>
      (tester
                  .widget<GameWidget>(
                    find.descendant(
                      of: screen(),
                      matching: find.byWidgetPredicate((w) => w is GameWidget),
                    ),
                  )
                  .game!
              as SchatzWelt)
          .runde;

  /// Der sichtbare Text des Zauberspruch-Bands.
  String zauberspruchVon(WidgetTester tester) => tester
      .widget<Text>(
        find.descendant(of: zauberspruch(), matching: find.byType(Text)),
      )
      .data!;

  /// Lobt die Aufgabe wie ein Kind: Bandtext lesen und ausrechnen; steht
  /// kein ±-Zauberspruch auf dem Band, die Antwort der Runde (nur Lenken).
  int rechneAufgabe(WidgetTester tester) {
    final text = zauberspruchVon(tester);
    final match = rechenMuster.firstMatch(text);
    if (match == null) return rundeVon(tester).aufgabe!.antwort;
    final a = int.parse(match.group(1)!);
    final b = int.parse(match.group(3)!);
    return match.group(2) == '+' ? a + b : a - b;
  }

  /// Index des Kristalls mit der Zahl [zahl] (oder −1).
  int kristallMit(WidgetTester tester, int zahl) {
    final optionen = rundeVon(tester).aufgabe!.optionen;
    for (var i = 0; i < optionen.length; i++) {
      if (optionen[i] == zahl) return i;
    }
    return -1;
  }

  /// Tippt den Kristall [index] an und lässt [zeit] verstreichen – plus einen
  /// weiteren Frame, damit Reaktionen, die im Bild der Antwort erst starten
  /// (Wobble-Animation des Kristalls), sichtbar werden.
  Future<void> tippeKristall(
    WidgetTester tester,
    int index, {
    Duration zeit = const Duration(milliseconds: 150),
  }) async {
    expect(
      touchAntwort(index).hitTestable(),
      findsOneWidget,
      reason: 'Antwort-Kristall $index muss sichtbar sein.',
    );
    await tester.tap(touchAntwort(index));
    await tester.pump(zeit);
    await tester.pump(const Duration(milliseconds: 50));
  }

  /// Spielt eine Station wie ein Kind: Aufgabe ausrechnen, den richtigen
  /// Kristall antippen, den Lauf zur nächsten Truhe verstreichen lassen.
  /// Lässt den Lauf zur nächsten Truhe (5 s) in Schritten „erleben“ (wie
  /// echte Frames): Ein einzelner 6-s-Sprung lässt den Tipp-Effekt des
  /// Kristalls (Ink-Effekt) in der Test-Uhr stehen bleiben – nur ein
  /// Test-Artefakt, kein App-Zustand.
  Future<void> laufeZurNaechstenTruhe(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(
        Duration(milliseconds: laufZurNaechstenTruhe.inMilliseconds ~/ 12),
      );
    }
  }

  Future<void> loeseStation(WidgetTester tester) async {
    final antwort = rechneAufgabe(tester);
    final index = kristallMit(tester, antwort);
    expect(
      index,
      greaterThanOrEqualTo(0),
      reason: 'Das Ergebnis $antwort muss auf einem Kristall stehen.',
    );
    await tippeKristall(tester, index);
    await laufeZurNaechstenTruhe(tester);
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> bildschirmfoto(WidgetTester tester, String name) async {
    Directory('build/abnahme-bilder').createSync(recursive: true);
    final vorher = autoUpdateGoldenFiles;
    autoUpdateGoldenFiles = true;
    try {
      await expectLater(
        find.byType(LernolinoApp),
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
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
    return (
      (argb >> 16) & 0xFF,
      (argb >> 8) & 0xFF,
      argb & 0xFF,
      (argb >> 24) & 0xFF,
    );
  }

  int farbAbstand(Color a, Color b) {
    final (r, g, b_, _) = kanaele(a);
    final (r2, g2, b2, _) = kanaele(b);
    return math.max(math.max((r - r2).abs(), (g - g2).abs()), (b_ - b2).abs());
  }

  bool istFarbe(Color c, Color ziel, {int toleranz = 10}) {
    final (_, _, _, a) = kanaele(c);
    return a == 255 && farbAbstand(c, ziel) <= toleranz;
  }

  Future<void> erwarteFarbe(
    WidgetTester tester,
    Offset punkt,
    Color ziel, {
    required String was,
    int toleranz = 10,
  }) async {
    final c = await farbeAmPunkt(tester, punkt);
    expect(
      istFarbe(c, ziel, toleranz: toleranz),
      isTrue,
      reason: '$was bei $punkt zeigt $c, erwartet $ziel (Entwurf 05).',
    );
  }

  /// Punkt in [rechteck] am relativen Platz (0..1, 0..1).
  Offset relativ(Rect rechteck, double fx, double fy) => Offset(
    rechteck.left + rechteck.width * fx,
    rechteck.top + rechteck.height * fy,
  );

  /// Der gemalte Bereich eines Bildes mit `BoxFit.contain` und dem
  /// Bildverhältnis [seitenVerhaeltnis] (Breite / Höhe) in [box].
  Rect enthaltRect(Rect box, double seitenVerhaeltnis) {
    final breite = box.height * seitenVerhaeltnis;
    if (breite <= box.width) {
      return Rect.fromLTWH(
        box.center.dx - breite / 2,
        box.top,
        breite,
        box.height,
      );
    }
    final hoehe = box.width / seitenVerhaeltnis;
    return Rect.fromLTWH(box.left, box.center.dy - hoehe / 2, box.width, hoehe);
  }

  TextStyle stilVon(WidgetTester tester, Finder text) {
    // Texte, über denen ein anderes Widget liegt (das gefärbte Rechenzeichen
    // über dem Zauberspruch), sind nicht hit-testbar – dann ohne Filter.
    final sichtbar = text.hitTestable();
    return tester
        .widget<Text>(sichtbar.evaluate().isNotEmpty ? sichtbar : text)
        .style!;
  }

  void pruefeSchrift(
    WidgetTester tester,
    Finder text, {
    required String was,
    required String familie,
    required FontWeight gewicht,
    required double groesse, // Entwurfsgröße (800×1280)
    required double skala,
    required Color farbe,
  }) {
    final stil = stilVon(tester, text);
    expect(
      stil.fontFamily,
      familie,
      reason: '$was steht in $familie (Konvention Schriften)',
    );
    expect(
      stil.fontWeight,
      gewicht,
      reason: '$was hat Schriftgewicht $gewicht (Entwurf 05)',
    );
    expect(
      stil.fontSize,
      closeTo(groesse * skala, 0.6),
      reason: '$was hat Schriftgröße $groesse dp im Entwurf (skaliert)',
    );
    expect(
      stil.color,
      farbe,
      reason: '$was hat die Textfarbe $farbe (Entwurf 05)',
    );
  }

  /// Prüft den sichtbaren Schatzsuche-Screen gegen den Entwurf 05_schatzsuche
  /// – mit [offen] geöffneten Truhen (0 = frisch, 4 = Entwurfs-Stand): Aufbau
  /// von oben nach unten (Kopfleiste mit Zurück-Knopf, Fackel-Pille und
  /// Lautsprecher; Karte mit Truhen und Wizzy; Badge, Spruch-Band,
  /// Antwort-Kristalle), Texte, Schriften, Grafiken aus assets/ui/ auf ihren
  /// Entwurfs-Plätzen, sichtbare Farben – nichts überlappt, alles
  /// vollständig auf dem Bildschirm, kein Überlauf.
  Future<void> pruefeSchatzsucheBildschirm(
    WidgetTester tester, {
    required Size groesse,
    required int offen,
  }) async {
    final mass = '${groesse.width.toInt()}×${groesse.height.toInt()} dp';
    expect(
      tester.takeException(),
      isNull,
      reason: 'Bei $mass darf nichts überlaufen (RenderFlex-Overflow o. ä.).',
    );
    final skala = BilderbuchSkala.fuer(groesse);
    final runde = rundeVon(tester);
    expect(runde.station, offen, reason: 'Station der Runde');
    expect(runde.geoeffneteTruhen, offen, reason: 'Geöffnete Truhen');
    expect(runde.phase, SchatzRundenPhase.frage, reason: 'Frage-Zustand');
    final breite = groesse.width;
    final hoehe = groesse.height;
    // Touch-Ziel: nie unter 72 dp, auch wenn der Rest skaliert.
    final rund = BilderbuchSkala.touchMit(skala, BilderbuchMasse.rund);

    // Der Screen liegt über dem Home (Route), der Home ist verdeckt.
    expect(
      screen().hitTestable(),
      findsOneWidget,
      reason: 'Die Schatzsuche (05_schatzsuche) muss sichtbar sein.',
    );
    expect(
      find.byType(HomeScreen),
      findsNothing,
      reason: 'Der Home-Screen liegt hinter der Schatzsuche.',
    );
    expect(find.byKey(homeSchatzsuche).hitTestable(), findsNothing);

    // Hintergrund: Karte `bg_karte` (Insel im Meer) – oben links Meerblau.
    expect(
      bilderIn(screen(), BilderbuchAssets.bgKarte),
      findsOneWidget,
      reason: 'Hintergrund bg_karte (Entwurf 05)',
    );
    final meer = await farbeAmPunkt(tester, const Offset(10, 150));
    final (mr, mg, mb, ma) = kanaele(meer);
    expect(
      ma,
      255,
      reason: 'Die Karte ist sichtbar (kein transparenter Hintergrund)',
    );
    expect(
      mb,
      greaterThan(mr + 60),
      reason:
          'Oben links zeigt die Karte Meer (blau), nicht Sand oder Weiß: $meer',
    );

    // Kopfleiste: runder weißer Zurück-Knopf links (28/28), Fackel-Pille
    // daneben, Lautsprecher rechts (28 vom Rand); kein Titel, keine Zähler.
    final kopf = inScreen(find.byType(Kopfleiste));
    expect(kopf, findsOneWidget, reason: 'Kopfleiste der Schatzsuche');
    expect(
      find.descendant(of: kopf, matching: find.byType(Text)),
      findsNothing,
      reason:
          '05_schatzsuche hat keinen Titel und keine Zähler in der Kopfleiste',
    );
    expect(
      find.descendant(of: kopf, matching: find.byType(ZaehlerPille)),
      findsNothing,
      reason: '05_schatzsuche zeigt weder Stern- noch Münz-Pille',
    );
    expect(find.text('Zahlen-Schatzsuche'), findsNothing);
    expect(
      zurueckKnopf().hitTestable(),
      findsOneWidget,
      reason: 'Zurück-Knopf der Kopfleiste',
    );
    final zurueckRect = tester.getRect(zurueckKnopf());
    expect(zurueckRect.left, closeTo(BilderbuchMasse.kopfPadding * skala, 1));
    expect(zurueckRect.top, closeTo(BilderbuchMasse.kopfPadding * skala, 1));
    expect(
      zurueckRect.size.width,
      closeTo(rund, 1),
      reason: 'Zurück-Knopf 72 dp breit',
    );
    expect(
      zurueckRect.size.height,
      closeTo(rund, 1),
      reason: 'Zurück-Knopf 72 dp hoch',
    );
    expect(
      find.descendant(
        of: zurueckKnopf(),
        matching: find.byIcon(Icons.chevron_left),
      ),
      findsOneWidget,
      reason: 'Chevron links als Zurück-Symbol (Entwurf ICO_BACK)',
    );
    expect(
      tester
          .widget<Icon>(
            find.descendant(
              of: zurueckKnopf(),
              matching: find.byIcon(Icons.chevron_left),
            ),
          )
          .color,
      BilderbuchFarben.lilaDunkel,
      reason: 'Symbol in Lila-Dunkel (Entwurf #5B3FE0)',
    );
    await erwarteFarbe(
      tester,
      Offset(zurueckRect.left + 10, zurueckRect.center.dy),
      BilderbuchFarben.karte,
      was: 'Zurück-Knopf (weißer Kreis)',
    );
    expect(
      tonKnopf().hitTestable(),
      findsOneWidget,
      reason: 'Lautsprecher-Knopf der Kopfleiste',
    );
    final tonRect = tester.getRect(tonKnopf());
    expect(tonRect.size.width, closeTo(rund, 1));
    expect(tonRect.size.height, closeTo(rund, 1));
    expect(
      tonRect.right,
      closeTo(breite - BilderbuchMasse.kopfPadding * skala, 1),
      reason: 'Lautsprecher 28 dp vom rechten Rand',
    );
    expect(tonRect.top, closeTo(BilderbuchMasse.kopfPadding * skala, 1));
    expect(
      find.descendant(of: tonKnopf(), matching: find.byIcon(Icons.volume_up)),
      findsOneWidget,
      reason: 'Lautsprecher-Symbol',
    );
    await erwarteFarbe(
      tester,
      Offset(tonRect.right - 10, tonRect.center.dy),
      BilderbuchFarben.karte,
      was: 'Lautsprecher-Knopf (weißer Kreis)',
    );

    // Fackel-Pille: 60 hoch, 14 neben dem Zurück-Knopf, senkrecht mittig zur
    // Kopfleiste; eine Flamme je Truhe (34 breit, Abstand 4, Innenabstand
    // 18) – [offen] brennen (Farbe), der Rest grau mit 40 % Deckkraft.
    expect(
      fackelPille().hitTestable(),
      findsOneWidget,
      reason: 'Fackel-Pille in der Kopfleiste (Entwurf 05)',
    );
    final pillenRect = tester.getRect(fackelPille());
    expect(
      pillenRect.height,
      closeTo(BilderbuchMasse.zaehlerHoehe * skala, 0.5),
      reason: 'Pille 60 dp hoch',
    );
    expect(
      pillenRect.left,
      closeTo(
        BilderbuchMasse.kopfPadding * skala +
            rund +
            BilderbuchMasse.kopfGap * skala,
        1,
      ),
      reason: 'Pille 14 dp neben dem Zurück-Knopf',
    );
    expect(
      pillenRect.center.dy,
      closeTo(BilderbuchMasse.kopfPadding * skala + rund / 2, 1),
      reason: 'Pille mittig zur Kopfleiste',
    );
    await erwarteFarbe(
      tester,
      Offset(pillenRect.left + 9 * skala, pillenRect.center.dy),
      BilderbuchFarben.karte,
      was: 'Fackel-Pille (weiß)',
    );
    final flammen = find.descendant(
      of: fackelPille(),
      matching: bild(BilderbuchAssets.flamme),
    );
    expect(
      flammen,
      findsNWidgets(truhenDerRunde),
      reason: 'Eine Flamme je Truhe der Runde ($truhenDerRunde)',
    );
    final flammeRect = tester.getRect(flammen.first);
    expect(
      flammeRect.width,
      closeTo(BilderbuchMasse.fackelBreite * skala, 0.5),
      reason: 'Flamme 34 dp breit',
    );
    expect(
      flammeRect.left,
      closeTo(pillenRect.left + 18 * skala, 1),
      reason: 'Erste Flamme 18 dp im Inneren der Pille',
    );
    final zweite = tester.getRect(flammen.at(1));
    expect(
      zweite.left - flammeRect.right,
      closeTo(4 * skala, 1),
      reason: 'Abstand 4 zwischen den Flammen',
    );
    final grau = find.descendant(
      of: fackelPille(),
      matching: find.byType(ColorFiltered),
    );
    expect(
      grau,
      findsNWidgets(truhenDerRunde - offen),
      reason: '$offen Flammen brennen, ${truhenDerRunde - offen} sind grau',
    );
    for (var i = 0; i < truhenDerRunde; i++) {
      final c = await farbeAmPunkt(
        tester,
        relativ(tester.getRect(flammen.at(i)), 0.25, 0.5),
      );
      final (r, g, b, _) = kanaele(c);
      if (i < offen) {
        expect(
          r - b,
          greaterThan(80),
          reason: 'Flamme ${i + 1} brennt (Orange): $c',
        );
      } else {
        expect(
          (r - b).abs(),
          lessThan(30),
          reason: 'Flamme ${i + 1} ist verloschen (grau): $c',
        );
        expect(
          r,
          greaterThan(170),
          reason: 'Verloschene Flamme ist blass (40 % Deckkraft auf Weiß): $c',
        );
        expect(g, closeTo(r, 12), reason: 'Verloschene Flamme ist grau: $c');
      }
    }
    expect(
      find.bySemanticsLabel('Truhe ${offen + 1} von $truhenDerRunde'),
      findsOneWidget,
      reason: 'Fackel-Pille meldet den Truhen-Fortschritt',
    );

    // Karte: Truhen auf den Entwurfs-Plätzen – aktuelle (zu, glüht) 180 breit
    // mit Mitte (310, 525), nächste 150 breit mit Mitte (365, 720) und
    // 85 % Deckkraft; mit [offen] ≥ 1 die offene Truhe oben 200 breit mit
    // Mitte (400, 300); Wizzy (120 breit) rechts der aktuellen Truhe, Oberkante
    // 30 unter ihrer Oberkante.
    expect(karte(), findsOneWidget, reason: 'Schatzkarte mit den Truhen');
    final truhenZahl = runde.truhenZahl;
    // Issue #11 („truhe_offen.png bleibt für die Startseite“): Die offene
    // Truhe der Karte ist der vier-Ebenen-Stapel (Strahlen, Deckel, Schatz,
    // Kiste); `truhe.png` steht je Truhe als Glühen-Silhouette im Baum und
    // zusätzlich als geschlossene Grafik, solange die Truhe zu ist.
    expect(
      find.descendant(of: karte(), matching: bild(BilderbuchAssets.truhe)),
      findsNWidgets(2 * truhenZahl - offen),
      reason: 'Je Truhe die Glühen-Silhouette, je geschlossener Truhe die geschlossene Grafik',
    );
    expect(
      find.descendant(of: karte(), matching: bild(BilderbuchAssets.truheOffen)),
      findsNothing,
      reason: 'Das Einblendbild truhe_offen.png gehört nur noch zur Startseite',
    );
    for (var i = 0; i < truhenZahl; i++) {
      if (i < offen) {
        expect(geschlossen(i), findsNothing, reason: 'Offene Truhe $i zeigt keine geschlossene Grafik');
        expect(offeneEbenen(i), findsNWidgets(4), reason: 'Offene Truhe $i stapelt Strahlen, Deckel, Schatz und Kiste');
      } else {
        expect(geschlossen(i), findsOneWidget, reason: 'Geschlossene Truhe $i zeigt die geschlossene Grafik');
        expect(offeneEbenen(i), findsNothing, reason: 'Geschlossene Truhe $i: kein Deckel, kein Schatz');
      }
    }
    final station = runde.station;
    final aktuell = tester.getRect(geschlossen(station));
    expect(
      aktuell.center,
      offsetMoreOrLessEquals(
        BilderbuchMasse.truhePlatzAktuell * skala,
        epsilon: 0.5,
      ),
      reason: 'Mitte der aktuellen Truhe (310, 525) × Maßstab',
    );
    expect(
      aktuell.width,
      closeTo(BilderbuchMasse.truheAktuell * skala, 0.5),
      reason: 'Aktuelle Truhe 180 breit (linke Kante 220)',
    );
    expect(aktuell.left, closeTo(220 * skala, 0.5));
    expect(
      aktuell.top,
      closeTo(440 * skala, 0.6),
      reason: 'Aktuelle Truhe beginnt 440 von oben',
    );
    expect(
      deckkraftVon(tester, bildUnter(geschlossen(station))),
      1,
      reason: 'Aktuelle Truhe ist zu (geschlossene Grafik sichtbar)',
    );
    expect(
      farbFilter(tester, rahmenBild(station)),
      isTrue,
      reason:
          'Glühen-Silhouette der aktuellen Truhe liegt unter dem Farbfilter',
    );
    expect(
      deckkraftVon(tester, rahmenBild(station)),
      greaterThan(0.2),
      reason: 'Aktuelle Truhe glüht warm (Entwurf: drop-shadow rgba(255,236,150,.9))',
    );
    expect(
      find.descendant(of: karte(), matching: find.byType(ImageFiltered)),
      findsNWidgets(truhenZahl),
      reason: 'Glühen der Truhen ist weichgezeichnet (blur)',
    );
    final naechste = tester.getRect(geschlossen(station + 1));
    expect(
      naechste.center,
      offsetMoreOrLessEquals(
        BilderbuchMasse.truhePlatzNaechste * skala,
        epsilon: 0.5,
      ),
      reason: 'Mitte der nächsten Truhe (365, 720) × Maßstab',
    );
    expect(
      naechste.width,
      closeTo(BilderbuchMasse.truheEntfernt * skala, 0.5),
      reason: 'Nächste Truhe 150 breit (linke Kante 290)',
    );
    expect(
      naechste.top,
      closeTo(650 * skala, 1),
      reason: 'Nächste Truhe beginnt 650 von oben',
    );
    expect(
      find.descendant(
        of: geschlossen(station + 1),
        matching: bild(BilderbuchAssets.truhe),
      ),
      findsOneWidget,
      reason: 'Nächste Truhe ist zu (geschlossene Grafik, Issue #11)',
    );
    // Die Deckkraft des Platzes (85 %) ist bei der geschlossenen Grafik deren
    // nächste `Opacity` – sie hat seit Issue #11 keine eigene mehr.
    expect(
      deckkraftVon(tester, bildUnter(geschlossen(station + 1))),
      closeTo(BilderbuchMasse.truheEntferntDeckkraft, 1e-9),
      reason: 'Nächste Truhe mit 85 % Deckkraft (Entwurf opacity .85)',
    );
    final aeussereNaechste = platzDeckkraft(tester, rahmenBild(station + 1));
    expect(
      aeussereNaechste,
      closeTo(BilderbuchMasse.truheEntferntDeckkraft, 1e-9),
      reason: 'Nächste Truhe mit 85 % Deckkraft (Entwurf opacity .85)',
    );
    expect(
      deckkraftVon(tester, rahmenBild(station + 1)),
      0,
      reason: 'Nächste Truhe glüht nicht',
    );
    // Truhen weiter weg sind ausgeblendet.
    if (station + 2 < truhenZahl) {
      expect(
        platzDeckkraft(tester, rahmenBild(station + 2)),
        0,
        reason: 'Übernächste Truhe ist nicht sichtbar',
      );
    }
    if (station >= 1) {
      final offenRect = tester.getRect(rahmenBild(station - 1));
      expect(
        offenRect.center,
        offsetMoreOrLessEquals(
          BilderbuchMasse.truhePlatzOben * skala,
          epsilon: 0.5,
        ),
        reason: 'Offene Truhe oben: Mitte (400, 300) × Maßstab',
      );
      expect(
        offenRect.width,
        closeTo(BilderbuchMasse.truheOffen * skala, 0.5),
        reason: 'Offene Truhe 200 breit (linke Kante 300)',
      );
      // Entwurf: top 200 bei Bildverhältnis 483/512 (Mitte 294); die Mitte
      // (400, 300) des Entwurfs-Rahmens liegt um weniger als 6 dp darunter.
      expect(
        offenRect.top,
        inInclusiveRange(200 * skala - 1, 206 * skala),
        reason: 'Offene Truhe beginnt etwa 200 von oben',
      );
      // Die Bildfläche der Ebenen (160 × 168 auf 140 Truhenbreite) ragt über
      // den Rahmen hinaus: 10/140 · 200 zur Seite, 34/140 · 200 nach oben –
      // so steht der Boden der Kiste auf dem Boden der geschlossenen Truhe.
      final ebenen = ebenenFlaeche(tester, station - 1);
      expect(
        ebenen.width,
        closeTo(BilderbuchMasse.truheOffen * SchatzSlots.truheEbeneBreite * skala, 0.5),
        reason: 'Ebenen der offenen Truhe 160/140 · 200 breit',
      );
      expect(
        ebenen.height,
        closeTo(BilderbuchMasse.truheOffen * SchatzSlots.truheEbeneHoehe * skala, 0.5),
        reason: 'Ebenen der offenen Truhe 168/140 · 200 hoch',
      );
      expect(
        ebenen.left,
        closeTo(offenRect.left + BilderbuchMasse.truheOffen * skala * SchatzSlots.truheEbeneLinks, 0.5),
        reason: 'Ebenen ragen 10/140 · 200 links über den Rahmen',
      );
      expect(
        ebenen.top,
        closeTo(offenRect.top + BilderbuchMasse.truheOffen * skala * SchatzSlots.truheEbeneOben, 0.5),
        reason: 'Ebenen ragen 34/140 · 200 über den Rahmen (Deckel)',
      );
      expect(
        deckkraftVon(tester, bildUnter(schatz(station - 1))),
        1,
        reason: 'Geöffnete Truhe: der Schatz (Münzen, Edelsteine) ist voll sichtbar',
      );
      expect(
        tester.widget<Transform>(deckel(station - 1)).transform.entry(1, 1),
        closeTo(1, 1e-9),
        reason: 'Geöffnete Truhe: der Deckel ist voll aufgeklappt',
      );
      expect(
        geschlossen(station - 1),
        findsNothing,
        reason: 'Geöffnete Truhe zeigt nicht mehr die geschlossene Grafik',
      );
      expect(
        deckkraftVon(tester, rahmenBild(station - 1)),
        0,
        reason: 'Geöffnete Truhe glüht nicht mehr',
      );
      // Sichtbar: In der offenen Truhe liegen Münzen (Gold) – die Bildpunkte
      // liegen in der Quelle `truhe_schatz.png` (640 × 672) auf den Münzen
      // (340, 357) und (220, 357); an der Stelle der geschlossenen Truhe
      // (Kistenkörper) zeigt das braune Holz.
      var helleProben = 0;
      for (final (qx, qy) in const <(double, double)>[
        (340 / 640, 357 / 672),
        (220 / 640, 357 / 672),
      ]) {
        final c = await farbeAmPunkt(tester, relativ(ebenen, qx, qy));
        final (r, g, _, _) = kanaele(c);
        if (r > 215 && g > 160) helleProben++;
      }
      expect(
        helleProben,
        greaterThanOrEqualTo(1),
        reason: 'Münzen (Gold) in der offenen Truhe sind sichtbar (hell)',
      );
      final holz = await farbeAmPunkt(tester, relativ(aktuell, 0.4, 0.44));
      final (hr, hg, _, _) = kanaele(holz);
      expect(
        hr,
        lessThan(215),
        reason: 'Geschlossene Truhe zeigt dort das braune Holz: $holz',
      );
      expect(
        hg,
        lessThan(160),
        reason: 'Geschlossene Truhe zeigt dort das braune Holz: $holz',
      );
      if (station >= 2) {
        expect(
          platzDeckkraft(tester, rahmenBild(station - 2)),
          0,
          reason: 'Truhe zwei Stationen zurück ist hinter der Kopfleiste ausgeblendet',
        );
      }
    }
    // Sichtbar: die aktuelle und die nächste Truhe zeigen braunes Holz.
    for (final (was, rechteck) in <(String, Rect)>[
      ('Aktuelle Truhe', aktuell),
      ('Nächste Truhe', naechste),
    ]) {
      final c = await farbeAmPunkt(tester, relativ(rechteck, 0.4, 0.8));
      final (r, g, b, _) = kanaele(c);
      expect(r - b, greaterThan(70), reason: '$was zeigt braunes Holz: $c');
      expect(g, lessThan(r), reason: '$was: Holz ist wärmer als Sand: $c');
    }
    // Wizzy rechts der aktuellen Truhe: linke Kante an ihrer rechten Kante,
    // Oberkante 30 unter ihrer Oberkante, 120 breit; sichtbar lila.
    expect(wizzy(), findsOneWidget, reason: 'Wizzy auf der Karte');
    expect(
      find.descendant(of: karte(), matching: bild(BilderbuchAssets.wizzyJubel)),
      findsNothing,
      reason: 'Auf der Karte steht der normale Wizzy',
    );
    final wizzyRect = tester.getRect(wizzy());
    final wizzyOrt = SchatzSlots.wizzy(0, 0);
    expect(
      wizzyRect,
      rectMoreOrLessEquals(
        Rect.fromLTWH(
          wizzyOrt.obenLinks.dx * skala,
          wizzyOrt.obenLinks.dy * skala,
          wizzyOrt.breite * skala,
          wizzyOrt.hoehe * skala,
        ),
        epsilon: 0.5,
      ),
      reason: 'Wizzy 120 breit bei (400, 470) × Maßstab',
    );
    expect(
      wizzyRect.left,
      closeTo(aktuell.right, 0.5),
      reason: 'Wizzy beginnt an der rechten Kante der aktuellen Truhe',
    );
    expect(
      wizzyRect.top,
      closeTo(aktuell.top + 30 * skala, 0.5),
      reason: 'Wizzy 30 unter der Oberkante der Truhe',
    );
    final lil = await farbeAmPunkt(tester, relativ(wizzyRect, 0.3, 0.6));
    final (lr, lg, lb, _) = kanaele(lil);
    expect(
      lb,
      greaterThan(lg + 40),
      reason: 'Wizzy ist sichtbar (lila Gefieder): $lil',
    );
    expect(lb, greaterThan(170), reason: 'Wizzy: Blau-Anteil des Lilas: $lil');

    // Kristalle: 34 unter dem Band, Außenabstand 40, Abstand 18, 46 über dem
    // unteren Rand; 150 hoch (bzw. 3–4 Kristalle der Aufgabe).
    final optionen = runde.aufgabe!.optionen;
    expect(
      optionen.length,
      inInclusiveRange(3, 4),
      reason: '3–4 Antwort-Kristalle',
    );
    final kristallHoehe = BilderbuchSkala.touchMit(
      skala,
      BilderbuchMasse.antwortHoehe,
    );
    final aussen = BilderbuchMasse.spruchAussen * skala;
    Rect? vorherige;
    for (var i = 0; i < optionen.length; i++) {
      expect(antwort(i), findsOneWidget, reason: 'Antwort-Kristall $i');
      expect(
        touchAntwort(i).hitTestable(),
        findsOneWidget,
        reason: 'Touch-Ziel des Kristalls $i',
      );
      final rechteck = tester.getRect(touchAntwort(i));
      expect(
        rechteck.height,
        closeTo(kristallHoehe, 0.5),
        reason: 'Kristall $i ist 150 dp hoch',
      );
      expect(
        rechteck.bottom,
        closeTo(hoehe - BilderbuchMasse.schatzUnten * skala, 0.5),
        reason: 'Kristalle enden 46 über dem unteren Rand',
      );
      if (i == 0) {
        expect(
          rechteck.left,
          closeTo(aussen + BilderbuchMasse.antwortGap / 2 * skala, 0.5),
          reason: 'Erster Kristall 40 + 9 vom linken Rand',
        );
      } else {
        final vorgaenger = vorherige!;
        expect(
          rechteck.left - vorgaenger.right,
          closeTo(BilderbuchMasse.antwortGap * skala, 0.5),
          reason: 'Abstand 18 zwischen Kristall ${i - 1} und $i',
        );
        expect(
          rechteck.top,
          closeTo(vorgaenger.top, 0.5),
          reason: 'Kristalle in einer Reihe',
        );
      }
      if (i == optionen.length - 1) {
        expect(
          rechteck.right,
          closeTo(
            breite - aussen - BilderbuchMasse.antwortGap / 2 * skala,
            0.5,
          ),
          reason: 'Letzter Kristall 40 + 9 vom rechten Rand',
        );
      }
      vorherige = rechteck;
    }
    if (optionen.length < 4) {
      expect(antwort(optionen.length), findsNothing);
    }
    // Spruch-Band: 34 über den Kristallen, Außenabstand 40, 132 hoch, Radius
    // 36, Verlauf Weiß → F6F3FF, Unterrand 7 #D2C8FA.
    expect(
      inScreen(find.byType(SpruchBand)),
      findsOneWidget,
      reason: 'Spruch-Band mit dem Zauberspruch',
    );
    final band = tester.getRect(
      find
          .descendant(
            of: inScreen(find.byType(SpruchBand)),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect(band.left, closeTo(aussen, 0.5), reason: 'Band 40 vom linken Rand');
    expect(
      band.right,
      closeTo(breite - aussen, 0.5),
      reason: 'Band 40 vom rechten Rand',
    );
    expect(
      band.height,
      closeTo(BilderbuchMasse.spruchHoehe * skala, 0.5),
      reason: 'Band 132 hoch',
    );
    expect(
      band.bottom,
      closeTo(
        tester.getRect(touchAntwort(0)).top -
            BilderbuchMasse.schatzBandAbstand * skala,
        0.5,
      ),
      reason: 'Band 34 über den Kristallen',
    );
    final bandDeko =
        tester
                .widget<DecoratedBox>(
                  find
                      .descendant(
                        of: inScreen(find.byType(SpruchBand)),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration;
    expect(
      bandDeko.gradient,
      const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [BilderbuchFarben.spruchVon, BilderbuchFarben.spruchBis],
      ),
      reason: 'Verlauf Weiß → F6F3FF',
    );
    expect(
      bandDeko.borderRadius,
      BorderRadius.circular(BilderbuchRadien.spruch * skala),
      reason: 'Radius 36',
    );
    expect(bandDeko.boxShadow?.first.color, BilderbuchFarben.spruchRand);
    // Unterrand 7 dp (Token; die Schatten-Liste ist ein gemeinsamer const-
    // Wert und skaliert nicht – bei 600×960 1,75 dp mehr als im Entwurf).
    expect(bandDeko.boxShadow?.first.offset, const Offset(0, 7));
    await erwarteFarbe(
      tester,
      Offset(band.left + 20 * skala, band.top + 6 * skala),
      BilderbuchFarben.spruchVon,
      was: 'Band oben (Weiß)',
    );
    await erwarteFarbe(
      tester,
      Offset(band.left + 20 * skala, band.bottom - 6 * skala),
      BilderbuchFarben.spruchBis,
      was: 'Band unten (F6F3FF)',
    );
    // Unterrand D2C8FA: Flutter malt den weichen Schatten (Tinte 20 %, blur
    // 34) über den harten Unterrand (CSS umgekehrt) – der Streifen erscheint
    // dadurch etwas dunkler getönt; Toleranz 40 (die Karten-Farbe läge 100
    // Kanäle entfernt, der Sand dahinter noch weiter).
    await erwarteFarbe(
      tester,
      Offset(band.center.dx, band.bottom + 3.5),
      BilderbuchFarben.spruchRand,
      was: 'Unterrand des Bands (D2C8FA)',
      toleranz: 40,
    );
    // Zauberspruch: genau ein Text unter dem Key, Fredoka 700/76 Tinte; das
    // Rechenzeichen in Lila darüber, „=“ in Tinte, dann 22 Lücke, die Lücke
    // 108 × 96 mit 5 gestrichelt Lila (Radius 24) und „?“ Fredoka 700/60 Lila;
    // alles mittig im Band, die Lücke 28 vom rechten Band-Rand.
    final text = zauberspruchVon(tester);
    expect(
      find.descendant(of: zauberspruch(), matching: find.byType(Text)),
      findsOneWidget,
      reason: 'Genau ein Text unter dem Zauberspruch-Key',
    );
    expect(spielText(text), findsOneWidget);
    final textFinder = find.descendant(
      of: zauberspruch(),
      matching: find.byType(Text),
    );
    pruefeSchrift(
      tester,
      textFinder,
      was: 'Zauberspruch „$text“',
      familie: 'Fredoka',
      gewicht: FontWeight.w700,
      groesse: 76,
      skala: skala,
      farbe: BilderbuchFarben.ink,
    );
    final textRect = tester.getRect(textFinder);
    expect(
      (textRect.center.dy - band.center.dy).abs(),
      lessThanOrEqualTo(1.5),
      reason: 'Zauberspruch mittig im Band',
    );
    final zeichen = rechenMuster.firstMatch(text)?.group(2);
    if (zeichen != null) {
      expect(
        spielText(zeichen),
        findsOneWidget,
        reason: 'Rechenzeichen $zeichen liegt gefärbt über dem Text',
      );
      final zeichenStil = stilVon(tester, spielText(zeichen));
      expect(
        zeichenStil.color,
        BilderbuchFarben.lila,
        reason: 'Rechenzeichen in Lila (Entwurf: color var(--lila))',
      );
      expect(zeichenStil.fontFamily, 'Fredoka');
      final zeichenRect = tester.getRect(spielText(zeichen));
      expect(
        zeichenRect.top,
        closeTo(textRect.top, 1),
        reason: 'Rechenzeichen deckungsgleich über dem Text',
      );
      expect(zeichenRect.left, greaterThan(textRect.left));
      expect(zeichenRect.right, lessThan(textRect.right));
    }
    expect(
      spielText(' ='),
      findsOneWidget,
      reason: 'Gleichheitszeichen vor der Lücke',
    );
    expect(stilVon(tester, spielText(' =')).color, BilderbuchFarben.ink);
    final gleichRect = tester.getRect(spielText(' ='));
    expect(
      gleichRect.left,
      greaterThanOrEqualTo(textRect.right - 1),
      reason: '„=“ folgt auf den Zauberspruch',
    );
    final frageText = spielText('?');
    expect(frageText, findsOneWidget, reason: 'Fragezeichen in der Lücke');
    pruefeSchrift(
      tester,
      frageText,
      was: '„?“',
      familie: 'Fredoka',
      gewicht: FontWeight.w700,
      groesse: 60,
      skala: skala,
      farbe: BilderbuchFarben.lila,
    );
    final frageRect = tester.getRect(
      find.ancestor(of: frageText, matching: find.byType(SizedBox)).first,
    );
    expect(
      frageRect.width,
      closeTo(BilderbuchMasse.frageBreite * skala, 0.5),
      reason: 'Lücke 108 breit',
    );
    expect(
      frageRect.height,
      closeTo(BilderbuchMasse.frageHoehe * skala, 0.5),
      reason: 'Lücke 96 hoch',
    );
    expect(
      (frageRect.center.dy - band.center.dy).abs(),
      lessThanOrEqualTo(1),
      reason: 'Lücke mittig im Band',
    );
    expect(
      frageRect.left - gleichRect.right,
      closeTo(BilderbuchMasse.spruchGap * skala, 1.5),
      reason: '22 Lücke zwischen „=“ und der Kiste',
    );
    // Entwurf `.spruch { justify-content: center }`: Zauberspruch, „=“ und
    // Lücke stehen als Gruppe mittig im Band (gleicher Freiraum links und
    // rechts, innerhalb des Innenabstands 28).
    final innen = BilderbuchMasse.spruchInnen * skala;
    final freiLinks = textRect.left - (band.left + innen);
    final freiRechts = (band.right - innen) - frageRect.right;
    expect(
      (freiLinks - freiRechts).abs(),
      lessThanOrEqualTo(1.5),
      reason:
          'Zauberspruch-Gruppe mittig im Band (links $freiLinks, rechts $freiRechts)',
    );
    expect(
      freiLinks,
      greaterThanOrEqualTo(0),
      reason: 'Alles innerhalb des Innenabstands',
    );
    // Sichtbar: am linken Rand der Lücke trifft mindestens eine Probe das
    // gestrichelte Lila.
    var lilaTreffer = 0;
    for (
      var y = frageRect.top + 24 * skala;
      y < frageRect.bottom - 24 * skala;
      y += 3 * skala
    ) {
      // Proben quer durch den Strich (Entwurf: 5 dp breit am Rand der Lücke).
      for (final dx in const <double>[2.5, 5.0]) {
        final c = await farbeAmPunkt(
          tester,
          Offset(frageRect.left + dx * skala, y),
        );
        if (farbAbstand(c, BilderbuchFarben.lila) <= 60) lilaTreffer++;
      }
    }
    expect(
      lilaTreffer,
      greaterThanOrEqualTo(3),
      reason: 'Gestrichelter Lila-Rahmen der Lücke ist sichtbar',
    );
    // Alles im Band: Text und Lücke innerhalb, nichts überlappt.
    expect(textRect.left, greaterThanOrEqualTo(band.left));
    expect(frageRect.right, lessThanOrEqualTo(band.right));

    // Antwort-Kristalle: Grafik aus assets/ui/ in der Reihenfolge Lila, Mint,
    // Gelb, Pink (contain), Zahl Fredoka 700/52 Weiß mit Schatten 0 3px
    // rgba(0,0,0,.22), 6 nach unten versetzt, mittig.
    final assets = <String>[
      BilderbuchAssets.kristallLila,
      BilderbuchAssets.kristallMint,
      BilderbuchAssets.kristallGelb,
      BilderbuchAssets.kristallPink,
    ];
    for (var i = 0; i < optionen.length; i++) {
      final rechteck = tester.getRect(touchAntwort(i));
      final kristall = tester.widget<AntwortKristall>(
        find.descendant(of: antwort(i), matching: find.byType(AntwortKristall)),
      );
      expect(
        kristall.zahl,
        optionen[i],
        reason: 'Kristall $i trägt die Option ${optionen[i]}',
      );
      expect(
        kristall.farbe,
        KristallFarbe.values[i],
        reason: 'Farbvariante ${KristallFarbe.values[i].name}',
      );
      expect(AntwortKristall.assetFuer(kristall.farbe), assets[i]);
      final grafik = find.descendant(
        of: touchAntwort(i),
        matching: bild(assets[i]),
      );
      expect(grafik, findsOneWidget, reason: 'Kristall $i zeigt ${assets[i]}');
      expect(
        tester.widget<Image>(grafik).fit,
        BoxFit.contain,
        reason: 'Kristall-Grafik nie verzerren (Konvention)',
      );
      final zahl = find.descendant(
        of: touchAntwort(i),
        matching: find.text('${optionen[i]}'),
      );
      expect(
        zahl,
        findsOneWidget,
        reason: 'Zahl ${optionen[i]} auf Kristall $i',
      );
      pruefeSchrift(
        tester,
        zahl,
        was: 'Zahl ${optionen[i]}',
        familie: 'Fredoka',
        gewicht: FontWeight.w700,
        groesse: 52,
        skala: skala,
        farbe: BilderbuchFarben.karte,
      );
      final zahlStil = stilVon(tester, zahl);
      expect(
        zahlStil.shadows?.single.offset,
        const Offset(0, 3),
        reason: 'Schatten der Zahl 0 3px (Entwurf)',
      );
      expect(
        zahlStil.shadows?.single.color,
        const Color(0x38000000),
        reason: 'Schatten der Zahl rgba(0,0,0,.22) (Entwurf)',
      );
      final zahlRect = tester.getRect(zahl);
      expect(
        (zahlRect.center.dx - rechteck.center.dx).abs(),
        lessThanOrEqualTo(1),
        reason: 'Zahl mittig auf Kristall $i',
      );
      expect(
        zahlRect.center.dy,
        closeTo(
          rechteck.center.dy + BilderbuchMasse.antwortZahlVersatz / 2 * skala,
          1.5,
        ),
        reason: 'Zahl 6 nach unten versetzt (Entwurf margin-top 6)',
      );
      // Sichtbar: die Kristall-Fläche (linkes Facettenfeld) trägt Farbe
      // (gesättigt), die Ecke des gemalten Bildes zeigt den Hintergrund –
      // das Pentagit hat dort keine Fläche.
      final gemalt = enthaltRect(rechteck, 512 / 470);
      final flaeche = await farbeAmPunkt(tester, relativ(gemalt, 0.25, 0.6));
      final (fr, fg, fb, _) = kanaele(flaeche);
      expect(
        math.max(fr, math.max(fg, fb)) - math.min(fr, math.min(fg, fb)),
        greaterThan(50),
        reason: 'Kristall $i zeigt farbiges Gestein: $flaeche',
      );
      final ecke = await farbeAmPunkt(tester, relativ(gemalt, 0.04, 0.04));
      expect(
        farbAbstand(ecke, flaeche),
        greaterThan(40),
        reason:
            'Kristall $i ist ein Fünfeck, seine Ecke zeigt die Karte: $ecke gegenüber $flaeche',
      );
    }

    // Badge „Zauberspruch“ (Lila, weißer Text, Unterrand 5 Lila-Dunkel), 52
    // hoch, mittig, 8 über dem Band; Fredoka 600/26.
    expect(
      spielText(SchatzTexte.zauberspruch).hitTestable(),
      findsOneWidget,
      reason: 'Badge „Zauberspruch“ über dem Band',
    );
    expect(hinweis(), findsNothing, reason: 'Kein Hinweis ohne Fehlversuch');
    final badgeWidget = find.descendant(
      of: screen(),
      matching: find.byType(BilderbuchBadge),
    );
    expect(badgeWidget, findsOneWidget);
    final badge = tester.getRect(badgeWidget);
    expect(
      badge.height,
      closeTo(BilderbuchMasse.badgeHoehe * skala, 0.5),
      reason: 'Badge 52 hoch',
    );
    expect(
      (badge.center.dx - breite / 2).abs(),
      lessThanOrEqualTo(1),
      reason: 'Badge mittig',
    );
    expect(
      badge.bottom,
      closeTo(band.top - BilderbuchMasse.schatzBadgeUnten * skala, 1),
      reason: 'Badge 8 über dem Band',
    );
    expect(badge.bottom, lessThanOrEqualTo(band.top));
    pruefeSchrift(
      tester,
      spielText(SchatzTexte.zauberspruch),
      was: '„Zauberspruch“',
      familie: 'Fredoka',
      gewicht: FontWeight.w600,
      groesse: 26,
      skala: skala,
      farbe: BilderbuchFarben.karte,
    );
    await erwarteFarbe(
      tester,
      Offset(badge.center.dx, badge.top + 5 * skala),
      BilderbuchFarben.lila,
      was: 'Badge „Zauberspruch“ (Lila)',
    );
    await erwarteFarbe(
      tester,
      Offset(badge.center.dx, badge.bottom + 2.5 * skala),
      BilderbuchFarben.lilaDunkel,
      was: 'Unterrand der Badge (Lila-Dunkel)',
    );

    // Aufbau von oben nach unten: Kopfleiste, Karte mit Truhen und Wizzy,
    // Badge, Band, Kristalle – die sichtbaren Truhen und Wizzy überlappen
    // weder Kopfleiste noch Band, alles vollständig auf dem Bildschirm.
    final kopfUnten = BilderbuchMasse.kopfPadding * skala + rund;
    for (final (name, rechteck) in <(String, Rect)>[
      ('Zurück-Knopf', zurueckRect),
      ('Lautsprecher', tonRect),
      ('Fackel-Pille', pillenRect),
      ('aktuelle Truhe', aktuell),
      ('nächste Truhe', naechste),
      ('Wizzy', wizzyRect),
      ('Badge', badge),
      ('Spruch-Band', band),
      ('erster Kristall', tester.getRect(touchAntwort(0))),
    ]) {
      expect(
        rechteck.left,
        greaterThanOrEqualTo(-0.5),
        reason: '$name beginnt am Bildschirm',
      );
      expect(
        rechteck.right,
        lessThanOrEqualTo(breite + 0.5),
        reason: '$name endet am Bildschirmrand',
      );
      expect(
        rechteck.top,
        greaterThanOrEqualTo(-0.5),
        reason: '$name beginnt am Bildschirm',
      );
      expect(
        rechteck.bottom,
        lessThanOrEqualTo(hoehe + 0.5),
        reason: '$name ist vollständig sichtbar',
      );
    }
    expect(
      aktuell.top,
      greaterThanOrEqualTo(kopfUnten - 1),
      reason: 'Aktuelle Truhe unter der Kopfleiste',
    );
    expect(
      wizzyRect.top,
      greaterThanOrEqualTo(kopfUnten - 1),
      reason: 'Wizzy unter der Kopfleiste',
    );
    expect(
      naechste.bottom,
      lessThanOrEqualTo(badge.top + 1),
      reason: 'Nächste Truhe über der Badge',
    );
    if (station >= 1) {
      final offenRect = tester.getRect(rahmenBild(station - 1));
      expect(
        offenRect.top,
        greaterThanOrEqualTo(kopfUnten - 1),
        reason: 'Offene Truhe unter der Kopfleiste',
      );
      expect(
        offenRect.bottom,
        lessThanOrEqualTo(aktuell.top + 1),
        reason: 'Offene Truhe über der aktuellen',
      );
      // Der aufgeklappte Deckel ragt über den Rahmen hinaus (Issue #11) –
      // auch er bleibt unter der Kopfleiste und frei von Wizzy.
      for (final (name, f) in <(String, Finder)>[
        ('Deckel', deckel(station - 1)),
        ('Schatz', schatz(station - 1)),
        ('Kiste', koerper(station - 1)),
      ]) {
        final rect = tester.getRect(bildUnter(f));
        expect(
          rect.top,
          greaterThanOrEqualTo(kopfUnten - 1),
          reason: 'Offene Truhe: $name unter der Kopfleiste ($rect)',
        );
        expect(
          rect.bottom <= wizzyRect.top + 0.5 ||
              rect.right <= wizzyRect.left + 0.5 ||
              wizzyRect.right <= rect.left + 0.5 ||
              wizzyRect.bottom <= rect.top + 0.5,
          isTrue,
          reason: 'Offene Truhe: $name überdeckt Wizzy nicht ($rect, Wizzy $wizzyRect)',
        );
      }
    }
    expect(
      wizzyRect.bottom,
      lessThanOrEqualTo(badge.top + 1),
      reason: 'Wizzy über der Badge',
    );
    expect(
      tester.takeException(),
      isNull,
      reason: 'Bei $mass darf nichts überlaufen',
    );
  }

  /// Alle tapparen Flächen der Schatzsuche (InkWell, GestureDetector, Knöpfe)
  /// mit Größe.
  List<(String, Size)> alleTouchFlaechen(WidgetTester tester) {
    final flaechen = <String, Size>{};
    for (final typ in <Type>[
      InkWell,
      GestureDetector,
      RawGestureDetector,
      IconButton,
      TextButton,
      ElevatedButton,
      FloatingActionButton,
    ]) {
      for (final element in inScreen(find.byType(typ)).evaluate()) {
        final render = element.renderObject;
        if (render is! RenderBox || !render.hasSize) continue;
        final widget = element.widget;
        final schluessel = widget.key;
        final name =
            '${widget.runtimeType}(${schluessel is ValueKey<String> ? schluessel.value : '#${flaechen.length}'})';
        flaechen[name] = render.size;
      }
    }
    return flaechen.entries.map((e) => (e.key, e.value)).toList();
  }

  void pruefeZiel(WidgetTester tester, Finder ziel, String wann, String name) {
    expect(
      ziel.hitTestable(),
      findsOneWidget,
      reason: '$wann: Touch-Ziel $name fehlt',
    );
    final size = tester.getSize(ziel);
    expect(
      size.width,
      greaterThanOrEqualTo(72),
      reason: '$wann: $name zu schmal: $size',
    );
    expect(
      size.height,
      greaterThanOrEqualTo(72),
      reason: '$wann: $name zu klein: $size',
    );
  }

  /// Jede weitere tappbare Fläche der Schatzsuche (InkWell, Gesten, Knöpfe)
  /// ist mindestens 72 dp breit und hoch.
  void pruefeAlleFlaechen(WidgetTester tester, String wann) {
    for (final (name, size) in alleTouchFlaechen(tester)) {
      expect(
        size.width,
        greaterThanOrEqualTo(72),
        reason: '$wann: Touch-Fläche $name zu schmal: $size',
      );
      expect(
        size.height,
        greaterThanOrEqualTo(72),
        reason: '$wann: Touch-Fläche $name zu klein: $size',
      );
    }
  }

  /// Touch-Ziele der Schatzsuche im Frage-Zustand: Zurück-Knopf, Lautsprecher
  /// und alle Antwort-Kristalle plus jede weitere tappbare Fläche ≥ 72 dp.
  void pruefeTouchZiele(WidgetTester tester, String wann) {
    pruefeZiel(tester, zurueckKnopf(), wann, 'touch-zurueck');
    pruefeZiel(tester, tonKnopf(), wann, 'touch-ton');
    final optionen = rundeVon(tester).aufgabe!.optionen;
    for (var i = 0; i < optionen.length; i++) {
      pruefeZiel(tester, touchAntwort(i), wann, 'touch-antwort-$i');
    }
    pruefeAlleFlaechen(tester, wann);
  }

  setUpAll(ladeBilderbuchSchriften);

  // ---- Kriterium 1: Öffnet sich gemäß Entwurf 05 mit Karte und Truhen ----

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP5-1a: App starten → Karte „Schatzsuche“ → Schatzsuche 05 mit Karte, '
      'Truhen, Wizzy, Fackel-Pille, Zauberspruch-Band und Kristallen; Zurück '
      'führt zum Home ($name dp, echte App)',
      (tester) async {
        await starteApp(tester, groesse);
        expect(screen(), findsNothing);
        pruefeZiel(
          tester,
          find.byKey(homeSchatzsuche).hitTestable(),
          'Home',
          'home-schatzsuche',
        );
        expect(
          find.text('Schatzsuche'),
          findsOneWidget,
          reason: 'Karte „Schatzsuche“ auf dem Home-Screen',
        );

        await oeffneSchatzsuche(tester);
        // Bildschirmfoto für den Owner (kein Kriterium) – vor den Prüfungen,
        // damit das Bild auch bei einem abweichenden Stand entsteht.
        await bildschirmfoto(tester, 'ap5-schatzsuche-start-$name');
        await pruefeSchatzsucheBildschirm(tester, groesse: groesse, offen: 0);

        // Zurück-Knopf: zurück zum Home-Screen, von dort wieder hinein.
        await tester.tap(zurueckKnopf());
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          if (find.byKey(homeSchatzsuche).hitTestable().evaluate().isNotEmpty) {
            break;
          }
        }
        // Der Routenwechsel (300 ms) muss abschließen, bevor die Schatzsuche
        // aus dem Baum verschwindet.
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 400));
        erwarteHomeScreen(tester);
        expect(
          screen(),
          findsNothing,
          reason: 'Zurück schließt die Schatzsuche',
        );
        expect(zurueckKnopf(), findsNothing);
        await oeffneSchatzsuche(tester);
        expect(screen().hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 1 (Ablauf): Kind spielt die Schatzsuche -----------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP5-1b: Zauberspruch lesen → falscher Kristall: Hinweis, Kristall '
      'wackelt, Truhe bleibt zu → richtiger Kristall: Truhe öffnet, Edelstein '
      'fliegt zur Flamme, Flamme brennt, Lob-Band → nach dem Lauf die nächste '
      'Aufgabe → nach vier Truhen der Entwurfs-Stand → Runde zu Ende → '
      '„Fertig“ → Home ($name dp)',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffneSchatzsuche(tester);
        final runde = rundeVon(tester);
        expect(runde.klasse, 1, reason: 'Start bei Klasse 1');
        expect(runde.truhenZahl, truhenDerRunde);

        // Aufgabe vom Band lesen und selbst ausrechnen.
        final text = zauberspruchVon(tester);
        final ergebnis = rechneAufgabe(tester);
        expect(
          rechenMuster.hasMatch(text),
          isTrue,
          reason:
              'Klasse 1 stellt eine kleine ±-Aufgabe als Zauberspruch '
              '(gelesen: „$text“)',
        );
        final richtig = kristallMit(tester, ergebnis);
        var falsch = -1;
        final optionen = runde.aufgabe!.optionen;
        for (var i = 0; i < optionen.length && falsch < 0; i++) {
          if (optionen[i] != ergebnis) falsch = i;
        }
        expect(
          falsch,
          greaterThanOrEqualTo(0),
          reason: 'Es gibt einen falschen Kristall',
        );

        // Falsch tippen: freundlicher Hinweis in der Badge-Zeile, derselbe
        // Zauberspruch, der getippte Kristall wackelt orange, die Truhe
        // bleibt zu, keine Flamme brennt.
        await tippeKristall(tester, falsch);
        expect(
          hinweis().hitTestable(),
          findsOneWidget,
          reason: 'Nach einer falschen Antwort steht der Hinweis in der Badge-Zeile',
        );
        expect(find.text(SchatzTexte.hinweis), findsOneWidget);
        expect(
          find.text(SchatzTexte.zauberspruch),
          findsNothing,
          reason: 'Der Hinweis ersetzt die Badge „Zauberspruch“',
        );
        expect(
          zauberspruchVon(tester),
          text,
          reason: 'Dieselbe Aufgabe bleibt gestellt (kein Punktabzug)',
        );
        expect(
          lobBand(),
          findsNothing,
          reason: 'Nur das richtige Ergebnis öffnet die Truhe',
        );
        expect(
          farbFilter(
            tester,
            find.descendant(
              of: touchAntwort(falsch),
              matching: bild(
                AntwortKristall.assetFuer(KristallFarbe.values[falsch]),
              ),
            ),
          ),
          isTrue,
          reason: 'Der falsch getippte Kristall wackelt orange',
        );
        for (var i = 0; i < optionen.length; i++) {
          if (i == falsch) continue;
          expect(
            farbFilter(
              tester,
              find.descendant(
                of: touchAntwort(i),
                matching: bild(
                  AntwortKristall.assetFuer(KristallFarbe.values[i]),
                ),
              ),
            ),
            isFalse,
            reason: 'Kristall $i wackelt nicht',
          );
        }
        expect(
          geschlossen(0),
          findsOneWidget,
          reason: 'Truhe bleibt zu (geschlossene Grafik)',
        );
        expect(
          offeneEbenen(0),
          findsNothing,
          reason: 'Truhe bleibt zu: kein Deckel, kein Schatz (Issue #11)',
        );
        expect(
          find.descendant(
            of: fackelPille(),
            matching: find.byType(ColorFiltered),
          ),
          findsNWidgets(truhenDerRunde),
          reason: 'Keine Flamme brennt nach einer falschen Antwort',
        );
        expect(
          find.bySemanticsLabel('Truhe 1 von $truhenDerRunde'),
          findsOneWidget,
        );
        // Der Hinweis ist weiß mit oranger Schrift (Freundlichkeit, kein Rot).
        expect(
          stilVon(tester, find.text(SchatzTexte.hinweis)).color,
          BilderbuchFarben.orange,
        );
        final skala = BilderbuchSkala.fuer(groesse);
        final hinweisRect = tester.getRect(hinweis());
        expect(
          (hinweisRect.center.dx - groesse.width / 2).abs(),
          lessThanOrEqualTo(1),
          reason: 'Hinweis-Badge mittig (wie „Zauberspruch“)',
        );
        expect(
          hinweisRect.height,
          closeTo(BilderbuchMasse.badgeHoehe * skala, 0.5),
          reason: 'Hinweis-Badge 52 hoch – dieselbe Zeile wie „Zauberspruch“',
        );
        await erwarteFarbe(
          tester,
          Offset(hinweisRect.center.dx, hinweisRect.top + 5 * skala),
          BilderbuchFarben.karte,
          was: 'Hinweis-Badge (Weiß)',
        );
        await bildschirmfoto(tester, 'ap5-schatzsuche-falsch-$name');
        // Das Wackeln lässt nach (480 ms) – der Hinweis bleibt bis zum Erfolg.
        await tester.pump(const Duration(milliseconds: 600));
        expect(
          farbFilter(
            tester,
            find.descendant(
              of: touchAntwort(falsch),
              matching: bild(
                AntwortKristall.assetFuer(KristallFarbe.values[falsch]),
              ),
            ),
          ),
          isFalse,
          reason: 'Das Wackeln endet',
        );
        expect(
          hinweis(),
          findsOneWidget,
          reason: 'Der Hinweis bleibt bis zum Erfolg',
        );

        // Richtig tippen: Lob-Band statt Spruch-Band, keine Kristalle, die
        // Truhe wackelt und klappt auf (Issue #11), der Edelstein fliegt zur
        // Flamme und die erste Flamme brennt nach seiner Ankunft (Issue #11
        // AP2: 1,5 s nach der Antwort).
        await tippeKristall(
          tester,
          richtig,
          zeit: const Duration(milliseconds: 100),
        );
        expect(
          lobBand().hitTestable(),
          findsOneWidget,
          reason: 'Lob-Band nach der richtigen Antwort',
        );
        expect(find.text(SchatzTexte.lob), findsOneWidget);
        expect(
          zauberspruch(),
          findsNothing,
          reason: 'Während des Laufs steht kein Zauberspruch',
        );
        expect(
          antwort(0),
          findsNothing,
          reason: 'Während des Laufs gibt es keine Kristalle',
        );
        expect(
          hinweis(),
          findsNothing,
          reason: 'Der Hinweis verschwindet mit dem Erfolg',
        );
        final lobRect = tester.getRect(lobBand());
        expect(
          lobRect.height,
          closeTo(
            BilderbuchMasse.spruchHoehe * BilderbuchSkala.fuer(groesse),
            0.5,
          ),
          reason: 'Lob-Band so hoch wie das Spruch-Band (nichts springt)',
        );
        // Issue #11: Die Truhe wackelt (320 ms) und klappt dann auf (Öffnen
        // insgesamt 0,8 s) – nach der Öffnungszeit steht der Ebenen-Stapel.
        await tester.pump(BilderbuchMasse.truheOeffnenDauer);
        expect(
          geschlossen(0),
          findsNothing,
          reason: 'Die geschlossene Grafik ist dem Ebenen-Stapel gewichen',
        );
        expect(
          offeneEbenen(0),
          findsNWidgets(4),
          reason: 'Strahlen, Deckel, Schatz und Kiste der offenen Truhe',
        );
        expect(
          deckkraftVon(tester, bildUnter(schatz(0))),
          1,
          reason: 'Die Truhe ist offen (Schatz voll sichtbar)',
        );
        expect(
          tester.widget<Transform>(deckel(0)).transform.entry(1, 1),
          closeTo(1, 1e-9),
          reason: 'Der Deckel ist voll aufgeklappt',
        );
        // Issue #11 AP2: Mit dem Öffnen ist der Edelstein zur ersten Flamme
        // unterwegs (950 ms nach der Antwort) – sie brennt erst, wenn er
        // 1,5 s nach der Antwort ankommt; bis dahin bleibt sie grau.
        expect(
          inScreen(find.byKey(SchatzKeys.edelstein)),
          findsOneWidget,
          reason:
              'Der Edelstein ist nach dem Öffnen von der Truhe zur Flamme '
              'unterwegs',
        );
        expect(
          find.descendant(
            of: fackelPille(),
            matching: find.byType(ColorFiltered),
          ),
          findsNWidgets(truhenDerRunde),
          reason:
              'Die erste Flamme brennt erst, wenn der Edelstein ankommt '
              '(noch grau)',
        );
        await tester.pump(BilderbuchMasse.edelsteinFlugDauer);
        expect(
          inScreen(find.byKey(SchatzKeys.edelstein)),
          findsNothing,
          reason: 'Der Edelstein ist angekommen (nicht mehr im Bild)',
        );
        expect(
          find.descendant(
            of: fackelPille(),
            matching: find.byType(ColorFiltered),
          ),
          findsNWidgets(truhenDerRunde - 1),
          reason: 'Die erste Flamme brennt nach der Ankunft des Edelsteins',
        );
        final flammen = find.descendant(
          of: fackelPille(),
          matching: bild(BilderbuchAssets.flamme),
        );
        final erste = await farbeAmPunkt(
          tester,
          relativ(tester.getRect(flammen.first), 0.25, 0.5),
        );
        final (er, _, eb, _) = kanaele(erste);
        expect(
          er - eb,
          greaterThan(80),
          reason: 'Erste Flamme in Orange: $erste',
        );
        expect(
          find.bySemanticsLabel('Truhe 2 von $truhenDerRunde'),
          findsOneWidget,
          reason: 'Fortschritt „Truhe 2 von 6“',
        );

        // Nach dem Lauf zur nächsten Truhe steht die nächste Aufgabe; die
        // offene Truhe ist nach oben gerückt, Wizzy steht an der neuen Truhe.
        await laufeZurNaechstenTruhe(tester);
        expect(runde.station, 1, reason: 'Lauf zur nächsten Station beendet');
        expect(
          zauberspruch(),
          findsOneWidget,
          reason: 'Die nächste Aufgabe steht',
        );
        expect(lobBand(), findsNothing);
        expect(find.text(SchatzTexte.zauberspruch), findsOneWidget);
        expect(antwort(0), findsOneWidget);
        final offen1 = tester.getRect(rahmenBild(0));
        expect(
          offen1.center,
          offsetMoreOrLessEquals(
            BilderbuchMasse.truhePlatzOben * BilderbuchSkala.fuer(groesse),
            epsilon: 0.5,
          ),
          reason: 'Die offene Truhe steht oben (400, 300) × Maßstab',
        );
        expect(
          offeneEbenen(0),
          findsNWidgets(4),
          reason: 'Die Truhe bleibt nach dem Lauf offen (Ebenen-Stapel)',
        );
        expect(deckkraftVon(tester, bildUnter(schatz(0))), 1);
        expect(
          tester.widget<Transform>(deckel(0)).transform.entry(1, 1),
          closeTo(1, 1e-9),
          reason: 'Der Deckel bleibt oben voll aufgeklappt',
        );

        // Drei weitere Truhen – der Entwurfs-Stand (4 von 6 offen).
        for (var i = 1; i < 4; i++) {
          await loeseStation(tester);
        }
        expect(runde.station, 4);
        expect(runde.geoeffneteTruhen, 4);
        expect(runde.phase, SchatzRundenPhase.frage);
        await ladeBilder(tester);
        await bildschirmfoto(tester, 'ap5-schatzsuche-vier-truhen-$name');
        await pruefeSchatzsucheBildschirm(tester, groesse: groesse, offen: 4);

        // Die letzten beiden Truhen → Rundenende: seit AP9 das gemeinsame
        // Rundenende im Bilderbuch-Stil (Entwurf 09_rundenende) mit „Runde
        // geschafft!“, Sternen als Grafiken, XP-Badge und Sticker-Karte (sein
        // Aussehen prüft die Abnahme AP9, ap9_rundenende_abnahme_test);
        // „Fertig“ führt zurück zum Home-Screen.
        for (var i = 4; i < truhenDerRunde; i++) {
          await loeseStation(tester);
        }
        await tester.pump(const Duration(milliseconds: 1600));
        expect(runde.phase, SchatzRundenPhase.abgeschlossen);
        expect(
          rundenEnde().hitTestable(),
          findsOneWidget,
          reason: 'Rundenende nach der letzten Truhe',
        );
        expect(find.text('Runde geschafft!'), findsOneWidget);
        expect(find.text('Schatz gehoben!'), findsNothing);
        expect(
          find.text('$truhenDerRunde von $truhenDerRunde Truhen geöffnet'),
          findsNothing,
          reason: 'Die Truhen-Zeile ist dem gemeinsamen Rundenende gewichen',
        );
        expect(knopfNochmal().hitTestable(), findsOneWidget);
        expect(knopfFertig().hitTestable(), findsOneWidget);
        await tester.tap(knopfFertig().hitTestable());
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          if (find.byKey(homeSchatzsuche).hitTestable().evaluate().isNotEmpty) {
            break;
          }
        }
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 400));
        erwarteHomeScreen(tester);
        expect(
          screen(),
          findsNothing,
          reason: '„Fertig“ schließt die Schatzsuche',
        );
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 2: Antwort-Kristalle und Truhen entsprechen dem Entwurf -

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP5-2: Kristalle (Lila/Mint/Gelb/Pink, 150 hoch, Fredoka 700/52 Weiß '
      'mit Schatten) und Truhen (Plätze, Breiten, Glühen, offene Truhe, Wizzy) '
      'entsprechen dem Entwurf – frisch und im Entwurfs-Stand ($name dp)',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffneSchatzsuche(tester);
        await pruefeSchatzsucheBildschirm(tester, groesse: groesse, offen: 0);
        for (var i = 0; i < 4; i++) {
          await loeseStation(tester);
        }
        await ladeBilder(tester);
        await pruefeSchatzsucheBildschirm(tester, groesse: groesse, offen: 4);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 3: Golden 05_schatzsuche, beide Größen, kein Überlauf ---

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP5-3: Golden 05_schatzsuche $name dp (Entwurfs-Stand: 4 von 6 Truhen '
      'offen, geseedete Aufgaben, über die echte App) – grün, kein Überlauf',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffneSchatzsuche(tester);
        for (var i = 0; i < 4; i++) {
          await loeseStation(tester);
        }
        expect(rundeVon(tester).station, 4);
        await ladeBilder(tester);
        expect(
          tester.takeException(),
          isNull,
          reason: 'Kein Überlauf bei $name dp',
        );
        expect(screen().hitTestable(), findsOneWidget);

        // Bildschirmfoto für den Owner (kein Kriterium) – vor dem Vergleich,
        // damit das Bild auch bei einem abweichenden Stand entsteht.
        await bildschirmfoto(tester, 'ap5-schatzsuche-vier-truhen-$name');

        // Pixel-Golden (projektweiter Standard: läuft mit GOLDENS=1, Erzeugung
        // mit `flutter test --dart-define=GOLDENS=1 --update-goldens
        // test/abnahme/ap5_schatzsuche_abnahme_test.dart`).
        if (goldensAn) {
          await expectLater(
            find.byType(LernolinoApp),
            matchesGoldenFile('goldens/ap5_schatzsuche_$name.png'),
          );
        }
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 4: Touch-Ziele ≥ 72 dp ---------------------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP5-4: Home-Karte, Zurück-Knopf, Lautsprecher, Antwort-Kristalle und '
      'alle Touch-Flächen der Schatzsuche sind bei $name dp mindestens 72 dp '
      'groß – frisch, im Hinweis-Zustand, im Lob-Zustand und am Rundenende',
      (tester) async {
        await starteApp(tester, groesse);
        pruefeZiel(
          tester,
          find.byKey(homeSchatzsuche).hitTestable(),
          'Home',
          'home-schatzsuche',
        );
        await oeffneSchatzsuche(tester);
        pruefeTouchZiele(tester, 'Frage-Zustand frisch ($name)');

        // Falsche Antwort: Hinweis-Zustand, Kristalle bleiben Touch-Ziele.
        final ergebnis = rechneAufgabe(tester);
        final optionen = rundeVon(tester).aufgabe!.optionen;
        var falsch = 0;
        while (optionen[falsch] == ergebnis) {
          falsch++;
        }
        await tippeKristall(tester, falsch);
        expect(hinweis(), findsOneWidget);
        pruefeTouchZiele(tester, 'Hinweis-Zustand ($name)');
        // Auch während der Kristall gedrückt wird (er schrumpft auf 94 %)
        // bleibt die Fläche 72 dp – der Knopf bleibt groß genug.
        final gesten = await tester.startGesture(
          tester.getCenter(touchAntwort(falsch)),
        );
        await tester.pump(const Duration(milliseconds: 200));
        pruefeZiel(
          tester,
          touchAntwort(falsch),
          'Kristall gedrückt ($name)',
          'touch-antwort-$falsch',
        );
        await gesten.up();
        await tester.pump(const Duration(milliseconds: 600));
        expect(hinweis(), findsOneWidget);

        // Richtige Antwort: Lob-Zustand (keine Kristalle), Zurück und
        // Lautsprecher bleiben.
        await tippeKristall(
          tester,
          kristallMit(tester, ergebnis),
          zeit: const Duration(milliseconds: 100),
        );
        expect(lobBand(), findsOneWidget);
        expect(antwort(0), findsNothing);
        pruefeZiel(
          tester,
          zurueckKnopf(),
          'Lob-Zustand ($name)',
          'touch-zurueck',
        );
        pruefeZiel(tester, tonKnopf(), 'Lob-Zustand ($name)', 'touch-ton');
        pruefeAlleFlaechen(tester, 'Lob-Zustand ($name)');
        await laufeZurNaechstenTruhe(tester);

        // Runde zu Ende spielen: „Nochmal“ und „Fertig“ ≥ 72 dp.
        for (var i = 1; i < truhenDerRunde; i++) {
          await loeseStation(tester);
        }
        await tester.pump(const Duration(milliseconds: 1600));
        expect(rundenEnde().hitTestable(), findsOneWidget);
        pruefeZiel(
          tester,
          knopfNochmal(),
          'Rundenende ($name)',
          'schatz-nochmal',
        );
        pruefeZiel(
          tester,
          knopfFertig(),
          'Rundenende ($name)',
          'schatz-fertig',
        );
        pruefeAlleFlaechen(tester, 'Rundenende ($name)');
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}
