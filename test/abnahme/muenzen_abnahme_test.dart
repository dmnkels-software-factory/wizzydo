import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/markt/stand_screen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/ui/muenz_groesse.dart';
import 'package:lernolino/ui/screens/market/geld_stueck.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/screens/market/waren_regal.dart';
import 'package:lernolino/ui/widgets/skala.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahme AP3 von Issue #44 (PR #80), am 26.12.2026 vom Owner geändert: Das
/// Geld des Mathe-Markts ist seitdem eigenes Spielgeld (Quelle
/// `docs/design/quellen/geld.py`) statt der Abbilder echter Euro-Münzen und
/// -Scheine, und einen 1000-€-Schein gibt es nicht mehr (Issue #111). Die
/// Bilder in `assets/ui/` stimmen mit der Prüfsummenliste überein, die alten
/// Abbilder kommen nicht zurück, und die fünf Münzen erscheinen weiter im
/// Größenverhältnis ihrer Pixelbreiten.
///
/// Der Nutzer erlebt das im Mathe-Markt: Er öffnet die Karte „Mathe-Markt“,
/// im Geld-Schlitten liegen 1 € und 2 € als Münzen und 5/10/20 € als Scheine,
/// er legt Geld auf den Tisch und bezahlt. In der Testumgebung „keine“ wird
/// der Weg über die echte App-Wurzel (`main.dart`) nachgespielt und am
/// gerenderten Bild geprüft (Farbe am Bildschirmpunkt gegen die dekodierte
/// PNG), nicht nur an Widget-Eigenschaften. Die fünf Münzen nebeneinander
/// zeigt die App bisher nirgends (die Kasse führt nur 1 € und 2 € als Münzen);
/// das Bildschirmfoto dafür malt der Test mit dem eigenen Münz-Widget der App
/// (`EuroMuenze.nachRegel`) in der Basisgröße des Geld-Schlittens.
///
/// Geprüfte Akzeptanzkriterien (AP3 der Spezifikation zu Issue #44):
/// 8. Die fünf Münz-Dateien sind bytegleich mit der Prüfsummenliste
///    `test/bild_pruefwerte.json` (Annahme A1).
/// 9. Die sieben Schein-Dateien tragen den Wert der Prüfsummenliste und ihre
///    bisherigen Abmessungen; keine Datei ist noch das frühere Abbild eines
///    echten Scheins, `schein_1000.png` fehlt.
/// 10. „Die Abnahme-Bildschirmfotos zeigen die fünf Münzen im echten
///     Größenverhältnis“, dazu die Scheine. – Breiten der
///     Münzen auf dem Bildschirm im Pixelverhältnis ihrer PNGs (das die
///     echten Durchmesser in mm abbilden), jede Münze und jeder Schein folgt
///     am Bildschirm seiner PNG, Bildschirmfotos `ap3-muenzen-*` nach
///     `build/abnahme-bilder/`.
///
/// STAND (Test-Lauf zu PR #23, Issue 6 AP1): Der Knopf „Zurück“ der Kasse ist
/// weg – das 13 € des Fotos bleibt liegen. Das Kind verlässt den Markt über
/// den Zurück-Knopf der Kopfleiste und betritt ihn neu (frische Runde, leerer
/// Tisch), bevor es den Auftrag löst; vorher prüft der Test, dass kein
/// „Zurück“-Knopf (Key `markt-zuruecklegen` oder Text) im Markt steht.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  const lieferOrdner = 'design/neue-bilder';
  const lieferUi = '$lieferOrdner/assets/ui';
  const pruefwertePfad = 'test/bild_pruefwerte.json';

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const geraete = <(String, Size)>[
    ('600x960', Size(600, 960)),
    ('800x1280', Size(800, 1280)),
  ];

  /// Startwert der Test-Seam `LernolinoApp(marktSeed:)` – so stehen die
  /// Aufträge der Markt-Runde in jedem Lauf fest (wie in ap6_mathe_markt).
  const marktSeed = 42;

  /// Entwurf 06_mathe_markt: Geld-Schlitten (2 € 110 breit, Schein 206) und
  /// Tisch-Karte (2 € 88, Schein 190); die übrigen Münzen folgen dem
  /// Pixelverhältnis ihrer PNGs.
  final schlittenBasis = <String, double>{};
  final tischBasis = <String, double>{};

  /// Mittlere Abweichung (Median über die Messpunkte, stärkster Kanal in
  /// 0..255), ab der eine Geld-Grafik auf dem Bildschirm als „nicht ihre
  /// PNG“ gilt (wie in ap6_mathe_markt_abnahme_test: gerendert 0–6, ein
  /// Hintergrund an derselben Stelle 40–150).
  const bildGrenze = 18.0;

  /// Ein Hintergrund muss sich an den Messpunkten mindestens so deutlich von
  /// der PNG unterscheiden, damit der Vergleich „das Bild folgt der PNG“
  /// etwas beweist.
  const hintergrundGrenze = 30;

  final vorlagenCache = <String, Future<_Vorlage>>{};
  Future<_Vorlage> vorlageVon(String pfad) =>
      vorlagenCache.putIfAbsent(pfad, () => _Vorlage.dekodiere(pfad));

  // ---- Kriterium 8: Münzen bytegleich mit den neuen Bildern ---------------

  group('AP3-8 (Issue #44): assets/ui/muenze_c10.png, muenze_c20.png, '
      'muenze_c50.png, muenze_e1.png und muenze_e2.png sind bytegleich mit '
      'den neuen Bildern', () {
    test('„Installation“: Alle fünf Münz-Dateien sind bytegleich mit ihren '
        'Vorlagen aus design/neue-bilder/assets/ui/ (bzw. der Prüfsummenliste) '
        '– nicht neu gezeichnet, skaliert oder neu kodiert', () {
      for (final w in Muenzwert.values) {
        pruefeBytegleich(
          'assets/ui/${muenzNamen[w]}',
          '$lieferUi/${muenzNamen[w]}',
          lieferOrdner: lieferOrdner,
          pruefwertePfad: pruefwertePfad,
        );
      }
    });

    test('„Scharf auf dem Tablet“: Die fünf Dateien sind gültige PNGs in den '
        'gleichen Namen und den Pixelmaßen der Vorlagen (345 … 438 px, rund) '
        'und die App zeigt als Münzen genau diese Dateien', () {
      for (final w in Muenzwert.values) {
        final ziel = 'assets/ui/${muenzNamen[w]}';
        final (breite, hoehe) = pngMasse(ziel);
        expect(hoehe, breite, reason: '$ziel ist quadratisch (Münze rund)');
        final vorlage = vorlagenPfad(ziel, lieferUi: lieferUi);
        if (File(vorlage).existsSync()) {
          final (vb, vh) = pngMasse(vorlage);
          expect(
            (breite, hoehe),
            (vb, vh),
            reason: '$ziel hat die Pixelmaße der Vorlage $vorlage',
          );
        }
      }
      // Die App zeigt genau diese Dateien als Münzen (Pfad-Konstanten der
      // zentralen Münz-Regel) – sonst wären die neuen Bilder nicht „übernommen“.
      expect(
        muenzAsset(Muenzwert.c10),
        'assets/ui/${muenzNamen[Muenzwert.c10]}',
      );
      expect(
        muenzAsset(Muenzwert.c20),
        'assets/ui/${muenzNamen[Muenzwert.c20]}',
      );
      expect(
        muenzAsset(Muenzwert.c50),
        'assets/ui/${muenzNamen[Muenzwert.c50]}',
      );
      expect(muenzAsset(Muenzwert.e1), 'assets/ui/${muenzNamen[Muenzwert.e1]}');
      expect(muenzAsset(Muenzwert.e2), 'assets/ui/${muenzNamen[Muenzwert.e2]}');
    });
  });

  // ---- Kriterium 9: Geldscheine sind eigenes Spielgeld -------------------

  group('AP3-9 (Issue #44, geändert 26.12.2026): Die Geldscheine sind eigenes Spielgeld', () {
    test('Die sieben Scheine tragen den Wert der Prüfsummenliste und haben die '
        'Abmessungen, aus denen die App ihr Seitenverhältnis liest', () {
      final pruefwerte = lesePruefwerte(
        File(pruefwertePfad).readAsStringSync(),
      );
      for (final eintrag in scheinMasse.entries) {
        expect(
          pngMasse(eintrag.key),
          eintrag.value,
          reason: '${eintrag.key}: Breite × Höhe in Pixeln',
        );
        expect(
          pruefwerte[eintrag.key],
          sha256.convert(lies(eintrag.key)).toString(),
          reason: '${eintrag.key} steht mit seinem SHA-256 in $pruefwertePfad',
        );
      }
    });

    test('Kein Geldbild ist noch das frühere Abbild echten Geldes, und einen '
        '1000-€-Schein gibt es nicht (Issue #111)', () {
      for (final eintrag in fruehereAbbilder.entries) {
        expect(
          sha256.convert(lies(eintrag.key)).toString(),
          isNot(eintrag.value),
          reason:
              '${eintrag.key} ist wieder das Abbild eines echten Scheins bzw. '
              'einer echten Münze. Die App zeigt nur eigenes Spielgeld '
              '(factory/KONVENTIONEN.md, „Geld“).',
        );
      }
      expect(File('assets/ui/schein_1000.png').existsSync(), isFalse);
      expect(EuroGeld.assetFuer(1000), isNull);
    });
  });

  // ---- Helfer für die Bildschirm-Prüfungen -------------------------------

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Finder screen() => find.byType(MarktScreen);
  Finder inScreen(Finder matching) =>
      find.descendant(of: screen(), matching: matching);

  /// Geldstück [wert] im Geld-Schlitten (Key `markt-muenze-<wert>` bzw.
  /// `markt-schein-<wert>` auf dem InkWell; die Kasse führt 5 € und 10 €
  /// unter dem „muenze“-Key, ihr Bild ist der echte Schein).
  Finder stueckKey(int wert) => inScreen(
    find.byWidgetPredicate((w) {
      final k = w.key;
      if (k is! ValueKey<String>) return false;
      final m = RegExp(r'^markt-(muenze|schein)-(\d+)$').firstMatch(k.value);
      return m != null && int.parse(m.group(2)!) == wert;
    }),
  );
  Finder bildIn(Finder von, String asset) =>
      find.descendant(of: von, matching: bildMitAsset(asset));
  Finder tisch() => inScreen(find.byKey(MarktKeys.tisch));
  Finder summe() => inScreen(find.byKey(MarktKeys.summe));

  String summeText(WidgetTester tester) => tester.widget<Text>(summe()).data!;

  Future<void> starteApp(WidgetTester tester, Size groesse) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(const LernolinoApp(marktSeed: marktSeed));
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    await dekodiereBilder(tester);
  }

  Future<void> oeffneMarkt(WidgetTester tester) async {
    await tester.tap(find.byKey(homeMarkt).hitTestable());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      screen().hitTestable(),
      findsOneWidget,
      reason: 'Die Karte „Mathe-Markt“ muss den Mathe-Markt öffnen.',
    );
    await dekodiereBilder(tester);
  }

  Future<void> tippeStueck(WidgetTester tester, int wert) async {
    final stueck = stueckKey(wert).hitTestable();
    expect(
      stueck,
      findsOneWidget,
      reason: 'Geldstück $wert € liegt im Geld-Schlitten',
    );
    await tester.tap(stueck);
    await tester.pump(const Duration(milliseconds: 80));
  }

  Future<void> tippeKnopf(WidgetTester tester, Key key, String text) async {
    final knopf = inScreen(find.byKey(key)).hitTestable();
    expect(knopf, findsOneWidget, reason: 'Knopf „$text“ muss sichtbar sein.');
    await tester.tap(knopf);
    await tester.pump(const Duration(milliseconds: 120));
  }

  Future<void> bildschirmfoto(
    WidgetTester tester,
    String name,
    Finder wurzel,
  ) async {
    await tester.pump(const Duration(milliseconds: 600));
    Directory('build/abnahme-bilder').createSync(recursive: true);
    final vorher = autoUpdateGoldenFiles;
    autoUpdateGoldenFiles = true;
    try {
      await expectLater(
        wurzel,
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } finally {
      autoUpdateGoldenFiles = vorher;
    }
  }

  /// Prüft eine Münz-Grafik auf dem Bildschirm: echte Datei aus assets/ui/,
  /// nie verzerrt, Breite nach dem Pixelverhältnis ihrer PNG zur 2-€-Münze
  /// ([basis]), rund, und das Bild folgt der PNG (Median-Abweichung an
  /// Mitte, acht inneren und zwölf Ring-Punkten ≤ [bildGrenze]); der
  /// Hintergrund links der Münze muss sich dort deutlich von der PNG
  /// unterscheiden, sonst bewiese der Vergleich nichts.
  Future<void> pruefeMuenze(
    WidgetTester tester,
    Finder grafik,
    Muenzwert w, {
    required String wo,
    required double basis,
    double toleranz = 12,
  }) async {
    expect(grafik, findsOneWidget, reason: '$wo: Münze ${muenzNamen[w]} fehlt');
    final image = tester.widget<Image>(grafik);
    expect(
      assetVon(image),
      'assets/ui/${muenzNamen[w]}',
      reason: '$wo: Münze zeigt die übernommene Datei ${muenzNamen[w]}',
    );
    expect(image.fit, BoxFit.contain, reason: '$wo: Münze nie verzerren');
    final r = tester.getRect(grafik);
    final soll =
        basis *
        vorlagenBreite(w, lieferUi: lieferUi) /
        vorlagenBreite(Muenzwert.e2, lieferUi: lieferUi);
    expect(
      r.width,
      closeTo(soll, toleranz),
      reason:
          '$wo: ${muenzNamen[w]} etwa ${soll.toStringAsFixed(1)} dp breit '
          '(Basis $basis im Pixelverhältnis der PNG)',
    );
    expect(
      r.height,
      closeTo(r.width, 0.5),
      reason: '$wo: ${muenzNamen[w]} ist rund',
    );

    final vorlage = (await tester.runAsync(
      () => vorlageVon('assets/ui/${muenzNamen[w]}'),
    ))!;
    final rho = vorlage.opakerRadius;
    Offset imKreis(double anteil, double grad) => Offset(
      0.5 + rho * anteil * math.cos(grad * math.pi / 180),
      0.5 + rho * anteil * math.sin(grad * math.pi / 180),
    );
    final relPunkte = <Offset>[
      const Offset(0.5, 0.5),
      for (var k = 0; k < 8; k++) imKreis(0.35, 22.5 + 45 * k),
      for (var k = 0; k < 12; k++) imKreis(0.8, 15.0 + 30 * k),
    ];
    final punkte = <Offset>[
      for (final p in relPunkte)
        Offset(r.left + p.dx * r.width, r.top + p.dy * r.height),
    ];
    final farben = await farbenAnPunkten(tester, [
      ...punkte,
      Offset(r.left - 4, r.center.dy),
    ]);
    final hintergrund = farben.last;
    final bild = <int>[
      for (var i = 0; i < punkte.length; i++)
        farbAbstand(farben[i], vorlage.an(relPunkte[i].dx, relPunkte[i].dy)),
    ];
    final leere = <int>[
      for (final p in relPunkte)
        farbAbstand(hintergrund, vorlage.an(p.dx, p.dy)),
    ];
    expect(
      median(leere),
      greaterThanOrEqualTo(hintergrundGrenze),
      reason:
          '$wo: Der Hintergrund $hintergrund links der Münze ${muenzNamen[w]} '
          'unterscheidet sich an den Messpunkten kaum von der PNG (Median '
          '${median(leere)}) – ein leerer Münz-Rahmen wäre so nicht erkennbar.',
    );
    expect(
      median(bild),
      lessThanOrEqualTo(bildGrenze),
      reason:
          '$wo: Münze ${muenzNamen[w]} zeigt auf dem Bildschirm nicht ihre '
          'PNG (Median-Abweichung ${median(bild)} > $bildGrenze, Punkte $bild) '
          '– gegenüber dem Hintergrund links der Münze läge die Abweichung bei '
          '${median(leere)}.',
    );
  }

  /// Prüft einen Schein auf dem Bildschirm: unveränderte Datei aus assets/ui/,
  /// nie verzerrt, Breite wie im Entwurf ([breite]), und das Bild folgt der
  /// PNG: Median über ein Raster von 45 Punkten über dem ganzen Schein
  /// ≤ [bildGrenze] (einzelne Punkte in feinen Schraffuren weichen durch die
  /// Rasterung stärker ab, die Fläche des Scheins folgt der PNG). Auf dem
  /// Tisch liegt der Schein um [drehungGrad] gedreht – die Messpunkte werden
  /// mitgedreht, damit jeder Bildschirmpunkt zur selben Stelle der PNG gehört.
  Future<void> pruefeSchein(
    WidgetTester tester,
    Finder grafik,
    int wert, {
    required String wo,
    required double breite,
    double toleranz = 30,
    double drehungGrad = 0,
  }) async {
    expect(grafik, findsOneWidget, reason: '$wo: Schein $wert € fehlt');
    final image = tester.widget<Image>(grafik);
    expect(
      assetVon(image),
      'assets/ui/${scheinNamen[wert]}',
      reason: '$wo: $wert € zeigt die Datei ${scheinNamen[wert]}',
    );
    expect(image.fit, BoxFit.contain, reason: '$wo: Schein nie verzerren');
    expect(
      image.width,
      closeTo(breite, toleranz),
      reason: '$wo: $wert-€-Schein etwa ${breite.toStringAsFixed(0)} dp breit',
    );
    final vorlage = (await tester.runAsync(
      () => vorlageVon('assets/ui/${scheinNamen[wert]}'),
    ))!;
    // Mittelpunkt des (gedrehten) Bildes; Breite und Höhe sind die des
    // ungedrehten Bild-Widgets.
    final mitte = tester.getRect(grafik).center;
    final w = image.width!;
    final h = image.height!;
    final theta = drehungGrad * math.pi / 180;
    Offset amBildschirm(Offset p) {
      final dx = (p.dx - 0.5) * w;
      final dy = (p.dy - 0.5) * h;
      return Offset(
        mitte.dx + dx * math.cos(theta) - dy * math.sin(theta),
        mitte.dy + dx * math.sin(theta) + dy * math.cos(theta),
      );
    }

    final relPunkte = <Offset>[
      for (var i = 1; i <= 9; i++)
        for (final v in const [0.15, 0.3, 0.5, 0.7, 0.85]) Offset(i / 10, v),
    ];
    final farben = await farbenAnPunkten(tester, [
      for (final p in relPunkte) amBildschirm(p),
    ]);
    final bild = <int>[
      for (var i = 0; i < relPunkte.length; i++)
        farbAbstand(farben[i], vorlage.an(relPunkte[i].dx, relPunkte[i].dy)),
    ];
    expect(
      median(bild),
      lessThanOrEqualTo(bildGrenze),
      reason:
          '$wo: $wert-€-Schein zeigt auf dem Bildschirm nicht seine '
          'PNG (Median-Abweichung ${median(bild)} > $bildGrenze, '
          'Punkte $bild).',
    );
  }

  /// Wizzys Satz, wie er dasteht.
  String satzVon(WidgetTester tester) {
    final text = tester.widget<Text>(
      find.descendant(
        of: inScreen(find.byKey(MarktKeys.spruch)),
        matching: find.byType(Text),
      ),
    );
    return text.data ?? text.textSpan!.toPlainText();
  }

  /// Die Waren des Regals mit Grafik und Preisschild: (Name, Preis in €).
  List<(String, int)> regal(WidgetTester tester) {
    final liste = <(String, int)>[];
    final wareKeys = inScreen(
      find.byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey<String> && k.value.startsWith('markt-ware-');
      }),
    ).evaluate().map((e) => e.widget.key!).toList();
    for (final k in wareKeys) {
      final ware = find.byKey(k);
      final grafik = find.descendant(of: ware, matching: find.byType(Image));
      final schild = find.descendant(
        of: ware,
        matching: find.byType(PreisSchild),
      );
      expect(grafik, findsOneWidget, reason: 'Ware $k zeigt eine Grafik');
      expect(schild, findsOneWidget, reason: 'Ware $k hat ein Preisschild');
      final asset = assetVon(tester.widget<Image>(grafik))!;
      final name = warenNamen[asset];
      expect(
        name,
        isNotNull,
        reason: 'Ware $k zeigt eine bekannte Grafik: $asset',
      );
      final schildText = tester
          .widget<Text>(
            find.descendant(of: schild, matching: find.byType(Text)),
          )
          .data!;
      final m = RegExp(r'^(\d+) €$').firstMatch(schildText);
      expect(
        m,
        isNotNull,
        reason: 'Preisschild der Ware $k zeigt „N €“: $schildText',
      );
      liste.add((name!, int.parse(m!.group(1)!)));
    }
    return liste;
  }

  /// Zielbetrag des ersten Auftrags, wie ein Kind ihn liest: Wizzys Satz
  /// nennt zwei Waren, ihre Preisschilder im Regal werden zusammengezählt.
  int kundenZiel(WidgetTester tester) {
    final satz = satzVon(tester);
    final m = RegExp(
      r'^Ich nehme \S+ (.+?) und \S+ (.+?)\. Wie viel kostet das\?$',
    ).firstMatch(satz);
    expect(
      m,
      isNotNull,
      reason:
          'Der erste Auftrag ist der Kunde („Ich nehme den Ball und das '
          'Buch. Wie viel kostet das?“) – gelesen: „$satz“',
    );
    var ziel = 0;
    for (final name in [m!.group(1)!, m.group(2)!]) {
      final preis = regal(tester)
          .where((w) => w.$1 == name)
          .map((w) => w.$2)
          .toList();
      expect(
        preis,
        hasLength(1),
        reason: 'Die Ware „$name“ steht genau einmal im Regal',
      );
      ziel += preis.single;
    }
    return ziel;
  }

  /// Die Geldstücke des Schlittens nach Nennwert absteigend.
  List<int> schlittenWerte(WidgetTester tester) {
    final werte = <int>[];
    for (final widget in tester.widgetList<InkWell>(
      inScreen(find.byType(InkWell)),
    )) {
      final k = widget.key;
      if (k is! ValueKey<String>) continue;
      final m = RegExp(r'^markt-(muenze|schein)-(\d+)$').firstMatch(k.value);
      if (m != null) werte.add(int.parse(m.group(2)!));
    }
    werte.sort((a, b) => b.compareTo(a));
    return werte;
  }

  /// Legt den Betrag [ziel] hin: gierig mit dem größten passenden Stück,
  /// bis die sichtbare Summe stimmt.
  Future<void> legeBetragHin(WidgetTester tester, int ziel) async {
    var rest = ziel;
    var tipps = 0;
    while (rest > 0) {
      final werte = schlittenWerte(tester);
      final passt = werte
          .where((w) => w <= rest)
          .cast<int?>()
          .firstWhere((_) => true, orElse: () => null);
      expect(
        passt,
        isNotNull,
        reason:
            'Der Betrag $ziel lässt sich nicht zusammenlegen (Rest $rest; '
            'Schlitten: $werte).',
      );
      await tippeStueck(tester, passt!);
      rest -= passt;
      if (++tipps > 60) fail('Betrag $ziel nicht zusammenlegbar (Rest $rest).');
    }
  }

  // ---- Kriterium 10: Bildschirmfotos ------------------------------------

  for (final (name, groesse) in geraete) {
    final skala = BilderbuchSkala.fuer(groesse);
    schlittenBasis[name] = BilderbuchMasse.schlittenMuenze * skala;
    tischBasis[name] = BilderbuchMasse.tischMuenze * skala;

    testWidgets(
      'AP3-10a: App starten → Karte „Mathe-Markt“ → Geld-Schlitten mit 1 € und '
      '2 € als neue Münzen im echten Verhältnis und 5/10/20 € als Scheine → '
      '10 €, 2 €, 1 € auf den Tisch legen → „13 €“ → kein „Zurück“ mehr '
      '(Issue 6): Markt verlassen und neu betreten → Auftrag aus dem Satz und '
      'den Preisschildern lösen → „Bezahlen“ → Kasse klingelt; '
      'Bildschirmfoto ap3-muenzen-markt-tisch-13 ($name dp, echte App)',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffneMarkt(tester);

        // Geld-Schlitten: 1 € und 2 € als Münzen der neuen Bilder, Breiten im
        // Pixelverhältnis ihrer PNGs (2 € als größte Münze: 110 × Skala).
        await pruefeMuenze(
          tester,
          bildIn(stueckKey(1), 'assets/ui/${muenzNamen[Muenzwert.e1]}'),
          Muenzwert.e1,
          wo: 'Geld-Schlitten',
          basis: schlittenBasis[name]!,
        );
        await pruefeMuenze(
          tester,
          bildIn(stueckKey(2), 'assets/ui/${muenzNamen[Muenzwert.e2]}'),
          Muenzwert.e2,
          wo: 'Geld-Schlitten',
          basis: schlittenBasis[name]!,
        );
        final schlittenE1 = tester
            .getRect(
              bildIn(stueckKey(1), 'assets/ui/${muenzNamen[Muenzwert.e1]}'),
            )
            .width;
        final schlittenE2 = tester
            .getRect(
              bildIn(stueckKey(2), 'assets/ui/${muenzNamen[Muenzwert.e2]}'),
            )
            .width;
        expect(
          schlittenE1 / schlittenE2,
          closeTo(
            vorlagenBreite(Muenzwert.e1, lieferUi: lieferUi) /
                vorlagenBreite(Muenzwert.e2, lieferUi: lieferUi),
            0.005,
          ),
          reason: 'Geld-Schlitten: 1 € zu 2 € im Pixelverhältnis der PNGs',
        );
        // Scheine im Schlitten: unveränderte Grafiken, 206 breit.
        for (final wert in const [5, 10, 20]) {
          await pruefeSchein(
            tester,
            bildIn(stueckKey(wert), 'assets/ui/${scheinNamen[wert]}'),
            wert,
            wo: 'Geld-Schlitten',
            breite: BilderbuchMasse.schlittenSchein * skala,
          );
        }

        // Das Kind legt 10 €, 2 €, 1 € auf den Tisch – die Summe wächst.
        await tippeStueck(tester, 10);
        expect(summeText(tester), '10 €');
        await tippeStueck(tester, 2);
        expect(summeText(tester), '12 €');
        await tippeStueck(tester, 1);
        expect(
          summeText(tester),
          '13 €',
          reason: 'Tisch-Summe nach 10 + 2 + 1',
        );
        await dekodiereBilder(tester);

        // Tisch: Münzen im echten Verhältnis (2 € 88 × Skala als größte), der
        // Schein unverändert (190 breit, gedreht).
        await pruefeMuenze(
          tester,
          bildIn(tisch(), 'assets/ui/${muenzNamen[Muenzwert.e2]}'),
          Muenzwert.e2,
          wo: 'Tisch',
          basis: tischBasis[name]!,
        );
        await pruefeMuenze(
          tester,
          bildIn(tisch(), 'assets/ui/${muenzNamen[Muenzwert.e1]}'),
          Muenzwert.e1,
          wo: 'Tisch',
          basis: tischBasis[name]!,
        );
        final tischE1 = tester
            .getRect(bildIn(tisch(), 'assets/ui/${muenzNamen[Muenzwert.e1]}'))
            .width;
        final tischE2 = tester
            .getRect(bildIn(tisch(), 'assets/ui/${muenzNamen[Muenzwert.e2]}'))
            .width;
        expect(
          tischE1 / tischE2,
          closeTo(
            vorlagenBreite(Muenzwert.e1, lieferUi: lieferUi) /
                vorlagenBreite(Muenzwert.e2, lieferUi: lieferUi),
            0.005,
          ),
          reason: 'Tisch: 1 € zu 2 € im Pixelverhältnis der PNGs',
        );
        await pruefeSchein(
          tester,
          bildIn(tisch(), 'assets/ui/${scheinNamen[10]}'),
          10,
          wo: 'Tisch',
          breite: BilderbuchMasse.tischSchein * skala,
          drehungGrad: BilderbuchMasse.tischScheinDrehung,
        );

        // Bildschirmfoto für den Owner (kein Kriterium) – vor dem Weiter spielen.
        await bildschirmfoto(
          tester,
          'ap3-muenzen-markt-tisch-13-$name',
          find.byType(LernolinoApp),
        );

        // Weiter wie ein Kind: Seit Issue 6 gibt es keinen „Zurück“-Knopf
        // mehr – das 13 € bleibt liegen (mehr, als der Auftrag kostet) und
        // lässt sich nicht mehr verringern. Das Kind verlässt den Markt über
        // den Zurück-Knopf der Kopfleiste und betritt ihn neu: frische Runde,
        // leerer Tisch. Dann den Auftrag lösen – Wizzys Satz und die
        // Preisschilder lesen, Geld hinlegen, „Bezahlen“ – die Kasse klingelt.
        expect(
          inScreen(find.byKey(MarktKeys.zuruecklegen)),
          findsNothing,
          reason: 'Kein Knopf mit dem Key des früheren „Zurück“ – Issue 6',
        );
        expect(
          inScreen(find.text('Zurück')),
          findsNothing,
          reason: 'Im Mathe-Markt steht nirgends „Zurück“ – Issue 6',
        );
        expect(
          summeText(tester),
          '13 €',
          reason: 'Ohne „Zurück“-Knopf bleibt das Geld liegen (Issue 6)',
        );
        await tester.tap(inScreen(find.byKey(zurueckKnopf)).hitTestable());
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          if (find.byKey(homeMarkt).hitTestable().evaluate().isNotEmpty) break;
        }
        // Der Routenwechsel (300 ms) muss abschließen, bevor der Markt aus dem
        // Baum verschwindet.
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 400));
        erwarteHomeScreen(tester);
        expect(
          screen(),
          findsNothing,
          reason: 'Der Zurück-Knopf der Kopfleiste schließt den Mathe-Markt',
        );
        await oeffneMarkt(tester);
        expect(
          summeText(tester),
          '0 €',
          reason: 'Die frische Runde beginnt mit leerem Tisch',
        );
        expect(
          find.descendant(of: tisch(), matching: find.byType(Image)),
          findsNothing,
          reason: 'Auf dem frischen Tisch liegt kein Geld',
        );
        final ziel = kundenZiel(tester);
        await legeBetragHin(tester, ziel);
        expect(summeText(tester), '$ziel €');
        await tippeKnopf(tester, MarktKeys.bezahlen, 'Bezahlen');
        expect(
          find.text('Super! Die Kasse klingelt!').hitTestable(),
          findsOneWidget,
          reason: 'Der richtige Betrag lässt die Kasse klingeln',
        );
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );

    testWidgets(
      'AP3-10b: Die fünf Münzen nebeneinander im echten Größenverhältnis '
      '(10 Cent bis 2 €, Münz-Widget der App in der Basisgröße des '
      'Geld-Schlittens) – Breiten im Pixelverhältnis der PNGs und damit der '
      'echten Durchmesser, jede Münze und jeder Schein am Bildschirm als seine '
      'PNG; Bildschirmfoto ap3-muenzen-verhaeltnis ($name dp)',
      (tester) async {
        stelleGroesseEin(tester, groesse);
        await tester.pumpWidget(_GeldVorschau(groesse: groesse));
        await dekodiereBilder(tester);
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);

        final reihe = find.byKey(const ValueKey<String>('vorschau-muenzen'));
        final breiten = <Muenzwert, double>{};
        for (final w in Muenzwert.values) {
          final grafik = find.descendant(
            of: reihe,
            matching: bildMitAsset('assets/ui/${muenzNamen[w]}'),
          );
          await pruefeMuenze(
            tester,
            grafik,
            w,
            wo: 'Fünf Münzen nebeneinander',
            basis: schlittenBasis[name]!,
            toleranz: 0.5,
          );
          breiten[w] = tester.getRect(grafik).width;
        }
        // Größenverhältnis je Paar == Pixelverhältnis der PNGs.
        for (final a in Muenzwert.values) {
          for (final b in Muenzwert.values) {
            expect(
              breiten[a]! / breiten[b]!,
              closeTo(
                vorlagenBreite(a, lieferUi: lieferUi) /
                    vorlagenBreite(b, lieferUi: lieferUi),
                0.005,
              ),
              reason: 'Münze $a zu $b im Pixelverhältnis ihrer PNGs',
            );
          }
        }
        // Die Pixelverhältnisse der PNGs sind die echten Größenverhältnisse
        // der Euro-Münzen (Durchmesser in mm) – auf wenige Prozent.
        for (final a in Muenzwert.values) {
          for (final b in Muenzwert.values) {
            final bild = breiten[a]! / breiten[b]!;
            final echt = echteDurchmesserMm[a]! / echteDurchmesserMm[b]!;
            expect(
              bild / echt,
              inInclusiveRange(0.95, 1.05),
              reason:
                  'Münze $a zu $b: $bild auf dem Bildschirm gegenüber dem '
                  'echten Durchmesser $echt',
            );
          }
        }
        // Kleinteile bleiben lesbar: die kleinste Münze mindestens 48 dp.
        expect(
          breiten[Muenzwert.c10],
          greaterThanOrEqualTo(48),
          reason: 'Die kleinste Münze (10 Cent) bleibt mindestens 48 dp groß',
        );
        // Scheine dazu: alle sieben in der Breite des Schlittens.
        for (final wert in scheinNamen.keys) {
          await pruefeSchein(
            tester,
            find.descendant(
              of: find.byKey(const ValueKey<String>('vorschau-scheine')),
              matching: bildMitAsset('assets/ui/${scheinNamen[wert]}'),
            ),
            wert,
            wo: 'Scheine unter den Münzen',
            breite: BilderbuchMasse.schlittenSchein * skala,
          );
        }

        await bildschirmfoto(
          tester,
          'ap3-muenzen-verhaeltnis-$name',
          find.byType(MaterialApp),
        );
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}

