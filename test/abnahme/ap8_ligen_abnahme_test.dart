import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/games/duell/liga_screen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/duel/liga_badge.dart';
import 'package:lernolino/ui/screens/duel/liga_keys.dart';
import 'package:lernolino/ui/screens/duel/sieg_kreise.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/widgets/bonbon_knopf.dart';
import 'package:lernolino/ui/widgets/karte.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/widgets/wizzy_sprechblase.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahme AP8 – Liga-Übersicht im Bilderbuch-Stil (UI-Upgrade, PR #35).
/// Kriterien der Spezifikation:
///
/// 1. „Die Liga-Übersicht öffnet sich gemäß Entwurf 08_ligen mit Medaillen.“
/// 2. „Golden-Test für 08_ligen in 800×1280 und 600×960 ist grün, kein
///    Überlauf.“
/// 3. „Touch-Ziele sind mindestens 72 dp groß.“
///
/// Erlebt wie ein Kind: App öffnen (echte App-Wurzel aus `main.dart`), auf dem
/// Home die Karte „Rechen-Duell“ antippen, im Duell das Liga-Badge der
/// Kopfleiste antippen – die Ligen öffnen sich: Kopfleiste „Ligen“ in Weiß,
/// Funki, die vier Liga-Karten von Gold bis Holz mit ihren Medaillen aus
/// `assets/ui/`, Wizzys Sprechblase. „Spielen“ und der Zurück-Knopf führen
/// zurück ins Duell, das weiterläuft; ein gewonnenes Duell zeigt sich in der
/// Übersicht als Sieg-Kreis. Alles auf beiden Zielgeräten (Fire HD 10
/// 600×960 dp, Lenovo M10 Plus 800×1280 dp) mit geladenen Schriften Fredoka
/// und Nunito.
///
/// Maßgeblich ist der Entwurf `docs/design/entwuerfe/08_ligen.png` (Quelle
/// `docs/design/quellen/build.py`, Abschnitt „08 Liga“, und `screens.css`),
/// Maße im 800×1280-Rahmen, skaliert mit dem Bilderbuch-Maßstab (0,75 bei
/// 600×960; Touch-Ziele nie unter 72 dp):
/// - Kopfleiste (`.top`, Außenabstand 28, Lücke 14): runder weißer
///   Zurück-Knopf 72 links, Titel „Ligen“ in Fredoka 700/40 Weiß, runder
///   weißer Lautsprecher 72 rechts; keine Stern-/Münz-Pille.
/// - Funki (`drache_freut`) 10 unter der Kopfleiste, 220 hoch, mittig.
/// - Vier Karten (Gold → Silber → Bronze → Holz): 10 unter Funki, 40 außen,
///   22 Lücke; weiße Karte (Radius 32, Innenabstand 22/30, Lücke 24) mit der
///   Medaille der Liga (`liga_gold` … `liga_holz`, 110 breit in der aktuellen
///   Liga, sonst 90), dem Namen in Fredoka 700/38 (aktuell) bzw. 32 und dem
///   Status darunter: Sieg-Kreise in der aktuellen Liga (drei Kreise 44 mit
///   Lücke 8, 10 unter dem Namen; errungene in Mint mit weißem Haken 24,
///   fehlende in Lila-Hell #EDE8FF; „Siege“ in Nunito 800/22 Tinte 2),
///   „Urkunde geschafft!“ (Mint-Dunkel) in den geschafften, „Noch gesperrt“
///   (Tinte 2) in den gesperrten Ligen – gesperrte Karten grau (Medaille in
///   Graustufen) und mit 60 % Deckkraft, 6 unter dem Namen.
/// - Aktuelle Liga: Gelb-Ring (6 dp Gelb, 6 dp Gelb-Dunkel-Unterrand) und
///   rechts der Bonbon-Knopf „Spielen“ (84 hoch, Mint, Fredoka 700/30 Weiß,
///   Innenabstand 30).
/// - Unten Wizzys Sprechblase („Noch 1 Sieg bis zur Silber-Urkunde!“,
///   Nunito 800/26 Tinte): Wizzy 140 hoch, 34 außen, 50 über dem unteren
///   Rand, weiße Blase (Radius 28) mit Lautsprecher-Kreis 56 in Lila-Hell.
///
/// Sichtbarkeit wird am gerenderten Bild geprüft (Farbe am Bildschirmpunkt
/// aus der Wurzel-Ebene, Muster `captureImage`), nicht nur an Widget-
/// Eigenschaften.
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

  /// Startwert der Test-Seam `LernolinoApp(duellSeed:)` – Aufgaben und
  /// Funkis Tipper stehen damit fest (erste Aufgabe Klasse 1: „11 − 5“).
  const duellSeed = 42;

  /// Stand wie im Entwurf 08_ligen: Silber-Liga ist aktuell (zwei Siege),
  /// Holz und Bronze haben ihre Urkunde, Gold ist gesperrt.
  const entwurfsStand = ProgressState(
    duellSiege: 2,
    duellLiga: 2,
    duellUrkunden: 2,
  );

  /// Muster der Sprüche des gemeinsamen Generators (Minus ist U+2212).
  final rechenMuster = RegExp(r'^(\d+)\s*([+−×÷])\s*(\d+)$');
  final dracheFindetMuster = RegExp(
    r'^Der Drache findet (\d+) Münzen zu seinen (\d+)\.',
  );
  final sterneMuster = RegExp(
    r'^Von (\d+) Sternen am Himmel verschwinden (\d+)\.',
  );
  final annaMuster = RegExp(r'^Anna hat (\d+) Tüten mit je (\d+) Äpfeln\.');
  final burgMuster = RegExp(r'^Die Burg zählt (\d+) Steine, (\d+) fallen ab\.');
  final schiffMuster = RegExp(
    r'^Ein Schiff lädt (\d+) Kisten mit je (\d+) Münzen\.',
  );

  /// Löst den Spruch wie ein Kind: lesen und selbst ausrechnen.
  int rechne(String spruch) {
    final rechen = rechenMuster.firstMatch(spruch);
    if (rechen != null) {
      final a = int.parse(rechen.group(1)!);
      final b = int.parse(rechen.group(3)!);
      switch (rechen.group(2)) {
        case '+':
          return a + b;
        case '−':
          return a - b;
        case '×':
          return a * b;
        case '÷':
          return a ~/ b;
      }
    }
    var m = dracheFindetMuster.firstMatch(spruch);
    if (m != null) return int.parse(m.group(1)!) + int.parse(m.group(2)!);
    m = sterneMuster.firstMatch(spruch);
    if (m != null) return int.parse(m.group(1)!) - int.parse(m.group(2)!);
    m = annaMuster.firstMatch(spruch);
    if (m != null) return int.parse(m.group(1)!) * int.parse(m.group(2)!);
    m = burgMuster.firstMatch(spruch);
    if (m != null) return int.parse(m.group(1)!) - int.parse(m.group(2)!);
    m = schiffMuster.firstMatch(spruch);
    if (m != null) return int.parse(m.group(1)!) * int.parse(m.group(2)!);
    fail('Unbekannter Spruch auf dem Band: „$spruch“');
  }

  /// Wizzys Satz der Übersicht (Entwurf: „Noch 1 Sieg bis zur
  /// Silber-Urkunde!“ – „Sieg“ im Singular bei einem fehlenden Sieg).
  String wizzySatz({required int liga, required int siege}) {
    final rest = DuellLiga.siegeBisAufstieg - siege;
    final kurz = DuellLiga.fuerIndex(liga).anzeigeName
        .replaceFirst('-Liga', '');
    return 'Noch $rest ${rest == 1 ? 'Sieg' : 'Siege'} bis zur $kurz-Urkunde!';
  }

  Finder key(String id) => find.byKey(ValueKey<String>(id));

  /// Das Duell: Auch während die Ligen offen sind, bleibt seine Route hinter
  /// der Übersicht im Baum (Flutter führt sie „offstage“ weiter) –
  /// `skipOffstage: false` findet es dort.
  Finder duell() => find.byType(DuellScreen, skipOffstage: false);
  Finder inDuell(Finder matching) =>
      find.descendant(of: duell(), matching: matching);
  Finder ligen() => find.byType(LigaScreen);
  Finder inLigen(Finder matching) =>
      find.descendant(of: ligen(), matching: matching);
  Finder karte(int index) => inLigen(find.byKey(LigaKeys.karte(index)));
  Finder medaille(int index) => inLigen(find.byKey(LigaKeys.urkunde(index)));
  Finder spielen() => inLigen(find.byKey(LigaKeys.spielen));
  Finder spielenTouch() => inLigen(key('touch-liga-spielen'));
  Finder zurueckKnopf() => inLigen(key('touch-zurueck'));
  Finder tonKnopf() => inLigen(key('touch-ton'));
  Finder sprechblase() => inLigen(find.byKey(LigaKeys.sprechblase));
  Finder sprechblaseTouch() => inLigen(key('touch-sprechblase'));
  Finder funki() => inLigen(find.byKey(LigaKeys.drache));
  Finder ligaBadge() => inDuell(key('touch-liga-info'));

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

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Lässt die Grafiken dekodieren (Image.asset dekodiert asynchron – in
  /// Tests nur über runAsync + precacheImage), damit Funki, Wizzy und die
  /// Medaillen im Golden/Bildschirmfoto sichtbar sind.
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

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße;
  /// der Home-Screen ist sichtbar. Über [fortschritt] lässt sich der
  /// Entwurfsstand vorbelegen (Silber-Liga, zwei Siege, zwei Urkunden).
  Future<void> starteApp(
    WidgetTester tester,
    Size groesse, {
    ProgressState? fortschritt,
  }) async {
    stelleGroesseEin(tester, groesse);
    if (fortschritt != null) {
      final controller = ProgressController(initialState: fortschritt);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        LernolinoApp(progressController: controller, duellSeed: duellSeed),
      );
    } else {
      await tester.pumpWidget(const LernolinoApp(duellSeed: duellSeed));
    }
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    await ladeBilder(tester);
  }

  /// Öffnet das Duell wie ein Kind: Karte „Rechen-Duell“ auf dem
  /// Home-Screen antippen, bis der erste Zauberspruch auf dem Band steht.
  Future<void> oeffneDuell(WidgetTester tester) async {
    final einstieg = find.byKey(homeDuell).hitTestable();
    expect(
      einstieg,
      findsOneWidget,
      reason:
          'Zum Duell muss der Home-Screen mit der Karte „Rechen-Duell“ '
          'sichtbar sein.',
    );
    await tester.tap(einstieg);
    // Der Seitenwechsel (300 ms) muss abschließen, sonst steht der Screen
    // noch 0,2 dp außerhalb des Bildschirms.
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(
      duell().hitTestable(),
      findsOneWidget,
      reason: 'Die Karte „Rechen-Duell“ muss das Duell öffnen.',
    );
    expect(
      inDuell(find.byKey(DuellKeys.spruch)),
      findsOneWidget,
      reason: 'Der erste Zauberspruch steht auf dem Band (duell-spruch).',
    );
    await ladeBilder(tester);
  }

  /// Öffnet die Ligen wie ein Kind: Liga-Badge (Medaille + „Holz-Liga“) in
  /// der Kopfleiste des Duells antippen, bis die Übersicht „Ligen“ steht.
  Future<void> oeffneLigen(WidgetTester tester) async {
    expect(
      ligaBadge().hitTestable(),
      findsOneWidget,
      reason:
          'Das Liga-Badge der Duell-Kopfleiste (touch-liga-info) muss '
          'sichtbar sein – der Entwurf 07 hat keinen eigenen Knopf.',
    );
    await tester.tap(ligaBadge().hitTestable());
    // Der Seitenwechsel (300 ms) muss abschließen.
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(
      ligen(),
      findsOneWidget,
      reason: 'Das Liga-Badge öffnet die Liga-Übersicht (08_ligen).',
    );
    expect(
      inLigen(find.text(LigaTexte.titel)).hitTestable(),
      findsOneWidget,
      reason: 'Titel „Ligen“ der Liga-Übersicht',
    );
    await ladeBilder(tester);
  }

  /// Der sichtbare Text des Spruch-Bands („11 − 5“).
  String spruchVon(WidgetTester tester) => tester
      .widget<Text>(
        find.descendant(
          of: inDuell(find.byKey(DuellKeys.zauberspruch)),
          matching: find.byType(Text),
        ),
      )
      .data!;

  /// Antwort-Blasen mit ihrer Zahl: (Index, Zahl) in Reihenfolge.
  List<(int, int)> blasen(WidgetTester tester) {
    final liste = <(int, int)>[];
    for (var i = 0; i < 6; i++) {
      final blase = inDuell(find.byKey(DuellKeys.antwort(i)));
      if (blase.evaluate().isEmpty) break;
      final text = tester
          .widgetList<Text>(
            find.descendant(of: blase, matching: find.byType(Text)),
          )
          .map((t) => t.data ?? '')
          .firstWhere(RegExp(r'^\d+$').hasMatch, orElse: () => '');
      if (text.isEmpty) break;
      liste.add((i, int.parse(text)));
    }
    return liste;
  }

  /// Tippt die Antwort-Blase mit der Zahl [wert].
  Future<void> tippeBlase(WidgetTester tester, int wert) async {
    final blase = blasen(tester).where((b) => b.$2 == wert).toList();
    expect(
      blase,
      hasLength(1),
      reason:
          'Die Antwort $wert muss als Blase wählbar sein – '
          'Blasen: ${blasen(tester).map((b) => b.$2).toList()}',
    );
    await tester.tap(
      inDuell(key('touch-antwort-duell-${blase.single.$1}')).hitTestable(),
    );
    await tester.pump(const Duration(milliseconds: 120));
  }

  /// Spielt die laufende Runde wie ein Kind bis zum Rundenende (fünf Sterne
  /// für das Kind – es tippt schneller als Funki).
  Future<void> spieleBisRundenende(WidgetTester tester) async {
    var schutz = 0;
    while (inDuell(key('duell-rundenende')).evaluate().isEmpty) {
      await tippeBlase(tester, rechne(spruchVon(tester)));
      await tester.pump(const Duration(milliseconds: 1480));
      if (++schutz > 12) fail('Das Duell wird nach 12 Aufgaben nicht beendet.');
    }
    await tester.pump(const Duration(milliseconds: 200));
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> bildschirmfoto(WidgetTester tester, String name) async {
    await tester.pump(const Duration(milliseconds: 600));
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

  /// Farben des Bildschirms an [punkte] (logische Koordinaten) – das, was
  /// ein Nutzer dort sieht (Muster `captureImage` aus flutter_test).
  Future<List<Color>> farbenAnPunkten(
    WidgetTester tester,
    List<Offset> punkte,
  ) async {
    final wurzel = tester.binding.renderViews.first;
    final ebene = wurzel.debugLayer! as OffsetLayer;
    final farben = await tester.runAsync(() async {
      final image = await ebene.toImage(wurzel.paintBounds);
      try {
        final bytes = await image.toByteData();
        final massstab =
            image.width /
            (tester.view.physicalSize.width / tester.view.devicePixelRatio);
        Color pixel(Offset punkt) {
          final x = (punkt.dx * massstab).floor().clamp(0, image.width - 1);
          final y = (punkt.dy * massstab).floor().clamp(0, image.height - 1);
          final i = (y * image.width + x) * 4;
          return Color.fromARGB(
            bytes!.getUint8(i + 3),
            bytes.getUint8(i),
            bytes.getUint8(i + 1),
            bytes.getUint8(i + 2),
          );
        }

        return [for (final p in punkte) pixel(p)];
      } finally {
        image.dispose();
      }
    });
    return farben!;
  }

  Future<Color> farbeAmPunkt(WidgetTester tester, Offset punkt) async =>
      (await farbenAnPunkten(tester, [punkt])).single;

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

  /// Farbsättigung (0 = grau, 1 = voll).
  double saettigung(Color c) {
    final (r, g, b, _) = kanaele(c);
    final max = math.max(r, math.max(g, b));
    final min = math.min(r, math.min(g, b));
    return max == 0 ? 0 : (max - min) / max;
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
      reason: '$was bei $punkt zeigt $c, erwartet $ziel (Entwurf 08).',
    );
  }

  /// Buntes Motiv (Funki grün): kräftig gesättigt – der Lila-Hintergrund der
  /// Arena zählt nicht mit.
  bool istGruen(Color c) {
    final (r, g, b, _) = kanaele(c);
    return g > 150 && g - r > 40 && g - b > 20;
  }

  /// Der wirksame Textstil wie RichText ihn auflöst.
  TextStyle stilVon(WidgetTester tester, Finder text) {
    final sichtbar = text.hitTestable();
    final finder = sichtbar.evaluate().isNotEmpty ? sichtbar : text;
    final widget = tester.widget<Text>(finder);
    final basis = DefaultTextStyle.of(tester.element(finder)).style
        .merge(widget.style);
    final spanStil = widget.textSpan?.style;
    return spanStil == null ? basis : basis.merge(spanStil);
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
      reason: '$was hat Schriftgewicht $gewicht (Entwurf 08)',
    );
    expect(
      stil.fontSize,
      closeTo(groesse * skala, 0.6),
      reason: '$was hat Schriftgröße $groesse dp im Entwurf (skaliert)',
    );
    expect(
      stil.color,
      farbe,
      reason: '$was hat die Textfarbe $farbe (Entwurf 08)',
    );
  }

  /// Sichtbarer Gelb-Ring der aktuellen Karte [r]: 6 dp Gelb rund um die
  /// Karte (links, rechts, oben, unten), darunter 6 Gelb-Dunkel.
  Future<void> erwerteRing(
    WidgetTester tester,
    Rect r,
    double skala,
    String name,
  ) async {
    await erwarteFarbe(
      tester,
      Offset(r.left - 3 * skala, r.center.dy),
      BilderbuchFarben.gelb,
      was: 'Gelb-Ring links der Karte „$name“',
    );
    await erwarteFarbe(
      tester,
      Offset(r.right + 3 * skala, r.center.dy),
      BilderbuchFarben.gelb,
      was: 'Gelb-Ring rechts der Karte „$name“',
    );
    await erwarteFarbe(
      tester,
      Offset(r.center.dx, r.top - 3 * skala),
      BilderbuchFarben.gelb,
      was: 'Gelb-Ring über der Karte „$name“',
    );
    await erwarteFarbe(
      tester,
      Offset(r.center.dx, r.bottom + 3 * skala),
      BilderbuchFarben.gelb,
      was: 'Gelb-Ring unter der Karte „$name“',
    );
    await erwarteFarbe(
      tester,
      Offset(r.center.dx, r.bottom + 9 * skala),
      BilderbuchFarben.gelbDunkel,
      was: 'Gelb-Dunkel-Unterrand der Karte „$name“',
    );
  }

  /// Deckt eine Liga-Karte ab (Entwurf `liga()`): weiße Karte (Radius 32,
  /// Innenabstand 22/30), Medaille aus `assets/ui/` (110 breit in der
  /// aktuellen Liga, sonst 90) 30 vom linken Rand und senkrecht mittig,
  /// 24 daneben der Name in Fredoka 700/38 (aktuell) bzw. 32 Tinte, Status
  /// darunter; in der aktuellen Liga der Gelb-Ring und rechts „Spielen“;
  /// gesperrte Karten grau und 60 % durchsichtig.
  Future<void> pruefeKarte(
    WidgetTester tester, {
    required int index,
    required bool aktuell,
    required bool geschafft,
    required int siege,
    required double skala,
  }) async {
    final liga = DuellLiga.fuerIndex(index);
    final name = liga.anzeigeName;
    final gesperrt = !aktuell && !geschafft;
    final k = karte(index);
    expect(
      k.hitTestable(),
      findsOneWidget,
      reason: 'Liga-Karte „$name“ (liga-karte-$index) liegt im Bildschirm',
    );
    final r = tester.getRect(k);
    expect(
      find.descendant(of: k, matching: find.byType(CustomPaint)),
      findsNothing,
      reason:
          'Karte „$name“: keine gemalten Grafiken (CustomPaint), Medaille aus assets/ui/',
    );

    // Karte: weiß, Radius 32, Innenabstand 22/30; Schatten.
    final kasten = tester.widget<Container>(
      find.descendant(of: k, matching: find.byType(Container)).first,
    );
    final deko = kasten.decoration as BoxDecoration;
    expect(deko.color, BilderbuchFarben.karte, reason: 'Karte „$name“ weiß');
    expect(
      deko.borderRadius,
      BorderRadius.circular(32 * skala),
      reason: 'Karte „$name“ Radius 32',
    );
    expect(kasten.padding, isA<EdgeInsets>());
    final padding = kasten.padding! as EdgeInsets;
    expect(
      padding.top,
      closeTo(22 * skala, 0.01),
      reason: 'Karte „$name“ 22 oben',
    );
    expect(
      padding.left,
      closeTo(30 * skala, 0.01),
      reason: 'Karte „$name“ 30 links',
    );
    final schatten = deko.boxShadow ?? const <BoxShadow>[];
    if (aktuell) {
      expect(
        schatten.any(
          (s) =>
              s.color == BilderbuchFarben.gelb &&
              s.spreadRadius == 6 * skala &&
              s.offset == Offset.zero,
        ),
        isTrue,
        reason:
            'Aktuelle Karte „$name“: Gelb-Ring 6 (box-shadow 0 0 0 6px var(--gelb))',
      );
      expect(
        schatten.any(
          (s) =>
              s.color == BilderbuchFarben.gelbDunkel &&
              s.offset == Offset(0, 6 * skala) &&
              s.spreadRadius == 6 * skala,
        ),
        isTrue,
        reason:
            'Aktuelle Karte „$name“: Gelb-Dunkel-Unterrand 6/6 (0 6px 0 6px var(--gelb-d))',
      );
      expect(
        schatten.any(
          (s) =>
              s.color == BilderbuchFarben.karteSchatten &&
              s.offset.dy == 18 * skala &&
              s.blurRadius == 34 * skala,
        ),
        isTrue,
        reason: 'Aktuelle Karte „$name“: weicher Schatten 18/34 (Tinte 25 %)',
      );
      expect(
        schatten.last.color,
        BilderbuchFarben.gelb,
        reason:
            'Der Gelb-Ring liegt zuoberst (wie im Entwurf der erste Schatten)',
      );
      expect(
        find.descendant(of: k, matching: find.byType(Opacity)),
        findsNothing,
        reason: 'Aktuelle Karte „$name“ voll deckend',
      );
    } else {
      expect(
        schatten.any(
          (s) => s.color == BilderbuchFarben.kartenRand && s.offset.dy == 6,
        ),
        isTrue,
        reason: 'Karte „$name“: Unterrand 6 in #DCD5F7 (.karte)',
      );
      expect(
        schatten.any((s) => s.color == BilderbuchFarben.gelb),
        isFalse,
        reason: 'Nur die aktuelle Liga trägt den Gelb-Ring',
      );
    }
    if (gesperrt) {
      final deckkraft = find.descendant(of: k, matching: find.byType(Opacity));
      expect(
        deckkraft,
        findsOneWidget,
        reason: 'Gesperrte Karte „$name“ mit 60 % Deckkraft (opacity:.6)',
      );
      expect(tester.widget<Opacity>(deckkraft).opacity, 0.6);
      expect(
        find.descendant(of: k, matching: find.byType(ColorFiltered)),
        findsOneWidget,
        reason:
            'Gesperrte Karte „$name“: Medaille in Graustufen (grayscale(1))',
      );
    } else {
      expect(
        find.descendant(of: k, matching: find.byType(Opacity)),
        findsNothing,
        reason: 'Karte „$name“ voll deckend',
      );
      expect(
        find.descendant(of: k, matching: find.byType(ColorFiltered)),
        findsNothing,
        reason: 'Karte „$name“: Medaille in Farbe',
      );
    }
    // Sichtbar: die Karte ist weiß; die gesperrte Karte lässt mit 60 %
    // Deckkraft die Arena durchscheinen – sie ist nicht deckend weiß (die
    // oberste, Gold, liegt immer über dem Lila der Arena: klar getönt).
    final kartenPixel = await farbeAmPunkt(
      tester,
      Offset(r.left + 20, r.center.dy),
    );
    if (!gesperrt) {
      expect(
        istFarbe(kartenPixel, BilderbuchFarben.karte),
        isTrue,
        reason:
            'Karte „$name“ (weiß) bei Offset(${r.left + 20}, ${r.center.dy}) zeigt $kartenPixel, erwartet ${BilderbuchFarben.karte} (Entwurf 08).',
      );
    } else {
      expect(
        farbAbstand(kartenPixel, BilderbuchFarben.karte),
        index == DuellLiga.anzahl - 1 ? greaterThan(30) : greaterThan(5),
        reason:
            'Gesperrte Karte „$name“ bei Offset(${r.left + 20}, ${r.center.dy}) zeigt $kartenPixel – '
            'mit opacity:.6 scheint die Arena durch, die Karte ist nicht deckend weiß (Entwurf 08).',
      );
    }
    if (aktuell) {
      // Sichtbar: der Gelb-Ring rund um die Karte, unten mit Gelb-Dunkel-
      // Unterrand (der Ring liegt oben auf, Gelb-Dunkel schaut 6 darunter hervor).
      await erwerteRing(tester, r, skala, name);
    }

    // Medaille der Liga aus assets/ui/ – 110 breit in der aktuellen Liga,
    // sonst 90 (Bild 512 × 640), 30 vom linken Kartenrand, senkrecht mittig.
    expect(
      medaille(index),
      findsOneWidget,
      reason: 'Medaille der Liga „$name“ (liga-urkunde-$index)',
    );
    expect(
      bilderIn(medaille(index), LigaBadge.medaille(liga)),
      findsOneWidget,
      reason:
          'Karte „$name“ zeigt die Medaille ${LigaBadge.medaille(liga)} aus assets/ui/',
    );
    final m = tester.getRect(medaille(index));
    final mBreite = (aktuell ? 110 : 90) * skala;
    expect(
      m.width,
      closeTo(mBreite, 1),
      reason: 'Medaille „$name“ ${aktuell ? 110 : 90} breit',
    );
    expect(
      m.height,
      closeTo(mBreite * 640 / 512, 1),
      reason: 'Medaille „$name“ im Bildverhältnis 512 × 640',
    );
    expect(
      m.left - r.left,
      closeTo(30 * skala, 1),
      reason: 'Medaille „$name“ 30 vom linken Kartenrand',
    );
    expect(
      m.center.dy,
      closeTo(r.center.dy, 1.5),
      reason: 'Medaille „$name“ senkrecht mittig (align-items:center)',
    );
    expect(
      m.top,
      greaterThanOrEqualTo(r.top + 22 * skala - 1),
      reason: 'Medaille „$name“ innerhalb der Karte',
    );
    expect(
      tester
          .widget<Image>(bilderIn(medaille(index), LigaBadge.medaille(liga)))
          .fit,
      BoxFit.contain,
      reason: 'Medaille nie verzerren (Konvention)',
    );

    // Name 24 rechts der Medaille: Fredoka 700/38 (aktuell) bzw. 32 Tinte.
    final nameText = find.descendant(of: k, matching: find.text(name));
    expect(nameText, findsOneWidget, reason: 'Name „$name“ in der Karte');
    pruefeSchrift(
      tester,
      nameText,
      was: 'Name „$name“',
      familie: 'Fredoka',
      gewicht: FontWeight.w700,
      groesse: aktuell ? 38 : 32,
      skala: skala,
      farbe: BilderbuchFarben.ink,
    );
    final n = tester.getRect(nameText);
    expect(
      n.left - m.right,
      closeTo(24 * skala, 1),
      reason: '24 zwischen Medaille und Name',
    );
    expect(
      n.top,
      greaterThanOrEqualTo(r.top + 22 * skala - 1),
      reason: 'Name innerhalb der Karte',
    );
    expect(
      n.bottom,
      lessThanOrEqualTo(r.bottom - 22 * skala + 1),
      reason: 'Name innerhalb der Karte',
    );

    // Status unter dem Namen.
    final status = find.descendant(
      of: k,
      matching: find.byKey(LigaKeys.status),
    );
    expect(
      status,
      findsOneWidget,
      reason: 'Status der Karte „$name“ (liga-status)',
    );
    if (aktuell) {
      // Sieg-Kreise: drei Kreise 44 mit Lücke 8, 10 unter dem Namen; die
      // errungenen in Mint mit weißem Haken 24, die fehlenden in Lila-Hell;
      // „Siege“ 8 daneben in Nunito 800/22 Tinte 2.
      final kreise = find.descendant(of: k, matching: find.byType(SiegKreise));
      expect(
        kreise,
        findsOneWidget,
        reason: 'Sieg-Kreise der aktuellen Liga „$name“',
      );
      expect(
        tester.widget<SiegKreise>(kreise).siege,
        siege,
        reason: '„$name“ zählt $siege errungene Siege',
      );
      expect(
        tester.widget<SiegKreise>(kreise).von,
        DuellLiga.siegeBisAufstieg,
        reason: 'Drei Siege bis zum Aufstieg',
      );
      final kreisContainer = find.descendant(
        of: kreise,
        matching: find.byWidgetPredicate((w) {
          if (w is! Container) return false;
          final d = w.decoration;
          return d is BoxDecoration && d.shape == BoxShape.circle;
        }),
      );
      expect(kreisContainer, findsNWidgets(3), reason: 'Drei Sieg-Kreise');
      final kreisFarben = tester
          .widgetList<Container>(kreisContainer)
          .map((c) => (c.decoration as BoxDecoration).color)
          .toList();
      expect(
        kreisFarben,
        [
          for (var i = 0; i < 3; i++)
            i < siege ? BilderbuchFarben.mint : BilderbuchFarben.lilaHell,
        ],
        reason:
            'Sieg-Kreise „$name“: $siege in Mint, ${3 - siege} in Lila-Hell #EDE8FF',
      );
      final haken = find.descendant(
        of: kreise,
        matching: find.byIcon(Icons.check),
      );
      expect(
        haken,
        findsNWidgets(siege),
        reason: '„$name“: $siege weiße Haken in den errungenen Kreisen',
      );
      for (final e in haken.evaluate()) {
        final icon = e.widget as Icon;
        expect(icon.color, BilderbuchFarben.karte, reason: 'Haken weiß');
        expect(icon.size, closeTo(24 * skala, 0.01), reason: 'Haken 24');
      }
      final kreisRects = [
        for (var i = 0; i < 3; i++) tester.getRect(kreisContainer.at(i)),
      ];
      for (final kr in kreisRects) {
        expect(
          kr.width,
          closeTo(44 * skala, 0.5),
          reason: 'Sieg-Kreis 44 breit',
        );
        expect(
          kr.height,
          closeTo(44 * skala, 0.5),
          reason: 'Sieg-Kreis 44 hoch',
        );
      }
      expect(
        kreisRects[1].left - kreisRects[0].right,
        closeTo(8 * skala, 0.5),
        reason: '8 zwischen den Sieg-Kreisen',
      );
      expect(
        kreisRects[0].left,
        closeTo(n.left, 1),
        reason: 'Sieg-Kreise bündig mit dem Namen',
      );
      expect(
        kreisRects[0].top - n.bottom,
        closeTo(10 * skala, 1.5),
        reason: 'Sieg-Kreise 10 unter dem Namen',
      );
      final siegeText = find.descendant(
        of: kreise,
        matching: find.text(LigaTexte.siege),
      );
      expect(siegeText, findsOneWidget, reason: '„Siege“ neben den Kreisen');
      pruefeSchrift(
        tester,
        siegeText,
        was: '„Siege“',
        familie: 'Nunito',
        gewicht: FontWeight.w800,
        groesse: 22,
        skala: skala,
        farbe: BilderbuchFarben.ink2,
      );
      expect(
        tester.getRect(siegeText).left - kreisRects[2].right,
        closeTo(8 * skala, 1),
        reason: '„Siege“ 8 rechts vom dritten Kreis',
      );
      // Sichtbar am Bild: Kreisfarbe (beim Mint-Kreis neben dem Haken).
      for (var i = 0; i < 3; i++) {
        await erwarteFarbe(
          tester,
          Offset(kreisRects[i].right - 5 * skala, kreisRects[i].center.dy),
          kreisFarben[i]!,
          was: 'Sieg-Kreis ${i + 1} der Liga „$name“',
        );
      }
      expect(
        find.descendant(of: k, matching: find.text(LigaTexte.geschafft)),
        findsNothing,
      );
      expect(
        find.descendant(of: k, matching: find.text(LigaTexte.gesperrt)),
        findsNothing,
      );
    } else {
      // „Urkunde geschafft!“ (Mint-Dunkel) bzw. „Noch gesperrt“ (Tinte 2),
      // Nunito 800/22, 6 unter dem Namen; keine Kreise, kein Knopf.
      final text = geschafft ? LigaTexte.geschafft : LigaTexte.gesperrt;
      final statusText = find.descendant(of: k, matching: find.text(text));
      expect(statusText, findsOneWidget, reason: 'Karte „$name“ zeigt „$text“');
      pruefeSchrift(
        tester,
        statusText,
        was: 'Status „$text“',
        familie: 'Nunito',
        gewicht: FontWeight.w800,
        groesse: 22,
        skala: skala,
        farbe: geschafft ? BilderbuchFarben.mintDunkel : BilderbuchFarben.ink2,
      );
      expect(
        tester.getRect(statusText).left,
        closeTo(n.left, 1),
        reason: 'Status bündig mit dem Namen',
      );
      expect(
        tester.getRect(statusText).top - n.bottom,
        closeTo(6 * skala, 1.5),
        reason: 'Status 6 unter dem Namen',
      );
      expect(
        find.descendant(of: k, matching: find.byType(SiegKreise)),
        findsNothing,
        reason: 'Nur die aktuelle Liga zählt Siege',
      );
      expect(
        find.descendant(of: k, matching: find.byType(BonbonKnopf)),
        findsNothing,
        reason: 'Nur die aktuelle Liga hat „Spielen“',
      );
    }

    // Knopf „Spielen“ nur in der aktuellen Liga: 84 hoch (Touch nie unter
    // 72), 30 vom rechten Kartenrand, senkrecht mittig; Mint mit 8 dp
    // Mint-Dunkel-Unterrand; „Spielen“ in Fredoka 700/30 Weiß, 30 innen.
    if (aktuell) {
      expect(
        spielen(),
        findsOneWidget,
        reason: 'Knopf „Spielen“ (liga-spielen)',
      );
      expect(
        spielenTouch().hitTestable(),
        findsOneWidget,
        reason: 'Touch-Fläche „Spielen“ (touch-liga-spielen)',
      );
      final b = tester.getRect(spielenTouch());
      final bHoehe = BilderbuchSkala.touchMit(
        skala,
        BilderbuchMasse.ligenKnopfHoehe,
      );
      expect(
        b.height,
        closeTo(bHoehe, 1),
        reason: '„Spielen“ 84 hoch (nie unter 72)',
      );
      expect(
        b.width,
        greaterThanOrEqualTo(72),
        reason: '„Spielen“ mindestens 72 breit: $b',
      );
      expect(
        r.right - b.right,
        closeTo(30 * skala, 1),
        reason: '„Spielen“ 30 vom rechten Kartenrand',
      );
      expect(
        b.center.dy,
        closeTo(r.center.dy, 1.5),
        reason: '„Spielen“ senkrecht mittig (align-items:center)',
      );
      final bKasten = tester.widget<Container>(spielenTouch());
      final bDeko = bKasten.decoration as BoxDecoration;
      expect(
        bDeko.color,
        BilderbuchFarben.mint,
        reason: '„Spielen“ in Mint (.btn)',
      );
      expect(
        bDeko.borderRadius,
        BorderRadius.circular(bHoehe / 2),
        reason: '„Spielen“ als Pille',
      );
      expect(
        bDeko.boxShadow!.first.color,
        BilderbuchFarben.mintDunkel,
        reason: 'Unterrand „Spielen“ Mint-Dunkel',
      );
      expect(
        bDeko.boxShadow!.first.offset.dy,
        greaterThanOrEqualTo(8 * skala - 0.01),
        reason: 'Unterrand „Spielen“ mindestens 8 dp (skaliert)',
      );
      final labelText = find.descendant(
        of: spielen(),
        matching: find.text(LigaTexte.spielen),
      );
      expect(labelText, findsOneWidget);
      pruefeSchrift(
        tester,
        labelText,
        was: '„Spielen“',
        familie: 'Fredoka',
        gewicht: FontWeight.w700,
        groesse: 30,
        skala: skala,
        farbe: BilderbuchFarben.karte,
      );
      expect(
        tester.getRect(labelText).left - b.left,
        closeTo(30 * skala, 1),
        reason: '„Spielen“ 30 innen',
      );
      expect(
        tester.getRect(labelText).right,
        lessThanOrEqualTo(b.right),
        reason: '„Spielen“ vollständig im Knopf',
      );
      await erwarteFarbe(
        tester,
        Offset(b.left + 12, b.center.dy),
        BilderbuchFarben.mint,
        was: '„Spielen“ (Mint)',
      );
      // Der weiche Mint-Schein des Knopfs (30 %) liegt über dem Unterrand und
      // hellt ihn etwas auf – Toleranz 20 wie beim Serie-Badge (AP7).
      await erwarteFarbe(
        tester,
        Offset(b.center.dx, b.bottom + 4 * skala),
        BilderbuchFarben.mintDunkel,
        was: 'Unterrand „Spielen“ (Mint-Dunkel)',
        toleranz: 20,
      );
    } else {
      expect(
        find.descendant(of: k, matching: find.byKey(LigaKeys.spielen)),
        findsNothing,
        reason: 'Nur die aktuelle Liga hat „Spielen“',
      );
    }
  }

  /// Prüft den sichtbaren Liga-Screen gegen den Entwurf 08_ligen – mit der
  /// aktuellen Liga [liga] (Index 0 = Holz … 3 = Gold), ihren [siege]n
  /// (0 … 3) und den [urkunden] (aufsteigend freigeschaltet): Aufbau von
  /// oben nach unten (Kopfleiste, Funki, vier Karten Gold → Holz, Wizzys
  /// Sprechblase), Texte, Schriften, Grafiken aus assets/ui/ auf ihren
  /// Entwurfs-Plätzen, sichtbare Farben – nichts überlappt, alles
  /// vollständig auf dem Bildschirm, kein Überlauf.
  Future<void> pruefeLigen(
    WidgetTester tester, {
    required Size groesse,
    required int liga,
    required int siege,
    required int urkunden,
  }) async {
    final mass = '${groesse.width.toInt()}×${groesse.height.toInt()} dp';
    expect(
      tester.takeException(),
      isNull,
      reason: 'Bei $mass darf nichts überlaufen (RenderFlex-Overflow o. ä.).',
    );
    final skala = BilderbuchSkala.fuer(groesse);
    final breite = groesse.width;
    final hoehe = groesse.height;
    final rund = BilderbuchSkala.touchMit(skala, BilderbuchMasse.rund);

    expect(
      ligen(),
      findsOneWidget,
      reason: 'Die Liga-Übersicht (08_ligen) ist offen.',
    );
    expect(
      duell(),
      findsOneWidget,
      reason: 'Das Duell bleibt hinter der Liga-Übersicht stehen.',
    );
    expect(find.byType(HomeScreen, skipOffstage: false), findsOneWidget);
    expect(find.byKey(homeDuell).hitTestable(), findsNothing);
    expect(
      find.text('Ligen & Urkunden'),
      findsNothing,
      reason: 'Der bisherige Titel ist dem Entwurf 08 („Ligen“) gewichen',
    );
    expect(find.text('Urkunde gesammelt'), findsNothing);
    expect(find.textContaining('bis zum Aufstieg'), findsNothing);

    // Hintergrund: Arena `bg_arena`.
    expect(
      bilderIn(ligen(), BilderbuchAssets.bgArena),
      findsOneWidget,
      reason: 'Hintergrund bg_arena (Entwurf 08)',
    );

    // Kopfleiste: Zurück-Knopf 72 bei 28/28, Chevron in Lila-Dunkel, weiß;
    // Titel „Ligen“ in Fredoka 700/40 Weiß 14 rechts davon; keine Zähler-
    // Pillen; Lautsprecher 72 rechts.
    final kopf = inLigen(find.byType(Kopfleiste));
    expect(kopf, findsOneWidget, reason: 'Kopfleiste der Ligen');
    final kopfRect = tester.getRect(kopf);
    expect(
      find.descendant(of: kopf, matching: find.byType(ZaehlerPille)),
      findsNothing,
      reason: '08_ligen zeigt weder Stern- noch Münz-Pille',
    );
    expect(
      zurueckKnopf().hitTestable(),
      findsOneWidget,
      reason: 'Zurück-Knopf der Kopfleiste',
    );
    final zurueckRect = tester.getRect(zurueckKnopf());
    expect(zurueckRect.left, closeTo(28 * skala, 1));
    expect(zurueckRect.top, closeTo(28 * skala, 1));
    expect(zurueckRect.size, Size(rund, rund));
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
      reason: 'Chevron in Lila-Dunkel (Entwurf ICO_BACK)',
    );
    await erwarteFarbe(
      tester,
      Offset(zurueckRect.left + 10, zurueckRect.center.dy),
      BilderbuchFarben.karte,
      was: 'Zurück-Knopf (weißer Kreis)',
    );

    final titel = inLigen(find.text(LigaTexte.titel));
    expect(titel.hitTestable(), findsOneWidget, reason: 'Titel „Ligen“');
    pruefeSchrift(
      tester,
      titel,
      was: 'Titel „Ligen“',
      familie: 'Fredoka',
      gewicht: FontWeight.w700,
      groesse: 40,
      skala: skala,
      farbe: BilderbuchFarben.karte,
    );
    final titelRect = tester.getRect(titel);
    expect(
      titelRect.left - zurueckRect.right,
      closeTo(14 * skala, 1),
      reason: 'Titel 14 rechts vom Zurück-Knopf (.top gap:14px)',
    );
    expect(
      titelRect.center.dy,
      closeTo(zurueckRect.center.dy, 2),
      reason: 'Titel auf der Höhe des Zurück-Knopfs',
    );
    // Sichtbar: weiße Buchstaben auf der Arena (Raster über dem Wort – der
    // Titel füllt als Expanded die Breite bis zum Lautsprecher, das Wort
    // „Ligen“ in Fredoka 700/40 steht in den ersten ~100 dp).
    final titelRaster = <Offset>[
      for (var ix = 1; ix <= 20; ix++)
        for (var iy = 1; iy <= 6; iy++)
          Offset(
            titelRect.left + 100 * skala * ix / 21,
            titelRect.top + titelRect.height * iy / 7,
          ),
    ];
    final titelFarben = await farbenAnPunkten(tester, titelRaster);
    expect(
      titelFarben
          .where((c) => istFarbe(c, BilderbuchFarben.karte, toleranz: 40))
          .length,
      greaterThanOrEqualTo(14),
      reason:
          'Der Titel „Ligen“ ist weiß auf der Arena zu sehen – ${titelFarben.where((c) => istFarbe(c, BilderbuchFarben.karte, toleranz: 40)).length} von ${titelFarben.length} Rasterpunkten weiß',
    );

    expect(
      tonKnopf().hitTestable(),
      findsOneWidget,
      reason: 'Lautsprecher-Knopf der Kopfleiste',
    );
    final tonRect = tester.getRect(tonKnopf());
    expect(tonRect.size, Size(rund, rund));
    expect(tonRect.right, closeTo(breite - 28 * skala, 1));
    expect(tonRect.top, closeTo(28 * skala, 1));
    expect(
      find.descendant(of: tonKnopf(), matching: find.byIcon(Icons.volume_up)),
      findsOneWidget,
    );

    // Funki (`drache_freut`) 10 unter der Kopfleiste, 220 hoch, mittig.
    expect(
      funki(),
      findsOneWidget,
      reason: 'Funki über den Karten (liga-drache)',
    );
    final funkiRect = tester.getRect(funki());
    expect(
      bilderIn(funki(), BilderbuchAssets.dracheFreut),
      findsOneWidget,
      reason: 'Funki jubelt (`drache_freut`)',
    );
    expect(funkiRect.height, closeTo(220 * skala, 1), reason: 'Funki 220 hoch');
    expect(
      funkiRect.center.dx,
      closeTo(breite / 2, 1),
      reason: 'Funki mittig (justify-content:center)',
    );
    expect(
      funkiRect.top - kopfRect.bottom,
      closeTo(10 * skala, 1),
      reason: 'Funki 10 unter der Kopfleiste (margin-top:10px)',
    );
    expect(
      tester.widget<Image>(bilderIn(funki(), BilderbuchAssets.dracheFreut)).fit,
      BoxFit.contain,
      reason: 'Funki-Grafik nie verzerren (Konvention)',
    );
    // Sichtbar: Funkis grüner Körper (Raster über der Grafik).
    final raster = <Offset>[
      for (var ix = 1; ix <= 7; ix++)
        for (var iy = 1; iy <= 7; iy++)
          Offset(
            funkiRect.left + funkiRect.width * ix / 8,
            funkiRect.top + funkiRect.height * iy / 8,
          ),
    ];
    final rasterFarben = await farbenAnPunkten(tester, raster);
    expect(
      rasterFarben.where(istGruen).length,
      greaterThanOrEqualTo(6),
      reason:
          'Funki ist sichtbar (grüner Drache): nur ${rasterFarben.where(istGruen).length} von 49 Rasterpunkten grün',
    );

    // Vier Karten Gold → Silber → Bronze → Holz: 10 unter Funki, 40 außen,
    // 22 Lücke.
    final rechtecke = <int, Rect>{};
    for (var i = 0; i < 4; i++) {
      expect(
        karte(i).hitTestable(),
        findsOneWidget,
        reason:
            'Karte ${DuellLiga.fuerIndex(i).anzeigeName} (liga-karte-$i) im Bildschirm',
      );
      final r = tester.getRect(karte(i));
      rechtecke[i] = r;
      expect(
        r.left,
        closeTo(40 * skala, 1),
        reason: 'Karte $i 40 außen (padding:10px 40px)',
      );
      expect(
        r.right,
        closeTo(breite - 40 * skala, 1),
        reason: 'Karte $i 40 außen',
      );
    }
    expect(
      rechtecke[3]!.top - funkiRect.bottom,
      closeTo(10 * skala, 1),
      reason: 'Erste Karte (Gold) 10 unter Funki',
    );
    for (var i = 3; i > 0; i--) {
      expect(
        rechtecke[i - 1]!.top - rechtecke[i]!.bottom,
        closeTo(22 * skala, 1),
        reason:
            '22 zwischen ${DuellLiga.fuerIndex(i).anzeigeName} und ${DuellLiga.fuerIndex(i - 1).anzeigeName} (gap:22px)',
      );
    }
    // Der Gelb-Ring der aktuellen Karte (6 dp Gelb + 6 dp Gelb-Dunkel, rund
    // um die Karte) bleibt frei: Wizzys Zeile und die Sprechblase beginnen
    // erst darunter – im Entwurf mit 20 px Abstand unter dem Ring.
    final ringUnten = rechtecke[liga]!.bottom + 12 * skala;
    final blaseFrueh = tester.getRect(sprechblase());
    final wizzyFrueh = tester.getRect(
      bilderIn(ligen(), BilderbuchAssets.wizzy),
    );
    expect(
      blaseFrueh.top,
      greaterThanOrEqualTo(ringUnten - 0.5),
      reason:
          'Die Sprechblase überdeckt den Gelb-Ring der aktuellen Karte '
          '(${DuellLiga.fuerIndex(liga).anzeigeName}): Ring bis $ringUnten, '
          'Blase ab ${blaseFrueh.top} (Entwurf: Abstand unter dem Ring)',
    );
    expect(
      wizzyFrueh.top,
      greaterThanOrEqualTo(ringUnten - 0.5),
      reason:
          'Wizzy überdeckt den Gelb-Ring der aktuellen Karte '
          '(Ring bis $ringUnten, Wizzy ab ${wizzyFrueh.top})',
    );
    for (var i = 0; i < 4; i++) {
      expect(
        find.descendant(
          of: karte(i),
          matching: find.text(DuellLiga.fuerIndex(i).anzeigeName),
        ),
        findsOneWidget,
        reason: 'Karte $i heißt „${DuellLiga.fuerIndex(i).anzeigeName}“',
      );
      await pruefeKarte(
        tester,
        index: i,
        aktuell: i == liga,
        geschafft: i < liga,
        siege: i == liga ? siege : 0,
        skala: skala,
      );
    }
    // Der Entwurf zeigt die höchste Liga oben.
    expect(
      rechtecke[3]!.top,
      lessThan(rechtecke[0]!.top),
      reason: 'Gold oben, Holz unten',
    );
    expect(
      find.byKey(LigaKeys.spielen),
      findsOneWidget,
      reason: 'Genau ein Knopf „Spielen“ (aktuelle Liga)',
    );

    // Sichtbar: gesperrte Medaille in Graustufen, geschaffte in Farbe –
    // das Band der Medaille (oben, im Entwurf bei allen Medaillen Lila-
    // Blau, in der gesperrten Karte grau) gilt als Messpunkt: Sättigung der
    // drei farbstärksten Punkte eines Rasters über dem oberen Fünftel.
    final saettigungen = <int, double>{};
    for (var i = 0; i < 4; i++) {
      final m = tester.getRect(medaille(i));
      final punkte = <Offset>[
        for (var ix = 1; ix <= 7; ix++)
          for (var iy = 1; iy <= 4; iy++)
            Offset(m.left + m.width * ix / 8, m.top + m.height * 0.22 * iy / 5),
      ];
      final farben = await farbenAnPunkten(tester, punkte);
      final top = farben.map(saettigung).toList()
        ..sort((a, b) => b.compareTo(a));
      saettigungen[i] = top.take(3).reduce((a, b) => a + b) / 3;
    }
    for (var i = 0; i < 4; i++) {
      if (i > liga) {
        expect(
          saettigungen[i]!,
          lessThan(0.45),
          reason:
              'Medaille der gesperrten Liga „${DuellLiga.fuerIndex(i).anzeigeName}“ ist grau (grayscale(1)): Sättigung ${saettigungen[i]}',
        );
      } else {
        expect(
          saettigungen[i]!,
          greaterThan(0.5),
          reason:
              'Medaille der Liga „${DuellLiga.fuerIndex(i).anzeigeName}“ zeigt Farbe: Sättigung ${saettigungen[i]}',
        );
      }
    }

    // Wizzys Sprechblase unten: Wizzy 140 hoch, 34 außen, 50 über dem
    // unteren Rand; weiße Blase (Radius 28) mit dem Satz in Nunito 800/26
    // Tinte und dem Lautsprecher-Kreis 56 in Lila-Hell.
    expect(
      find.descendant(of: ligen(), matching: find.byType(WizzySprechblase)),
      findsOneWidget,
      reason: 'Wizzys Sprechblase',
    );
    final wizzy = bilderIn(ligen(), BilderbuchAssets.wizzy);
    expect(wizzy, findsOneWidget, reason: 'Wizzy links der Blase (wizzy.png)');
    final wRect = tester.getRect(wizzy);
    expect(wRect.height, closeTo(140 * skala, 1), reason: 'Wizzy 140 hoch');
    expect(
      wRect.left,
      closeTo(34 * skala, 1),
      reason: 'Wizzy 34 außen (padding:0 34px)',
    );
    expect(
      wRect.bottom,
      closeTo(hoehe - 50 * skala, 1),
      reason: 'Wizzy-Zeile 50 über dem unteren Rand',
    );
    expect(
      sprechblase(),
      findsOneWidget,
      reason: 'Sprechblase (liga-sprechblase)',
    );
    expect(
      sprechblaseTouch().hitTestable(),
      findsOneWidget,
      reason: 'Touch-Fläche der Sprechblase (touch-sprechblase)',
    );
    final sRect = tester.getRect(sprechblase());
    expect(
      sRect.left,
      greaterThanOrEqualTo(wRect.right),
      reason: 'Wizzy links, Blase rechts',
    );
    expect(
      sRect.bottom,
      lessThanOrEqualTo(hoehe - 50 * skala + 0.5),
      reason: 'Blase über der Wizzy-Zeile-Unterkante',
    );
    expect(
      sRect.top,
      greaterThanOrEqualTo(rechtecke[0]!.bottom),
      reason: 'Blase unter der letzten Karte (Holz)',
    );
    // Der Gelb-Ring der aktuellen Karte bleibt frei (oben bereits geprüft:
    // Blase und Wizzy beginnen unter dem Ring).
    expect(
      sRect.right,
      lessThanOrEqualTo(breite - 34 * skala + 0.5),
      reason: 'Blase 34 vom rechten Rand',
    );
    final satz = find.descendant(
      of: sprechblase(),
      matching: find.byType(Text),
    );
    expect(satz, findsOneWidget, reason: 'Wizzys Satz in der Blase');
    expect(
      tester.widget<Text>(satz).data,
      wizzySatz(liga: liga, siege: siege),
      reason: 'Wizzy zählt die Siege bis zur Urkunde der aktuellen Liga',
    );
    pruefeSchrift(
      tester,
      satz,
      was: 'Wizzys Satz',
      familie: 'Nunito',
      gewicht: FontWeight.w800,
      groesse: 26,
      skala: skala,
      farbe: BilderbuchFarben.ink,
    );
    final sKasten = tester.widget<Container>(
      find
          .descendant(of: sprechblase(), matching: find.byType(Container))
          .first,
    );
    final sDeko = sKasten.decoration as BoxDecoration;
    expect(sDeko.color, BilderbuchFarben.karte, reason: 'Blase weiß (.blase)');
    expect(
      sDeko.borderRadius,
      BorderRadius.circular(28 * skala),
      reason: 'Blase Radius 28',
    );
    expect(
      sDeko.boxShadow!.any((s) => s.color == BilderbuchFarben.kartenRand),
      isTrue,
      reason: 'Unterrand der Blase #DCD5F7',
    );
    final laut = find.descendant(
      of: sprechblase(),
      matching: find.byIcon(Icons.volume_up),
    );
    expect(laut, findsOneWidget, reason: 'Lautsprecher im Kreis');
    final lautIcon = tester.widget<Icon>(laut);
    expect(
      lautIcon.color,
      BilderbuchFarben.lila,
      reason: 'Lautsprecher in Lila (ICO_SPK_L)',
    );
    expect(lautIcon.size, closeTo(30 * skala, 0.01), reason: 'Lautsprecher 30');
    final lautKreis = find
        .ancestor(of: laut, matching: find.byType(Container))
        .first;
    final lkRect = tester.getRect(lautKreis);
    expect(
      lkRect.size,
      Size(56 * skala, 56 * skala),
      reason: 'Lautsprecher-Kreis 56',
    );
    expect(
      (tester.widget<Container>(lautKreis).decoration as BoxDecoration).color,
      BilderbuchFarben.lilaHell,
      reason: 'Lautsprecher-Kreis in Lila-Hell (.laut)',
    );
    expect(
      sRect.right - lkRect.right,
      closeTo(26 * skala, 1),
      reason:
          'Lautsprecher-Kreis 26 vom rechten Blasenrand (padding 20px 26px)',
    );
    expect(
      lkRect.center.dy,
      closeTo(sRect.center.dy, 1.5),
      reason: 'Lautsprecher-Kreis senkrecht mittig',
    );
    await erwarteFarbe(
      tester,
      Offset(sRect.left + 30 * skala, sRect.top + 4 * skala),
      BilderbuchFarben.karte,
      was: 'Sprechblase (weiß)',
    );
    await erwarteFarbe(
      tester,
      Offset(lkRect.center.dx, lkRect.bottom - 5 * skala),
      BilderbuchFarben.lilaHell,
      was: 'Lautsprecher-Kreis (Lila-Hell)',
    );

    // Aufbau von oben nach unten: Kopfleiste, Funki, Karten, Blase – nichts
    // überlappt, alles vollständig auf dem Bildschirm.
    for (final (name, r) in <(String, Rect)>[
      ('Zurück-Knopf', zurueckRect),
      ('Titel „Ligen“', titelRect),
      ('Lautsprecher-Knopf', tonRect),
      ('Funki', funkiRect),
      ('Karte Gold', rechtecke[3]!),
      ('Karte Silber', rechtecke[2]!),
      ('Karte Bronze', rechtecke[1]!),
      ('Karte Holz', rechtecke[0]!),
      ('Wizzy', wRect),
      ('Sprechblase', sRect),
    ]) {
      expect(
        r.left,
        greaterThanOrEqualTo(-0.5),
        reason: '$name beginnt am Bildschirm',
      );
      expect(
        r.right,
        lessThanOrEqualTo(breite + 0.5),
        reason: '$name endet am Bildschirmrand',
      );
      expect(
        r.top,
        greaterThanOrEqualTo(-0.5),
        reason: '$name beginnt am Bildschirm',
      );
      expect(
        r.bottom,
        lessThanOrEqualTo(hoehe + 0.5),
        reason: '$name ist vollständig sichtbar',
      );
    }
    expect(
      titelRect.right,
      lessThanOrEqualTo(tonRect.left),
      reason: 'Titel vor dem Lautsprecher',
    );
    expect(
      funkiRect.top,
      greaterThanOrEqualTo(kopfRect.bottom - 1),
      reason: 'Funki unter der Kopfleiste',
    );
    expect(
      rechtecke[3]!.top,
      greaterThanOrEqualTo(funkiRect.bottom - 1),
      reason: 'Karten unter Funki',
    );
    for (var i = 3; i > 0; i--) {
      expect(
        rechtecke[i - 1]!.top,
        greaterThanOrEqualTo(rechtecke[i]!.bottom - 1),
        reason: 'Karten untereinander',
      );
    }
    expect(
      sRect.top,
      greaterThanOrEqualTo(rechtecke[0]!.bottom - 1),
      reason: 'Blase unter den Karten',
    );
    expect(
      wRect.top,
      greaterThanOrEqualTo(rechtecke[0]!.bottom - 1),
      reason: 'Wizzy unter den Karten',
    );
    expect(
      tester.takeException(),
      isNull,
      reason: 'Bei $mass darf nichts überlaufen',
    );
  }

  /// Alle tappbaren Flächen der Ligen (InkWell, GestureDetector, Knöpfe)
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
      for (final element in inLigen(find.byType(typ)).evaluate()) {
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
    final r = tester.getRect(ziel);
    expect(
      r.left,
      greaterThanOrEqualTo(0),
      reason: '$wann: $name am Bildschirm',
    );
    expect(
      r.top,
      greaterThanOrEqualTo(0),
      reason: '$wann: $name am Bildschirm',
    );
    expect(
      r.right,
      lessThanOrEqualTo(
        tester.view.physicalSize.width / tester.view.devicePixelRatio,
      ),
      reason: '$wann: $name am Bildschirm',
    );
    expect(
      r.bottom,
      lessThanOrEqualTo(
        tester.view.physicalSize.height / tester.view.devicePixelRatio,
      ),
      reason: '$wann: $name am Bildschirm',
    );
  }

  /// Auch die tatsächlich tappbare Fläche (InkWell) unter [ziel] füllt das
  /// Touch-Ziel – nicht nur sein Container.
  void pruefeInkFlaeche(
    WidgetTester tester,
    Finder ziel,
    String wann,
    String name,
  ) {
    final ink = find.descendant(of: ziel, matching: find.byType(InkWell));
    expect(ink, findsOneWidget, reason: '$wann: Ink-Fläche unter $name');
    final size = tester.getSize(ink);
    expect(
      size.width,
      greaterThanOrEqualTo(72),
      reason: '$wann: tappbare Fläche $name zu schmal: $size',
    );
    expect(
      size.height,
      greaterThanOrEqualTo(72),
      reason: '$wann: tappbare Fläche $name zu klein: $size',
    );
    final r = tester.getRect(ink);
    expect(
      r.top,
      closeTo(tester.getRect(ziel).top, 0.5),
      reason: '$wann: Ink-Fläche $name beginnt oben im Ziel',
    );
    expect(
      r.bottom,
      closeTo(tester.getRect(ziel).bottom, 0.5),
      reason: '$wann: Ink-Fläche $name endet unten im Ziel',
    );
  }

  /// Jede weitere tappbare Fläche der Ligen ist mindestens 72 dp breit und
  /// hoch.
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

  /// Touch-Ziele der Ligen: Zurück-Knopf, Lautsprecher, „Spielen“ und die
  /// Sprechblase – Container und Ink-Fläche – plus jede weiteren Fläche.
  void pruefeTouchZiele(WidgetTester tester, String wann) {
    pruefeZiel(tester, zurueckKnopf(), wann, 'touch-zurueck');
    pruefeInkFlaeche(tester, zurueckKnopf(), wann, 'touch-zurueck');
    pruefeZiel(tester, tonKnopf(), wann, 'touch-ton');
    pruefeInkFlaeche(tester, tonKnopf(), wann, 'touch-ton');
    pruefeZiel(tester, spielenTouch(), wann, 'touch-liga-spielen');
    pruefeInkFlaeche(tester, spielenTouch(), wann, 'touch-liga-spielen');
    pruefeZiel(tester, sprechblaseTouch(), wann, 'touch-sprechblase');
    pruefeInkFlaeche(tester, sprechblaseTouch(), wann, 'touch-sprechblase');
    pruefeAlleFlaechen(tester, wann);
  }

  /// Wartet, bis die Liga-Übersicht zugegangen ist (Seitenwechsel 300 ms).
  Future<void> warteBisLigenWeg(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      if (ligen().evaluate().isEmpty) break;
    }
    await tester.pump(const Duration(milliseconds: 300));
  }

  setUpAll(ladeBilderbuchSchriften);

  // ---- Kriterium 1: Öffnet sich gemäß Entwurf 08 mit Medaillen ----------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP8-1a: App starten → Karte „Rechen-Duell“ → Liga-Badge → Ligen 08 '
      'im frischen Zustand (Holz-Liga aktuell mit drei leeren Sieg-Kreisen '
      'und „Spielen“, Bronze/Silber/Gold grau gesperrt „Noch gesperrt“, '
      'Wizzy „Noch 3 Siege bis zur Holz-Urkunde!“) → „Spielen“ → Duell '
      'läuft weiter → wieder öffnen → Zurück-Knopf → Duell → Home '
      '($name dp, echte App)',
      (tester) async {
        await starteApp(tester, groesse);
        expect(ligen(), findsNothing);
        await oeffneDuell(tester);
        expect(
          tester
              .widget<Text>(
                find.descendant(
                  of: inDuell(key('duell-liga')),
                  matching: find.byType(Text),
                ),
              )
              .data,
          'Holz-Liga',
          reason: 'Das Liga-Badge des frischen Duells nennt die Holz-Liga',
        );
        final spruch = spruchVon(tester);

        await oeffneLigen(tester);
        // Bildschirmfoto für den Owner (kein Kriterium) – vor den Prüfungen,
        // damit das Bild auch bei einem abweichenden Stand entsteht.
        await bildschirmfoto(tester, 'ap8-ligen-start-$name');
        await pruefeLigen(
          tester,
          groesse: groesse,
          liga: 0,
          siege: 0,
          urkunden: 0,
        );
        // Pixel-Golden des frischen Zustands (projektweiter Standard: läuft
        // mit GOLDENS=1, Erzeugung mit `flutter test --dart-define=GOLDENS=1
        // --update-goldens test/abnahme/ap8_ligen_abnahme_test.dart`).
        if (goldensAn) {
          await expectLater(
            find.byType(LernolinoApp),
            matchesGoldenFile('goldens/ap8_ligen_start_$name.png'),
          );
        }

        // „Spielen“ führt zurück ins Duell; dieselbe Aufgabe bleibt gestellt.
        await tester.tap(spielenTouch().hitTestable());
        await warteBisLigenWeg(tester);
        expect(ligen(), findsNothing, reason: '„Spielen“ schließt die Ligen');
        expect(
          duell().hitTestable(),
          findsOneWidget,
          reason: '„Spielen“ führt zurück ins Duell',
        );
        expect(
          spruchVon(tester),
          spruch,
          reason: 'Dieselbe Aufgabe bleibt gestellt',
        );
        expect(tester.takeException(), isNull);

        // Wieder öffnen; der Zurück-Knopf führt zurück ins Duell.
        await oeffneLigen(tester);
        expect(tester.takeException(), isNull);
        await tester.tap(zurueckKnopf().hitTestable());
        await warteBisLigenWeg(tester);
        expect(
          ligen(),
          findsNothing,
          reason: 'Der Zurück-Knopf schließt die Ligen',
        );
        expect(
          duell().hitTestable(),
          findsOneWidget,
          reason: 'Zurück aus den Ligen: das Duell läuft weiter',
        );
        expect(
          spruchVon(tester),
          spruch,
          reason: 'Dieselbe Aufgabe bleibt gestellt',
        );

        // Der Zurück-Knopf des Duells führt zum Home-Screen.
        await tester.tap(inDuell(key('touch-zurueck')).hitTestable());
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          if (find.byKey(homeDuell).hitTestable().evaluate().isNotEmpty) break;
        }
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 400));
        erwarteHomeScreen(tester);
        expect(duell(), findsNothing, reason: 'Zurück schließt das Duell');
        expect(ligen(), findsNothing);
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP8-1b: Entwurfsstand (Silber-Liga mit zwei Siegen, Holz und Bronze '
      'geschafft): Karte „Rechen-Duell“ → Liga-Badge „Silber-Liga“ → Ligen 08 '
      'wie im Entwurf – Gold grau gesperrt, Silber mit Gelb-Ring, zwei Mint-'
      'Kreisen und „Spielen“, Bronze und Holz „Urkunde geschafft!“, Wizzy '
      '„Noch 1 Sieg bis zur Silber-Urkunde!“ ($name dp)',
      (tester) async {
        await starteApp(tester, groesse, fortschritt: entwurfsStand);
        await oeffneDuell(tester);
        expect(
          tester
              .widget<Text>(
                find.descendant(
                  of: inDuell(key('duell-liga')),
                  matching: find.byType(Text),
                ),
              )
              .data,
          'Silber-Liga',
          reason: 'Das Liga-Badge des Duells nennt die Silber-Liga (Fortschritt aus lib/progress)',
        );

        await oeffneLigen(tester);
        await bildschirmfoto(tester, 'ap8-ligen-entwurf-$name');
        await pruefeLigen(
          tester,
          groesse: groesse,
          liga: 2,
          siege: 2,
          urkunden: 2,
        );
        expect(
          find.descendant(
            of: karte(3),
            matching: find.text(LigaTexte.gesperrt),
          ),
          findsOneWidget,
          reason: 'Gold-Liga ist gesperrt',
        );
        expect(find.text(LigaTexte.gesperrt), findsOneWidget);
        expect(find.text(LigaTexte.geschafft), findsNWidgets(2));
        expect(
          find.descendant(of: karte(2), matching: find.byType(BonbonKnopf)),
          findsOneWidget,
          reason: '„Spielen“ in der Silber-Liga',
        );
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 1 (Ablauf): Ein gewonnenes Duell zeigt sich in den Ligen

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP8-1c: Duell gewinnen → „Fertig“ → Home → Karte „Rechen-Duell“ → '
      'Liga-Badge → Ligen 08: Holz-Liga zeigt einen Mint-Sieg-Kreis mit '
      'Haken, Wizzy „Noch 2 Siege bis zur Holz-Urkunde!“; „Spielen“ → '
      'frisches Duell ($name dp)',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffneDuell(tester);
        await spieleBisRundenende(tester);
        expect(
          find.text('Duell gewonnen!'),
          findsOneWidget,
          reason: 'Das Kind gewinnt das Duell (fünf Sterne)',
        );
        expect(tester.takeException(), isNull);

        // „Fertig“ → Home; der Sieg steht in lib/progress.
        await tester.tap(find.byKey(DuellKeys.fertig));
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 400));
          if (duell().evaluate().isEmpty) break;
        }
        await tester.pump(const Duration(milliseconds: 400));
        erwarteHomeScreen(tester);
        expect(duell(), findsNothing, reason: '„Fertig“ schließt das Duell');

        // Wieder hinein: Das Liga-Badge nennt weiter die Holz-Liga; die
        // Übersicht zählt den Sieg.
        await oeffneDuell(tester);
        expect(
          tester
              .widget<Text>(
                find.descendant(
                  of: inDuell(key('duell-liga')),
                  matching: find.byType(Text),
                ),
              )
              .data,
          'Holz-Liga',
          reason: 'Nach einem Sieg ist die Holz-Liga noch aktuell (Aufstieg nach drei Siegen)',
        );
        final spruch = spruchVon(tester);
        await oeffneLigen(tester);
        await bildschirmfoto(tester, 'ap8-ligen-nach-sieg-$name');
        await pruefeLigen(
          tester,
          groesse: groesse,
          liga: 0,
          siege: 1,
          urkunden: 0,
        );
        expect(
          find.descendant(of: karte(0), matching: find.byIcon(Icons.check)),
          findsOneWidget,
          reason: 'Holz-Liga: ein errungener Sieg (Mint-Kreis mit Haken)',
        );
        expect(
          find.text(LigaTexte.gesperrt),
          findsNWidgets(3),
          reason: 'Bronze, Silber und Gold bleiben gesperrt',
        );

        // „Spielen“ → zurück im Duell, das weiterläuft.
        await tester.tap(spielenTouch().hitTestable());
        await warteBisLigenWeg(tester);
        expect(ligen(), findsNothing);
        expect(
          duell().hitTestable(),
          findsOneWidget,
          reason: '„Spielen“ führt zurück ins Duell',
        );
        expect(
          spruchVon(tester),
          spruch,
          reason: 'Dieselbe Aufgabe bleibt gestellt',
        );
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 6)),
    );
  }

  // ---- Kriterium 2: Golden 08_ligen, beide Größen, kein Überlauf --------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP8-2: Golden 08_ligen $name dp (Entwurfsstand über die echte App) – '
      'grün, kein Überlauf',
      (tester) async {
        await starteApp(tester, groesse, fortschritt: entwurfsStand);
        await oeffneDuell(tester);
        await oeffneLigen(tester);
        expect(
          tester.takeException(),
          isNull,
          reason: 'Kein Überlauf bei $name dp',
        );
        expect(ligen().hitTestable(), findsOneWidget);
        await bildschirmfoto(tester, 'ap8-ligen-entwurf-$name');

        // Pixel-Golden (projektweiter Standard: läuft mit GOLDENS=1, Erzeugung
        // mit `flutter test --dart-define=GOLDENS=1 --update-goldens
        // test/abnahme/ap8_ligen_abnahme_test.dart`).
        if (goldensAn) {
          await expectLater(
            find.byType(LernolinoApp),
            matchesGoldenFile('goldens/ap8_ligen_$name.png'),
          );
        }
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 3: Touch-Ziele ≥ 72 dp ---------------------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP8-3a: Home-Karte, Liga-Badge, Zurück-Knopf, Lautsprecher, „Spielen“ '
      '(Container und Ink-Fläche), Sprechblase und alle Touch-Flächen der '
      'Ligen sind bei $name dp mindestens 72 dp groß – auch gedrückt; Tipp '
      '1 dp am Rand von „Spielen“ und des Zurück-Knopfs wirkt, auch am unteren '
      'Rand der Knöpfe unter der Kopfleiste (Zurück schließt, Lautsprecher '
      'schaltet den Ton)',
      (tester) async {
        await starteApp(tester, groesse);
        pruefeZiel(
          tester,
          find.byKey(homeDuell).hitTestable(),
          'Home',
          'home-duell',
        );
        await oeffneDuell(tester);
        pruefeZiel(tester, ligaBadge(), 'Duell', 'touch-liga-info');
        await oeffneLigen(tester);
        pruefeTouchZiele(tester, 'Frisch ($name)');

        // Auch während „Spielen“ gedrückt wird (der Knopf sinkt um seinen
        // Unterrand) bleibt die Fläche 72 dp – der Tipp wird abgebrochen,
        // damit die Ligen offen bleiben.
        final gesten = await tester.startGesture(
          tester.getCenter(spielenTouch()),
        );
        await tester.pump(const Duration(milliseconds: 200));
        pruefeZiel(
          tester,
          spielenTouch(),
          '„Spielen“ gedrückt ($name)',
          'touch-liga-spielen',
        );
        pruefeInkFlaeche(
          tester,
          spielenTouch(),
          '„Spielen“ gedrückt ($name)',
          'touch-liga-spielen',
        );
        await gesten.cancel();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          ligen().hitTestable(),
          findsOneWidget,
          reason: 'Abgebrochener Tipp lässt die Ligen offen',
        );

        // Tipp 1 dp innerhalb des linken Rands von „Spielen“ wirkt: zurück
        // im Duell.
        final b = tester.getRect(spielenTouch());
        await tester.tapAt(Offset(b.left + 1, b.center.dy));
        await warteBisLigenWeg(tester);
        expect(
          ligen(),
          findsNothing,
          reason: 'Tipp am linken Rand von „Spielen“ schließt die Ligen',
        );
        expect(duell().hitTestable(), findsOneWidget);

        // Tipp 1 dp innerhalb des oberen Rands des Zurück-Knopfs wirkt.
        await oeffneLigen(tester);
        final z = tester.getRect(zurueckKnopf());
        await tester.tapAt(Offset(z.center.dx, z.top + 1));
        await warteBisLigenWeg(tester);
        expect(
          ligen(),
          findsNothing,
          reason: 'Tipp am oberen Rand des Zurück-Knopfs schließt die Ligen',
        );
        expect(duell().hitTestable(), findsOneWidget);

        // Die Kopfleiste belegt nur ihre Entwurfshöhe (28 + runder Knopf im
        // Maßstab: 75 dp bei 600×960); die 72-dp-Knöpfe ragen bei 600×960
        // 18 dp unter die Leiste. Auch dieser untere Teil muss antippbar
        // sein – ein Kind tippt auf den ganzen Knopf: Tipp 1 dp über dem
        // unteren Rand des Zurück-Knopfs schließt die Ligen.
        await oeffneLigen(tester);
        final leiste = tester.getRect(inLigen(find.byType(Kopfleiste)));
        final zUnten = tester.getRect(zurueckKnopf());
        final ueberstand = zUnten.bottom - leiste.bottom;
        expect(
          ueberstand,
          anyOf(closeTo(0, 0.5), closeTo(18, 0.5)),
          reason:
              'Der Zurück-Knopf endet bei der Leiste (800×1280) oder ragt '
              'um 18 dp unter sie (600×960): Überstand $ueberstand',
        );
        await tester.tapAt(Offset(zUnten.center.dx, zUnten.bottom - 1));
        await warteBisLigenWeg(tester);
        expect(
          ligen(),
          findsNothing,
          reason:
              'Tipp am unteren Rand des Zurück-Knopfs (${ueberstand.toStringAsFixed(1)} dp unter der Leiste) schließt die Ligen',
        );
        expect(duell().hitTestable(), findsOneWidget);

        // Dasselbe für den Lautsprecher: Der Tipp am unteren Rand schaltet
        // den Ton aus (Lautsprecher durchgestrichen) und wieder ein.
        await oeffneLigen(tester);
        final lautUnten = tester.getRect(tonKnopf());
        expect(
          find.descendant(of: tonKnopf(), matching: find.byIcon(Icons.volume_up)),
          findsOneWidget,
          reason: 'Zu Beginn ist der Ton an',
        );
        await tester.tapAt(Offset(lautUnten.center.dx, lautUnten.bottom - 1));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.descendant(
            of: tonKnopf(),
            matching: find.byIcon(Icons.volume_off),
          ),
          findsOneWidget,
          reason:
              'Tipp am unteren Rand des Lautsprecher-Knopfs schaltet den Ton aus',
        );
        expect(
          ligen().hitTestable(),
          findsOneWidget,
          reason: 'Der Lautsprecher lässt die Ligen offen',
        );
        await tester.tapAt(Offset(lautUnten.center.dx, lautUnten.bottom - 1));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.descendant(
            of: tonKnopf(),
            matching: find.byIcon(Icons.volume_up),
          ),
          findsOneWidget,
          reason: 'Zweiter Tipp schaltet den Ton wieder ein',
        );
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 6)),
    );
  }

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP8-3b: Im Entwurfsstand (Silber-Liga aktuell, „Spielen“ in der '
      'zweiten Karte von oben) sind Zurück-Knopf, Lautsprecher, „Spielen“ '
      'und Sprechblase bei $name dp ebenfalls mindestens 72 dp groß – '
      'Container und Ink-Fläche',
      (tester) async {
        await starteApp(tester, groesse, fortschritt: entwurfsStand);
        await oeffneDuell(tester);
        await oeffneLigen(tester);
        expect(
          find.descendant(of: karte(2), matching: find.byKey(LigaKeys.spielen)),
          findsOneWidget,
        );
        pruefeTouchZiele(tester, 'Entwurfsstand ($name)');
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}
