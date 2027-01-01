import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_karte.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatzsuche_screen.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahme Issue #10 AP1 – Schatzkarte: Baumkronen schweben neben den Stämmen.
///
/// Akzeptanzkriterien der Spezifikation:
///
/// - **AK1** – „Jeder Stamm reicht sichtbar in seine Krone“: Auf der
///   Schatzkarte der laufenden App stehen beide Bäume mit Stamm und Krone
///   verbunden; zwischen Krone und Stamm ist keine Lücke mehr.
/// - **AK2** – Die Stämme beginnen oben bei y=446 (Höhe 48) bzw. y=866
///   (Höhe 46), unten und in der Breite unverändert; wo Stamm und Krone
///   überlappen, ist die Krone zu sehen.
/// - **AK3** – Ein Abnahmetest in `test/abnahme/` prüft AK1 und AK2 direkt an
///   `assets/ui/bg_karte.png` (Pixelprüfung, gleiche Bildmaße wie bisher) und
///   schlägt mit dem Bildstand vor der Änderung fehl.
///
/// Maßgeblich sind die Vorgaben des Owners und der Spezifikation, nicht der
/// Code: Die Karte stammt aus `docs/design/quellen/art.py` (Entwurfs-Rahmen
/// 800 × 1280), das PNG steht mit dem Faktor 2 daneben (1600 × 2560). Ein
/// Stamm „M200 446 h22 v48“ füllt also die PNG-Spalten 400–443 von Zeile 892
/// bis 987, „M610 866 h20 v46“ die Spalten 1220–1259 von 1732 bis 1823.
/// Farben aus der Quelle: Stamm #A0662E, Krone #7FD98C. Die Kronenkreise
/// (210, 420) r 34 und (620, 840) r 34 – dazu (590, 866) r 24 – decken die
/// Stamm-Spitzen: Der Stamm ist dort sichtbar, wo die Krone endet (Zeile 908
/// bzw. 1748), davor zeigen die Zeilen 892–900 bzw. 1732–1740 in allen
/// Stamm-Spalten reine Krone, bis zur gekrümmten Kronenkante die weiche
/// Kante aus Krone und Stamm.
/// Die früheren Lücken lagen zwischen Kronenkante und alter Stamm-Oberkante
/// (y=470 bzw. 890), also in den Zeilen 908–939 bzw. 1748–1779 – dort muss
/// jetzt Stamm stehen. Beim zweiten Baum reicht der kleine Kronenkreis bis
/// Spalte 1227 und bis Zeile 1765 in den Stamm; deshalb wird dort „reiner
/// Stamm“ erst ab Spalte 1228 bzw. „volle Breite“ erst ab Zeile 1766 geprüft.
///
/// Die Prüfpixel werden direkt im PNG gemessen (dekodiert über `dart:ui`,
/// kein neues Paket); ein Golden kann die Änderung nicht belegen, weil er
/// immer vom aktuellen Bild entsteht. Die Gegenprobe rekonstruiert den alten
/// Stand (Sand in den Stamm-Verlängerungen) und verlangt, dass dieselbe
/// Prüfung ihn als Lücke erkennt.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const asset = BilderbuchAssets.bgKarte;
  const quelle = 'docs/design/quellen/art.py';

  /// Bisherige Bildmaße des PNG (1600 px breit wie alle Hintergründe).
  const pngBreite = 1600;
  const pngHoehe = 2560;

  // ---- AK3: gleiche Bildmaße wie bisher ----------------------------------

  test(
    'Issue10-AP1-AK3: assets/ui/bg_karte.png hat die bisherigen Bildmaße '
    '1600 × 2560 (PNG-Kopf und dekodiertes Bild)',
    () async {
      final bytes = File(asset).readAsBytesSync();
      const magic = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
      expect(bytes.length, greaterThan(24), reason: '$asset ist zu kurz');
      for (var i = 0; i < magic.length; i++) {
        expect(bytes[i], magic[i], reason: '$asset ist kein PNG (Byte $i)');
      }
      expect(String.fromCharCodes(bytes.sublist(12, 16)), 'IHDR');
      final kopf = ByteData.sublistView(bytes, 16, 24);
      expect(kopf.getUint32(0), pngBreite, reason: '$asset: IHDR-Breite');
      expect(kopf.getUint32(4), pngHoehe, reason: '$asset: IHDR-Höhe');

      final bild = await dekodiere(asset);
      expect(bild.breite, pngBreite, reason: 'dekodierte Breite');
      expect(bild.hoehe, pngHoehe, reason: 'dekodierte Höhe');
      expect(bild.pixels.length, pngBreite * pngHoehe * 4);
    },
  );

  // ---- AK2/AK1 am Pixel: beide Stämme reichen in ihre Kronen --------------

  for (final baum in baeume) {
    test(
      'Issue10-AP1-AK2/AK3: ${baum.name} – PNG-Pixelprüfung: Stamm von '
      'y=${baum.oberkante} bis ${baum.unterkante} (${baum.breite} breit) '
      'reicht ohne Lücke in die Krone, die Krone überdeckt die Spitze, die '
      'frühere Lückenstelle (ab y=${baum.lueckeVon}) ist Stamm',
      () async {
        final bild = await dekodiere(asset);
        final probleme = pruefeBaum(bild, baum);
        expect(
          probleme,
          isEmpty,
          reason: '${baum.name} reicht nicht in seine Krone:\n'
              '${probleme.take(12).join('\n')}',
        );
      },
    );
  }

  // ---- AK3: Gegenprobe – der alte Stand (Lücke) fällt durch ---------------

  test(
    'Issue10-AP1-AK3 Gegenprobe: dieselbe Prüfung erkennt den Bildstand vor '
    'der Änderung (Sand in den Stamm-Verlängerungen) als Lücke',
    () async {
      final bild = await dekodiere(asset);
      final alt = bild.kopie();
      // Alter Stand: Die Stämme begannen erst bei y=470 bzw. 890; darüber
      // stand Sand (die Kronen sind unverändert). Die Verlängerungsflächen
      // werden mit dem Sand daneben gefüllt – alles, was nicht Krone ist.
      for (final baum in baeume) {
        final links = baum.links * pngFaktor;
        final rechts = (baum.links + baum.breite) * pngFaktor - 1;
        for (var y = baum.oberkante * pngFaktor;
            y < baum.alteOberkante * pngFaktor;
            y++) {
          for (var x = links; x <= rechts; x++) {
            if (!ist(alt.at(x, y), kroneFarbe)) {
              alt.setze(x, y, alt.at(rechts + 6, y));
            }
          }
        }
      }
      for (final baum in baeume) {
        final probleme = pruefeBaum(alt, baum);
        expect(
          probleme,
          isNotEmpty,
          reason: '${baum.name}: Mit der alten Lücke muss die Prüfung '
              'durchfallen.',
        );
        expect(
          probleme.any((p) => p.contains('Lückenstelle')),
          isTrue,
          reason: '${baum.name}: Die alte Lückenstelle muss als solche '
              'erkannt werden:\n${probleme.take(6).join('\n')}',
        );
        expect(
          probleme.any((p) => p.startsWith('Lücke zwischen')),
          isTrue,
          reason: '${baum.name}: Die Lücke zwischen Krone und Stamm muss '
              'erkannt werden',
        );
      }
      // Das echte Bild besteht dieselbe Prüfung.
      for (final baum in baeume) {
        expect(pruefeBaum(bild, baum), isEmpty, reason: baum.name);
      }
    },
  );

  // ---- Vorgabe des Owners an die Quelle -----------------------------------

  test(
    'Issue10-AP1-Quelle: bg_karte in art.py zeichnet beide Stämme ab '
    'y=446 (Höhe 48) bzw. y=866 (Höhe 46) – unten und in der Breite '
    'unverändert – und vor den Kronen',
    () {
      final text = File(quelle).readAsStringSync();
      final von = text.indexOf('def bg_karte():');
      expect(von, greaterThanOrEqualTo(0), reason: '$quelle: bg_karte fehlt');
      final bis = text.indexOf('\ndef ', von + 1);
      expect(bis, greaterThan(von), reason: '$quelle: Ende von bg_karte');
      final fn = text.substring(von, bis);
      // Pfad-Kommandos der Stämme (oben 446/866, Höhe 48/46, Breite 22/20,
      // unten 494/912) – wörtlich die Vorgabe „M200 446 h22 v48“ und
      // „M610 866 h20 v46“.
      expect(fn, contains('M200 446 h22 v48 h-22z'));
      expect(fn, contains('M610 866 h20 v46 h-20z'));
      expect(fn, isNot(contains('M200 470 h22 v24')));
      expect(fn, isNot(contains('M610 890 h20 v22')));
      // Stämme stehen vor den Kronen (Gruppe mit fill="#7FD98C").
      final kronen = fn.indexOf('fill="#7FD98C"');
      expect(kronen, greaterThan(0), reason: '$quelle: Kronen-Gruppe');
      for (final stamm in const ['M200 446 h22 v48', 'M610 866 h20 v46']) {
        final stelle = fn.indexOf(stamm);
        expect(stelle, greaterThanOrEqualTo(0), reason: '$quelle: $stamm');
        expect(
          stelle,
          lessThan(kronen),
          reason: '$stamm muss vor den Kronen gezeichnet werden',
        );
      }
    },
  );

  // ---- AK1: In der laufenden App ------------------------------------------

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const geraete = <(String, Size)>[
    ('600x960', Size(600, 960)),
    ('800x1280', Size(800, 1280)),
  ];

  /// Seed der Test-Seam `LernolinoApp(schatzSeed:)` – Aufgaben stehen fest.
  const seed = 42;

  /// Truhen einer Klasse-1-Runde (je Truhe Glühen-Silhouette und Truhe).
  const truhenDerRunde = 6;

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Der gemalte Bereich des Hintergrunds (1600 × 2560) mit `BoxFit.cover`
  /// und unten ausgerichtet in [box] – in logischen Koordinaten.
  Rect kartenAbbildung(Rect box) {
    final massstab = math.max(box.width / pngBreite, box.height / pngHoehe);
    final breite = pngBreite * massstab;
    final hoehe = pngHoehe * massstab;
    return Rect.fromLTWH(
      box.center.dx - breite / 2,
      box.bottom - hoehe,
      breite,
      hoehe,
    );
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> bildschirmfoto(WidgetTester tester, String name) async {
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

  /// Eine Aufnahme des Bildschirms (physische Pixel, Muster `captureImage`).
  Future<ui.Image> aufnahme(WidgetTester tester) async {
    final wurzel = tester.binding.renderViews.first;
    final ebene = wurzel.debugLayer! as OffsetLayer;
    return (await tester.runAsync(() => ebene.toImage(wurzel.paintBounds)))!;
  }

  /// Vergrößerter Ausschnitt der Aufnahme nach `build/abnahme-bilder/`
  /// (kein Prüfkriterium) – [ausschnitt] in Pixeln der Aufnahme.
  Future<void> schreibeAusschnitt(
    WidgetTester tester,
    ui.Image quelle,
    String name,
    Rect ausschnitt, {
    double vergroesserung = 2,
  }) async {
    final png = await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      final ziel = Rect.fromLTWH(
        0,
        0,
        ausschnitt.width * vergroesserung,
        ausschnitt.height * vergroesserung,
      );
      canvas.drawImageRect(quelle, ausschnitt, ziel, ui.Paint());
      final bild = await recorder
          .endRecording()
          .toImage(ziel.width.round(), ziel.height.round());
      try {
        return await bild.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        bild.dispose();
      }
    });
    Directory('build/abnahme-bilder').createSync(recursive: true);
    File(
      'build/abnahme-bilder/$name.png',
    ).writeAsBytesSync(png!.buffer.asUint8List());
  }

  setUpAll(ladeBilderbuchSchriften);

  for (final (name, groesse) in geraete) {
    testWidgets(
      'Issue10-AP1-AK1: App starten → Karte „Schatzsuche“ → auf der '
      'Schatzkarte reichen beide Stämme sichtbar in ihre Kronen, keine Lücke '
      '($name dp, echte App)',
      (tester) async {
        stelleGroesseEin(tester, groesse);
        await tester.pumpWidget(const LernolinoApp(schatzSeed: seed));
        await tester.pump(const Duration(milliseconds: 400));
        erwarteHomeScreen(tester);
        await dekodiereBilder(tester);

        // Das Kind tippt auf dem Home die Karte „Schatzsuche“.
        final einstieg = find.byKey(homeSchatzsuche).hitTestable();
        expect(einstieg, findsOneWidget);
        await tester.tap(einstieg);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        final screen = find.byType(SchatzsucheScreen);
        expect(
          screen.hitTestable(),
          findsOneWidget,
          reason: 'Die Karte „Schatzsuche“ öffnet die Schatzsuche.',
        );

        // Die Welt füllt die Zahl der Truhen erst nach dem Laden (onLoad).
        final truhen = find.descendant(
          of: find.byType(SchatzKarte),
          matching: bildMitAsset(BilderbuchAssets.truhe),
        );
        for (var i = 0;
            i < 30 && truhen.evaluate().length < 2 * truhenDerRunde;
            i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(truhen, findsNWidgets(2 * truhenDerRunde));
        await dekodiereBilder(tester);
        expect(tester.takeException(), isNull);

        // Hintergrund `bg_karte` füllt den Screen (BoxFit.cover, unten).
        final karte = find.descendant(
          of: screen,
          matching: bildMitAsset(asset),
        );
        expect(karte, findsOneWidget, reason: 'Hintergrund bg_karte');
        final abbildung = kartenAbbildung(tester.getRect(karte.first));
        expect(abbildung.width, closeTo(groesse.width, 1));
        expect(abbildung.height, closeTo(groesse.height, 1));
        final massstab = abbildung.width / pngBreite;

        final bild = await aufnahme(tester);
        addTearDown(bild.dispose);
        final bytes = await tester.runAsync(
          () => bild.toByteData(format: ui.ImageByteFormat.rawStraightRgba),
        );
        final pixels = bytes!.buffer.asUint8List();
        final proDp = bild.width / groesse.width; // Aufnahme-Pixel je dp

        /// Farbe auf dem Bildschirm an der Stelle eines PNG-Pixels der Karte.
        Color farbe(int pngX, int pngY) {
          final x = ((abbildung.left + pngX * massstab) * proDp).round();
          final y = ((abbildung.top + pngY * massstab) * proDp).round();
          final i = (y * bild.width + x) * 4;
          return Color.fromARGB(255, pixels[i], pixels[i + 1], pixels[i + 2]);
        }

        /// Logischer Bildschirmpunkt eines PNG-Pixels der Karte.
        Offset punkt(int pngX, int pngY) => Offset(
          abbildung.left + pngX * massstab,
          abbildung.top + pngY * massstab,
        );

        // Sichtprüfung mit Toleranz 30: Über der Karte liegt das warme
        // Glühen der aktuellen Truhe, das darf den Stamm in ihrer Nähe leicht
        // tönen; Sand (≈ 252,225,169), Krone (127,217,140) und Stamm
        // (160,102,46) liegen aber weit über 30 Kanäle auseinander.
        const sichtbar = 30;
        for (final baum in baeume) {
          final lueckeMitte =
              (baum.lueckeVon + baum.alteOberkante) * pngFaktor ~/ 2;

          // Frühere Lückenstelle: Stamm sichtbar (kein Sand).
          for (final x in baum.sichtSpalten) {
            final c = farbe(x, lueckeMitte);
            expect(
              ist(c, stammFarbe, toleranz: sichtbar),
              isTrue,
              reason: '${baum.name}: Frühere Lückenstelle (PNG $x/'
                  '$lueckeMitte, ${punkt(x, lueckeMitte)} auf dem Bildschirm) '
                  'muss den Stamm zeigen: $c statt $stammFarbe',
            );
          }
          // Krone über dem Stamm: grün (Kreismitte der Krone).
          final krone = farbe(baum.kroneSpalte, baum.kroneZeile);
          expect(
            ist(krone, kroneFarbe, toleranz: sichtbar),
            isTrue,
            reason: '${baum.name}: Krone über dem Stamm zeigt $krone statt '
                '$kroneFarbe',
          );
          // Stamm unterhalb der alten Oberkante (unverändert): Stamm.
          final stammUnten = farbe(
            baum.sichtSpalten.first,
            (baum.alteOberkante + 8) * pngFaktor,
          );
          expect(
            ist(stammUnten, stammFarbe, toleranz: sichtbar),
            isTrue,
            reason: '${baum.name}: Stamm unter der alten Oberkante: '
                '$stammUnten statt $stammFarbe',
          );
          // Neben dem Stamm: Sand – der Stamm ist nicht breiter geworden.
          final neben = farbe(baum.sandSpalte, lueckeMitte);
          expect(
            ist(neben, stammFarbe, toleranz: 60),
            isFalse,
            reason: '${baum.name}: Neben dem Stamm liegt Sand, nicht Stamm: '
                '$neben',
          );

          // Keine Lücke auf dem Bildschirm: die Stamm-Spalte von der Ober-
          // kante bis zur Unterkante – jeder Pixel liegt auf der Verbindung
          // Krone → Stamm (ist Krone, Stamm oder ihre weiche Kante).
          final luecken = <String>[];
          for (var y = baum.oberkante * pngFaktor;
              y < baum.unterkante * pngFaktor;
              y++) {
            final c = farbe(baum.scanSpalte, y);
            if (abstandZurVerbindung(c) > sichtbar) {
              luecken.add('Zeile ${y ~/ pngFaktor} (Entwurf) bei '
                  '${punkt(baum.scanSpalte, y)}: $c');
            }
          }
          expect(
            luecken,
            isEmpty,
            reason: '${baum.name}: Lücke zwischen Krone und Stamm auf dem '
                'Bildschirm:\n${luecken.take(8).join('\n')}',
          );
        }

        // Bildschirmfoto für den Owner (kein Kriterium): ganzer Screen …
        await bildschirmfoto(tester, 'issue10-ap1-schatzkarte-baeume-$name');
        // … und beim 800×1280-Gerät (Aufnahme 1:1 zum PNG) die beiden Bäume
        // zweifach vergrößert.
        if (name == '800x1280') {
          await schreibeAusschnitt(
            tester,
            bild,
            'issue10-ap1-baum1-ausschnitt-$name',
            const Rect.fromLTWH(300, 740, 260, 320),
          );
          await schreibeAusschnitt(
            tester,
            bild,
            'issue10-ap1-baum2-ausschnitt-$name',
            const Rect.fromLTWH(1100, 1590, 230, 270),
          );
        }
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}

/// Farben der Quelle `art.py` (Funktion `bg_karte`).
const stammFarbe = Color(0xFFA0662E);
const kroneFarbe = Color(0xFF7FD98C);

/// PNG-Pixel je Entwurfs-Pixel der Quelle.
const pngFaktor = 2;

/// Ein Baum der Karte. Rechteck, Ober- und Unterkante in Entwurfs-Koordinaten
/// der Spezifikation; die Sondpunkte für den Bildschirm in PNG-Pixeln.
///
/// [lueckeVon]: erste Zeile unter der Kronenkante (früher Sand, heute
/// Stamm); [reineSpaltenAb]: Spalte, ab der in der Lücke überall Stamm stehen
/// muss (links davon ragt beim zweiten Baum der kleine Kronenkreis in den
/// Stamm); [volleBreiteAb]: Zeile, ab der der Stamm in voller Breite Stamm
/// zeigt (der kleine Kronenkreis deckt beim zweiten Baum bis Zeile 1765 die
/// linken Spalten); [kroneBisZeile]: letzte PNG-Zeile, bis zu der die Krone
/// den Stamm in allen Spalten rein überdeckt (PNG-Pixel); [sichtSpalten]:
/// Stamm-Spalten auf dem Bildschirm, frei von überliegenden Figuren (beim
/// ersten Baum rechts die aktuelle Truhe mit Glühen); [scanSpalte]: Spalte
/// des Bildschirm-Scans; [sandSpalte]: Spalte neben dem Stamm, die auf dem
/// Bildschirm Sand zeigen muss; [kroneSpalte]/[kroneZeile]: Kreismitte der
/// Krone über dem Stamm (PNG-Pixel).
typedef Baum = ({
  String name,
  int links,
  int breite,
  int oberkante,
  int unterkante,
  int alteOberkante,
  int lueckeVon,
  int reineSpaltenAb,
  int volleBreiteAb,
  int kroneBisZeile,
  List<int> sichtSpalten,
  int scanSpalte,
  int sandSpalte,
  int kroneSpalte,
  int kroneZeile,
});

const baeume = <Baum>[
  (
    name: 'Baum 1 (Stamm M200 446 h22 v48)',
    links: 200,
    breite: 22,
    oberkante: 446,
    unterkante: 494,
    alteOberkante: 470,
    lueckeVon: 454,
    reineSpaltenAb: 200,
    volleBreiteAb: 470,
    kroneBisZeile: 900,
    sichtSpalten: [402, 410, 418],
    scanSpalte: 404,
    sandSpalte: 388,
    kroneSpalte: 420,
    kroneZeile: 840,
  ),
  (
    name: 'Baum 2 (Stamm M610 866 h20 v46)',
    links: 610,
    breite: 20,
    oberkante: 866,
    unterkante: 912,
    alteOberkante: 890,
    lueckeVon: 874,
    reineSpaltenAb: 614,
    volleBreiteAb: 883,
    kroneBisZeile: 1740,
    sichtSpalten: [1230, 1240, 1257],
    scanSpalte: 1232,
    sandSpalte: 1272,
    kroneSpalte: 1240,
    kroneZeile: 1680,
  ),
];

(int, int, int) rgb(Color c) {
  final argb = c.toARGB32();
  return ((argb >> 16) & 0xFF, (argb >> 8) & 0xFF, argb & 0xFF);
}

/// Größter Kanalunterschied zweier Farben (0–255).
int abstand(Color a, Color b) {
  final (r1, g1, b1) = rgb(a);
  final (r2, g2, b2) = rgb(b);
  return math.max(
    math.max((r1 - r2).abs(), (g1 - g2).abs()),
    (b1 - b2).abs(),
  );
}

bool ist(Color c, Color ziel, {int toleranz = 6}) =>
    abstand(c, ziel) <= toleranz;

/// Größter Kanalabstand eines Pixels von der Verbindungslinie Krone →
/// Stamm: 0 für reine Krone oder reinen Stamm, klein für die weiche Kante,
/// groß für Sand (oder alles andere). Ein Pixel „zwischen Krone und Stamm“
/// darf nur auf dieser Linie liegen – Sand wäre eine Lücke.
int abstandZurVerbindung(Color c) {
  final (kr, kg, kb) = rgb(kroneFarbe);
  final (sr, sg, sb) = rgb(stammFarbe);
  final (r, g, b) = rgb(c);
  final dr = sr - kr, dg = sg - kg, db = sb - kb;
  final laenge = dr * dr + dg * dg + db * db;
  var t = ((r - kr) * dr + (g - kg) * dg + (b - kb) * db) / laenge;
  t = t.clamp(0.0, 1.0);
  return math
      .max(
        math.max((r - (kr + t * dr)).abs(), (g - (kg + t * dg)).abs()),
        (b - (kb + t * db)).abs(),
      )
      .round();
}

/// Dekodiertes PNG (RGBA, unprämultipliziert).
class Bild {
  Bild(this.breite, this.hoehe, this.pixels);

  final int breite;
  final int hoehe;
  final Uint8List pixels;

  Color at(int x, int y) {
    final i = (y * breite + x) * 4;
    return Color.fromARGB(255, pixels[i], pixels[i + 1], pixels[i + 2]);
  }

  void setze(int x, int y, Color c) {
    final i = (y * breite + x) * 4;
    final (r, g, b) = rgb(c);
    pixels[i] = r;
    pixels[i + 1] = g;
    pixels[i + 2] = b;
    pixels[i + 3] = 255;
  }

  Bild kopie() => Bild(breite, hoehe, Uint8List.fromList(pixels));
}

Future<Bild> dekodiere(String pfad) async {
  final datei = File(pfad);
  expect(datei.existsSync(), isTrue, reason: '$pfad fehlt');
  final codec = await ui.instantiateImageCodec(datei.readAsBytesSync());
  final frame = await codec.getNextFrame();
  try {
    final data = await frame.image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    return Bild(
      frame.image.width,
      frame.image.height,
      data!.buffer.asUint8List(),
    );
  } finally {
    frame.image.dispose();
  }
}

/// Prüft einen Baum direkt im PNG; liefert die Liste der Abweichungen
/// (leer = in Ordnung).
List<String> pruefeBaum(Bild bild, Baum baum) {
  final probleme = <String>[];
  final links = baum.links * pngFaktor;
  final rechts = (baum.links + baum.breite) * pngFaktor - 1;
  final oben = baum.oberkante * pngFaktor;
  final unten = baum.unterkante * pngFaktor - 1;
  final lueckeVon = baum.lueckeVon * pngFaktor;
  final alteOberkante = baum.alteOberkante * pngFaktor;
  final sandSpalte = rechts + 6;
  String entwurf(int x, int y) => '(${x ~/ pngFaktor}/${y ~/ pngFaktor} '
      'im Entwurf)';

  // Krone überdeckt die Stamm-Spitze: wo beide überlappen, ist die Krone zu
  // sehen – die Zeilen von der Stamm-Oberkante bis [kroneBisZeile] zeigen in
  // allen Stamm-Spalten reine Krone (die Kronenkante verläuft gekrümmt: an
  // den äußeren Spalten endet sie schon bei y≈451 bzw. 871, in der Mitte bei
  // 454 bzw. 874 – dazwischen liegt die weiche Kante, geprüft über die
  // Verbindungslinie Krone → Stamm).
  for (var y = oben; y <= baum.kroneBisZeile; y++) {
    for (var x = links; x <= rechts; x++) {
      final c = bild.at(x, y);
      if (!ist(c, kroneFarbe)) {
        probleme.add(
          'Krone muss den Stamm oben überdecken, ${entwurf(x, y)}: '
          '$c statt $kroneFarbe',
        );
      }
    }
  }

  // Keine Lücke: Jeder Pixel der Stamm-Fläche von der Oberkante bis zur
  // Unterkante liegt auf der Verbindung Krone → Stamm (nie Sand).
  for (var y = oben; y <= unten; y++) {
    for (var x = links; x <= rechts; x++) {
      final c = bild.at(x, y);
      if (abstandZurVerbindung(c) > 8) {
        probleme.add('Lücke zwischen Krone und Stamm bei ${entwurf(x, y)}: '
            '$c');
      }
    }
  }

  // Die frühere Lückenstelle (Kronenkante bis alte Stamm-Oberkante) zeigt
  // jetzt durchgehend Stamm.
  for (var y = lueckeVon; y < alteOberkante; y++) {
    for (var x = baum.reineSpaltenAb * pngFaktor; x <= rechts; x++) {
      final c = bild.at(x, y);
      if (!ist(c, stammFarbe)) {
        probleme.add('Frühere Lückenstelle ${entwurf(x, y)} ist Stamm: '
            '$c statt $stammFarbe');
      }
    }
  }

  // Breite unverändert: Randspalten sind Stamm, die Nachbar-Spalten Sand.
  for (var y = baum.volleBreiteAb * pngFaktor; y <= unten; y++) {
    final sand = bild.at(sandSpalte, y);
    for (final x in [links, rechts]) {
      final c = bild.at(x, y);
      if (!ist(c, stammFarbe)) {
        probleme.add('Stamm-Randspalte ${entwurf(x, y)} ist Stamm: '
            '$c statt $stammFarbe');
      }
    }
    for (final x in [links - 1, rechts + 1]) {
      final c = bild.at(x, y);
      if (!ist(c, sand, toleranz: 12)) {
        probleme.add('Neben dem Stamm ${entwurf(x, y)} liegt Sand: '
            '$c statt $sand');
      }
    }
  }

  // Unterkante unverändert: letzte Stamm-Zeile ist Stamm, darunter Sand.
  for (var x = links; x <= rechts; x++) {
    final c = bild.at(x, unten);
    if (!ist(c, stammFarbe)) {
      probleme.add('Stamm-Unterkante ${entwurf(x, unten)} ist Stamm: '
          '$c statt $stammFarbe');
    }
    final s = bild.at(x, unten + 1);
    final sand = bild.at(sandSpalte, unten + 1);
    if (!ist(s, sand, toleranz: 12)) {
      probleme.add('Unter der Stamm-Kante ${entwurf(x, unten + 1)} liegt '
          'Sand: $s statt $sand');
    }
  }
  return probleme;
}