// ===========================================================================
// Referenzen und Helfer
// ===========================================================================

/// Die fünf Münz-Dateien unter assets/ui/ (gleiche Namen wie zuvor), in der
/// Reihenfolge des Vergleichs V_muenzen.png.
const muenzNamen = <Muenzwert, String>{
  Muenzwert.c10: 'muenze_c10.png',
  Muenzwert.c20: 'muenze_c20.png',
  Muenzwert.c50: 'muenze_c50.png',
  Muenzwert.e1: 'muenze_e1.png',
  Muenzwert.e2: 'muenze_e2.png',
};

/// Echte Durchmesser der Euro-Münzen in Millimetern (10 Cent 19,75 · 20 Cent
/// 22,25 · 50 Cent 24,25 · 1 € 23,25 · 2 € 25,75) – die neuen PNGs sind „in
/// echten Größenverhältnissen“, ihr Pixelverhältnis muss ihnen folgen.
const echteDurchmesserMm = <Muenzwert, double>{
  Muenzwert.c10: 19.75,
  Muenzwert.c20: 22.25,
  Muenzwert.c50: 24.25,
  Muenzwert.e1: 23.25,
  Muenzwert.e2: 25.75,
};

/// Geldschein-Dateien unter assets/ui/ mit ihren Pixelmaßen (Seitenverhältnis
/// rund 1,81, `EuroGeld.scheinVerhaeltnis`).
const scheinMasse = <String, (int, int)>{
  'assets/ui/schein_5.png': (788, 428),
  'assets/ui/schein_10.png': (830, 458),
  'assets/ui/schein_20.png': (866, 488),
  'assets/ui/schein_50.png': (908, 518),
  'assets/ui/schein_100.png': (950, 518),
  'assets/ui/schein_200.png': (986, 518),
  'assets/ui/schein_500.png': (1028, 548),
};

