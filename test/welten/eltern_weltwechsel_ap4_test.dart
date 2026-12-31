import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/audio/presets.dart';
import 'package:lernolino/data/welt_wahl.dart';
import 'package:lernolino/fehlerberichte/sentry_optionen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/fortschritt_db.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/stickerbuch/stickerbuch_design.dart';
import 'package:lernolino/stickerbuch/stickerbuch_keys.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/parents/eltern_keys.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatzsuche_screen.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/welten/sticker_katalog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';
import '../helfer/sperre_helfer.dart';

/// Tests für Issue #38, AP4 – Sticker-Welt im Eltern-Bereich umschalten:
/// - Kriterium 16: Im Eltern-Bereich lässt sich die Sticker-Welt ändern;
///   spätestens beim nächsten Öffnen zeigt das Stickerbuch die neue Welt, und
///   beim nächsten Start erscheint keine erneute Auswahl.
/// - Kriterium 17: Bereits gesammelte Sticker bleiben erhalten: Nach dem
///   Wechsel ist in der neuen Welt derselbe Freischaltstand freigeschaltet
///   (z. B. 7 von 15), und ein Wechsel zurück zeigt denselben Stand.
/// - Kriterium 18: Eltern-Bereich und Umschaltung halten die bestehenden
///   Design-Regeln ein (Touch-Ziele ≥ 72 dp, keine Überlappungen, Fließtext
///   ≥ 16 sp, kein Überlauf in Hoch- und Querformat) und funktionieren ohne
///   Internetverbindung sowie ohne Welt-/Geschlechts-Leaks in Fehlerberichten.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  const tonKnopf = ValueKey<String>('touch-ton');
  const navBuch = ValueKey<String>('touch-nav-buch');
  const homePuzzle = ValueKey<String>('home-puzzle');
  const homeSchatzsuche = ValueKey<String>('home-schatzsuche');

  const alleGeraete = <(String, Size)>[
    ('600x960', Size(600, 960)),
    ('800x1280', Size(800, 1280)),
    ('960x600', Size(960, 600)),
    ('1280x800', Size(1280, 800)),
  ];

  String? assetVonImage(Image image) {
    final provider = image.image;
    if (provider is ResizeImage) {
      final inner = provider.imageProvider;
      return inner is AssetImage ? inner.assetName : null;
    }
    return provider is AssetImage ? provider.assetName : null;
  }

  int? cacheBreiteVonImage(Image image) {
    final provider = image.image;
    return provider is ResizeImage ? provider.width : null;
  }

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Finder sheet() => find.byType(ElternBereichSheet);
  Finder inSheet(Finder matching) =>
      find.descendant(of: sheet(), matching: matching);

  /// Öffnet den Eltern-Bereich wie ein Elternteil: Langer Druck auf den
  /// Lautsprecher öffnet die Erwachsenen-Sperre (Issue #85 AP2), die gelöste
  /// Aufgabe das Sheet.
  Future<void> oeffneElternbereich(WidgetTester tester) async {
    expect(sheet(), findsNothing);
    await tester.longPress(find.byKey(tonKnopf).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(SperreKeys.dialog), findsOneWidget);
    expect(sheet(), findsNothing);
    await loeseSperre(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(sheet(), findsOneWidget);
  }

  Future<void> schliesseElternbereich(WidgetTester tester) async {
    // Oben links liegt in allen vier Formaten (Hoch- und Querformat) auf der
    // abgedunkelten ModalBarrier neben/über dem Sheet.
    await tester.tapAt(const Offset(24, 24));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(sheet(), findsNothing);
  }

  Future<void> oeffneStickerbuch(WidgetTester tester) async {
    await tester.tap(find.byKey(navBuch).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(StickerbuchKeys.raster), findsOneWidget);
  }

  List<String> bilderInSlot(WidgetTester tester, int slotIndex) => tester
      .widgetList<Image>(
        find.descendant(
          of: find.byKey(StickerbuchKeys.slot(slotIndex)),
          matching: find.byType(Image),
        ),
      )
      .map(assetVonImage)
      .whereType<String>()
      .toList();

  /// Prüft alle 15 Slots im offenen Welt-Stickerbuch gegen [erwarteteSlots]
  /// und [welt]: freigeschaltete Slots zeigen exakt das Motiv dieser Welt,
  /// gesperrte zeigen das Schloss und kein Stickerbild, und das aktive
  /// Stickerbuch-Design entspricht [welt].
  void pruefeStickerbuchStand(
    WidgetTester tester, {
    required StickerWelt welt,
    required Set<int> erwarteteSlots,
  }) {
    expect(find.byKey(StickerbuchKeys.raster), findsOneWidget);

    final sterne = tester.widget<Semantics>(
      find.byKey(StickerbuchKeys.fortschrittSterne),
    );
    expect(
      sterne.properties.label,
      '${erwarteteSlots.length} von ${StickerKatalog.anzahlSlots} Stickern',
    );

    final andere = welt == StickerWelt.prinzessinnen
        ? StickerWelt.fahrzeuge
        : StickerWelt.prinzessinnen;
    final andereAssets = StickerKatalog.motiveFuer(andere)
        .map((m) => m.assetPfad)
        .toSet();

    for (var slot = 0; slot < StickerKatalog.anzahlSlots; slot++) {
      final slotFinder = find.byKey(StickerbuchKeys.slot(slot));
      expect(slotFinder, findsOneWidget);
      final bilder = bilderInSlot(tester, slot);
      if (erwarteteSlots.contains(slot)) {
        final erwartet = StickerKatalog.motivFuerSlot(welt, slot).assetPfad;
        expect(bilder, <String>[
          erwartet,
        ], reason: 'Slot $slot (${welt.schluessel}) muss $erwartet zeigen.');
        expect(
          find.descendant(
            of: slotFinder,
            matching: find.byIcon(Icons.lock_rounded),
          ),
          findsNothing,
        );
      } else {
        expect(
          bilder,
          isEmpty,
          reason: 'Gesperrter Slot $slot darf kein Sticker-Bild zeigen.',
        );
        expect(
          find.descendant(
            of: slotFinder,
            matching: find.byIcon(Icons.lock_rounded),
          ),
          findsOneWidget,
        );
      }
      for (final asset in bilder) {
        expect(
          andereAssets,
          isNot(contains(asset)),
          reason: 'Kein Fremd-Sticker ($asset) der anderen Welt erlaubt.',
        );
      }
    }

    // Design-Echtheit: Hintergrund-Verlauf entspricht exakt der gewählten Welt.
    final erwartetDesign = StickerBuchDesign.designsFuer(welt);
    final hintergrundVorhanden = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .any((box) {
          final deko = box.decoration;
          return deko is BoxDecoration &&
              deko.gradient == erwartetDesign.hintergrundVerlauf;
        });
    expect(
      hintergrundVorhanden,
      isTrue,
      reason: 'Stickerbuch muss den Verlauf von ${welt.titel} tragen.',
    );
  }

  /// Startet eine neue App-Instanz auf der gemeinsamen SQLite-Datei [dbDatei]
  /// (genau wie `main.dart` auf dem Gerät) und wartet, bis Fortschritt und
  /// Welt-Wahl geladen sind.
  Future<
    ({
      DriftProgressStore progressStore,
      DriftStickerWeltStore weltStore,
      ProgressController controller,
    })
  >
  starteAppMitSqlite(
    WidgetTester tester, {
    required File dbDatei,
    Size groesse = const Size(800, 1280),
  }) async {
    stelleGroesseEin(tester, groesse);
    final progressStore = DriftProgressStore.datei(dbDatei);
    final controller = await ProgressController.ladenAusStore(progressStore);
    final weltStore = DriftStickerWeltStore.mitDatenbankLieferant(
      progressStore.oeffneDatenbank,
    );
    addTearDown(() async {
      controller.dispose();
      await progressStore.schliessen();
    });

    await tester.pumpWidget(
      LernolinoApp(
        key: UniqueKey(),
        soundBackend: RecordingSoundBackend(),
        presetStore: InMemoryAudioPresetStore(),
        progressController: controller,
        stickerWeltStore: weltStore,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return (
      progressStore: progressStore,
      weltStore: weltStore,
      controller: controller,
    );
  }

  // ---- Unit: WeltZustand-Schreibkette & Reihenfolge -----------------------

  group(
    'Unit – WeltZustand geordnete Persistenz beim schnellen Umschalten',
    () {
      test(
        'schnelles Hin- und Herschalten schreibt streng in Aufrufreihenfolge',
        () async {
          final ersterCompleter = Completer<void>();
          final geschriebeneReihenfolge = <StickerWelt>[];
          final store = _VerzoegerterWeltStore(
            onWrite: (welt, aufrufNummer) async {
              if (aufrufNummer == 1) {
                await ersterCompleter.future;
              }
              geschriebeneReihenfolge.add(welt);
            },
          );
          final zustand = WeltZustand(store: store);
          addTearDown(zustand.dispose);

          // Zwei schnelle Wechsel hintereinander: der zweite darf den ersten
          // niemals überholen.
          final f1 = zustand.waehle(StickerWelt.fahrzeuge);
          final f2 = zustand.waehle(StickerWelt.prinzessinnen);
          final f3 = zustand.waehle(StickerWelt.fahrzeuge);

          expect(zustand.wert, StickerWelt.fahrzeuge);
          ersterCompleter.complete();
          await Future.wait(<Future<void>>[f1, f2, f3]);
          await zustand.ausstehendeSpeicherungen;

          expect(geschriebeneReihenfolge, <StickerWelt>[
            StickerWelt.fahrzeuge,
            StickerWelt.prinzessinnen,
            StickerWelt.fahrzeuge,
          ]);
          expect(await store.read(), StickerWelt.fahrzeuge);
        },
      );

      test(
        'laufendes lade() überschreibt kein zwischenzeitliches waehle()',
        () async {
          final leseCompleter = Completer<StickerWelt?>();
          final store = _VerzoegerterWeltStore(
            onRead: () => leseCompleter.future,
          );
          final zustand = WeltZustand(store: store);
          addTearDown(zustand.dispose);

          final ladeFuture = zustand.lade();
          await zustand.waehle(StickerWelt.fahrzeuge);
          leseCompleter.complete(StickerWelt.prinzessinnen);
          await ladeFuture;

          expect(zustand.wert, StickerWelt.fahrzeuge);
          expect(zustand.geladen, isTrue);
        },
      );
    },
  );

  // ---- Kriterium 16: Umschalten im Eltern-Bereich & Neustart --------------

  group('Kriterium 16 – Sticker-Welt im Eltern-Bereich umschalten', () {
    testWidgets(
      'Erststart → Prinzessinnen → im Eltern-Bereich auf Fahrzeuge wechseln → '
      'Bestätigungszeile, Vorschau Prinzessin/Polizei, Stickerbuch zeigt '
      'Fahrzeuge → Neustart aus SQLite ohne erneute Auswahl',
      (tester) async {
        final warnungVorher =
            driftRuntimeOptions.dontWarnAboutMultipleDatabases;
        driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
        addTearDown(
          () => driftRuntimeOptions.dontWarnAboutMultipleDatabases =
              warnungVorher,
        );

        final ordner = Directory.systemTemp.createTempSync('wizzydo-ap4-k16-');
        addTearDown(() => ordner.deleteSync(recursive: true));
        final dbDatei = File('${ordner.path}/${DriftProgressStore.dateiName}');

        // 1. Erster Start: Weltwahl erscheint, Kind wählt Prinzessinnen.
        final start1 = await starteAppMitSqlite(tester, dbDatei: dbDatei);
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
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(await start1.weltStore.read(), StickerWelt.prinzessinnen);

        // Kurzer Tipp auf den Lautsprecher öffnet den Eltern-Bereich NICHT
        // (Kindersperre intakt).
        await tester.tap(find.byKey(tonKnopf).hitTestable());
        await tester.pump(const Duration(milliseconds: 300));
        expect(sheet(), findsNothing);
        await tester.tap(find.byKey(tonKnopf).hitTestable());
        await tester.pump(const Duration(milliseconds: 300));

        // 2. Eltern-Bereich per langem Druck auf den Lautsprecher öffnen.
        await oeffneElternbereich(tester);

        // Vorschaubilder: Prinzessin & Polizeifahrzeug (Entwurf Abschnitt 4).
        final kartenBilder = tester
            .widgetList<Image>(
              find.descendant(
                of: inSheet(find.byType(ElternWeltKarte)),
                matching: find.byType(Image),
              ),
            )
            .map(assetVonImage)
            .toList();
        expect(kartenBilder, <String>[
          BilderbuchAssets.stickerPrinzessin,
          BilderbuchAssets.stickerPolizei,
        ]);

        // Bestätigungszeile sichtbar (vor Wechsel noch nicht aktiv bestätigt).
        expect(
          inSheet(find.text(ElternTexte.stickerBleibenErhalten)),
          findsOneWidget,
        );
        expect(
          tester
              .widget<Semantics>(
                inSheet(find.byKey(ElternKeys.weltBestaetigung)),
              )
              .properties
              .liveRegion,
          isFalse,
        );

        // 3. Auf „Fahrzeuge“ tippen → sofort gespeichert, Bestätigung aktiv.
        await tester.tap(
          inSheet(find.byKey(ElternKeys.weltTouch(StickerWelt.fahrzeuge)))
              .hitTestable(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(await start1.weltStore.read(), StickerWelt.fahrzeuge);
        expect(
          tester
              .widget<Semantics>(
                inSheet(find.byKey(ElternKeys.weltBestaetigung)),
              )
              .properties
              .liveRegion,
          isTrue,
          reason: 'Nach dem Antippen bestätigt die Zeile den Erhalt aktiv.',
        );
        expect(
          inSheet(find.byIcon(Icons.check_circle_rounded)),
          findsOneWidget,
        );

        // 4. Schließen → Stickerbuch öffnen: zeigt Fahrzeug-Welt.
        await schliesseElternbereich(tester);
        expect(find.byType(WeltwahlScreen), findsNothing);
        await oeffneStickerbuch(tester);
        pruefeStickerbuchStand(
          tester,
          welt: StickerWelt.fahrzeuge,
          erwarteteSlots: const <int>{},
        );

        // 5. Echter Neustart mit frischen Store-Instanzen auf derselben DB.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await start1.progressStore.schliessen();

        await starteAppMitSqlite(tester, dbDatei: dbDatei);
        expect(
          find.byType(WeltwahlScreen),
          findsNothing,
          reason: 'Beim nächsten Start darf keine erneute Auswahl erscheinen.',
        );
        expect(find.byKey(homePuzzle).hitTestable(), findsOneWidget);

        // Eltern-Bereich zeigt nach Neustart weiter Fahrzeuge gewählt.
        await oeffneElternbereich(tester);
        final inhalt = tester.widget<ElternBereichInhalt>(
          find.byType(ElternBereichInhalt),
        );
        expect(inhalt.stickerWelt, StickerWelt.fahrzeuge);
        await schliesseElternbereich(tester);

        // Stickerbuch zeigt nach Neustart weiter die Fahrzeug-Welt.
        await oeffneStickerbuch(tester);
        pruefeStickerbuchStand(
          tester,
          welt: StickerWelt.fahrzeuge,
          erwarteteSlots: const <int>{},
        );
      },
    );

    testWidgets(
      'Umschalten aus einem Mathe-Spiel (Schatzsuche) aktualisiert das '
      'Stickerbuch; „Nochmal von vorn“ behält die gewählte Welt',
      (tester) async {
        final store = InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge);
        final fortschritt = ProgressController(
          initialState: const ProgressState(solvedPuzzles: 6),
        );
        addTearDown(fortschritt.dispose);
        stelleGroesseEin(tester, const Size(800, 1280));

        await tester.pumpWidget(
          LernolinoApp(
            soundBackend: RecordingSoundBackend(),
            presetStore: InMemoryAudioPresetStore(),
            progressController: fortschritt,
            stickerWeltStore: store,
            schatzSeed: 7,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        // Schatzsuche öffnen und dort den Eltern-Bereich aufrufen.
        await tester.tap(find.byKey(homeSchatzsuche).hitTestable());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(SchatzsucheScreen), findsOneWidget);

        await oeffneElternbereich(tester);
        await tester.tap(
          inSheet(find.byKey(ElternKeys.weltTouch(StickerWelt.prinzessinnen)))
              .hitTestable(),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(await store.read(), StickerWelt.prinzessinnen);

        await schliesseElternbereich(tester);
        await tester.tap(
          find.byKey(const ValueKey<String>('touch-zurueck')).hitTestable(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Stickerbuch zeigt nun die Prinzessinnen-Welt mit den 2 Puzzle-Slots.
        await oeffneStickerbuch(tester);
        pruefeStickerbuchStand(
          tester,
          welt: StickerWelt.prinzessinnen,
          erwarteteSlots: const <int>{0, 1},
        );

        // „Nochmal von vorn“ leert die Sticker, behält aber die gewählte Welt.
        fortschritt.resetAll();
        await tester.pump(const Duration(milliseconds: 200));
        expect(await store.read(), StickerWelt.prinzessinnen);
        expect(find.byType(WeltwahlScreen), findsNothing);
        pruefeStickerbuchStand(
          tester,
          welt: StickerWelt.prinzessinnen,
          erwarteteSlots: const <int>{},
        );
      },
    );
  });

  // ---- Kriterium 17: Fortschrittserhalt (7/15 hin & zurück + Weiterzählen) -

  group('Kriterium 17 – Fortschrittserhalt beim Weltwechsel', () {
    testWidgets(
      '7 von 15 gesammelten Stickern bleiben nach Wechsel Prinzessinnen → '
      'Fahrzeuge → Prinzessinnen und nach SQLite-Neustart exakt erhalten',
      (tester) async {
        final warnungVorher =
            driftRuntimeOptions.dontWarnAboutMultipleDatabases;
        driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
        addTearDown(
          () => driftRuntimeOptions.dontWarnAboutMultipleDatabases =
              warnungVorher,
        );

        final ordner = Directory.systemTemp.createTempSync('wizzydo-ap4-k17-');
        addTearDown(() => ordner.deleteSync(recursive: true));
        final dbDatei = File('${ordner.path}/${DriftProgressStore.dateiName}');

        // 7 von 15 Slots quer über alle vier Spiele freigeschaltet:
        // Puzzle 0, 1, 2 (9 Puzzles), Schatz 5, 6 (2), Markt 9 (1), Duell 13 (1).
        const siebenSlots = <int>{0, 1, 2, 5, 6, 9, 13};
        const ausgangsStand = ProgressState(
          solvedPuzzles: 9,
          xp: 42,
          schatzSticker: 2,
          marktSticker: 1,
          muenzen: 55,
          duellLiga: 1,
          duellUrkunden: 1,
        );
        expect(ausgangsStand.freigeschalteteSlots, siebenSlots);

        final pStoreInit = DriftProgressStore.datei(dbDatei);
        final wStoreInit = DriftStickerWeltStore.mitDatenbankLieferant(
          pStoreInit.oeffneDatenbank,
        );
        await pStoreInit.speichern(ausgangsStand);
        await wStoreInit.write(StickerWelt.prinzessinnen);
        await pStoreInit.schliessen();

        final lauf1 = await starteAppMitSqlite(tester, dbDatei: dbDatei);
        expect(find.byType(WeltwahlScreen), findsNothing);
        expect(lauf1.controller.freigeschalteteSlots, siebenSlots);

        // 1. Ausgangsstand im Prinzessinnen-Stickerbuch: 7 von 15 frei.
        await oeffneStickerbuch(tester);
        pruefeStickerbuchStand(
          tester,
          welt: StickerWelt.prinzessinnen,
          erwarteteSlots: siebenSlots,
        );

        // 2. Direkt aus dem offenen Stickerbuch im Eltern-Bereich auf Fahrzeuge wechseln.
        await oeffneElternbereich(tester);
        await tester.tap(
          inSheet(find.byKey(ElternKeys.weltTouch(StickerWelt.fahrzeuge)))
              .hitTestable(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        await schliesseElternbereich(tester);

        // Exakt dieselben 7 von 15 Slots sind jetzt als Fahrzeug-Motive frei!
        expect(lauf1.controller.freigeschalteteSlots, siebenSlots);
        pruefeStickerbuchStand(
          tester,
          welt: StickerWelt.fahrzeuge,
          erwarteteSlots: siebenSlots,
        );

        // 3. Ein weiterer Sticker in der neuen Welt zählt nahtlos weiter (8/15).
        lauf1.controller.onSchatzRundeAbgeschlossen(xp: 5);
        await lauf1.controller.ausstehendeSpeicherungen;
        await tester.pump(const Duration(milliseconds: 200));
        const achtSlots = <int>{0, 1, 2, 5, 6, 7, 9, 13};
        expect(lauf1.controller.freigeschalteteSlots, achtSlots);
        pruefeStickerbuchStand(
          tester,
          welt: StickerWelt.fahrzeuge,
          erwarteteSlots: achtSlots,
        );

        // 4. Wechsel zurück auf Prinzessinnen: alle 8 Slots bleiben exakt erhalten.
        await oeffneElternbereich(tester);
        await tester.tap(
          inSheet(find.byKey(ElternKeys.weltTouch(StickerWelt.prinzessinnen)))
              .hitTestable(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        await schliesseElternbereich(tester);

        pruefeStickerbuchStand(
          tester,
          welt: StickerWelt.prinzessinnen,
          erwarteteSlots: achtSlots,
        );

        // 5. Echter Neustart aus SQLite: Welt = Prinzessinnen, exakt 8/15 Slots,
        //    XP/Münzen/Liga ebenfalls verlustfrei erhalten.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await lauf1.progressStore.schliessen();

        final lauf2 = await starteAppMitSqlite(tester, dbDatei: dbDatei);
        expect(find.byType(WeltwahlScreen), findsNothing);
        expect(lauf2.controller.freigeschalteteSlots, achtSlots);
        expect(lauf2.controller.xp, 47);
        expect(lauf2.controller.muenzen, 55);
        await oeffneStickerbuch(tester);
        pruefeStickerbuchStand(
          tester,
          welt: StickerWelt.prinzessinnen,
          erwarteteSlots: achtSlots,
        );
      },
    );

    testWidgets(
      'Bei vollem Buch (15/15) zeigt der Feier-Knopf nach dem Weltwechsel die '
      'Feier der jeweils neuen Welt',
      (tester) async {
        final store = InMemoryStickerWeltStore(
          initial: StickerWelt.prinzessinnen,
        );
        final controller = ProgressController(
          initialState: ProgressState.mitFreigeschaltetenSlots(
            List<int>.generate(15, (i) => i),
          ),
        );
        addTearDown(controller.dispose);
        stelleGroesseEin(tester, const Size(800, 1280));

        await tester.pumpWidget(
          LernolinoApp(
            soundBackend: RecordingSoundBackend(),
            presetStore: InMemoryAudioPresetStore(),
            progressController: controller,
            stickerWeltStore: store,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await oeffneStickerbuch(tester);

        // Wechsel auf Fahrzeuge → Feier-Knopf öffnet `feier_fahrzeuge`.
        await oeffneElternbereich(tester);
        await tester.tap(
          inSheet(find.byKey(ElternKeys.weltTouch(StickerWelt.fahrzeuge)))
              .hitTestable(),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await schliesseElternbereich(tester);

        await tester.tap(find.byKey(StickerbuchKeys.feierKnopf).hitTestable());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.byKey(const ValueKey<String>('feier_fahrzeuge')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('feier_prinzessinnen')),
          findsNothing,
        );

        // Feier schließen, zurück auf Prinzessinnen → `feier_prinzessinnen`.
        await tester.tap(
          find
              .byKey(const ValueKey<String>('touch-stickerbuch-ansehen'))
              .hitTestable(),
        );
        await tester.pump(const Duration(milliseconds: 300));

        await oeffneElternbereich(tester);
        await tester.tap(
          inSheet(find.byKey(ElternKeys.weltTouch(StickerWelt.prinzessinnen)))
              .hitTestable(),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await schliesseElternbereich(tester);

        await tester.tap(find.byKey(StickerbuchKeys.feierKnopf).hitTestable());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.byKey(const ValueKey<String>('feier_prinzessinnen')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('feier_fahrzeuge')),
          findsNothing,
        );
      },
    );
  });

  // ---- Kriterium 18: Design-Regeln (4 Formate), Offline & Datenschutz -----

  group('Kriterium 18 – Design-Regeln, Offline und Datenschutz', () {
    for (final (name, groesse) in alleGeraete) {
      testWidgets('Eltern-Bereich erfüllt alle Design-Regeln bei $name dp '
          '(Touch-Ziele ≥ 72 dp, keine Überlappungen, Fließtext ≥ 16 sp, '
          'cacheWidth ≤ 512, kein Überlauf)', (tester) async {
        stelleGroesseEin(tester, groesse);
        final store = InMemoryStickerWeltStore(
          initial: StickerWelt.prinzessinnen,
        );
        await tester.pumpWidget(
          LernolinoApp(
            soundBackend: RecordingSoundBackend(),
            presetStore: InMemoryAudioPresetStore(),
            stickerWeltStore: store,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await oeffneElternbereich(tester);

        expect(
          tester.takeException(),
          isNull,
          reason: 'Kein Render-Überlauf bei $name dp.',
        );
        expect(
          inSheet(find.byType(CustomPaint)),
          findsNothing,
          reason: 'Keine gemalten Grafiken im Eltern-Bereich.',
        );

        // Im Hochformat bleibt die Kopfleiste des Home (Stufe, Sterne,
        // Münzen, Lautsprecher) komplett über dem Sheet frei. Seit Issue #8
        // AP2 trägt das Sheet bei „Grundschule“ die 72-dp-Zeile „Stufe“ mit
        // vier Knöpfen unter den Karten des Rechen-Starts (Entwurf, Risiko
        // „Sheet-Höhe“): Es reicht dafür weiter nach oben und verdeckt bei
        // 600×960 und 800×1280 den unteren Teil von Wizzys Begrüßung – die
        // frühere Regel „Sprechblase frei“ (Issue #38 AP4) ist damit überholt.
        final sheetRect = tester.getRect(find.byKey(ElternKeys.sheet));
        if (groesse.height > groesse.width) {
          final kopfRect = tester.getRect(find.byType(Kopfleiste));
          expect(
            sheetRect.top,
            greaterThanOrEqualTo(kopfRect.bottom),
            reason: 'Sheet bei $name dp überdeckt die Kopfleiste nicht.',
          );
        }

        // Alle interaktiven Touch-Ziele ≥ 72×72 dp und innerhalb des Bildschirms.
        final ziele = <String, Finder>{
          'Standard': inSheet(
            find.byKey(ElternKeys.presetTouch(AudioPreset.standard)),
          ),
          'Kindergarten': inSheet(
            find.byKey(ElternKeys.presetTouch(AudioPreset.kindergarten)),
          ),
          'Musik': inSheet(find.byKey(ElternKeys.reglerTouch('musik'))),
          'Effekte': inSheet(find.byKey(ElternKeys.reglerTouch('effekte'))),
          'Prinzessinnen': inSheet(
            find.byKey(ElternKeys.weltTouch(StickerWelt.prinzessinnen)),
          ),
          'Fahrzeuge': inSheet(
            find.byKey(ElternKeys.weltTouch(StickerWelt.fahrzeuge)),
          ),
          'Vorschule': inSheet(
            find.byKey(ElternKeys.rechenStartTouch(RechenStart.vorschule)),
          ),
          'Grundschule': inSheet(
            find.byKey(ElternKeys.rechenStartTouch(RechenStart.grundschule)),
          ),
          // Stufen-Knöpfe „Stufe 1“ bis „Stufe 4“ (Issue #8 AP2, bei
          // „Grundschule“ unter den Karten): ganze Zeile ist Touch-Ziel.
          for (var stufe = 1; stufe <= Lernstand.maxKlasse; stufe++)
            'Stufe $stufe': inSheet(find.byKey(ElternStufeKeys.touch(stufe))),
        };
        final rechtecke = <String, Rect>{};
        for (final eintrag in ziele.entries) {
          expect(eintrag.value, findsOneWidget, reason: eintrag.key);
          final r = tester.getRect(eintrag.value);
          expect(
            r.width,
            greaterThanOrEqualTo(72),
            reason: '${eintrag.key} bei $name dp zu schmal: ${r.size}',
          );
          expect(
            r.height,
            greaterThanOrEqualTo(72),
            reason: '${eintrag.key} bei $name dp zu niedrig: ${r.size}',
          );
          expect(r.left, greaterThanOrEqualTo(sheetRect.left - 0.5));
          expect(r.right, lessThanOrEqualTo(sheetRect.right + 0.5));
          rechtecke[eintrag.key] = r;
        }

        // Auch jede einzelne InkWell/GestureDetector-Fläche ≥ 72 dp.
        for (final typ in <Type>[InkWell, GestureDetector]) {
          for (final element in inSheet(find.byType(typ)).evaluate()) {
            final render = element.renderObject;
            if (render is! RenderBox || !render.hasSize) continue;
            expect(
              render.size.width,
              greaterThanOrEqualTo(72),
              reason: '$typ bei $name dp zu schmal: ${render.size}',
            );
            expect(
              render.size.height,
              greaterThanOrEqualTo(72),
              reason: '$typ bei $name dp zu niedrig: ${render.size}',
            );
          }
        }

        // Bestätigungszeile: Fließtext ≥ 16 sp, innerhalb des Sheets, keine
        // Überlappung mit den Welt- oder Rechen-Start-Karten.
        final hinweisFinder = inSheet(
          find.text(ElternTexte.stickerBleibenErhalten),
        );
        expect(hinweisFinder, findsOneWidget);
        final hinweisText = tester.widget<Text>(hinweisFinder);
        expect(
          hinweisText.style!.fontSize,
          greaterThanOrEqualTo(16.0),
          reason: 'Eltern-Fließtext ≥ 16 sp (Entwurf Abschnitt 5).',
        );
        final hinweisRect = tester.getRect(
          inSheet(find.byKey(ElternKeys.weltBestaetigung)),
        );
        expect(
          hinweisRect.top,
          greaterThanOrEqualTo(rechtecke['Prinzessinnen']!.bottom),
        );
        expect(
          hinweisRect.bottom,
          lessThanOrEqualTo(rechtecke['Vorschule']!.top),
        );
        rechtecke['Bestätigungszeile'] = hinweisRect;

        // Paarweise Überlappungsfreiheit aller Bausteine.
        final namen = rechtecke.keys.toList();
        for (var i = 0; i < namen.length; i++) {
          for (var j = i + 1; j < namen.length; j++) {
            expect(
              rechtecke[namen[i]]!.overlaps(rechtecke[namen[j]]!),
              isFalse,
              reason: '${namen[i]} überlappt ${namen[j]} bei $name dp.',
            );
          }
        }

        // Vorschaubilder der Welt-Karten mit cacheWidth ≤ 512 dekodiert.
        for (final bild in tester.widgetList<Image>(
          find.descendant(
            of: inSheet(find.byType(ElternWeltKarte)),
            matching: find.byType(Image),
          ),
        )) {
          final cacheWidth = cacheBreiteVonImage(bild);
          expect(cacheWidth, isNotNull);
          expect(cacheWidth, lessThanOrEqualTo(512));
        }

        // Umschaltung auch in diesem Format direkt ausführbar, ohne Überlauf.
        await tester.ensureVisible(ziele['Fahrzeuge']!);
        await tester.tap(ziele['Fahrzeuge']!.hitTestable());
        await tester.pump(const Duration(milliseconds: 200));
        expect(await store.read(), StickerWelt.fahrzeuge);
        expect(tester.takeException(), isNull);
      });
    }

    test(
      'Konvention: eltern_sheet.dart enthält keine eigenen Hex-Farbwerte',
      () {
        final code = File('lib/ui/screens/parents/eltern_sheet.dart')
            .readAsStringSync();
        expect(
          RegExp(r'Color\s*\(\s*0x[0-9A-Fa-f]+').hasMatch(code),
          isFalse,
          reason: 'Farben gehören ausschließlich in lib/app_theme.dart.',
        );
      },
    );

    testWidgets(
      'Datenschutz beim Weltwechsel im Eltern-Bereich: SQLite-Schreibfehler '
      'leakt weder Geschlecht noch Welt im serialisierten Sentry-Bericht',
      (tester) async {
        final db = FortschrittDb.inMemory();
        addTearDown(db.close);
        await db.customStatement('SELECT 1');
        // Schreibzugriff auf welt_wahl mit Trigger abweisen (wie readonly DB).
        await db.customStatement(
          "CREATE TRIGGER block_welt_write BEFORE INSERT ON welt_wahl "
          "BEGIN SELECT RAISE(ABORT, 'readonly welt_wahl'); END;",
        );

        final gesendet = <String>[];
        final optionen = SentryFlutterOptions()
          ..dsn = 'https://public@sentry.invalid/1';
        konfiguriereSentryOptionen(optionen, umgebung: 'produktion');
        optionen.transport = _AufzeichnenderTransport(optionen, gesendet);
        final client = SentryClient(optionen);
        addTearDown(client.close);

        final weltStore = DriftStickerWeltStore.mitDatenbank(
          db,
          fehlerMelder: (fehler, stack) {
            unawaited(client.captureException(fehler, stackTrace: stack));
          },
        );
        // Bereits vorhandene Wahl simulieren, damit Weltwahl nicht erscheint.
        final zustand = WeltZustand(store: weltStore);
        addTearDown(zustand.dispose);

        stelleGroesseEin(tester, const Size(800, 1280));
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.bilderbuch,
            home: Scaffold(body: ElternBereichSheet(stickerWelt: zustand)),
          ),
        );
        await tester.pump();

        // Im Eltern-Bereich auf Fahrzeuge tippen → DB-Trigger wirft Fehler.
        await tester.tap(
          find.byKey(ElternKeys.weltTouch(StickerWelt.fahrzeuge)).hitTestable(),
        );
        await tester.pump();
        await zustand.ausstehendeSpeicherungen;
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          gesendet,
          isNotEmpty,
          reason: 'Abgefangener Schreibfehler gemeldet',
        );
        final payload = gesendet.join('\n').toLowerCase();
        for (final verboten in const <String>[
          'prinzessin',
          'fahrzeug',
          'maedchen',
          'mädchen',
          'junge',
          'geschlecht',
          'gender',
          'female',
          'girl',
          'boy',
          'sticker_welt',
        ]) {
          expect(
            payload,
            isNot(contains(verboten)),
            reason: 'Fehlerbericht darf „$verboten“ nicht enthalten.',
          );
        }
      },
    );
  });
}

class _VerzoegerterWeltStore implements StickerWeltStore {
  _VerzoegerterWeltStore({this.onRead, this.onWrite});

  final Future<StickerWelt?> Function()? onRead;
  final Future<void> Function(StickerWelt welt, int aufrufNummer)? onWrite;

  StickerWelt? _wert;
  int _schreibAufrufe = 0;

  @override
  StickerWelt? get sofort => _wert;

  @override
  Future<StickerWelt?> read() async {
    if (onRead != null) {
      return _wert = await onRead!();
    }
    return _wert;
  }

  @override
  Future<void> write(StickerWelt welt) async {
    final nr = ++_schreibAufrufe;
    if (onWrite != null) {
      await onWrite!(welt, nr);
    }
    _wert = welt;
  }
}

class _AufzeichnenderTransport implements Transport {
  _AufzeichnenderTransport(this.optionen, this.nutzlasten);

  final SentryOptions optionen;
  final List<String> nutzlasten;

  @override
  Future<SentryId?> send(SentryEnvelope envelope) async {
    final teile = <int>[];
    await for (final chunk in envelope.envelopeStream(optionen)) {
      teile.addAll(chunk);
    }
    nutzlasten.add(utf8.decode(teile, allowMalformed: true));
    return envelope.header.eventId ?? SentryId.newId();
  }
}
