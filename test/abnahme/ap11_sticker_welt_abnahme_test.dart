import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/data/welt_wahl.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/games/schatzsuche/welt.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatzsuche_screen.dart';
import 'package:lernolino/ui/sticker/sticker_katalog.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/welten/sticker_katalog.dart' as welten;

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'ap9_rundenende_helfer.dart' hide bildschirmfoto;

/// Abnahme AP11 – Sticker-Welt im Eltern-Bereich und in den Spielen (UI-Upgrade,
/// angepasst auf Issue #38 AP1: Erststart über `WeltwahlScreen` ohne Lesetext
/// und produktive SQLite-Speicherung `DriftStickerWeltStore` in `fortschritt.db`).
///
/// Der frühere Erststart-Screen `12_sticker_welten` samt seiner Goldens
/// (`AP11-1a`, `AP11-1b`, `AP11-3`) ist durch Issue #38 AP1 abgelöst und wird
/// in `ap38_ap1_weltwahl_abnahme_test.dart` abgenommen. Hier bleibt der
/// vollständige Ablauf über Schatzsuche, Stickerbuch, Eltern-Bereich-Wechsel
/// und Neustart erhalten.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const kleinGeraet = Size(600, 960);
  const grossGeraet = Size(800, 1280);
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Seed der Schatzsuche (wie AP9): Die Aufgaben der Runde stehen fest.
  const schatzSeed = 42;

  late RecordingSoundBackend backend;
  late InMemoryAudioPresetStore presetStore;

  setUp(() {
    backend = RecordingSoundBackend();
    presetStore = InMemoryAudioPresetStore();
  });

  Finder auswahl() => find.byType(WeltwahlScreen);
  Finder karteTouch(StickerWelt welt) =>
      find.byKey(WeltwahlKeys.karteTouch(welt));

  Finder sheet() => find.byType(ElternBereichSheet);
  Finder inSheet(Finder matching) =>
      find.descendant(of: sheet(), matching: matching);
  Finder elternWeltTouch(StickerWelt welt) =>
      find.byKey(touchKey('eltern-welt-${welt.schluessel}'));
  Finder elternWeltKarte(StickerWelt welt) => find.ancestor(
    of: elternWeltTouch(welt),
    matching: find.byType(ElternWeltKarte),
  );

  Finder schatzScreen() => find.byType(SchatzsucheScreen);
  Finder imSchatz(Finder matching) =>
      find.descendant(of: schatzScreen(), matching: matching);
  Finder buchSeite() => find.byKey(StickerbuchScreen.seiteKey);

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße mit
  /// der Ablage [store] der Sticker-Welt (frisch = erster Start).
  Future<ProgressController> starteApp(
    WidgetTester tester,
    Size groesse, {
    required StickerWeltStore store,
    ProgressController? fortschritt,
    Key? schluessel,
  }) async {
    stelleGroesseEin(tester, groesse);
    final controller = fortschritt ?? ProgressController();
    if (fortschritt == null) addTearDown(controller.dispose);
    await tester.pumpWidget(
      LernolinoApp(
        key: schluessel,
        soundBackend: backend,
        presetStore: presetStore,
        progressController: controller,
        stickerWeltStore: store,
        schatzSeed: schatzSeed,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await dekodiereBilder(tester);
    return controller;
  }

  /// Startet die App mit der echten SQLite-Ablage (`fortschritt.db`, Tabelle
  /// `welt_wahl`, wie in `main.dart`) und wartet, bis die Ablage gelesen ist.
  Future<({ProgressController fortschritt, DriftStickerWeltStore weltStore})>
  starteMitSqliteAblage(
    WidgetTester tester,
    Size groesse,
    File dbDatei, {
    ProgressController? fortschritt,
  }) async {
    stelleGroesseEin(tester, groesse);
    final controller = fortschritt ?? ProgressController();
    if (fortschritt == null) addTearDown(controller.dispose);
    final weltStore = DriftStickerWeltStore.datei(dbDatei);
    addTearDown(weltStore.schliessen);
    await tester.pumpWidget(
      LernolinoApp(
        key: UniqueKey(),
        soundBackend: backend,
        presetStore: presetStore,
        progressController: controller,
        stickerWeltStore: weltStore,
        schatzSeed: schatzSeed,
      ),
    );
    await tester.pump();
    for (var i = 0; i < 40; i++) {
      if (auswahl().hitTestable().evaluate().isNotEmpty) break;
      if (find.byKey(homePuzzle).hitTestable().evaluate().isNotEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 400));
    await dekodiereBilder(tester);
    return (fortschritt: controller, weltStore: weltStore);
  }

  /// Erster Start: frische Ablage – die Weltwahl ohne Lesetext erscheint über
  /// dem Home.
  Future<ProgressController> ersterStart(
    WidgetTester tester,
    Size groesse,
    StickerWeltStore store,
  ) async {
    final controller = await starteApp(tester, groesse, store: store);
    expect(
      auswahl().hitTestable(),
      findsOneWidget,
      reason: 'Beim ersten Start erscheint WeltwahlScreen vor dem Home.',
    );
    expect(find.byType(HomeScreen), findsOneWidget, reason: 'Home dahinter');
    expect(
      find.byKey(homePuzzle).hitTestable(),
      findsNothing,
      reason: 'Der Home ist verdeckt, solange nichts gewählt ist.',
    );
    await dekodiereBilder(tester);
    return controller;
  }

  /// Wählt [welt] auf der Weltwahl wie ein Kind: Tipp auf die Bildkarte, kurze
  /// Bestätigungs-Blende (≤ 1,2 s) abwarten → Home ist frei.
  Future<void> waehleWelt(WidgetTester tester, StickerWelt welt) async {
    await tester.tap(karteTouch(welt).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump();
    expect(
      auswahl(),
      findsNothing,
      reason: 'Nach der Bestätigung verschwindet WeltwahlScreen.',
    );
    erwarteHomeScreen(tester);
    expect(
      find.byKey(homePuzzle).hitTestable(),
      findsOneWidget,
      reason: 'Nach der Wahl ist der Home bedienbar.',
    );
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> bildschirmfoto(WidgetTester tester, String name) async {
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

  // ---- Schatzsuche: der Weg eines Kindes (wie AP9) ------------------------

  final rechenMuster = RegExp(r'^(\d+)\s*([+−])\s*(\d+)$');

  SchatzRunde schatzRundeVon(WidgetTester tester) =>
      (tester
                  .widget<GameWidget>(
                    imSchatz(find.byWidgetPredicate((w) => w is GameWidget)),
                  )
                  .game!
              as SchatzWelt)
          .runde;

  String zauberspruchVon(WidgetTester tester) => tester
      .widget<Text>(
        find.descendant(
          of: imSchatz(find.byKey(SchatzKeys.zauberspruch)),
          matching: find.byType(Text),
        ),
      )
      .data!;

  Finder kristallTouch(int i) =>
      imSchatz(find.byKey(ValueKey<String>('touch-antwort-$i')));

  Future<void> warteBisKristalleGreifbar(WidgetTester tester) async {
    for (
      var i = 0;
      i < 30 && kristallTouch(0).hitTestable().evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      kristallTouch(0).hitTestable(),
      findsOneWidget,
      reason: 'Der erste Antwort-Kristall ist greifbar.',
    );
  }

  Future<void> oeffneSchatzsuche(WidgetTester tester) async {
    expect(
      find.byKey(homeSchatzsuche).hitTestable(),
      findsOneWidget,
      reason:
          'Zum Schatzsuchen muss der Home mit der Karte „Schatzsuche“ sichtbar sein.',
    );
    await tester.tap(find.byKey(homeSchatzsuche).hitTestable());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      schatzScreen().hitTestable(),
      findsOneWidget,
      reason: 'Die Karte „Schatzsuche“ öffnet die Schatzsuche.',
    );
    await warteBisKristalleGreifbar(tester);
    await dekodiereBilder(tester);
  }

  Future<void> loeseSchatzStation(WidgetTester tester) async {
    final text = zauberspruchVon(tester);
    final runde = schatzRundeVon(tester);
    final match = rechenMuster.firstMatch(text);
    final antwort = match == null
        ? runde.aufgabe!.antwort
        : (match.group(2) == '+'
              ? int.parse(match.group(1)!) + int.parse(match.group(3)!)
              : int.parse(match.group(1)!) - int.parse(match.group(3)!));
    final index = runde.aufgabe!.optionen.indexOf(antwort);
    expect(
      index,
      greaterThanOrEqualTo(0),
      reason: 'Das Ergebnis $antwort steht auf einem Kristall.',
    );
    await tester.tap(kristallTouch(index).hitTestable());
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  Future<void> spieleSchatzrunde(WidgetTester tester) async {
    var schutz = 0;
    while (ap9RundenEnde().evaluate().isEmpty) {
      if (imSchatz(find.byKey(SchatzKeys.zauberspruch)).evaluate().isNotEmpty) {
        await loeseSchatzStation(tester);
      } else {
        await tester.pump(const Duration(milliseconds: 500));
      }
      if (++schutz > 40) fail('Die Schatzsuche kommt nicht zum Rundenende.');
    }
    expect(
      ap9RundenEnde().hitTestable(),
      findsOneWidget,
      reason: 'Rundenende nach der letzten Truhe',
    );
    await tester.pump(const Duration(milliseconds: 1600));
    await rundenEndeZurRuhe(tester);
  }

  Future<void> pruefeStickerImRundenEnde(
    WidgetTester tester,
    StickerWelt welt,
    String name,
  ) async {
    final nameText = imRundenEnde(ap9Key('schatz-sticker-name'));
    expect(nameText, findsOneWidget);
    expect(
      tester.widget<Text>(nameText).data,
      name,
      reason: '„Neuer Sticker“: $name',
    );
    expect(imRundenEnde(find.text('Neuer Sticker')), findsOneWidget);
    final karteContainer = find
        .ancestor(of: nameText, matching: find.byType(Container))
        .first;
    final gezeigt = tester
        .widgetList<Image>(
          find.descendant(of: karteContainer, matching: find.byType(Image)),
        )
        .map(assetVon)
        .whereType<String>()
        .toList();
    expect(gezeigt, isNotEmpty, reason: 'Die Sticker-Karte zeigt eine Grafik');
    for (final asset in gezeigt) {
      expect(
        welt.sticker,
        contains(asset),
        reason:
            'Der neue Sticker „$name“ ist ein Sticker der Welt ${welt.titel}: $asset',
      );
    }
    // Issue #4: Neben dem Namen steht genau die Grafik des Motivs, das so
    // heißt – Name und Bild bezeichnen dasselbe Motiv der Welt.
    final motiv = welten.StickerKatalog.motiveFuer(
      welt,
    ).where((m) => m.name == name).toList();
    expect(motiv, hasLength(1), reason: '${welt.titel}: Ein Motiv heißt „$name“');
    expect(
      gezeigt,
      <String>[motiv.single.assetPfad],
      reason:
          'Der neue Sticker „$name“ zeigt die Grafik dieses Motivs '
          '(${motiv.single.assetPfad}), nicht die eines anderen',
    );
    final andere = StickerWelt.values.firstWhere((x) => x != welt);
    for (final asset in andere.sticker) {
      expect(
        gezeigt,
        isNot(contains(asset)),
        reason: 'Kein Sticker „$asset“ der Welt ${andere.titel}',
      );
    }
  }

  Future<void> oeffneWeltBuch(WidgetTester tester) async {
    expect(
      find.byKey(navBuch).hitTestable(),
      findsOneWidget,
      reason: 'Reiter „Stickerbuch“ der unteren Navigation',
    );
    await tester.tap(find.byKey(navBuch).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await dekodiereBilder(tester);
    expect(
      find.byKey(StickerbuchKeys.raster).hitTestable(),
      findsOneWidget,
      reason: 'Das 15-Slot-Welt-Stickerbuch ist geöffnet.',
    );
  }

  List<String> slotBilder(WidgetTester tester, int slotIndex) => tester
      .widgetList<Image>(
        find.descendant(
          of: find.byKey(StickerbuchKeys.slot(slotIndex)),
          matching: find.byType(Image),
        ),
      )
      .map(assetVon)
      .whereType<String>()
      .toList();

  List<String> buchSticker(WidgetTester tester) => tester
      .widgetList<Image>(
        find.descendant(of: buchSeite(), matching: find.byType(Image)),
      )
      .map(assetVon)
      .whereType<String>()
      .where((a) => a.startsWith('assets/ui/sticker_'))
      .toList();

  Future<void> pruefeBuchSticker(
    WidgetTester tester,
    StickerWelt welt,
    String was,
  ) async {
    final gezeigt = buchSticker(tester);
    expect(
      gezeigt,
      isNotEmpty,
      reason: '$was: Das Stickerbuch zeigt einen Sticker',
    );
    for (final asset in gezeigt) {
      expect(
        welt.sticker,
        contains(asset),
        reason: '$was: $asset gehört zur Welt ${welt.titel}',
      );
    }
    final andere = StickerWelt.values.firstWhere((x) => x != welt);
    for (final asset in andere.sticker) {
      expect(
        gezeigt,
        isNot(contains(asset)),
        reason: '$was: kein Sticker „$asset“ der Welt ${andere.titel}',
      );
    }
  }

  /// Öffnet den Eltern-Bereich wie ein Elternteil: langes Drücken auf den
  /// Lautsprecher öffnet seit Issue #85 AP2 zuerst die Erwachsenen-Sperre;
  /// nach bestandener Sperre fährt das Sheet hoch.
  Future<void> oeffneElternbereich(WidgetTester tester) async {
    expect(
      sheet(),
      findsNothing,
      reason: 'Vor dem langen Drücken ist kein Eltern-Sheet offen.',
    );
    await tester.longPress(find.byKey(tonKnopf).hitTestable());
    await bestaetigeErwachsenenSperre(tester);
    expect(
      sheet(),
      findsOneWidget,
      reason:
          'Langes Drücken auf den Lautsprecher öffnet nach bestandener '
          'Erwachsenen-Sperre den Eltern-Bereich.',
    );
    await dekodiereBilder(tester);
  }

  Future<void> schliesseElternbereich(WidgetTester tester) async {
    await tester.tapAt(const Offset(30, 40));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      sheet(),
      findsNothing,
      reason: 'Tipp neben das Sheet schließt den Eltern-Bereich.',
    );
  }

  void pruefeElternWelten(
    WidgetTester tester,
    String wann,
    StickerWelt gewaehlt,
  ) {
    expect(
      inSheet(find.text('Sticker-Welt')),
      findsOneWidget,
      reason: '$wann: Abschnitt „Sticker-Welt“',
    );
    for (final welt in StickerWelt.values) {
      final karteW = elternWeltKarte(welt);
      expect(karteW, findsOneWidget, reason: '$wann: Welt-Karte ${welt.titel}');
      expect(
        tester.widget<ElternWeltKarte>(karteW).ausgewaehlt,
        welt == gewaehlt,
        reason:
            '$wann: ${welt.titel} ${welt == gewaehlt ? 'trägt' : 'trägt keinen'} Ring',
      );
      pruefeZiel(
        tester,
        elternWeltTouch(welt),
        wann,
        'touch-eltern-welt-${welt.schluessel}',
      );
      final deko =
          (tester
                      .widget<Container>(
                        find
                            .descendant(
                              of: karteW,
                              matching: find.byType(Container),
                            )
                            .first,
                      )
                      .decoration
                  as BoxDecoration)
              .boxShadow;
      if (welt == gewaehlt) {
        expect(
          deko,
          anyElement(
            isA<BoxShadow>().having(
              (sh) => sh.spreadRadius,
              'spread',
              greaterThan(0),
            ),
          ),
          reason: '$wann: ${welt.titel} mit Ring',
        );
      } else {
        expect(
          deko ?? const <BoxShadow>[],
          isEmpty,
          reason: '$wann: ${welt.titel} ohne Ring',
        );
      }
    }
  }

  setUpAll(ladeBilderbuchSchriften);

  // ---- Kriterium 2: Im Eltern-Bereich ändern, Neustart, Sticker in den
  // Spielen -----------------------------------------------------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP11-2: Erster Start → „Prinzessinnen“ → Schatzsuche spielen → '
      'Rundenende zahlt „Froschkönig“ als Prinzessinnen-Sticker (Frosch, Slot 5) → '
      '„Fertig“ → 15-Slot-Stickerbuch zeigt Frosch in Slot 5 → Lautsprecher lange '
      'drücken → Eltern-Bereich: „Fahrzeuge“ antippen → Ring wechselt, '
      'Stickerbuch zeigt sofort Fahrzeug-Sticker → Neustart → keine Auswahl, '
      'Eltern-Bereich zeigt Fahrzeuge gewählt, Stickerbuch zeigt '
      'Fahrzeug-Sticker → nächste Schatzsuche zahlt „Schiff“ als '
      'Fahrzeug-Sticker (Slot 6) ($name dp, echte App)',
      (tester) async {
        final store = InMemoryStickerWeltStore();
        final fortschritt = await ersterStart(tester, groesse, store);

        // Kind wählt Prinzessinnen und spielt die Schatzsuche.
        await waehleWelt(tester, StickerWelt.prinzessinnen);
        await oeffneSchatzsuche(tester);
        await spieleSchatzrunde(tester);
        // Issue #4: Am Rundenende steht der Name des Motivs der Welt (Slot 5
        // der Prinzessinnen = Frosch → „Froschkönig“), nicht der alte
        // Spiel-Katalog-Name („Funkel-Juwel“).
        await pruefeStickerImRundenEnde(
          tester,
          StickerWelt.prinzessinnen,
          'Froschkönig',
        );
        expect(
          bilderImRundenEnde(BilderbuchAssets.stickerFrosch),
          findsOneWidget,
          reason:
              'Erster Schatz-Sticker in der Welt Prinzessinnen (Issue #38 AP2, '
              'Slot 5): Frosch',
        );
        if (name == '800x1280') {
          await bildschirmfoto(
            tester,
            'ap11-rundenende-sticker-prinzessinnen-$name',
          );
        }
        expect(
          fortschritt.state.schatzSticker,
          1,
          reason: 'Die Runde hat einen Schatz-Sticker eingebracht',
        );

        // „Fertig“ → Home → 15-Slot-Prinzessinnen-Stickerbuch (Slot 5 frei).
        await tester.tap(imRundenEnde(ap9Key('schatz-fertig')).hitTestable());
        await warteBisHome(tester, schatzScreen());
        await tester.tap(find.byKey(navBuch).hitTestable());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await dekodiereBilder(tester);
        expect(
          find.byKey(StickerbuchKeys.raster).hitTestable(),
          findsOneWidget,
          reason: 'Prinzessinnen-Welt zeigt das 15-Slot-Stickerbuch ohne Reiter.',
        );
        await pruefeBuchSticker(
          tester,
          StickerWelt.prinzessinnen,
          'Nach der Runde',
        );
        final slot5Bilder = tester
            .widgetList<Image>(
              find.descendant(
                of: find.byKey(StickerbuchKeys.slot(5)),
                matching: find.byType(Image),
              ),
            )
            .map(assetVon)
            .whereType<String>()
            .toList();
        expect(
          slot5Bilder,
          <String>[BilderbuchAssets.stickerFrosch],
          reason: 'Schatz-Sticker 1 liegt in Slot 5 als Frosch-Sticker.',
        );
        if (name == '800x1280') {
          await bildschirmfoto(
            tester,
            'ap11-stickerbuch-schaetze-prinzessinnen-$name',
          );
        }

        // Elternteil: Lautsprecher lange drücken → Eltern-Bereich.
        await oeffneElternbereich(tester);
        pruefeElternWelten(
          tester,
          'Eltern-Bereich vor der Änderung ($name)',
          StickerWelt.prinzessinnen,
        );
        if (name == '800x1280') {
          await bildschirmfoto(tester, 'ap11-eltern-welt-prinzessinnen-$name');
        }

        // „Fahrzeuge“ antippen: Ring wechselt, Wahl gespeichert.
        await tester.tap(elternWeltTouch(StickerWelt.fahrzeuge).hitTestable());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          store.sofort,
          StickerWelt.fahrzeuge,
          reason: 'Die neue Wahl ist dauerhaft gespeichert',
        );
        expect(await store.read(), StickerWelt.fahrzeuge);
        pruefeElternWelten(
          tester,
          'Eltern-Bereich nach der Änderung ($name)',
          StickerWelt.fahrzeuge,
        );
        expect(tester.takeException(), isNull);
        if (name == '800x1280') {
          await bildschirmfoto(tester, 'ap11-eltern-welt-fahrzeuge-$name');
        }

        // Schließen: Das offene 15-Slot-Stickerbuch wechselt sofort auf Fahrzeuge
        // (Slot 5 zeigt nun den Hubschrauber statt Frosch, kein 4-Reiter-Buch).
        await schliesseElternbereich(tester);
        await dekodiereBilder(tester);
        expect(
          find.byKey(StickerbuchKeys.raster).hitTestable(),
          findsOneWidget,
          reason: 'Fahrzeug-Welt zeigt das 15-Slot-Stickerbuch ohne Reiter.',
        );
        expect(find.text('Mein Stickerbuch'), findsNothing);
        await pruefeBuchSticker(
          tester,
          StickerWelt.fahrzeuge,
          'Nach der Änderung im Eltern-Bereich',
        );
        expect(
          slotBilder(tester, 5),
          <String>[BilderbuchAssets.stickerHubschrauber],
          reason:
              'Derselbe freigeschaltete Slot 5 zeigt nun den Fahrzeug-Sticker '
              'Hubschrauber.',
        );
        if (name == '800x1280') {
          await bildschirmfoto(
            tester,
            'ap11-stickerbuch-schaetze-fahrzeuge-$name',
          );
        }

        // Neustart (App schließen und öffnen): Wahl und Fortschritt bleiben,
        // keine Auswahl beim Start.
        await starteApp(
          tester,
          groesse,
          store: store,
          fortschritt: fortschritt,
          schluessel: UniqueKey(),
        );
        expect(
          auswahl(),
          findsNothing,
          reason: 'Die Wahl übersteht den Neustart – keine Auswahl beim Start.',
        );
        erwarteHomeScreen(tester);
        expect(
          fortschritt.state.schatzSticker,
          1,
          reason: 'Fortschritt erhalten',
        );

        await oeffneElternbereich(tester);
        pruefeElternWelten(
          tester,
          'Eltern-Bereich nach dem Neustart ($name)',
          StickerWelt.fahrzeuge,
        );
        expect(inSheet(find.text('Für Eltern')), findsOneWidget);
        await schliesseElternbereich(tester);

        // Stickerbuch zeigt nach dem Neustart Fahrzeug-Sticker (Slot 5 Hubschrauber).
        await oeffneWeltBuch(tester);
        await pruefeBuchSticker(
          tester,
          StickerWelt.fahrzeuge,
          'Nach dem Neustart',
        );
        expect(
          slotBilder(tester, 5),
          <String>[BilderbuchAssets.stickerHubschrauber],
        );

        // Zurück zum Home (Reiter „Spielen“) und die nächste Runde spielen:
        // Der neue Sticker ist ein Fahrzeug-Sticker – der zweite Schatz-Sticker
        // (Slot 6 der Fahrzeuge = Schiff → „Schiff“).
        await tester.tap(find.byKey(navSpielen).hitTestable());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        erwarteHomeScreen(tester);
        await oeffneSchatzsuche(tester);
        await spieleSchatzrunde(tester);
        await pruefeStickerImRundenEnde(
          tester,
          StickerWelt.fahrzeuge,
          'Schiff',
        );
        expect(
          bilderImRundenEnde(BilderbuchAssets.stickerEinhorn),
          findsNothing,
          reason: 'Kein Prinzessinnen-Sticker mehr in der Welt Fahrzeuge',
        );
        if (name == '800x1280') {
          await bildschirmfoto(
            tester,
            'ap11-rundenende-sticker-fahrzeuge-$name',
          );
        }
        expect(fortschritt.state.schatzSticker, 2);

        await tester.tap(imRundenEnde(ap9Key('schatz-fertig')).hitTestable());
        await warteBisHome(tester, schatzScreen());
        expect(tester.takeException(), isNull, reason: 'Kein Überlauf ($name)');
      },
      timeout: const Timeout(Duration(minutes: 9)),
    );
  }

  testWidgets(
    'AP11-2b: Erster Start mit der echten SQLite-Ablage (wie auf dem Gerät): '
    'Weltwahl erscheint → „Fahrzeuge“ antippen → welt_wahl speichert '
    'fahrzeuge, Home frei → Schatzsuche zahlt „Hubschrauber“ als Hubschrauber → '
    'Neustart mit neuem Store-Objekt: keine Auswahl, Eltern-Bereich zeigt '
    'Fahrzeuge mit Ring, Stickerbuch zeigt den Hubschrauber-Sticker (800x1280 dp, '
    'echte App)',
    (tester) async {
      final warnungVorher = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      addTearDown(
        () =>
            driftRuntimeOptions.dontWarnAboutMultipleDatabases = warnungVorher,
      );

      final ordner = Directory.systemTemp.createTempSync('wizzydo-ap11-');
      addTearDown(() => ordner.deleteSync(recursive: true));
      final dbDatei = File('${ordner.path}/${DriftProgressStore.dateiName}');

      // Erster Start: nichts gespeichert.
      final start1 = await starteMitSqliteAblage(tester, grossGeraet, dbDatei);
      expect(
        auswahl().hitTestable(),
        findsOneWidget,
        reason:
            'Erster Start: Die Weltwahl erscheint, sobald die Ablage gelesen '
            'ist.',
      );
      expect(find.byKey(homePuzzle).hitTestable(), findsNothing);

      // Kind wählt Fahrzeuge: die Wahl landet in SQLite.
      await waehleWelt(tester, StickerWelt.fahrzeuge);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      expect(await start1.weltStore.read(), StickerWelt.fahrzeuge);

      // Schatzsuche spielen: der erste Sticker ist ein Fahrzeug (Slot 5 =
      // Hubschrauber) – am Rundenende heißt er „Hubschrauber“ (Issue #4).
      await oeffneSchatzsuche(tester);
      await spieleSchatzrunde(tester);
      await pruefeStickerImRundenEnde(
        tester,
        StickerWelt.fahrzeuge,
        'Hubschrauber',
      );
      expect(
        bilderImRundenEnde(BilderbuchAssets.stickerHubschrauber),
        findsOneWidget,
        reason:
            'Erster Schatz-Sticker in der Welt Fahrzeuge (Issue #38 AP3, '
            'Slot 5): Hubschrauber',
      );
      await tester.tap(imRundenEnde(ap9Key('schatz-fertig')).hitTestable());
      await warteBisHome(tester, schatzScreen());

      // Neustart: neues Store-Objekt, dieselbe DB – die Wahl überlebt.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await start1.weltStore.schliessen();

      await starteMitSqliteAblage(
        tester,
        grossGeraet,
        dbDatei,
        fortschritt: start1.fortschritt,
      );
      expect(
        auswahl(),
        findsNothing,
        reason:
            'Die Wahl aus der Datenbank übersteht den Neustart – keine '
            'Auswahl beim Start.',
      );
      erwarteHomeScreen(tester);
      expect(find.byKey(homePuzzle).hitTestable(), findsOneWidget);

      await oeffneElternbereich(tester);
      pruefeElternWelten(
        tester,
        'Eltern-Bereich nach dem Neustart mit SQLite-Ablage (800x1280)',
        StickerWelt.fahrzeuge,
      );
      await schliesseElternbereich(tester);

      await oeffneWeltBuch(tester);
      await pruefeBuchSticker(
        tester,
        StickerWelt.fahrzeuge,
        'Nach dem Neustart mit SQLite-Ablage',
      );
      expect(
        slotBilder(tester, 5),
        <String>[BilderbuchAssets.stickerHubschrauber],
      );
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}
