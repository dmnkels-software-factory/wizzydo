import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/markt/kasse.dart';
import 'package:lernolino/ui/muenz_groesse.dart';
import 'package:lernolino/ui/screens/market/geld_schlitten.dart';
import 'package:lernolino/ui/screens/market/geld_stueck.dart';
import 'package:lernolino/ui/screens/market/tisch_karte.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:material_ui/material_ui.dart';

import '../golden/golden_helfer.dart';

/// Zentrale Münz-Größenregel (Issue #44 AP3, Entwurf Abschnitt 7): Die
/// eingetragene Pixelbreite jeder der fünf Münz-Dateien stimmt mit dem
/// IHDR-Header ihrer PNG überein (dart:io, Bytes 16–23); [muenzGroesse] ist
/// linear in der Pixelbreite, die größte Münze erhält die Basisgröße, die
/// kleinste bleibt bei Entwurfsgröße mindestens 48 dp groß, und das Verhältnis
/// 2 € zu 1 € entspricht den echten 25,75 zu 23,25 mm. Am Geld-Schlitten und
/// auf der Tisch-Karte stehen die Münzen der Kasse (1 €, 2 €) genau in diesem
/// Pixelverhältnis – und die fünf Münzen nebeneinander (`EuroMuenze.nachRegel`)
/// im echten Größenverhältnis, Scheine unverändert nach dem Schein-Verhältnis.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Breite und Höhe aus dem IHDR-Header einer PNG (Byte 16–23, big-endian).
  (int, int) ihdr(String pfad) {
    final b = File(pfad).readAsBytesSync();
    expect(b.sublist(0, 8), <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
        reason: '$pfad ist eine PNG-Datei');
    int u32(int o) => (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];
    return (u32(16), u32(20));
  }

  group('muenzBild (Tabelle: Asset und Pixelbreite)', () {
    test('führt alle fünf Münzen mit den übernommenen Dateien', () {
      expect(muenzBild.keys, unorderedEquals(Muenzwert.values));
      expect(muenzAsset(Muenzwert.c10), BilderbuchAssets.muenzeC10);
      expect(muenzAsset(Muenzwert.c20), BilderbuchAssets.muenzeC20);
      expect(muenzAsset(Muenzwert.c50), BilderbuchAssets.muenzeC50);
      expect(muenzAsset(Muenzwert.e1), BilderbuchAssets.muenzeE1);
      expect(muenzAsset(Muenzwert.e2), BilderbuchAssets.muenzeE2);
    });

    test('eingetragene Pixelbreite je Münz-Datei == Breite aus dem PNG-IHDR', () {
      for (final w in Muenzwert.values) {
        final pfad = muenzAsset(w);
        final (breite, hoehe) = ihdr(pfad);
        expect(pixelBreite(w), breite,
            reason: '$pfad: eingetragene Breite ${pixelBreite(w)}, IHDR $breite');
        expect(hoehe, breite, reason: '$pfad ist quadratisch (Münze rund)');
      }
    });

    test('die Pixelmaße sind die der gelieferten Dateien (345 … 438 px)', () {
      expect(<Muenzwert, int>{for (final w in Muenzwert.values) w: pixelBreite(w)}, <Muenzwert, int>{
        Muenzwert.c10: 345,
        Muenzwert.c20: 384,
        Muenzwert.c50: 415,
        Muenzwert.e1: 399,
        Muenzwert.e2: 438,
      });
    });

    test('größte und kleinste Münze nach Pixelbreite: 2 € und 10 Cent', () {
      int breite(Muenzwert w) => pixelBreite(w);
      expect(pixelBreite(groessteMuenze), Muenzwert.values.map(breite).reduce((a, b) => a > b ? a : b));
      expect(pixelBreite(kleinsteMuenze), Muenzwert.values.map(breite).reduce((a, b) => a < b ? a : b));
      expect(groessteMuenze, Muenzwert.e2);
      expect(kleinsteMuenze, Muenzwert.c10);
    });
  });

  group('muenzGroesse (Anzeigegröße aus der Pixelbreite)', () {
    test('die größte Münze erhält die Basisgröße', () {
      for (final basis in <double>[1, 48, 88, 110, 206]) {
        expect(muenzGroesse(groessteMuenze, basis), closeTo(basis, 1e-9));
      }
    });

    test('linear in der Pixelbreite: Größenverhältnis == Pixelverhältnis', () {
      const basis = 110.0;
      for (final a in Muenzwert.values) {
        for (final b in Muenzwert.values) {
          expect(muenzGroesse(a, basis) / muenzGroesse(b, basis),
              closeTo(pixelBreite(a) / pixelBreite(b), 1e-12),
              reason: '$a zu $b');
        }
      }
      // Doppelte Basis, doppelte Münze.
      for (final w in Muenzwert.values) {
        expect(muenzGroesse(w, 2 * basis), closeTo(2 * muenzGroesse(w, basis), 1e-9));
      }
    });

    test('echte Reihenfolge: 2 € > 50 Cent > 1 € > 20 Cent > 10 Cent', () {
      final reihenfolge = Muenzwert.values.toList()
        ..sort((a, b) => muenzGroesse(b, 100).compareTo(muenzGroesse(a, 100)));
      expect(reihenfolge, <Muenzwert>[Muenzwert.e2, Muenzwert.c50, Muenzwert.e1, Muenzwert.c20, Muenzwert.c10]);
    });

    test('2 € zu 1 € wie die echten 25,75 zu 23,25 mm (nicht mehr Faktor 1,1)', () {
      final faktor = muenzGroesse(Muenzwert.e2, 1) / muenzGroesse(Muenzwert.e1, 1);
      expect(faktor, closeTo(25.75 / 23.25, 0.02));
      expect(faktor, closeTo(438 / 399, 1e-9));
    });

    test('größte Münze behält näherungsweise die bisherige Größe, kleinste ≥ 48 dp', () {
      // Entwurf 06: Tisch 1 € 80 / 2 € 88, Schlitten 1 € 100 / 2 € 110 – die
      // Basisgröße ist jetzt die der 2-€-Münze; die 1-€-Münze bleibt in Toleranz.
      expect(muenzGroesse(Muenzwert.e2, BilderbuchMasse.tischMuenze), closeTo(88, 1e-9));
      expect(muenzGroesse(Muenzwert.e1, BilderbuchMasse.tischMuenze), closeTo(80, 0.5));
      expect(muenzGroesse(Muenzwert.e2, BilderbuchMasse.schlittenMuenze), closeTo(110, 1e-9));
      expect(muenzGroesse(Muenzwert.e1, BilderbuchMasse.schlittenMuenze), closeTo(100, 0.5));
      for (final basis in <double>[BilderbuchMasse.tischMuenze, BilderbuchMasse.schlittenMuenze]) {
        expect(muenzGroesse(kleinsteMuenze, basis), greaterThanOrEqualTo(48), reason: 'Basis $basis');
      }
    });

    test('EuroGeld ordnet die Nennwerte der Kasse zu: 1 € und 2 € sind Münzen', () {
      expect(EuroGeld.muenzwertFuer(1), Muenzwert.e1);
      expect(EuroGeld.muenzwertFuer(2), Muenzwert.e2);
      expect(EuroGeld.muenzwertFuer(5), isNull);
      expect(EuroGeld.muenzwertFuer(10), isNull);
      expect(EuroGeld.istMuenze(1), isTrue);
      expect(EuroGeld.istMuenze(2), isTrue);
      expect(EuroGeld.istMuenze(5), isFalse);
      expect(EuroGeld.assetFuer(1), BilderbuchAssets.muenzeE1);
      expect(EuroGeld.assetFuer(2), BilderbuchAssets.muenzeE2);
      expect(EuroGeld.assetFuer(5), BilderbuchAssets.schein5);
      expect(EuroGeld.assetFuer(50), BilderbuchAssets.schein50);
      expect(EuroGeld.assetFuer(100), BilderbuchAssets.schein100);
      expect(EuroGeld.assetFuer(200), BilderbuchAssets.schein200);
      expect(EuroGeld.assetFuer(500), BilderbuchAssets.schein500);
      expect(EuroGeld.assetFuer(7), isNull);
      expect(EuroGeld.assetFuer(1000), isNull, reason: 'kein 1000-€-Schein (Issue #111)');
      expect(EuroGeld.muenzGroesseFuer(1, 110), muenzGroesse(Muenzwert.e1, 110));
      expect(EuroGeld.muenzGroesseFuer(2, 110), 110);
    });
  });

  /// Asset-Pfad eines `Image`-Widgets (auch unter `ResizeImage`).
  String assetVon(Image image) {
    final provider = image.image;
    if (provider is AssetImage) return provider.assetName;
    if (provider is ResizeImage && provider.imageProvider is AssetImage) {
      return (provider.imageProvider as AssetImage).assetName;
    }
    fail('Kein Asset-Bild: $image');
  }

  Finder bildMit(String asset) => find.byWidgetPredicate((w) => w is Image && assetVon(w) == asset);

  Widget flaeche(Widget kind, {Size groesse = const Size(800, 1280)}) {
    final skala = BilderbuchSkala.fuer(groesse);
    return MaterialApp(
      theme: AppTheme.bilderbuch,
      home: Scaffold(
        backgroundColor: BilderbuchFarben.karte,
        body: BilderbuchSkala(
          faktor: skala,
          child: Align(alignment: Alignment.topCenter, child: kind),
        ),
      ),
    );
  }

  void stelleAnsichtEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Bildschirmfoto für die Sichtprüfung (kein Kriterium) nach dem Muster der
  /// Abnahme-Helfer: Grafiken dekodiert, Schriften geladen, immer neu
  /// geschrieben unter `build/abnahme-bilder/`.
  Future<void> bildschirmfoto(WidgetTester tester, String name) async {
    await ladeBilderbuchSchriften();
    await dekodiereBilder(tester);
    await tester.pump(const Duration(milliseconds: 400));
    Directory('build/abnahme-bilder').createSync(recursive: true);
    final vorher = autoUpdateGoldenFiles;
    autoUpdateGoldenFiles = true;
    try {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } finally {
      autoUpdateGoldenFiles = vorher;
    }
  }

  for (final (name, groesse) in <(String, Size)>[
    ('600x960', const Size(600, 960)),
    ('800x1280', const Size(800, 1280)),
  ]) {
    final skala = BilderbuchSkala.fuer(groesse);

    testWidgets('die fünf Münzen nebeneinander im echten Größenverhältnis ($name dp)', (tester) async {
      stelleAnsichtEin(tester, groesse);
      final reihenfolge = Muenzwert.values;
      await tester.pumpWidget(flaeche(
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < reihenfolge.length; i++) ...[
                if (i > 0) const SizedBox(width: 18),
                EuroMuenze.nachRegel(reihenfolge[i], basis: BilderbuchMasse.schlittenMuenze * skala),
              ],
            ],
          ),
        ),
        groesse: groesse,
      ));
      // Jede Münze zeigt ihre Grafik, rund, nie verzerrt.
      for (final w in reihenfolge) {
        final finder = bildMit(muenzAsset(w));
        expect(finder, findsOneWidget, reason: '${muenzAsset(w)} fehlt');
        final image = tester.widget<Image>(finder);
        expect(image.fit, BoxFit.contain);
        final r = tester.getRect(finder);
        expect(r.width, closeTo(muenzGroesse(w, BilderbuchMasse.schlittenMuenze * skala), 0.01));
        expect(r.height, closeTo(r.width, 0.01), reason: '$w ist rund');
      }
      // Größenverhältnis je Paar == Pixelverhältnis der PNGs.
      final breiten = <Muenzwert, double>{
        for (final w in reihenfolge) w: tester.getRect(bildMit(muenzAsset(w))).width,
      };
      for (final a in reihenfolge) {
        for (final b in reihenfolge) {
          expect(breiten[a]! / breiten[b]!, closeTo(pixelBreite(a) / pixelBreite(b), 0.005), reason: '$a zu $b');
        }
      }
      // Unten bündig (Cent-Stücke kleiner als die Euro-Münzen) und nichts läuft über.
      for (final w in reihenfolge) {
        expect(tester.getRect(bildMit(muenzAsset(w))).bottom, lessThanOrEqualTo(groesse.height));
        expect(tester.getRect(bildMit(muenzAsset(w))).right, lessThanOrEqualTo(groesse.width));
      }
      expect(tester.takeException(), isNull);
      await bildschirmfoto(tester, 'ap3-muenzen-verhaeltnis-$name');
    });

    testWidgets('Geld-Schlitten: 1 € und 2 € im Pixelverhältnis der PNGs ($name dp)', (tester) async {
      stelleAnsichtEin(tester, groesse);
      final kasse = Kasse.fuerKlasse(1);
      await tester.pumpWidget(flaeche(
        Padding(
          padding: EdgeInsets.symmetric(horizontal: BilderbuchMasse.marktKnopfAussen * skala),
          child: GeldSchlitten(stuecke: kasse.geldStuecke, onHinlegen: (_) {}),
        ),
        groesse: groesse,
      ));
      final e1 = tester.getRect(bildMit(BilderbuchAssets.muenzeE1));
      final e2 = tester.getRect(bildMit(BilderbuchAssets.muenzeE2));
      // 2 € ist die größte Münze: Basisgröße (110 × Skala, ungeschrumpft bei drei Stücken).
      expect(e2.width, closeTo(BilderbuchMasse.schlittenMuenze * skala, 0.5));
      expect(e1.width / e2.width, closeTo(pixelBreite(Muenzwert.e1) / pixelBreite(Muenzwert.e2), 0.005));
      expect(e1.height, closeTo(e1.width, 0.01));
      // Touch-Flächen bleiben mindestens 72 × 72 dp.
      for (final s in kasse.geldStuecke) {
        final r = tester.getRect(find.byKey(ValueKey<String>('markt-${s.istSchein ? 'schein' : 'muenze'}-${s.wert}')));
        expect(r.width, greaterThanOrEqualTo(72), reason: '${s.wert} € breit');
        expect(r.height, greaterThanOrEqualTo(72), reason: '${s.wert} € hoch');
      }
      // Scheine unverändert nach dem Schein-Verhältnis.
      final schein5 = tester.getRect(bildMit(BilderbuchAssets.schein5));
      expect(schein5.width / schein5.height, closeTo(EuroGeld.scheinVerhaeltnis, 0.01));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Tisch-Karte: 1 € und 2 € im Pixelverhältnis, Schein unverändert ($name dp)', (tester) async {
      stelleAnsichtEin(tester, groesse);
      final kasse = Kasse.fuerKlasse(1);
      GeldStueck stueck(int wert) =>
          kasse.geldStuecke.firstWhere((s) => s.wert == wert);
      await tester.pumpWidget(flaeche(
        Padding(
          padding: const EdgeInsets.all(8),
          child: TischKarte(
            gelegt: [stueck(10), stueck(2), stueck(1)],
            summe: 13,
            zeile: 'Auf dem Tisch',
            falsch: false,
            lob: false,
          ),
        ),
        groesse: groesse,
      ));
      final e1 = tester.getRect(bildMit(BilderbuchAssets.muenzeE1));
      final e2 = tester.getRect(bildMit(BilderbuchAssets.muenzeE2));
      // Der Schein liegt gedreht (−4°) auf dem Tisch – seine Größe ist die des
      // Bild-Widgets selbst (Rechtecke gedrehter Widgets verzerren getRect).
      final schein10 = tester.widget<Image>(bildMit(BilderbuchAssets.schein10));
      final schein10Breite = schein10.width!;
      final schein10Hoehe = schein10.height!;
      // Das Tisch-Layout schrumpft alle Stücke mit demselben Faktor (hier durch
      // die breite Test-Schrift): Münzen zueinander im Pixelverhältnis, und
      // Münze zu Schein wie 2 € 88 zu Schein 190 des Entwurfs (Schein unverändert).
      expect(e1.width / e2.width, closeTo(pixelBreite(Muenzwert.e1) / pixelBreite(Muenzwert.e2), 0.005));
      expect(e1.height, closeTo(e1.width, 0.01));
      expect(e2.width, greaterThan(e1.width));
      expect(e2.width / schein10Breite, closeTo(BilderbuchMasse.tischMuenze / BilderbuchMasse.tischSchein, 0.005));
      expect(schein10Breite / schein10Hoehe, closeTo(EuroGeld.scheinVerhaeltnis, 0.01));
      expect(tester.takeException(), isNull);
      await bildschirmfoto(tester, 'ap3-muenzen-tisch-$name');
    });
  }
}
