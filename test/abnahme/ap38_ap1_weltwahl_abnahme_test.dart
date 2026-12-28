import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/data/welt_wahl.dart';
import 'package:lernolino/fehlerberichte/app_start.dart' as app_start;
import 'package:lernolino/fehlerberichte/sentry_optionen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/fortschritt_db.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/ui/screens/duel/liga_keys.dart';
import 'package:lernolino/games/duell/liga_screen.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/vorlesen/geraete_vorleser.dart';
import 'package:lernolino/welten/sticker_katalog.dart' as welten;

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart' hide bildschirmfoto;

/// Abnahme AP1 (Issue #38 – „Auswahl Mädchen/Junge beim ersten Start“).
///
/// Geprüfte Akzeptanzkriterien der Spezifikation:
/// 1. „Beim ersten Start erscheint vor allen anderen Bildschirmen der
///    Auswahlbildschirm mit zwei großen antippbaren Bildern – Mädchen
///    (Prinzessin) und Junge (Polizeifahrzeug) – ohne Lesetext; die
///    Sprachausgabe spricht die Eingangsfrage.“
/// 2. „Tippt das Kind auf das Mädchen- oder das Jungen-Bild, wird die Wahl
///    lokal gespeichert, per Sprachausgabe bestätigt, und der Auswahlbildschirm
///    erscheint danach nicht mehr.“
/// 3. „Ein bestehender Spielstand ohne Wahl wird beim nächsten Start genau
///    einmal zur Auswahl gefragt, nach der Wahl nie wieder; die bereits
///    gesammelten Sticker bleiben dabei erhalten.“
/// 4. „Kein Fehlerbericht enthält das Geschlecht oder die gewählte Welt – kein
///    Tag, kein Kontext, kein Hinweis.“
/// 5. „Der Auswahlbildschirm hält die bestehenden Design-Regeln ein
///    (Touch-Ziele, keine Überlappungen) und funktioniert ohne
///    Internetverbindung.“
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

  /// Begriffe, die auf die gewählte Welt oder das Geschlecht hinweisen und
  /// laut Kriterium 4 in keinem Fehlerbericht vorkommen dürfen.
  const verboteneWeltUndGeschlechtsBegriffe = <String>[
    'prinzessin',
    'fahrzeug',
    'maedchen',
    'mädchen',
    'junge',
    'geschlecht',
    'gender',
    'female',
    'male',
    'girl',
    'boy',
  ];

  /// Zusätzliche Schlüsselnamen, die nicht in Tags/Kontext/Extra/Breadcrumbs
  /// oder Routen vorkommen dürfen.
  const verboteneDatenschutzBegriffe = <String>[
    ...verboteneWeltUndGeschlechtsBegriffe,
    'sticker_welt',
    'stickerwelt',
  ];

  /// Reserviertes RFC-2606-Dummy-Ziel, löst nie ins Netz auf.
  const dummyDsn = 'https://public@sentry.invalid/1';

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

  /// Richtet den nachgebildeten Android-Sprachkanal (`flutter_tts`) ein und
  /// liefert die Liste aller Kanalaufrufe zurück.
  List<MethodCall> richteTtsKanalEin(
    WidgetTester tester, {
    bool deutschVerfuegbar = true,
    List<Map<String, String>>? stimmen,
    Object? fehlerBeimSprechen,
  }) {
    const kanal = MethodChannel('flutter_tts');
    final aufrufe = <MethodCall>[];
    final gemeldeteStimmen =
        stimmen ??
        <Map<String, String>>[
          <String, String>{
            'name': 'de-de-network',
            'locale': 'de-DE',
            'network_required': '1',
          },
          <String, String>{
            'name': 'en-us-local',
            'locale': 'en-US',
            'network_required': '0',
          },
          <String, String>{
            'name': 'de-de-local',
            'locale': 'de-DE',
            'network_required': '0',
          },
        ];

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(kanal, (
      call,
    ) async {
      aufrufe.add(call);
      switch (call.method) {
        case 'isLanguageAvailable':
        case 'isLanguageInstalled':
          return deutschVerfuegbar;
        case 'getVoices':
          return gemeldeteStimmen;
        case 'speak':
          if (fehlerBeimSprechen != null) {
            throw fehlerBeimSprechen;
          }
          return 1;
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

  /// Prüft, dass der Auswahlbildschirm keinerlei sichtbaren Lesetext enthält
  /// (weder `Text`-Widgets noch `RichText`-Knoten mit Buchstaben oder Ziffern).
  void erwarteKeinenLesetextAufWeltwahl(WidgetTester tester, String kontext) {
    final screen = find.byType(WeltwahlScreen);
    expect(screen, findsOneWidget, reason: '$kontext: WeltwahlScreen sichtbar');
    expect(
      find.descendant(of: screen, matching: find.byType(Text)),
      findsNothing,
      reason: '$kontext: Kriterium 1 verlangt Auswahlbildschirm ohne Lesetext.',
    );
    final richTexts = tester.widgetList<RichText>(
      find.descendant(of: screen, matching: find.byType(RichText)),
    );
    for (final rt in richTexts) {
      final plain = rt.text.toPlainText().trim();
      final istNurIcon =
          rt.text.style?.fontFamily == 'MaterialIcons' && plain.length <= 2;
      if (istNurIcon) continue;
      expect(
        RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(plain),
        isFalse,
        reason:
            '$kontext: Sichtbarer Lesetext „$plain“ auf WeltwahlScreen gefunden.',
      );
    }
  }

  /// Startet die echte App wie `main.dart` auf einer realen SQLite-Datei.
  Future<({DriftProgressStore progressStore, ProgressController controller})>
  starteEchteAppAufDatei(
    WidgetTester tester, {
    required File dbDatei,
    required Size groesse,
    GeraeteVorleser? vorleser,
    bool animierenDeaktivieren = false,
  }) async {
    stelleGroesseEin(tester, groesse);
    final progressStore = DriftProgressStore.datei(dbDatei);
    addTearDown(progressStore.schliessen);
    final controller = await ProgressController.ladenAusStore(progressStore);
    addTearDown(controller.dispose);
    final weltStore = DriftStickerWeltStore.mitDatenbankLieferant(
      progressStore.oeffneDatenbank,
    );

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
    // Echte SQLite-Leseoperationen laufen asynchron außerhalb der Fake-Zone.
    for (var i = 0; i < 30; i++) {
      if (find.byType(WeltwahlScreen).hitTestable().evaluate().isNotEmpty) {
        break;
      }
      if (find.byKey(homePuzzle).hitTestable().evaluate().isNotEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 200));
    await dekodiereBilder(tester);
    return (progressStore: progressStore, controller: controller);
  }

  // ---- Kriterium 1: Erster Start zeigt Weltwahl ohne Lesetext + Frage -----

  group(
    'AP1-1: Beim ersten Start erscheint vor allen anderen Bildschirmen der '
    'Auswahlbildschirm mit zwei großen antippbaren Bildern – Mädchen '
    '(Prinzessin) und Junge (Polizeifahrzeug) – ohne Lesetext; die '
    'Sprachausgabe spricht die Eingangsfrage',
    () {
      for (final (name, groesse) in portraitGeraete) {
        testWidgets(
          'AP1-1a ($name dp): Frischer App-Start zeigt Weltwahl vor Home mit '
          'Prinzessin- und Polizei-Sticker, ohne Lesetext, und spricht '
          'Eingangsfrage über deutsche Offline-Sprachausgabe (Wiederholen per '
          'Lautsprecher)',
          (tester) async {
            final ordner = Directory.systemTemp.createTempSync(
              'wizzydo_ap38_ap1_1a_',
            );
            addTearDown(() => ordner.deleteSync(recursive: true));
            final dbDatei = File(
              '${ordner.path}/${DriftProgressStore.dateiName}',
            );

            final ttsAufrufe = richteTtsKanalEin(tester);
            await starteEchteAppAufDatei(
              tester,
              dbDatei: dbDatei,
              groesse: groesse,
              vorleser: GeraeteVorleser(fehlerMelder: (_, _) {}),
            );
            // Kurz auf den asynchronen TTS-Kanal warten.
            for (
              var i = 0;
              i < 20 && gesprocheneTexte(ttsAufrufe).isEmpty;
              i++
            ) {
              await tester.pump(const Duration(milliseconds: 50));
            }

            // 1. Auswahlbildschirm liegt vor allen anderen Bildschirmen.
            expect(
              find.byType(WeltwahlScreen).hitTestable(),
              findsOneWidget,
              reason: 'WeltwahlScreen muss beim ersten Start sichtbar sein.',
            );
            expect(
              find.byKey(homePuzzle).hitTestable(),
              findsNothing,
              reason: 'Der Home-Screen darf vor der Wahl nicht bedienbar sein.',
            );

            // 2. Kein Lesetext auf dem Auswahlbildschirm.
            erwarteKeinenLesetextAufWeltwahl(tester, 'Erster Start ($name)');

            // 3. Beide großen antippbaren Bilder (Prinzessin & Polizei) geladen.
            final prinzTouch = find.byKey(
              WeltwahlKeys.karteTouch(StickerWelt.prinzessinnen),
            );
            final polizeiTouch = find.byKey(
              WeltwahlKeys.karteTouch(StickerWelt.fahrzeuge),
            );
            expect(prinzTouch.hitTestable(), findsOneWidget);
            expect(polizeiTouch.hitTestable(), findsOneWidget);

            final prinzBild = find.descendant(
              of: prinzTouch,
              matching: bildMitAsset(BilderbuchAssets.stickerPrinzessin),
            );
            final polizeiBild = find.descendant(
              of: polizeiTouch,
              matching: bildMitAsset(BilderbuchAssets.stickerPolizei),
            );
            expect(
              prinzBild,
              findsOneWidget,
              reason: 'Mädchen-Karte zeigt sticker_prinzessin.png.',
            );
            expect(
              polizeiBild,
              findsOneWidget,
              reason: 'Jungen-Karte zeigt sticker_polizei.png.',
            );

            // Beide Bilder sind groß und unverzerrt (BoxFit.contain).
            final prinzRect = tester.getRect(prinzTouch);
            final polizeiRect = tester.getRect(polizeiTouch);
            expect(prinzRect.width, greaterThanOrEqualTo(200));
            expect(prinzRect.height, greaterThanOrEqualTo(200));
            expect(polizeiRect.width, greaterThanOrEqualTo(200));
            expect(polizeiRect.height, greaterThanOrEqualTo(200));
            expect(tester.widget<Image>(prinzBild).fit, BoxFit.contain);
            expect(tester.widget<Image>(polizeiBild).fit, BoxFit.contain);
            expect(
              tester.widget<Image>(prinzBild).filterQuality,
              FilterQuality.medium,
            );
            expect(
              tester.widget<Image>(polizeiBild).filterQuality,
              FilterQuality.medium,
            );

            // 4. Sprachausgabe spricht die Eingangsfrage (deutsch, lokal),
            //    noch keine Home-Begrüßung.
            final gesprochen = gesprocheneTexte(ttsAufrufe);
            expect(
              gesprochen,
              hasLength(1),
              reason:
                  'Beim ersten Start wird genau die Eingangsfrage gesprochen '
                  '(gesprochen: $gesprochen).',
            );
            expect(gesprochen.single.trim(), isNotEmpty);
            expect(
              gesprochen.single.toLowerCase(),
              allOf(contains('mädchen'), contains('junge')),
              reason: 'Die Eingangsfrage fragt nach Mädchen oder Junge.',
            );
            expect(
              gesprochen,
              isNot(contains('Was spielen wir heute?')),
              reason: 'Die Home-Begrüßung darf vor der Wahl nicht erklingen.',
            );
            expect(
              ttsAufrufe.singleWhere((c) => c.method == 'setLanguage').arguments,
              'de-DE',
            );
            expect(
              ttsAufrufe.singleWhere((c) => c.method == 'setVoice').arguments,
              <String, String>{'name': 'de-de-local', 'locale': 'de-DE'},
              reason: 'Offline-Stimme de-de-local wird bevorzugt.',
            );

            // 5. Bildschirmfoto für Owner & UI-Prüfung.
            final fotoNummer = name == '800x1280' ? '01' : '02';
            await foto(tester, 'ap1-$fotoNummer-weltwahl-$name');

            // 6. Lautsprecher-Knopf wiederholt die Eingangsfrage.
            final eingangsfrage = gesprochen.single;
            await tester.tap(
              find.byKey(WeltwahlKeys.lautsprecher).hitTestable(),
            );
            for (
              var i = 0;
              i < 20 && gesprocheneTexte(ttsAufrufe).length < 2;
              i++
            ) {
              await tester.pump(const Duration(milliseconds: 50));
            }
            expect(
              gesprocheneTexte(ttsAufrufe),
              <String>[eingangsfrage, eingangsfrage],
              reason: 'Der Lautsprecher-Knopf wiederholt die Eingangsfrage.',
            );
            expect(tester.takeException(), isNull);
          },
          timeout: const Timeout(Duration(minutes: 3)),
        );
      }

      // Kanonische Pixel-Goldens für Weltwahl (ersetzen ap11_sticker_welten).
      for (final (name, groesse) in portraitGeraete) {
        testWidgets(
          'AP1-1b ($name dp): Kanonisches Golden des Weltwahl-Screens '
          '(erster Start über die echte App, ohne Überlauf)',
          (tester) async {
            stelleGroesseEin(tester, groesse);
            await tester.pumpWidget(
              MediaQuery(
                data: MediaQueryData(
                  size: groesse,
                  devicePixelRatio: 2.0,
                  disableAnimations: true,
                ),
                child: LernolinoApp(
                  soundBackend: RecordingSoundBackend(),
                  presetStore: InMemoryAudioPresetStore(),
                  stickerWeltStore: InMemoryStickerWeltStore(),
                ),
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            await dekodiereBilder(tester);

            expect(find.byType(WeltwahlScreen).hitTestable(), findsOneWidget);
            expect(find.byKey(homePuzzle).hitTestable(), findsNothing);
            erwarteKeinenLesetextAufWeltwahl(tester, 'Golden ($name)');
            expect(tester.takeException(), isNull);

            if (goldensAn) {
              await expectLater(
                find.byType(LernolinoApp),
                matchesGoldenFile('goldens/ap38_ap1_weltwahl_$name.png'),
              );
            }
          },
          timeout: const Timeout(Duration(minutes: 3)),
        );
      }
    },
  );

  // ---- Kriterium 2: Wahl speichern, bestätigen, danach nie wieder ---------

  group(
    'AP1-2: Tippt das Kind auf das Mädchen- oder das Jungen-Bild, wird die '
    'Wahl lokal gespeichert, per Sprachausgabe bestätigt, und der '
    'Auswahlbildschirm erscheint danach nicht mehr',
    () {
      for (final (rolle, welt, fotoAktiv) in <(String, StickerWelt, bool)>[
        ('Mädchen (Prinzessin)', StickerWelt.prinzessinnen, true),
        ('Junge (Polizeifahrzeug)', StickerWelt.fahrzeuge, false),
      ]) {
        testWidgets(
          'AP1-2 ($rolle): Antippen speichert lokal in SQLite (welt_wahl), '
          'bestätigt per Sprachausgabe, ignoriert Zweittipp, öffnet Home und '
          'erscheint nach Neustart nicht mehr',
          (tester) async {
            final warnungVorher =
                driftRuntimeOptions.dontWarnAboutMultipleDatabases;
            driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
            addTearDown(
              () => driftRuntimeOptions.dontWarnAboutMultipleDatabases =
                  warnungVorher,
            );

            final ordner = Directory.systemTemp.createTempSync(
              'wizzydo_ap38_ap1_2_',
            );
            addTearDown(() => ordner.deleteSync(recursive: true));
            final dbDatei = File(
              '${ordner.path}/${DriftProgressStore.dateiName}',
            );

            final ttsAufrufe1 = richteTtsKanalEin(tester);
            final start1 = await starteEchteAppAufDatei(
              tester,
              dbDatei: dbDatei,
              groesse: hochGross,
              vorleser: GeraeteVorleser(fehlerMelder: (_, _) {}),
            );
            for (
              var i = 0;
              i < 20 && gesprocheneTexte(ttsAufrufe1).isEmpty;
              i++
            ) {
              await tester.pump(const Duration(milliseconds: 50));
            }
            final frage = gesprocheneTexte(ttsAufrufe1).single;

            // Tipp nahe der Ecke der Bildkarte (ganze Karte ist antippbar).
            final kartenFinder = find.byKey(WeltwahlKeys.karteTouch(welt));
            final kartenRect = tester.getRect(kartenFinder);
            await tester.tapAt(kartenRect.topLeft + const Offset(10, 10));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 250));

            // Bildschirmfoto während der Bestätigungs-Animation (Skalierung + Dim).
            if (fotoAktiv) {
              await foto(tester, 'ap1-03-weltwahl-bestaetigung-800x1280');
            }

            // Zweiter Tipp auf die andere Karte während der Bestätigung wird
            // ignoriert.
            final andere = StickerWelt.values.firstWhere((w) => w != welt);
            await tester.tap(
              find.byKey(WeltwahlKeys.karteTouch(andere)),
              warnIfMissed: false,
            );
            await tester.pump();

            // Sprachausgabe bestätigt die gewählte Welt.
            for (
              var i = 0;
              i < 20 && gesprocheneTexte(ttsAufrufe1).length < 2;
              i++
            ) {
              await tester.pump(const Duration(milliseconds: 50));
            }
            final nachTipp = gesprocheneTexte(ttsAufrufe1);
            expect(
              nachTipp.length,
              greaterThanOrEqualTo(2),
              reason: 'Nach dem Tippen muss eine Bestätigung gesprochen werden.',
            );
            final bestaetigung = nachTipp[1];
            expect(bestaetigung, isNot(equals(frage)));
            expect(
              bestaetigung.toLowerCase(),
              contains(
                welt == StickerWelt.prinzessinnen ? 'prinzessin' : 'fahrzeug',
              ),
              reason:
                  'Bestätigung „$bestaetigung“ muss zur gewählten Welt passen.',
            );

            // Spätestens 1,2 s nach dem Tap blendet die Auswahl aus und gibt
            // den Home-Screen frei.
            await tester.pump(const Duration(milliseconds: 1000));
            await tester.pump();
            expect(
              find.byType(WeltwahlScreen),
              findsNothing,
              reason: 'Nach der Bestätigung verschwindet der Auswahlbildschirm.',
            );
            erwarteHomeScreen(tester);
            expect(find.byKey(homePuzzle).hitTestable(), findsOneWidget);

            // Echte SQLite-Schreiboperation abwarten.
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 100)),
            );
            if (fotoAktiv) {
              await foto(tester, 'ap1-04-nach-wahl-home-800x1280');
            }

            // App vollständig schließen und DB prüfen.
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await start1.progressStore.schliessen();

            final rawDb = raw_sqlite.sqlite3.open(dbDatei.path);
            addTearDown(rawDb.close);
            final spalten = rawDb
                .select('PRAGMA table_info(welt_wahl)')
                .map((r) => r['name'] as String)
                .toList();
            expect(
              spalten,
              <String>['id', 'welt'],
              reason: 'Nur id und welt gespeichert – kein Geschlechtsfeld.',
            );
            final zeilen = rawDb.select('SELECT id, welt FROM welt_wahl');
            expect(zeilen, hasLength(1));
            expect(zeilen.single['id'], 1);
            expect(zeilen.single['welt'], welt.schluessel);

            // Neustart auf derselben SQLite-Datei: Auswahl erscheint nie mehr!
            final ttsAufrufe2 = richteTtsKanalEin(tester);
            await starteEchteAppAufDatei(
              tester,
              dbDatei: dbDatei,
              groesse: hochGross,
              vorleser: GeraeteVorleser(fehlerMelder: (_, _) {}),
            );
            for (
              var i = 0;
              i < 20 && gesprocheneTexte(ttsAufrufe2).isEmpty;
              i++
            ) {
              await tester.pump(const Duration(milliseconds: 50));
            }
            expect(
              find.byType(WeltwahlScreen),
              findsNothing,
              reason:
                  'Nach gespeicherter Wahl erscheint WeltwahlScreen beim '
                  'Neustart nicht mehr.',
            );
            erwarteHomeScreen(tester);
            expect(find.byKey(homePuzzle).hitTestable(), findsOneWidget);
            expect(
              gesprocheneTexte(ttsAufrufe2),
              isNot(contains(frage)),
              reason:
                  'Beim Neustart wird die Weltwahl-Frage nicht mehr gesprochen.',
            );
            expect(
              gesprocheneTexte(ttsAufrufe2),
              contains('Was spielen wir heute?'),
              reason: 'Beim Neustart startet direkt der Home-Screen.',
            );
            expect(tester.takeException(), isNull);
          },
          timeout: const Timeout(Duration(minutes: 3)),
        );
      }
    },
  );

  // ---- Kriterium 3: Bestehender Spielstand ohne Wahl ----------------------

  group(
    'AP1-3: Ein bestehender Spielstand ohne Wahl wird beim nächsten Start '
    'genau einmal zur Auswahl gefragt, nach der Wahl nie wieder; die bereits '
    'gesammelten Sticker bleiben dabei erhalten',
    () {
      testWidgets(
        'AP1-3a (800x1280 dp): Bestehende Schema-v1-DB (7 Puzzles, 2 Schätze, '
        '3 Markt, 2 Urkunden, 85 XP, 45 Münzen) ohne welt_wahl → einmalig '
        'Weltwahl → alle Sticker im Stickerbuch erhalten → Neustart & Taskkill '
        'ohne erneute Auswahl, Sticker weiter vollständig',
        (tester) async {
          final warnungVorher =
              driftRuntimeOptions.dontWarnAboutMultipleDatabases;
          driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
          addTearDown(
            () => driftRuntimeOptions.dontWarnAboutMultipleDatabases =
                warnungVorher,
          );

          final ordner = Directory.systemTemp.createTempSync(
            'wizzydo_ap38_ap1_3_',
          );
          addTearDown(() => ordner.deleteSync(recursive: true));
          final dbDatei = File(
            '${ordner.path}/${DriftProgressStore.dateiName}',
          );

          // Echter bestehender v1-Spielstand vor Issue #38 (ohne welt_wahl).
          _erzeugeSchemaV1Datenbank(
            dbDatei,
            solvedPuzzles: 7, // 2 volle Puzzle-Sticker + Teil 1/3 von Sticker 3
            schatzSticker: 2,
            marktSticker: 3,
            duellUrkunden: 2,
            xp: 85,
            muenzen: 45,
            klasse: 2,
          );

          // ---- Start 1 (Upgrade): genau einmal fragen ----------------------
          final start1 = await starteEchteAppAufDatei(
            tester,
            dbDatei: dbDatei,
            groesse: hochGross,
          );
          expect(
            find.byType(WeltwahlScreen).hitTestable(),
            findsOneWidget,
            reason:
                'Bestehender Spielstand ohne Wahl muss beim nächsten Start '
                'einmalig gefragt werden.',
          );
          expect(find.byKey(homePuzzle).hitTestable(), findsNothing);

          // Kind wählt Mädchen (Prinzessinnen-Welt).
          await tester.tap(
            find
                .byKey(WeltwahlKeys.karteTouch(StickerWelt.prinzessinnen))
                .hitTestable(),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 1200));
          await tester.pump();
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );

          expect(find.byType(WeltwahlScreen), findsNothing);
          erwarteHomeScreen(tester);
          erwarteKopfleiste(
            tester,
            wo: 'Home nach Upgrade-Wahl',
            sterne: 85,
            muenzen: 45,
            stufe: '2',
          );

          // Sichtbar im 15-Slot-Prinzessinnen-Stickerbuch prüfen: alle 9
          // gesammelten Sticker (Puzzle 0..1, Schätze 5..6, Markt 9..11,
          // Urkunden 13..14) bleiben nach der Migration erhalten!
          const erwarteteFreieSlots = <int>{0, 1, 5, 6, 9, 10, 11, 13, 14};
          Future<void> pruefePrinzessinnenBestand(String wo) async {
            await tester.tap(find.byKey(navBuch).hitTestable());
            await tester.pump(const Duration(milliseconds: 400));
            await dekodiereBilder(tester);
            expect(
              find.byKey(StickerbuchKeys.raster).hitTestable(),
              findsOneWidget,
              reason: '$wo: 15-Slot-Stickerbuch der Prinzessinnen-Welt sichtbar',
            );
            final sterneSemantik = tester.widget<Semantics>(
              find.byKey(StickerbuchKeys.fortschrittSterne),
            );
            expect(
              sterneSemantik.properties.label,
              '9 von 15 Stickern',
              reason: '$wo: 9 von 15 Stickern freigeschaltet',
            );
            final motive = welten.StickerKatalog.prinzessinnenMotive;
            for (var slot = 0; slot < motive.length; slot++) {
              final slotFinder = find.byKey(StickerbuchKeys.slot(slot));
              expect(slotFinder, findsOneWidget, reason: '$wo: Slot $slot');
              if (erwarteteFreieSlots.contains(slot)) {
                expect(
                  find.descendant(
                    of: slotFinder,
                    matching: bildMitAsset(motive[slot].assetPfad),
                  ),
                  findsOneWidget,
                  reason:
                      '$wo: Slot $slot muss ${motive[slot].assetPfad} zeigen.',
                );
              } else {
                expect(
                  find.descendant(
                    of: slotFinder,
                    matching: find.byIcon(Icons.lock_rounded),
                  ),
                  findsOneWidget,
                  reason: '$wo: Slot $slot muss noch gesperrt sein.',
                );
              }
            }
          }

          await pruefePrinzessinnenBestand('Stickerbuch nach Upgrade-Wahl');
          await foto(tester, 'ap1-05-bestand-stickerbuch-800x1280');

          // App ordentlich schließen.
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await start1.progressStore.schliessen();

          // ---- Start 2 (Neustart): keine erneute Auswahl, Sticker erhalten --
          await starteEchteAppAufDatei(
            tester,
            dbDatei: dbDatei,
            groesse: hochGross,
          );
          expect(
            find.byType(WeltwahlScreen),
            findsNothing,
            reason: 'Nach der Wahl darf die Auswahl beim Neustart nicht mehr '
                'erscheinen.',
          );
          erwarteHomeScreen(tester);
          erwarteKopfleiste(
            tester,
            wo: 'Home nach Neustart',
            sterne: 85,
            muenzen: 45,
            stufe: '2',
          );
          await pruefePrinzessinnenBestand('Stickerbuch nach Neustart');

          // ---- Start 3 (Taskkill-Simulation): weiterhin keine Auswahl -------
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await starteEchteAppAufDatei(
            tester,
            dbDatei: dbDatei,
            groesse: hochGross,
          );
          expect(
            find.byType(WeltwahlScreen),
            findsNothing,
            reason: 'Auch nach erneutem Start / Taskkill nie wieder fragen.',
          );
          erwarteHomeScreen(tester);
          erwarteKopfleiste(
            tester,
            wo: 'Home nach Taskkill-Neustart',
            sterne: 85,
            muenzen: 45,
            stufe: '2',
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );
    },
  );

  // ---- Kriterium 4: Datenschutz in Fehlerberichten ------------------------

  group(
    'AP1-4: Kein Fehlerbericht enthält das Geschlecht oder die gewählte Welt '
    '– kein Tag, kein Kontext, kein Hinweis',
    () {
      testWidgets(
        'AP1-4a: App-Ablauf über Weltwahl, Spiele und Eltern-Bereich nutzt '
        'ausschließlich weltneutrale Routen; abgefangener Fehlerbericht über '
        'die echte Fehlerbericht-Schicht (Test-Transport) enthält weder '
        'Geschlecht noch Welt in Tags, Kontext, Extra, Breadcrumbs oder Route',
        (tester) async {
          stelleGroesseEin(tester, hochGross);

          // 1. Echte Fehlerbericht-Schicht über starteApp konfigurieren (kein
          //    echtes Sentry, kein Netz).
          final starter = _AufzeichnenderSentryStarter();
          await tester.runAsync(
            () => app_start.starteApp(
              dsn: dummyDsn,
              umgebung: 'produktion',
              releaseBuild: true,
              sentryStarter: starter.start,
              nativBereinigen: () async {},
              appStarten: () async {},
            ),
          );
          expect(starter.optionen, isNotNull);
          final optionen = starter.optionen!;
          final transport = _TestTransport();
          optionen.transport = transport;
          final client = SentryClient(optionen);

          // 2. Echten App-Ablauf durchspielen und dabei alle Routennamen
          //    aufzeichnen.
          final weltStore = InMemoryStickerWeltStore();
          await tester.pumpWidget(
            LernolinoApp(
              soundBackend: RecordingSoundBackend(),
              presetStore: InMemoryAudioPresetStore(),
              stickerWeltStore: weltStore,
              schatzSeed: spielSeed,
              marktSeed: spielSeed,
              duellSeed: spielSeed,
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          final navigator = tester.state<NavigatorState>(
            find.byType(Navigator),
          );
          expect(navigator, isNotNull);

          // Mädchen (Prinzessinnen) wählen.
          await tester.tap(
            find
                .byKey(WeltwahlKeys.karteTouch(StickerWelt.prinzessinnen))
                .hitTestable(),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 1200));
          await tester.pump();
          erwarteHomeScreen(tester);

          // Spiele und Eltern-Bereich öffnen, um reale RouteSettings zu prüfen.
          // Wir lesen jeweils die aktive Route vom Navigator.
          final geseheneRouten = <String>[];
          Future<void> merkeTopRoute() async {
            String? name;
            navigator.popUntil((route) {
              name = route.settings.name;
              return true;
            });
            if (name != null) geseheneRouten.add(name!);
          }

          // Schatzsuche
          await oeffneSchatzsuche(tester);
          await merkeTopRoute();
          await tester.tap(imSchatz(key('touch-zurueck')).hitTestable());
          await warteBisWeg(tester, schatz());

          // Markt
          await oeffneMarkt(tester);
          await merkeTopRoute();
          await tester.tap(imMarkt(key('touch-zurueck')).hitTestable());
          await warteBisWeg(tester, markt());

          // Duell + Liga
          await oeffneDuell(tester);
          await merkeTopRoute();
          await tester.tap(key('touch-liga-info').hitTestable());
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byType(LigaScreen), findsOneWidget);
          await merkeTopRoute();
          await tester.tap(
            find
                .descendant(
                  of: find.byType(LigaScreen),
                  matching: find.byKey(LigaKeys.zurueck),
                )
                .hitTestable(),
          );
          await warteBisWeg(tester, find.byType(LigaScreen));
          await duellZurueckLaufend(tester);

          // Eltern-Bereich (Sheet-Route) – seit Issue #85 AP2 hinter der
          // Erwachsenen-Sperre: langer Druck → Sperren-Route, bestehen →
          // Sheet-Route.
          await tester.longPress(find.byKey(tonKnopf).hitTestable());
          await merkeTopRoute();
          expect(find.byType(ElternBereichSheet), findsNothing);
          expect(
            ModalRoute.of(tester.element(find.byKey(SperreKeys.dialog)))
                ?.settings
                .name,
            WeltNeutraleRouten.erwachsenensperre,
            reason: 'Auch die Sperre trägt einen weltneutralen Routennamen.',
          );
          await bestaetigeErwachsenenSperre(tester);
          expect(find.byType(ElternBereichSheet), findsOneWidget);
          await merkeTopRoute();
          await tester.tapAt(const Offset(30, 40));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(
            geseheneRouten,
            containsAll(<String>[
              WeltNeutraleRouten.schatzsuche,
              WeltNeutraleRouten.markt,
              WeltNeutraleRouten.duell,
              WeltNeutraleRouten.ligen,
              WeltNeutraleRouten.elternbereich,
            ]),
            reason:
                'Alle geöffneten Routen tragen explizite weltneutrale Namen '
                '(gesehen: $geseheneRouten).',
          );
          for (final route in geseheneRouten) {
            final klein = route.toLowerCase();
            for (final wort in verboteneDatenschutzBegriffe) {
              expect(
                klein,
                isNot(contains(wort)),
                reason: 'Route „$route“ darf keinen Hinweis „$wort“ enthalten.',
              );
            }
          }

          // 3. Fehlerbericht mit echten Navigations-Breadcrumbs plus
          //    injizierten Welt-/Geschlechts-Tags, Kontexten, Extra,
          //    Breadcrumbs und Transaktion über den echten SentryClient senden.
          final kontexte = Contexts(
            device: SentryDevice.fromJson(<String, dynamic>{
              'model': 'Fire HD 10',
              'id': 'install-uuid-muss-weg',
            }),
          );
          kontexte['sticker_welt'] = <String, dynamic>{
            'welt': 'prinzessinnen',
          };
          kontexte['kind'] = <String, dynamic>{
            'geschlecht': 'maedchen',
            'gender': 'female',
          };

          final event = SentryEvent(
            message: SentryMessage(
              'Absturz in der Prinzessinnen-Welt für Mädchen (Fahrzeuge/Junge)',
              template: 'Absturz beim Laden für %s (%s)',
              params: <dynamic>['prinzessinnen', 'maedchen'],
            ),
            level: SentryLevel.error,
            transaction: '/prinzessinnen/stickerbuch',
            culprit: 'prinzessinnen_speichern',
            fingerprint: <String>['spiel-fehler', 'fahrzeuge', 'gender'],
            tags: <String, String>{
              'event.origin': 'flutter',
              'welt': 'prinzessinnen',
              'sticker_welt': 'fahrzeuge',
              'geschlecht': 'mädchen',
              'gender': 'girl',
            },
            // ignore: deprecated_member_use
            extra: <String, dynamic>{
              'welt': 'fahrzeuge',
              'geschlecht': 'junge',
              'auswahl': 'prinzessinnen',
            },
            contexts: kontexte,
            breadcrumbs: <Breadcrumb>[
              for (final route in geseheneRouten)
                Breadcrumb(
                  category: 'navigation',
                  type: 'navigation',
                  message: route,
                ),
              Breadcrumb(
                category: 'navigation',
                type: 'navigation',
                message: '/fahrzeuge/stickerbuch',
              ),
              Breadcrumb(
                category: 'ui.click',
                message: 'Mädchen – Prinzessinnen-Welt',
              ),
              Breadcrumb(
                category: 'error',
                message: 'Welt-Wahl fehlgeschlagen',
                data: <String, dynamic>{'welt': 'prinzessinnen'},
              ),
            ],
          );

          await client.captureEvent(event);

          expect(transport.envelopes, hasLength(1));
          final eventItem = transport.envelopes.single.items.singleWhere(
            (i) => i.header.type == 'event',
          );
          final rohJson = utf8.decode(await eventItem.dataFactory());
          final kleinJson = rohJson.toLowerCase();

          for (final verboten in verboteneDatenschutzBegriffe) {
            expect(
              kleinJson,
              isNot(contains(verboten)),
              reason:
                  'Abgefangener Fehlerbericht darf keinen Hinweis „$verboten“ '
                  'enthalten.\nPayload: $rohJson',
            );
          }

          // Technische Daten und weltneutrale Routen bleiben intakt.
          final payload = jsonDecode(rohJson) as Map<String, dynamic>;
          expect(payload['environment'], 'produktion');
          expect(payload['extra'], isNull);
          expect(payload['transaction'], isNull);
          expect(
            ((payload['contexts'] as Map<String, dynamic>)['device']
                as Map<String, dynamic>)['model'],
            'Fire HD 10',
          );
          expect(Sentry.isEnabled, isFalse);
        },
        timeout: const Timeout(Duration(minutes: 3)),
      );

      test(
        'AP1-4b: Schlägt das lokale Speichern der Weltwahl (SQLite-Fehler in '
        'DriftStickerWeltStore.write) fehl, darf der abgefangene Fehlerbericht '
        'über die Fehlerbericht-Schicht weder gewählte Welt noch Geschlecht '
        'enthalten',
        () async {
          final starter = _AufzeichnenderSentryStarter();
          await app_start.starteApp(
            dsn: dummyDsn,
            umgebung: 'produktion',
            releaseBuild: true,
            sentryStarter: starter.start,
            nativBereinigen: () async {},
            appStarten: () async {},
          );
          final optionen = starter.optionen!;
          final transport = _TestTransport();
          optionen.transport = transport;
          final client = SentryClient(optionen);

          final ordner = Directory.systemTemp.createTempSync(
            'wizzydo_ap38_ap1_4b_',
          );
          addTearDown(() => ordner.deleteSync(recursive: true));
          final dbDatei = File(
            '${ordner.path}/${DriftProgressStore.dateiName}',
          );

          // Echte SQLite-DB mit Schreibfehler auf welt_wahl (z. B. Trigger
          // simuliert I/O- bzw. Schreibverweigerung).
          final initDb = FortschrittDb.datei(dbDatei);
          await initDb.leseUserVersion();
          await initDb.customStatement('''
            CREATE TRIGGER blockiere_welt_wahl
            BEFORE INSERT ON welt_wahl
            BEGIN
              SELECT RAISE(ABORT, 'Speicher voll');
            END;
          ''');
          await initDb.close();

          final gemeldet = <(Object, StackTrace)>[];
          final store = DriftStickerWeltStore.datei(
            dbDatei,
            fehlerMelder: (fehler, stack) => gemeldet.add((fehler, stack)),
          );
          addTearDown(store.schliessen);

          await store.write(StickerWelt.prinzessinnen);
          await store.write(StickerWelt.fahrzeuge);

          expect(
            gemeldet,
            hasLength(2),
            reason: 'Beide Schreibfehler werden an den Fehlermelder gereicht.',
          );

          for (final (fehler, stack) in gemeldet) {
            await client.captureException(fehler, stackTrace: stack);
          }

          expect(transport.envelopes, hasLength(2));
          for (final envelope in transport.envelopes) {
            final item = envelope.items.singleWhere(
              (i) => i.header.type == 'event',
            );
            final rohJson = utf8.decode(await item.dataFactory());
            final kleinJson = rohJson.toLowerCase();
            for (final verboten in verboteneWeltUndGeschlechtsBegriffe) {
              expect(
                kleinJson,
                isNot(contains(verboten)),
                reason:
                    'Auch ein SQLite-Schreibfehler beim Speichern der Wahl '
                    'darf im Sentry-Fehlerbericht keinen Hinweis „$verboten“ '
                    'übermitteln!\nPayload: $rohJson',
              );
            }
          }
          expect(Sentry.isEnabled, isFalse);
        },
      );

      testWidgets(
        'AP1-4c: Wirft die Sprachausgabe beim Vorlesen der Frage oder '
        'Bestätigung (Prinzessinnen / Fahrzeuge) eine PlatformException mit '
        'dem gesprochenen Text, bleibt der abgefangene Sentry-Fehlerbericht '
        'frei von gewählter Welt und Geschlecht',
        (tester) async {
          final starter = _AufzeichnenderSentryStarter();
          await tester.runAsync(
            () => app_start.starteApp(
              dsn: dummyDsn,
              umgebung: 'produktion',
              releaseBuild: true,
              sentryStarter: starter.start,
              nativBereinigen: () async {},
              appStarten: () async {},
            ),
          );
          final optionen = starter.optionen!;
          final transport = _TestTransport();
          optionen.transport = transport;
          final client = SentryClient(optionen);

          const kanal = MethodChannel('flutter_tts');
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            kanal,
            (call) async {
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
                case 'speak':
                  throw PlatformException(
                    code: 'tts_error',
                    message: 'speak failed: ${call.arguments}',
                  );
                default:
                  return 1;
              }
            },
          );
          addTearDown(() {
            tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
              kanal,
              null,
            );
          });

          final gemeldet = <(Object, StackTrace)>[];
          for (final welt in StickerWelt.values) {
            stelleGroesseEin(tester, hochGross);
            await tester.pumpWidget(
              LernolinoApp(
                key: UniqueKey(),
                soundBackend: RecordingSoundBackend(),
                presetStore: InMemoryAudioPresetStore(),
                stickerWeltStore: InMemoryStickerWeltStore(),
                vorleser: GeraeteVorleser(
                  fehlerMelder: (fehler, stack) => gemeldet.add((fehler, stack)),
                ),
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 300));
            expect(find.byType(WeltwahlScreen).hitTestable(), findsOneWidget);

            await tester.tap(
              find.byKey(WeltwahlKeys.karteTouch(welt)).hitTestable(),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 1200));
            await tester.pump();
            expect(find.byType(WeltwahlScreen), findsNothing);
            erwarteHomeScreen(tester);
          }

          // Frage + Bestätigung je Welt -> mindestens 4 gemeldete TTS-Fehler.
          expect(
            gemeldet.length,
            greaterThanOrEqualTo(4),
            reason:
                'TTS-Fehler bei Frage und Bestätigung beider Welten müssen '
                'gemeldet und geprüft werden (erfasst: ${gemeldet.length}).',
          );

          for (final (fehler, stack) in gemeldet) {
            await client.captureException(fehler, stackTrace: stack);
          }

          expect(transport.envelopes, hasLength(gemeldet.length));
          for (final envelope in transport.envelopes) {
            final item = envelope.items.singleWhere(
              (i) => i.header.type == 'event',
            );
            final rohJson = utf8.decode(await item.dataFactory());
            final kleinJson = rohJson.toLowerCase();
            for (final verboten in verboteneWeltUndGeschlechtsBegriffe) {
              expect(
                kleinJson,
                isNot(contains(verboten)),
                reason:
                    'Ein TTS-Fehler beim Sprechen von Frage oder Bestätigung '
                    'darf im Sentry-Fehlerbericht keinen Hinweis „$verboten“ '
                    'übermitteln!\nPayload: $rohJson',
              );
            }
          }
          expect(Sentry.isEnabled, isFalse);
        },
        timeout: const Timeout(Duration(minutes: 3)),
      );
    },
  );

  // ---- Kriterium 5: Design-Regeln & Offline -------------------------------

  group(
    'AP1-5: Der Auswahlbildschirm hält die bestehenden Design-Regeln ein '
    '(Touch-Ziele, keine Überlappungen) und funktioniert ohne '
    'Internetverbindung',
    () {
      for (final (name, groesse, querformat) in alleGeraete) {
        testWidgets(
          'AP1-5a ($name dp): Touch-Ziele ≥ 72 dp, vollständig im Viewport, '
          'keine Überlappungen (auch während der 1,08×-Bestätigung), '
          'Mindestabstand ≥ 24 dp, kein Überlauf',
          (tester) async {
            stelleGroesseEin(tester, groesse);
            await tester.pumpWidget(
              LernolinoApp(
                soundBackend: RecordingSoundBackend(),
                presetStore: InMemoryAudioPresetStore(),
                stickerWeltStore: InMemoryStickerWeltStore(),
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 300));
            await dekodiereBilder(tester);

            expect(
              tester.takeException(),
              isNull,
              reason: '$name: Kein Layout-Überlauf.',
            );
            expect(find.byType(WeltwahlScreen).hitTestable(), findsOneWidget);
            erwarteKeinenLesetextAufWeltwahl(tester, 'Design ($name)');

            if (querformat) {
              final fotoNummer = name == '1280x800' ? '06' : '07';
              await foto(tester, 'ap1-$fotoNummer-weltwahl-$name');
            }

            // Alle interaktiven Touch-Ziele (touch-*) auf dem Auswahlbildschirm.
            final prinz = tester.getRect(
              find.byKey(WeltwahlKeys.karteTouch(StickerWelt.prinzessinnen)),
            );
            final polizei = tester.getRect(
              find.byKey(WeltwahlKeys.karteTouch(StickerWelt.fahrzeuge)),
            );
            final speaker = tester.getRect(
              find.byKey(WeltwahlKeys.lautsprecher),
            );

            for (final (bezeichnung, rect) in <(String, Rect)>[
              ('Mädchen-Karte', prinz),
              ('Jungen-Karte', polizei),
              ('Lautsprecher-Knopf', speaker),
            ]) {
              expect(
                rect.width,
                greaterThanOrEqualTo(BilderbuchMasse.touchMin),
                reason: '$name: $bezeichnung Breite ≥ 72 dp (war ${rect.width}).',
              );
              expect(
                rect.height,
                greaterThanOrEqualTo(BilderbuchMasse.touchMin),
                reason: '$name: $bezeichnung Höhe ≥ 72 dp (war ${rect.height}).',
              );
              expect(
                rect.left,
                greaterThanOrEqualTo(0),
                reason: '$name: $bezeichnung ragt links nicht heraus.',
              );
              expect(
                rect.top,
                greaterThanOrEqualTo(0),
                reason: '$name: $bezeichnung ragt oben nicht heraus.',
              );
              expect(
                rect.right,
                lessThanOrEqualTo(groesse.width + 0.5),
                reason: '$name: $bezeichnung ragt rechts nicht heraus.',
              );
              expect(
                rect.bottom,
                lessThanOrEqualTo(groesse.height + 0.5),
                reason: '$name: $bezeichnung ragt unten nicht heraus.',
              );
            }

            // Paarweise keine Überlappungen.
            expect(
              prinz.overlaps(polizei),
              isFalse,
              reason: '$name: Bildkarten dürfen nicht überlappen.',
            );
            expect(
              prinz.overlaps(speaker),
              isFalse,
              reason: '$name: Mädchen-Karte und Lautsprecher überlappen nicht.',
            );
            expect(
              polizei.overlaps(speaker),
              isFalse,
              reason: '$name: Jungen-Karte und Lautsprecher überlappen nicht.',
            );

            // Anordnung & Abstand ≥ 24 dp (Querformat nebeneinander: links
            // Prinzessin, rechts Polizei; Hochformat untereinander).
            if (querformat) {
              expect(
                polizei.left - prinz.right,
                greaterThanOrEqualTo(24.0 - 0.5),
                reason:
                    '$name: Querformat – Prinzessin links, Polizei rechts, '
                    'Abstand ≥ 24 dp.',
              );
            } else {
              expect(
                polizei.top - prinz.bottom,
                greaterThanOrEqualTo(24.0 - 0.5),
                reason:
                    '$name: Hochformat – Prinzessin oben, Polizei unten, '
                    'Abstand ≥ 24 dp.',
              );
            }

            // Auch nach dem Antippen (Karte skaliert auf 1,08) keine
            // Überlappung und kein Überlauf.
            await tester.tap(
              find
                  .byKey(WeltwahlKeys.karteTouch(StickerWelt.prinzessinnen))
                  .hitTestable(),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 200));
            expect(
              tester.takeException(),
              isNull,
              reason: '$name: Kein Überlauf während der Bestätigung.',
            );
            final prinzSkaliert = tester.getRect(
              find.byKey(WeltwahlKeys.karteTouch(StickerWelt.prinzessinnen)),
            );
            final polizeiNachTap = tester.getRect(
              find.byKey(WeltwahlKeys.karteTouch(StickerWelt.fahrzeuge)),
            );
            final speakerNachTap = tester.getRect(
              find.byKey(WeltwahlKeys.lautsprecher),
            );
            expect(
              prinzSkaliert.width,
              greaterThan(prinz.width),
              reason: '$name: Gewählte Karte skaliert sichtbar hoch (1,08×).',
            );
            expect(
              prinzSkaliert.left,
              greaterThanOrEqualTo(0),
              reason: '$name: Skalierte Karte ragt links nicht heraus.',
            );
            expect(
              prinzSkaliert.top,
              greaterThanOrEqualTo(0),
              reason: '$name: Skalierte Karte ragt oben nicht heraus.',
            );
            expect(
              prinzSkaliert.right,
              lessThanOrEqualTo(groesse.width + 0.5),
              reason: '$name: Skalierte Karte ragt rechts nicht heraus.',
            );
            expect(
              prinzSkaliert.bottom,
              lessThanOrEqualTo(groesse.height + 0.5),
              reason: '$name: Skalierte Karte ragt unten nicht heraus.',
            );
            expect(
              prinzSkaliert.overlaps(polizeiNachTap),
              isFalse,
              reason:
                  '$name: Karten dürfen auch bei 1,08×-Skalierung nicht '
                  'überlappen.',
            );
            expect(
              prinzSkaliert.overlaps(speakerNachTap),
              isFalse,
              reason:
                  '$name: Skalierte Karte darf den Lautsprecher nicht '
                  'überlappen.',
            );
          },
          timeout: const Timeout(Duration(minutes: 3)),
        );
      }

      testWidgets(
        'AP1-5b: Komplett offline (strikt gesperrter HTTP-Verkehr) – erster '
        'Start mit Offline-Stimme und ohne installierte deutsche Stimme läuft '
        'fehlerfrei und speichert die Wahl lokal',
        (tester) async {
          await HttpOverrides.runZoned(() async {
            final ordner = Directory.systemTemp.createTempSync(
              'wizzydo_ap38_ap1_5b_',
            );
            addTearDown(() => ordner.deleteSync(recursive: true));
            final dbDatei = File(
              '${ordner.path}/${DriftProgressStore.dateiName}',
            );

            // Fall 1: Nur Offline-Stimme wählen (Netzwerk-Stimme ignorieren).
            final ttsMitStimme = richteTtsKanalEin(
              tester,
              stimmen: <Map<String, String>>[
                <String, String>{
                  'name': 'de-de-network',
                  'locale': 'de-DE',
                  'network_required': '1',
                },
                <String, String>{
                  'name': 'de-de-local',
                  'locale': 'de-DE',
                  'network_required': '0',
                },
              ],
            );
            await starteEchteAppAufDatei(
              tester,
              dbDatei: dbDatei,
              groesse: hochGross,
              vorleser: GeraeteVorleser(fehlerMelder: (_, _) {}),
            );
            for (
              var i = 0;
              i < 20 && gesprocheneTexte(ttsMitStimme).isEmpty;
              i++
            ) {
              await tester.pump(const Duration(milliseconds: 50));
            }
            expect(
              ttsMitStimme.singleWhere((c) => c.method == 'setVoice').arguments,
              <String, String>{'name': 'de-de-local', 'locale': 'de-DE'},
              reason: 'Offline darf keine Netzwerk-Stimme gewählt werden.',
            );
            expect(find.byType(WeltwahlScreen).hitTestable(), findsOneWidget);

            // Fall 2: Gerät ganz ohne deutsche Stimme – bleibt offline
            // bedienbar, Wahl wird gespeichert und öffnet den Home-Screen.
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            final dbDateiOhneStimme = File(
              '${ordner.path}/ohne_stimme_${DriftProgressStore.dateiName}',
            );
            final ttsOhneStimme = richteTtsKanalEin(
              tester,
              deutschVerfuegbar: false,
              stimmen: const <Map<String, String>>[],
            );
            final start2 = await starteEchteAppAufDatei(
              tester,
              dbDatei: dbDateiOhneStimme,
              groesse: hochGross,
              vorleser: GeraeteVorleser(fehlerMelder: (_, _) {}),
            );
            await tester.pump(const Duration(milliseconds: 200));
            expect(find.byType(WeltwahlScreen).hitTestable(), findsOneWidget);
            expect(gesprocheneTexte(ttsOhneStimme), isEmpty);

            await tester.tap(
              find
                  .byKey(WeltwahlKeys.karteTouch(StickerWelt.fahrzeuge))
                  .hitTestable(),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 1200));
            await tester.pump();
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 100)),
            );

            expect(find.byType(WeltwahlScreen), findsNothing);
            erwarteHomeScreen(tester);
            expect(tester.takeException(), isNull);
            await start2.progressStore.schliessen();
          }, createHttpClient: (_) => throw StateError('Offline-Verstoß: HTTP'));
        },
        timeout: const Timeout(Duration(minutes: 3)),
      );
    },
  );
}