/// SHA-256 der Geldbilder bis Dezember 2026: Abbilder echter Euro-Scheine und
/// -Münzen, die es nach den Regeln für solche Abbilder nicht mehr geben soll.
const fruehereAbbilder = <String, String>{
  'assets/ui/muenze_c10.png':
      'c6e154e8b8efbf61ce203248b34dbf0ff58650dedf57472cf61616aaec3bf815',
  'assets/ui/muenze_c20.png':
      'b924d60f85881bf421093c0dbebc1238d954c9a76fb1006807e4d7b45a446896',
  'assets/ui/muenze_c50.png':
      '9e2197124bdc8529458b43225503d0c7ad3ddaa9507431a6a87aab9d05cc90fb',
  'assets/ui/muenze_e1.png':
      'd64ecad63f5296913a3f0854b1c1cc426e6021dde5711452c5045f0cb4bcfe74',
  'assets/ui/muenze_e2.png':
      '56fe4737735f911ab9b633ebbb8541b782a310fd4a9b5d945a881ce934c7da0c',
  'assets/ui/schein_5.png':
      '22dd5991684eb1135f1a9be0eb62a0514aa74505447fa8d589b0e52ac3d6314b',
  'assets/ui/schein_10.png':
      '3dbc0653ee8c169b81aafc8f8c80f500a60ac464a721b274b4c851df8185486d',
  'assets/ui/schein_20.png':
      'bd5a8233baf38e7fc56c1308d091d961a119ea49e0aea7fc48a13df216190611',
  'assets/ui/schein_50.png':
      '8d3543ede1d6671cc6cedc42523acfbb13dd9bc1770f330923281c0da80191f0',
  'assets/ui/schein_100.png':
      '432ecf287f25837d9616f7fceb03b5043751745f7cd7278a4432ccf9a6eb215f',
  'assets/ui/schein_200.png':
      '3435c701675fca06fc145d662cd926733595f837ea983cdcb99458ef74d35818',
  'assets/ui/schein_500.png':
      '25539aadce313f908031d883b5892981638f77df0b72bf1353222c8585c35dc6',
};

