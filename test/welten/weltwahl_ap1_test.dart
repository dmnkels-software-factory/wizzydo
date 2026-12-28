import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/data/welt_wahl.dart';
import 'package:lernolino/fehlerberichte/sentry_optionen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/fortschritt_db.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/vorlesen/geraete_vorleser.dart';
import 'package:lernolino/vorlesen/vorleser.dart';
import 'package:lernolino/welten/sticker_katalog.dart';
import 'package:lernolino/welten/sticker_welt.dart';
import 'package:lernolino/welten/welt_zustand.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;

import '../audio_test_doubles.dart';

/// Tests für Issue #38, AP1 – Auswahl Mädchen/Junge beim ersten Start:
/// - Kriterium 1: Auswahlbildschirm vor allen anderen Screens, zwei große
///   antippbare Bilder (Prinzessin / Polizeifahrzeug), ohne Lesetext,
///   Sprachausgabe spricht die Eingangsfrage (inkl. Platform-Channel-Mock).
/// - Kriterium 2: Tippen speichert Wahl lokal in SQLite (`welt_wahl`),
///   bestätigt per Sprachausgabe, ignoriert Doppeltipps, blendet innerhalb
///   ≤ 1,2 s aus; bei Neustart erscheint die Auswahl nicht mehr.
/// - Kriterium 3: Bestehender v1-Spielstand ohne Wahl fragt genau einmal und
///   behält alle gesammelten Sticker und Fortschritte.
/// - Kriterium 4: Kein Fehlerbericht enthält Geschlecht oder gewählte Welt
///   (SentryClient + Test-Transport + Allowlist + weltneutrale Routen).
/// - Kriterium 5: Design-Regeln (Touch-Ziele ≥ 72 dp, keine Überlappungen,
///   Abstände ≥ 24 dp, kein Überlauf in Hoch- & Querformat, Offline).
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

  Finder bildImWeltwahl(String asset) => find.descendant(
    of: find.byType(WeltwahlScreen),
    matching: find.byWidgetPredicate((w) => w is Image && assetVon(w) == asset),
  );

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
  }

  // ---- Unit: StickerKatalog & AP1-Assets ----------------------------------

  group('StickerKatalog und AP1-Assets', () {
    test('jede Welt hat exakt 15 eindeutige Motive in Spezifikations-Reihenfolge',
        () {
      const erwartetPrinzessinnen = <String>[
        'prinzessin',
        'kutsche',
        'schuh',
        'spiegel',
        'fee',
        'frosch',
        'diadem',
        'schmuckkasten',
        'schwan',
        'teeparty',
        'einhorn',
        'krone',
        'schloss',
        'zauberstab',
        'herz',
      ];
      const erwartetFahrzeuge = <String>[
        'polizei',
        'krankenwagen',
        'traktor',
        'muellauto',
        'flugzeug',
        'hubschrauber',
        'schiff',
        'motorrad',
        'kran',
        'lastwagen',
        'bagger',
        'feuerwehr',
        'rennauto',
        'zug',
        'rakete',
      ];

      final p = StickerKatalog.motiveFuer(StickerWelt.prinzessinnen);
      final f = StickerKatalog.motiveFuer(StickerWelt.fahrzeuge);

      expect(p, hasLength(15));
      expect(f, hasLength(15));
      expect(p.map((m) => m.schluessel).toList(), erwartetPrinzessinnen);
      expect(f.map((m) => m.schluessel).toList(), erwartetFahrzeuge);

      for (final motiv in [...p, ...f]) {
        expect(
          motiv.assetPfad,
          'assets/ui/sticker_${motiv.schluessel}.png',
        );
      }

      // Keine Überschneidung zwischen den beiden Welten.
      expect(
        p.map((m) => m.schluessel).toSet().intersection(
          f.map((m) => m.schluessel).toSet(),
        ),
        isEmpty,
      );

      // Slot-Zugriff 0..14 stimmt mit Listenposition überein.
      for (var slot = 0; slot < StickerKatalog.anzahlSlots; slot++) {
        expect(
          StickerKatalog.motivFuerSlot(StickerWelt.prinzessinnen, slot),
          p[slot],
        );
        expect(
          StickerKatalog.motivFuerSlot(StickerWelt.fahrzeuge, slot),
          f[slot],
        );
      }
      expect(
        StickerKatalog.wahlBildFuer(StickerWelt.prinzessinnen),
        BilderbuchAssets.stickerPrinzessin,
      );
      expect(
        StickerKatalog.wahlBildFuer(StickerWelt.fahrzeuge),
        BilderbuchAssets.stickerPolizei,
      );
    });

    test('AP1-Wahlbilder liegen als unveränderte PNGs in assets/ui/ vor', () async {
      // Feste (Länge, CRC32)-Prüfsummen der 1:1 übernommenen Vorlagen (seit AP3
      // ist design/sticker-welten/ entfernt).
      const pruefsummen = <String, (int, int)>{
        'assets/ui/sticker_prinzessin.png': (69029, 0x050fc7c6),
        'assets/ui/sticker_polizei.png': (45650, 0xbf110038),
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

      const pngMagic = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
      for (final eintrag in pruefsummen.entries) {
        final ziel = eintrag.key;
        final (erwarteteLaenge, erwarteterCrc) = eintrag.value;
        final zielDatei = File(ziel);
        expect(zielDatei.existsSync(), isTrue, reason: '$ziel fehlt');
        final bytes = zielDatei.readAsBytesSync();
        expect(bytes.length, erwarteteLaenge, reason: '$ziel Dateigröße');
        expect(bytes.sublist(0, pngMagic.length), pngMagic);
        expect(
          crc32(bytes),
          erwarteterCrc,
          reason: '$ziel muss bytegleich zur Vorlage bleiben',
        );
        final bundle = await rootBundle.load(ziel);
        expect(bundle.lengthInBytes, bytes.length);
      }
    });
  });

  // ---- Unit: SQLite welt_wahl & Schema-v1→v2-Migration --------------------

  group('SQLite welt_wahl, WeltZustand und v1→v2-Migration', () {
    late Directory tempOrdner;

    setUp(() {
      tempOrdner = Directory.systemTemp.createTempSync('wizzydo_weltwahl_');
    });

    tearDown(() {
      if (tempOrdner.existsSync()) {
        tempOrdner.deleteSync(recursive: true);
      }
    });

    File dbDatei() => File('${tempOrdner.path}/${DriftProgressStore.dateiName}');

    test('welt_wahl speichert nur id und welt (kein Geschlecht) und überlebt '
        'Neustart', () async {
      final datei = dbDatei();
      final store1 = DriftStickerWeltStore.datei(datei);
      expect(await store1.read(), isNull);

      await store1.write(StickerWelt.prinzessinnen);
      expect(store1.sofort, StickerWelt.prinzessinnen);
      expect(await store1.read(), StickerWelt.prinzessinnen);
      await store1.schliessen();

      // Tabellenstruktur direkt in SQLite prüfen: kein Geschlechtsfeld.
      final raw = raw_sqlite.sqlite3.open(datei.path);
      addTearDown(raw.close);
      final spalten = raw
          .select('PRAGMA table_info(welt_wahl)')
          .map((zeile) => zeile['name'] as String)
          .toList();
      expect(spalten, <String>['id', 'welt']);

      // Neustart mit frischem Store liest dieselbe Wahl.
      final store2 = DriftStickerWeltStore.datei(datei);
      addTearDown(store2.schliessen);
      expect(await store2.read(), StickerWelt.prinzessinnen);

      // Umschalten aktualisiert dieselbe Singleton-Zeile (id = 1).
      await store2.write(StickerWelt.fahrzeuge);
      expect(await store2.read(), StickerWelt.fahrzeuge);
      final zeilen = raw.select('SELECT id, welt FROM welt_wahl');
      expect(zeilen, hasLength(1));
      expect(zeilen.single['id'], 1);
      expect(zeilen.single['welt'], 'fahrzeuge');
    });

    test('Fortschritt speichern und zurücksetzen löschen welt_wahl nicht',
        () async {
      final db = FortschrittDb.inMemory();
      addTearDown(db.close);
      final progressStore = DriftProgressStore.mitDatenbank(db);
      final weltStore = DriftStickerWeltStore.mitDatenbank(db);

      await weltStore.write(StickerWelt.fahrzeuge);
      await progressStore.speichern(const ProgressState(solvedPuzzles: 6, xp: 40));
      expect(await weltStore.read(), StickerWelt.fahrzeuge);

      await progressStore.zuruecksetzen();
      expect(await progressStore.laden(), isNull);
      expect(
        await weltStore.read(),
        StickerWelt.fahrzeuge,
        reason: 'welt_wahl bleibt über Fortschritts-Speichern und Reset erhalten',
      );
    });

    test('Kriterium 3 (Migration): bestehende Schema-v1-DB ohne welt_wahl '
        'migriert auf v2, liefert welt == null und behält alle Sticker',
        () async {
      final datei = dbDatei();
      _erzeugeSchemaV1Datenbank(
        datei,
        solvedPuzzles: 7,
        schatzSticker: 2,
        marktSticker: 3,
        duellUrkunden: 2,
        xp: 85,
        muenzen: 45,
        klasse: 3,
      );

      final progressStore = DriftProgressStore.datei(datei);
      addTearDown(progressStore.schliessen);
      final weltStore = DriftStickerWeltStore.mitDatenbankLieferant(
        progressStore.oeffneDatenbank,
      );

      final geladen = await progressStore.laden();
      expect(geladen, isNotNull);
      expect(geladen!.solvedPuzzles, 7);
      expect(geladen.schatzSticker, 2);
      expect(geladen.marktSticker, 3);
      expect(geladen.duellUrkunden, 2);
      expect(geladen.xp, 85);
      expect(geladen.muenzen, 45);
      expect(geladen.klasse, 3);

      // Noch keine Wahl gespeichert → einmalig fragen.
      expect(await weltStore.read(), isNull);

      final db = await progressStore.oeffneDatenbank();
      expect(await db.leseUserVersion(), FortschrittDb.aktuellesSchema);

      // Wahl speichern → bei Neustart erhalten, Sticker unverändert.
      await weltStore.write(StickerWelt.prinzessinnen);
      await progressStore.schliessen();

      final progressStore2 = DriftProgressStore.datei(datei);
      addTearDown(progressStore2.schliessen);
      final weltStore2 = DriftStickerWeltStore.mitDatenbankLieferant(
        progressStore2.oeffneDatenbank,
      );
      expect(await weltStore2.read(), StickerWelt.prinzessinnen);
      final geladen2 = await progressStore2.laden();
      expect(geladen2, equals(geladen));
    });

    test('WeltZustand lädt, wählt und meldet Schreibfehler ohne Absturz',
        () async {
      final gemeldet = <Object>[];
      final zustand = WeltZustand(
        store: _FehlerStore(),
        fehlerMelder: (fehler, _) => gemeldet.add(fehler),
      );
      addTearDown(zustand.dispose);

      await zustand.lade();
      expect(zustand.geladen, isTrue);
      expect(zustand.welt, isNull);
      expect(gemeldet, hasLength(1));

      await zustand.waehle(StickerWelt.fahrzeuge);
      expect(zustand.welt, StickerWelt.fahrzeuge);
      expect(gemeldet, hasLength(2));
    });

    test('Kriterium 4: DriftStickerWeltStore meldet SQLite-Schreibfehler ohne '
        'SQL-Statement und ohne Bind-Parameter', () async {
      final datei = dbDatei();
      final initDb = FortschrittDb.datei(datei);
      await initDb.leseUserVersion();
      await initDb.customStatement('''
        CREATE TRIGGER blockiere_welt_wahl_unit
        BEFORE INSERT ON welt_wahl
        BEGIN
          SELECT RAISE(ABORT, 'Speicher voll');
        END;
      ''');
      await initDb.close();

      final gemeldet = <Object>[];
      final store = DriftStickerWeltStore.datei(
        datei,
        fehlerMelder: (fehler, _) => gemeldet.add(fehler),
      );
      addTearDown(store.schliessen);

      await store.write(StickerWelt.prinzessinnen);
      await store.write(StickerWelt.fahrzeuge);

      expect(gemeldet, hasLength(2));
      for (final fehler in gemeldet) {
        final text = '$fehler'.toLowerCase();
        expect(text, contains('sqliteexception'));
        expect(text, contains('speicher voll'));
        expect(text, isNot(contains('parameters:')));
        expect(text, isNot(contains('causing statement')));
        expect(text, isNot(contains('prinzessin')));
        expect(text, isNot(contains('fahrzeug')));
      }
    });
  });

  // ---- Widget: Kriterien 1, 2, 3 – Echter App-Start, Sprachausgabe, Neustart

  group('Kriterien 1–3: Auswahlbildschirm, Sprachausgabe, Bestehender Stand',
      () {
    testWidgets(
      'Kriterium 1 & 2: Erster Start zeigt Weltwahl ohne Lesetext vor dem '
      'Home, spricht Eingangsfrage, wiederholt per Lautsprecher, speichert '
      'Wahl + spricht Bestätigung + ignoriert Zweittipp + erscheint nach '
      'Neustart nicht mehr',
      (tester) async {
        stelleGroesseEin(tester, const Size(800, 1280));
        final db = FortschrittDb.inMemory();
        addTearDown(db.close);
        final weltStore = DriftStickerWeltStore.mitDatenbank(db);
        final vorleser = _AufzeichnenderVorleser();

        await tester.pumpWidget(
          LernolinoApp(
            key: UniqueKey(),
            soundBackend: RecordingSoundBackend(),
            presetStore: InMemoryAudioPresetStore(),
            stickerWeltStore: weltStore,
            vorleser: vorleser,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // 1. Auswahlbildschirm erscheint vor allen anderen Screens.
        expect(find.byType(WeltwahlScreen).hitTestable(), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('home-puzzle')).hitTestable(),
          findsNothing,
          reason: 'Home darf vor der Wahl nicht bedienbar sein',
        );

        // 2. Kein einziges Text-Widget auf dem Auswahlbildschirm.
        expect(
          find.descendant(
            of: find.byType(WeltwahlScreen),
            matching: find.byType(Text),
          ),
          findsNothing,
          reason: 'Kriterium 1: Auswahlbildschirm ohne Lesetext',
        );

        // 3. Beide Bilder (Prinzessin + Polizei) sichtbar mit cacheWidth <= 512.
        final prinzessinFinder = bildImWeltwahl(
          BilderbuchAssets.stickerPrinzessin,
        );
        final polizeiFinder = bildImWeltwahl(BilderbuchAssets.stickerPolizei);
        expect(prinzessinFinder, findsOneWidget);
        expect(polizeiFinder, findsOneWidget);
        expect(
          cacheBreiteVon(tester.widget<Image>(prinzessinFinder)),
          lessThanOrEqualTo(512),
        );
        expect(
          cacheBreiteVon(tester.widget<Image>(polizeiFinder)),
          lessThanOrEqualTo(512),
        );

        // 4. Eingangsfrage wurde automatisch gesprochen (und noch keine Home-Begrüßung).
        expect(vorleser.gesprochen, <String>[WeltwahlTexte.frage]);

        // 5. Lautsprecher-Knopf wiederholt die Frage.
        await tester.tap(find.byKey(WeltwahlKeys.lautsprecher).hitTestable());
        await tester.pump();
        expect(vorleser.gesprochen, <String>[
          WeltwahlTexte.frage,
          WeltwahlTexte.frage,
        ]);

        // 6. Antippen des Mädchen-Bildes (Prinzessin): speichert sofort,
        //    spricht Bestätigung, ignoriert weiteren Tipp auf das Jungen-Bild.
        await tester.tap(
          find
              .byKey(WeltwahlKeys.karteTouch(StickerWelt.prinzessinnen))
              .hitTestable(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(await weltStore.read(), StickerWelt.prinzessinnen);
        expect(
          vorleser.gesprochen,
          contains(WeltwahlTexte.bestaetigung(StickerWelt.prinzessinnen)),
        );

        // Zweiter Tipp während der Bestätigung wird ignoriert.
        await tester.tap(
          find.byKey(WeltwahlKeys.karteTouch(StickerWelt.fahrzeuge)),
          warnIfMissed: false,
        );
        await tester.pump();
        expect(await weltStore.read(), StickerWelt.prinzessinnen);
        expect(
          vorleser.gesprochen,
          isNot(contains(WeltwahlTexte.bestaetigung(StickerWelt.fahrzeuge))),
        );

        // 7. Spätestens 1,2 s nach dem Tap ist die Auswahl ausgeblendet und
        //    der Home-Screen frei.
        await tester.pump(const Duration(milliseconds: 1000));
        expect(find.byType(WeltwahlScreen), findsNothing);
        expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('home-puzzle')).hitTestable(),
          findsOneWidget,
        );

        // 8. Neustart mit derselben SQLite-DB: keine Auswahl mehr!
        final vorleser2 = _AufzeichnenderVorleser();
        await tester.pumpWidget(
          LernolinoApp(
            key: UniqueKey(),
            soundBackend: RecordingSoundBackend(),
            presetStore: InMemoryAudioPresetStore(),
            stickerWeltStore: DriftStickerWeltStore.mitDatenbank(db),
            vorleser: vorleser2,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(WeltwahlScreen), findsNothing);
        expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
        expect(vorleser2.gesprochen, isNot(contains(WeltwahlTexte.frage)));
      },
    );

    testWidgets(
      'Kriterium 1 & 2 (Platform-Channel-Mock für flutter_tts): Frage und '
      'Junge/Fahrzeug-Bestätigung laufen über den echten GeraeteVorleser-Kanal',
      (tester) async {
        stelleGroesseEin(tester, const Size(800, 1280));
        const ttsKanal = MethodChannel('flutter_tts');
        final gesprocheneTexte = <String>[];

        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          ttsKanal,
          (call) async {
            switch (call.method) {
              case 'isLanguageAvailable':
                return true;
              case 'getVoices':
                return <Map<String, Object>>[
                  <String, Object>{
                    'name': 'de-de-offline',
                    'locale': 'de-DE',
                    'network_required': '0',
                    'features': '',
                  },
                ];
              case 'speak':
                gesprocheneTexte.add('${call.arguments}');
                return 1;
              default:
                return 1;
            }
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            ttsKanal,
            null,
          ),
        );

        final store = InMemoryStickerWeltStore();
        await tester.pumpWidget(
          LernolinoApp(
            soundBackend: RecordingSoundBackend(),
            presetStore: InMemoryAudioPresetStore(),
            stickerWeltStore: store,
            vorleser: GeraeteVorleser(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(gesprocheneTexte, contains(WeltwahlTexte.frage));

        // Tipp auf das Jungen-Bild (Polizeifahrzeug).
        await tester.tap(
          find
              .byKey(WeltwahlKeys.karteTouch(StickerWelt.fahrzeuge))
              .hitTestable(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1200));

        expect(await store.read(), StickerWelt.fahrzeuge);
        expect(
          gesprocheneTexte,
          contains(WeltwahlTexte.bestaetigung(StickerWelt.fahrzeuge)),
        );
        expect(find.byType(WeltwahlScreen), findsNothing);
        expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
      },
    );

    testWidgets(
      'Kriterium 3 (App-Ablauf): Bestehender v1-Spielstand ohne Wahl fragt '
      'beim nächsten Start einmalig, behält alle Sticker und fragt danach nie '
      'wieder',
      (tester) async {
        final vorher = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
        driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
        addTearDown(
          () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = vorher,
        );

        stelleGroesseEin(tester, const Size(800, 1280));
        final ordner = Directory.systemTemp.createTempSync('wizzydo_v1_app_');
        addTearDown(() => ordner.deleteSync(recursive: true));
        final datei = File('${ordner.path}/${DriftProgressStore.dateiName}');

        _erzeugeSchemaV1Datenbank(
          datei,
          solvedPuzzles: 7,
          schatzSticker: 2,
          marktSticker: 1,
          duellUrkunden: 1,
          xp: 60,
          muenzen: 32,
          klasse: 2,
        );

        // Start 1: bestehende v1-DB laden.
        final progressStore1 = DriftProgressStore.datei(datei);
        final controller1 = await ProgressController.ladenAusStore(
          progressStore1,
        );
        final weltStore1 = DriftStickerWeltStore.mitDatenbankLieferant(
          progressStore1.oeffneDatenbank,
        );

        await tester.pumpWidget(
          LernolinoApp(
            key: UniqueKey(),
            soundBackend: RecordingSoundBackend(),
            presetStore: InMemoryAudioPresetStore(),
            progressController: controller1,
            stickerWeltStore: weltStore1,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(WeltwahlScreen).hitTestable(), findsOneWidget);

        // Kind wählt Junge (Fahrzeug-Welt).
        await tester.tap(
          find
              .byKey(WeltwahlKeys.karteTouch(StickerWelt.fahrzeuge))
              .hitTestable(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1200));
        await tester.pump();

        expect(find.byType(WeltwahlScreen), findsNothing);
        expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
        expect(controller1.solvedPuzzles, 7);
        expect(controller1.schatzSticker, 2);
        expect(controller1.marktSticker, 1);
        expect(controller1.duellUrkunden, 1);
        expect(controller1.xp, 60);

        // App beenden und DB schließen.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        controller1.dispose();
        await progressStore1.schliessen();

        // Start 2 (Neustart auf derselben Datei): keine Auswahl mehr, Sticker
        // weiterhin vollständig erhalten.
        final progressStore2 = DriftProgressStore.datei(datei);
        addTearDown(progressStore2.schliessen);
        final controller2 = await ProgressController.ladenAusStore(
          progressStore2,
        );
        addTearDown(controller2.dispose);
        final weltStore2 = DriftStickerWeltStore.mitDatenbankLieferant(
          progressStore2.oeffneDatenbank,
        );

        await tester.pumpWidget(
          LernolinoApp(
            key: UniqueKey(),
            soundBackend: RecordingSoundBackend(),
            presetStore: InMemoryAudioPresetStore(),
            progressController: controller2,
            stickerWeltStore: weltStore2,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(WeltwahlScreen), findsNothing);
        expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
        expect(controller2.solvedPuzzles, 7);
        expect(controller2.schatzSticker, 2);
        expect(controller2.marktSticker, 1);
        expect(controller2.duellUrkunden, 1);
        expect(controller2.xp, 60);
      },
    );
  });

  // ---- Kriterium 4: Datenschutz in Fehlerberichten ------------------------

  group('Kriterium 4: Fehlerberichte frei von Geschlecht und gewählter Welt',
      () {
    test('serialisierter Sentry-Bericht über Test-Transport enthält weder '
        'Geschlecht noch Welt in Tags, Kontexten, Extra, Breadcrumbs oder '
        'Routen', () async {
      final optionen = SentryFlutterOptions(
        dsn: 'https://public@sentry.invalid/1',
      );
      konfiguriereSentryOptionen(optionen, umgebung: 'produktion');
      final transport = _TestTransport();
      optionen.transport = transport;

      final client = SentryClient(optionen);
      final kontexte = Contexts(
        device: SentryDevice.fromJson(<String, dynamic>{
          'model': 'Fire HD 10',
          'id': 'install-id-entfernen',
        }),
      );
      kontexte['sticker_welt'] = <String, dynamic>{'welt': 'prinzessinnen'};
      kontexte['profil'] = <String, dynamic>{'geschlecht': 'maedchen'};

      final event = SentryEvent(
        message: SentryMessage('Technischer Fehler im Spiel'),
        level: SentryLevel.error,
        transaction: '/prinzessinnen/stickerbuch',
        tags: <String, String>{
          'event.origin': 'flutter',
          'welt': 'prinzessinnen',
          'geschlecht': 'maedchen',
          'gender': 'female',
        },
        // ignore: deprecated_member_use
        extra: <String, dynamic>{
          'stickerWelt': 'fahrzeuge',
          'kind': 'junge',
        },
        contexts: kontexte,
        breadcrumbs: <Breadcrumb>[
          Breadcrumb(
            category: 'navigation',
            type: 'navigation',
            message: WeltNeutraleRouten.weltwahl,
          ),
          Breadcrumb(
            category: 'navigation',
            type: 'navigation',
            message: WeltNeutraleRouten.stickerbuch,
          ),
          Breadcrumb(
            category: 'navigation',
            type: 'navigation',
            message: '/fahrzeuge/buch',
          ),
          Breadcrumb(
            category: 'ui.click',
            message: 'Mädchen Prinzessin gewählt',
          ),
        ],
      );

      await client.captureEvent(event);

      expect(transport.envelopes, hasLength(1));
      final item = transport.envelopes.single.items.singleWhere(
        (i) => i.header.type == 'event',
      );
      final rohJson = utf8.decode(await item.dataFactory());
      final klein = rohJson.toLowerCase();

      for (final verboten in const <String>[
        'prinzessin',
        'fahrzeug',
        'maedchen',
        'mädchen',
        'junge',
        'geschlecht',
        'gender',
        'sticker_welt',
        'stickerwelt',
      ]) {
        expect(
          klein,
          isNot(contains(verboten)),
          reason: 'Fehlerbericht darf keinen Hinweis „$verboten“ enthalten',
        );
      }

      // Technische Diagnosedaten und weltneutrale Routen bleiben erhalten.
      final payload = jsonDecode(rohJson) as Map<String, dynamic>;
      expect(payload['environment'], 'produktion');
      expect((payload['tags'] as Map<String, dynamic>?)?['event.origin'], 'flutter');
      expect(payload['extra'], isNull);
      expect(payload['transaction'], isNull);
      expect(
        ((payload['contexts'] as Map<String, dynamic>)['device']
            as Map<String, dynamic>)['model'],
        'Fire HD 10',
      );
      final crumbs = (payload['breadcrumbs'] as List<dynamic>? ?? const [])
          .map((c) => (c as Map<String, dynamic>)['message'])
          .toList();
      expect(crumbs, contains(WeltNeutraleRouten.weltwahl));
      expect(crumbs, contains(WeltNeutraleRouten.stickerbuch));
    });

    test('weltneutrale Routennamen und strukturelle Trennung der '
        'Fehlerbericht-Schicht', () {
      for (final route in WeltNeutraleRouten.alle) {
        final klein = route.toLowerCase();
        expect(klein, isNot(contains('prinzessin')));
        expect(klein, isNot(contains('fahrzeug')));
        expect(klein, isNot(contains('maedchen')));
        expect(klein, isNot(contains('junge')));
        expect(klein, isNot(contains('gender')));
      }

      // Kein Import aus lib/welten/, lib/data/ oder lib/ui/sticker/ in
      // lib/fehlerberichte/.
      for (final datei
          in Directory('lib/fehlerberichte')
              .listSync(recursive: true)
              .whereType<File>()) {
        if (!datei.path.endsWith('.dart')) continue;
        final code = datei.readAsStringSync();
        expect(code, isNot(contains('/welten/')), reason: datei.path);
        expect(code, isNot(contains('/data/')), reason: datei.path);
        expect(code, isNot(contains('sticker_welt')), reason: datei.path);
      }
    });
  });

  // ---- Kriterium 5: Design-Regeln (Touch-Ziele, keine Überlappungen, Offline)

  group('Kriterium 5: Design-Regeln auf Weltwahl (Hoch- und Querformat)', () {
    const groessen = <(String, Size, bool)>[
      ('600x960 (Fire HD 10 Hochformat)', Size(600, 960), false),
      ('800x1280 (Lenovo M10 Plus Hochformat)', Size(800, 1280), false),
      ('960x600 (Fire HD 10 Querformat)', Size(960, 600), true),
      ('1280x800 (Lenovo M10 Plus Querformat)', Size(1280, 800), true),
    ];

    for (final (name, groesse, querformat) in groessen) {
      testWidgets(
        'Touch-Ziele ≥ 72 dp, keine Überlappungen, kein Überlauf, kein Text '
        'bei $name',
        (tester) async {
          stelleGroesseEin(tester, groesse);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.bilderbuch,
              home: WeltwahlScreen(onWahl: (_) {}),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'Kein Überlauf ($name)');

          // Kein Lesetext.
          expect(find.byType(Text), findsNothing);

          final prinzFinder = find.byKey(
            WeltwahlKeys.karteTouch(StickerWelt.prinzessinnen),
          );
          final polizeiFinder = find.byKey(
            WeltwahlKeys.karteTouch(StickerWelt.fahrzeuge),
          );
          final speakerFinder = find.byKey(WeltwahlKeys.lautsprecher);

          final prinz = tester.getRect(prinzFinder);
          final polizei = tester.getRect(polizeiFinder);
          final speaker = tester.getRect(speakerFinder);

          // Alle Touch-Ziele ≥ 72 × 72 dp.
          for (final (label, rect) in <(String, Rect)>[
            ('Prinzessin-Karte', prinz),
            ('Polizei-Karte', polizei),
            ('Lautsprecher-Knopf', speaker),
          ]) {
            expect(
              rect.width,
              greaterThanOrEqualTo(BilderbuchMasse.touchMin),
              reason: '$name: $label Breite ≥ 72 dp',
            );
            expect(
              rect.height,
              greaterThanOrEqualTo(BilderbuchMasse.touchMin),
              reason: '$name: $label Höhe ≥ 72 dp',
            );
            expect(rect.left, greaterThanOrEqualTo(0), reason: '$name: $label links');
            expect(rect.top, greaterThanOrEqualTo(0), reason: '$name: $label oben');
            expect(
              rect.right,
              lessThanOrEqualTo(groesse.width + 0.5),
              reason: '$name: $label rechts',
            );
            expect(
              rect.bottom,
              lessThanOrEqualTo(groesse.height + 0.5),
              reason: '$name: $label unten',
            );
          }

          // Keine Überlappungen zwischen den Elementen.
          expect(prinz.overlaps(polizei), isFalse, reason: '$name: Karten überlappen');
          expect(prinz.overlaps(speaker), isFalse, reason: '$name: Prinzessin/Lautsprecher');
          expect(polizei.overlaps(speaker), isFalse, reason: '$name: Polizei/Lautsprecher');

          // Anordnung & Mindestabstand ≥ 24 dp.
          if (querformat) {
            expect(
              polizei.left - prinz.right,
              greaterThanOrEqualTo(24.0 - 0.5),
              reason: '$name: Abstand ≥ 24 dp nebeneinander (links Prinzessin, rechts Polizei)',
            );
          } else {
            expect(
              polizei.top - prinz.bottom,
              greaterThanOrEqualTo(24.0 - 0.5),
              reason: '$name: Abstand ≥ 24 dp untereinander im Hochformat',
            );
          }
        },
      );
    }

    test('Konvention: weltwahl_screen.dart nutzt nur Tokens aus app_theme.dart',
        () {
      final code = File('lib/ui/weltwahl/weltwahl_screen.dart').readAsStringSync();
      expect(RegExp(r'Color\(0x').hasMatch(code), isFalse);
      expect(RegExp(r'Radius\.circular\(\s*\d').hasMatch(code), isFalse);
      expect(RegExp(r'\bTextStyle\(').hasMatch(code), isFalse);
    });
  });
}

/// Erzeugt eine echte Schema-v1-Datenbank (ohne `welt_wahl`-Tabelle) direkt
/// über `sqlite3`, wie sie ein bestehender Spielstand vor Issue #38 auf dem
/// Gerät hat.
void _erzeugeSchemaV1Datenbank(
  File datei, {
  required int solvedPuzzles,
  required int schatzSticker,
  required int marktSticker,
  required int duellUrkunden,
  required int xp,
  required int muenzen,
  required int klasse,
}) {
  final db = raw_sqlite.sqlite3.open(datei.path);
  try {
    db.execute('PRAGMA user_version = 1;');
    db.execute('''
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
    ''');
    db.execute(
      'INSERT INTO meta (id, schema_version, gespeichert_at) VALUES (1, 1, 1765000000);',
    );
    db.execute('INSERT INTO kinder (id, xp, muenzen) VALUES (1, $xp, $muenzen);');
    db.execute("INSERT INTO sticker (kind_id, bereich, anzahl) VALUES (1, 'puzzle', $solvedPuzzles);");
    db.execute("INSERT INTO sticker (kind_id, bereich, anzahl) VALUES (1, 'schatz', $schatzSticker);");
    db.execute("INSERT INTO sticker (kind_id, bereich, anzahl) VALUES (1, 'markt', $marktSticker);");
    db.execute("INSERT INTO ligen (kind_id, liga_index, name, siege) VALUES (1, 1, 'bronze', 1);");
    const namen = <String>['holz', 'bronze', 'silber', 'gold'];
    for (var i = 0; i < duellUrkunden; i++) {
      db.execute("INSERT INTO urkunden (kind_id, typ) VALUES (1, '${namen[i]}');");
    }
    db.execute(
      "INSERT INTO lernstand (kind_id, bereich, stufe, fenster) VALUES (1, 'mathe', $klasse, '1101');",
    );
  } finally {
    db.close();
  }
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

class _FehlerStore implements StickerWeltStore {
  @override
  StickerWelt? get sofort => null;

  @override
  Future<StickerWelt?> read() async => throw StateError('Lesefehler');

  @override
  Future<void> write(StickerWelt welt) async => throw StateError('Schreibfehler');
}

class _TestTransport implements Transport {
  final List<SentryEnvelope> envelopes = <SentryEnvelope>[];

  @override
  Future<SentryId?> send(SentryEnvelope envelope) async {
    envelopes.add(envelope);
    return envelope.header.eventId;
  }
}
