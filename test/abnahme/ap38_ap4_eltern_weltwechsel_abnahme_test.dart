import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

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
import 'package:lernolino/stickerbuch/stickerbuch_design.dart';
import 'package:lernolino/stickerbuch/stickerbuch_keys.dart';
import 'package:lernolino/ui/screens/parents/eltern_keys.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/widgets/wizzy_sprechblase.dart';
import 'package:lernolino/welten/sticker_katalog.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart' hide assetVon;
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart' hide bildschirmfoto, stelleGroesseEin;

/// Abnahme AP4 (Issue #38 – „Sticker-Welt im Eltern-Bereich umschalten“).
///
/// Geprüfte Akzeptanzkriterien der Spezifikation:
/// 16. „Im Eltern-Bereich lässt sich die Sticker-Welt ändern; spätestens beim
///     nächsten Öffnen zeigt das Stickerbuch die neue Welt, und beim nächsten
///     Start erscheint keine erneute Auswahl.“
/// 17. „Bereits gesammelte Sticker bleiben erhalten: Nach dem Wechsel ist in
///     der neuen Welt derselbe Freischaltstand freigeschaltet (z. B. 7 von 15),
///     und ein Wechsel zurück zeigt denselben Stand.“
/// 18. „Eltern-Bereich und Umschaltung halten die bestehenden Design-Regeln ein
///     (Touch-Ziele, keine Überlappungen) und funktionieren ohne
///     Internetverbindung.“
///
/// Kriterium 19 („Auswahlbildschirm und beide Sticker-Welten laufen flüssig auf
/// Fire HD 10 und Lenovo M10 Plus“) hat die Prüfart `[manuell]` und wird auf
/// den Zielgeräten geprüft; Kriterium 20 („`flutter analyze` und `flutter test`
/// laufen grün“) läuft als Projektschritt der Factory.
///
/// Hinweis zu Goldens: Die kanonische Golden-Suite für den Screen `eltern`
/// liegt in `test/abnahme/ap10_eltern_abnahme_test.dart` (Regel AP10-24:
/// höchstens eine Golden-Testdatei je Screen). Diese Abnahme speichert bis zu
/// 8 Bildschirmfotos der AP4-Abläufe nach `build/abnahme-bilder/ap4-*.png`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  const hochKlein = Size(600, 960);
  const hochGross = Size(800, 1280);
  const querKlein = Size(960, 600);
  const querGross = Size(1280, 800);

  const alleGeraete = <(String, Size)>[
    ('600x960', hochKlein),
    ('800x1280', hochGross),
    ('960x600', querKlein),
    ('1280x800', querGross),
  ];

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

  const verboteneDatenschutzBegriffe = <String>[
    ...verboteneWeltUndGeschlechtsBegriffe,
    'sticker_welt',
    'stickerwelt',
  ];

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  String? assetPfadVon(Image image) {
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

  Finder sheet() => find.byType(ElternBereichSheet);
  Finder inSheet(Finder matching) =>
      find.descendant(of: sheet(), matching: matching);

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

  /// Liest gerenderte Pixelfarben an logischen Bildschirmkoordinaten.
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
      (await farbenAnPunkten(tester, <Offset>[punkt])).single;

  int farbAbstand(Color a, Color b) {
    final a32 = a.toARGB32();
    final b32 = b.toARGB32();
    final dr = ((a32 >> 16) & 0xFF) - ((b32 >> 16) & 0xFF);
    final dg = ((a32 >> 8) & 0xFF) - ((b32 >> 8) & 0xFF);
    final db = (a32 & 0xFF) - (b32 & 0xFF);
    return math.max(math.max(dr.abs(), dg.abs()), db.abs());
  }

  /// Startet die echte App-Wurzel auf einer lokalen SQLite-Datei `fortschritt.db`
  /// (wie `main.dart` auf dem Gerät) und wartet, bis Welt-Wahl oder Home da sind.
  Future<({
    DriftProgressStore progressStore,
    DriftStickerWeltStore weltStore,
    ProgressController controller,
  })> starteEchteAppAufSqlite(
    WidgetTester tester, {
    required File dbDatei,
    Size groesse = hochGross,
  }) async {
    stelleGroesseEin(tester, groesse);
    final progressStore = DriftProgressStore.datei(dbDatei);
    final controller = await ProgressController.ladenAusStore(progressStore);
    final weltStore = DriftStickerWeltStore.mitDatenbankLieferant(
      progressStore.oeffneDatenbank,
    );
    var geschlossen = false;
    Future<void> schliessen() async {
      if (geschlossen) return;
      geschlossen = true;
      controller.dispose();
      await progressStore.schliessen();
    }

    addTearDown(schliessen);

    await tester.pumpWidget(
      LernolinoApp(
        key: UniqueKey(),
        soundBackend: RecordingSoundBackend(),
        presetStore: InMemoryAudioPresetStore(),
        progressController: controller,
        stickerWeltStore: weltStore,
        schatzSeed: spielSeed,
        marktSeed: spielSeed,
        duellSeed: spielSeed,
      ),
    );
    await tester.pump();
    for (var i = 0; i < 40; i++) {
      if (find.byType(WeltwahlScreen).hitTestable().evaluate().isNotEmpty) {
        break;
      }
      if (find.byKey(homePuzzle).hitTestable().evaluate().isNotEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 400));
    await dekodiereBilder(tester);
    return (
      progressStore: progressStore,
      weltStore: weltStore,
      controller: controller,
    );
  }

  Future<void> beendeAppInstanz(
    WidgetTester tester,
    DriftProgressStore progressStore,
  ) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await progressStore.schliessen();
  }

  /// Öffnet den Eltern-Bereich per langem Druck auf den Lautsprecher-Knopf –
  /// seit Issue #85 AP2 zuerst durch die Erwachsenen-Sperre, nach bestandener
  /// Sperre fährt das Sheet hoch.
  Future<void> oeffneElternbereich(WidgetTester tester) async {
    expect(sheet(), findsNothing, reason: 'Vor langem Druck kein Sheet offen.');
    expect(
      find.byKey(tonKnopf).hitTestable(),
      findsOneWidget,
      reason: 'Lautsprecher-Knopf (touch-ton) muss erreichbar sein.',
    );
    await tester.longPress(find.byKey(tonKnopf).hitTestable());
    await bestaetigeErwachsenenSperre(tester);
    expect(
      sheet(),
      findsOneWidget,
      reason:
          'Langer Druck auf den Lautsprecher öffnet nach bestandener '
          'Erwachsenen-Sperre den Eltern-Bereich.',
    );
    await dekodiereBilder(tester);
  }

  /// Schließt den Eltern-Bereich durch Tipp neben das Sheet (oben links).
  Future<void> schliesseElternbereich(WidgetTester tester) async {
    expect(find.byType(ModalBarrier), findsWidgets);
    await tester.tapAt(const Offset(24, 24));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      sheet(),
      findsNothing,
      reason: 'Tipp neben das Sheet schließt den Eltern-Bereich.',
    );
  }

  /// Wählt [welt] im offenen Eltern-Bereich und wartet auf die lokale Ablage.
  Future<void> wechsleWeltImElternbereich(
    WidgetTester tester,
    StickerWelt welt, {
    bool amRand = false,
  }) async {
    final karte = inSheet(find.byKey(ElternKeys.weltTouch(welt)));
    await tester.ensureVisible(karte);
    await tester.pump(const Duration(milliseconds: 100));
    expect(karte.hitTestable(), findsOneWidget);
    if (amRand) {
      final r = tester.getRect(karte);
      await tester.tapAt(Offset(r.left + 4, r.center.dy));
    } else {
      await tester.tap(karte.hitTestable());
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pump();
  }

  /// Öffnet das Stickerbuch über die untere Navigation.
  Future<void> oeffneStickerbuch(WidgetTester tester) async {
    expect(find.byKey(navBuch).hitTestable(), findsOneWidget);
    await tester.tap(find.byKey(navBuch).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await dekodiereBilder(tester);
    expect(find.byKey(StickerbuchKeys.raster), findsOneWidget);
  }

  /// Prüft alle 15 Slots im offenen Welt-Stickerbuch:
  /// - genau [erwarteteSlots] zeigen die Motive von [welt],
  /// - die übrigen Slots zeigen das Schloss-Symbol und kein Sticker-Bild,
  /// - kein Motiv der anderen Welt erscheint irgendwo im Raster,
  /// - Fortschrittsanzeige nennt exakt `${erwarteteSlots.length} von 15 Stickern`,
  /// - Hintergrund-Verlauf entspricht exakt dem Design von [welt].
  void pruefeStickerbuchWeltUndStand(
    WidgetTester tester, {
    required StickerWelt welt,
    required Set<int> erwarteteSlots,
    required String kontext,
  }) {
    expect(
      find.byKey(StickerbuchKeys.raster),
      findsOneWidget,
      reason: '$kontext: 15-Slot-Welt-Stickerbuch muss sichtbar sein.',
    );
    final sterne = tester.widget<Semantics>(
      find.byKey(StickerbuchKeys.fortschrittSterne),
    );
    expect(
      sterne.properties.label,
      '${erwarteteSlots.length} von ${StickerKatalog.anzahlSlots} Stickern',
      reason: '$kontext: Fortschritts-Sterne zeigen den exakten Stand.',
    );

    final andere = welt == StickerWelt.prinzessinnen
        ? StickerWelt.fahrzeuge
        : StickerWelt.prinzessinnen;
    final fremdeAssets = StickerKatalog.motiveFuer(andere)
        .map((m) => m.assetPfad)
        .toSet();

    for (var slot = 0; slot < StickerKatalog.anzahlSlots; slot++) {
      final slotFinder = find.byKey(StickerbuchKeys.slot(slot));
      expect(slotFinder, findsOneWidget, reason: '$kontext: Slot $slot fehlt.');
      final bilder = tester
          .widgetList<Image>(
            find.descendant(of: slotFinder, matching: find.byType(Image)),
          )
          .map(assetPfadVon)
          .whereType<String>()
          .toList();

      if (erwarteteSlots.contains(slot)) {
        final erwartet = StickerKatalog.motivFuerSlot(welt, slot).assetPfad;
        expect(
          bilder,
          <String>[erwartet],
          reason:
              '$kontext: Freigeschalteter Slot $slot (${welt.titel}) muss '
              '$erwartet zeigen.',
        );
        expect(
          find.descendant(
            of: slotFinder,
            matching: find.byIcon(Icons.lock_rounded),
          ),
          findsNothing,
          reason: '$kontext: Freier Slot $slot trägt kein Schloss.',
        );
      } else {
        expect(
          bilder,
          isEmpty,
          reason: '$kontext: Gesperrter Slot $slot zeigt kein Sticker-Bild.',
        );
        expect(
          find.descendant(
            of: slotFinder,
            matching: find.byIcon(Icons.lock_rounded),
          ),
          findsOneWidget,
          reason: '$kontext: Gesperrter Slot $slot zeigt das Schloss.',
        );
      }
      for (final asset in bilder) {
        expect(
          fremdeAssets,
          isNot(contains(asset)),
          reason: '$kontext: Fremd-Sticker $asset der Welt ${andere.titel}.',
        );
      }
    }

    final erwartetDesign = StickerBuchDesign.designsFuer(welt);
    final designVorhanden = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .any((box) {
          final deko = box.decoration;
          return deko is BoxDecoration &&
              deko.gradient == erwartetDesign.hintergrundVerlauf;
        });
    expect(
      designVorhanden,
      isTrue,
      reason: '$kontext: Stickerbuch-Hintergrund muss zu ${welt.titel} passen.',
    );
  }

  /// Prüft, dass genau [gewaehlt] im offenen Eltern-Bereich ausgewählt ist
  /// (Semantik, Widget-Zustand, BoxShadow-Ring) und die Vorschaubilder
  /// Prinzessin + Polizeifahrzeug geladen sind.
  void pruefeElternWeltKarten(
    WidgetTester tester, {
    required StickerWelt gewaehlt,
    required bool bestaetigt,
    required String kontext,
  }) {
    expect(inSheet(find.text(ElternTexte.stickerWelt)), findsOneWidget);
    expect(
      inSheet(find.text(ElternTexte.stickerBleibenErhalten)),
      findsOneWidget,
      reason: '$kontext: Bestätigungszeile muss sichtbar sein.',
    );

    final bilder = tester
        .widgetList<Image>(
          find.descendant(
            of: inSheet(find.byType(ElternWeltKarte)),
            matching: find.byType(Image),
          ),
        )
        .map(assetPfadVon)
        .toList();
    expect(
      bilder,
      <String>[
        BilderbuchAssets.stickerPrinzessin,
        BilderbuchAssets.stickerPolizei,
      ],
      reason:
          '$kontext: Vorschausticker müssen Prinzessin und Polizeifahrzeug '
          'sein (Entwurf Abschnitt 4).',
    );

    for (final welt in StickerWelt.values) {
      final touchFinder = inSheet(find.byKey(ElternKeys.weltTouch(welt)));
      expect(touchFinder, findsOneWidget);
      final karte = tester.widget<ElternWeltKarte>(
        find.ancestor(of: touchFinder, matching: find.byType(ElternWeltKarte)),
      );
      expect(
        karte.ausgewaehlt,
        welt == gewaehlt,
        reason: '$kontext: ${welt.titel} ausgewählt=${welt == gewaehlt}.',
      );
      final deko =
          tester.widget<Container>(touchFinder).decoration as BoxDecoration;
      if (welt == gewaehlt) {
        expect(
          deko.boxShadow,
          anyElement(
            isA<BoxShadow>().having((s) => s.spreadRadius, 'spread', greaterThan(0)),
          ),
          reason: '$kontext: Gewählte Karte ${welt.titel} trägt den Ring.',
        );
      } else {
        expect(
          deko.boxShadow ?? const <BoxShadow>[],
          isEmpty,
          reason: '$kontext: Nicht gewählte Karte ${welt.titel} ohne Ring.',
        );
      }
    }

    final semantik = tester.widget<Semantics>(
      inSheet(find.byKey(ElternKeys.weltBestaetigung)),
    );
    expect(
      semantik.properties.liveRegion,
      bestaetigt,
      reason: '$kontext: Bestätigungszeile liveRegion=$bestaetigt.',
    );
    expect(
      inSheet(
        find.byIcon(
          bestaetigt
              ? Icons.check_circle_rounded
              : Icons.check_circle_outline_rounded,
        ),
      ),
      findsOneWidget,
      reason: '$kontext: Bestätigungs-Symbol entspricht Zustand ($bestaetigt).',
    );
    final hinweisText = tester.widget<Text>(
      inSheet(find.text(ElternTexte.stickerBleibenErhalten)),
    );
    expect(
      hinweisText.style?.color,
      bestaetigt ? BilderbuchFarben.mintDunkel : BilderbuchFarben.ink2,
      reason: '$kontext: Farbe der Bestätigungszeile.',
    );
  }

  /// Prüft, ob ein einzeiliger Text in seiner gerenderten Breite vollständig
  /// passt (keine Abschneidung durch Ellipsis).
  void pruefeTextNichtAbgeschnitten(
    WidgetTester tester,
    Finder textFinder,
    String name,
  ) {
    expect(textFinder, findsOneWidget, reason: 'Text „$name“ fehlt.');
    final widget = tester.widget<Text>(textFinder);
    final basis = DefaultTextStyle.of(tester.element(textFinder)).style;
    final stil = basis.merge(widget.style);
    final painter = TextPainter(
      text: TextSpan(text: widget.data, style: stil),
      maxLines: widget.maxLines,
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(tester.element(textFinder)),
    )..layout(maxWidth: tester.getSize(textFinder).width + 0.5);
    expect(
      painter.didExceedMaxLines,
      isFalse,
      reason: 'Text „$name“ darf nicht mit Ellipsis abgeschnitten werden.',
    );
  }

  // ===========================================================================
  // Kriterium 16: Im Eltern-Bereich lässt sich die Sticker-Welt ändern;
  // spätestens beim nächsten Öffnen zeigt das Stickerbuch die neue Welt, und
  // beim nächsten Start erscheint keine erneute Auswahl.
  // ===========================================================================

  group(
    'AP4-16: Im Eltern-Bereich Sticker-Welt ändern, neues Buch, kein erneuter '
    'Auswahlbildschirm beim Neustart',
    () {
      testWidgets(
        'AP4-16a (800x1280, echte SQLite-DB): Erster Start → Prinzessinnen → '
        'Kindersperre (kurzer Tipp öffnet Sheet nicht) → langer Druck öffnet '
        'Eltern-Bereich → Wechsel auf Fahrzeuge (sichtbarer Ringwechsel & '
        'Bestätigungszeile) → Stickerbuch zeigt Fahrzeug-Welt → Neustart aus '
        'SQLite ohne Auswahlbildschirm → 3 echte Puzzles vergeben '
        'Fahrzeug-Sticker (Polizei, Slot 0)',
        (tester) async {
          final warnungVorher =
              driftRuntimeOptions.dontWarnAboutMultipleDatabases;
          driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
          addTearDown(
            () => driftRuntimeOptions.dontWarnAboutMultipleDatabases =
                warnungVorher,
          );

          final ordner = Directory.systemTemp.createTempSync(
            'wizzydo_ap38_ap4_16a_',
          );
          addTearDown(() => ordner.deleteSync(recursive: true));
          final dbDatei = File(
            '${ordner.path}/${DriftProgressStore.dateiName}',
          );

          // 1. Erster Start auf frischer DB: Weltwahl erscheint, Kind wählt Mädchen.
          final lauf1 = await starteEchteAppAufSqlite(
            tester,
            dbDatei: dbDatei,
            groesse: hochGross,
          );
          expect(find.byType(WeltwahlScreen).hitTestable(), findsOneWidget);
          await tester.tap(
            find
                .byKey(WeltwahlKeys.karteTouch(StickerWelt.prinzessinnen))
                .hitTestable(),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 1200));
          await tester.pump();
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 80)),
          );
          expect(find.byType(WeltwahlScreen), findsNothing);
          erwarteHomeScreen(tester);
          expect(await lauf1.weltStore.read(), StickerWelt.prinzessinnen);

          // 2. Stickerbuch öffnen → Prinzessinnen-Welt (0 von 15).
          await oeffneStickerbuch(tester);
          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.prinzessinnen,
            erwarteteSlots: const <int>{},
            kontext: 'Nach Erstwahl Mädchen',
          );

          // 3. Kindersperre: kurzer Tipp schaltet nur Ton, öffnet kein Sheet.
          await tester.tap(find.byKey(tonKnopf).hitTestable());
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            sheet(),
            findsNothing,
            reason: 'Kurzer Tipp auf Lautsprecher öffnet den Eltern-Bereich nicht.',
          );
          await tester.tap(find.byKey(tonKnopf).hitTestable());
          await tester.pump(const Duration(milliseconds: 300));

          // 4. Eltern-Bereich per langem Druck öffnen.
          await oeffneElternbereich(tester);
          pruefeElternWeltKarten(
            tester,
            gewaehlt: StickerWelt.prinzessinnen,
            bestaetigt: false,
            kontext: 'Eltern-Bereich vor dem Wechsel',
          );
          // Bildschirmfoto 1: Eltern-Sheet vor dem Wechsel (Prinzessinnen aktiv).
          await foto(tester, 'ap4-01-eltern-prinzessinnen-800x1280');

          // 5. Auf „Fahrzeuge“ tippen → sofort gespeichert, Ring wechselt sichtbar.
          await wechsleWeltImElternbereich(tester, StickerWelt.fahrzeuge);
          expect(
            await lauf1.weltStore.read(),
            StickerWelt.fahrzeuge,
            reason: 'Die neue Welt muss sofort lokal in SQLite gespeichert sein.',
          );
          pruefeElternWeltKarten(
            tester,
            gewaehlt: StickerWelt.fahrzeuge,
            bestaetigt: true,
            kontext: 'Eltern-Bereich nach Wechsel auf Fahrzeuge',
          );

          // Sichtbare Pixel-Kontrolle: Blauer Ring über „Fahrzeuge“, weißes
          // Sheet über „Prinzessinnen“ (kein pinker Ring mehr).
          final skala = BilderbuchSkala.fuer(hochGross);
          final pRect = tester.getRect(
            inSheet(find.byKey(ElternKeys.weltTouch(StickerWelt.prinzessinnen))),
          );
          final fRect = tester.getRect(
            inSheet(find.byKey(ElternKeys.weltTouch(StickerWelt.fahrzeuge))),
          );
          final ringFahrzeuge = await farbeAmPunkt(
            tester,
            Offset(fRect.center.dx, fRect.top - 2.5 * skala),
          );
          expect(
            farbAbstand(ringFahrzeuge, BilderbuchFarben.weltFahrzeugeUnten),
            lessThanOrEqualTo(12),
            reason:
                'Gewählte Karte „Fahrzeuge“ muss sichtbar den blauen Ring '
                'tragen (gefunden $ringFahrzeuge).',
          );
          final ueberPrinzessinnen = await farbeAmPunkt(
            tester,
            Offset(pRect.center.dx, pRect.top - 2.5 * skala),
          );
          expect(
            farbAbstand(ueberPrinzessinnen, BilderbuchFarben.karte),
            lessThanOrEqualTo(12),
            reason:
                'Über „Prinzessinnen“ darf nach dem Wechsel kein Ring mehr '
                'liegen (gefunden $ueberPrinzessinnen).',
          );

          // Bildschirmfoto 2: Eltern-Sheet direkt nach Wechsel auf Fahrzeuge.
          await foto(tester, 'ap4-02-eltern-wechsel-fahrzeuge-800x1280');

          // 6. Schließen → keine Weltwahl; offenes Stickerbuch zeigt sofort
          //    Fahrzeug-Welt; auch beim Wegnavigieren und erneuten Öffnen.
          await schliesseElternbereich(tester);
          expect(find.byType(WeltwahlScreen), findsNothing);
          await dekodiereBilder(tester);
          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.fahrzeuge,
            erwarteteSlots: const <int>{},
            kontext: 'Offenes Stickerbuch direkt nach Weltwechsel',
          );
          await zurueckZumHome(tester);
          await oeffneStickerbuch(tester);
          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.fahrzeuge,
            erwarteteSlots: const <int>{},
            kontext: 'Stickerbuch nach erneutem Öffnen',
          );

          // 7. Echter Neustart mit frischen Store- und Controller-Instanzen auf
          //    derselben `fortschritt.db`.
          await beendeAppInstanz(tester, lauf1.progressStore);

          final lauf2 = await starteEchteAppAufSqlite(
            tester,
            dbDatei: dbDatei,
            groesse: hochGross,
          );
          expect(
            find.byType(WeltwahlScreen),
            findsNothing,
            reason:
                'Beim nächsten Start nach dem Weltwechsel darf keine erneute '
                'Auswahl erscheinen.',
          );
          erwarteHomeScreen(tester);

          // Eltern-Bereich bestätigt nach Neustart „Fahrzeuge“.
          await oeffneElternbereich(tester);
          pruefeElternWeltKarten(
            tester,
            gewaehlt: StickerWelt.fahrzeuge,
            bestaetigt: false,
            kontext: 'Eltern-Bereich nach Neustart',
          );
          await schliesseElternbereich(tester);

          // Stickerbuch zeigt nach Neustart die Fahrzeug-Welt.
          await oeffneStickerbuch(tester);
          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.fahrzeuge,
            erwarteteSlots: const <int>{},
            kontext: 'Stickerbuch nach Neustart',
          );

          // 8. Echtes Spiel nach dem Wechsel: 3 Puzzles lösen → Slot 0 wird als
          //    Fahrzeug-Motiv (Polizei) im Stickerbuch freigeschaltet!
          await zurueckZumHome(tester);
          await oeffnePuzzle(tester);
          for (var teil = 1; teil <= 3; teil++) {
            await loesePuzzleUndWeiter(tester, erwartetesTeil: teil);
          }
          await lauf2.controller.ausstehendeSpeicherungen;
          await oeffneStickerbuch(tester);
          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.fahrzeuge,
            erwarteteSlots: const <int>{0},
            kontext: 'Stickerbuch nach 3 Puzzles in der neuen Fahrzeug-Welt',
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );

      testWidgets(
        'AP4-16b (600x960, echte SQLite-DB): Umgekehrte Richtung Fahrzeuge → '
        'Prinzessinnen vom Home-Screen und Rückwechsel aus einem Mathe-Spiel '
        '(Schatzsuche) → Rundenende vergibt Fahrzeug-Sticker → Neustart ohne '
        'erneute Auswahl → „Nochmal von vorn“ behält gewählte Welt',
        (tester) async {
          final warnungVorher =
              driftRuntimeOptions.dontWarnAboutMultipleDatabases;
          driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
          addTearDown(
            () => driftRuntimeOptions.dontWarnAboutMultipleDatabases =
                warnungVorher,
          );

          final ordner = Directory.systemTemp.createTempSync(
            'wizzydo_ap38_ap4_16b_',
          );
          addTearDown(() => ordner.deleteSync(recursive: true));
          final dbDatei = File(
            '${ordner.path}/${DriftProgressStore.dateiName}',
          );

          // 1. Erststart: Kind wählt Junge (Fahrzeuge).
          final lauf1 = await starteEchteAppAufSqlite(
            tester,
            dbDatei: dbDatei,
            groesse: hochKlein,
          );
          expect(find.byType(WeltwahlScreen).hitTestable(), findsOneWidget);
          await tester.tap(
            find
                .byKey(WeltwahlKeys.karteTouch(StickerWelt.fahrzeuge))
                .hitTestable(),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 1200));
          await tester.pump();
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 80)),
          );
          erwarteHomeScreen(tester);

          // 2. Vom Home-Screen im Eltern-Bereich auf „Prinzessinnen“ wechseln.
          await oeffneElternbereich(tester);
          await wechsleWeltImElternbereich(tester, StickerWelt.prinzessinnen);
          expect(await lauf1.weltStore.read(), StickerWelt.prinzessinnen);
          pruefeElternWeltKarten(
            tester,
            gewaehlt: StickerWelt.prinzessinnen,
            bestaetigt: true,
            kontext: 'Home-Eltern-Bereich 600x960 nach Wechsel auf Prinzessinnen',
          );
          // Bildschirmfoto 3: Eltern-Sheet nach Wechsel auf 600x960 (Fire HD 10).
          await foto(tester, 'ap4-03-eltern-wechsel-600x960');
          await schliesseElternbereich(tester);

          // Stickerbuch öffnen → zeigt Prinzessinnen-Welt.
          await oeffneStickerbuch(tester);
          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.prinzessinnen,
            erwarteteSlots: const <int>{},
            kontext: 'Stickerbuch nach Home-Wechsel auf Prinzessinnen',
          );
          await zurueckZumHome(tester);

          // 3. Schatzsuche starten → im Spiel Eltern-Bereich öffnen → auf
          //    Fahrzeuge umschalten → Runde zu Ende spielen → Rundenende
          //    vergibt Hubschrauber (Slot 5, Fahrzeug-Welt)!
          await oeffneSchatzsuche(tester);
          await oeffneElternbereich(tester);
          await wechsleWeltImElternbereich(tester, StickerWelt.fahrzeuge);
          expect(await lauf1.weltStore.read(), StickerWelt.fahrzeuge);
          await schliesseElternbereich(tester);

          await spieleSchatzrundeBisEnde(tester);
          await dekodiereBilder(tester);
          final rundenEndeBilder = tester
              .widgetList<Image>(
                find.descendant(
                  of: schatzRundenEnde(),
                  matching: find.byType(Image),
                ),
              )
              .map(assetPfadVon)
              .whereType<String>()
              .toList();
          expect(
            rundenEndeBilder,
            contains(BilderbuchAssets.stickerHubschrauber),
            reason:
                'Nach Wechsel auf Fahrzeuge im Spiel muss das Rundenende den '
                'Fahrzeug-Schatzsticker (Hubschrauber, Slot 5) zeigen.',
          );
          expect(
            rundenEndeBilder,
            isNot(contains(BilderbuchAssets.stickerFrosch)),
          );
          await schatzFertig(tester);
          await lauf1.controller.ausstehendeSpeicherungen;

          // 4. Neustart auf derselben DB → keine erneute Auswahl, Fahrzeug-Welt
          //    mit Slot 5 erhalten.
          await beendeAppInstanz(tester, lauf1.progressStore);

          final lauf2 = await starteEchteAppAufSqlite(
            tester,
            dbDatei: dbDatei,
            groesse: hochKlein,
          );
          expect(find.byType(WeltwahlScreen), findsNothing);
          erwarteHomeScreen(tester);
          await oeffneStickerbuch(tester);
          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.fahrzeuge,
            erwarteteSlots: const <int>{5},
            kontext: 'Stickerbuch nach Neustart (600x960)',
          );

          // 5. „Nochmal von vorn“ (Reset) leert die Sticker, behält aber die
          //    gewählte Welt ohne erneuten Auswahlbildschirm.
          lauf2.controller.resetAll();
          await lauf2.controller.ausstehendeSpeicherungen;
          await tester.pump(const Duration(milliseconds: 250));
          expect(find.byType(WeltwahlScreen), findsNothing);
          expect(await lauf2.weltStore.read(), StickerWelt.fahrzeuge);
          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.fahrzeuge,
            erwarteteSlots: const <int>{},
            kontext: 'Nach Reset bleibt die gewählte Welt erhalten',
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );
    },
  );

  // ===========================================================================
  // Kriterium 17: Bereits gesammelte Sticker bleiben erhalten: Nach dem Wechsel
  // ist in der neuen Welt derselbe Freischaltstand freigeschaltet (z. B. 7 von
  // 15), und ein Wechsel zurück zeigt denselben Stand.
  // ===========================================================================

  group(
    'AP4-17: Bereits gesammelte Sticker bleiben beim Wechsel hin und zurück '
    'erhalten',
    () {
      testWidgets(
        'AP4-17a (800x1280, echte SQLite-DB): 7 von 15 Stickern in '
        'Prinzessinnen → Wechsel auf Fahrzeuge (dieselben 7 von 15) → 8. '
        'Sticker in der Schatzsuche sammeln (8 von 15) → Wechsel zurück auf '
        'Prinzessinnen (dieselben 8 von 15) → schneller Doppelwechsel + '
        'SQLite-Neustart erhält Welt, 8/15 Slots, XP und Münzen',
        (tester) async {
          final warnungVorher =
              driftRuntimeOptions.dontWarnAboutMultipleDatabases;
          driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
          addTearDown(
            () => driftRuntimeOptions.dontWarnAboutMultipleDatabases =
                warnungVorher,
          );

          final ordner = Directory.systemTemp.createTempSync(
            'wizzydo_ap38_ap4_17a_',
          );
          addTearDown(() => ordner.deleteSync(recursive: true));
          final dbDatei = File(
            '${ordner.path}/${DriftProgressStore.dateiName}',
          );

          // 7 von 15 Slots quer über alle Spielbereiche freigeschaltet:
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
            lernstand: Lernstand(klasse: 2),
          );
          expect(ausgangsStand.freigeschalteteSlots, siebenSlots);

          final initProgress = DriftProgressStore.datei(dbDatei);
          final initWelt = DriftStickerWeltStore.mitDatenbankLieferant(
            initProgress.oeffneDatenbank,
          );
          await initProgress.speichern(ausgangsStand);
          await initWelt.write(StickerWelt.prinzessinnen);
          await initProgress.schliessen();

          // 1. Starten → kein Weltwahl-Screen → Stickerbuch zeigt 7/15 Prinzessinnen.
          final lauf1 = await starteEchteAppAufSqlite(
            tester,
            dbDatei: dbDatei,
            groesse: hochGross,
          );
          expect(find.byType(WeltwahlScreen), findsNothing);
          await oeffneStickerbuch(tester);
          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.prinzessinnen,
            erwarteteSlots: siebenSlots,
            kontext: 'Ausgangsstand 7/15 Prinzessinnen',
          );
          // Bildschirmfoto 6: Stickerbuch mit 7/15 Stickern in Prinzessinnen-Welt.
          await foto(tester, 'ap4-06-stickerbuch-7von15-prinzessinnen-800x1280');

          // 2. Direkt aus dem Stickerbuch im Eltern-Bereich auf Fahrzeuge wechseln.
          await oeffneElternbereich(tester);
          await wechsleWeltImElternbereich(tester, StickerWelt.fahrzeuge);
          await schliesseElternbereich(tester);
          await dekodiereBilder(tester);

          // Exakt dieselben 7/15 Slots sind jetzt in der Fahrzeug-Welt frei!
          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.fahrzeuge,
            erwarteteSlots: siebenSlots,
            kontext: 'Nach Wechsel auf Fahrzeuge (7/15)',
          );
          // Bildschirmfoto 7: Exakt dieselben 7/15 Slots in der Fahrzeug-Welt.
          await foto(tester, 'ap4-07-stickerbuch-7von15-fahrzeuge-800x1280');

          // 3. In der neuen Welt weitersammeln: echte Schatzsuche-Runde spielen
          //    → schaltet den 8. Sticker (Slot 7 = Motorrad) frei.
          await zurueckZumHome(tester);
          await oeffneSchatzsuche(tester);
          final (rundeXp, _) = await spieleSchatzrundeBisEnde(tester);
          await dekodiereBilder(tester);
          final rundenBilder = tester
              .widgetList<Image>(
                find.descendant(
                  of: schatzRundenEnde(),
                  matching: find.byType(Image),
                ),
              )
              .map(assetPfadVon)
              .whereType<String>()
              .toList();
          expect(
            rundenBilder,
            contains(BilderbuchAssets.stickerMotorrad),
            reason: '3. Schatz-Sticker in der Fahrzeug-Welt (Slot 7): Motorrad.',
          );
          await schatzFertig(tester);
          await lauf1.controller.ausstehendeSpeicherungen;

          const achtSlots = <int>{0, 1, 2, 5, 6, 7, 9, 13};
          await oeffneStickerbuch(tester);
          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.fahrzeuge,
            erwarteteSlots: achtSlots,
            kontext: 'Nach 8. Sticker in Fahrzeug-Welt (8/15)',
          );

          // 4. Wechsel zurück auf Prinzessinnen: alle 8 Slots (inkl. neuem
          //    Slot 7 = Schmuckkasten) bleiben exakt erhalten!
          await oeffneElternbereich(tester);
          await wechsleWeltImElternbereich(tester, StickerWelt.prinzessinnen);
          await schliesseElternbereich(tester);
          await dekodiereBilder(tester);
          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.prinzessinnen,
            erwarteteSlots: achtSlots,
            kontext: 'Nach Wechsel zurück auf Prinzessinnen (8/15)',
          );
          // Bildschirmfoto 8: 8/15 nach Weitersammeln & Rückwechsel auf Prinzessinnen.
          await foto(
            tester,
            'ap4-08-stickerbuch-8von15-zurueck-prinzessinnen-800x1280',
          );

          // 5. Schnelles Hin- und Herschalten im Eltern-Bereich (Fahrzeuge →
          //    Prinzessinnen) ohne Warten zwischen den Taps testet geordnete
          //    Persistenz in SQLite.
          await oeffneElternbereich(tester);
          await tester.tap(
            inSheet(
              find.byKey(ElternKeys.weltTouch(StickerWelt.fahrzeuge)),
            ).hitTestable(),
          );
          await tester.pump(const Duration(milliseconds: 20));
          await tester.tap(
            inSheet(
              find.byKey(ElternKeys.weltTouch(StickerWelt.prinzessinnen)),
            ).hitTestable(),
          );
          await tester.pump(const Duration(milliseconds: 200));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 120)),
          );
          await schliesseElternbereich(tester);
          expect(await lauf1.weltStore.read(), StickerWelt.prinzessinnen);

          // 6. Echter Neustart aus SQLite: keine Auswahl, 8/15 Prinzessinnen,
          //    XP, Münzen und Stufe erhalten.
          await beendeAppInstanz(tester, lauf1.progressStore);

          final lauf2 = await starteEchteAppAufSqlite(
            tester,
            dbDatei: dbDatei,
            groesse: hochGross,
          );
          expect(find.byType(WeltwahlScreen), findsNothing);
          erwarteKopfleiste(
            tester,
            wo: 'Nach Neustart',
            stufe: '2',
            sterne: 42 + rundeXp,
            muenzen: 55,
          );
          await oeffneStickerbuch(tester);
          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.prinzessinnen,
            erwarteteSlots: achtSlots,
            kontext: 'Nach SQLite-Neustart (8/15 Prinzessinnen)',
          );
          expect(lauf2.controller.freigeschalteteSlots, achtSlots);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 6)),
      );

      testWidgets(
        'AP4-17b (800x1280): Bei vollem Buch (15/15) bleiben alle 15 Sticker '
        'nach Weltwechsel hin und zurück erhalten, und die Feier wechselt '
        'mit der Welt (feier_fahrzeuge ↔ feier_prinzessinnen)',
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
          stelleGroesseEin(tester, hochGross);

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

          final alle15 = Set<int>.from(List<int>.generate(15, (i) => i));
          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.prinzessinnen,
            erwarteteSlots: alle15,
            kontext: 'Volles Buch vor Wechsel (Prinzessinnen)',
          );

          // Wechsel auf Fahrzeuge → alle 15 Slots bleiben als Fahrzeug-Motive
          // frei, Feier-Knopf startet die Fahrzeug-Feier.
          await oeffneElternbereich(tester);
          await wechsleWeltImElternbereich(tester, StickerWelt.fahrzeuge);
          await schliesseElternbereich(tester);
          await dekodiereBilder(tester);

          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.fahrzeuge,
            erwarteteSlots: alle15,
            kontext: 'Volles Buch nach Wechsel (Fahrzeuge)',
          );
          await tester.tap(
            find.byKey(StickerbuchKeys.feierKnopf).hitTestable(),
          );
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

          // Feier schließen, zurück zu Prinzessinnen → alle 15 Slots als
          // Prinzessinnen-Motive, Feier-Knopf startet Prinzessinnen-Feier.
          await tester.tap(
            find
                .byKey(const ValueKey<String>('touch-stickerbuch-ansehen'))
                .hitTestable(),
          );
          await tester.pump(const Duration(milliseconds: 300));

          await oeffneElternbereich(tester);
          await wechsleWeltImElternbereich(tester, StickerWelt.prinzessinnen);
          await schliesseElternbereich(tester);
          await dekodiereBilder(tester);

          pruefeStickerbuchWeltUndStand(
            tester,
            welt: StickerWelt.prinzessinnen,
            erwarteteSlots: alle15,
            kontext: 'Volles Buch nach Rückwechsel (Prinzessinnen)',
          );
          await tester.tap(
            find.byKey(StickerbuchKeys.feierKnopf).hitTestable(),
          );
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
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );
    },
  );

  // ===========================================================================
  // Kriterium 18: Eltern-Bereich und Umschaltung halten die bestehenden
  // Design-Regeln ein (Touch-Ziele, keine Überlappungen) und funktionieren ohne
  // Internetverbindung.
  // ===========================================================================

  group(
    'AP4-18: Design-Regeln (Touch-Ziele, keine Überlappungen) und '
    'Offline-Betrieb für Eltern-Bereich und Umschaltung',
    () {
      for (final (name, groesse) in alleGeraete) {
        testWidgets(
          'AP4-18a ($name dp): Alle Touch-Ziele ≥ 72×72 dp, keine '
          'Überlappungen, kein Überlauf, Texte vollständig lesbar (Fließtext '
          '≥ 16 sp), Vorschausticker dekodiert & unverzerrt, Umschaltung per '
          'Rand-Tipp wirksam',
          (tester) async {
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
            await dekodiereBilder(tester);

            // Einstieg (Lautsprecher-Knopf) ebenfalls ≥ 72×72 dp.
            final tonSize = tester.getSize(find.byKey(tonKnopf).hitTestable());
            expect(tonSize.width, greaterThanOrEqualTo(72));
            expect(tonSize.height, greaterThanOrEqualTo(72));

            await oeffneElternbereich(tester);
            expect(
              tester.takeException(),
              isNull,
              reason: 'Kein Render-Überlauf beim Öffnen ($name dp).',
            );
            expect(
              inSheet(find.byType(CustomPaint)),
              findsNothing,
              reason: 'Keine gemalten Grafiken im Eltern-Bereich.',
            );

            final sheetRect = tester.getRect(find.byKey(ElternKeys.sheet));
            expect(sheetRect.left, greaterThanOrEqualTo(-0.5));
            expect(sheetRect.right, lessThanOrEqualTo(groesse.width + 0.5));
            expect(sheetRect.top, greaterThanOrEqualTo(-0.5));
            expect(sheetRect.bottom, lessThanOrEqualTo(groesse.height + 0.5));

            // Im Hochformat bleibt Wizzys Sprechblase komplett frei über dem Sheet.
            if (groesse.height > groesse.width) {
              final blaseRect = tester.getRect(find.byType(WizzySprechblase));
              expect(
                sheetRect.top,
                greaterThanOrEqualTo(blaseRect.bottom - 0.5),
                reason:
                    'Im Hochformat ($name dp) überdeckt das Sheet Wizzys '
                    'Begrüßung nicht.',
              );
            }

            // Alle interaktiven Touch-Ziele ≥ 72×72 dp und innerhalb des Sheets.
            final touchZiele = <String, Finder>{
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
            };

            final bausteine = <String, Rect>{
              'Griff': tester.getRect(inSheet(find.byKey(ElternKeys.griff))),
              'Titel': tester.getRect(inSheet(find.byKey(ElternKeys.titel))),
              'Label Lautstärke': tester.getRect(
                inSheet(find.text(ElternTexte.lautstaerke)),
              ),
              'Label Sticker-Welt': tester.getRect(
                inSheet(find.text(ElternTexte.stickerWelt)),
              ),
              'Bestätigungszeile': tester.getRect(
                inSheet(find.byKey(ElternKeys.weltBestaetigung)),
              ),
              'Label Rechen-Start': tester.getRect(
                inSheet(find.text(ElternTexte.rechenStart)),
              ),
            };

            for (final eintrag in touchZiele.entries) {
              expect(eintrag.value, findsOneWidget, reason: eintrag.key);
              final r = tester.getRect(eintrag.value);
              expect(
                r.width,
                greaterThanOrEqualTo(72),
                reason: '${eintrag.key} ($name dp) zu schmal: ${r.size}',
              );
              expect(
                r.height,
                greaterThanOrEqualTo(72),
                reason: '${eintrag.key} ($name dp) zu niedrig: ${r.size}',
              );
              expect(r.left, greaterThanOrEqualTo(sheetRect.left - 0.5));
              expect(r.right, lessThanOrEqualTo(sheetRect.right + 0.5));
              bausteine[eintrag.key] = r;
            }

            // Jedes tappbare Widget (InkWell / GestureDetector) im Sheet ≥ 72 dp.
            for (final typ in <Type>[InkWell, GestureDetector]) {
              for (final element in inSheet(find.byType(typ)).evaluate()) {
                final render = element.renderObject;
                if (render is! RenderBox || !render.hasSize) continue;
                expect(
                  render.size.width,
                  greaterThanOrEqualTo(72),
                  reason: '$typ ($name dp) zu schmal: ${render.size}',
                );
                expect(
                  render.size.height,
                  greaterThanOrEqualTo(72),
                  reason: '$typ ($name dp) zu niedrig: ${render.size}',
                );
              }
            }

            // Paarweise Überlappungsfreiheit aller sichtbaren Bausteine.
            final namen = bausteine.keys.toList();
            for (var i = 0; i < namen.length; i++) {
              for (var j = i + 1; j < namen.length; j++) {
                expect(
                  bausteine[namen[i]]!.overlaps(bausteine[namen[j]]!),
                  isFalse,
                  reason:
                      '${namen[i]} (${bausteine[namen[i]]}) überlappt '
                      '${namen[j]} (${bausteine[namen[j]]}) bei $name dp.',
                );
              }
            }

            // Fließtext der Bestätigungszeile ≥ 16 sp, Texte nicht abgeschnitten.
            final hinweisText = tester.widget<Text>(
              inSheet(find.text(ElternTexte.stickerBleibenErhalten)),
            );
            expect(
              hinweisText.style!.fontSize,
              greaterThanOrEqualTo(16.0),
              reason: 'Bestätigungszeile braucht Fließtext ≥ 16 sp ($name dp).',
            );
            pruefeTextNichtAbgeschnitten(
              tester,
              inSheet(find.text('Prinzessinnen')),
              'Prinzessinnen ($name dp)',
            );
            pruefeTextNichtAbgeschnitten(
              tester,
              inSheet(find.text('Fahrzeuge')),
              'Fahrzeuge ($name dp)',
            );

            // Vorschausticker unverzerrt (BoxFit.contain), cacheWidth ≤ 512.
            final vorschauBilder = tester
                .widgetList<Image>(
                  find.descendant(
                    of: inSheet(find.byType(ElternWeltKarte)),
                    matching: find.byType(Image),
                  ),
                )
                .toList();
            expect(vorschauBilder, hasLength(2));
            for (final bild in vorschauBilder) {
              expect(bild.fit, BoxFit.contain);
              final cw = cacheBreiteVon(bild);
              expect(cw, isNotNull);
              expect(cw, lessThanOrEqualTo(512));
            }

            // Im Querformat 960x600 Bildschirmfoto vor Wechsel / 1280x800 nach Wechsel.
            if (name == '960x600') {
              await foto(tester, 'ap4-05-eltern-quer-960x600');
            }

            // Umschalten per Rand-Tipp in diesem Format ohne Überlauf und ohne
            // nachträgliche Überlappung.
            await wechsleWeltImElternbereich(
              tester,
              StickerWelt.fahrzeuge,
              amRand: true,
            );
            expect(await store.read(), StickerWelt.fahrzeuge);
            pruefeElternWeltKarten(
              tester,
              gewaehlt: StickerWelt.fahrzeuge,
              bestaetigt: true,
              kontext: 'Nach Rand-Tipp in $name dp',
            );
            expect(
              tester.takeException(),
              isNull,
              reason: 'Kein Überlauf nach dem Umschalten ($name dp).',
            );

            // Nach dem Umschalten: Bestätigungszeile überlappt weiterhin weder
            // Welt-Karten noch „Rechen-Start“.
            final hinweisDanach = tester.getRect(
              inSheet(find.byKey(ElternKeys.weltBestaetigung)),
            );
            final weltDanach = tester.getRect(touchZiele['Fahrzeuge']!);
            final startLabelDanach = tester.getRect(
              inSheet(find.text(ElternTexte.rechenStart)),
            );
            expect(hinweisDanach.top, greaterThanOrEqualTo(weltDanach.bottom));
            expect(
              hinweisDanach.bottom,
              lessThanOrEqualTo(startLabelDanach.top),
            );

            if (name == '1280x800') {
              await foto(tester, 'ap4-04-eltern-quer-1280x800');
            }
          },
          timeout: const Timeout(Duration(minutes: 4)),
        );
      }

      testWidgets(
        'AP4-18b: Komplett offline (strikt gesperrter HTTP-Verkehr) – '
        'Eltern-Bereich öffnen, Welt umschalten, Stickerbuch prüfen, '
        'zurückschalten und neu starten auf lokaler SQLite-DB; Route ist '
        'weltneutral und SQLite-Schreibfehler leaken keine Welt/Geschlecht',
        (tester) async {
          final warnungVorher =
              driftRuntimeOptions.dontWarnAboutMultipleDatabases;
          driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
          addTearDown(
            () => driftRuntimeOptions.dontWarnAboutMultipleDatabases =
                warnungVorher,
          );

          await HttpOverrides.runZoned(() async {
            final ordner = Directory.systemTemp.createTempSync(
              'wizzydo_ap38_ap4_18b_',
            );
            addTearDown(() => ordner.deleteSync(recursive: true));
            final dbDatei = File(
              '${ordner.path}/${DriftProgressStore.dateiName}',
            );

            // 1. Offline-Start mit 7/15 Stickern in Prinzessinnen-Welt.
            const siebenSlots = <int>{0, 1, 2, 5, 6, 9, 13};
            final initStore = DriftProgressStore.datei(dbDatei);
            final initWelt = DriftStickerWeltStore.mitDatenbankLieferant(
              initStore.oeffneDatenbank,
            );
            await initStore.speichern(
              const ProgressState(
                solvedPuzzles: 9,
                schatzSticker: 2,
                marktSticker: 1,
                duellUrkunden: 1,
              ),
            );
            await initWelt.write(StickerWelt.prinzessinnen);
            await initStore.schliessen();

            final lauf1 = await starteEchteAppAufSqlite(
              tester,
              dbDatei: dbDatei,
              groesse: hochGross,
            );
            expect(find.byType(WeltwahlScreen), findsNothing);

            // Eltern-Bereich öffnen → Route-Name weltneutral prüfen.
            await oeffneElternbereich(tester);
            final routeName = ModalRoute.of(
              tester.element(sheet()),
            )?.settings.name;
            expect(
              routeName,
              WeltNeutraleRouten.elternbereich,
              reason: 'Eltern-Sheet braucht weltneutralen Routennamen.',
            );
            for (final wort in verboteneDatenschutzBegriffe) {
              expect(
                routeName!.toLowerCase(),
                isNot(contains(wort)),
                reason: 'Routenname darf „$wort“ nicht enthalten.',
              );
            }

            // Offline umschalten auf Fahrzeuge → Stickerbuch zeigt 7/15 Fahrzeuge.
            await wechsleWeltImElternbereich(tester, StickerWelt.fahrzeuge);
            await schliesseElternbereich(tester);
            await oeffneStickerbuch(tester);
            pruefeStickerbuchWeltUndStand(
              tester,
              welt: StickerWelt.fahrzeuge,
              erwarteteSlots: siebenSlots,
              kontext: 'Offline nach Wechsel auf Fahrzeuge',
            );

            // Offline Neustart → Fahrzeuge + 7/15 erhalten, kein Netz nötig.
            await beendeAppInstanz(tester, lauf1.progressStore);

            await starteEchteAppAufSqlite(
              tester,
              dbDatei: dbDatei,
              groesse: hochGross,
            );
            expect(find.byType(WeltwahlScreen), findsNothing);
            await oeffneStickerbuch(tester);
            pruefeStickerbuchWeltUndStand(
              tester,
              welt: StickerWelt.fahrzeuge,
              erwarteteSlots: siebenSlots,
              kontext: 'Offline nach Neustart',
            );
            expect(tester.takeException(), isNull);

            // 2. Datenschutz-Prüfung beim Weltwechsel im Eltern-Bereich:
            //    Abgefangener SQLite-Schreibfehler enthält im serialisierten
            //    Sentry-Bericht weder Geschlecht noch Welt.
            final fehlerDb = FortschrittDb.inMemory();
            addTearDown(fehlerDb.close);
            await fehlerDb.customStatement('SELECT 1');
            await fehlerDb.customStatement(
              "CREATE TRIGGER ap4_block_welt_write BEFORE INSERT ON welt_wahl "
              "BEGIN SELECT RAISE(ABORT, 'readonly welt_wahl'); END;",
            );

            final nutzlasten = <String>[];
            final optionen = SentryFlutterOptions()
              ..dsn = 'https://public@sentry.invalid/1';
            konfiguriereSentryOptionen(optionen, umgebung: 'produktion');
            optionen.transport = _AufzeichnenderTransport(optionen, nutzlasten);
            final client = SentryClient(optionen);
            addTearDown(client.close);

            final weltStoreFehler = DriftStickerWeltStore.mitDatenbank(
              fehlerDb,
              fehlerMelder: (fehler, stack) {
                unawaited(client.captureException(fehler, stackTrace: stack));
              },
            );
            final zustand = WeltZustand(store: weltStoreFehler);
            addTearDown(zustand.dispose);

            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.bilderbuch,
                home: Scaffold(body: ElternBereichSheet(stickerWelt: zustand)),
              ),
            );
            await tester.pump();

            await tester.tap(
              find
                  .byKey(ElternKeys.weltTouch(StickerWelt.fahrzeuge))
                  .hitTestable(),
            );
            await tester.pump();
            await zustand.ausstehendeSpeicherungen;
            await tester.pump(const Duration(milliseconds: 50));

            expect(
              nutzlasten,
              isNotEmpty,
              reason: 'Abgefangener Schreibfehler muss über Test-Transport ankommen.',
            );
            final bericht = nutzlasten.join('\n').toLowerCase();
            for (final wort in <String>[
              ...verboteneWeltUndGeschlechtsBegriffe,
              'sticker_welt',
            ]) {
              expect(
                bericht,
                isNot(contains(wort)),
                reason:
                    'Fehlerbericht beim Weltwechsel im Eltern-Bereich darf '
                    '„$wort“ nicht enthalten.',
              );
            }
          }, createHttpClient: (_) => throw StateError('Offline-Verstoß: HTTP'));
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );
    },
  );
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
