import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/markt/runde.dart' as markt;
import 'package:lernolino/games/schatzsuche/runde.dart' as schatz;
import 'package:lernolino/ui/round_end/round_end_view_data.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/sticker/sticker_katalog.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/welten/sticker_katalog.dart' as welten;
import 'package:material_ui/material_ui.dart';

import 'golden_helfer.dart';

/// Kanonische Pixel-Goldens des Rundenendes (Issue #4, Entwurf Abschnitt 7):
/// Beide Sticker-Welten × Rundenende der Schatzsuche und des Mathe-Markts ×
/// beide Zielgrößen – je Bild zeigt die Sticker-Karte den **Motiv-Namen**
/// („Froschkönig“, „Hubschrauber“, „Teeparty“, „Lastwagen“) neben genau der
/// Grafik, die dieser Name bezeichnet. Vor Issue #4 stand hier der alte
/// Spiel-Katalog-Name neben der Welt-Grafik („Glücks-Apfel“ neben dem
/// Lastwagen, „Funkel-Juwel“ neben dem Hubschrauber).
///
/// Die Inhaltsprüfungen (Name = `name` des Motivs der `stickerFuer`-Grafik,
/// Bild-Asset = der desselben Motivs, kein Überlauf) laufen immer; der
/// Pixel-Vergleich nur mit `GOLDENS=1` (projektweiter Standard, anti-aliasing
/// und Schrift-Raster sind plattformabhängig):
///
/// ```sh
/// flutter test --dart-define=GOLDENS=1 --update-goldens test/golden/runden_ende_golden_test.dart
/// flutter test --dart-define=GOLDENS=1 test/golden/runden_ende_golden_test.dart
/// ```
///
/// Seit Issue #4 liegt die Rundenende-Golden-Suite hier (eine Datei je Screen,
/// AP10); die frühere Golden-Prüfung in `ap9_rundenende_abnahme_test.dart`
/// (AP9-4) und ihre beiden PNGs sind damit überholt.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final enabled = goldensAktiv();

  setUpAll(ladeBilderbuchSchriften);

  const groessen = <(String, Size)>[
    ('800x1280', Size(800, 1280)),
    ('600x960', Size(600, 960)),
  ];

  /// Ergebnis wie nach der ersten Schatzsuche-Runde (AP9): sechs Truhen,
  /// drei Sterne, +8 XP.
  final schatzErgebnis = schatz.RundenErgebnis(
    klasse: 1,
    truhenZahl: 6,
    geoeffneteTruhen: 6,
    versuche: 6,
    xp: 8,
    sterne: 3,
    dauerSekunden: 30,
  );

  /// Ergebnis wie nach der ersten Markt-Runde (AP9): fünf Aufträge, drei
  /// Sterne, +5 XP, +7 Münzen.
  final marktErgebnis = markt.MarktErgebnis(
    klasse: 1,
    auftraegeZahl: 5,
    erledigteAuftraege: 5,
    versuche: 6,
    xp: 5,
    muenzBonus: 7,
    sterne: 3,
  );

  RundenEndeViewData datenFuer(RundenEndeStickerArt art) => switch (art) {
    RundenEndeStickerArt.schatz => RundenEndeViewData.schatzsuche(
      ergebnis: schatzErgebnis,
      stickerIndex: 0,
    ),
    RundenEndeStickerArt.markt => RundenEndeViewData.markt(
      ergebnis: marktErgebnis,
      stickerIndex: 0,
    ),
    RundenEndeStickerArt.urkunde => throw ArgumentError('nur Schatz/Markt'),
  };

  /// Das Motiv der [welt], dessen Grafik `StickerKatalog.stickerFuer` für den
  /// ersten Sticker der [art] liefert – über den Asset-Pfad aufgelöst, dieselbe
  /// Quelle, aus der `SpielStickerBild` zeichnet.
  welten.StickerMotiv motivDerGrafik(
    RundenEndeStickerArt art,
    StickerWelt welt,
  ) {
    final asset = StickerKatalog.stickerFuer(art, 0, welt);
    return welten.StickerKatalog.motiveFuer(welt)
        .singleWhere((m) => m.assetPfad == asset);
  }

  /// Hängt das Rundenende wie in der App auf: [StickerWeltScope] mit der
  /// gewählten [welt] über dem Screen, Lautsprecher-Knopf wie in den Spielen,
  /// Konfetti in Ruhe (kein Pumpen nötig, Golden bleibt deterministisch).
  Future<void> pumpe(
    WidgetTester tester, {
    required RundenEndeViewData daten,
    required StickerWelt welt,
    required Size groesse,
  }) async {
    tester.view.physicalSize = groesse;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final zustand = WeltZustand(store: InMemoryStickerWeltStore(initial: welt));
    addTearDown(zustand.dispose);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Wizzydo',
        theme: AppTheme.bilderbuch,
        home: StickerWeltScope(
          controller: zustand,
          child: Scaffold(
            body: RundenEndeScreen(
              daten: daten,
              onNochmal: () {},
              onFertig: () {},
              onTon: () {},
              onTonLang: () {},
              animate: false,
            ),
          ),
        ),
      ),
    );
    await dekodiereBilder(tester);
    await tester.pump(const Duration(milliseconds: 400));
    await dekodiereBilder(tester);
  }

  /// Asset-Pfade aller Sticker-Grafiken im Rundenende.
  List<String> stickerAssets(WidgetTester tester) => find
      .descendant(
        of: find.byType(RundenEndeScreen),
        matching: find.byType(Image),
      )
      .evaluate()
      .map((e) => assetVon(e.widget as Image))
      .whereType<String>()
      .where((a) => a.startsWith('assets/ui/sticker_'))
      .toList();

  for (final welt in StickerWelt.values) {
    for (final art in const <RundenEndeStickerArt>[
      RundenEndeStickerArt.schatz,
      RundenEndeStickerArt.markt,
    ]) {
      final motiv = motivDerGrafik(art, welt);

      for (final (name, groesse) in groessen) {
        final datei = '${welt.schluessel}_${art.name}_$name';

        testWidgets(
          'Rundenende $name dp, ${welt.titel}, ${art.name}-Sticker 1: '
          '„${motiv.name}“ neben der Grafik ${motiv.assetPfad} – '
          'Golden rundenende_$datei.png, kein Überlauf',
          (tester) async {
            await pumpe(
              tester,
              daten: datenFuer(art),
              welt: welt,
              groesse: groesse,
            );

            expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
            expect(find.text('Runde geschafft!'), findsOneWidget);
            expect(
              tester
                  .widget<Text>(
                    find.byKey(ValueKey<String>('${art.name}-sticker-name')),
                  )
                  .data,
              motiv.name,
              reason: 'Neben der Grafik steht der Name des Motivs',
            );
            expect(stickerAssets(tester), [
              motiv.assetPfad,
            ], reason: 'Genau die Grafik, die der Name bezeichnet');

            if (enabled) await pruefeRundenEndeGolden(tester, datei);
          },
        );
      }
    }
  }
}

/// Pixel-Vergleich des Rundenendes mit `goldens/rundenende_<name>.png`. Der
/// Pfad steht als Literal direkt im Aufruf (eine Zeile, ohne Folgekomma): Die
/// Wachtests AP10-24a und Testsuite-Wachtest finden die Golden-Referenz eines
/// Screens nur in der Form `matchesGoldenFile('goldens/…')`.
Future<void> pruefeRundenEndeGolden(WidgetTester tester, String name) async {
  await expectLater(
    find.byType(RundenEndeScreen),
    matchesGoldenFile('goldens/rundenende_$name.png'),
  );
}
