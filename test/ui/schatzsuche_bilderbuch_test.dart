import 'dart:io';

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/schatzsuche/screen.dart';
import 'package:lernolino/games/schatzsuche/welt.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/aufgabe.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/treasure_hunt/fackel_pille.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_frage_block.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_karte.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_slots.dart';
import 'package:lernolino/ui/widgets/karte.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/widgets/spruch_band.dart';

import '../golden/golden_helfer.dart';

/// Schatzsuche 05_schatzsuche im Bilderbuch-Stil (UI-Upgrade AP5): Plätze der
/// Truhen und Wizzys laut Entwurf, Fackel-Pille, Spruch-Band mit lesbarem
/// Zauberspruch, Antwort-Kristalle, Aufbau des Screens in der echten App auf
/// den Zielgrößen (800×1280, 600×960) und im Portrait-Format der Abnahme
/// (520×915), Touch-Ziele ≥ 72 dp, Spielablauf (falsch → Hinweis und Wobble,
/// richtig → Lob und Fortschritt, Rundenende) – die bestehenden Keys bleiben.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const Key homeSchatzsuche = ValueKey<String>('home-schatzsuche');
  const Key ton = ValueKey<String>('touch-ton');
  const Key zurueck = ValueKey<String>('touch-zurueck');

  /// Entwurfs-Aufgabe (05_schatzsuche): 7 + 5 = ?, Kristalle 11, 12, 13, 10.
  final entwurfsAufgabe = MatheAufgabe(
    klasse: 1,
    familie: Aufgabenfamilie.add,
    zauberspruch: '7 + 5',
    antwort: 12,
    optionen: <int>[11, 12, 13, 10],
  );

  /// Asset-Pfad eines Bild-Widgets (Image.asset ggf. in einer ResizeImage).
  String? assetVon(Image image) {
    final provider = image.image;
    if (provider is AssetImage) return provider.assetName;
    if (provider is ResizeImage && provider.imageProvider is AssetImage) {
      return (provider.imageProvider as AssetImage).assetName;
    }
    return null;
  }

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Lässt die Grafiken dekodieren (Image.asset dekodiert asynchron – in
  /// Tests nur über runAsync + precacheImage), damit Karten, Truhen und
  /// Kristalle im Bildschirmfoto sichtbar sind.
  Future<void> ladeBilder(WidgetTester tester) async {
    await tester.pump();
    for (final element in find.byType(Image).evaluate().toList()) {
      final provider = (element.widget as Image).image;
      await tester.runAsync(
        () => precacheImage(provider, element, onError: (_, _) {}),
      );
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> bildschirmfoto(
    WidgetTester tester,
    Finder wurzel,
    String name,
  ) async {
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

  Future<void> oeffneSchatzsuche(WidgetTester tester) async {
    await tester.tap(find.byKey(homeSchatzsuche));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SchatzsucheScreen), findsOneWidget);
  }

  SchatzWelt weltVon(WidgetTester tester) => tester
      .widget<GameWidget>(
        find.descendant(
          of: find.byType(SchatzsucheScreen),
          matching: find.byWidgetPredicate((w) => w is GameWidget),
        ),
      )
      .game! as SchatzWelt;

  void pruefeZiel(WidgetTester tester, Key key, String wann) {
    expect(find.byKey(key).hitTestable(), findsOneWidget,
        reason: '$wann: $key fehlt');
    final size = tester.getSize(find.byKey(key));
    expect(size.width, greaterThanOrEqualTo(72), reason: '$wann: $key $size');
    expect(size.height, greaterThanOrEqualTo(72), reason: '$wann: $key $size');
  }

  group('SchatzSlots – Plätze der Truhen und Wizzys wie im Entwurf', () {
    test('offene Truhe oben: Mitte (400, 300), 200 breit', () {
      final p = SchatzSlots.platz(-1);
      expect(p.mitte, const Offset(400, 300));
      expect(p.breite, 200);
      expect(p.deckkraft, 1);
    });

    test('aktuelle Truhe: Mitte (310, 525), 180 breit – linke Kante 220, Oberkante 440',
        () {
      final p = SchatzSlots.platz(0);
      expect(p.mitte.dx, 310);
      expect(p.breite, 180);
      expect(p.mitte.dx - p.breite / 2, closeTo(220, 0.01));
      expect(p.mitte.dy - p.breite * SchatzSlots.truheVerhaeltnis / 2,
          closeTo(440, 0.5));
      expect(p.deckkraft, 1);
    });

    test('nächste Truhe: Mitte (365, 720), 150 breit, 85 %', () {
      final p = SchatzSlots.platz(1);
      expect(p.mitte, const Offset(365, 720));
      expect(p.breite, 150);
      expect(p.deckkraft, 0.85);
    });

    test('weiter oben und unten: je Platz weiter, ausblendend', () {
      expect(SchatzSlots.platz(-1.5).deckkraft, 0);
      expect(SchatzSlots.platz(-2).mitte.dy, 75);
      expect(SchatzSlots.platz(2).deckkraft, 0);
      expect(SchatzSlots.platz(2).mitte, const Offset(440, 930));
      // Zwischenwerte liegen auf der Strecke.
      final mitte = SchatzSlots.platz(-0.5).mitte;
      expect(mitte.dx, 355);
      expect(mitte.dy, 412.5);
    });

    test('Öffnen (Issue #11 AP1): wächst an Platz 0 mit easeOut auf 255, weiter oben weich auf 200',
        () {
      expect(SchatzSlots.breite(0, 0), 180);
      expect(SchatzSlots.breite(0, 0.4), 180, reason: 'Wackeln ändert die Größe nicht');
      expect(SchatzSlots.breite(0, 0.7),
          closeTo(180 + 75 * Curves.easeOut.transform(0.5), 1e-9));
      expect(SchatzSlots.breite(0, 1), 255);
      expect(SchatzSlots.breite(-0.5, 1), closeTo(227.5, 1e-9), reason: 'auf dem Weg nach oben halb');
      expect(SchatzSlots.breite(-1, 1), 200, reason: 'offene Truhe oben 200 breit');
      expect(SchatzSlots.breite(1, 0), 150);
    });

    test('Glühen: nur die aktuelle, geschlossene Truhe, schwächer mit der Zeit',
        () {
      expect(SchatzSlots.gluehen(0, 0, 1), 1);
      expect(SchatzSlots.gluehen(0, 0, 0), BilderbuchMasse.truheGlowMinDeckkraft);
      expect(SchatzSlots.gluehen(0, 0.2, 1), 0, reason: 'ab dem Wackeln kein Glühen mehr');
      expect(SchatzSlots.gluehen(0, 1, 1), 0, reason: 'offene Truhe glüht nicht');
      expect(SchatzSlots.gluehen(-1, 1, 1), 0);
      expect(SchatzSlots.gluehen(1, 0, 1), 0, reason: 'nächste Truhe glüht nicht');
      expect(SchatzSlots.gluehen(0.25, 0, 1), 0.5);
    });

    test('Wizzy steht rechts der aktuellen Truhe: (400, 470), 120 breit', () {
      final w = SchatzSlots.wizzy(0, 0);
      expect(w.obenLinks.dx, closeTo(400, 0.01));
      expect(w.obenLinks.dy, closeTo(470, 0.5));
      expect(w.breite, 120);
      expect(w.hoehe, closeTo(120 * 584 / 512, 0.01));
    });

    test('Lauf und Hüpfen: zwischen 40 % und 90 % des Wechsels (Issue #11 AP2, '
        'nach der Ankunft des Edelsteins), drei Hüpfer, an Anfang und Ende 0', () {
      expect(SchatzSlots.lauf(0), 0);
      expect(SchatzSlots.lauf(0.4), 0, reason: 'Wizzy wartet auf den Edelstein');
      expect(SchatzSlots.lauf(0.65), closeTo(0.5, 0.001));
      expect(SchatzSlots.lauf(0.9), 1);
      expect(SchatzSlots.lauf(1), 1);
      expect(SchatzSlots.huepf(0), 0);
      expect(SchatzSlots.huepf(1), 0);
      expect(SchatzSlots.huepf(1 / 3), closeTo(0, 1e-9),
          reason: 'Landung zwischen zwei Hüpfern');
      expect(SchatzSlots.huepf(1 / 2), closeTo(-BilderbuchMasse.wizzyHuepfHoehe, 1e-9),
          reason: 'Höhepunkt des mittleren Hüpfers');
      expect(
        SchatzSlots.huepf(1 / 6),
        closeTo(-BilderbuchMasse.wizzyHuepfHoehe / 2, 1e-9),
        reason: 'erster Hüpfer: halbe Höhe (Umschlag sin(t·π) bei 1/6)',
      );
    });
  });

  group('FackelPille', () {
    testWidgets('eine Flamme je Truhe, geöffnete in Farbe, Rest grau; Semantik',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: FackelPille(anzahl: 6, offen: 4)),
          ),
        ),
      );
      final pillen = find.byType(FackelPille);
      expect(pillen, findsOneWidget);
      expect(
        find.descendant(of: pillen, matching: find.byType(Image)),
        findsNWidgets(6),
        reason: '6 Truhen → 6 Flammen',
      );
      expect(
        find.descendant(of: pillen, matching: find.byType(ColorFiltered)),
        findsNWidgets(2),
        reason: '2 verloschene Flammen grau',
      );
      expect(
        find.bySemanticsLabel('Truhe 5 von 6'),
        findsOneWidget,
      );
      final h = tester.getSize(pillen).height;
      expect(h, BilderbuchMasse.zaehlerHoehe);
      expect(tester.takeException(), isNull);
    });
  });

  group('ZauberSpruchText', () {
    testWidgets('genau ein Text unter dem Key, Rechenzeichen in Lila darüber',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ZauberSpruchText(text: '7 + 5')),
        ),
      );
      final unterKey = find.descendant(
        of: find.byKey(SchatzKeys.zauberspruch),
        matching: find.byType(Text),
      );
      expect(unterKey, findsOneWidget);
      expect(tester.widget<Text>(unterKey).data, '7 + 5');
      expect(find.text('7 + 5'), findsOneWidget);
      final zeichen = tester.widget<Text>(find.text('+'));
      expect(zeichen.style?.color, BilderbuchFarben.lila);
      // Das Zeichen liegt deckungsgleich über dem Plus des Texts: Im
      // Test-Schriftbild ist jede Glyphe gleich breit – „7 “ sind zwei
      // fünftel des Texts „7 + 5“, das Plus das dritte.
      final text = tester.getRect(find.text('7 + 5'));
      final plus = tester.getRect(find.text('+'));
      expect(plus.left, closeTo(text.left + text.width * 2 / 5, 1));
      expect(plus.width, closeTo(text.width / 5, 1));
      expect(plus.top, closeTo(text.top, 1));
    });

    testWidgets('Sachtext ohne Rechenzeichen: kein Überlagerungstext', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ZauberSpruchText(text: 'Wie viele Äpfel?')),
        ),
      );
      expect(find.text('Wie viele Äpfel?'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(SchatzKeys.zauberspruch),
          matching: find.byType(Text),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(ZauberSpruchText),
          matching: find.byType(Stack),
        ),
        findsNothing,
      );
    });
  });

  group('SpruchBand mit inhalt', () {
    testWidgets('setzt den eigenen Text-Teil vor die Lücke, Semantik aus text',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SpruchBand(
              text: '7 + 5 =',
              lueckeText: '?',
              inhalt: Row(
                mainAxisSize: MainAxisSize.min,
                children: [Text('7 + 5'), Text(' =')],
              ),
            ),
          ),
        ),
      );
      expect(find.text('7 + 5'), findsOneWidget);
      expect(find.text(' ='), findsOneWidget);
      expect(find.text('?'), findsOneWidget);
      // Reihenfolge im Band: Text, Gleichheitszeichen, Lücke.
      expect(
        tester.getCenter(find.text('7 + 5')).dx,
        lessThan(tester.getCenter(find.text(' =')).dx),
      );
      expect(
        tester.getCenter(find.text(' =')).dx,
        lessThan(tester.getCenter(find.text('?')).dx),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('Schatzsuche-Screen in der Shell (05_schatzsuche)', () {
    setUpAll(ladeBilderbuchSchriften);

    for (final (name, groesse) in const <(String, Size)>[
      ('800x1280', Size(800, 1280)),
      ('600x960', Size(600, 960)),
      ('520x915', Size(520, 915)),
    ]) {
      testWidgets('Aufbau bei $name dp: Kopfleiste mit Zurück, Fackel-Pille, '
          'Lautsprecher, Karte, Spruch-Band, Kristalle – kein Überlauf',
          (tester) async {
        stelleGroesseEin(tester, groesse);
        await tester.pumpWidget(const LernolinoApp());
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        await oeffneSchatzsuche(tester);
        await ladeBilder(tester);

        expect(find.byType(HomeScreen), findsNothing);
        expect(find.text('Zahlen-Schatzsuche'), findsNothing,
            reason: '05_schatzsuche zeigt keinen Titel in der Kopfleiste');
        expect(find.byType(Kopfleiste), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(Kopfleiste),
            matching: find.byType(FackelPille),
          ),
          findsOneWidget,
          reason: 'Fackel-Pille in der Kopfleiste',
        );
        expect(
          find.descendant(
            of: find.byType(Kopfleiste),
            matching: find.byType(ZaehlerPille),
          ),
          findsNothing,
          reason: '05_schatzsuche hat keine Stern-/Münz-Pille',
        );
        // Kein Text in der Kopfleiste: Zähler und Titel fehlen.
        expect(
          find.descendant(
            of: find.byType(Kopfleiste),
            matching: find.byType(Text),
          ),
          findsNothing,
        );

        // Bestehende Keys bleiben: Zurück, Zauberspruch, Antwort-Kristalle.
        expect(find.byKey(SchatzKeys.zurueck), findsOneWidget);
        pruefeZiel(tester, zurueck, 'Schatzsuche');
        pruefeZiel(tester, ton, 'Schatzsuche');
        final spruch = find.byKey(SchatzKeys.zauberspruch);
        expect(spruch, findsOneWidget);
        expect(
          tester.widget<Text>(
            find.descendant(of: spruch, matching: find.byType(Text)),
          ),
          isA<Text>(),
        );
        final runde = weltVon(tester).runde;
        expect(find.text(runde.aufgabe!.zauberspruch), findsOneWidget);
        expect(find.byType(SpruchBand), findsOneWidget);
        expect(find.text(' ='), findsOneWidget, reason: 'Gleichheitszeichen');
        expect(find.text('?'), findsOneWidget);
        expect(find.text(SchatzTexte.zauberspruch), findsOneWidget);
        expect(find.text(SchatzTexte.hinweis), findsNothing);
        for (var i = 0; i < runde.aufgabe!.optionen.length; i++) {
          final legacy = find.byKey(SchatzKeys.antwort(i));
          expect(legacy, findsOneWidget);
          final size = tester.getSize(legacy);
          expect(size.width, greaterThanOrEqualTo(72));
          expect(size.height, greaterThanOrEqualTo(72));
          pruefeZiel(tester, const ValueKey<String>('touch-antwort-0'),
              i == 0 ? 'Schatzsuche' : '×');
          expect(
            find.text('${runde.aufgabe!.optionen[i]}'),
            findsOneWidget,
          );
        }
        expect(find.byKey(SchatzKeys.antwort(3)), findsNothing,
            reason: 'Klasse 1 hat 3 Kristalle');

        // Karte: Hintergrund bg_karte, Truhen (zu) und Wizzy aus assets/ui.
        expect(
          find.byWidgetPredicate(
            (w) => w is Image && assetVon(w) == BilderbuchAssets.bgKarte,
          ),
          findsOneWidget,
        );
        expect(find.byType(SchatzKarte), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is Image && assetVon(w) == BilderbuchAssets.truhe,
          ),
          findsWidgets,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is Image && assetVon(w) == BilderbuchAssets.wizzy,
          ),
          findsOneWidget,
        );

        // Kristalle überlappen weder das Band noch einander, alles im Bild;
        // Band 132 hoch, Kristalle 150 hoch mit 40 Außenabstand und 18 Lücke
        // (alles skaliert), 34 zwischen Band und Kristallen, 46 zum Rand.
        final band = tester.getRect(find.byType(SpruchBand));
        final skala = BilderbuchSkala.fuer(groesse);
        expect(band.height, closeTo(BilderbuchMasse.spruchHoehe * skala, 0.5));
        expect(band.left, 0);
        expect(band.right, groesse.width);
        final aussen = (BilderbuchMasse.spruchAussen + BilderbuchMasse.antwortGap / 2) * skala;
        for (var i = 0; i < 3; i++) {
          final k = tester.getRect(find.byKey(SchatzKeys.antwort(i)));
          expect(k.top, greaterThanOrEqualTo(band.bottom));
          expect(k.height, closeTo(BilderbuchMasse.antwortHoehe * skala, 0.5));
          expect(k.bottom, lessThanOrEqualTo(groesse.height));
          expect(k.left, greaterThanOrEqualTo(0));
          expect(k.right, lessThanOrEqualTo(groesse.width));
          for (var j = i + 1; j < 3; j++) {
            final kj = tester.getRect(find.byKey(SchatzKeys.antwort(j)));
            expect(k.overlaps(kj), isFalse);
            if (j == i + 1) {
              expect(kj.left - k.right,
                  closeTo(BilderbuchMasse.antwortGap * skala, 0.5),
                  reason: 'Lücke zwischen Kristall $i und $j');
            }
          }
        }
        final erste = tester.getRect(find.byKey(SchatzKeys.antwort(0)));
        final letzte = tester.getRect(find.byKey(SchatzKeys.antwort(2)));
        expect(erste.left, closeTo(aussen, 0.5));
        expect(letzte.right, closeTo(groesse.width - aussen, 0.5));
        expect(erste.top - band.bottom,
            closeTo(BilderbuchMasse.schatzBandAbstand * skala, 0.5));
        // Untere Kante der Kristalle: 46 (skaliert) über dem Rand.
        expect(
          groesse.height - letzte.bottom,
          closeTo(BilderbuchMasse.schatzUnten * skala, 0.5),
        );

        // Flame-Spielfläche ist durchsichtig (die Karte bleibt sichtbar).
        expect(weltVon(tester).backgroundColor().a, 0);

        expect(tester.takeException(), isNull, reason: 'kein Überlauf');
      });
    }

    // Regression Review PR #31: Auf 600 × 960 lasen Inhalt und Karte den
    // Bilderbuch-Maßstab oberhalb der BilderbuchSkala (1,0 statt 0,75) –
    // Truhen und Wizzy hingen 18 dp zu tief. Die Entwurfs-Koordinaten sind
    // absolut zum Screen (die Karte beginnt unter der Kopfleiste, der Versatz
    // hebt das auf): Mitte der Truhe = Entwurfsplatz × Maßstab, unabhängig
    // von der Kopfleisten-Höhe (72-dp-Minimum macht sie bei kleinem Maßstab
    // im Entwurfs-Rahmen höher).
    for (final (name, groesse) in const <(String, Size)>[
      ('800x1280', Size(800, 1280)),
      ('600x960', Size(600, 960)),
      ('520x915', Size(520, 915)),
    ]) {
      testWidgets(
          'Regression Truhen-Plätze bei $name dp: aktuelle und nächste Truhe '
          'sowie Wizzy auf den Entwurfs-Plätzen × Maßstab',
          (tester) async {
        stelleGroesseEin(tester, groesse);
        await tester.pumpWidget(const LernolinoApp());
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        await oeffneSchatzsuche(tester);
        // Die Welt füllt die Zahl der Truhen erst nach dem Laden (onLoad);
        // je Truhe stehen dann zwei Bilder im Baum (Silhouette und Truhe).
        final runde = weltVon(tester).runde;
        final truhen = find.byWidgetPredicate(
          (w) => w is Image && assetVon(w) == BilderbuchAssets.truhe,
        );
        for (var i = 0;
            i < 20 && truhen.evaluate().length < 2 * runde.truhenZahl;
            i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await ladeBilder(tester);
        expect(truhen, findsNWidgets(2 * runde.truhenZahl));
        expect(runde.station, 0, reason: 'Start der Runde: Truhe 0 ist aktuell');
        expect(runde.geoeffneteTruhen, 0);

        final skala = BilderbuchSkala.fuer(groesse);
        // Je Truhe zwei Bilder an derselben Stelle in Stations-Reihenfolge:
        // die Glühen-Silhouette (unter ColorFiltered) und die geschlossene
        // Truhe – beide füllen den Platz der Truhe.
        // Aktuelle Truhe (Station 0): Mitte (310, 525) im Entwurf.
        final aktuell = tester.getRect(truhen.at(0));
        expect(
          tester.getRect(truhen.at(1)).center,
          offsetMoreOrLessEquals(aktuell.center, epsilon: 0.01),
          reason: 'Glühen und geschlossene Truhe deckungsgleich',
        );
        expect(
          aktuell.center,
          offsetMoreOrLessEquals(
            BilderbuchMasse.truhePlatzAktuell * skala,
            epsilon: 0.5,
          ),
          reason: 'Mitte der aktuellen Truhe bei $name',
        );
        expect(
          aktuell.size.width,
          closeTo(BilderbuchMasse.truheAktuell * skala, 0.5),
          reason: 'Breite der aktuellen Truhe',
        );
        // Nächste Truhe (Station 1): Mitte (365, 720), schmaler.
        final naechste = tester.getRect(truhen.at(2));
        expect(
          naechste.center,
          offsetMoreOrLessEquals(
            BilderbuchMasse.truhePlatzNaechste * skala,
            epsilon: 0.5,
          ),
          reason: 'Mitte der nächsten Truhe bei $name',
        );
        expect(
          naechste.size.width,
          closeTo(BilderbuchMasse.truheEntfernt * skala, 0.5),
        );
        // Wizzy rechts der aktuellen Truhe (Entwurf: 120 breit bei 400, 470).
        final wizzy = tester.getRect(
          find.byWidgetPredicate(
            (w) => w is Image && assetVon(w) == BilderbuchAssets.wizzy,
          ),
        );
        final ort = SchatzSlots.wizzy(0, 0);
        expect(
          wizzy,
          rectMoreOrLessEquals(
            Rect.fromLTWH(
              ort.obenLinks.dx * skala,
              ort.obenLinks.dy * skala,
              ort.breite * skala,
              ort.hoehe * skala,
            ),
            epsilon: 0.5,
          ),
          reason: 'Wizzy an der aktuellen Truhe bei $name',
        );
        expect(wizzy.left, closeTo(aktuell.right, 0.5),
            reason: 'Wizzy beginnt an der rechten Kante der Truhe');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Bildschirmfoto Entwurfs-Stand (4 von 6 Truhen offen, 7 + 5)',
        (tester) async {
      stelleGroesseEin(tester, const Size(800, 1280));
      await tester.pumpWidget(const LernolinoApp());
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      await oeffneSchatzsuche(tester);
      final welt = weltVon(tester);
      final runde = welt.runde;
      Finder spielText(String text) => find.descendant(
            of: find.byType(SchatzsucheScreen),
            matching: find.text(text),
          );
      for (var i = 0; i < 4; i++) {
        await tester.tap(spielText('${runde.aufgabe!.antwort}'));
        await tester.pump(const Duration(seconds: 6));
      }
      expect(runde.station, 4);
      expect(runde.geoeffneteTruhen, 4);
      runde.aufgabe = entwurfsAufgabe;
      runde.notifyListeners();
      await tester.pump(const Duration(milliseconds: 400));
      await ladeBilder(tester);
      await tester.pump(const Duration(milliseconds: 100));
      await bildschirmfoto(tester, find.byType(LernolinoApp), 'ap5-schatzsuche-entwurf-800x1280');

      stelleGroesseEin(tester, const Size(600, 960));
      await tester.pump(const Duration(milliseconds: 300));
      await ladeBilder(tester);
      await tester.pump(const Duration(milliseconds: 100));
      await bildschirmfoto(tester, find.byType(LernolinoApp), 'ap5-schatzsuche-entwurf-600x960');
    });
  });
}
