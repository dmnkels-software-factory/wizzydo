import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/sterne_reihe.dart';
import 'package:lernolino/ui/widgets/untere_navigation.dart';
import 'package:lernolino/ui/widgets/wizzy_sprechblase.dart';

import '../golden/golden_helfer.dart';

/// Abnahme AP1 – Grundlage und Home-Screen im Bilderbuch-Stil
/// (UI-Upgrade, PR #25). Kriterien der Spezifikation:
///
/// 1. „App startet und zeigt den Home-Screen gemäß Entwurf 01_home mit
///    2×2-Spieleauswahl als Karten mit Illustration und Sternen.“
/// 2. „Golden-Test für 01_home in 800×1280 und 600×960 ist grün, kein
///    Überlauf.“
/// 3. „Touch-Ziele auf dem Home-Screen sind mindestens 72 dp groß.“
///
/// Gespielt wie ein Kind es erlebt: App öffnen und den Home-Screen sehen
/// (echte App-Wurzel aus `main.dart`), auf beiden Zielgeräten (Fire HD 10
/// 600×960 dp, Lenovo M10 Plus 800×1280 dp) den Bildschirm gegen den Entwurf
/// vergleichen und die Touch-Flächen nachmessen. Die Schriften Fredoka und
/// Nunito werden geladen, damit Text und Ziffern lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final goldensAn = goldensAktiv();

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const kleinGeraet = Size(600, 960);
  const grossGeraet = Size(800, 1280);

  /// Alle Touch-Ziele des Home-Screens (Konvention Bausteine: Keys
  /// `home-<id>` bzw. `touch-<id>`).
  const touchZiele = <String>[
    'home-puzzle',
    'home-schatzsuche',
    'home-markt',
    'home-duell',
    'touch-nav-spielen',
    'touch-nav-buch',
    'touch-ton',
    'touch-sprechblase',
  ];

  /// Fortschritt wie im Entwurf 01_home: Stufe 4, 24 Sterne, 38 Münzen,
  /// Puzzeln 7/15, Schatzsuche 2/4, Mathe-Markt 1/4, Rechen-Duell 0/4.
  const standDerEntwurfs = ProgressState(
    solvedPuzzles: 7,
    xp: 24,
    schatzSticker: 2,
    marktSticker: 1,
    muenzen: 38,
    lernstand: Lernstand(klasse: 4),
  );

  Finder key(String id) => find.byKey(ValueKey<String>(id));

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Lässt die Grafiken dekodieren (Image.asset dekodiert asynchron – in
  /// Tests nur über runAsync + precacheImage), damit Illustrationen und
  /// Hintergrund im Golden/Bildschirmfoto sichtbar sind.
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

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße.
  Future<void> starteApp(WidgetTester tester, Size groesse) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(const LernolinoApp());
    await tester.pump(const Duration(milliseconds: 400));
    await ladeBilder(tester);
  }

  /// Pumpt den Home-Screen 01_home allein in der Zielgröße (wie die
  /// Abnahme-Goldens der früheren Pakete: bewusst der Bildschirm selbst,
  /// deterministisch, mit dem Fortschritt [stand]).
  Future<void> pumpeHome(
    WidgetTester tester, {
    required Size groesse,
    required ProgressState stand,
  }) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.bilderbuch,
        home: HomeScreen(
          stand: stand,
          onSpiel: (_) {},
          onReiter: (_) {},
          onTon: () {},
          onSprechen: () {},
        ),
      ),
    );
    await ladeBilder(tester);
    await tester.pumpAndSettle();
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> bildschirmfoto(WidgetTester tester, Finder wurzel, String name) async {
    Directory('build/abnahme-bilder').createSync(recursive: true);
    final vorher = autoUpdateGoldenFiles;
    autoUpdateGoldenFiles = true;
    try {
      await expectLater(
        wurzel,
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } finally {
      autoUpdateGoldenFiles = vorher;
    }
  }

  /// Prüft den sichtbaren Home-Screen gegen den Entwurf 01_home: Aufbau,
  /// Texte und Zähler aus [stand], 2×2-Karten mit Illustration und Sternen,
  /// untere Navigation, kein Überlauf, alles vollständig auf dem Bildschirm
  /// und alle Touch-Ziele ≥ 72 dp.
  void pruefeHomeScreen(
    WidgetTester tester, {
    required Size groesse,
    required ProgressState stand,
  }) {
    expect(
      tester.takeException(),
      isNull,
      reason:
          'Bei ${groesse.width.toInt()}×${groesse.height.toInt()} dp darf '
          'nichts überlaufen (RenderFlex-Overflow o. ä.).',
    );

    // Kopfleiste mit Stufen-, Stern- und Münz-Pille; Wizzy-Sprechblase.
    expect(find.text(HomeTexte.begruessung), findsOneWidget);
    expect(find.text('Was spielen wir heute?'), findsOneWidget);
    expect(find.byType(Kopfleiste), findsOneWidget);
    expect(find.byType(WizzySprechblase), findsOneWidget);
    expect(find.byType(UntereNavigation), findsOneWidget);
    expect(find.text('Stufe ${stand.klasse}'), findsOneWidget);
    final kopf = find.byType(Kopfleiste);
    expect(
      find.descendant(of: kopf, matching: find.text('${stand.xp}')),
      findsOneWidget,
      reason: 'Stern-Pille zeigt die Sterne (XP)',
    );
    expect(
      find.descendant(of: kopf, matching: find.text('${stand.muenzen}')),
      findsOneWidget,
      reason: 'Münz-Pille zeigt den Münzbestand',
    );

    // Untere Navigation mit den Reitern Spielen (aktiv) und Stickerbuch.
    final nav = find.byType(UntereNavigation);
    expect(find.descendant(of: nav, matching: find.text('Spielen')), findsOneWidget);
    expect(
      find.descendant(of: nav, matching: find.text('Stickerbuch')),
      findsOneWidget,
    );

    // Vier Karten mit Titel, Fortschritts-Zähler, Illustration und Sternen.
    final erwartet = <String, (String, String)>{
      'home-puzzle': ('Puzzeln', '${stand.solvedPuzzles} / ${ProgressState.totalPuzzles}'),
      'home-schatzsuche': (
        'Schatzsuche',
        '${stand.schatzSticker} / ${ProgressState.schatzStickerCount}',
      ),
      'home-markt': (
        'Mathe-Markt',
        '${stand.marktSticker} / ${ProgressState.marktStickerCount}',
      ),
      'home-duell': (
        'Rechen-Duell',
        '${stand.duellUrkunden} / ${ProgressState.duellUrkundenCount}',
      ),
    };
    for (final eintrag in erwartet.entries) {
      final karte = find.byKey(ValueKey<String>(eintrag.key));
      expect(karte, findsOneWidget, reason: 'Karte ${eintrag.key} fehlt');
      expect(
        find.descendant(of: karte, matching: find.text(eintrag.value.$1)),
        findsOneWidget,
        reason: 'Karte ${eintrag.key} trägt den Titel',
      );
      expect(
        find.descendant(of: karte, matching: find.text(eintrag.value.$2)),
        findsOneWidget,
        reason: 'Karte ${eintrag.key} zeigt ihren Fortschritt',
      );

      // Illustration aus assets/ui/ (kein Icon, keine Malerei).
      final bilder = find.descendant(of: karte, matching: find.byType(Image));
      expect(bilder, findsWidgets, reason: 'Karte ${eintrag.key} zeigt eine Illustration');
      for (final element in bilder.evaluate()) {
        // Image.asset mit cacheWidth/cacheHeight (auflösungsgerecht).packt
        // den AssetImage in ein ResizeImage – beide sind Grafiken aus dem Bundle.
        final provider = (element.widget as Image).image;
        final asset = provider is AssetImage
            ? provider
            : provider is ResizeImage && provider.imageProvider is AssetImage
            ? provider.imageProvider as AssetImage
            : null;
        expect(asset, isNotNull,
            reason: 'Karte ${eintrag.key}: Illustration muss ein Bild aus assets/ui/ sein (ist ${provider.runtimeType})');
        expect(asset!.assetName, startsWith('assets/ui/'),
            reason: 'Karte ${eintrag.key}: Illustration kommt aus assets/ui/');
      }

      // Sterne: Reihe aus drei Sternen (stern/stern_leer).
      final sterne = find.descendant(of: karte, matching: find.byType(SterneReihe));
      expect(sterne, findsOneWidget, reason: 'Karte ${eintrag.key} zeigt Sterne');
      expect(tester.widget<SterneReihe>(sterne).von, 3);
      expect(
        find.descendant(of: sterne, matching: find.byType(Image)),
        findsNWidgets(3),
        reason: 'Karte ${eintrag.key}: drei Stern-Slots',
      );
    }

    // Anordnung 2×2: Puzzeln | Schatzsuche oben, Mathe-Markt | Rechen-Duell
    // darunter; nichts überlappt, alles vollständig auf dem Bildschirm.
    Rect rect(String id) => tester.getRect(find.byKey(ValueKey<String>(id)));
    final puzzle = rect('home-puzzle');
    final schatz = rect('home-schatzsuche');
    final markt = rect('home-markt');
    final duell = rect('home-duell');
    expect((puzzle.top - schatz.top).abs(), lessThan(1),
        reason: 'Puzzeln und Schatzsuche liegen in einer Reihe');
    expect((markt.top - duell.top).abs(), lessThan(1),
        reason: 'Mathe-Markt und Rechen-Duell liegen in einer Reihe');
    expect(puzzle.bottom, lessThanOrEqualTo(markt.top), reason: 'zwei Reihen untereinander');
    expect(puzzle.right, lessThanOrEqualTo(schatz.left), reason: 'Puzzeln links, Schatzsuche rechts');
    expect((puzzle.left - markt.left).abs(), lessThan(1), reason: 'linke Spalte bündig');
    expect((schatz.left - duell.left).abs(), lessThan(1), reason: 'rechte Spalte bündig');
    final rechtecke = <String, Rect>{
      'home-puzzle': puzzle,
      'home-schatzsuche': schatz,
      'home-markt': markt,
      'home-duell': duell,
    };
    for (final eintrag in rechtecke.entries) {
      final r = eintrag.value;
      expect(r.left, greaterThanOrEqualTo(0), reason: '${eintrag.key} beginnt am Bildschirm');
      expect(r.top, greaterThanOrEqualTo(0));
      expect(r.right, lessThanOrEqualTo(groesse.width), reason: '${eintrag.key} endet am Bildschirmrand');
      expect(r.bottom, lessThanOrEqualTo(groesse.height), reason: '${eintrag.key} ist vollständig sichtbar');
      for (final anderer in rechtecke.entries) {
        if (anderer.key == eintrag.key) continue;
        expect(r.intersect(anderer.value).isEmpty, isTrue,
            reason: '${eintrag.key} überlappt ${anderer.key}');
      }
    }

    // Touch-Ziele ≥ 72 dp (Breite und Höhe).
    for (final id in touchZiele) {
      expect(key(id), findsOneWidget, reason: 'Touch-Ziel $id fehlt auf dem Home-Screen');
      final groesse2 = tester.getSize(key(id));
      expect(groesse2.width, greaterThanOrEqualTo(72), reason: '$id ist zu schmal: $groesse2');
      expect(groesse2.height, greaterThanOrEqualTo(72), reason: '$id ist zu klein: $groesse2');
    }
  }

  /// Alle tapparen Flächen (InkWell, GestureDetector, Knöpfe) mit Größe.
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
      for (final element in find.byType(typ).evaluate()) {
        final render = element.renderObject;
        if (render is! RenderBox || !render.hasSize) continue;
        final widget = element.widget;
        final schluessel = widget.key;
        final name = '${widget.runtimeType}(${schluessel is ValueKey<String> ? schluessel.value : '#${flaechen.length}'})';
        flaechen[name] = render.size;
      }
    }
    return flaechen.entries.map((e) => (e.key, e.value)).toList();
  }

  setUpAll(ladeBilderbuchSchriften);

  // ---- Kriterium 1: App startet und zeigt den Home-Screen ----------------

  for (final (name, groesse) in <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ]) {
    testWidgets(
        'AP1-1: App starten → Home-Screen gemäß 01_home mit 2×2-Spielauswahl '
        'als Karten mit Illustration und Sternen ($name dp, echte App)',
        (tester) async {
      await starteApp(tester, groesse);

      // Der Start zeigt den Home-Screen im Bilderbuch-Stil – die echte
      // App-Wurzel aus main.dart, nicht nur das Widget.
      expect(find.byType(HomeScreen), findsOneWidget,
          reason: 'AP1-1: Die App muss auf dem Home-Screen (01_home) starten.');
      expect(find.text('Was spielen wir heute?'), findsOneWidget,
          reason: 'AP1-1: Wizzy begrüßt auf dem Home-Screen');

      // Fortschritt im frischen Start: Stufe 1, 0 Sterne, 20 Münzen; dazu
      // Aufbau, 2×2-Anordnung, Illustrationen, Sterne, kein Überlauf.
      pruefeHomeScreen(tester, groesse: groesse, stand: const ProgressState());

      // Bildschirmfoto für den Owner (kein Kriterium).
      await bildschirmfoto(
        tester,
        find.byType(LernolinoApp),
        'ap1-app-start-$name',
      );
    });
  }

  // ---- Kriterium 2: Goldens 800×1280 und 600×960, kein Überlauf ----------

  for (final (name, groesse) in <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ]) {
    testWidgets(
        'AP1-2: Golden 01_home $name dp (Entwurfs-Stand) – grün, kein Überlauf',
        (tester) async {
      await pumpeHome(tester, groesse: groesse, stand: standDerEntwurfs);
      pruefeHomeScreen(tester, groesse: groesse, stand: standDerEntwurfs);

      // Sterne je Karte wie im Entwurf: Puzzeln 7/15 → zwei, Mathe-Markt
      // 1/4 → einer, Rechen-Duell 0/4 → keiner. (Schatzsuche 2/4 zeigt der
      // Entwurf mit drei Sternen – die Zahl ist beim Design in Klärung und
      // wird hier nicht festgenagelt.)
      int gefuellt(String id) => tester
          .widget<SterneReihe>(find.descendant(
              of: find.byKey(ValueKey<String>(id)), matching: find.byType(SterneReihe)))
          .anzahl;
      expect(gefuellt('home-puzzle'), 2);
      expect(gefuellt('home-markt'), 1);
      expect(gefuellt('home-duell'), 0);

      // Pixel-Golden (projektweiter Standard: läuft mit GOLDENS=1, Erzeugung
      // mit `flutter test --dart-define=GOLDENS=1 --update-goldens
      // test/abnahme/ap1_home_abnahme_test.dart`).
      if (goldensAn) {
        await expectLater(
          find.byType(HomeScreen),
          matchesGoldenFile('goldens/ap1_home_$name.png'),
        );
      }
      await bildschirmfoto(tester, find.byType(HomeScreen), 'ap1-home-$name');
    });
  }

  // ---- Kriterium 3: Touch-Ziele ≥ 72 dp ------------------------------------

  for (final (name, groesse) in <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ]) {
    testWidgets(
        'AP1-3: Alle Touch-Ziele des Home-Screens sind bei $name dp mindestens '
        '72 dp groß',
        (tester) async {
      await pumpeHome(tester, groesse: groesse, stand: const ProgressState());

      // Explizite Liste (Karten, Reiter, Lautsprecher, Sprechblase) …
      for (final id in touchZiele) {
        final size = tester.getSize(key(id));
        expect(size.width, greaterThanOrEqualTo(72), reason: '$id zu schmal: $size');
        expect(size.height, greaterThanOrEqualTo(72), reason: '$id zu klein: $size');
      }

      // … und jedes weitere tappare Element auf dem Bildschirm.
      final flaechen = alleTouchFlaechen(tester);
      expect(flaechen, isNotEmpty);
      for (final (name2, size) in flaechen) {
        expect(size.width, greaterThanOrEqualTo(72), reason: 'Touch-Fläche $name2 zu schmal: $size');
        expect(size.height, greaterThanOrEqualTo(72), reason: 'Touch-Fläche $name2 zu klein: $size');
      }
    });
  }
}
