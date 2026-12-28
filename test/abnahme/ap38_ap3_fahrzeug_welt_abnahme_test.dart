import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/feier/buch_voll_feier.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/puzzle/puzzle_screen.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/stickerbuch/stickerbuch_design.dart';
import 'package:lernolino/stickerbuch/stickerbuch_screen.dart';
import 'package:lernolino/ui/round_end/round_end_view_data.dart';
import 'package:lernolino/ui/screens/puzzle/puzzle_fortschritts_karte.dart';
import 'package:lernolino/ui/sticker/sticker_katalog.dart' as ui_katalog;
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/ui/widgets/hintergrund.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/widgets/untere_navigation.dart';
import 'package:lernolino/vorlesen/geraete_vorleser.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart' hide assetVon;
import '../helfer/sperre_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart' hide bildschirmfoto;

/// Abnahme AP3 (Issue #38 – „Fahrzeug-Welt mit Stickerbuch und
/// Buch-voll-Feier“).
///
/// Geprüfte Akzeptanzkriterien der Spezifikation:
/// 11. „Mit der Wahl Junge zeigt das Stickerbuch genau die 15 Fahrzeug-Motive
///     (Polizei, Krankenwagen, Traktor, Müllauto, Flugzeug, Hubschrauber,
///     Schiff, Motorrad, Kran, Lastwagen, Bagger, Feuerwehr, Rennauto, Zug,
///     Rakete), alle als geladene Bilder; dasselbe gilt für die Sticker-Vergabe
///     nach einem Spiel.“
/// 12. „Die zehn neuen Fahrzeug-Sticker liegen unter `assets/ui/` als
///     `sticker_polizei.png`, `sticker_krankenwagen.png`, `sticker_traktor.png`,
///     `sticker_muellauto.png`, `sticker_flugzeug.png`,
///     `sticker_hubschrauber.png`, `sticker_schiff.png`,
///     `sticker_motorrad.png`, `sticker_kran.png` und `sticker_lastwagen.png`,
///     und `design/sticker-welten/` ist aus dem Repo entfernt.“
/// 13. „Die Fahrzeug-Welt hat ein eigenes Stickerbuch-Design, das sich vom
///     bisherigen Einheitsdesign und von der Prinzessinnen-Welt unterscheidet.“
/// 14. „Sind alle 15 Fahrzeug-Sticker gesammelt, erscheint die eigene ‚Buch
///     voll‘-Feier der Fahrzeug-Welt.“
///
/// Kriterium 15 („Fahrzeug-Stickerbuch und -Feier sind kindgerecht und im
/// bestehenden Bilderbuch-Stil“) hat die Prüfart `[manuell]` und wird über die
/// hier erzeugten Bildschirmfotos in `build/abnahme-bilder/` dem Owner gezeigt.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  final goldensAn = goldensAktiv();

  const hochKlein = Size(600, 960);
  const hochGross = Size(800, 1280);
  const querKlein = Size(960, 600);
  const querGross = Size(1280, 800);

  const portraitGeraete = <(String, Size)>[
    ('600x960', hochKlein),
    ('800x1280', hochGross),
  ];

  const alleGeraete = <(String, Size, bool)>[
    ('600x960', hochKlein, false),
    ('800x1280', hochGross, false),
    ('960x600', querKlein, true),
    ('1280x800', querGross, true),
  ];

  /// Die 15 Fahrzeug-Motive der Spezifikation in exakter Slot-Reihenfolge.
  const erwarteteFahrzeugAssets = <String>[
    'assets/ui/sticker_polizei.png',
    'assets/ui/sticker_krankenwagen.png',
    'assets/ui/sticker_traktor.png',
    'assets/ui/sticker_muellauto.png',
    'assets/ui/sticker_flugzeug.png',
    'assets/ui/sticker_hubschrauber.png',
    'assets/ui/sticker_schiff.png',
    'assets/ui/sticker_motorrad.png',
    'assets/ui/sticker_kran.png',
    'assets/ui/sticker_lastwagen.png',
    'assets/ui/sticker_bagger.png',
    'assets/ui/sticker_feuerwehr.png',
    'assets/ui/sticker_rennauto.png',
    'assets/ui/sticker_zug.png',
    'assets/ui/sticker_rakete.png',
  ];

  /// Die zehn neuen Fahrzeug-Sticker unter `assets/ui/` (Kriterium 12).
  const zehnNeueFahrzeugAssets = <String>[
    'assets/ui/sticker_polizei.png',
    'assets/ui/sticker_krankenwagen.png',
    'assets/ui/sticker_traktor.png',
    'assets/ui/sticker_muellauto.png',
    'assets/ui/sticker_flugzeug.png',
    'assets/ui/sticker_hubschrauber.png',
    'assets/ui/sticker_schiff.png',
    'assets/ui/sticker_motorrad.png',
    'assets/ui/sticker_kran.png',
    'assets/ui/sticker_lastwagen.png',
  ];

  /// Assets, die im Fahrzeug-Stickerbuch nie erscheinen dürfen (Prinzessinnen
  /// und alte Einheits-Motive).
  const verboteneFremdAssets = <String>[
    'assets/ui/sticker_prinzessin.png',
    'assets/ui/sticker_kutsche.png',
    'assets/ui/sticker_schuh.png',
    'assets/ui/sticker_spiegel.png',
    'assets/ui/sticker_fee.png',
    'assets/ui/sticker_frosch.png',
    'assets/ui/sticker_diadem.png',
    'assets/ui/sticker_schmuckkasten.png',
    'assets/ui/sticker_schwan.png',
    'assets/ui/sticker_teeparty.png',
    'assets/ui/sticker_einhorn.png',
    'assets/ui/sticker_krone.png',
    'assets/ui/sticker_schloss.png',
    'assets/ui/sticker_zauberstab.png',
    'assets/ui/sticker_herz.png',
    'assets/ui/sticker_stern.png',
    'assets/ui/sticker_blume.png',
    'assets/ui/sticker_ballon.png',
  ];

  /// Speichert ein Bildschirmfoto nach `build/abnahme-bilder/` (kein Kriterium).
  Future<void> foto(WidgetTester tester, String name) async {
    await dekodiereBilder(tester);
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

  /// Richtet den nachgebildeten Android-Sprachkanal (`flutter_tts`) ein.
  List<MethodCall> richteTtsKanalEin(WidgetTester tester) {
    const kanal = MethodChannel('flutter_tts');
    final aufrufe = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(kanal, (
      call,
    ) async {
      aufrufe.add(call);
      switch (call.method) {
        case 'isLanguageAvailable':
        case 'isLanguageInstalled':
          return true;
        case 'getVoices':
          return const <Map<String, String>>[
            <String, String>{
              'name': 'de-de-local',
              'locale': 'de-DE',
              'network_required': '0',
            },
          ];
        default:
          return 1;
      }
    });
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        kanal,
        null,
      );
    });
    return aufrufe;
  }

  List<String> gesprocheneTexte(List<MethodCall> aufrufe) => aufrufe
      .where((c) => c.method == 'speak')
      .map((c) => '${c.arguments}')
      .toList();

  /// Startet die echte `LernolinoApp` mit konfigurierbarer Welt, Fortschritt
  /// und optionaler Sprachausgabe.
  Future<ProgressController> starteEchteApp(
    WidgetTester tester, {
    required Size groesse,
    required StickerWeltStore weltStore,
    ProgressState? fortschritt,
    GeraeteVorleser? vorleser,
    bool animierenDeaktivieren = false,
  }) async {
    stelleGroesseEin(tester, groesse);
    final controller = ProgressController(initialState: fortschritt);
    addTearDown(controller.dispose);
    Widget app = LernolinoApp(
      key: UniqueKey(),
      soundBackend: RecordingSoundBackend(),
      presetStore: InMemoryAudioPresetStore(),
      progressController: controller,
      stickerWeltStore: weltStore,
      vorleser: vorleser,
      schatzSeed: spielSeed,
      marktSeed: spielSeed,
      duellSeed: spielSeed,
    );
    if (animierenDeaktivieren) {
      app = MediaQuery(
        data: MediaQueryData(
          size: groesse,
          devicePixelRatio: 2.0,
          disableAnimations: true,
        ),
        child: app,
      );
    }
    await tester.pumpWidget(app);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await dekodiereBilder(tester);
    return controller;
  }

  /// Wählt beim ersten Start das Jungen-Bild (Polizeifahrzeug) auf
  /// `WeltwahlScreen` und wartet, bis der Home-Screen frei ist.
  Future<void> waehleJungeAufWeltwahl(WidgetTester tester) async {
    expect(find.byType(WeltwahlScreen).hitTestable(), findsOneWidget);
    await tester.tap(
      find.byKey(WeltwahlKeys.karteTouch(StickerWelt.fahrzeuge)).hitTestable(),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump();
    expect(find.byType(WeltwahlScreen), findsNothing);
    erwarteHomeScreen(tester);
  }

  /// Öffnet das Stickerbuch über den Reiter „Stickerbuch“ der unteren
  /// Navigation und dekodiert alle Bilder.
  Future<void> oeffneStickerbuch(WidgetTester tester) async {
    expect(find.byKey(navBuch).hitTestable(), findsOneWidget);
    await tester.tap(find.byKey(navBuch).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await dekodiereBilder(tester);
    expect(find.byType(StickerbuchScreen).hitTestable(), findsOneWidget);
  }

  /// Dekodiert den [ImageProvider] eines gerenderten `Image`-Widgets echt über
  /// `resolve` und prüft, dass ein nicht-leeres `ui.Image` ohne Fehler entsteht.
  Future<Size> erwarteGeladenesBild(
    WidgetTester tester,
    Finder bildFinder, {
    required String kontext,
  }) async {
    expect(bildFinder, findsOneWidget, reason: '$kontext: Image-Widget fehlt');
    final image = tester.widget<Image>(bildFinder);
    final groesse = await tester.runAsync<Size>(() async {
      final completer = Completer<Size>();
      final stream = image.image.resolve(const ImageConfiguration());
      late final ImageStreamListener listener;
      listener = ImageStreamListener(
        (info, _) {
          final w = info.image.width.toDouble();
          final h = info.image.height.toDouble();
          stream.removeListener(listener);
          if (!completer.isCompleted) completer.complete(Size(w, h));
        },
        onError: (fehler, stack) {
          stream.removeListener(listener);
          if (!completer.isCompleted) completer.completeError(fehler, stack);
        },
      );
      stream.addListener(listener);
      return completer.future;
    });
    expect(groesse, isNotNull, reason: '$kontext: Bild nicht geladen');
    expect(groesse!.width, greaterThan(0), reason: '$kontext: Breite > 0');
    expect(groesse.height, greaterThan(0), reason: '$kontext: Höhe > 0');
    return groesse;
  }

  /// Liest die gerenderten Bildschirmfarben an [punkte] (logische Koordinaten)
  /// aus der Wurzel-Ebene (`captureImage`-Muster).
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

        return <Color>[for (final p in punkte) pixel(p)];
      } finally {
        image.dispose();
      }
    });
    return farben!;
  }

  int farbAbstand(Color a, Color b) {
    int ch(Color c, int shift) => (c.toARGB32() >> shift) & 0xFF;
    return math.max(
      math.max((ch(a, 16) - ch(b, 16)).abs(), (ch(a, 8) - ch(b, 8)).abs()),
      (ch(a, 0) - ch(b, 0)).abs(),
    );
  }

  /// Prüft, dass im Kinderbereich des Fahrzeug-Stickerbuchs (Kopfzeile, Deko,
  /// 15-Slot-Raster – alles außerhalb `UntereNavigation`) keinerlei Lesetext
  /// oder Ziffern erscheinen.
  void erwarteKeinenLesetextImWeltBuch(WidgetTester tester, String kontext) {
    final buch = find.byType(StickerbuchScreen);
    final nav = find.byType(UntereNavigation);
    final navTexte = nav.evaluate().isEmpty
        ? const <Text>{}
        : tester
              .widgetList<Text>(
                find.descendant(of: nav, matching: find.byType(Text)),
              )
              .toSet();
    final buchTexte = tester
        .widgetList<Text>(
          find.descendant(of: buch, matching: find.byType(Text)),
        )
        .where((t) => !navTexte.contains(t))
        .map((t) => t.data ?? '')
        .toList();
    expect(
      buchTexte,
      isEmpty,
      reason:
          '$kontext: Das Fahrzeug-Stickerbuch zeigt keine Ziffern und keinen '
          'Lesetext außerhalb der unteren Navigation (gefunden: $buchTexte).',
    );
  }

  // ---- Kriterium 11: Alle 15 Fahrzeug-Motive im Buch & bei Vergabe --------

  group(
    'AP3-11: Mit der Wahl Junge zeigt das Stickerbuch genau die 15 '
    'Fahrzeug-Motive, alle als geladene Bilder; dasselbe gilt für die '
    'Sticker-Vergabe nach einem Spiel',
    () {
      testWidgets(
        'AP3-11a: Erster Start → Junge wählen → Stickerbuch leer (15 '
        'gesperrte Slots) → Teilstand (7/15) → alle 15 Fahrzeug-Motive in '
        'Slot-Reihenfolge als echt geladene Bilder im Hoch- (3×5) und '
        'Querformat (5×3), keine Fremdmotive, kein Lesetext',
        (tester) async {
          final weltStore = InMemoryStickerWeltStore();
          final controller = await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: weltStore,
          );

          // 1. Echter Erststart: Junge (Polizeifahrzeug) wählen.
          await waehleJungeAufWeltwahl(tester);
          expect(await weltStore.read(), StickerWelt.fahrzeuge);

          // 2. Stickerbuch leer: 15 Slots, alle gesperrt, 0 von 15 Sternen.
          await oeffneStickerbuch(tester);
          expect(find.byKey(StickerbuchKeys.raster), findsOneWidget);
          expect(
            tester
                .widget<Semantics>(
                  find.byKey(StickerbuchKeys.fortschrittSterne),
                )
                .properties
                .label,
            '0 von 15 Stickern',
          );
          for (var i = 0; i < 15; i++) {
            final slot = find.byKey(StickerbuchKeys.slot(i));
            expect(slot, findsOneWidget, reason: 'Slot $i fehlt');
            expect(
              find.descendant(
                of: slot,
                matching: find.byIcon(Icons.lock_rounded),
              ),
              findsOneWidget,
              reason: 'Leeres Buch: Slot $i muss gesperrt sein.',
            );
          }
          erwarteKeinenLesetextImWeltBuch(tester, 'Leeres Buch');

          // 3. Teilstand (7 von 15): Bildschirmfoto für Owner.
          for (final s in const <int>[0, 1, 2, 5, 6, 9, 13]) {
            controller.schalteWeltSlotFrei(s);
          }
          await tester.pump();
          await dekodiereBilder(tester);
          expect(
            tester
                .widget<Semantics>(
                  find.byKey(StickerbuchKeys.fortschrittSterne),
                )
                .properties
                .label,
            '7 von 15 Stickern',
          );
          await foto(tester, 'ap3-03-fahrzeuge-stickerbuch-teilstand-800x1280');

          // 4. Alle 15 Slots freigeschaltet im Hochformat (800×1280, 3×5)
          //    und alle 15 Fahrzeug-Bilder echt geladen prüfen.
          final vollController = await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge),
            fortschritt: ProgressState.mitFreigeschaltetenSlots(
              List<int>.generate(15, (i) => i),
            ),
          );
          expect(vollController.weltBuchVoll, isTrue);
          await oeffneStickerbuch(tester);
          erwarteKeinenLesetextImWeltBuch(tester, 'Volles Buch 800x1280');

          final geseheneAssets = <String>[];
          for (var i = 0; i < 15; i++) {
            final slot = find.byKey(StickerbuchKeys.slot(i));
            expect(slot, findsOneWidget, reason: 'Slot $i im vollen Buch');
            final bildFinder = find.descendant(
              of: slot,
              matching: find.byType(Image),
            );
            expect(
              bildFinder,
              findsOneWidget,
              reason: 'Genau 1 Bild in Slot $i',
            );
            final img = tester.widget<Image>(bildFinder);
            final pfad = assetVon(img);
            expect(
              pfad,
              erwarteteFahrzeugAssets[i],
              reason: 'Slot $i muss ${erwarteteFahrzeugAssets[i]} zeigen.',
            );
            expect(img.fit, BoxFit.contain, reason: 'Slot $i unverzerrt');
            expect(
              img.filterQuality,
              FilterQuality.medium,
              reason: 'Slot $i FilterQuality.medium',
            );
            if (img.image is ResizeImage) {
              expect(
                (img.image as ResizeImage).width,
                lessThanOrEqualTo(512),
                reason: 'Slot $i cacheWidth ≤ 512 (Leistungsbudget)',
              );
            }
            await erwarteGeladenesBild(
              tester,
              bildFinder,
              kontext: 'Fahrzeug-Slot $i ($pfad)',
            );
            geseheneAssets.add(pfad);

            // Quadratische Zelle prüfen.
            final r = tester.getRect(slot);
            expect(
              r.width,
              closeTo(r.height, 1.0),
              reason: 'Slot $i ist quadratisch (war ${r.size}).',
            );
          }
          expect(geseheneAssets, erwarteteFahrzeugAssets);

          // 3×5-Geometrie im Hochformat prüfen (Slot 0..2 erste Reihe, Slot 3 zweite Reihe).
          final r0 = tester.getRect(find.byKey(StickerbuchKeys.slot(0)));
          final r2 = tester.getRect(find.byKey(StickerbuchKeys.slot(2)));
          final r3 = tester.getRect(find.byKey(StickerbuchKeys.slot(3)));
          expect(r0.top, closeTo(r2.top, 1.0), reason: 'Hochformat: 3 Spalten');
          expect(
            r3.top,
            greaterThan(r0.bottom),
            reason: 'Hochformat: Umbruch nach 3',
          );

          // Kein einziges Prinzessinnen- oder altes Einheits-Motiv im ganzen Buch.
          final alleBuchBilder = tester
              .widgetList<Image>(
                find.descendant(
                  of: find.byType(StickerbuchScreen),
                  matching: find.byType(Image),
                ),
              )
              .map(assetVon)
              .toList();
          for (final fremd in verboteneFremdAssets) {
            expect(
              alleBuchBilder,
              isNot(contains(fremd)),
              reason:
                  'Fremd-Asset $fremd darf in der Fahrzeug-Welt nicht erscheinen.',
            );
          }
          await foto(tester, 'ap3-01-fahrzeuge-stickerbuch-voll-800x1280');

          // 5. Volles Buch im Querformat (1280×800, 5×3-Raster).
          await starteEchteApp(
            tester,
            groesse: querGross,
            weltStore: InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge),
            fortschritt: ProgressState.mitFreigeschaltetenSlots(
              List<int>.generate(15, (i) => i),
            ),
          );
          await oeffneStickerbuch(tester);
          final q0 = tester.getRect(find.byKey(StickerbuchKeys.slot(0)));
          final q4 = tester.getRect(find.byKey(StickerbuchKeys.slot(4)));
          final q5 = tester.getRect(find.byKey(StickerbuchKeys.slot(5)));
          expect(q0.top, closeTo(q4.top, 1.0), reason: 'Querformat: 5 Spalten');
          expect(
            q5.top,
            greaterThan(q0.bottom),
            reason: 'Querformat: Umbruch nach 5',
          );
          await foto(tester, 'ap3-04-fahrzeuge-stickerbuch-quer-1280x800');
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );

      testWidgets(
        'AP3-11b: Sticker-Vergabe nach Spielen mit Wahl Junge – Puzzle '
        '(Polizei, Slot 0), Schatzsuche (Hubschrauber, Slot 5), Mathe-Markt '
        '(Lastwagen, Slot 9) und Rechen-Duell (Zug, Slot 13) zeigen echte '
        'geladene Fahrzeug-Sticker und schalten exakt ihre Slots im '
        'Stickerbuch frei',
        (tester) async {
          // 1. Erster Start → Junge wählen → Puzzle spielen (3 Puzzles = Slot 0).
          await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: InMemoryStickerWeltStore(),
            fortschritt: const ProgressState(duellSiege: 2),
          );
          await waehleJungeAufWeltwahl(tester);

          await oeffnePuzzle(tester);
          // Fortschrittskarte zeigt Polizei (Slot 0).
          final fortschrittBild = find.descendant(
            of: find.byType(PuzzleFortschrittsKarte),
            matching: bildMitAsset('assets/ui/sticker_polizei.png'),
          );
          await erwarteGeladenesBild(
            tester,
            fortschrittBild,
            kontext: 'Puzzle-Fortschrittskarte (Slot 0 Polizei)',
          );

          // 3 Puzzles lösen → Belohnung zeigt Polizei, nach dem 3. Puzzle
          // „Sticker komplett!“.
          for (var teil = 1; teil <= 3; teil++) {
            final game = spielVon(tester);
            await lostPuzzleDurchTouch(tester, game);
            await erwarteBelohnungsOverlay(tester, erwartetesTeil: teil);
            final belohnungBild = find.descendant(
              of: find.byType(StickerRewardOverlay),
              matching: bildMitAsset('assets/ui/sticker_polizei.png'),
            );
            await erwarteGeladenesBild(
              tester,
              belohnungBild,
              kontext: 'Puzzle-Belohnung Teil $teil (Polizei)',
            );
            if (teil == 3) {
              expect(find.text('Sticker komplett!'), findsOneWidget);
              await foto(tester, 'ap3-05-fahrzeuge-vergabe-puzzle-800x1280');
            }
            await tippeWeiter(tester);
          }

          // Zurück zum Home → Schatzsuche spielen → Rundenende zeigt Hubschrauber (Slot 5).
          await zurueckZumHome(tester);
          await oeffneSchatzsuche(tester);
          await spieleSchatzrundeBisEnde(tester);
          await dekodiereBilder(tester);
          final schatzBild = find.descendant(
            of: schatzRundenEnde(),
            matching: bildMitAsset('assets/ui/sticker_hubschrauber.png'),
          );
          await erwarteGeladenesBild(
            tester,
            schatzBild,
            kontext: 'Schatzsuche-Rundenende (Slot 5 Hubschrauber)',
          );
          await foto(tester, 'ap3-06-fahrzeuge-vergabe-schatzsuche-800x1280');
          await schatzFertig(tester);

          // Mathe-Markt spielen → Rundenende zeigt Lastwagen (Slot 9).
          await oeffneMarkt(tester);
          await spieleMarktrundeBisEnde(tester);
          await dekodiereBilder(tester);
          final marktBild = find.descendant(
            of: marktRundenEnde(),
            matching: bildMitAsset('assets/ui/sticker_lastwagen.png'),
          );
          await erwarteGeladenesBild(
            tester,
            marktBild,
            kontext: 'Mathe-Markt-Rundenende (Slot 9 Lastwagen)',
          );
          await marktFertig(tester);

          // Rechen-Duell gewinnen (3. Sieg = Aufstieg Holz-Urkunde → Slot 13 Zug).
          await oeffneDuell(tester);
          await gewinneDuell(tester);
          await dekodiereBilder(tester);
          final duellBild = find.descendant(
            of: duellRundenEnde(),
            matching: bildMitAsset('assets/ui/sticker_zug.png'),
          );
          await erwarteGeladenesBild(
            tester,
            duellBild,
            kontext: 'Rechen-Duell-Rundenende (Slot 13 Zug)',
          );
          await duellFertig(tester);

          // Stickerbuch öffnen: exakt die 4 verdienten Slots (0, 5, 9, 13)
          // sind mit ihren Fahrzeug-Motiven freigeschaltet!
          await oeffneStickerbuch(tester);
          const verdient = <int, String>{
            0: 'assets/ui/sticker_polizei.png',
            5: 'assets/ui/sticker_hubschrauber.png',
            9: 'assets/ui/sticker_lastwagen.png',
            13: 'assets/ui/sticker_zug.png',
          };
          expect(
            tester
                .widget<Semantics>(
                  find.byKey(StickerbuchKeys.fortschrittSterne),
                )
                .properties
                .label,
            '4 von 15 Stickern',
          );
          for (var i = 0; i < 15; i++) {
            final slot = find.byKey(StickerbuchKeys.slot(i));
            if (verdient.containsKey(i)) {
              await erwarteGeladenesBild(
                tester,
                find.descendant(
                  of: slot,
                  matching: bildMitAsset(verdient[i]!),
                ),
                kontext: 'Stickerbuch nach Spielen: Slot $i',
              );
            } else {
              expect(
                find.descendant(
                  of: slot,
                  matching: find.byIcon(Icons.lock_rounded),
                ),
                findsOneWidget,
                reason: 'Noch nicht verdienter Slot $i muss gesperrt bleiben.',
              );
            }
          }

          // Vollständigkeits-Prüfung der Vergabe-Zuordnung über alle 15 Slots.
          final vergabeAssets = <String>[
            for (var p = 1; p <= 5; p++)
              ui_katalog.StickerKatalog.puzzleStickerFuer(
                p,
                StickerWelt.fahrzeuge,
              ),
            for (var s = 0; s < 4; s++)
              ui_katalog.StickerKatalog.stickerFuer(
                RundenEndeStickerArt.schatz,
                s,
                StickerWelt.fahrzeuge,
              ),
            for (var m = 0; m < 4; m++)
              ui_katalog.StickerKatalog.stickerFuer(
                RundenEndeStickerArt.markt,
                m,
                StickerWelt.fahrzeuge,
              ),
            for (var u = 0; u < 2; u++)
              ui_katalog.StickerKatalog.stickerFuer(
                RundenEndeStickerArt.urkunde,
                u,
                StickerWelt.fahrzeuge,
              ),
          ];
          expect(
            vergabeAssets,
            erwarteteFahrzeugAssets,
            reason:
                'Alle 15 Spiel-Vergaben decken exakt die 15 Fahrzeug-Motive ab.',
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 6)),
      );
    },
  );

  // ---- Kriterium 12: 10 neue Fahrzeug-Sticker & Vorlagenordner entfernt ---

  group(
    'AP3-12: Die zehn neuen Fahrzeug-Sticker liegen unter assets/ui/ und '
    'design/sticker-welten/ ist aus dem Repo entfernt',
    () {
      testWidgets(
        'AP3-12a: Alle 10 Dateien liegen als echte PNGs unter assets/ui/, sind '
        'über rootBundle dekodierbar, werden im Fahrzeug-Stickerbuch sichtbar '
        'gerendert und design/sticker-welten/ existiert nicht mehr',
        (tester) async {
          const pngSignatur = <int>[
            0x89,
            0x50,
            0x4E,
            0x47,
            0x0D,
            0x0A,
            0x1A,
            0x0A,
          ];

          // 1. Vorlagenordner design/sticker-welten/ ist entfernt.
          expect(
            Directory('design/sticker-welten').existsSync(),
            isFalse,
            reason:
                'Kriterium 12: design/sticker-welten/ muss vollständig aus dem '
                'Repo entfernt sein.',
          );

          // 2. Alle 10 Dateien liegen als echte PNGs unter assets/ui/ und sind
          //    über das Asset-Bundle dekodierbar.
          for (final pfad in zehnNeueFahrzeugAssets) {
            final datei = File(pfad);
            expect(
              datei.existsSync(),
              isTrue,
              reason: 'Kriterium 12: Datei $pfad fehlt unter assets/ui/.',
            );
            final bytes = datei.readAsBytesSync();
            expect(bytes.length, greaterThan(100), reason: '$pfad nicht leer');
            expect(
              bytes.sublist(0, 8),
              pngSignatur,
              reason: '$pfad muss eine gültige PNG-Signatur tragen.',
            );

            final bildGroesse = await tester.runAsync<Size>(() async {
              final data = await rootBundle.load(pfad);
              final codec = await ui.instantiateImageCodec(
                data.buffer.asUint8List(),
              );
              final frame = await codec.getNextFrame();
              final w = frame.image.width.toDouble();
              final h = frame.image.height.toDouble();
              frame.image.dispose();
              codec.dispose();
              return Size(w, h);
            });
            expect(bildGroesse, isNotNull, reason: '$pfad dekodierbar');
            expect(bildGroesse!.width, greaterThan(0));
            expect(bildGroesse.height, greaterThan(0));
          }

          // 3. Alle 10 Dateien sichtbar im echten Fahrzeug-Stickerbuch gerendert
          //    (Pixel-Stichprobe je Slot beweist echte Grafik != leere Kachel).
          await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge),
            fortschritt: ProgressState.mitFreigeschaltetenSlots(
              List<int>.generate(15, (i) => i),
            ),
          );
          await oeffneStickerbuch(tester);

          for (var slotIndex = 0;
              slotIndex < zehnNeueFahrzeugAssets.length;
              slotIndex++) {
            final erwartetesAsset = zehnNeueFahrzeugAssets[slotIndex];
            final slotFinder = find.byKey(StickerbuchKeys.slot(slotIndex));
            final bildFinder = find.descendant(
              of: slotFinder,
              matching: bildMitAsset(erwartetesAsset),
            );
            await erwarteGeladenesBild(
              tester,
              bildFinder,
              kontext: 'Kriterium 12 Slot $slotIndex ($erwartetesAsset)',
            );

            final rect = tester.getRect(bildFinder);
            final punkte = <Offset>[
              for (var ix = 1; ix <= 8; ix++)
                for (var iy = 1; iy <= 8; iy++)
                  Offset(
                    rect.left + rect.width * ix / 9,
                    rect.top + rect.height * iy / 9,
                  ),
            ];
            final farben = await farbenAnPunkten(tester, punkte);
            final eckFarbe = (await farbenAnPunkten(
              tester,
              <Offset>[rect.topLeft + const Offset(2, 2)],
            )).single;
            final abweichend = farben.where(
              (c) => farbAbstand(c, eckFarbe) > 30,
            );
            expect(
              abweichend.length,
              greaterThanOrEqualTo(5),
              reason:
                  'Sticker $erwartetesAsset in Slot $slotIndex muss sichtbar '
                  'gerendert sein (nur ${abweichend.length}/64 Punkte heben '
                  'sich vom Slot-Hintergrund ab).',
            );
          }
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 3)),
      );
    },
  );

  // ---- Kriterium 13: Eigenes Fahrzeug-Design ≠ Einheit & ≠ Prinzessinnen --

  group(
    'AP3-13: Die Fahrzeug-Welt hat ein eigenes Stickerbuch-Design, das sich '
    'vom bisherigen Einheitsdesign und von der Prinzessinnen-Welt '
    'unterscheidet',
    () {
      testWidgets(
        'AP3-13a: Fahrzeug-Design unterscheidet sich in Hintergrund (#BEE3FA → '
        '#E8F4FF), Streifenrahmen (#1F4E79 + #FFC72C) und Zielfahnen-Karo-Deko '
        '(15–20 % Deckkraft) vom Einheitsdesign UND von der Prinzessinnen-Welt '
        '– sichtbar im gerenderten Bild, Design-Regeln auf allen Tablet-Größen',
        (tester) async {
          final fahrzeugDesign = designsFuer(StickerWelt.fahrzeuge);
          final prinzessinDesign = designsFuer(StickerWelt.prinzessinnen);
          const einheit = StickerBuchDesign.einheitsDesign;

          // 1. Struktureller Kontrast zu Einheitsdesign und Prinzessinnen-Welt.
          expect(fahrzeugDesign, isNot(equals(einheit)));
          expect(fahrzeugDesign, isNot(equals(prinzessinDesign)));
          expect(
            fahrzeugDesign.hintergrundVerlauf.colors,
            const <Color>[Color(0xFFBEE3FA), Color(0xFFE8F4FF)],
            reason: 'Fahrzeug-Verlauf #BEE3FA → #E8F4FF laut Entwurf.',
          );
          expect(
            fahrzeugDesign.hintergrundVerlauf,
            isNot(equals(einheit.hintergrundVerlauf)),
          );
          expect(
            fahrzeugDesign.hintergrundVerlauf,
            isNot(equals(prinzessinDesign.hintergrundVerlauf)),
          );
          expect(fahrzeugDesign.rahmenFarbe, const Color(0xFF1F4E79));
          expect(fahrzeugDesign.rahmenSekundaerFarbe, const Color(0xFFFFC72C));
          expect(
            fahrzeugDesign.rahmenStil,
            StickerBuchRahmenStil.diagonalStreifen,
          );
          expect(fahrzeugDesign.rahmenStil, isNot(equals(einheit.rahmenStil)));
          expect(
            fahrzeugDesign.rahmenStil,
            isNot(equals(prinzessinDesign.rahmenStil)),
          );
          expect(
            fahrzeugDesign.dekoStil,
            StickerBuchDekoStil.zielfahnenKaro,
          );
          expect(fahrzeugDesign.dekoStil, isNot(equals(einheit.dekoStil)));
          expect(
            fahrzeugDesign.dekoStil,
            isNot(equals(prinzessinDesign.dekoStil)),
          );
          expect(
            fahrzeugDesign.dekoDeckkraft,
            inInclusiveRange(0.15, 0.20),
            reason: 'Eck-Deko 15–20 % Deckkraft laut Entwurf.',
          );

          // 2a. Gerenderter Pixelvergleich gegen bisheriges Einheitsdesign.
          stelleGroesseEin(tester, hochGross);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.bilderbuch,
              home: BilderbuchHintergrund(
                bild: BilderbuchAssets.bgWiese,
                child: StickerbuchScreen(
                  welt: null,
                  stand: const ProgressState(),
                  onReiter: (_) {},
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          await dekodiereBilder(tester);
          expect(find.text('Mein Stickerbuch'), findsOneWidget);
          expect(find.byKey(StickerbuchKeys.deko), findsNothing);
          final einheitHintergrund = (await farbenAnPunkten(
            tester,
            const <Offset>[Offset(10, 120)],
          )).single;

          // 2b. Gerenderter Pixelvergleich gegen Prinzessinnen-Welt.
          await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: InMemoryStickerWeltStore(
              initial: StickerWelt.prinzessinnen,
            ),
            fortschritt: ProgressState.mitFreigeschaltetenSlots(
              List<int>.generate(15, (i) => i),
            ),
          );
          await oeffneStickerbuch(tester);
          final prinzessinHintergrund = (await farbenAnPunkten(
            tester,
            const <Offset>[Offset(10, 120)],
          )).single;

          // 2c. Echtes Fahrzeug-Stickerbuch rendern und vergleichen.
          await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge),
            fortschritt: ProgressState.mitFreigeschaltetenSlots(
              List<int>.generate(15, (i) => i),
            ),
          );
          await oeffneStickerbuch(tester);

          // Keine alten Einheitsbuch-Reiter oder -Titel mehr.
          expect(find.text('Mein Stickerbuch'), findsNothing);
          expect(key('touch-buch-puzzle'), findsNothing);
          expect(key('touch-buch-schaetze'), findsNothing);
          expect(find.byKey(StickerbuchKeys.seite), findsOneWidget);
          expect(find.byKey(StickerbuchKeys.deko), findsOneWidget);

          // Zielfahnen-Karo-Deko (15–20 % Deckkraft) + Diagonalstreifen-Rahmen.
          final dekoFinder = find.byKey(StickerbuchKeys.deko);
          final dekoOpacity = tester.widget<Opacity>(
            find.descendant(of: dekoFinder, matching: find.byType(Opacity)),
          );
          expect(dekoOpacity.opacity, inInclusiveRange(0.15, 0.20));
          expect(
            find.descendant(
              of: dekoFinder,
              matching: find.byWidgetPredicate(
                (w) => w is CustomPaint && w.painter is ZielfahnenKaroDekoMalerei,
              ),
            ),
            findsOneWidget,
            reason: 'Fahrzeug-Deko zeichnet Zielfahnen-Karo an den Ecken.',
          );
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is CustomPaint &&
                  w.foregroundPainter is DiagonalStreifenRahmenMalerei,
            ),
            findsOneWidget,
            reason: 'Fahrzeug-Rahmen nutzt DiagonalStreifenRahmenMalerei.',
          );

          // Gerenderte Pixel: Hintergrund ist Hellblau (#BEE3FA) – klar anders
          // als Einheitsbuch UND klar anders als Prinzessinnen-Rosa!
          final fahrzeugHintergrund = (await farbenAnPunkten(
            tester,
            const <Offset>[Offset(10, 120)],
          )).single;
          expect(
            farbAbstand(fahrzeugHintergrund, einheitHintergrund),
            greaterThan(25),
            reason:
                'Gerenderter Fahrzeug-Hintergrund unterscheidet sich vom '
                'Einheitsdesign (Einheit: $einheitHintergrund, Fahrzeuge: '
                '$fahrzeugHintergrund).',
          );
          expect(
            farbAbstand(fahrzeugHintergrund, prinzessinHintergrund),
            greaterThan(35),
            reason:
                'Gerenderter Fahrzeug-Hintergrund unterscheidet sich klar von '
                'der Prinzessinnen-Welt (Prinzessin: $prinzessinHintergrund, '
                'Fahrzeuge: $fahrzeugHintergrund).',
          );
          expect(
            farbAbstand(fahrzeugHintergrund, const Color(0xFFBEE3FA)),
            lessThan(45),
            reason: 'Oberer Hintergrund trägt den Hellblau-Ton #BEE3FA.',
          );

          // Rahmen-Stichprobe entlang der oberen Kante der Buchseite: zeigt
          // sowohl Marineblau (#1F4E79) als auch gelbe Diagonalstreifen (#FFC72C).
          final seiteRect = tester.getRect(find.byKey(StickerbuchKeys.seite));
          final rahmenPunkte = <Offset>[
            for (var dx = 60.0; dx <= seiteRect.width - 60.0; dx += 6.0)
              Offset(seiteRect.left + dx, seiteRect.top + 5.0),
          ];
          final rahmenFarben = await farbenAnPunkten(tester, rahmenPunkte);
          final hatMarineblau = rahmenFarben.any(
            (c) => farbAbstand(c, const Color(0xFF1F4E79)) < 45,
          );
          final hatGelbStreifen = rahmenFarben.any(
            (c) => farbAbstand(c, const Color(0xFFFFC72C)) < 45,
          );
          expect(
            hatMarineblau,
            isTrue,
            reason: 'Rahmen zeigt Marineblau #1F4E79 (Stichprobe: ${rahmenFarben.take(6).toList()}).',
          );
          expect(
            hatGelbStreifen,
            isTrue,
            reason: 'Rahmen zeigt gelbe Diagonalstreifen #FFC72C (Stichprobe: ${rahmenFarben.take(6).toList()}).',
          );

          // 3. Alle vier Tablet-Größen (Hoch- & Querformat): Touch-Ziele ≥ 72 dp,
          //    keine Überlappungen, kein Überlauf.
          for (final (name, groesse, _) in alleGeraete) {
            await starteEchteApp(
              tester,
              groesse: groesse,
              weltStore: InMemoryStickerWeltStore(
                initial: StickerWelt.fahrzeuge,
              ),
              fortschritt: ProgressState.mitFreigeschaltetenSlots(
                List<int>.generate(15, (i) => i),
              ),
            );
            await oeffneStickerbuch(tester);
            expect(
              tester.takeException(),
              isNull,
              reason: '$name: Kein Layout-Überlauf im Fahrzeug-Stickerbuch.',
            );
            erwarteKeinenLesetextImWeltBuch(tester, 'Design $name');

            final ziele = <String, Rect>{
              'Zurück': tester.getRect(find.byKey(zurueckKnopf)),
              'Ton': tester.getRect(find.byKey(tonKnopf)),
              'Feier': tester.getRect(find.byKey(StickerbuchKeys.feierKnopf)),
            };
            for (final eintrag in ziele.entries) {
              expect(
                eintrag.value.width,
                greaterThanOrEqualTo(BilderbuchMasse.touchMin),
                reason: '$name: ${eintrag.key} Breite ≥ 72 dp',
              );
              expect(
                eintrag.value.height,
                greaterThanOrEqualTo(BilderbuchMasse.touchMin),
                reason: '$name: ${eintrag.key} Höhe ≥ 72 dp',
              );
            }
            final slotRects = <Rect>[
              for (var i = 0; i < 15; i++)
                tester.getRect(find.byKey(StickerbuchKeys.slot(i))),
            ];
            for (var i = 0; i < slotRects.length; i++) {
              final r = slotRects[i];
              expect(r.left, greaterThanOrEqualTo(0));
              expect(r.right, lessThanOrEqualTo(groesse.width + 0.5));
              expect(r.top, greaterThanOrEqualTo(0));
              expect(r.bottom, lessThanOrEqualTo(groesse.height + 0.5));
              for (var j = i + 1; j < slotRects.length; j++) {
                expect(
                  r.overlaps(slotRects[j]),
                  isFalse,
                  reason: '$name: Slot $i überlappt Slot $j.',
                );
              }
            }
            if (name == '600x960') {
              await foto(tester, 'ap3-02-fahrzeuge-stickerbuch-voll-600x960');
            }
          }
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );

      // Kanonische Pixel-Goldens des Fahrzeug-Stickerbuchs.
      for (final (name, groesse) in portraitGeraete) {
        testWidgets(
          'AP3-13b ($name dp): Kanonisches Golden des Fahrzeug-Stickerbuchs '
          '(15/15 Sticker, ohne Überlauf)',
          (tester) async {
            await starteEchteApp(
              tester,
              groesse: groesse,
              weltStore: InMemoryStickerWeltStore(
                initial: StickerWelt.fahrzeuge,
              ),
              fortschritt: ProgressState.mitFreigeschaltetenSlots(
                List<int>.generate(15, (i) => i),
              ),
              animierenDeaktivieren: true,
            );
            await oeffneStickerbuch(tester);
            expect(find.byKey(StickerbuchKeys.raster), findsOneWidget);
            expect(tester.takeException(), isNull);

            if (goldensAn) {
              await expectLater(
                find.byType(LernolinoApp),
                matchesGoldenFile(
                  'goldens/ap38_ap3_fahrzeuge_stickerbuch_$name.png'
                ),
              );
            }
          },
          timeout: const Timeout(Duration(minutes: 3)),
        );
      }
    },
  );

  // ---- Kriterium 14: Eigene „Buch voll“-Feier der Fahrzeug-Welt -----------

  group(
    'AP3-14: Sind alle 15 Fahrzeug-Sticker gesammelt, erscheint die eigene '
    '„Buch voll“-Feier der Fahrzeug-Welt',
    () {
      testWidgets(
        'AP3-14a: 15. Sticker über Puzzle verdienen → „Weiter“ öffnet '
        'Fahrzeug-Feier (Key feier_fahrzeuge, eigene Gestaltung mit '
        'blau/gelbem Konfetti & Zielfahne, Sprachausgabe, 15 Sticker, '
        '≤ 40 Partikel) → Auto-Schließen nach 6 s führt ins Stickerbuch → '
        'Feier-Knopf öffnet erneut → „Stickerbuch ansehen“ überspringt sofort',
        (tester) async {
          final ttsAufrufe = richteTtsKanalEin(tester);
          // 14/15 Slots frei (Slots 0..3 aus 14 Puzzles + Slots 5..14 aus den
          // Mathe-Spielen); genau das 15. Puzzle schaltet Slot 4 (Flugzeug) frei!
          await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge),
            fortschritt: const ProgressState(
              solvedPuzzles: 14,
              schatzSticker: 4,
              marktSticker: 4,
              duellUrkunden: 2,
            ),
            vorleser: GeraeteVorleser(fehlerMelder: (_, _) {}),
          );

          await oeffnePuzzle(tester);
          final game = spielVon(tester);
          await lostPuzzleDurchTouch(tester, game);
          await erwarteBelohnungsOverlay(tester, erwartetesTeil: 3);

          // Belohnung zeigt Slot 4 (Flugzeug), Feier wartet auf „Weiter“.
          expect(
            find.descendant(
              of: find.byType(StickerRewardOverlay),
              matching: bildMitAsset('assets/ui/sticker_flugzeug.png'),
            ),
            findsOneWidget,
          );
          expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsNothing);

          // „Weiter“ startet die eigene Fahrzeug-„Buch voll“-Feier!
          await tippeWeiter(tester);
          await tester.pump(BilderbuchMasse.feierKonfettiDauer);
          await dekodiereBilder(tester);

          final feier = find.byKey(CelebrationScreen.fahrzeugeKey);
          expect(
            feier,
            findsOneWidget,
            reason: 'Bei 15/15 Stickern erscheint feier_fahrzeuge.',
          );
          expect(
            find.byKey(CelebrationScreen.prinzessinnenKey),
            findsNothing,
            reason: 'Nicht die Prinzessinnen-Feier.',
          );
          expect(find.text('Buch voll!'), findsOneWidget);
          expect(
            find.text('Du hast alle 15 Sticker gesammelt.'),
            findsOneWidget,
          );

          // Eigene Fahrzeug-Gestaltung vs. Einheits- und Prinzessinnen-Feier.
          expect(
            StickerBuchDesign.fahrzeuge.feierStil,
            StickerBuchFeierStil.fahrzeuge,
          );
          expect(
            StickerBuchDesign.fahrzeuge.feierHintergrund,
            isNot(equals(StickerBuchDesign.einheitsDesign.feierHintergrund)),
          );
          expect(
            StickerBuchDesign.fahrzeuge.feierHintergrund,
            isNot(equals(StickerBuchDesign.prinzessinnen.feierHintergrund)),
          );
          expect(
            FahrzeugeFeierMalerei.partikelAnzahl,
            lessThanOrEqualTo(40),
            reason: 'Leistungsbudget: höchstens 40 Partikel in der Feier.',
          );
          expect(
            find.descendant(
              of: feier,
              matching: find.byWidgetPredicate(
                (w) => w is CustomPaint && w.painter is FahrzeugeFeierMalerei,
              ),
            ),
            findsOneWidget,
            reason: 'Fahrzeug-Feier nutzt FahrzeugeFeierMalerei.',
          );
          expect(
            find.descendant(
              of: feier,
              matching: bildMitAsset(BilderbuchAssets.stickerPolizei),
            ),
            findsWidgets,
          );
          expect(
            find.descendant(
              of: feier,
              matching: bildMitAsset(BilderbuchAssets.wizzyJubel),
            ),
            findsOneWidget,
          );

          // Alle 15 Fahrzeug-Sticker sind in der Feier-Reihe sichtbar.
          final reihe = find.byKey(CelebrationScreen.reiheKey);
          final reihenAssets = tester
              .widgetList<Image>(
                find.descendant(of: reihe, matching: find.byType(Image)),
              )
              .map(assetVon)
              .toList();
          expect(reihenAssets, erwarteteFahrzeugAssets);

          // Wehende Zielfahne im oberen rechten Bereich sichtbar gerendert
          // (Kontrast zwischen dunklem Marineblau #1F4E79 und Weiß #FFFFFF).
          final fahneBox = FahrzeugeFeierMalerei.fahnenGrenzen(hochGross);
          final fahnePunkte = <Offset>[
            for (var ix = 1; ix <= 8; ix++)
              for (var iy = 1; iy <= 6; iy++)
                Offset(
                  fahneBox.left + fahneBox.width * ix / 9,
                  fahneBox.top + fahneBox.height * iy / 7,
                ),
          ];
          final fahneFarben = await farbenAnPunkten(tester, fahnePunkte);
          expect(
            fahneFarben.any((c) => farbAbstand(c, const Color(0xFF1F4E79)) < 35),
            isTrue,
            reason: 'Zielfahne zeigt dunkle Marineblau-Karos.',
          );
          expect(
            fahneFarben.any((c) => farbAbstand(c, const Color(0xFFFFFFFF)) < 35),
            isTrue,
            reason: 'Zielfahne zeigt weiße Karos.',
          );

          // Sprachausgabe verkündet das volle Buch.
          final gesprochen = gesprocheneTexte(ttsAufrufe);
          expect(
            gesprochen.any((s) => s.contains('Juhu! Dein Buch ist voll!')),
            isTrue,
            reason:
                'Die Fahrzeug-Feier spricht „Juhu! Dein Buch ist voll!“ '
                '(gesprochen: $gesprochen).',
          );

          await foto(tester, 'ap3-07-fahrzeuge-buch-voll-feier-800x1280');

          // Automatisches Schließen nach ca. 6 s zurück ins Stickerbuch.
          await tester.pump(CelebrationScreen.autoSchliessDauer);
          await tester.pump(const Duration(milliseconds: 200));
          expect(
            find.byKey(CelebrationScreen.fahrzeugeKey),
            findsNothing,
            reason: 'Nach 6 s schließt sich die Fahrzeug-Feier von selbst.',
          );
          expect(
            find.byKey(StickerbuchKeys.raster).hitTestable(),
            findsOneWidget,
            reason: 'Nach dem Schließen landet das Kind im Stickerbuch.',
          );

          // Feier-Knopf im vollen Stickerbuch öffnet die Feier erneut;
          // „Stickerbuch ansehen“ überspringt sofort zurück ins Buch.
          expect(
            find.byKey(StickerbuchKeys.feierKnopf).hitTestable(),
            findsOneWidget,
          );
          await tester.tap(
            find.byKey(StickerbuchKeys.feierKnopf).hitTestable(),
          );
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsOneWidget);
          await tester.tap(find.byKey(touchKey(feierKnopfBuch)).hitTestable());
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsNothing);
          expect(
            find.byKey(StickerbuchKeys.raster).hitTestable(),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );

      testWidgets(
        'AP3-14b: Kein vorzeitiges Auslösen bei nur 5/5 Puzzles (5/15 Slots); '
        '15. Sticker über Schatzsuche löst nach „Fertig“ die Fahrzeug-Feier '
        'aus; „Nochmal von vorn“ leert den Stand hinter der '
        'Erwachsenen-Sperre (Issue 85)',
        (tester) async {
          // 1. Nur 5/5 Puzzle-Sticker (5/15 Welt-Slots) → KEINE Feier!
          await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge),
            fortschritt: const ProgressState(solvedPuzzles: 14),
          );
          await oeffnePuzzle(tester);
          await lostPuzzleDurchTouch(tester, spielVon(tester));
          await erwarteBelohnungsOverlay(tester, erwartetesTeil: 3);
          await tippeWeiter(tester);
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            find.byKey(CelebrationScreen.fahrzeugeKey),
            findsNothing,
            reason:
                'Bei erst 5 von 15 Welt-Stickern darf die Buch-voll-Feier '
                'nicht erscheinen.',
          );

          // 2. 14/15 Slots frei (Slot 8 Kran fehlt: schatzSticker == 3) →
          //    Schatzsuche-Runde spielen → „Fertig“ → Fahrzeug-Feier!
          final controller = await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge),
            fortschritt: const ProgressState(
              solvedPuzzles: 15,
              schatzSticker: 3,
              marktSticker: 4,
              duellUrkunden: 2,
            ),
          );
          expect(controller.anzahlFreigeschalteteSlots, 14);
          expect(controller.weltBuchVoll, isFalse);

          await oeffneSchatzsuche(tester);
          await spieleSchatzrundeBisEnde(tester);
          await dekodiereBilder(tester);
          expect(
            find.descendant(
              of: schatzRundenEnde(),
              matching: bildMitAsset('assets/ui/sticker_kran.png'),
            ),
            findsOneWidget,
            reason: '4. Schatz-Sticker ist Slot 8 (Kran).',
          );
          expect(controller.weltBuchVoll, isTrue);

          // „Fertig“ schließt Schatzsuche → zurück zur Shell → Feier erscheint!
          await tester.tap(key('schatz-fertig').hitTestable());
          await warteBisWeg(tester, schatz());
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            find.byKey(CelebrationScreen.fahrzeugeKey),
            findsOneWidget,
            reason:
                'Nach Rückkehr aus dem Mathe-Spiel mit dem 15. Sticker muss '
                'die Fahrzeug-Feier automatisch erscheinen.',
          );

          // „Nochmal von vorn“ öffnet die Erwachsenen-Sperre (Issue #85); nach
          // bestandener Rechenaufgabe schließt sie die Feier und setzt die
          // Slots auf 0.
          await tester.tap(
            find.byKey(touchKey(feierKnopfNochmal)).hitTestable(),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byKey(SperreKeys.dialog), findsOneWidget);
          expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsOneWidget);
          expect(controller.anzahlFreigeschalteteSlots, 15,
              reason: 'Ein Tipp allein setzt die Slots nicht zurück');
          await loeseSperre(tester);
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byKey(SperreKeys.dialog), findsNothing);
          expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsNothing);
          expect(controller.anzahlFreigeschalteteSlots, 0);
          expect(controller.weltBuchVoll, isFalse);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );

      // Kanonische Pixel-Goldens der Fahrzeug-Feier.
      for (final (name, groesse) in portraitGeraete) {
        testWidgets(
          'AP3-14c ($name dp): Kanonisches Golden der Fahrzeug-„Buch voll“-'
          'Feier (Touch-Ziele ≥ 72 dp, kein Überlauf)',
          (tester) async {
            await starteEchteApp(
              tester,
              groesse: groesse,
              weltStore: InMemoryStickerWeltStore(
                initial: StickerWelt.fahrzeuge,
              ),
              fortschritt: ProgressState.mitFreigeschaltetenSlots(
                List<int>.generate(15, (i) => i),
              ),
              animierenDeaktivieren: true,
            );
            await oeffneStickerbuch(tester);
            await tester.tap(
              find.byKey(StickerbuchKeys.feierKnopf).hitTestable(),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 300));
            await dekodiereBilder(tester);

            expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsOneWidget);
            for (final knopf in <Key>[
              touchKey(feierKnopfBuch),
              touchKey(feierKnopfNochmal),
            ]) {
              final r = tester.getRect(find.byKey(knopf));
              expect(r.width, greaterThanOrEqualTo(BilderbuchMasse.touchMin));
              expect(r.height, greaterThanOrEqualTo(BilderbuchMasse.touchMin));
              expect(r.bottom, lessThanOrEqualTo(groesse.height + 0.5));
            }
            expect(tester.takeException(), isNull);

            if (goldensAn) {
              await expectLater(
                find.byType(LernolinoApp),
                matchesGoldenFile(
                  'goldens/ap38_ap3_fahrzeuge_buch_voll_$name.png'
                ),
              );
            }
          },
          timeout: const Timeout(Duration(minutes: 3)),
        );
      }

      testWidgets(
        'AP3-14d (960x600 & 1280x800 dp Querformat): Fahrzeug-„Buch voll“-'
        'Feier mit ausgewogenem 5×3-Raster neben der Bühne, vollständig im '
        'Bild liegender wehender Zielfahne ohne Kollision und '
        'nebeneinanderliegenden Knöpfen ≥ 72 dp',
        (tester) async {
          for (final (name, groesse) in const <(String, Size)>[
            ('960x600', querKlein),
            ('1280x800', querGross),
          ]) {
            await starteEchteApp(
              tester,
              groesse: groesse,
              weltStore: InMemoryStickerWeltStore(
                initial: StickerWelt.fahrzeuge,
              ),
              fortschritt: ProgressState.mitFreigeschaltetenSlots(
                List<int>.generate(15, (i) => i),
              ),
              animierenDeaktivieren: true,
            );
            await oeffneStickerbuch(tester);
            await tester.tap(
              find.byKey(StickerbuchKeys.feierKnopf).hitTestable(),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 300));
            await dekodiereBilder(tester);

            final feier = find.byKey(CelebrationScreen.fahrzeugeKey);
            expect(feier, findsOneWidget, reason: '$name: Feier fehlt');

            final buchRect = tester.getRect(
              find.byKey(touchKey(feierKnopfBuch)),
            );
            final nochmalRect = tester.getRect(
              find.byKey(touchKey(feierKnopfNochmal)),
            );
            expect(
              buchRect.overlaps(nochmalRect),
              isFalse,
              reason: '$name: Knöpfe dürfen nicht überlappen.',
            );
            expect(
              buchRect.right,
              lessThanOrEqualTo(nochmalRect.left + 0.5),
              reason: '$name: Knöpfe stehen im Querformat nebeneinander.',
            );
            expect(
              buchRect.height,
              greaterThanOrEqualTo(BilderbuchMasse.touchMin),
              reason: '$name: Buch-Knopf Höhe ≥ 72 dp',
            );
            expect(
              nochmalRect.height,
              greaterThanOrEqualTo(BilderbuchMasse.touchMin),
              reason: '$name: Nochmal-Knopf Höhe ≥ 72 dp',
            );
            expect(buchRect.bottom, lessThanOrEqualTo(groesse.height + 0.5));
            expect(nochmalRect.bottom, lessThanOrEqualTo(groesse.height + 0.5));

            // 5×3-Sticker-Raster nutzt im Querformat die Breite ausgewogen
            // und liegt neben der Bühne oberhalb der Knöpfe.
            final reiheRect = tester.getRect(
              find.byKey(CelebrationScreen.reiheKey),
            );
            expect(
              reiheRect.width,
              greaterThan(groesse.width * 0.45),
              reason:
                  '$name: 5×3-Sticker-Raster muss > 45 % der Querformat-'
                  'Breite nutzen (war ${reiheRect.width} von ${groesse.width}).',
            );
            expect(reiheRect.left, greaterThanOrEqualTo(0));
            expect(reiheRect.right, lessThanOrEqualTo(groesse.width + 0.5));
            expect(reiheRect.top, greaterThanOrEqualTo(0));
            expect(
              reiheRect.bottom,
              lessThanOrEqualTo(buchRect.top + 0.5),
              reason: '$name: Raster darf die Knöpfe nicht überlappen.',
            );

            final wizzyRect = tester.getRect(
              find.descendant(
                of: feier,
                matching: bildMitAsset(BilderbuchAssets.wizzyJubel),
              ),
            );
            expect(
              wizzyRect.right,
              lessThanOrEqualTo(reiheRect.left + 1.0),
              reason:
                  '$name: Bühne (Wizzy) steht links neben dem 5×3-Raster ohne '
                  'Überlappung (Wizzy rechts ${wizzyRect.right}, Raster links '
                  '${reiheRect.left}).',
            );
            expect(wizzyRect.left, greaterThanOrEqualTo(0));

            // Wehende Zielfahne liegt vollständig im Bild, kollidiert nicht
            // mit Titel oder Raster und zeigt sichtbaren Karo-Kontrast.
            final fahneBox = FahrzeugeFeierMalerei.fahnenGrenzen(groesse);
            expect(fahneBox.left, greaterThanOrEqualTo(16));
            expect(fahneBox.top, greaterThanOrEqualTo(16));
            expect(fahneBox.right, lessThanOrEqualTo(groesse.width - 16));
            expect(fahneBox.bottom, lessThanOrEqualTo(groesse.height - 16));
            expect(
              fahneBox.overlaps(reiheRect),
              isFalse,
              reason: '$name: Zielfahne darf das 5×3-Raster nicht überdecken.',
            );
            final titelRect = tester.getRect(find.text('Buch voll!'));
            expect(
              fahneBox.overlaps(titelRect),
              isFalse,
              reason: '$name: Zielfahne darf den Titel nicht überdecken.',
            );
            final fahnePunkte = <Offset>[
              for (var ix = 1; ix <= 8; ix++)
                for (var iy = 1; iy <= 6; iy++)
                  Offset(
                    fahneBox.left + fahneBox.width * ix / 9,
                    fahneBox.top + fahneBox.height * iy / 7,
                  ),
            ];
            final fahneFarben = await farbenAnPunkten(tester, fahnePunkte);
            expect(
              fahneFarben.any(
                (c) => farbAbstand(c, const Color(0xFF1F4E79)) < 35,
              ),
              isTrue,
              reason: '$name: Zielfahne zeigt marineblaue Karos.',
            );
            expect(
              fahneFarben.any(
                (c) => farbAbstand(c, const Color(0xFFFFFFFF)) < 35,
              ),
              isTrue,
              reason: '$name: Zielfahne zeigt weiße Karos.',
            );

            expect(tester.takeException(), isNull);
            if (name == '1280x800') {
              await foto(
                tester,
                'ap3-08-fahrzeuge-buch-voll-feier-1280x800',
              );
            }
          }
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );
    },
  );
}