/// Nennwert ↔ Schein-Datei.
const scheinNamen = <int, String>{
  5: 'schein_5.png',
  10: 'schein_10.png',
  20: 'schein_20.png',
  50: 'schein_50.png',
  100: 'schein_100.png',
  200: 'schein_200.png',
  500: 'schein_500.png',
};

/// Waren des Entwurfs 06: Grafik aus assets/ui/ ↔ Name in Wizzys Satz.
const warenNamen = <String, String>{
  BilderbuchAssets.apfel: 'Apfel',
  BilderbuchAssets.ball: 'Ball',
  BilderbuchAssets.buch: 'Buch',
};

/// Vorlage-Pfad einer übernommenen Datei: solange der Lieferordner existiert,
/// die Datei darin, sonst die Zieldatei selbst (nach AP4 bytegleich über die
/// Prüfsummenliste belegt).
String vorlagenPfad(String zielPfad, {required String lieferUi}) {
  final vorlage = '$lieferUi/${zielPfad.split('/').last}';
  return File(vorlage).existsSync() ? vorlage : zielPfad;
}

/// Pixelbreite (IHDR) der Vorlage der Münze [w] – aus der gelieferten Datei
/// in design/neue-bilder/assets/ui/, nach deren Entfernung aus der (dann per
/// Prüfsumme als bytegleich belegten) Zieldatei.
int vorlagenBreite(Muenzwert w, {required String lieferUi}) =>
    pngMasse(vorlagenPfad('assets/ui/${muenzNamen[w]}', lieferUi: lieferUi)).$1;

