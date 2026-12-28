import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/data/welt_wahl.dart';
import 'package:lernolino/feier/buch_voll_feier.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/games/schatzsuche/screen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/stickerbuch/stickerbuch_design.dart';
import 'package:lernolino/stickerbuch/stickerbuch_screen.dart';
import 'package:lernolino/ui/round_end/round_end_view_data.dart';
import 'package:lernolino/ui/screens/puzzle/puzzle_fortschritts_karte.dart';
import 'package:lernolino/ui/screens/puzzle_done/puzzle_belohnung.dart';
import 'package:lernolino/ui/sticker/spiel_sticker_bild.dart';
import 'package:lernolino/ui/sticker/sticker_katalog.dart' as ui_katalog;
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/vorlesen/vorleser.dart';
import 'package:lernolino/welten/sticker_katalog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;

/// Tests für Issue #38, AP2 – Prinzessinnen-Welt mit Stickerbuch und
/// Buch-voll-Feier:
/// - Kriterium 6: Alle 15 Prinzessinnen-Motive im Stickerbuch (als geladene
///   Bilder) und bei der Sticker-Vergabe nach einem Spiel.
/// - Kriterium 7: Die 10 neuen Prinzessinnen-Sticker und das Ersatz-Einhorn
///   liegen 1:1 unter `assets/ui/` (PNG-Signatur + Byte-Gleichheit).
/// - Kriterium 8: Prinzessinnen-Design unterscheidet sich in Hintergrund,
///   Rahmen, Deko und Feier klar vom bisherigen Einheitsdesign.
/// - Kriterium 9: Bei 15/15 gesammelten Stickern erscheint die eigene
///   Prinzessinnen-Feier (`Key('feier_prinzessinnen')`).
/// - Review-Hinweis aus AP1: SQLite-Schema-Version 3 (`sticker_slots` 0..14)
///   inkl. verlustfreier Migration bestehender v1-/v2-Spielstände.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String? assetVon(Image image) {
    final provider = image.image;
    if (provider is ResizeImage) {
      final inner = provider.imageProvider;
      return inner is AssetImage ? inner.assetName : null;
    }
    return provider is AssetImage ? provider.assetName : null;
  }

  int? cacheBreiteVon(Image image) {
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

  // ---- Kriterium 7: 10 neue Prinzessinnen-Sticker + Ersatz-Einhorn 1:1 ----

  group('Kriterium 7 – Prinzessinnen-Assets unter assets/ui/', () {
    const pngMagic = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

    // Feste (Länge, CRC32)-Prüfsummen der 1:1 aus design/sticker-welten/
    // übernommenen PNGs (der Vorlagenordner ist seit AP3 entfernt, Kriterium 12).
    const elfPruefsummen = <String, (int, int)>{
      'assets/ui/sticker_prinzessin.png': (69029, 0x050fc7c6),
      'assets/ui/sticker_kutsche.png': (80435, 0xf3e8dac2),
      'assets/ui/sticker_schuh.png': (71930, 0xb8125933),
      'assets/ui/sticker_spiegel.png': (63419, 0xafd90bcd),
      'assets/ui/sticker_fee.png': (91414, 0x8babdb33),
      'assets/ui/sticker_frosch.png': (98202, 0x451dfd67),
      'assets/ui/sticker_diadem.png': (100151, 0xf5ca1f71),
      'assets/ui/sticker_schmuckkasten.png': (71844, 0xf1473620),
      'assets/ui/sticker_schwan.png': (73478, 0xff23b62d),
      'assets/ui/sticker_teeparty.png': (66525, 0xeac21928),
      'assets/ui/sticker_einhorn.png': (94048, 0xc54488be),
    };

    int crc32(List<int> bytes) {
      var crc = 0xFFFFFFFF;
      for (final b in bytes) {
        crc ^= b;
        for (var i = 0; i < 8; i++) {
          crc = (crc & 1) != 0 ? (crc >>> 1) ^ 0xEDB88320 : crc >>> 1;
        }
      }
      return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
    }

    test('alle 10 neuen Prinzessinnen-Sticker und Ersatz-Einhorn sind '
        'unveränderte PNGs (feste Prüfsumme) und über rootBundle ladbar', () async {
      for (final eintrag in elfPruefsummen.entries) {
        final ziel = eintrag.key;
        final (erwarteteLaenge, erwarteterCrc) = eintrag.value;
        final zielDatei = File(ziel);
        expect(zielDatei.existsSync(), isTrue, reason: '$ziel fehlt');
        final bytes = zielDatei.readAsBytesSync();
        expect(bytes.length, erwarteteLaenge, reason: '$ziel Dateigröße');
        expect(
          bytes.sublist(0, pngMagic.length),
          pngMagic,
          reason: '$ziel ist kein gültiges PNG',
        );
        expect(
          crc32(bytes),
          erwarteterCrc,
          reason: '$ziel muss bytegleich zur Vorlage bleiben',
        );
        final bundle = await rootBundle.load(ziel);
        expect(bundle.lengthInBytes, bytes.length);
      }

      // Alle 15 Prinzessinnen-Motive aus dem Katalog sind ladbar.
      for (final motiv in StickerKatalog.prinzessinnenMotive) {
        final bundle = await rootBundle.load(motiv.assetPfad);
        expect(bundle.lengthInBytes, greaterThan(0), reason: motiv.assetPfad);
      }
    });
  });

  // ---- Kriterium 8: Eigenes Prinzessinnen-Stickerbuch-Design --------------

  group('Kriterium 8 – StickerBuchDesign Prinzessinnen vs. Einheitsdesign', () {
    test('Prinzessinnen-Design unterscheidet sich in Hintergrund, Rahmen, '
        'Deko und Feier klar vom bisherigen Einheitsdesign', () {
      final p = designsFuer(StickerWelt.prinzessinnen);
      const alt = StickerBuchDesign.einheitsDesign;

      expect(p, equals(StickerBuchDesign.prinzessinnen));
      expect(p, isNot(equals(alt)));

      // Entwurf Abschnitt 5: Verlauf #FFE0EE → #E5C9F5.
      expect(p.hintergrundVerlauf.colors, const <Color>[
        Color(0xFFFFE0EE),
        Color(0xFFE5C9F5),
      ]);
      expect(p.hintergrundVerlauf, isNot(equals(alt.hintergrundVerlauf)));

      // Entwurf Abschnitt 5: Goldrahmen #E0A83A als Doppellinie.
      expect(p.rahmenFarbe, const Color(0xFFE0A83A));
      expect(p.rahmenFarbe, isNot(equals(alt.rahmenFarbe)));
      expect(p.rahmenStil, StickerBuchRahmenStil.goldDoppellinie);
      expect(p.rahmenStil, isNot(equals(alt.rahmenStil)));

      // Entwurf Abschnitt 5: Deko aus Krone, Herz, Zauberstab (15–20 %).
      expect(p.dekoAssets, const <String>[
        BilderbuchAssets.stickerKrone,
        BilderbuchAssets.stickerHerz,
        BilderbuchAssets.stickerZauberstab,
      ]);
      expect(p.dekoDeckkraft, inInclusiveRange(0.15, 0.20));
      expect(alt.dekoAssets, isEmpty);

      // Eigene Prinzessinnen-Feier.
      expect(p.feierKey, const ValueKey<String>('feier_prinzessinnen'));
      expect(p.feierStil, StickerBuchFeierStil.prinzessinnen);
      expect(p.feierHintergrund, isNot(equals(alt.feierHintergrund)));
    });
  });

  // ---- Review-Hinweis: SQLite Schema v3 (sticker_slots 0..14) & Migration -

  group('SQLite Schema v3 – weltunabhängige sticker_slots & Migration', () {
    late Directory tempOrdner;

    setUp(() {
      tempOrdner = Directory.systemTemp.createTempSync('wizzydo_ap2_slots_');
    });

    tearDown(() {
      if (tempOrdner.existsSync()) {
        tempOrdner.deleteSync(recursive: true);
      }
    });

    File dbDatei() => File('${tempOrdner.path}/${DriftProgressStore.dateiName}');

    test('migriereMotivSchluesselZuSlot bildet Alt-Schlüssel deterministisch '
        'auf 0..14 ab', () {
      expect(StickerKatalog.migriereMotivSchluesselZuSlot('motive_01'), 0);
      expect(StickerKatalog.migriereMotivSchluesselZuSlot('motive_15'), 14);
      expect(StickerKatalog.migriereMotivSchluesselZuSlot('sticker_01'), 0);
      expect(StickerKatalog.migriereMotivSchluesselZuSlot('sticker_05'), 4);
      expect(StickerKatalog.migriereMotivSchluesselZuSlot('stern'), 0);
      expect(StickerKatalog.migriereMotivSchluesselZuSlot('blume'), 2);
      expect(StickerKatalog.migriereMotivSchluesselZuSlot('einhorn'), 10);
      expect(StickerKatalog.migriereMotivSchluesselZuSlot('polizei'), 0);
      expect(StickerKatalog.migriereMotivSchluesselZuSlot('unbekannt'), isNull);
    });

    test('explizite 7 von 15 und 15 von 15 Slots überleben Speichern und '
        'Neustart in SQLite v3', () async {
      final datei = dbDatei();
      final sieben = ProgressState.mitFreigeschaltetenSlots(
        const <int>[0, 1, 2, 3, 4, 5, 6],
        xp: 42,
        muenzen: 33,
      );

      final store1 = DriftProgressStore.datei(datei);
      await store1.speichern(sieben);
      await store1.schliessen();

      final store2 = DriftProgressStore.datei(datei);
      addTearDown(store2.schliessen);
      final geladen = await store2.laden();
      expect(geladen, isNotNull);
      expect(geladen!.anzahlFreigeschalteteSlots, 7);
      expect(geladen.freigeschalteteSlots, {0, 1, 2, 3, 4, 5, 6});
      expect(geladen.weltBuchVoll, isFalse);
      expect(geladen.xp, 42);
      expect(geladen.muenzen, 33);

      // Auf 15 von 15 erweitern und erneut prüfen.
      final voll = ProgressState.mitFreigeschaltetenSlots(
        List<int>.generate(15, (i) => i),
      );
      await store2.speichern(voll);
      final geladenVoll = await store2.laden();
      expect(geladenVoll!.anzahlFreigeschalteteSlots, 15);
      expect(geladenVoll.weltBuchVoll, isTrue);
    });

    test('v1-Bestandsdatenbank migriert verlustfrei über v2 auf v3 und füllt '
        'sticker_slots (0..14)', () async {
      final vorher = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      addTearDown(
        () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = vorher,
      );

      final datei = dbDatei();
      // Echte v1-Datenbank ohne `welt_wahl` und ohne `sticker_slots` anlegen.
      final roh = raw_sqlite.sqlite3.open(datei.path);
      roh.execute('''
        CREATE TABLE meta (
          id INTEGER NOT NULL PRIMARY KEY,
          schema_version INTEGER NOT NULL,
          gespeichert_at INTEGER NOT NULL
        );
        CREATE TABLE kinder (
          id INTEGER NOT NULL PRIMARY KEY,
          xp INTEGER NOT NULL,
          muenzen INTEGER NOT NULL
        );
        CREATE TABLE sticker (
          kind_id INTEGER NOT NULL REFERENCES kinder(id) ON DELETE CASCADE,
          bereich TEXT NOT NULL,
          anzahl INTEGER NOT NULL,
          PRIMARY KEY (kind_id, bereich)
        );
        CREATE TABLE ligen (
          kind_id INTEGER NOT NULL PRIMARY KEY REFERENCES kinder(id) ON DELETE CASCADE,
          liga_index INTEGER NOT NULL,
          name TEXT NOT NULL,
          siege INTEGER NOT NULL
        );
        CREATE TABLE urkunden (
          kind_id INTEGER NOT NULL REFERENCES kinder(id) ON DELETE CASCADE,
          typ TEXT NOT NULL,
          PRIMARY KEY (kind_id, typ)
        );
        CREATE TABLE lernstand (
          kind_id INTEGER NOT NULL REFERENCES kinder(id) ON DELETE CASCADE,
          bereich TEXT NOT NULL,
          stufe INTEGER NOT NULL,
          fenster TEXT NOT NULL,
          PRIMARY KEY (kind_id, bereich)
        );
        INSERT INTO meta VALUES (1, 1, 1733000000);
        INSERT INTO kinder VALUES (1, 85, 45);
        INSERT INTO sticker VALUES (1, 'puzzle', 7);
        INSERT INTO sticker VALUES (1, 'schatz', 2);
        INSERT INTO sticker VALUES (1, 'markt', 3);
        INSERT INTO ligen VALUES (1, 2, 'silber', 1);
        INSERT INTO urkunden VALUES (1, 'holz');
        INSERT INTO urkunden VALUES (1, 'bronze');
        INSERT INTO lernstand VALUES (1, 'mathe', 2, '1101');
        PRAGMA user_version = 1;
      ''');
      roh.close();

      final progressStore = DriftProgressStore.datei(datei);
      addTearDown(progressStore.schliessen);
      final geladen = await progressStore.laden();

      expect(geladen, isNotNull);
      expect(geladen!.solvedPuzzles, 7);
      expect(geladen.schatzSticker, 2);
      expect(geladen.marktSticker, 3);
      expect(geladen.duellUrkunden, 2);
      // 2 Puzzle-Sticker (0,1) + 2 Schatz (5,6) + 3 Markt (9,10,11) + 2 Duell (13,14) = 9 Slots.
      expect(geladen.freigeschalteteSlots, {0, 1, 5, 6, 9, 10, 11, 13, 14});

      final db = await progressStore.oeffneDatenbank();
      expect(await db.leseUserVersion(), 3);
      final slotZeilen = await db.select(db.stickerSlotEintraege).get();
      expect(
        slotZeilen.map((z) => z.slotIndex).toSet(),
        {0, 1, 5, 6, 9, 10, 11, 13, 14},
      );
      expect(await WeltWahlDao(db).liesWahl(), isNull);
    });

    test('v2-Datenbank mit Alt-Motivschlüsseln migriert auf v3 und behält '
        'welt_wahl', () async {
      final datei = dbDatei();
      final roh = raw_sqlite.sqlite3.open(datei.path);
      roh.execute('''
        CREATE TABLE meta (
          id INTEGER NOT NULL PRIMARY KEY,
          schema_version INTEGER NOT NULL,
          gespeichert_at INTEGER NOT NULL
        );
        CREATE TABLE kinder (
          id INTEGER NOT NULL PRIMARY KEY,
          xp INTEGER NOT NULL,
          muenzen INTEGER NOT NULL
        );
        CREATE TABLE sticker (
          kind_id INTEGER NOT NULL REFERENCES kinder(id) ON DELETE CASCADE,
          bereich TEXT NOT NULL,
          anzahl INTEGER NOT NULL,
          PRIMARY KEY (kind_id, bereich)
        );
        CREATE TABLE ligen (
          kind_id INTEGER NOT NULL PRIMARY KEY REFERENCES kinder(id) ON DELETE CASCADE,
          liga_index INTEGER NOT NULL,
          name TEXT NOT NULL,
          siege INTEGER NOT NULL
        );
        CREATE TABLE urkunden (
          kind_id INTEGER NOT NULL REFERENCES kinder(id) ON DELETE CASCADE,
          typ TEXT NOT NULL,
          PRIMARY KEY (kind_id, typ)
        );
        CREATE TABLE lernstand (
          kind_id INTEGER NOT NULL REFERENCES kinder(id) ON DELETE CASCADE,
          bereich TEXT NOT NULL,
          stufe INTEGER NOT NULL,
          fenster TEXT NOT NULL,
          PRIMARY KEY (kind_id, bereich)
        );
        CREATE TABLE welt_wahl (
          id INTEGER NOT NULL PRIMARY KEY,
          welt TEXT
        );
        INSERT INTO meta VALUES (1, 2, 1733500000);
        INSERT INTO kinder VALUES (1, 20, 25);
        INSERT INTO sticker VALUES (1, 'motive_04', 1);
        INSERT INTO sticker VALUES (1, 'motive_12', 1);
        INSERT INTO welt_wahl VALUES (1, 'prinzessinnen');
        PRAGMA user_version = 2;
      ''');
      roh.close();

      final progressStore = DriftProgressStore.datei(datei);
      addTearDown(progressStore.schliessen);
      final geladen = await progressStore.laden();
      expect(geladen, isNotNull);
      expect(geladen!.freigeschalteteSlots, {3, 11});

      final db = await progressStore.oeffneDatenbank();
      expect(await db.leseUserVersion(), 3);
      expect(await WeltWahlDao(db).liesWahl(), StickerWelt.prinzessinnen);
    });
  });

  // ---- Kriterium 6: 15 Prinzessinnen-Motive im Stickerbuch & nach Spiel ---

  group('Kriterium 6 – Prinzessinnen-Stickerbuch und Sticker-Vergabe', () {
    const geraete = <(String, Size)>[
      ('600x960', Size(600, 960)),
      ('800x1280', Size(800, 1280)),
      ('960x600', Size(960, 600)),
      ('1280x800', Size(1280, 800)),
    ];

    for (final (name, groesse) in geraete) {
      testWidgets(
        'Stickerbuch zeigt alle 15 Prinzessinnen-Motive in $name ohne Überlauf '
        'mit Touch-Zielen ≥ 72 dp, Deko und Goldrahmen',
        (tester) async {
          stelleGroesseEin(tester, groesse);
          final vollStand = ProgressState.mitFreigeschaltetenSlots(
            List<int>.generate(15, (i) => i),
            xp: 90,
          );

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.bilderbuch,
              home: StickerbuchScreen(
                welt: StickerWelt.prinzessinnen,
                stand: vollStand,
                onZurueck: () {},
                onFeier: () {},
                onTon: () {},
                onReiter: (_) {},
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);

          // Alle 15 Slots im Raster zeigen genau die 15 Prinzessinnen-Assets.
          final raster = find.byKey(StickerbuchKeys.raster);
          expect(raster, findsOneWidget);
          final bilder = tester
              .widgetList<Image>(
                find.descendant(of: raster, matching: find.byType(Image)),
              )
              .toList();
          expect(bilder, hasLength(15));
          expect(
            bilder.map(assetVon).toList(),
            StickerKatalog.prinzessinnenMotive.map((m) => m.assetPfad).toList(),
          );
          for (final img in bilder) {
            expect(img.fit, BoxFit.contain);
            expect(cacheBreiteVon(img), lessThanOrEqualTo(512));
          }

          // Deko-Ebene und 15-Sterne-Fortschritt vorhanden, kein Lesetext auf
          // der Buchseite/Fortschrittsleiste.
          expect(find.byKey(StickerbuchKeys.deko), findsOneWidget);
          expect(find.byKey(StickerbuchKeys.fortschrittSterne), findsOneWidget);
          expect(
            find.descendant(
              of: find.byKey(StickerbuchKeys.seite),
              matching: find.byType(Text),
            ),
            findsNothing,
          );

          // Touch-Ziele ≥ 72 dp.
          for (final key in <Key>[
            touchKey('zurueck'),
            touchKey('ton'),
            StickerbuchKeys.feierKnopf,
            touchKey('nav-spielen'),
            touchKey('nav-buch'),
          ]) {
            final rect = tester.getRect(find.byKey(key));
            expect(rect.width, greaterThanOrEqualTo(BilderbuchMasse.touchMin));
            expect(rect.height, greaterThanOrEqualTo(BilderbuchMasse.touchMin));
          }
        },
      );
    }

    testWidgets('bei 7 von 15 Slots zeigt das Buch 7 Sticker und 8 Schlösser', (
      tester,
    ) async {
      stelleGroesseEin(tester, const Size(800, 1280));
      final teilStand = ProgressState.mitFreigeschaltetenSlots(
        const <int>[0, 1, 2, 3, 4, 5, 6],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.bilderbuch,
          home: StickerbuchScreen(
            welt: StickerWelt.prinzessinnen,
            stand: teilStand,
            onZurueck: () {},
            onTon: () {},
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      final raster = find.byKey(StickerbuchKeys.raster);
      final bilder = tester
          .widgetList<Image>(
            find.descendant(of: raster, matching: find.byType(Image)),
          )
          .toList();
      expect(bilder, hasLength(7));
      expect(
        bilder.map(assetVon).toList(),
        StickerKatalog.prinzessinnenMotive
            .take(7)
            .map((m) => m.assetPfad)
            .toList(),
      );
      expect(
        find.descendant(
          of: raster,
          matching: find.byIcon(Icons.lock_rounded),
        ),
        findsNWidgets(8),
      );
      // Feier-Knopf nur bei vollem Buch (15/15).
      expect(find.byKey(StickerbuchKeys.feierKnopf), findsNothing);
    });

    testWidgets('Sticker-Vergabe nach Puzzle, Schatzsuche, Markt und Duell '
        'deckt alle 15 Prinzessinnen-Motive ab', (tester) async {
      final weltController = StickerWeltController(
        store: InMemoryStickerWeltStore(initial: StickerWelt.prinzessinnen),
      );
      addTearDown(weltController.dispose);
      await weltController.lade();

      final geseheneAssets = <String>{};

      // Puzzle Slots 0..4 (stickerId 1..5) in PuzzleBelohnung & Fortschritts-Karte.
      for (var stickerId = 1; stickerId <= 5; stickerId++) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.bilderbuch,
            home: StickerWeltScope(
              controller: weltController,
              child: BilderbuchSkala(
                faktor: 1,
                child: Column(
                  children: [
                    PuzzleFortschrittsKarte(stickerId: stickerId, teile: 1),
                    Expanded(
                      child: PuzzleBelohnung(
                        stickerId: stickerId,
                        teile: 3,
                        animate: false,
                        onWeiter: () {},
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        final erwartet = StickerKatalog.motivFuerSlot(
          StickerWelt.prinzessinnen,
          stickerId - 1,
        ).assetPfad;
        final belohnungBilder = tester
            .widgetList<Image>(
              find.descendant(
                of: find.byType(PuzzleBelohnung),
                matching: find.byType(Image),
              ),
            )
            .map(assetVon)
            .whereType<String>()
            .toList();
        expect(belohnungBilder, contains(erwartet));
        geseheneAssets.add(erwartet);
      }

      // Schatzsuche (Slots 5..8), Mathe-Markt (Slots 9..12), Duell (Slots 13..14).
      for (final (art, anzahl) in const <(RundenEndeStickerArt, int)>[
        (RundenEndeStickerArt.schatz, 4),
        (RundenEndeStickerArt.markt, 4),
        (RundenEndeStickerArt.urkunde, 2),
      ]) {
        for (var i = 0; i < anzahl; i++) {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.bilderbuch,
              home: StickerWeltScope(
                controller: weltController,
                child: Center(
                  child: SpielStickerBild(art: art, index: i, size: 110),
                ),
              ),
            ),
          );
          await tester.pump();
          final asset = assetVon(tester.widget<Image>(find.byType(Image)));
          final slot = ui_katalog.StickerKatalog.slotFuer(art, i);
          expect(
            asset,
            StickerKatalog.motivFuerSlot(
              StickerWelt.prinzessinnen,
              slot,
            ).assetPfad,
          );
          geseheneAssets.add(asset!);
        }
      }

      // Zusammen ergeben alle Spiele exakt alle 15 Prinzessinnen-Motive!
      expect(
        geseheneAssets,
        StickerKatalog.prinzessinnenMotive.map((m) => m.assetPfad).toSet(),
      );
    });
  });

  // ---- Kriterium 9: Eigene „Buch voll“-Feier der Prinzessinnen-Welt -------

  group('Kriterium 9 – Prinzessinnen-„Buch voll“-Feier', () {
    test('PrinzessinnenFeierMalerei bleibt im Leistungsbudget (≤ 40 Partikel)',
        () {
      expect(PrinzessinnenFeierMalerei.partikelAnzahl, lessThanOrEqualTo(40));
      expect(PrinzessinnenFeierMalerei.partikelAnzahl, greaterThanOrEqualTo(20));
    });

    testWidgets(
      '14 → 15 freigeschaltete Slots in der echten App öffnen automatisch die '
      'Prinzessinnen-Feier (Key feier_prinzessinnen) mit Sprachausgabe',
      (tester) async {
        stelleGroesseEin(tester, const Size(800, 1280));
        final vorleser = _AufzeichnenderVorleser();
        final progressController = ProgressController(
          initialState: ProgressState.mitFreigeschaltetenSlots(
            List<int>.generate(14, (i) => i),
          ),
        );
        addTearDown(progressController.dispose);

        await tester.pumpWidget(
          LernolinoApp(
            progressController: progressController,
            stickerWeltStore: InMemoryStickerWeltStore(
              initial: StickerWelt.prinzessinnen,
            ),
            vorleser: vorleser,
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byKey(CelebrationScreen.prinzessinnenKey), findsNothing);

        // Den 15. Sticker (Slot 14) freischalten → Prinzessinnen-Feier startet!
        progressController.schalteWeltSlotFrei(14);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(
          find.byKey(CelebrationScreen.prinzessinnenKey).hitTestable(),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is PrinzessinnenFeierMalerei,
          ),
          findsOneWidget,
        );
        expect(
          vorleser.gesprochen.any((s) => s.contains('Dein Buch ist voll')),
          isTrue,
        );

        // Alle 15 Prinzessinnen-Sticker sind in der Feier-Reihe sichtbar.
        final reihe = find.byKey(CelebrationScreen.reiheKey);
        final reihenBilder = tester
            .widgetList<Image>(
              find.descendant(of: reihe, matching: find.byType(Image)),
            )
            .map(assetVon)
            .toList();
        expect(
          reihenBilder,
          StickerKatalog.prinzessinnenMotive.map((m) => m.assetPfad).toList(),
        );

        // „Stickerbuch ansehen“ schließt die Feier und öffnet das volle Buch.
        await tester.tap(find.byKey(touchKey(feierKnopfBuch)).hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byKey(CelebrationScreen.prinzessinnenKey), findsNothing);
        expect(find.byKey(StickerbuchKeys.raster), findsOneWidget);

        // Über den Gold-Knopf im vollen Buch lässt sich die Feier erneut öffnen.
        await tester.tap(find.byKey(StickerbuchKeys.feierKnopf).hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          find.byKey(CelebrationScreen.prinzessinnenKey).hitTestable(),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Prinzessinnen-Feier passt im Hoch- und Querformat ohne Überlauf und '
      'schließt mit autoSchliessen nach 6 s automatisch',
      (tester) async {
        for (final groesse in const <Size>[
          Size(600, 960),
          Size(800, 1280),
          Size(960, 600),
          Size(1280, 800),
        ]) {
          stelleGroesseEin(tester, groesse);
          var buchGeoeffnet = false;
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.bilderbuch,
              home: CelebrationScreen(
                key: UniqueKey(),
                welt: StickerWelt.prinzessinnen,
                animate: false,
                autoSchliessen: true,
                onViewBook: () => buchGeoeffnet = true,
                onRestart: () {},
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'Größe $groesse');
          expect(find.byKey(CelebrationScreen.prinzessinnenKey), findsOneWidget);

          for (final id in const <String>[feierKnopfBuch, feierKnopfNochmal]) {
            final rect = tester.getRect(find.byKey(touchKey(id)));
            expect(rect.height, greaterThanOrEqualTo(BilderbuchMasse.touchMin));
            expect(rect.width, greaterThanOrEqualTo(BilderbuchMasse.touchMin));
          }

          await tester.pump(const Duration(seconds: 6));
          expect(buchGeoeffnet, isTrue);
        }
      },
    );

    testWidgets(
      'Wird das Buch im Mathe-Spiel voll, erscheint die Prinzessinnen-Feier '
      'erst nach der Rückkehr zur Shell – nicht ungesehen unter dem Spiel',
      (tester) async {
        stelleGroesseEin(tester, const Size(800, 1280));
        final progressController = ProgressController(
          initialState: ProgressState.mitFreigeschaltetenSlots(
            List<int>.generate(14, (i) => i),
          ),
        );
        addTearDown(progressController.dispose);

        await tester.pumpWidget(
          LernolinoApp(
            progressController: progressController,
            stickerWeltStore: InMemoryStickerWeltStore(
              initial: StickerWelt.prinzessinnen,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        // Die Schatzsuche liegt als Route über der Shell.
        await tester.tap(
          find
              .byKey(const ValueKey<String>('home-schatzsuche'))
              .hitTestable(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(SchatzsucheScreen), findsOneWidget);

        // Der 15. Sticker fällt im Spiel: unter der Route startet keine Feier
        // (sie würde sonst nach ihren 6 s schon wieder zu sein).
        progressController.schalteWeltSlotFrei(14);
        await tester.pump();
        await tester.pump(const Duration(seconds: 7));
        expect(find.byKey(CelebrationScreen.prinzessinnenKey), findsNothing);

        // „Fertig“ → zurück zur Shell: Jetzt kommt die Feier voll sichtbar.
        Navigator.of(tester.element(find.byType(SchatzsucheScreen))).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        // Die Feier startet nach der Rückkehr aus einem Frame-Callback: bis zu
        // 1 s auf ihren Aufbau warten, unabhängig von der Zahl der Frames.
        for (var i = 0;
            i < 10 &&
                find
                    .byKey(CelebrationScreen.prinzessinnenKey)
                    .evaluate()
                    .isEmpty;
            i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          find.byKey(CelebrationScreen.prinzessinnenKey).hitTestable(),
          findsOneWidget,
        );
      },
    );

    test(
      'Runden bei bereits vollem Zähler (Schatz, Markt, Duell) schalten keine '
      'zusätzlichen Welt-Slots frei',
      () {
        const ausgang = ProgressState(
          schatzSticker: ProgressState.schatzStickerCount,
          marktSticker: ProgressState.marktStickerCount,
          duellUrkunden: ProgressState.duellUrkundenCount,
          duellSiege: DuellLiga.siegeBisAufstieg - 1,
          weltStickerSlots: <int>[5, 6, 7, 8, 9, 10, 11, 12],
        );

        final nachSchatz = ausgang.belohneSchatzRunde(xp: 4);
        expect(nachSchatz.freigeschalteteSlots, ausgang.freigeschalteteSlots);
        expect(nachSchatz.xp, ausgang.xp + 4);

        final nachMarkt = ausgang.belohneMarktRunde(xp: 3, muenzen: 5);
        expect(nachMarkt.freigeschalteteSlots, ausgang.freigeschalteteSlots);
        expect(nachMarkt.muenzen, ausgang.muenzen + 5);

        final nachDuell = ausgang.belohneDuellRunde(sieg: true);
        expect(nachDuell.freigeschalteteSlots, ausgang.freigeschalteteSlots);
        expect(nachDuell.xp, ausgang.xp + ProgressState.duellXpFuerSieg);
      },
    );

    testWidgets(
      'Prinzessinnen-Feier im Querformat (1280x800): 5x3-Raster nutzt die '
      'Breite ausgewogen',
      (tester) async {
        stelleGroesseEin(tester, const Size(1280, 800));
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.bilderbuch,
            home: CelebrationScreen(
              welt: StickerWelt.prinzessinnen,
              animate: false,
              onViewBook: () {},
              onRestart: () {},
            ),
          ),
        );
        await tester.pump();

        final reiheRect = tester.getRect(find.byKey(CelebrationScreen.reiheKey));
        // Bei 1280 px Breite soll das 5x3-Raster deutlich über 40 % nutzen
        // (vorher waren es nur ~230 px).
        expect(reiheRect.width, greaterThan(550));
        expect(reiheRect.right, lessThanOrEqualTo(1280));
        expect(reiheRect.bottom, lessThanOrEqualTo(800));
      },
    );
  });
}

class _AufzeichnenderVorleser implements Vorleser {
  final List<String> gesprochen = <String>[];

  @override
  bool get verfuegbar => true;

  @override
  Future<void> sprechen(String text) async {
    gesprochen.add(text);
  }

  @override
  Future<void> stoppen() async {}
}