/// Erzeugt eine echte Schema-v1-Datenbank (ohne Tabelle `welt_wahl`), wie ein
/// bestehender Spielstand vor Issue #38 sie auf dem Gerät hat.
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
    db.execute(
      "INSERT INTO sticker (kind_id, bereich, anzahl) VALUES (1, 'puzzle', $solvedPuzzles);",
    );
    db.execute(
      "INSERT INTO sticker (kind_id, bereich, anzahl) VALUES (1, 'schatz', $schatzSticker);",
    );
    db.execute(
      "INSERT INTO sticker (kind_id, bereich, anzahl) VALUES (1, 'markt', $marktSticker);",
    );
    db.execute(
      "INSERT INTO ligen (kind_id, liga_index, name, siege) VALUES (1, 1, 'bronze', 1);",
    );
    const namen = <String>['holz', 'bronze', 'silber', 'gold'];
    for (var i = 0; i < duellUrkunden; i++) {
      db.execute(
        "INSERT INTO urkunden (kind_id, typ) VALUES (1, '${namen[i]}');",
      );
    }
    db.execute(
      "INSERT INTO lernstand (kind_id, bereich, stufe, fenster) VALUES (1, 'mathe', $klasse, '1101');",
    );
  } finally {
    db.close();
  }
}

class _AufzeichnenderSentryStarter {
  SentryFlutterOptions? optionen;

  Future<void> start(
    FlutterOptionsConfiguration optionsConfiguration, {
    AppRunner? appRunner,
  }) async {
    final neueOptionen = SentryFlutterOptions();
    await optionsConfiguration(neueOptionen);
    optionen = neueOptionen;
    await appRunner?.call();
  }
}

class _TestTransport implements Transport {
  final List<SentryEnvelope> envelopes = <SentryEnvelope>[];

  @override
  Future<SentryId?> send(SentryEnvelope envelope) async {
    envelopes.add(envelope);
    return envelope.header.eventId;
  }
}