Uint8List lies(String pfad) {
  final datei = File(pfad);
  expect(datei.existsSync(), isTrue, reason: '$pfad fehlt');
  return datei.readAsBytesSync();
}

/// Prüft [zielPfad] gegen seine Vorlage: Bytegleichheit, solange die Vorlage
/// existiert; nach dem Entfernen des Lieferordners gegen den SHA-256 in der
/// Prüfsummenliste (Annahme A1).
void pruefeBytegleich(
  String zielPfad,
  String vorlagePfad, {
  required String lieferOrdner,
  required String pruefwertePfad,
}) {
  final ziel = lies(zielPfad);
  if (File(vorlagePfad).existsSync()) {
    final vorlage = lies(vorlagePfad);
    expect(
      ziel,
      orderedEquals(vorlage),
      reason:
          '$zielPfad weicht von der Vorlage $vorlagePfad ab '
          '(${ziel.length} vs. ${vorlage.length} Bytes, SHA-256 '
          '${sha256.convert(ziel)} vs. ${sha256.convert(vorlage)}) – die '
          'Bilder werden unverändert übernommen, nicht neu gezeichnet, '
          'skaliert oder neu kodiert.',
    );
    return;
  }
  expect(
    Directory(lieferOrdner).existsSync(),
    isFalse,
    reason:
        '$lieferOrdner existiert, aber $vorlagePfad fehlt – dann ist '
        'unklar, welche Datei die Vorlage ist.',
  );
  expect(
    File(pruefwertePfad).existsSync(),
    isTrue,
    reason:
        'Weder Vorlage ($vorlagePfad) noch Prüfsummenliste '
        '($pruefwertePfad) vorhanden – die Bytegleichheit ist nicht prüfbar. '
        'AP4 legt die Liste vor dem Entfernen des Ordners an (Annahme A1).',
  );
  final pruefwerte = lesePruefwerte(File(pruefwertePfad).readAsStringSync());
  expect(
    pruefwerte,
    contains(zielPfad),
    reason: 'Prüfsummenliste $pruefwertePfad enthält $zielPfad nicht.',
  );
  final ist = sha256.convert(ziel).toString();
  expect(
    ist,
    pruefwerte[zielPfad],
    reason:
        '$zielPfad weicht von der Prüfsumme der Vorlage ab ($ist statt '
        '${pruefwerte[zielPfad]}) – die Bilder werden unverändert übernommen.',
  );
}

