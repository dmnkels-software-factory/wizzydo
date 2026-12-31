import 'dart:math' as math;
import 'dart:typed_data' show Uint8List;

import 'package:flutter/rendering.dart' show OffsetLayer;
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/duell/runde.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/market/antwort_blase.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_helfer.dart';

/// Geseedeter Rng für den Paar-Vergleich der Verlust-Darstellung (AP3): Die
/// Aufgaben hängen allein vom [seed] ab (der Generator zieht nur `nextInt`),
/// der Treffer-Wurf des Drachen (`nextDouble`) vom festen [treffer]-Wert –
/// zwei Duells mit gleichem [seed] stellen dieselben Aufgaben.
class _SeedRng implements math.Random {
  _SeedRng(this.seed, {required this.treffer}) : _inner = math.Random(seed);

  final int seed;
  final double treffer;
  final math.Random _inner;

  @override
  double nextDouble() => treffer;

  @override
  int nextInt(int max) => _inner.nextInt(max);

  @override
  bool nextBool() => _inner.nextBool();
}

/// Pixel-Golden des Duell-Rundenverlusts (AP3, Kriterium 8) bei beiden
/// Zielgrößen (800 × 1280 und 600 × 960 dp): Funki holt den Stern, einmal
/// durch seinen Treffer nach Time-out und einmal durch eine falsche Antwort des
/// Kindes. Beide Fälle müssen **pixelgleich** sein (gleiche Aufgabe über den
/// Seed, gleicher Widget-Baum, dieselbe Golden-Datei).
///
/// Seit AP10 liegt jeder Screen genau einmal als Golden vor (Duell-Arena:
/// `ap7_rechen_duell_*` unter `test/abnahme/goldens/`; Rundenende seit
/// Issue #4: `runden_ende_golden_test.dart` mit `goldens/rundenende_*` hier);
/// diese Datei hält ausschließlich den eigenständigen Verlust-Vergleich aus
/// AP3.
///
/// ```sh
/// flutter test --dart-define=GOLDENS=1 --update-goldens test/golden/duell_golden_test.dart
/// flutter test --dart-define=GOLDENS=1 test/golden/duell_golden_test.dart
/// ```
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final enabled = goldensAktiv();

  setUpAll(ladeBilderbuchSchriften);

  const kleinGeraet = Size(600, 960);
  const grossGeraet = Size(800, 1280);

  Future<DuellRunde> pumpeDuell(
    WidgetTester tester, {
    required Size groesse,
    required ProgressController controller,
    required math.Random rng,
  }) async {
    tester.view.physicalSize = groesse;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final duell = DuellRunde(
      klasse: 1,
      ligaIndex: controller.duellLiga,
      rng: rng,
      antwortMelder: controller.erfasseMatheAntwort,
    );
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        debugShowCheckedModeBanner: false,
        title: 'Wizzydo',
        theme: AppTheme.bilderbuch,
        home: audioBereich(
          tester,
          ProgressScope(
            controller: controller,
            child: DuellScreen(runde: duell),
          ),
        ),
      ),
    );
    await dekodiereBilder(tester);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    return duell;
  }

  /// Funkis Grafik (das `Image` unter dem Key `duell-drache`).
  Image funkiGrafik(WidgetTester tester) => tester.widget<Image>(
    find.descendant(
      of: find.byKey(DuellKeys.drache),
      matching: find.byType(Image),
    ),
  );

  /// Struktur der Verlust-Darstellung (AP3, Issue 37): Funki freut sich
  /// (`drache_freut`), seine Blase nennt die richtige Antwort („Ich hab’s!
  /// N“), das Band steht statt des Spruch-Bands – mit dem Trost „Funki war
  /// schneller! Gleich klappt’s.“ statt des Lobs –, die Antwort-Blasen sind
  /// gesperrt und nicht markiert, der Stern liegt bei Funki – und es gibt
  /// keinen Hinweis und kein rotes X. Das Duell läuft danach weiter.
  void pruefeVerlust(WidgetTester tester, DuellRunde duell) {
    final frage = duell.aufgabe!;
    expect(duell.phase, DuellPhase.drache);
    expect(duell.kindSterne, 0);
    expect(duell.dracheSterne, 1);
    expect(duell.dracheWahl, frage.antwort);
    expect(assetVon(funkiGrafik(tester)), BilderbuchAssets.dracheFreut);
    expect(find.byKey(DuellKeys.dracheDenkt), findsNothing);
    expect(find.byKey(DuellKeys.dracheWahl), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(DuellKeys.dracheWahl),
        matching: find.byType(Text),
      ),
      findsOneWidget,
    );
    expect(find.text(DuellTexte.dracheRichtig(frage.antwort)), findsOneWidget);
    expect(find.byKey(DuellKeys.lob), findsOneWidget);
    expect(find.byKey(DuellKeys.funkiSchneller), findsOneWidget);
    expect(find.text(DuellTexte.funkiSchneller), findsOneWidget);
    expect(
      find.text(DuellTexte.lob),
      findsNothing,
      reason: 'Kein Lob, wenn Funki den Punkt geholt hat',
    );
    expect(find.byKey(DuellKeys.spruch), findsNothing);
    expect(find.byKey(DuellKeys.hinweis), findsNothing);
    expect(find.text(DuellTexte.hinweis), findsNothing);
    expect(find.byIcon(Icons.close), findsNothing, reason: 'Kein rotes X');
    expect(
      find.descendant(
        of: find.byKey(DuellKeys.kindSterne),
        matching: bildMitAsset(BilderbuchAssets.stern),
      ),
      findsNothing,
      reason: 'Kein Stern fürs Kind',
    );
    expect(
      find.descendant(
        of: find.byKey(DuellKeys.dracheSterne),
        matching: bildMitAsset(BilderbuchAssets.stern),
      ),
      findsOneWidget,
      reason: 'Ein Stern für Funki',
    );
    for (var i = 0; i < frage.optionen.length; i++) {
      final blase = tester.widget<AntwortBlase>(
        find.descendant(
          of: find.byKey(DuellKeys.antwort(i)),
          matching: find.byType(AntwortBlase),
        ),
      );
      expect(blase.enabled, isFalse, reason: 'Blase $i ist gesperrt');
      expect(blase.falschGetippt, isFalse, reason: 'Blase $i wackelt nicht');
    }
    expect(
      find.byType(RundenEndeScreen),
      findsNothing,
      reason: 'Das Duell läuft nach dem Verlust weiter',
    );
  }

  /// Die rohen Pixel des Bildschirms (Rgba8, ein Byte je Kanal).
  Future<Uint8List> bildschirmPixels(WidgetTester tester) async {
    final wurzel = tester.binding.renderViews.first;
    final ebene = wurzel.debugLayer! as OffsetLayer;
    final pixels = await tester.runAsync(() async {
      final image = await ebene.toImage(wurzel.paintBounds);
      try {
        return (await image.toByteData())!.buffer.asUint8List();
      } finally {
        image.dispose();
      }
    });
    return pixels!;
  }

  for (final (name, groesse) in <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ]) {
    testWidgets('Golden Duell-Rundenverlust: Time-out und falsche Antwort sind '
        'pixelgleich $name dp', (tester) async {
      final controller = ProgressController();
      addTearDown(controller.dispose);

      // 1) Funki trifft nach Time-out (Klasse 1, Holz-Liga: 12 s, Issue 9
      // AP1) – die bestehende Darstellung des Rundenverlusts. Seit AP7 fängt
      // der Ticker Sprünge über 2 s ab, deshalb läuft die Zeit in 1-s-Schritten
      // ab (Bedenkzeit aus der Formel, nicht fest eingeschrieben).
      final perZeit = await pumpeDuell(
        tester,
        groesse: groesse,
        controller: controller,
        rng: _SeedRng(23, treffer: 0.0),
      );
      final bedenkzeit = DuellRunde.drachenVerzoegerung(
        klasse: 1,
        ligaIndex: 0,
      ).ceil();
      for (var i = 0; i < bedenkzeit; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pump(const Duration(milliseconds: 1000));
      await dekodiereBilder(tester);
      pruefeVerlust(tester, perZeit);
      expect(
        tester.takeException(),
        isNull,
        reason: 'Verlust-Zustand ohne Überlauf',
      );
      final pixelsZeit = await bildschirmPixels(tester);
      if (enabled) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/duell_rundenverlust_$name.png'),
        );
      }

      // 2) Falsche Antwort des Kindes – gleicher Seed, dieselbe Aufgabe,
      //    frischer Screen (Funki hätte daneben gemurmelt).
      final perFehler = await pumpeDuell(
        tester,
        groesse: groesse,
        controller: controller,
        rng: _SeedRng(23, treffer: 0.99),
      );
      final frage = perFehler.aufgabe!;
      expect(
        frage.zauberspruch,
        perZeit.aufgabe!.zauberspruch,
        reason: 'Voraussetzung: dieselbe Aufgabe in beiden Duells',
      );
      final falschIndex = frage.optionen.indexOf(
        frage.optionen.firstWhere((o) => o != frage.antwort),
      );
      await tester.tap(find.byKey(DuellKeys.antwort(falschIndex)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));
      await dekodiereBilder(tester);
      pruefeVerlust(tester, perFehler);
      expect(tester.takeException(), isNull);
      final pixelsFehler = await bildschirmPixels(tester);

      // Pixelgleich mit der Time-out-Darstellung – läuft immer, nicht nur
      // mit Golden-Dateien (beide Aufnahmen stammen aus demselben Lauf).
      expect(
        pixelsFehler.length,
        pixelsZeit.length,
        reason: 'Beide Aufnahmen haben dasselbe Bildformat',
      );
      var abweichendeBytes = 0;
      for (var i = 0; i < pixelsZeit.length; i++) {
        if (pixelsZeit[i] != pixelsFehler[i]) abweichendeBytes++;
      }
      expect(
        abweichendeBytes,
        0,
        reason:
            'Die Darstellung nach einer falschen Antwort muss pixelgleich '
            'mit der nach Funkis Treffer (Time-out) sein '
            '(${pixelsZeit.length} Bytes, $abweichendeBytes weichen ab)',
      );

      if (enabled) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/duell_rundenverlust_$name.png'),
        );
      }
    });
  }
}
