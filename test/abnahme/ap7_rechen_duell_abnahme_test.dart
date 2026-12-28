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
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/duel/drache_arena.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/duel/liga_badge.dart';
import 'package:lernolino/ui/screens/duel/serie_badge.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/market/antwort_blase.dart';
import 'package:lernolino/ui/widgets/badge.dart';
import 'package:lernolino/ui/widgets/karte.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/widgets/spruch_band.dart';
import 'package:lernolino/ui/widgets/sterne_reihe.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahme AP7 – Rechen-Duell im Bilderbuch-Stil (UI-Upgrade, PR #33).
/// Kriterien der Spezifikation:
///
/// 1. „Das Duell öffnet sich gemäß Entwurf 07_rechen_duell mit Arena und
///    Funki.“
/// 2. „Spielerkarten und Antwort-Blasen entsprechen dem Entwurf.“
/// 3. „Golden-Test für 07_rechen_duell in 800×1280 und 600×960 ist grün,
///    kein Überlauf.“
/// 4. „Touch-Ziele sind mindestens 72 dp groß.“
///
/// Gespielt wie ein Kind es erlebt: App öffnen (echte App-Wurzel aus
/// `main.dart`), auf dem Home die Karte „Rechen-Duell“ antippen, den
/// Zauberspruch auf dem Band lesen und selbst ausrechnen, die richtige
/// Antwort-Blase antippen (Lob-Band), einmal daneben tippen (seit AP3,
/// Issue 37: Funki holt den Stern der Aufgabe, dargestellt wie nach
/// Time-out – kein Hinweis, kein Wackeln, kein Punktabzug), Funki nachdenken
/// und tippen lassen (seine Sprechblase), fünf Sterne holen („Duell
/// gewonnen!“), „Nochmal“ und „Fertig“. Alles auf beiden Zielgeräten (Fire HD 10
/// 600×960 dp, Lenovo M10 Plus 800×1280 dp) mit geladenen Schriften Fredoka
/// und Nunito.
///
/// Maßgeblich ist der Entwurf `docs/design/entwuerfe/07_rechen_duell.png`
/// (Quelle `docs/design/quellen/build.py`, Abschnitt „07 Rechen-Duell“, und
/// `screens.css`), Maße im 800×1280-Rahmen, skaliert mit dem Bilderbuch-
/// Maßstab (0,75 bei 600×960; Touch-Ziele nie unter 72 dp):
/// - Kopfleiste (`.top`, Außenabstand 28, Lücke 14): runder weißer
///   Zurück-Knopf 72 links (Chevron in Lila-Dunkel), daneben das Liga-Badge
///   (weiße Pille 60 hoch, Unterrand 4 #D9D2F5, Medaille der Liga 40 breit,
///   „Holz-Liga“ in Fredoka 600/26 Tinte – Tippen öffnet die Ligen), runder
///   weißer Lautsprecher 72 rechts; kein Titel, keine Stern-/Münz-Pille.
/// - Spielerkarten 24 unter der Kopfleiste, 34 außen, 16 Lücke: weiße Karte
///   (Radius 32, Unterrand 6) mit Innenabstand 14/18, Avatar-Kreis 66
///   („Du“ in Lila-Hell mit Wizzy 60 breit, 10 nach unten; „Funki“ in
///   Mint-Hell #E4FBEA mit dem Drachen 66 breit, 12 nach unten), 12 zum
///   Namen in Fredoka 700/26 Tinte, 4 darunter fünf Sterne à 28 (Lücke 4)
///   als Grafiken `stern`/`stern_leer`; „VS“ in Fredoka 700/30 Weiß zwischen
///   den Karten; die rechte Karte spiegelt die Reihe.
/// - Badges 20 darunter, zentriert, 14 Lücke: „N richtig · ×M“ (Pille 52,
///   Verlauf #FF8A3D→#FF5A36, Unterrand 5 #C9431F, Flamme 28, Fredoka 600/26
///   Weiß) und „N Punkte“ (Weiß 90 %, Fredoka 600/26 Lila-Dunkel).
/// - Arena (der Rest): Funki `drache_denkt` 340 breit bei 230 links, 120
///   oben; seine Sprechblase „Hmm … 6 mal 4 …“ (weiß, Radius 26,
///   Innenabstand 12/20, Unterrand 5 #DCD5F7, Nunito 800/24 Tinte) bei
///   520 links, 80 oben, höchstens 8 vom rechten Rand.
/// - Spruch-Band „6 × 4 = ⍰“ (132 hoch, 40 außen, Fredoka 700/76 Tinte,
///   Rechenzeichen in Lila, Lücke 108 × 96 gestrichelt Lila mit „?“ in
///   Fredoka 700/60), 36 darüber und darunter, Antwort-Blasen (weiße Pillen
///   128 hoch, Radius 64, Unterrand 8 #D2C8FA, Lücke 18, 40 außen, Zahl in
///   Fredoka 700/52 Tinte), 64 zum Rand.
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

  /// Unterrand des Liga-Badges (Entwurf `0 4px 0 #D9D2F5`).
  const knobWeissRand = Color(0xFFD9D2F5);

  /// Mint-Hell des Funki-Avatars (Entwurf `#E4FBEA`).
  const funkiAvatar = Color(0xFFE4FBEA);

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
  final serieMuster = RegExp(r'^(\d+) richtig · ×([123])$');
  final punkteMuster = RegExp(r'^(\d+) Punkte$');
  final dracheDenktMuster = RegExp(r'^Hmm … (.+) …$');
  final dracheMurmeltMuster = RegExp(r'^Hmm … vielleicht (\d+)\?$');
  final dracheRichtigMuster = RegExp("^Ich hab’s! (\\d+)\$");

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

  Finder key(String id) => find.byKey(ValueKey<String>(id));
  Finder screen() => find.byType(DuellScreen);
  Finder inScreen(Finder matching) =>
      find.descendant(of: screen(), matching: matching);
  Finder zurueckKnopf() => inScreen(key('touch-zurueck'));
  Finder tonKnopf() => inScreen(key('touch-ton'));
  Finder ligaTouch() => inScreen(key('touch-liga-info'));
  Finder ligaBand() => inScreen(key('duell-liga'));
  Finder spruch() => inScreen(find.byKey(DuellKeys.spruch));
  Finder zauberspruch() => inScreen(find.byKey(DuellKeys.zauberspruch));
  Finder lob() => inScreen(find.byKey(DuellKeys.lob));
  Finder hinweis() => inScreen(find.byKey(DuellKeys.hinweis));
  Finder drache() => inScreen(find.byKey(DuellKeys.drache));
  Finder dracheBlase() => inScreen(
    find.byWidgetPredicate((w) {
      final k = w.key;
      return k == DuellKeys.dracheDenkt || k == DuellKeys.dracheWahl;
    }),
  );
  Finder antwort(int i) => inScreen(find.byKey(DuellKeys.antwort(i)));
  Finder antwortTouch(int i) => inScreen(key('touch-antwort-duell-$i'));
  Finder rundenEnde() => inScreen(key('duell-rundenende'));

  /// Die Liga-Übersicht (08_ligen, AP8): seit AP8 heißt der Screen „Ligen“
  /// (vorher „Ligen & Urkunden“) – erkannt am Screen selbst, sein Aussehen
  /// prüft die Abnahme AP8 (ap8_ligen_abnahme_test).
  Finder ligaScreen() => find.byType(LigaScreen);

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

  /// Funkis Grafik (das `Image` unter dem Key `duell-drache`).
  Image funkiGrafik(WidgetTester tester) => tester.widget<Image>(
    find.descendant(of: drache(), matching: find.byType(Image)),
  );

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Lässt die Grafiken dekodieren (Image.asset dekodiert asynchron – in
  /// Tests nur über runAsync + precacheImage), damit Funki, Wizzy, Sterne,
  /// Medaille und Flamme im Golden/Bildschirmfoto sichtbar sind.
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
  /// Entwurfsstand vorbelegen (Silber-Liga, Klasse 3).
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
      screen().hitTestable(),
      findsOneWidget,
      reason: 'Die Karte „Rechen-Duell“ muss das Duell öffnen.',
    );
    expect(
      spruch(),
      findsOneWidget,
      reason: 'Der erste Zauberspruch steht auf dem Band (duell-spruch).',
    );
    await ladeBilder(tester);
  }

  /// Der sichtbare Text des Spruch-Bands („11 − 5“).
  String spruchVon(WidgetTester tester) => tester
      .widget<Text>(
        find.descendant(of: zauberspruch(), matching: find.byType(Text)),
      )
      .data!;

  /// Antwort-Blasen mit ihrer Zahl: (Index, Zahl) in Reihenfolge.
  List<(int, int)> blasen(WidgetTester tester) {
    final liste = <(int, int)>[];
    for (var i = 0; i < 6; i++) {
      final blase = antwort(i);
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

  /// Der Text unter [finder], der auf [muster] passt.
  String textUnter(
    WidgetTester tester,
    Finder finder,
    RegExp muster,
    String name,
  ) {
    final texte = tester
        .widgetList<Text>(
          find.descendant(of: finder, matching: find.byType(Text)),
        )
        .map((t) => t.data ?? '')
        .where(muster.hasMatch)
        .toList();
    expect(texte, hasLength(1), reason: 'Der $name ist sichtbar');
    return texte.single;
  }

  int serieRichtige(WidgetTester tester) => int.parse(
    serieMuster
        .firstMatch(
          textUnter(
            tester,
            find.byKey(DuellKeys.streak),
            serieMuster,
            'Serie-Badge',
          ),
        )!
        .group(1)!,
  );
  int serieMultiplikator(WidgetTester tester) => int.parse(
    serieMuster
        .firstMatch(
          textUnter(
            tester,
            find.byKey(DuellKeys.streak),
            serieMuster,
            'Serie-Badge',
          ),
        )!
        .group(2)!,
  );
  int punkteStand(WidgetTester tester) => int.parse(
    punkteMuster
        .firstMatch(
          textUnter(
            tester,
            find.byKey(DuellKeys.punkte),
            punkteMuster,
            'Punkte-Badge',
          ),
        )!
        .group(1)!,
  );

  /// Gefüllte Sterne (Grafik `stern`) in [karte] – so sieht ein Kind den
  /// Punktestand.
  int gefuellteSterne(WidgetTester tester, Key karte) =>
      bilderIn(find.byKey(karte), BilderbuchAssets.stern).evaluate().length;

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
    await tester.tap(antwortTouch(blase.single.$1).hitTestable());
    await tester.pump(const Duration(milliseconds: 120));
  }

  /// Löst die aktuelle Aufgabe wie ein Kind und lässt das kurze Feiern
  /// verstreichen: Danach steht die nächste Aufgabe (oder das Rundenende).
  Future<void> loeseFrage(WidgetTester tester) async {
    await tippeBlase(tester, rechne(spruchVon(tester)));
    await tester.pump(const Duration(milliseconds: 1480));
  }

  /// Spielt die laufende Runde bis zum Rundenende (5 Sterne fürs Kind).
  Future<void> spieleBisRundenende(WidgetTester tester) async {
    var schutz = 0;
    while (rundenEnde().evaluate().isEmpty) {
      await loeseFrage(tester);
      if (++schutz > 12) fail('Das Duell wird nach 12 Aufgaben nicht beendet.');
    }
    await tester.pump(const Duration(milliseconds: 200));
  }

  /// Wartet, bis Funki getippt hat (seine Sprechblase erscheint).
  Future<void> warteAufFunki(WidgetTester tester) async {
    var halbeSekunden = 0;
    while (dracheBlase().evaluate().isEmpty ||
        inScreen(key('duell-drache-denkt')).evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 500));
      if (++halbeSekunden > 26) {
        fail('Funki tippt auch nach 13 s nicht selbst an.');
      }
    }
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
      reason: '$was bei $punkt zeigt $c, erwartet $ziel (Entwurf 07).',
    );
  }

  /// Buntes Motiv (Funki grün/pink, Wizzy lila): kräftig gesättigt – der
  /// Lila-Hintergrund der Arena und der Sand-Platz zählen nicht mit.
  bool istGruen(Color c) {
    final (r, g, b, _) = kanaele(c);
    return g > 150 && g - r > 40 && g - b > 20;
  }

  /// Findet unter [finder] das Text-Widget mit Farbe [farbe] (das Rechenzeichen
  /// liegt als eigener Text über dem Zauberspruch), sonst null.
  Finder? textMitFarbe(Finder finder, Color farbe) {
    for (final e in finder.evaluate()) {
      final t = e.widget as Text;
      final stil = DefaultTextStyle.of(e).style.merge(t.style);
      if (stil.color == farbe) {
        return find.byElementPredicate((x) => x == e);
      }
    }
    return null;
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
      reason: '$was hat Schriftgewicht $gewicht (Entwurf 07)',
    );
    expect(
      stil.fontSize,
      closeTo(groesse * skala, 0.6),
      reason: '$was hat Schriftgröße $groesse dp im Entwurf (skaliert)',
    );
    expect(
      stil.color,
      farbe,
      reason: '$was hat die Textfarbe $farbe (Entwurf 07)',
    );
  }

  /// Deckt die Spielerkarte [karteKey] ab (Entwurf `spieler()`): weiße Karte
  /// (Radius 32, Unterrand 6), Avatar-Kreis 66 in [avatarFarbe] mit der
  /// Grafik [avatarBild], Name in Fredoka 700/26 Tinte, fünf Sterne à 28
  /// als Grafiken – [sterne] davon gefüllt –, die rechte Karte gespiegelt.
  Future<void> pruefeSpielerkarte(
    WidgetTester tester, {
    required Key karteKey,
    required String name,
    required String avatarBild,
    required Color avatarFarbe,
    required int sterne,
    required double skala,
    required bool rechts,
  }) async {
    final karte = find.byKey(karteKey);
    expect(karte, findsOneWidget, reason: 'Spielerkarte „$name“ ($karteKey)');
    final karteRect = tester.getRect(karte);
    expect(
      karteRect.height,
      closeTo(94 * skala, 8),
      reason: 'Spielerkarte „$name“: 14 + Avatar 66 + 14 hoch (Entwurf)',
    );
    final kasten = tester.widget<Container>(
      find.descendant(of: karte, matching: find.byType(Container)).first,
    );
    final deko = kasten.decoration as BoxDecoration;
    expect(
      deko.color,
      BilderbuchFarben.karte,
      reason: 'Spielerkarte „$name“ weiß',
    );
    expect(
      deko.borderRadius,
      BorderRadius.circular(32 * skala),
      reason: 'Spielerkarte „$name“ Radius 32',
    );
    expect(
      deko.boxShadow?.any(
        (s) => s.color == BilderbuchFarben.kartenRand && s.offset.dy == 6,
      ),
      isTrue,
      reason: 'Unterrand der Spielerkarte „$name“ 6 in #DCD5F7',
    );
    await erwarteFarbe(
      tester,
      Offset(karteRect.right - 40, karteRect.top + 6),
      BilderbuchFarben.karte,
      was: 'Spielerkarte „$name“ (weiß)',
    );

    // Avatar-Kreis 66 mit der Grafik aus assets/ui/.
    final avatarKreis = find.descendant(
      of: karte,
      matching: find.byWidgetPredicate((w) {
        if (w is! Container) return false;
        final d = w.decoration;
        return d is BoxDecoration && d.shape == BoxShape.circle;
      }),
    );
    expect(avatarKreis, findsOneWidget, reason: 'Avatar-Kreis von „$name“');
    final avatarRect = tester.getRect(avatarKreis);
    expect(
      avatarRect.width,
      closeTo(66 * skala, 1),
      reason: 'Avatar-Kreis 66 breit',
    );
    expect(
      avatarRect.height,
      closeTo(66 * skala, 1),
      reason: 'Avatar-Kreis 66 hoch',
    );
    expect(
      tester.widget<Container>(avatarKreis).decoration is BoxDecoration &&
          (tester.widget<Container>(avatarKreis).decoration as BoxDecoration)
                  .color ==
              avatarFarbe,
      isTrue,
      reason: 'Avatar-Kreis von „$name“ in $avatarFarbe (Entwurf)',
    );
    expect(
      bilderIn(avatarKreis, avatarBild),
      findsOneWidget,
      reason: 'Avatar „$name“ zeigt die Grafik $avatarBild aus assets/ui/',
    );
    final avatarBildRect = tester.getRect(bilderIn(avatarKreis, avatarBild));
    expect(
      avatarBildRect.width,
      closeTo((name == 'Du' ? 60 : 66) * skala, 1),
      reason: 'Avatar-Grafik „$name“ ${name == 'Du' ? 60 : 66} breit (Entwurf)',
    );
    expect(
      avatarBildRect.bottom,
      lessThanOrEqualTo(avatarRect.bottom + 0.5),
      reason: 'Avatar-Grafik bleibt im Kreis',
    );

    // Name in Fredoka 700/26 Tinte, 12 vom Avatar.
    final nameText = find.descendant(of: karte, matching: find.text(name));
    expect(
      nameText,
      findsOneWidget,
      reason: 'Name „$name“ in der Spielerkarte',
    );
    pruefeSchrift(
      tester,
      nameText,
      was: 'Name „$name“',
      familie: 'Fredoka',
      gewicht: FontWeight.w700,
      groesse: 26,
      skala: skala,
      farbe: BilderbuchFarben.ink,
    );
    final nameRect = tester.getRect(nameText);
    if (rechts) {
      expect(
        avatarRect.left - nameRect.right,
        inInclusiveRange(11 * skala - 1, 12 + 1),
        reason: '12 zwischen Text und Avatar (rechte Karte gespiegelt)',
      );
    } else {
      expect(
        nameRect.left - avatarRect.right,
        inInclusiveRange(11 * skala - 1, 12 + 1),
        reason: '12 zwischen Avatar und Text',
      );
    }

    // Fünf Sterne à 28 (Lücke 4) als Grafiken, [sterne] gefüllt.
    final reihe = find.descendant(
      of: karte,
      matching: find.byType(SterneReihe),
    );
    expect(reihe, findsOneWidget, reason: 'Sterne-Reihe von „$name“');
    expect(
      tester.widget<SterneReihe>(reihe).von,
      5,
      reason: 'Fünf Sterne je Spieler',
    );
    expect(
      tester.widget<SterneReihe>(reihe).anzahl,
      sterne,
      reason: '„$name“ zeigt $sterne gefüllte Sterne',
    );
    expect(
      bilderIn(karte, BilderbuchAssets.stern),
      findsNWidgets(sterne),
      reason: '„$name“: $sterne gefüllte Sterne als Grafik `stern`',
    );
    expect(
      bilderIn(karte, BilderbuchAssets.sternLeer),
      findsNWidgets(5 - sterne),
      reason: '„$name“: ${5 - sterne} leere Sterne als Grafik `stern_leer`',
    );
    final sternenBilder = find.descendant(
      of: karte,
      matching: find.byWidgetPredicate((w) {
        if (w is! Image) return false;
        final a = assetVon(w);
        return a == BilderbuchAssets.stern || a == BilderbuchAssets.sternLeer;
      }),
    );
    expect(sternenBilder, findsNWidgets(5), reason: '„$name“: fünf Sterne');
    final sternRects = [
      for (var i = 0; i < 5; i++) tester.getRect(sternenBilder.at(i)),
    ];
    for (final r in sternRects) {
      expect(
        r.width,
        closeTo(28 * skala, 1),
        reason: 'Stern 28 breit (Entwurf)',
      );
      expect(
        r.height,
        closeTo(28 * skala, 1),
        reason: 'Stern 28 hoch (Entwurf)',
      );
    }
    expect(
      sternRects.first.top - nameRect.bottom,
      inInclusiveRange(3, 4 * skala + 2),
      reason: 'Sterne 4 unter dem Namen',
    );
    // Reihenfolge: Avatar links („Du“) bzw. rechts („Funki“), Namen links- bzw.
    // rechtsbündig.
    if (rechts) {
      expect(
        avatarRect.right,
        closeTo(karteRect.right - 18 * skala, 1),
        reason: 'Avatar rechts in der Karte',
      );
      expect(
        nameRect.right,
        closeTo(avatarRect.left - 12 * skala, 1.5),
        reason: 'Name rechtsbündig',
      );
    } else {
      expect(
        avatarRect.left,
        closeTo(karteRect.left + 18 * skala, 1),
        reason: 'Avatar links in der Karte',
      );
      expect(
        nameRect.left,
        closeTo(avatarRect.right + 12 * skala, 1.5),
        reason: 'Name linksbündig',
      );
    }
  }

  /// Prüft den sichtbaren Duell-Screen gegen den Entwurf 07_rechen_duell –
  /// mit dem Punktestand [kindSterne]/[dracheSterne], der Serie, den Punkten
  /// und der Liga: Aufbau von oben nach unten (Kopfleiste mit Liga-Badge,
  /// Spielerkarten mit „VS“, Badges, Arena mit Funki und seiner Blase,
  /// Spruch-Band, Antwort-Blasen), Texte, Schriften, Grafiken aus assets/ui/
  /// auf ihren Entwurfs-Plätzen, sichtbare Farben – nichts überlappt, alles
  /// vollständig auf dem Bildschirm, kein Überlauf.
  Future<void> pruefeDuell(
    WidgetTester tester, {
    required Size groesse,
    required int kindSterne,
    required int dracheSterne,
    required int richtige,
    required int multiplikator,
    required int punkte,
    required DuellLiga liga,
    required int anzahlBlasen,
    bool funkiGetippt = false,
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
      screen().hitTestable(),
      findsOneWidget,
      reason: 'Das Duell (07_rechen_duell) muss sichtbar sein.',
    );
    expect(
      find.byType(HomeScreen),
      findsNothing,
      reason: 'Der Home-Screen liegt hinter dem Duell.',
    );
    expect(find.byKey(homeDuell).hitTestable(), findsNothing);

    // Nichts mehr vom bisherigen Look: kein Titel „Blitz-Rechen-Duell“, kein
    // Level-Badge, Sterne als Grafiken (keine Icons.star).
    final alt = <String>[
      if (inScreen(find.text('Blitz-Rechen-Duell')).evaluate().isNotEmpty)
        'Titel „Blitz-Rechen-Duell“',
      if (inScreen(key('duell-level')).evaluate().isNotEmpty)
        'Level-Badge (duell-level)',
      if (inScreen(find.byIcon(Icons.star)).evaluate().isNotEmpty)
        'Sterne als Icons.star',
    ];
    expect(
      alt,
      isEmpty,
      reason:
          'Das Duell zeigt noch den bisherigen Look statt des Entwurfs 07: ${alt.join(', ')}',
    );

    // Hintergrund: Arena `bg_arena`.
    expect(
      bilderIn(screen(), BilderbuchAssets.bgArena),
      findsOneWidget,
      reason: 'Hintergrund bg_arena (Entwurf 07)',
    );

    // Kopfleiste: Zurück-Knopf 72 bei 28, Chevron in Lila-Dunkel, weiß; kein
    // Titel, keine Zähler-Pillen; Lautsprecher 72 rechts.
    final kopf = inScreen(find.byType(Kopfleiste));
    expect(kopf, findsOneWidget, reason: 'Kopfleiste des Duells');
    // Kein Titel (Fredoka 700/40): Der einzige Text der Kopfleiste ist der
    // Liga-Name im Badge (Fredoka 600/26).
    for (final e
        in find.descendant(of: kopf, matching: find.byType(Text)).evaluate()) {
      final stil = DefaultTextStyle.of(e).style.merge((e.widget as Text).style);
      expect(
        stil.fontSize,
        closeTo(26 * skala, 0.6),
        reason:
            '07_rechen_duell hat keinen Titel in der Kopfleiste – gefunden: „${(e.widget as Text).data}“ ($stil)',
      );
    }
    expect(
      find.descendant(of: kopf, matching: find.byType(ZaehlerPille)),
      findsNothing,
      reason: '07_rechen_duell zeigt weder Stern- noch Münz-Pille',
    );
    expect(
      zurueckKnopf().hitTestable(),
      findsOneWidget,
      reason: 'Zurück-Knopf der Kopfleiste',
    );
    final zurueckRect = tester.getRect(zurueckKnopf());
    expect(zurueckRect.left, closeTo(28 * skala, 1));
    expect(zurueckRect.top, closeTo(28 * skala, 1));
    expect(zurueckRect.size.width, closeTo(rund, 1));
    expect(zurueckRect.size.height, closeTo(rund, 1));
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

    // Liga-Badge 14 rechts vom Zurück-Knopf: Touch-Fläche 72 hoch, vom
    // InkWell vollständig ausgefüllt; Band 60 hoch, weiß, Unterrand 4
    // #D9D2F5, Medaille der Liga 40 breit, Name in Fredoka 600/26 Tinte.
    expect(
      ligaTouch().hitTestable(),
      findsOneWidget,
      reason: 'Liga-Badge (touch-liga-info)',
    );
    final ligaTouchRect = tester.getRect(ligaTouch());
    expect(
      ligaTouchRect.left,
      closeTo(zurueckRect.right + 14 * skala, 1),
      reason: 'Liga-Badge 14 rechts vom Zurück-Knopf',
    );
    expect(
      ligaTouchRect.height,
      closeTo(rund, 1),
      reason: 'Liga-Badge Touch-Fläche 72 hoch',
    );
    expect(
      ligaTouchRect.top,
      closeTo(zurueckRect.top, 1),
      reason: 'Liga-Badge bündig mit dem Zurück-Knopf',
    );
    final ink = find.descendant(
      of: ligaTouch(),
      matching: find.byType(InkWell),
    );
    expect(ink, findsOneWidget, reason: 'Ink-Fläche unter dem Liga-Badge');
    final inkRect = tester.getRect(ink);
    expect(
      inkRect.height,
      greaterThanOrEqualTo(72),
      reason:
          'Die tatsächlich tappbare Fläche des Liga-Badges ist 72 hoch (auch ober- und unterhalb des Bandes): $inkRect',
    );
    expect(
      inkRect.width,
      greaterThanOrEqualTo(72),
      reason:
          'Die tappbare Fläche des Liga-Badges ist mindestens 72 breit: $inkRect',
    );
    expect(inkRect.top, closeTo(ligaTouchRect.top, 0.5));
    expect(inkRect.bottom, closeTo(ligaTouchRect.bottom, 0.5));
    final bandRect = tester.getRect(ligaBand());
    expect(
      bandRect.height,
      closeTo(60 * skala, 1),
      reason: 'Liga-Band 60 hoch',
    );
    expect(
      bandRect.center.dy,
      closeTo(ligaTouchRect.center.dy, 1),
      reason: 'Liga-Band zentriert in der Touch-Fläche',
    );
    final bandKasten = tester.widget<Container>(ligaBand());
    final bandDeko = bandKasten.decoration as BoxDecoration;
    expect(bandDeko.color, BilderbuchFarben.karte, reason: 'Liga-Band weiß');
    expect(
      bandDeko.borderRadius,
      BorderRadius.circular(30 * skala),
      reason: 'Liga-Band Radius 30',
    );
    expect(
      bandDeko.boxShadow?.single.color,
      knobWeissRand,
      reason: 'Unterrand des Liga-Bands #D9D2F5',
    );
    expect(
      bandDeko.boxShadow!.single.offset.dy,
      inInclusiveRange(4 * skala - 0.01, 4.01),
      reason: 'Unterrand des Liga-Bands 4 dp',
    );
    expect(
      bilderIn(ligaBand(), LigaBadge.medaille(liga)),
      findsOneWidget,
      reason:
          'Liga-Band zeigt die Medaille ${LigaBadge.medaille(liga)} aus assets/ui/',
    );
    final medailleRect = tester.getRect(
      bilderIn(ligaBand(), LigaBadge.medaille(liga)),
    );
    expect(
      medailleRect.width,
      closeTo(40 * skala, 1),
      reason: 'Medaille 40 breit',
    );
    expect(
      medailleRect.height,
      closeTo(50 * skala, 1),
      reason: 'Medaille 50 hoch (Bild 512 × 640)',
    );
    pruefeSchrift(
      tester,
      find.descendant(of: ligaBand(), matching: find.text(liga.anzeigeName)),
      was: 'Liga-Name „${liga.anzeigeName}“',
      familie: 'Fredoka',
      gewicht: FontWeight.w600,
      groesse: 26,
      skala: skala,
      farbe: BilderbuchFarben.ink,
    );
    await erwarteFarbe(
      tester,
      Offset(bandRect.left + 10, bandRect.center.dy),
      BilderbuchFarben.karte,
      was: 'Liga-Band (weiß)',
    );

    // Spielerkarten: 24 unter der Kopfleiste, 34 außen, gleich breit, „VS“
    // (Fredoka 700/30 Weiß) mittig mit 16 Lücke.
    final kindRect = tester.getRect(find.byKey(DuellKeys.kindSterne));
    final dracheKarteRect = tester.getRect(find.byKey(DuellKeys.dracheSterne));
    final kopfUnten = 28 * skala + rund;
    expect(
      kindRect.top - kopfUnten,
      closeTo(24 * skala, 1),
      reason: 'Spielerkarten 24 unter der Kopfleiste',
    );
    expect(
      kindRect.left,
      closeTo(34 * skala, 1),
      reason: 'Karte „Du“ 34 vom linken Rand',
    );
    expect(
      dracheKarteRect.right,
      closeTo(breite - 34 * skala, 1),
      reason: 'Karte „Funki“ 34 vom rechten Rand',
    );
    expect(
      kindRect.size,
      dracheKarteRect.size,
      reason: 'Beide Spielerkarten gleich groß',
    );
    expect(kindRect.top, dracheKarteRect.top);
    final vs = inScreen(find.text('VS'));
    expect(vs, findsOneWidget, reason: '„VS“ zwischen den Karten');
    pruefeSchrift(
      tester,
      vs,
      was: '„VS“',
      familie: 'Fredoka',
      gewicht: FontWeight.w700,
      groesse: 30,
      skala: skala,
      farbe: BilderbuchFarben.karte,
    );
    final vsRect = tester.getRect(vs);
    expect(
      vsRect.left - kindRect.right,
      closeTo(16 * skala, 1),
      reason: '16 zwischen Karte „Du“ und „VS“',
    );
    expect(
      dracheKarteRect.left - vsRect.right,
      closeTo(16 * skala, 1),
      reason: '16 zwischen „VS“ und Karte „Funki“',
    );
    expect(
      vsRect.center.dy,
      closeTo(kindRect.center.dy, 2),
      reason: '„VS“ senkrecht mittig zwischen den Karten',
    );
    await pruefeSpielerkarte(
      tester,
      karteKey: DuellKeys.kindSterne,
      name: DuellTexte.du,
      avatarBild: BilderbuchAssets.wizzy,
      avatarFarbe: BilderbuchFarben.lilaHell,
      sterne: kindSterne,
      skala: skala,
      rechts: false,
    );
    await pruefeSpielerkarte(
      tester,
      karteKey: DuellKeys.dracheSterne,
      name: DuellTexte.funki,
      avatarBild: BilderbuchAssets.drache,
      avatarFarbe: funkiAvatar,
      sterne: dracheSterne,
      skala: skala,
      rechts: true,
    );

    // Badges 20 unter den Karten, zentriert, 14 Lücke: Serie (Orange-Verlauf,
    // Unterrand 5 #C9431F, Flamme 28, Fredoka 600/26 Weiß) und Punkte
    // (Weiß 90 %, Fredoka 600/26 Lila-Dunkel).
    final serie = find.byKey(DuellKeys.streak);
    final punkteBadge = find.byKey(DuellKeys.punkte);
    expect(serie, findsOneWidget, reason: 'Serie-Badge (duell-streak)');
    expect(punkteBadge, findsOneWidget, reason: 'Punkte-Badge (duell-punkte)');
    final serieRect = tester.getRect(serie);
    final punkteRect = tester.getRect(punkteBadge);
    expect(
      serieRect.top - kindRect.bottom,
      closeTo(20 * skala, 1),
      reason: 'Badges 20 unter den Karten',
    );
    expect(
      serieRect.height,
      closeTo(52 * skala, 1),
      reason: 'Serie-Badge 52 hoch',
    );
    expect(
      punkteRect.height,
      closeTo(52 * skala, 1),
      reason: 'Punkte-Badge 52 hoch',
    );
    expect(
      punkteRect.left - serieRect.right,
      closeTo(14 * skala, 1),
      reason: '14 zwischen den Badges',
    );
    expect(
      ((serieRect.left + punkteRect.right) / 2 - breite / 2).abs(),
      lessThanOrEqualTo(2),
      reason: 'Badges zentriert (justify-content:center)',
    );
    expect(
      tester.widget(serie),
      isA<SerieBadge>(),
      reason: 'Serie-Badge-Baustein unter duell-streak',
    );
    expect(
      tester.widget(punkteBadge),
      isA<BilderbuchBadge>(),
      reason: 'Badge-Baustein unter duell-punkte',
    );
    expect(
      textUnter(tester, serie, serieMuster, 'Serie-Badge'),
      '$richtige richtig · ×$multiplikator',
      reason: 'Serie-Badge „$richtige richtig · ×$multiplikator“',
    );
    expect(
      textUnter(tester, punkteBadge, punkteMuster, 'Punkte-Badge'),
      '$punkte Punkte',
      reason: 'Punkte-Badge „$punkte Punkte“',
    );
    final serieKasten = tester.widget<Container>(
      find.descendant(of: serie, matching: find.byType(Container)).first,
    );
    final serieDeko = serieKasten.decoration as BoxDecoration;
    expect(
      serieDeko.gradient,
      BilderbuchFarben.serie,
      reason: 'Serie-Badge: Verlauf #FF8A3D → #FF5A36',
    );
    expect(
      serieDeko.boxShadow?.single.color,
      BilderbuchFarben.serieRand,
      reason: 'Unterrand des Serie-Badges #C9431F',
    );
    expect(
      serieDeko.boxShadow?.single.offset,
      Offset(0, 5 * skala),
      reason: 'Unterrand des Serie-Badges 5 dp',
    );
    expect(
      bilderIn(serie, BilderbuchAssets.flamme),
      findsOneWidget,
      reason: 'Flamme im Serie-Badge',
    );
    expect(
      tester.getRect(bilderIn(serie, BilderbuchAssets.flamme)).width,
      closeTo(28 * skala, 1),
      reason: 'Flamme 28 breit',
    );
    pruefeSchrift(
      tester,
      find.descendant(of: serie, matching: find.byType(Text)),
      was: 'Serie-Badge',
      familie: 'Fredoka',
      gewicht: FontWeight.w600,
      groesse: 26,
      skala: skala,
      farbe: BilderbuchFarben.karte,
    );
    pruefeSchrift(
      tester,
      find.descendant(of: punkteBadge, matching: find.byType(Text)),
      was: 'Punkte-Badge',
      familie: 'Fredoka',
      gewicht: FontWeight.w600,
      groesse: 26,
      skala: skala,
      farbe: BilderbuchFarben.lilaDunkel,
    );
    // Sichtbar am Bild: Orange links im Band (Innenabstand), Unterrand dunkel.
    await erwarteFarbe(
      tester,
      Offset(serieRect.left + 10 * skala, serieRect.center.dy),
      BilderbuchFarben.serieVon,
      was: 'Serie-Badge (Orange #FF8A3D)',
      toleranz: 25,
    );
    await erwarteFarbe(
      tester,
      Offset(serieRect.right - 4 * skala, serieRect.center.dy),
      BilderbuchFarben.serieBis,
      was: 'Serie-Badge rechts (#FF5A36)',
      toleranz: 30,
    );
    await erwarteFarbe(
      tester,
      Offset(serieRect.center.dx, serieRect.bottom + 2.5),
      BilderbuchFarben.serieRand,
      was: 'Unterrand des Serie-Badges (#C9431F)',
      toleranz: 20,
    );

    // Arena: Funki als Grafik aus assets/ui/ bei 230/120, 340 breit; seine
    // Sprechblase bei 520/80, höchstens 8 vom rechten Rand, weiß, Nunito
    // 800/24 Tinte.
    final arena = inScreen(find.byType(DracheArena));
    expect(arena, findsOneWidget, reason: 'Arena mit Funki');
    final arenaRect = tester.getRect(arena);
    expect(
      arenaRect.top,
      closeTo(punkteRect.bottom, 1),
      reason: 'Arena beginnt unter den Badges',
    );
    expect(
      drache(),
      findsOneWidget,
      reason: 'Funki in der Arena (duell-drache)',
    );
    final funkiRect = tester.getRect(drache());
    expect(
      funkiRect.width,
      closeTo(340 * skala, 1),
      reason: 'Funki 340 breit (Entwurf)',
    );
    expect(
      funkiRect.left - arenaRect.left,
      closeTo(230 * skala, 1),
      reason: 'Funki 230 von links',
    );
    expect(
      funkiRect.top - arenaRect.top,
      closeTo(120 * skala, 1),
      reason: 'Funki 120 von oben',
    );
    expect(
      funkiRect.bottom,
      lessThanOrEqualTo(arenaRect.bottom + 0.5),
      reason: 'Funki steht vollständig in der Arena',
    );
    expect(
      funkiGrafik(tester).fit,
      BoxFit.contain,
      reason: 'Funki-Grafik nie verzerren (Konvention)',
    );
    if (!funkiGetippt) {
      expect(
        assetVon(funkiGrafik(tester)),
        BilderbuchAssets.dracheDenkt,
        reason: 'Funki überlegt (`drache_denkt`)',
      );
    }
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
          'Funki ist sichtbar (grüner Drache): nur ${rasterFarben.where(istGruen).length} von 49 Rasterpunkten grün – ${rasterFarben.take(7).toList()} …',
    );
    expect(dracheBlase(), findsOneWidget, reason: 'Funkis Sprechblase');
    final blaseRect = tester.getRect(dracheBlase());
    expect(
      blaseRect.left - arenaRect.left,
      closeTo(520 * skala, 1),
      reason: 'Sprechblase 520 von links',
    );
    expect(
      blaseRect.top - arenaRect.top,
      closeTo(80 * skala, 1),
      reason: 'Sprechblase 80 von oben',
    );
    expect(
      blaseRect.right,
      lessThanOrEqualTo(breite - 8 * skala + 0.5),
      reason: 'Sprechblase höchstens 8 vom rechten Rand',
    );
    final blaseKasten = tester.widget<Container>(dracheBlase());
    final blaseDeko = blaseKasten.decoration as BoxDecoration;
    expect(blaseDeko.color, BilderbuchFarben.karte, reason: 'Sprechblase weiß');
    expect(
      blaseDeko.borderRadius,
      BorderRadius.circular(26 * skala),
      reason: 'Sprechblase Radius 26',
    );
    expect(
      blaseDeko.boxShadow?.single.color,
      BilderbuchFarben.kartenRand,
      reason: 'Unterrand der Sprechblase #DCD5F7',
    );
    expect(
      blaseDeko.boxShadow?.single.offset,
      Offset(0, 5 * skala),
      reason: 'Unterrand der Sprechblase 5 dp',
    );
    final blaseText = find.descendant(
      of: dracheBlase(),
      matching: find.byType(Text),
    );
    pruefeSchrift(
      tester,
      blaseText,
      was: 'Funkis Sprechblase',
      familie: 'Nunito',
      gewicht: FontWeight.w800,
      groesse: 24,
      skala: skala,
      farbe: BilderbuchFarben.ink,
    );
    final blaseInhalt = tester.widget<Text>(blaseText).data!;
    expect(
      dracheDenktMuster.hasMatch(blaseInhalt) ||
          dracheMurmeltMuster.hasMatch(blaseInhalt) ||
          dracheRichtigMuster.hasMatch(blaseInhalt),
      isTrue,
      reason:
          'Funki sagt etwas zur Aufgabe („Hmm … 6 mal 4 …“ / „Hmm … vielleicht N?“ / „Ich hab’s! N“) – gelesen: „$blaseInhalt“',
    );
    if (!funkiGetippt) {
      expect(
        blaseInhalt,
        DuellTexte.dracheDenkt(spruchVon(tester)),
        reason: 'Funki überlegt laut den Zauberspruch des Bands („Hmm … 6 mal 4 …“)',
      );
    }
    await erwarteFarbe(
      tester,
      Offset(blaseRect.center.dx, blaseRect.top + 5),
      BilderbuchFarben.karte,
      was: 'Sprechblase (weiß)',
    );

    // Spruch-Band: 36 unter der Arena, 132 hoch, 40 außen; Zauberspruch in
    // Fredoka 700/76 Tinte, Rechenzeichen in Lila, Lücke gestrichelt Lila
    // mit „?“ in Fredoka 700/60 Lila.
    expect(spruch(), findsOneWidget, reason: 'Spruch-Band (duell-spruch)');
    // Die Band-Fläche (der Key umschließt auch den Außenabstand von 40).
    final bandFlaeche = find
        .descendant(of: spruch(), matching: find.byType(DecoratedBox))
        .first;
    final bandSpruch = tester.getRect(bandFlaeche);
    expect(
      bandSpruch.top - arenaRect.bottom,
      closeTo(36 * skala, 1),
      reason: '36 zwischen Arena und Spruch-Band',
    );
    expect(
      bandSpruch.height,
      closeTo(132 * skala, 1),
      reason: 'Spruch-Band 132 hoch',
    );
    expect(
      bandSpruch.left,
      closeTo(40 * skala, 1),
      reason: 'Spruch-Band 40 außen',
    );
    expect(bandSpruch.right, closeTo(breite - 40 * skala, 1));
    expect(
      lob(),
      findsNothing,
      reason: 'Während der Frage steht das Spruch-Band, nicht das Lob-Band',
    );
    expect(
      find.descendant(of: spruch(), matching: find.byType(SpruchBand)),
      findsOneWidget,
    );
    final spruchText = find.descendant(
      of: zauberspruch(),
      matching: find.byType(Text),
    );
    expect(
      spruchText,
      findsOneWidget,
      reason: 'Zauberspruch-Text (duell-zauberspruch)',
    );
    pruefeSchrift(
      tester,
      spruchText,
      was: 'Zauberspruch „${spruchVon(tester)}“',
      familie: 'Fredoka',
      gewicht: FontWeight.w700,
      groesse: 76,
      skala: skala,
      farbe: BilderbuchFarben.ink,
    );
    final gleich = find.descendant(of: spruch(), matching: find.text(' ='));
    expect(
      gleich,
      findsOneWidget,
      reason: 'Gleichheitszeichen hinter dem Zauberspruch',
    );
    pruefeSchrift(
      tester,
      gleich,
      was: 'Gleichheitszeichen',
      familie: 'Fredoka',
      gewicht: FontWeight.w700,
      groesse: 76,
      skala: skala,
      farbe: BilderbuchFarben.ink,
    );
    final frageZeichen = rechenMuster.firstMatch(spruchVon(tester))?.group(2);
    if (frageZeichen != null) {
      final zeichen = find.descendant(
        of: spruch(),
        matching: find.text(frageZeichen),
      );
      expect(
        zeichen,
        findsWidgets,
        reason: 'Rechenzeichen „$frageZeichen“ im Band',
      );
      final lilaZeichen = textMitFarbe(zeichen, BilderbuchFarben.lila);
      expect(
        lilaZeichen,
        isNotNull,
        reason:
            'Rechenzeichen „$frageZeichen“ in Lila (Entwurf `<span style="color:var(--lila)">`)',
      );
      final zeichenStil = stilVon(tester, lilaZeichen!);
      expect(
        zeichenStil.color,
        BilderbuchFarben.lila,
        reason: 'Rechenzeichen in Lila',
      );
      expect(
        zeichenStil.color,
        BilderbuchFarben.lila,
        reason: 'Rechenzeichen in Lila (Entwurf `<span style="color:var(--lila)">`)',
      );
    }
    final luecke = find.descendant(
      of: spruch(),
      matching: find.text(DuellTexte.frage),
    );
    expect(luecke, findsOneWidget, reason: 'Lücke „?“ im Spruch-Band');
    pruefeSchrift(
      tester,
      luecke,
      was: 'Lücke „?“',
      familie: 'Fredoka',
      gewicht: FontWeight.w700,
      groesse: 60,
      skala: skala,
      farbe: BilderbuchFarben.lila,
    );
    final lueckenKasten = tester.getRect(
      find.ancestor(of: luecke, matching: find.byType(SizedBox)).first,
    );
    expect(
      lueckenKasten.width,
      closeTo(108 * skala, 1),
      reason: 'Lücke 108 breit',
    );
    expect(
      lueckenKasten.height,
      closeTo(96 * skala, 1),
      reason: 'Lücke 96 hoch',
    );
    // Sichtbar: der gestrichelte Lila-Rahmen der Lücke – Raster auf dem
    // Strich (Dicke 5; Strich 14 / Lücke 10): gut ein Drittel der Punkte ist
    // Lila. Der Strich liegt innerhalb der Dicke (2,5–5 dp vom Rand).
    final rahmenPunkte = <Offset>[
      for (final rand in [2.5 * skala, 5 * skala])
        for (var i = 1; i <= 16; i++)
          Offset(
            lueckenKasten.left + lueckenKasten.width * i / 17,
            lueckenKasten.top + rand,
          ),
    ];
    final rahmenFarben = await farbenAnPunkten(tester, rahmenPunkte);
    final lilaPunkte = rahmenFarben
        .where((c) => farbAbstand(c, BilderbuchFarben.lila) < 90)
        .length;
    expect(
      lilaPunkte,
      greaterThanOrEqualTo(6),
      reason:
          'Die Lücke trägt den gestrichelten Lila-Rahmen (Strich 14, Lücke 10) – nur $lilaPunkte von ${rahmenPunkte.length} Punkten Lila',
    );
    // Band: Verlauf Weiß → F6F3FF, sichtbar weiß oben.
    await erwarteFarbe(
      tester,
      Offset(bandSpruch.left + 24 * skala, bandSpruch.top + 8 * skala),
      BilderbuchFarben.karte,
      was: 'Spruch-Band (weiß oben)',
    );
    await erwarteFarbe(
      tester,
      Offset(bandSpruch.left + 24 * skala, bandSpruch.bottom - 8 * skala),
      BilderbuchFarben.spruchBis,
      was: 'Spruch-Band (#F6F3FF unten)',
      toleranz: 14,
    );

    // Antwort-Blasen: [anzahlBlasen] weiße Pillen 128 hoch (Touch nie unter
    // 72), 36 unter dem Band, Lücke 18, 40 außen, 64 zum Rand; Zahl in
    // Fredoka 700/52 Tinte, Radius 64, Unterrand 8 #D2C8FA.
    final blasenListe = blasen(tester);
    expect(
      blasenListe.length,
      anzahlBlasen,
      reason: 'Antwort-Blasen der Aufgabe ($anzahlBlasen erwartet)',
    );
    final blasenHoehe = BilderbuchSkala.touchMit(
      skala,
      BilderbuchMasse.antwortBlasenHoehe,
    );
    final zahlen = blasenListe.map((b) => b.$2).toSet();
    expect(
      zahlen.length,
      blasenListe.length,
      reason: 'Jede Blase zeigt eine andere Zahl',
    );
    expect(inScreen(find.byType(AntwortBlase)), findsNWidgets(anzahlBlasen));
    expect(
      zahlen.contains(rechne(spruchVon(tester))),
      isTrue,
      reason:
          'Das Ergebnis des Zauberspruchs steht auf einer Blase – Spruch „${spruchVon(tester)}“, Blasen $zahlen',
    );
    Rect? vorherige;
    for (var i = 0; i < blasenListe.length; i++) {
      final touch = antwortTouch(i);
      expect(touch.hitTestable(), findsOneWidget, reason: 'Antwort-Blase $i');
      final r = tester.getRect(touch);
      expect(
        r.height,
        closeTo(blasenHoehe, 1),
        reason:
            'Antwort-Blase $i ${blasenHoehe.toStringAsFixed(0)} hoch (128, nie unter 72)',
      );
      expect(
        r.top - bandSpruch.bottom,
        closeTo(36 * skala, 1),
        reason: 'Antwort-Blasen 36 unter dem Spruch-Band',
      );
      expect(
        r.bottom,
        closeTo(hoehe - 64 * skala, 1),
        reason: 'Antwort-Blasen 64 über dem unteren Rand',
      );
      if (i == 0) {
        // Erste und letzte Blase stehen bündig mit dem Spruch-Band (40 außen):
        // Entwurf `.antworten { padding: 0 40px; gap: 18px }` – die Lücke 18
        // liegt nur zwischen den Blasen. In jedem Duell-Zustand geprüft
        // (Kriterium 2: „Antwort-Blasen entsprechen dem Entwurf“).
        expect(
          r.left,
          closeTo(40 * skala, 1),
          reason:
              'Erste Antwort-Blase 40 außen, bündig mit dem Spruch-Band – gefunden ${r.left}',
        );
      } else {
        expect(
          r.left - vorherige!.right,
          closeTo(18 * skala, 1),
          reason: 'Lücke 18 zwischen den Blasen',
        );
        expect(
          r.width,
          closeTo(vorherige.width, 0.5),
          reason: 'Blasen gleich breit (grid 1fr)',
        );
      }
      if (i == blasenListe.length - 1) {
        expect(
          r.right,
          closeTo(breite - 40 * skala, 1),
          reason:
              'Letzte Antwort-Blase 40 außen, bündig mit dem Spruch-Band – gefunden ${r.right}',
        );
      }
      vorherige = r;
      final dekoBox = find
          .descendant(of: touch, matching: find.byType(DecoratedBox))
          .first;
      final deko =
          tester.widget<DecoratedBox>(dekoBox).decoration as BoxDecoration;
      expect(
        deko.color,
        BilderbuchFarben.karte,
        reason: 'Antwort-Blase $i weiß (.blasen .antwort)',
      );
      expect(
        deko.borderRadius,
        BorderRadius.circular(64 * skala),
        reason: 'Antwort-Blase $i Radius 64',
      );
      expect(
        deko.boxShadow?.first.color,
        BilderbuchFarben.spruchRand,
        reason: 'Unterrand der Blase $i #D2C8FA',
      );
      expect(
        deko.boxShadow?.first.offset,
        Offset(0, 8),
        reason: 'Unterrand der Blase $i 8 dp',
      );
      pruefeSchrift(
        tester,
        find.descendant(of: touch, matching: find.byType(Text)),
        was: 'Zahl auf Blase $i',
        familie: 'Fredoka',
        gewicht: FontWeight.w700,
        groesse: 52,
        skala: skala,
        farbe: BilderbuchFarben.ink,
      );
      await erwarteFarbe(
        tester,
        Offset(r.left + 10, r.center.dy),
        BilderbuchFarben.karte,
        was: 'Antwort-Blase $i (weiß)',
      );
    }

    // Aufbau von oben nach unten: Kopfleiste, Karten, Badges, Arena, Band,
    // Blasen – nichts überlappt, alles vollständig auf dem Bildschirm.
    for (final (name, r) in <(String, Rect)>[
      ('Zurück-Knopf', zurueckRect),
      ('Liga-Badge', ligaTouchRect),
      ('Lautsprecher-Knopf', tonRect),
      ('Karte „Du“', kindRect),
      ('Karte „Funki“', dracheKarteRect),
      ('Serie-Badge', serieRect),
      ('Punkte-Badge', punkteRect),
      ('Funki', funkiRect),
      ('Funkis Sprechblase', blaseRect),
      ('Spruch-Band', bandSpruch),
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
      kindRect.top,
      greaterThanOrEqualTo(kopfUnten - 1),
      reason: 'Karten unter der Kopfleiste',
    );
    expect(
      kindRect.right,
      lessThanOrEqualTo(vsRect.left),
      reason: 'Karte „Du“ vor „VS“',
    );
    expect(
      dracheKarteRect.left,
      greaterThanOrEqualTo(vsRect.right),
      reason: 'Karte „Funki“ nach „VS“',
    );
    expect(
      serieRect.top,
      greaterThanOrEqualTo(kindRect.bottom - 1),
      reason: 'Badges unter den Karten',
    );
    expect(
      arenaRect.top,
      greaterThanOrEqualTo(serieRect.bottom - 1),
      reason: 'Arena unter den Badges',
    );
    expect(
      bandSpruch.top,
      greaterThanOrEqualTo(arenaRect.bottom - 1),
      reason: 'Spruch-Band unter der Arena',
    );
    expect(
      funkiRect.bottom,
      lessThanOrEqualTo(bandSpruch.top),
      reason: 'Funki über dem Spruch-Band',
    );
    expect(blasenListe, isNotEmpty);
    for (var i = 0; i < blasenListe.length; i++) {
      expect(
        tester.getRect(antwortTouch(i)).top,
        greaterThanOrEqualTo(bandSpruch.bottom - 1),
        reason: 'Blasen unter dem Spruch-Band',
      );
    }
    expect(
      tester.takeException(),
      isNull,
      reason: 'Bei $mass darf nichts überlaufen',
    );
  }

  /// Alle tappbaren Flächen des Duells (InkWell, GestureDetector, Knöpfe)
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

  /// Jede weitere tappbare Fläche des Duells ist mindestens 72 dp breit und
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

  /// Touch-Ziele der Kopfleiste und der Antwort-Blasen – in jedem Zustand.
  void pruefeTouchZiele(WidgetTester tester, String wann) {
    pruefeZiel(tester, zurueckKnopf(), wann, 'touch-zurueck');
    pruefeZiel(tester, tonKnopf(), wann, 'touch-ton');
    pruefeZiel(tester, ligaTouch(), wann, 'touch-liga-info');
    final ink = find.descendant(
      of: ligaTouch(),
      matching: find.byType(InkWell),
    );
    expect(ink, findsOneWidget, reason: '$wann: Ink-Fläche des Liga-Badges');
    final inkSize = tester.getSize(ink);
    expect(
      inkSize.height,
      greaterThanOrEqualTo(72),
      reason: '$wann: tappbare Fläche des Liga-Badges zu klein: $inkSize',
    );
    expect(
      inkSize.width,
      greaterThanOrEqualTo(72),
      reason: '$wann: tappbare Fläche des Liga-Badges zu schmal: $inkSize',
    );
    for (var i = 0; i < 6; i++) {
      if (antwort(i).evaluate().isEmpty) break;
      pruefeZiel(tester, antwortTouch(i), wann, 'touch-antwort-duell-$i');
      final blaseInk = find.descendant(
        of: antwortTouch(i),
        matching: find.byType(InkWell),
      );
      expect(
        blaseInk,
        findsOneWidget,
        reason: '$wann: Ink-Fläche der Blase $i',
      );
      expect(
        tester.getSize(blaseInk).height,
        greaterThanOrEqualTo(72),
        reason: '$wann: tappbare Fläche der Blase $i zu klein',
      );
    }
    pruefeAlleFlaechen(tester, wann);
  }

  setUpAll(ladeBilderbuchSchriften);

  // ---- Kriterium 1: Öffnet sich gemäß Entwurf 07 mit Arena und Funki ----

  for (final (name, groesse) in geraete) {
    testWidgets('AP7-1a: App starten → Karte „Rechen-Duell“ → Duell 07 mit Kopfleiste '
        'und Liga-Badge, Spielerkarten, Badges, Arena mit Funki und Sprechblase, '
        'Spruch-Band und Antwort-Blasen; Liga-Badge öffnet die Ligen; Zurück '
        'führt zum Home ($name dp, echte App)', (tester) async {
      await starteApp(tester, groesse);
      expect(screen(), findsNothing);
      pruefeZiel(
        tester,
        find.byKey(homeDuell).hitTestable(),
        'Home',
        'home-duell',
      );
      expect(
        find.text('Rechen-Duell'),
        findsOneWidget,
        reason: 'Karte „Rechen-Duell“ auf dem Home-Screen',
      );

      await oeffneDuell(tester);
      // Bildschirmfoto für den Owner (kein Kriterium) – vor den Prüfungen,
      // damit das Bild auch bei einem abweichenden Stand entsteht.
      await bildschirmfoto(tester, 'ap7-duell-start-$name');
      final spruch = spruchVon(tester);
      await pruefeDuell(
        tester,
        groesse: groesse,
        kindSterne: 0,
        dracheSterne: 0,
        richtige: 0,
        multiplikator: 1,
        punkte: 0,
        liga: DuellLiga.holz,
        anzahlBlasen: 3,
      );
      expect(
        RegExp(r'^(\d+)\s*([+−])\s*(\d+)$').hasMatch(spruch),
        isTrue,
        reason:
            'Start bei Klasse 1: kleine Plus-/Minus-Aufgabe (gelesen: „$spruch“)',
      );
      expect(
        spruch,
        '11 − 5',
        reason: 'Seed 42: erste Aufgabe „11 − 5“ (Blasen 4/6/8) –pixelstabiler Golden',
      );
      expect(blasen(tester).map((b) => b.$2).toSet(), {
        4,
        6,
        8,
      }, reason: 'Antwort-Blasen 4/6/8 (Seed 42)');

      // Liga-Badge ist der Zugang zur Liga-Übersicht (Entwurf 07 hat keinen
      // eigenen Knopf): Tippen öffnet die Ligen (08_ligen, „Ligen“), zurück
      // geht es ins Duell.
      await tester.tap(ligaTouch());
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        ligaScreen().hitTestable(),
        findsOneWidget,
        reason: 'Das Liga-Badge öffnet die Liga-Übersicht',
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'Liga-Übersicht ohne Überlauf',
      );
      for (var i = 0; i < 4; i++) {
        final karte = find.byKey(ValueKey<String>('liga-karte-$i'));
        expect(karte, findsOneWidget, reason: 'Liga-Karte $i');
        final r = tester.getRect(karte);
        expect(r.left, greaterThanOrEqualTo(-0.5));
        expect(r.top, greaterThanOrEqualTo(-0.5));
        expect(r.right, lessThanOrEqualTo(groesse.width + 0.5));
        expect(
          r.bottom,
          lessThanOrEqualTo(groesse.height + 0.5),
          reason: 'Liga-Karte $i vollständig auf dem Bildschirm',
        );
      }
      // Der Zurück-Knopf der Liga-Übersicht (08_ligen) führt zurück ins
      // Duell; Aufbau, Medaillen und Touch-Größen der Übersicht prüft AP8.
      expect(
        find.byKey(const ValueKey<String>('liga-zurueck')).hitTestable(),
        findsOneWidget,
        reason: 'Zurück-Knopf der Liga-Übersicht',
      );
      await tester.tap(find.byKey(const ValueKey<String>('liga-zurueck')));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 200));
        if (ligaScreen().evaluate().isEmpty) break;
      }
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        ligaScreen(),
        findsNothing,
        reason: 'Zurück schließt die Liga-Übersicht',
      );
      expect(
        screen().hitTestable(),
        findsOneWidget,
        reason: 'Zurück aus den Ligen: das Duell läuft weiter',
      );
      expect(
        spruchVon(tester),
        spruch,
        reason: 'Dieselbe Aufgabe bleibt gestellt',
      );

      // Zurück-Knopf: zurück zum Home-Screen, von dort wieder hinein.
      await tester.tap(zurueckKnopf());
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (find.byKey(homeDuell).hitTestable().evaluate().isNotEmpty) break;
      }
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 400));
      erwarteHomeScreen(tester);
      expect(screen(), findsNothing, reason: 'Zurück schließt das Duell');
      await oeffneDuell(tester);
      expect(screen().hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  // ---- Kriterium 1 (Ablauf): Kind spielt das Duell ----------------------

  for (final (name, groesse) in geraete) {
    testWidgets('AP7-1b: Zauberspruch lesen und ausrechnen → richtige Blase: Lob-Band, '
        'Stern für „Du“, Punkte → nächste Aufgabe → falsche Blase: Funki holt '
        'den Stern der Aufgabe, dargestellt wie nach Time-out (Blase „Ich hab’s! '
        'N“, Blasen gesperrt, kein Abzug) → nächste Aufgabe → Funki tippt nach '
        'einer Weile selbst (Sprechblase) → fünf Sterne: „Duell gewonnen!“ → '
        '„Nochmal“ startet ein frisches Duell → „Fertig“ → Home ($name dp)', (tester) async {
      await starteApp(tester, groesse);
      await oeffneDuell(tester);
      final skala = BilderbuchSkala.fuer(groesse);

      // Richtige Antwort: Lob-Band statt Spruch-Band (gleiche Höhe), die
      // Blasen bleiben, ein Stern für „Du“, 10 Punkte, Serie 1.
      final aufgabe1 = spruchVon(tester);
      await tippeBlase(tester, rechne(aufgabe1));
      expect(
        lob().hitTestable(),
        findsOneWidget,
        reason: 'Der Treffer wird gefeiert (Lob-Band duell-lob)',
      );
      expect(find.text(DuellTexte.lob), findsOneWidget);
      pruefeSchrift(
        tester,
        find.text(DuellTexte.lob),
        was: 'Lob-Band',
        familie: 'Fredoka',
        gewicht: FontWeight.w700,
        groesse: 52,
        skala: skala,
        farbe: BilderbuchFarben.lilaDunkel,
      );
      expect(
        spruch(),
        findsNothing,
        reason: 'Während des Lobs steht kein Spruch-Band',
      );
      expect(
        tester.getRect(lob()).height,
        closeTo(132 * skala, 1),
        reason: 'Lob-Band so hoch wie das Spruch-Band (nichts springt)',
      );
      expect(
        antwort(0),
        findsOneWidget,
        reason: 'Die Blasen bleiben während des Lobs stehen',
      );
      expect(
        gefuellteSterne(tester, DuellKeys.kindSterne),
        1,
        reason: 'Die richtige Antwort gibt den Stern für „Du“',
      );
      expect(
        find.descendant(
          of: find.byKey(DuellKeys.kindSterne),
          matching: bild(BilderbuchAssets.stern),
        ),
        findsOneWidget,
      );
      expect(
        punkteStand(tester),
        10,
        reason: 'Erste richtige Antwort: 10 Basis-Punkte',
      );
      expect(serieRichtige(tester), 1);
      expect(serieMultiplikator(tester), 1);
      expect(hinweis(), findsNothing);
      expect(dracheBlase(), findsNothing, reason: 'Zum Lob schweigt Funki');
      expect(
        assetVon(funkiGrafik(tester)),
        BilderbuchAssets.dracheFreut,
        reason: 'Funki freut sich über den Treffer (`drache_freut`)',
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'Lob-Zustand ohne Überlauf',
      );
      await tester.pump(const Duration(milliseconds: 1480));

      // Nächste Aufgabe: Spruch-Band wieder da, Funki überlegt, Blasen neu.
      expect(
        spruch(),
        findsOneWidget,
        reason: 'Nach dem Lob steht die nächste Aufgabe',
      );
      final aufgabe2 = spruchVon(tester);
      expect(
        aufgabe2,
        isNot(aufgabe1),
        reason: 'Die nächste Aufgabe ist eine andere',
      );
      expect(assetVon(funkiGrafik(tester)), BilderbuchAssets.dracheDenkt);

      // Falsche Blase (AP3, Issue 37): Die Aufgabe geht sofort an Funki –
      // dargestellt wie sein Treffer nach Time-out. Funki freut sich, seine
      // Blase nennt die richtige Antwort („Ich hab’s! N“), statt des
      // Spruch-Bands steht das Band (gleiche Höhe; seit dem Trost-Auftrag mit
      // dem Trost „Funki war schneller! Gleich klappt’s.“ statt des Lobs), die
      // Blasen bleiben (gesperrt, nicht orange, kein Wackeln); ein Stern für
      // Funki, die Sterne des Kindes bleiben, kein Punktabzug, die Serie
      // beginnt von vorn; kein Hinweis, kein rotes X.
      final richtig = rechne(aufgabe2);
      final falschIndex = blasen(tester).indexWhere((b) => b.$2 != richtig);
      final blasenRuhig =
          tester.getRect(antwortTouch(falschIndex)).left -
          tester.getRect(antwort(falschIndex)).left;
      await tester.tap(antwortTouch(falschIndex).hitTestable());
      // Erster Frame baut die Verlust-Darstellung; nach 60 ms steht sie.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        assetVon(funkiGrafik(tester)),
        BilderbuchAssets.dracheFreut,
        reason: 'Funki freut sich über den Stern (`drache_freut`) wie nach Time-out',
      );
      expect(
        inScreen(key('duell-drache-denkt')),
        findsNothing,
        reason: 'Funki überlegt nicht mehr',
      );
      expect(
        inScreen(key('duell-drache-wahl')).hitTestable(),
        findsOneWidget,
        reason: 'Funkis Sprechblase steht neben ihm',
      );
      expect(
        textUnter(
          tester,
          inScreen(key('duell-drache-wahl')),
          dracheRichtigMuster,
          'Funkis Sprechblase',
        ),
        'Ich hab’s! $richtig',
        reason: 'Funkis Blase nennt die richtige Antwort von „$aufgabe2“',
      );
      expect(
        lob().hitTestable(),
        findsOneWidget,
        reason: 'Das Band steht statt des Spruch-Bands (wie nach Time-out)',
      );
      expect(
        inScreen(key('duell-funki-schneller')),
        findsOneWidget,
        reason: 'Der Trost-Zustand des Bands trägt seinen eigenen Key',
      );
      expect(
        find.text(DuellTexte.funkiSchneller),
        findsOneWidget,
        reason: 'Holt Funki den Punkt, steht der Trost „Funki war schneller! '
            'Gleich klappt’s.“ im Band',
      );
      expect(
        find.text(DuellTexte.lob),
        findsNothing,
        reason: 'Kein Lob „Super! Weiter geht’s!“, wenn Funki den Punkt holt',
      );
      expect(
        spruch(),
        findsNothing,
        reason: 'Die verlorene Aufgabe steht nicht mehr auf dem Band',
      );
      expect(
        tester.getRect(lob()).height,
        closeTo(132 * skala, 1),
        reason: 'Lob-Band so hoch wie das Spruch-Band (nichts springt)',
      );
      expect(
        antwort(0),
        findsOneWidget,
        reason: 'Die Blasen bleiben während der Verlust-Darstellung stehen',
      );
      expect(
        gefuellteSterne(tester, DuellKeys.dracheSterne),
        1,
        reason: 'Der Stern der Aufgabe liegt bei Funki',
      );
      expect(
        gefuellteSterne(tester, DuellKeys.kindSterne),
        1,
        reason: 'Die Sterne des Kindes bleiben nach einer falschen Antwort',
      );
      expect(
        punkteStand(tester),
        10,
        reason: 'Kein Punktabzug nach einer falschen Antwort',
      );
      expect(
        serieRichtige(tester),
        0,
        reason: 'Die Serie beginnt nach einer falschen Antwort von vorn',
      );
      expect(
        hinweis(),
        findsNothing,
        reason: 'Kein Hinweis – die Darstellung ist die nach Time-out',
      );
      expect(
        find.text(DuellTexte.hinweis),
        findsNothing,
        reason: 'Der frühere Hinweis „Fast! Tipp noch einmal.“ ist seit AP3 weg',
      );
      expect(
        find.byIcon(Icons.close),
        findsNothing,
        reason: 'Kein rotes X, keine Bestrafung',
      );
      // Die getippte Blase ist gesperrt (Lila-Hell wie nach Time-out), nicht
      // orange und wackelt nicht.
      final blaseDeko =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: antwortTouch(falschIndex),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(
        blaseDeko.color,
        BilderbuchFarben.lilaHell,
        reason:
            'Die falsch getippte Blase ist gesperrt (Lila-Hell), nicht '
            'orange: ${blaseDeko.color}',
      );
      final wobbleVersatz =
          (tester.getRect(antwortTouch(falschIndex)).left -
              tester.getRect(antwort(falschIndex)).left) -
          blasenRuhig;
      expect(
        wobbleVersatz.abs(),
        lessThan(0.5),
        reason:
            'Die falsch getippte Blase wackelt nicht (seitlicher Versatz '
            '$wobbleVersatz)',
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'Verlust-Zustand ohne Überlauf',
      );

      // Gesperrt: Ein Tipp auf die richtige Blase hat keine Wirkung mehr –
      // die Aufgabe ist entschieden.
      await tippeBlase(tester, richtig);
      expect(
        gefuellteSterne(tester, DuellKeys.kindSterne),
        1,
        reason: 'Die richtige Blase ist gesperrt: kein Stern für das Kind',
      );
      expect(
        spruch(),
        findsNothing,
        reason: 'Während der Verlust-Darstellung kommt keine neue Aufgabe',
      );
      expect(lob(), findsOneWidget);

      // Nach der kurzen Verlust-Darstellung (1,4 s) steht die nächste
      // Aufgabe, Funki rechnet wieder.
      await tester.pump(const Duration(milliseconds: 1480));
      expect(
        spruch(),
        findsOneWidget,
        reason: 'Nach Funkis Stern steht die nächste Aufgabe',
      );
      final aufgabe3 = spruchVon(tester);
      expect(
        aufgabe3,
        isNot(aufgabe2),
        reason: 'Die verlorene Aufgabe kommt nicht wieder',
      );
      expect(assetVon(funkiGrafik(tester)), BilderbuchAssets.dracheDenkt);

      // Funki tippt nach einer Weile selbst: seine Sprechblase steht neben
      // ihm („Hmm … vielleicht N?“ oder „Ich hab’s! N“), die Blase denkt
      // nicht mehr.
      await warteAufFunki(tester);
      expect(
        inScreen(key('duell-drache-denkt')),
        findsNothing,
        reason: 'Funki hat getippt',
      );
      expect(
        inScreen(key('duell-drache-wahl')),
        findsOneWidget,
        reason: 'Funkis Wahl steht in seiner Sprechblase',
      );
      final funkiText = tester
          .widget<Text>(
            find.descendant(
              of: inScreen(key('duell-drache-wahl')),
              matching: find.byType(Text),
            ),
          )
          .data!;
      final funkiRichtig = dracheRichtigMuster.hasMatch(funkiText);
      expect(
        funkiRichtig || dracheMurmeltMuster.hasMatch(funkiText),
        isTrue,
        reason: 'Funki sagt seine Antwort an – gelesen: „$funkiText“',
      );
      final funkiBild = assetVon(funkiGrafik(tester))!;
      if (funkiRichtig) {
        expect(
          funkiBild,
          BilderbuchAssets.dracheFreut,
          reason: 'Funki freut sich über seinen Treffer',
        );
        expect(
          gefuellteSterne(tester, DuellKeys.dracheSterne),
          2,
          reason: 'Funkis Treffer gibt ihm den Stern (der zweite)',
        );
        await tester.pump(const Duration(milliseconds: 1480));
        expect(
          spruchVon(tester),
          isNot(aufgabe3),
          reason: 'Nach Funkis Treffer kommt die nächste Aufgabe',
        );
      } else {
        expect(
          funkiBild,
          BilderbuchAssets.drache,
          reason: 'Funki murmelt daneben (`drache`)',
        );
        expect(
          gefuellteSterne(tester, DuellKeys.dracheSterne),
          1,
          reason:
              'Funki bekommt für sein Murmeln keinen weiteren Stern (nur '
              'den aus der falschen Antwort)',
        );
        expect(
          spruchVon(tester),
          aufgabe3,
          reason: 'Bei daneben gemurmeltem Funki bleibt die Aufgabe',
        );
        expect(
          gefuellteSterne(tester, DuellKeys.kindSterne),
          1,
          reason: 'Funkis Tipp ändert nichts am Punktestand des Kindes',
        );
      }
      expect(
        tester.takeException(),
        isNull,
        reason: 'Funki-getippt-Zustand ohne Überlauf',
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap7-duell-funki-$name');

      // Restliches Duell gewinnen: Ergebnis-Anzeige, „Nochmal“ startet ein
      // frisches Duell, „Fertig“ führt zum Home.
      await spieleBisRundenende(tester);
      expect(
        rundenEnde().hitTestable(),
        findsOneWidget,
        reason: 'Rundenende nach fünf Sternen',
      );
      expect(find.text('Duell gewonnen!'), findsOneWidget);
      expect(
        gefuellteSterne(tester, DuellKeys.kindSterne),
        5,
        reason: '„Du“ zeigt fünf Sterne',
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'Rundenende ohne Überlauf',
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap7-duell-rundenende-$name');

      await tester.tap(find.byKey(DuellKeys.nochmal));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      for (var i = 0; i < 8; i++) {
        if (find.byType(DuellScreen).evaluate().length == 1) break;
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(
        find.byType(DuellScreen),
        findsOneWidget,
        reason: 'Nach „Nochmal“ läuft genau ein Duell',
      );
      expect(
        spruch(),
        findsOneWidget,
        reason: 'Das frische Duell stellt eine Aufgabe',
      );
      expect(rundenEnde(), findsNothing);
      expect(
        gefuellteSterne(tester, DuellKeys.kindSterne),
        0,
        reason: 'Frisches Duell: keine Sterne',
      );
      expect(punkteStand(tester), 0);
      expect(find.text(DuellTexte.lob), findsNothing);
      await ladeBilder(tester);
      await pruefeDuell(
        tester,
        groesse: groesse,
        kindSterne: 0,
        dracheSterne: 0,
        richtige: 0,
        multiplikator: 1,
        punkte: 0,
        liga: DuellLiga.holz,
        anzahlBlasen: 3,
      );

      await spieleBisRundenende(tester);
      expect(find.text('Duell gewonnen!'), findsOneWidget);
      await tester.tap(find.byKey(DuellKeys.fertig));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 400));
        if (find.byType(DuellScreen).evaluate().isEmpty) break;
      }
      await tester.pump(const Duration(milliseconds: 400));
      erwarteHomeScreen(tester);
      expect(screen(), findsNothing, reason: '„Fertig“ schließt das Duell');
      expect(tester.takeException(), isNull);
    }, timeout: const Timeout(Duration(minutes: 6)));
  }

  // ---- Kriterium 2: Spielerkarten und Antwort-Blasen wie im Entwurf ----

  // Entwurf 07 zeigt den Stand Silber-Liga (Klasse 3: „6 × 4“, vier Blasen),
  // „Du“ mit drei Sternen, „3 richtig · ×2“: Mit vorbelegtem Fortschritt
  // (Seam `progressController`) beginnt das Duell genau dort; nach drei
  // richtigen Antworten steht der Entwurfs-Stand – bis auf Funkis Sterne und
  // die (illustrativen) 240 Punkte, die das Punkteschema (10 × Multiplikator)
  // nicht hergibt.
  for (final (name, groesse) in geraete) {
    testWidgets('AP7-2: Silber-Liga, Klasse 3: Spielerkarten „Du“/„Funki“ mit Avatar, '
        'Name und fünf Sternen als Grafiken, „VS“; drei richtige Antworten → '
        '„Du“ drei Sterne, „3 richtig · ×2“; vier Antwort-Blasen als weiße '
        'Pillen mit Fredoka-Zahl, Rechenzeichen in Lila, Lücke gestrichelt '
        '($name dp)', (tester) async {
      await starteApp(
        tester,
        groesse,
        fortschritt: const ProgressState(
          lernstand: Lernstand(klasse: 3),
          duellLiga: 2,
          duellUrkunden: 2,
        ),
      );
      await oeffneDuell(tester);
      final spruch = spruchVon(tester);
      expect(
        rechenMuster.hasMatch(spruch) || spruch.contains('Wie viele'),
        isTrue,
        reason:
            'Klasse 3: Malnehmen, Teilen oder Sachaufgabe (Entwurf „6 × 4“) – gelesen: „$spruch“',
      );
      // Pixel-Golden des Entwurfsstands (Silber-Liga, Klasse 3, vier Blasen)
      // – läuft mit GOLDENS=1, Erzeugung mit `--update-goldens`; vor den
      // Prüfungen, damit das Bild auch bei einem abweichenden Stand entsteht.
      if (goldensAn) {
        await expectLater(
          find.byType(LernolinoApp),
          matchesGoldenFile('goldens/ap7_rechen_duell_entwurfsstand_$name.png'),
        );
      }
      await pruefeDuell(
        tester,
        groesse: groesse,
        kindSterne: 0,
        dracheSterne: 0,
        richtige: 0,
        multiplikator: 1,
        punkte: 0,
        liga: DuellLiga.silber,
        anzahlBlasen: 4,
      );

      // Drei richtige Antworten: „Du“ drei Sterne, Serie 3 → ×2, 40 Punkte.
      for (var i = 1; i <= 3; i++) {
        await loeseFrage(tester);
      }
      expect(
        gefuellteSterne(tester, DuellKeys.kindSterne),
        3,
        reason: '„Du“ zeigt drei Sterne wie im Entwurf',
      );
      expect(serieRichtige(tester), 3);
      expect(
        serieMultiplikator(tester),
        2,
        reason: 'Ab 3 richtigen in Folge ×2 (Entwurf „3 richtig · ×2“)',
      );
      expect(punkteStand(tester), 40, reason: '10 + 10 + 20 Punkte');
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap7-duell-entwurfsstand-$name');
      await pruefeDuell(
        tester,
        groesse: groesse,
        kindSterne: 3,
        dracheSterne: 0,
        richtige: 3,
        multiplikator: 2,
        punkte: 40,
        liga: DuellLiga.silber,
        anzahlBlasen: 4,
      );
      expect(tester.takeException(), isNull);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  // ---- Kriterium 3: Golden 07_rechen_duell, beide Größen, kein Überlauf --

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP7-3: Golden 07_rechen_duell $name dp (erste Aufgabe, über die echte '
      'App) – grün, kein Überlauf',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffneDuell(tester);
        expect(
          tester.takeException(),
          isNull,
          reason: 'Kein Überlauf bei $name dp',
        );
        expect(screen().hitTestable(), findsOneWidget);
        await bildschirmfoto(tester, 'ap7-duell-start-$name');

        // Pixel-Golden (projektweiter Standard: läuft mit GOLDENS=1, Erzeugung
        // mit `flutter test --dart-define=GOLDENS=1 --update-goldens
        // test/abnahme/ap7_rechen_duell_abnahme_test.dart`).
        if (goldensAn) {
          await expectLater(
            find.byType(LernolinoApp),
            matchesGoldenFile('goldens/ap7_rechen_duell_$name.png'),
          );
        }
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 4: Touch-Ziele ≥ 72 dp ---------------------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP7-4: Home-Karte, Zurück-Knopf, Liga-Badge (auch ober- und unterhalb '
      'des Bandes), Lautsprecher, Antwort-Blasen, „Nochmal“/„Fertig“ und alle '
      'Touch-Flächen des Duells sind bei $name dp mindestens 72 dp groß – '
      'frisch, gedrückt, im Verlust-Zustand (falsche Antwort), im Lob-Zustand, '
      'am Rundenende und in der Liga-Übersicht',
      (tester) async {
        await starteApp(tester, groesse);
        pruefeZiel(
          tester,
          find.byKey(homeDuell).hitTestable(),
          'Home',
          'home-duell',
        );
        await oeffneDuell(tester);
        pruefeTouchZiele(tester, 'Frage-Zustand frisch ($name)');

        // Auch während eine Blase gedrückt wird (sie schrumpft kurz) bleibt
        // die Fläche 72 dp.
        final gesten = await tester.startGesture(
          tester.getCenter(antwortTouch(0)),
        );
        await tester.pump(const Duration(milliseconds: 200));
        pruefeZiel(
          tester,
          antwortTouch(0),
          'Blase gedrückt ($name)',
          'touch-antwort-duell-0',
        );
        await gesten.up();
        await tester.pump(const Duration(milliseconds: 200));

        // Tipp 1 dp über und unter dem Band des Liga-Badges: die Ink-Fläche
        // füllt das Touch-Ziel komplett – dort ist das Badge tappbar.
        final bandRect = tester.getRect(ligaBand());
        final touchRect = tester.getRect(ligaTouch());
        expect(
          touchRect.top,
          lessThanOrEqualTo(bandRect.top - 5),
          reason: 'Über dem Band ist Platz in der Touch-Fläche ($name)',
        );
        await tester.tapAt(Offset(touchRect.center.dx, touchRect.top + 1));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          ligaScreen().hitTestable(),
          findsOneWidget,
          reason: 'Tipp 1 dp über dem Band öffnet die Ligen',
        );
        expect(
          find.byKey(const ValueKey<String>('liga-zurueck')).hitTestable(),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey<String>('liga-zurueck')));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 200));
          if (ligaScreen().evaluate().isEmpty) break;
        }
        await tester.pump(const Duration(milliseconds: 300));
        expect(ligaScreen(), findsNothing);
        expect(screen().hitTestable(), findsOneWidget);

        // Falsche Antwort (AP3): Verlust-Zustand – Funki holt den Stern der
        // Aufgabe, dargestellt wie nach Time-out; kein Hinweis mehr, alles
        // bleibt Touch-Ziel.
        final aufgabe = spruchVon(tester);
        final falsch = blasen(tester)
            .firstWhere((b) => b.$2 != rechne(aufgabe));
        await tester.tap(antwortTouch(falsch.$1).hitTestable());
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          inScreen(key('duell-drache-wahl')),
          findsOneWidget,
          reason: 'Funki hat den Stern der Aufgabe (Verlust-Zustand)',
        );
        expect(
          hinweis(),
          findsNothing,
          reason: 'Seit AP3 steht nach einer falschen Antwort kein Hinweis',
        );
        pruefeTouchZiele(tester, 'Verlust-Zustand ($name)');
        // Nach der kurzen Verlust-Darstellung steht die nächste Aufgabe.
        await tester.pump(const Duration(milliseconds: 1480));
        expect(
          spruch(),
          findsOneWidget,
          reason: 'Nach der Verlust-Darstellung steht die nächste Aufgabe',
        );

        // Richtige Antwort: Lob-Zustand (Blasen bleiben, reagieren nicht).
        await tippeBlase(tester, rechne(spruchVon(tester)));
        expect(lob(), findsOneWidget);
        pruefeTouchZiele(tester, 'Lob-Zustand ($name)');
        await tester.pump(const Duration(milliseconds: 1480));

        // Runde zu Ende spielen: „Nochmal“ und „Fertig“ ≥ 72 dp.
        await spieleBisRundenende(tester);
        expect(rundenEnde().hitTestable(), findsOneWidget);
        pruefeZiel(
          tester,
          find.byKey(DuellKeys.nochmal).hitTestable(),
          'Rundenende ($name)',
          'duell-nochmal',
        );
        pruefeZiel(
          tester,
          find.byKey(DuellKeys.fertig).hitTestable(),
          'Rundenende ($name)',
          'duell-fertig',
        );
        for (final (flaeche, size) in alleTouchFlaechen(tester)) {
          expect(
            size.width,
            greaterThanOrEqualTo(72),
            reason:
                'Rundenende ($name): Touch-Fläche $flaeche zu schmal: $size',
          );
          expect(
            size.height,
            greaterThanOrEqualTo(72),
            reason: 'Rundenende ($name): Touch-Fläche $flaeche zu klein: $size',
          );
        }
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 6)),
    );
  }
}