/// Liest die Prüfsummenliste (Annahme A1) als Zielpfad → SHA-256 (hex):
/// `{ "<pfad>": "<sha256>" }` (auch unter einem Schlüssel wie `dateien`)
/// sowie Listen von Objekten mit `pfad`/`datei`/`path`/`ziel` und
/// `sha256`/`hash`/`pruefsumme` – wie icon_abnahme_test.
Map<String, String> lesePruefwerte(String inhalt) {
  final hex = RegExp(r'^[0-9a-fA-F]{64}$');
  final ergebnis = <String, String>{};
  void trageEin(Object? pfad, Object? hash) {
    if (pfad is String && hash is String && hex.hasMatch(hash)) {
      ergebnis[pfad] = hash.toLowerCase();
    }
  }

  void verarbeite(Object? knoten) {
    if (knoten is Map) {
      for (final eintrag in knoten.entries) {
        if (eintrag.value is String) {
          trageEin(eintrag.key, eintrag.value);
        } else {
          verarbeite(eintrag.value);
        }
      }
    } else if (knoten is List) {
      for (final element in knoten) {
        verarbeite(element);
      }
    }
  }

  verarbeite(jsonDecode(inhalt));
  return ergebnis;
}

const _pngMagic = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

/// Breite und Höhe aus dem IHDR-Header einer PNG (Bytes 16–23, big-endian).
(int, int) pngMasse(String pfad) {
  final b = lies(pfad);
  expect(b.length, greaterThan(24), reason: '$pfad ist zu kurz für eine PNG');
  expect(b.sublist(0, 8), _pngMagic, reason: '$pfad ist keine PNG-Datei');
  expect(
    String.fromCharCodes(b.sublist(12, 16)),
    'IHDR',
    reason: '$pfad: IHDR-Chunk fehlt',
  );
  final view = ByteData.sublistView(b, 16, 24);
  return (view.getUint32(0), view.getUint32(4));
}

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

      return [for (final punkt in punkte) pixel(punkt)];
    } finally {
      image.dispose();
    }
  });
  return farben!;
}

