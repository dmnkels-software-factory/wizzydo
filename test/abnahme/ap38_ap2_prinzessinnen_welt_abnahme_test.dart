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

/// Abnahme AP2 (Issue #38 – „Prinzessinnen-Welt mit Stickerbuch und
/// Buch-voll-Feier“).
///
/// Geprüfte Akzeptanzkriterien der Spezifikation:
/// 6. „Mit der Wahl Mädchen zeigt das Stickerbuch genau die 15
///    Prinzessinnen-Motive (Prinzessin, Kutsche, Schuh, Spiegel, Fee, Frosch,
///    Diadem, Schmuckkasten, Schwan, Teeparty, Einhorn, Krone, Schloss,
///    Zauberstab, Herz), alle als geladene Bilder; dasselbe gilt für die
///    Sticker-Vergabe nach einem Spiel.“
/// 7. „Die zehn neuen Prinzessinnen-Sticker und das Ersatz-Einhorn liegen
///    unter `assets/ui/` als `sticker_prinzessin.png`, `sticker_kutsche.png`,
///    `sticker_schuh.png`, `sticker_spiegel.png`, `sticker_fee.png`,
///    `sticker_frosch.png`, `sticker_diadem.png`, `sticker_schmuckkasten.png`,
///    `sticker_schwan.png`, `sticker_teeparty.png` und `sticker_einhorn.png`
///    und werden im Stickerbuch angezeigt.“
/// 8. „Die Prinzessinnen-Welt hat ein eigenes Stickerbuch-Design (Hintergrund,
///    Rahmen, Deko), das sich vom bisherigen Einheitsdesign unterscheidet.“
/// 9. „Sind alle 15 Prinzessinnen-Sticker gesammelt, erscheint die eigene
///    ‚Buch voll‘-Feier der Prinzessinnen-Welt.“
///
/// Kriterium 10 („Prinzessinnen-Stickerbuch und -Feier sind kindgerecht und im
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

  /// Die 15 Prinzessinnen-Motive der Spezifikation in exakter Slot-Reihenfolge.
  const erwartetePrinzessinnenAssets = <String>[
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
  ];

  /// Die zehn neuen Prinzessinnen-Sticker und das Ersatz-Einhorn (Kriterium 7).
  const elfNeueUndErsatzAssets = <String>[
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
  ];

  /// Assets, die im Prinzessinnen-Stickerbuch nie erscheinen dürfen (Fahrzeuge
  /// und alte Einheits-Motive).
  const verboteneFremdAssets = <String>[
    'assets/ui/sticker_polizei.png',
    'assets/ui/sticker_feuerwehr.png',
    'assets/ui/sticker_rennauto.png',
    'assets/ui/sticker_bagger.png',
    'assets/ui/sticker_zug.png',
    'assets/ui/sticker_rakete.png',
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

  /// Wählt beim ersten Start das Mädchen-Bild (Prinzessin) auf `WeltwahlScreen`
  /// und wartet, bis der Home-Screen frei ist.
  Future<void> waehleMaedchenAufWeltwahl(WidgetTester tester) async {
    expect(find.byType(WeltwahlScreen).hitTestable(), findsOneWidget);
    await tester.tap(
      find
          .byKey(WeltwahlKeys.karteTouch(StickerWelt.prinzessinnen))
          .hitTestable(),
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

  /// Prüft, dass im Kinderbereich des Prinzessinnen-Stickerbuchs (Kopfzeile,
  /// Deko, 15-Slot-Raster – alles außerhalb `UntereNavigation`) keinerlei
  /// Lesetext oder Ziffern erscheinen.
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
          '$kontext: Das Prinzessinnen-Stickerbuch zeigt keine Ziffern und '
          'keinen Lesetext außerhalb der unteren Navigation (gefunden: $buchTexte).',
    );
  }

  // ---- Kriterium 6: Alle 15 Prinzessinnen-Motive im Buch & bei Vergabe ----

  group(
    'AP2-6: Mit der Wahl Mädchen zeigt das Stickerbuch genau die 15 '
    'Prinzessinnen-Motive, alle als geladene Bilder; dasselbe gilt für die '
    'Sticker-Vergabe nach einem Spiel',
    () {
      testWidgets(
        'AP2-6a: Erster Start → Mädchen wählen → Stickerbuch leer (15 '
        'gesperrte Slots) → alle 15 Prinzessinnen-Motive in Slot-Reihenfolge '
        'als echt geladene Bilder im Hoch- (3×5) und Querformat (5×3), keine '
        'Fremdmotive, kein Lesetext',
        (tester) async {
          final weltStore = InMemoryStickerWeltStore();
          final controller = await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: weltStore,
          );

          // 1. Echter Erststart: Mädchen (Prinzessin) wählen.
          await waehleMaedchenAufWeltwahl(tester);
          expect(await weltStore.read(), StickerWelt.prinzessinnen);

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
              find.descendant(of: slot, matching: find.byIcon(Icons.lock_rounded)),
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
          await foto(tester, 'ap2-03-prinzessinnen-stickerbuch-teilstand-800x1280');

          // 4. Alle 15 Slots freigeschaltet im Hochformat (800×1280, 3×5)
          //    und alle 15 Prinzessinnen-Bilder echt geladen prüfen.
          final vollController = await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: InMemoryStickerWeltStore(
              initial: StickerWelt.prinzessinnen,
            ),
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
            expect(bildFinder, findsOneWidget, reason: 'Genau 1 Bild in Slot $i');
            final img = tester.widget<Image>(bildFinder);
            final pfad = assetVon(img);
            expect(
              pfad,
              erwartetePrinzessinnenAssets[i],
              reason: 'Slot $i muss ${erwartetePrinzessinnenAssets[i]} zeigen.',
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
              kontext: 'Prinzessinnen-Slot $i ($pfad)',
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
          expect(geseheneAssets, erwartetePrinzessinnenAssets);

          // 3×5-Geometrie im Hochformat prüfen (Slot 0..2 erste Reihe, Slot 3 zweite Reihe).
          final r0 = tester.getRect(find.byKey(StickerbuchKeys.slot(0)));
          final r2 = tester.getRect(find.byKey(StickerbuchKeys.slot(2)));
          final r3 = tester.getRect(find.byKey(StickerbuchKeys.slot(3)));
          expect(r0.top, closeTo(r2.top, 1.0), reason: 'Hochformat: 3 Spalten');
          expect(r3.top, greaterThan(r0.bottom), reason: 'Hochformat: Umbruch nach 3');

          // Kein einziges Fahrzeug- oder altes Einheits-Motiv im ganzen Buch.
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
              reason: 'Fremd-Asset $fremd darf in der Prinzessinnen-Welt nicht erscheinen.',
            );
          }
          await foto(tester, 'ap2-01-prinzessinnen-stickerbuch-voll-800x1280');

          // 5. Volles Buch im Querformat (1280×800, 5×3-Raster).
          await starteEchteApp(
            tester,
            groesse: querGross,
            weltStore: InMemoryStickerWeltStore(
              initial: StickerWelt.prinzessinnen,
            ),
            fortschritt: ProgressState.mitFreigeschaltetenSlots(
              List<int>.generate(15, (i) => i),
            ),
          );
          await oeffneStickerbuch(tester);
          final q0 = tester.getRect(find.byKey(StickerbuchKeys.slot(0)));
          final q4 = tester.getRect(find.byKey(StickerbuchKeys.slot(4)));
          final q5 = tester.getRect(find.byKey(StickerbuchKeys.slot(5)));
          expect(q0.top, closeTo(q4.top, 1.0), reason: 'Querformat: 5 Spalten');
          expect(q5.top, greaterThan(q0.bottom), reason: 'Querformat: Umbruch nach 5');
          await foto(tester, 'ap2-04-prinzessinnen-stickerbuch-quer-1280x800');
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );

      testWidgets(
        'AP2-6b: Sticker-Vergabe nach Spielen mit Wahl Mädchen – Puzzle '
        '(Prinzessin, Slot 0), Schatzsuche (Frosch, Slot 5), Mathe-Markt '
        '(Teeparty, Slot 9) und Rechen-Duell (Zauberstab, Slot 13) zeigen '
        'echte geladene Prinzessinnen-Sticker und schalten exakt ihre Slots '
        'im Stickerbuch frei',
        (tester) async {
          // 1. Erster Start → Mädchen wählen → Puzzle spielen (3 Puzzles = Slot 0).
          await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: InMemoryStickerWeltStore(),
            fortschritt: const ProgressState(duellSiege: 2),
          );
          await waehleMaedchenAufWeltwahl(tester);

          await oeffnePuzzle(tester);
          // Fortschrittskarte zeigt Prinzessin (Slot 0).
          final fortschrittBild = find.descendant(
            of: find.byType(PuzzleFortschrittsKarte),
            matching: bildMitAsset('assets/ui/sticker_prinzessin.png'),
          );
          await erwarteGeladenesBild(
            tester,
            fortschrittBild,
            kontext: 'Puzzle-Fortschrittskarte (Slot 0 Prinzessin)',
          );

          // 3 Puzzles lösen → Belohnung zeigt Prinzessin, nach dem 3. Puzzle
          // „Sticker komplett!“.
          for (var teil = 1; teil <= 3; teil++) {
            final game = spielVon(tester);
            await lostPuzzleDurchTouch(tester, game);
            await erwarteBelohnungsOverlay(tester, erwartetesTeil: teil);
            final belohnungBild = find.descendant(
              of: find.byType(StickerRewardOverlay),
              matching: bildMitAsset('assets/ui/sticker_prinzessin.png'),
            );
            await erwarteGeladenesBild(
              tester,
              belohnungBild,
              kontext: 'Puzzle-Belohnung Teil $teil (Prinzessin)',
            );
            if (teil == 3) {
              expect(find.text('Sticker komplett!'), findsOneWidget);
              await foto(tester, 'ap2-05-prinzessinnen-vergabe-puzzle-800x1280');
            }
            await tippeWeiter(tester);
          }

          // Zurück zum Home → Schatzsuche spielen → Rundenende zeigt Frosch (Slot 5).
          await zurueckZumHome(tester);
          await oeffneSchatzsuche(tester);
          await spieleSchatzrundeBisEnde(tester);
          await dekodiereBilder(tester);
          final schatzBild = find.descendant(
            of: schatzRundenEnde(),
            matching: bildMitAsset('assets/ui/sticker_frosch.png'),
          );
          await erwarteGeladenesBild(
            tester,
            schatzBild,
            kontext: 'Schatzsuche-Rundenende (Slot 5 Frosch)',
          );
          await foto(tester, 'ap2-06-prinzessinnen-vergabe-schatzsuche-800x1280');
          await schatzFertig(tester);

          // Mathe-Markt spielen → Rundenende zeigt Teeparty (Slot 9).
          await oeffneMarkt(tester);
          await spieleMarktrundeBisEnde(tester);
          await dekodiereBilder(tester);
          final marktBild = find.descendant(
            of: marktRundenEnde(),
            matching: bildMitAsset('assets/ui/sticker_teeparty.png'),
          );
          await erwarteGeladenesBild(
            tester,
            marktBild,
            kontext: 'Mathe-Markt-Rundenende (Slot 9 Teeparty)',
          );
          await marktFertig(tester);

          // Rechen-Duell gewinnen (3. Sieg = Aufstieg Holz-Urkunde → Slot 13 Zauberstab).
          await oeffneDuell(tester);
          await gewinneDuell(tester);
          await dekodiereBilder(tester);
          final duellBild = find.descendant(
            of: duellRundenEnde(),
            matching: bildMitAsset('assets/ui/sticker_zauberstab.png'),
          );
          await erwarteGeladenesBild(
            tester,
            duellBild,
            kontext: 'Rechen-Duell-Rundenende (Slot 13 Zauberstab)',
          );
          await duellFertig(tester);

          // Stickerbuch öffnen: exakt die 4 verdienten Slots (0, 5, 9, 13)
          // sind mit ihren Prinzessinnen-Motiven freigeschaltet!
          await oeffneStickerbuch(tester);
          const verdient = <int, String>{
            0: 'assets/ui/sticker_prinzessin.png',
            5: 'assets/ui/sticker_frosch.png',
            9: 'assets/ui/sticker_teeparty.png',
            13: 'assets/ui/sticker_zauberstab.png',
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
                StickerWelt.prinzessinnen,
              ),
            for (var s = 0; s < 4; s++)
              ui_katalog.StickerKatalog.stickerFuer(
                RundenEndeStickerArt.schatz,
                s,
                StickerWelt.prinzessinnen,
              ),
            for (var m = 0; m < 4; m++)
              ui_katalog.StickerKatalog.stickerFuer(
                RundenEndeStickerArt.markt,
                m,
                StickerWelt.prinzessinnen,
              ),
            for (var u = 0; u < 2; u++)
              ui_katalog.StickerKatalog.stickerFuer(
                RundenEndeStickerArt.urkunde,
                u,
                StickerWelt.prinzessinnen,
              ),
          ];
          expect(
            vergabeAssets,
            erwartetePrinzessinnenAssets,
            reason:
                'Alle 15 Spiel-Vergaben decken exakt die 15 Prinzessinnen-Motive ab.',
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 6)),
      );

      testWidgets(
        'AP2-6c: Wiederholte Spielrunden bei bereits vollen Spiel-Zählern '
        '(Schatzsuche, Mathe-Markt, Rechen-Duell) schalten keine zusätzlichen '
        'Welt-Slots frei und lösen keine vorzeitige Feier aus',
        (tester) async {
          const ausgangsSlots = <int>[5, 6, 7, 8];
          final controller = await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: InMemoryStickerWeltStore(
              initial: StickerWelt.prinzessinnen,
            ),
            fortschritt: ProgressState.mitFreigeschaltetenSlots(
              ausgangsSlots,
              solvedPuzzles: ProgressState.totalPuzzles,
              schatzSticker: ProgressState.schatzStickerCount,
              marktSticker: ProgressState.marktStickerCount,
              duellUrkunden: ProgressState.duellUrkundenCount,
              duellSiege: 2,
            ),
          );
          expect(controller.freigeschalteteSlots, ausgangsSlots.toSet());

          // 1. Zusätzliche Schatzsuche-Runde bei bereits 4/4 Schatz-Stickern.
          await oeffneSchatzsuche(tester);
          await spieleSchatzrundeBisEnde(tester);
          await schatzFertig(tester);
          expect(controller.freigeschalteteSlots, ausgangsSlots.toSet());
          expect(find.byKey(CelebrationScreen.prinzessinnenKey), findsNothing);

          // 2. Zusätzliche Mathe-Markt-Runde bei bereits 4/4 Markt-Stickern.
          await oeffneMarkt(tester);
          await spieleMarktrundeBisEnde(tester);
          await marktFertig(tester);
          expect(controller.freigeschalteteSlots, ausgangsSlots.toSet());
          expect(find.byKey(CelebrationScreen.prinzessinnenKey), findsNothing);

          // 3. Zusätzlicher Duell-Sieg (Aufstiegsschwelle) bei bereits 4/4 Urkunden.
          await oeffneDuell(tester);
          await gewinneDuell(tester);
          await duellFertig(tester);
          expect(controller.freigeschalteteSlots, ausgangsSlots.toSet());
          expect(find.byKey(CelebrationScreen.prinzessinnenKey), findsNothing);

          // Im Stickerbuch bleiben exakt die ursprünglichen 4 Slots frei.
          await oeffneStickerbuch(tester);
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
            if (ausgangsSlots.contains(i)) {
              expect(
                find.descendant(of: slot, matching: find.byType(Image)),
                findsOneWidget,
                reason: 'Ausgangs-Slot $i muss freigeschaltet bleiben.',
              );
            } else {
              expect(
                find.descendant(
                  of: slot,
                  matching: find.byIcon(Icons.lock_rounded),
                ),
                findsOneWidget,
                reason:
                    'Slot $i darf bei vollen Zählern nicht zusätzlich '
                    'freigeschaltet werden.',
              );
            }
          }
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 6)),
      );
    },
  );

  // ---- Kriterium 7: 10 neue Prinzessinnen-Sticker + Ersatz-Einhorn --------

  group(
    'AP2-7: Die zehn neuen Prinzessinnen-Sticker und das Ersatz-Einhorn liegen '
    'unter assets/ui/ und werden im Stickerbuch angezeigt',
    () {
      testWidgets(
        'AP2-7a: Alle 11 Dateien liegen als echte PNGs unter assets/ui/, sind '
        'über rootBundle dekodierbar und werden im Prinzessinnen-Stickerbuch '
        'sichtbar gerendert',
        (tester) async {
          const pngSignatur = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

          // 1. Dateien auf Platte (PNG-Signatur) und über Asset-Bundle dekodierbar.
          for (final pfad in elfNeueUndErsatzAssets) {
            final datei = File(pfad);
            expect(
              datei.existsSync(),
              isTrue,
              reason: 'Kriterium 7: Datei $pfad fehlt unter assets/ui/.',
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

          // 2. Alle 11 Dateien im echten Prinzessinnen-Stickerbuch sichtbar
          //    gerendert (Pixel-Stichprobe je Slot beweist echte Grafik, keine
          //    leere Kachel).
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

          for (var slotIndex = 0; slotIndex < elfNeueUndErsatzAssets.length; slotIndex++) {
            final erwartetesAsset = elfNeueUndErsatzAssets[slotIndex];
            final slotFinder = find.byKey(StickerbuchKeys.slot(slotIndex));
            final bildFinder = find.descendant(
              of: slotFinder,
              matching: bildMitAsset(erwartetesAsset),
            );
            await erwarteGeladenesBild(
              tester,
              bildFinder,
              kontext: 'Kriterium 7 Slot $slotIndex ($erwartetesAsset)',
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

  // ---- Kriterium 8: Eigenes Stickerbuch-Design der Prinzessinnen-Welt -----

  group(
    'AP2-8: Die Prinzessinnen-Welt hat ein eigenes Stickerbuch-Design '
    '(Hintergrund, Rahmen, Deko), das sich vom bisherigen Einheitsdesign '
    'unterscheidet',
    () {
      testWidgets(
        'AP2-8a: Prinzessinnen-Design unterscheidet sich in Hintergrund '
        '(#FFE0EE → #E5C9F5), Gold-Doppelrahmen (#E0A83A) und Eck-Deko '
        '(Krone, Herz, Zauberstab, 15–20 % Deckkraft) vom Einheitsdesign – '
        'sichtbar im gerenderten Bild, Design-Regeln auf allen Tablet-Größen',
        (tester) async {
          final prinzessinDesign = designsFuer(StickerWelt.prinzessinnen);
          const einheit = StickerBuchDesign.einheitsDesign;

          // 1. Struktureller Kontrast zum Einheitsdesign.
          expect(
            prinzessinDesign.hintergrundVerlauf,
            isNot(equals(einheit.hintergrundVerlauf)),
            reason: 'Eigener Hintergrund-Verlauf statt Einheits-Sand.',
          );
          expect(
            prinzessinDesign.hintergrundVerlauf.colors,
            <Color>[const Color(0xFFFFE0EE), const Color(0xFFE5C9F5)],
            reason: 'Prinzessinnen-Verlauf #FFE0EE → #E5C9F5 laut Entwurf.',
          );
          expect(
            prinzessinDesign.rahmenFarbe,
            isNot(equals(einheit.rahmenFarbe)),
          );
          expect(prinzessinDesign.rahmenFarbe, const Color(0xFFE0A83A));
          expect(
            prinzessinDesign.rahmenStil,
            StickerBuchRahmenStil.goldDoppellinie,
          );
          expect(prinzessinDesign.rahmenStil, isNot(equals(einheit.rahmenStil)));
          expect(einheit.dekoAssets, isEmpty);
          expect(
            prinzessinDesign.dekoAssets,
            containsAll(<String>[
              BilderbuchAssets.stickerKrone,
              BilderbuchAssets.stickerHerz,
              BilderbuchAssets.stickerZauberstab,
            ]),
          );
          expect(
            prinzessinDesign.dekoDeckkraft,
            inInclusiveRange(0.15, 0.20),
            reason: 'Eck-Deko 15–20 % Deckkraft laut Entwurf.',
          );

          // 2. Gerenderten Pixelvergleich: Einheitsbuch (welt: null) vs.
          //    Prinzessinnen-Buch (seit AP3 hat auch Fahrzeuge ein eigenes
          //    15-Slot-Design).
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

          // Keine alten Einheitsbuch-Reiter oder -Titel mehr.
          expect(find.text('Mein Stickerbuch'), findsNothing);
          expect(key('touch-buch-puzzle'), findsNothing);
          expect(key('touch-buch-schaetze'), findsNothing);
          expect(find.byKey(StickerbuchKeys.seite), findsOneWidget);
          expect(find.byKey(StickerbuchKeys.deko), findsOneWidget);

          // Deko-Ebene rendert Kronen, Herzen und Zauberstab mit 15–20 % Deckkraft.
          final dekoFinder = find.byKey(StickerbuchKeys.deko);
          final dekoOpacity = tester.widget<Opacity>(
            find.descendant(of: dekoFinder, matching: find.byType(Opacity)),
          );
          expect(dekoOpacity.opacity, inInclusiveRange(0.15, 0.20));
          final dekoBilder = tester
              .widgetList<Image>(
                find.descendant(of: dekoFinder, matching: find.byType(Image)),
              )
              .map(assetVon)
              .toSet();
          expect(
            dekoBilder,
            containsAll(<String>[
              BilderbuchAssets.stickerKrone,
              BilderbuchAssets.stickerHerz,
              BilderbuchAssets.stickerZauberstab,
            ]),
          );

          // Gerenderte Pixel: Hintergrund ist klar anders als im Einheitsbuch
          // (Rosa statt Wiese/Himmel), und der Rahmen um die Buch-Seite zeigt
          // Gold (#E0A83A).
          final prinzessinHintergrund = (await farbenAnPunkten(
            tester,
            const <Offset>[Offset(10, 120)],
          )).single;
          expect(
            farbAbstand(prinzessinHintergrund, einheitHintergrund),
            greaterThan(35),
            reason:
                'Gerenderter Hintergrund muss sich klar vom Einheitsdesign '
                'unterscheiden (Einheit: $einheitHintergrund, Prinzessin: '
                '$prinzessinHintergrund).',
          );
          expect(
            farbAbstand(prinzessinHintergrund, const Color(0xFFFFE0EE)),
            lessThan(45),
            reason: 'Oberer Hintergrund trägt den Rosa-Ton #FFE0EE.',
          );

          final seiteRect = tester.getRect(find.byKey(StickerbuchKeys.seite));
          final rahmenPixel = await farbenAnPunkten(tester, <Offset>[
            Offset(seiteRect.center.dx, seiteRect.top + 2),
            Offset(seiteRect.left + 2, seiteRect.center.dy),
          ]);
          for (final p in rahmenPixel) {
            expect(
              farbAbstand(p, const Color(0xFFE0A83A)),
              lessThan(45),
              reason: 'Goldrahmen (#E0A83A) sichtbar an der Buchseite: war $p',
            );
          }

          // 3. Alle vier Tablet-Größen (Hoch- & Querformat): Touch-Ziele ≥ 72 dp,
          //    keine Überlappungen, kein Überlauf.
          for (final (name, groesse, _) in alleGeraete) {
            await starteEchteApp(
              tester,
              groesse: groesse,
              weltStore: InMemoryStickerWeltStore(
                initial: StickerWelt.prinzessinnen,
              ),
              fortschritt: ProgressState.mitFreigeschaltetenSlots(
                List<int>.generate(15, (i) => i),
              ),
            );
            await oeffneStickerbuch(tester);
            expect(
              tester.takeException(),
              isNull,
              reason: '$name: Kein Layout-Überlauf im Prinzessinnen-Stickerbuch.',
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
              await foto(tester, 'ap2-02-prinzessinnen-stickerbuch-voll-600x960');
            }
          }
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );

      // Kanonische Pixel-Goldens des Prinzessinnen-Stickerbuchs.
      for (final (name, groesse) in portraitGeraete) {
        testWidgets(
          'AP2-8b ($name dp): Kanonisches Golden des Prinzessinnen-Stickerbuchs '
          '(15/15 Sticker, ohne Überlauf)',
          (tester) async {
            await starteEchteApp(
              tester,
              groesse: groesse,
              weltStore: InMemoryStickerWeltStore(
                initial: StickerWelt.prinzessinnen,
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
                  'goldens/ap38_ap2_prinzessinnen_stickerbuch_$name.png'
                ),
              );
            }
          },
          timeout: const Timeout(Duration(minutes: 3)),
        );
      }
    },
  );

  // ---- Kriterium 9: Eigene „Buch voll“-Feier der Prinzessinnen-Welt -------

  group(
    'AP2-9: Sind alle 15 Prinzessinnen-Sticker gesammelt, erscheint die eigene '
    '„Buch voll“-Feier der Prinzessinnen-Welt',
    () {
      testWidgets(
        'AP2-9a: 15. Sticker über Puzzle verdienen → „Weiter“ öffnet '
        'Prinzessinnen-Feier (Key feier_prinzessinnen, eigene Gestaltung, '
        'Sprachausgabe, 15 Sticker, ≤ 40 Partikel) → Auto-Schließen nach 6 s '
        'führt ins Stickerbuch → Feier-Knopf öffnet erneut → „Stickerbuch '
        'ansehen“ überspringt sofort',
        (tester) async {
          final ttsAufrufe = richteTtsKanalEin(tester);
          // 14/15 Slots frei (Slots 0..3 aus 14 Puzzles + Slots 5..14 aus den
          // Mathe-Spielen); genau das 15. Puzzle schaltet Slot 4 (Fee) frei!
          await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: InMemoryStickerWeltStore(
              initial: StickerWelt.prinzessinnen,
            ),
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

          // Belohnung zeigt Slot 4 (Fee), Feier wartet auf „Weiter“.
          expect(
            find.descendant(
              of: find.byType(StickerRewardOverlay),
              matching: bildMitAsset('assets/ui/sticker_fee.png'),
            ),
            findsOneWidget,
          );
          expect(find.byKey(CelebrationScreen.prinzessinnenKey), findsNothing);

          // „Weiter“ startet die eigene Prinzessinnen-„Buch voll“-Feier!
          await tippeWeiter(tester);
          await tester.pump(BilderbuchMasse.feierKonfettiDauer);
          await dekodiereBilder(tester);

          final feier = find.byKey(CelebrationScreen.prinzessinnenKey);
          expect(
            feier,
            findsOneWidget,
            reason: 'Bei 15/15 Stickern erscheint feier_prinzessinnen.',
          );
          expect(find.text('Buch voll!'), findsOneWidget);
          expect(
            find.text('Du hast alle 15 Sticker gesammelt.'),
            findsOneWidget,
          );

          // Eigene Prinzessinnen-Gestaltung vs. Einheits-Feier.
          expect(
            StickerBuchDesign.prinzessinnen.feierStil,
            StickerBuchFeierStil.prinzessinnen,
          );
          expect(
            StickerBuchDesign.prinzessinnen.feierHintergrund,
            isNot(equals(StickerBuchDesign.einheitsDesign.feierHintergrund)),
          );
          expect(
            PrinzessinnenFeierMalerei.partikelAnzahl,
            lessThanOrEqualTo(40),
            reason: 'Leistungsbudget: höchstens 40 Partikel in der Feier.',
          );
          expect(
            find.descendant(
              of: feier,
              matching: find.byWidgetPredicate(
                (w) => w is CustomPaint && w.painter is PrinzessinnenFeierMalerei,
              ),
            ),
            findsOneWidget,
            reason: 'Prinzessinnen-Feier nutzt PrinzessinnenFeierMalerei.',
          );
          expect(
            find.descendant(
              of: feier,
              matching: bildMitAsset(BilderbuchAssets.stickerPrinzessin),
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
          // Alle 15 Prinzessinnen-Sticker sind in der Feier-Reihe sichtbar.
          final reihe = find.byKey(CelebrationScreen.reiheKey);
          final reihenAssets = tester
              .widgetList<Image>(
                find.descendant(of: reihe, matching: find.byType(Image)),
              )
              .map(assetVon)
              .toList();
          expect(reihenAssets, erwartetePrinzessinnenAssets);

          // Sprachausgabe verkündet das volle Buch.
          final gesprochen = gesprocheneTexte(ttsAufrufe);
          expect(
            gesprochen.any((s) => s.contains('Juhu! Dein Buch ist voll!')),
            isTrue,
            reason:
                'Die Prinzessinnen-Feier spricht „Juhu! Dein Buch ist voll!“ '
                '(gesprochen: $gesprochen).',
          );

          await foto(tester, 'ap2-07-prinzessinnen-buch-voll-feier-800x1280');

          // Automatisches Schließen nach ca. 6 s zurück ins Stickerbuch.
          await tester.pump(CelebrationScreen.autoSchliessDauer);
          await tester.pump(const Duration(milliseconds: 200));
          expect(
            find.byKey(CelebrationScreen.prinzessinnenKey),
            findsNothing,
            reason: 'Nach 6 s schließt sich die Prinzessinnen-Feier von selbst.',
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
          await tester.tap(find.byKey(StickerbuchKeys.feierKnopf).hitTestable());
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            find.byKey(CelebrationScreen.prinzessinnenKey),
            findsOneWidget,
          );
          await tester.tap(find.byKey(touchKey(feierKnopfBuch)).hitTestable());
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byKey(CelebrationScreen.prinzessinnenKey), findsNothing);
          expect(find.byKey(StickerbuchKeys.raster).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );

      testWidgets(
        'AP2-9b: Kein vorzeitiges Auslösen bei nur 5/5 Puzzles (5/15 Slots); '
        '15. Sticker über Schatzsuche löst nach „Fertig“ die Prinzessinnen-'
        'Feier aus; „Nochmal von vorn“ leert den Stand hinter der '
        'Erwachsenen-Sperre (Issue 85)',
        (tester) async {
          // 1. Nur 5/5 Puzzle-Sticker (5/15 Welt-Slots) → KEINE Feier!
          await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: InMemoryStickerWeltStore(
              initial: StickerWelt.prinzessinnen,
            ),
            fortschritt: const ProgressState(solvedPuzzles: 14),
          );
          await oeffnePuzzle(tester);
          await lostPuzzleDurchTouch(tester, spielVon(tester));
          await erwarteBelohnungsOverlay(tester, erwartetesTeil: 3);
          await tippeWeiter(tester);
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            find.byKey(CelebrationScreen.prinzessinnenKey),
            findsNothing,
            reason:
                'Bei erst 5 von 15 Welt-Stickern darf die Buch-voll-Feier '
                'nicht erscheinen.',
          );

          // 2. 14/15 Slots frei (Slot 8 Schwan fehlt: schatzSticker == 3) →
          //    Schatzsuche-Runde spielen → „Fertig“ → Prinzessinnen-Feier!
          final controller = await starteEchteApp(
            tester,
            groesse: hochGross,
            weltStore: InMemoryStickerWeltStore(
              initial: StickerWelt.prinzessinnen,
            ),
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
              matching: bildMitAsset('assets/ui/sticker_schwan.png'),
            ),
            findsOneWidget,
            reason: '4. Schatz-Sticker ist Slot 8 (Schwan).',
          );
          expect(controller.weltBuchVoll, isTrue);

          // „Fertig“ schließt Schatzsuche → zurück zur Shell → Feier erscheint!
          await tester.tap(key('schatz-fertig').hitTestable());
          await warteBisWeg(tester, schatz());
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            find.byKey(CelebrationScreen.prinzessinnenKey),
            findsOneWidget,
            reason:
                'Nach Rückkehr aus dem Mathe-Spiel mit dem 15. Sticker muss '
                'die Prinzessinnen-Feier automatisch erscheinen.',
          );

          // „Nochmal von vorn“ öffnet die Erwachsenen-Sperre (Issue #85); nach
          // bestandener Rechenaufgabe schließt sie die Feier und setzt die
          // Slots auf 0.
          await tester.tap(find.byKey(touchKey(feierKnopfNochmal)).hitTestable());
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byKey(SperreKeys.dialog), findsOneWidget);
          expect(find.byKey(CelebrationScreen.prinzessinnenKey), findsOneWidget);
          expect(controller.anzahlFreigeschalteteSlots, 15,
              reason: 'Ein Tipp allein setzt die Slots nicht zurück');
          await loeseSperre(tester);
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byKey(SperreKeys.dialog), findsNothing);
          expect(find.byKey(CelebrationScreen.prinzessinnenKey), findsNothing);
          expect(controller.anzahlFreigeschalteteSlots, 0);
          expect(controller.weltBuchVoll, isFalse);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );

      // Kanonische Pixel-Goldens & Querformat-Prüfung der Prinzessinnen-Feier.
      for (final (name, groesse) in portraitGeraete) {
        testWidgets(
          'AP2-9c ($name dp): Kanonisches Golden der Prinzessinnen-„Buch '
          'voll“-Feier (Touch-Ziele ≥ 72 dp, kein Überlauf)',
          (tester) async {
            await starteEchteApp(
              tester,
              groesse: groesse,
              weltStore: InMemoryStickerWeltStore(
                initial: StickerWelt.prinzessinnen,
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

            expect(
              find.byKey(CelebrationScreen.prinzessinnenKey),
              findsOneWidget,
            );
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
                  'goldens/ap38_ap2_prinzessinnen_buch_voll_$name.png'
                ),
              );
            }
          },
          timeout: const Timeout(Duration(minutes: 3)),
        );
      }

      testWidgets(
        'AP2-9d (960x600 & 1280x800 dp Querformat): Prinzessinnen-„Buch voll“-'
        'Feier mit ausgewogenem 5×3-Raster neben der Bühne, vollständigem '
        'Regenbogenbogen im Bild und nebeneinanderliegenden Knöpfen ≥ 72 dp',
        (tester) async {
          for (final (name, groesse) in const <(String, Size)>[
            ('960x600', querKlein),
            ('1280x800', querGross),
          ]) {
            await starteEchteApp(
              tester,
              groesse: groesse,
              weltStore: InMemoryStickerWeltStore(
                initial: StickerWelt.prinzessinnen,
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

            final feier = find.byKey(CelebrationScreen.prinzessinnenKey);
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

            // Vollständiger Regenbogenbogen im Bild (Scheitel nicht oben
            // abgeschnitten): Am äußersten oberen Rand (y = 0) liegt reiner
            // Hintergrund, darunter (y = 4..48 bei x = Mitte) ist der
            // Regenbogen-Scheitel sichtbar.
            final mitteX = groesse.width / 2;
            final stichproben = await farbenAnPunkten(tester, <Offset>[
              Offset(mitteX, 0),
              Offset(mitteX - 24, 0),
              for (var y = 4.0; y <= 48.0; y += 4.0) Offset(mitteX, y),
            ]);
            final randMitte = stichproben[0];
            final randNeben = stichproben[1];
            expect(
              farbAbstand(randMitte, randNeben),
              lessThan(12),
              reason:
                  '$name: Oberster Rand bei x=$mitteX zeigt ruhigen '
                  'Hintergrund statt abgeschnittenem Bogen ($randMitte vs. '
                  '$randNeben).',
            );
            final maxBogenKontrast = stichproben
                .skip(2)
                .map((c) => farbAbstand(c, randMitte))
                .reduce(math.max);
            expect(
              maxBogenKontrast,
              greaterThan(18),
              reason:
                  '$name: Regenbogen-Scheitel muss unterhalb des oberen Rands '
                  'bei x=$mitteX sichtbar sein (max. Farbabstand: '
                  '$maxBogenKontrast).',
            );

            expect(tester.takeException(), isNull);
            if (name == '1280x800') {
              await foto(
                tester,
                'ap2-08-prinzessinnen-buch-voll-feier-1280x800',
              );
            }
          }
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );
    },
  );
}