(int, int, int, int) kanaele(Color c) {
  final argb = c.toARGB32();
  return (
    (argb >> 16) & 0xFF,
    (argb >> 8) & 0xFF,
    argb & 0xFF,
    (argb >> 24) & 0xFF,
  );
}

int farbAbstand(Color a, Color b) {
  final (r, g, b_, _) = kanaele(a);
  final (r2, g2, b2, _) = kanaele(b);
  return math.max(math.max((r - r2).abs(), (g - g2).abs()), (b_ - b2).abs());
}

/// Mittlerer Wert (Median) einer Zahlenliste.
double median(List<int> werte) {
  final s = [...werte]..sort();
  final mitte = s.length ~/ 2;
  return s.length.isOdd ? s[mitte].toDouble() : (s[mitte - 1] + s[mitte]) / 2;
}

/// Dekodierte Geld-Grafik (RGBA, unprämultipliziert) mit Pixelzugriff an
/// relativen Stellen (0..1, 0..1) – so wie `BoxFit.contain` sie in ihr
/// rechteckiges Bild-Widget legt.
class _Vorlage {
  _Vorlage(this.breite, this.hoehe, this.bytes);

  final int breite;
  final int hoehe;
  final Uint8List bytes;

  static Future<_Vorlage> dekodiere(String pfad) async {
    final codec = await ui.instantiateImageCodec(File(pfad).readAsBytesSync());
    final frame = await codec.getNextFrame();
    try {
      final data = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      return _Vorlage(
        frame.image.width,
        frame.image.height,
        data!.buffer.asUint8List(),
      );
    } finally {
      frame.image.dispose();
    }
  }

  /// Farbe der PNG an der relativen Stelle ([u], [v]).
  Color an(double u, double v) {
    final x = (u * breite).floor().clamp(0, breite - 1);
    final y = (v * hoehe).floor().clamp(0, hoehe - 1);
    final i = (y * breite + x) * 4;
    return Color.fromARGB(bytes[i + 3], bytes[i], bytes[i + 1], bytes[i + 2]);
  }

  /// Alpha (0..255) am Pixel ([x], [y]).
  int alpha(int x, int y) => bytes[(y * breite + x) * 4 + 3];

  /// Halbmesser der opaken Scheibe der Münz-Grafik relativ zur Breite der
  /// PNG (0..0,5): entlang der Mittelachsen von links, rechts, oben und unten
  /// bis zum ersten opaken Pixel (Alpha > 200).
  late final double opakerRadius = () {
    int erster(List<int> alphaWerte) => alphaWerte.indexWhere((a) => a > 200);
    final y = hoehe ~/ 2;
    final x = breite ~/ 2;
    final links = erster([for (var i = 0; i < breite; i++) alpha(i, y)]);
    final rechts = erster([for (var i = breite - 1; i >= 0; i--) alpha(i, y)]);
    final oben = erster([for (var j = 0; j < hoehe; j++) alpha(x, j)]);
    final unten = erster([for (var j = hoehe - 1; j >= 0; j--) alpha(x, j)]);
    var rand = 0;
    for (final v in [links, rechts, oben, unten]) {
      if (v < 0 || v > rand) rand = v;
    }
    return (breite / 2 - rand) / breite;
  }();
}

/// Bildschirm-Vorschau für das Bildschirmfoto „fünf Münzen im echten
/// Größenverhältnis“: die fünf Münzen nebeneinander (Münz-Widget der App in
/// der Basisgröße des Geld-Schlittens, unten bündig wie im Schlitten), darunter
/// die Scheine in der Breite des Schlittens – alles mit den Schriften der App
/// beschriftet, im Bilderbuch-Maßstab des Geräts.
class _GeldVorschau extends StatelessWidget {
  const _GeldVorschau({required this.groesse});

  final Size groesse;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.fuer(groesse);
    final basis = BilderbuchMasse.schlittenMuenze * skala;
    final scheinBreite = BilderbuchMasse.schlittenSchein * skala;
    final lila = BilderbuchFarben.ink;
    TextStyle text(double groesse, FontWeight gewicht, Color farbe) =>
        TextStyle(
          fontFamily: 'Fredoka',
          fontSize: groesse * skala,
          fontWeight: gewicht,
          color: farbe,
        );
    return MaterialApp(
      theme: AppTheme.bilderbuch,
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: BilderbuchFarben.karte,
        body: BilderbuchSkala(
          faktor: skala,
          child: Padding(
            padding: EdgeInsets.all(24 * skala),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Die fünf Münzen im echten Größenverhältnis',
                  style: text(34, FontWeight.w700, lila),
                ),
                SizedBox(height: 6 * skala),
                Text(
                  'Issue #44 AP3 · Breiten 345 : 384 : 415 : 399 : 438 px wie '
                  'die PNGs (10 Cent · 20 Cent · 50 Cent · 1 € · 2 €)',
                  style: text(18, FontWeight.w600, BilderbuchFarben.ink2),
                ),
                SizedBox(height: 28 * skala),
                Row(
                  key: const ValueKey<String>('vorschau-muenzen'),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < Muenzwert.values.length; i++) ...[
                      if (i > 0) SizedBox(width: 18 * skala),
                      EuroMuenze.nachRegel(Muenzwert.values[i], basis: basis),
                    ],
                  ],
                ),
                SizedBox(height: 40 * skala),
                Text(
                  'Geldscheine: 5 € bis 500 €',
                  style: text(26, FontWeight.w700, lila),
                ),
                SizedBox(height: 16 * skala),
                Wrap(
                  key: const ValueKey<String>('vorschau-scheine'),
                  spacing: 24 * skala,
                  runSpacing: 16 * skala,
                  children: [
                    for (final wert in scheinNamen.keys)
                      GeldStueckBild(wert: wert, breite: scheinBreite),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
