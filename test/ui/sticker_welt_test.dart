import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/schatzsuche/schatz_sticker.dart';
import 'package:lernolino/ui/round_end/round_end_view_data.dart';
import 'package:lernolino/ui/screens/sticker_worlds/sticker_welten_keys.dart';
import 'package:lernolino/ui/screens/sticker_worlds/sticker_welten_screen.dart';
import 'package:lernolino/ui/sticker/spiel_sticker_bild.dart';
import 'package:lernolino/ui/sticker/sticker_katalog.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:material_ui/material_ui.dart';

/// AP11 – Sticker-Welt: Modell, Ablage, Katalog und die Wirkung auf die
/// Sticker-Bilder der Spiele (Entwurf 12_sticker_welten, „Für Eltern“).
///
/// Asset-Pfad eines [Image]: `Image.asset` mit `cacheWidth` verpackt den
/// Provider in ein `ResizeImage`, daher der Blick hinein.
String assetVon(Image image) {
  final provider = image.image;
  if (provider is ResizeImage) {
    return (provider.imageProvider as AssetImage).assetName;
  }
  return (provider as AssetImage).assetName;
}

void main() {
  group('StickerWelt', () {
    test('Schlüssel bilden die Welt ab, Unbekanntes ist null', () {
      for (final welt in StickerWelt.values) {
        expect(StickerWelt.ausSchluessel(welt.schluessel), welt);
      }
      expect(StickerWelt.ausSchluessel(null), isNull);
      expect(StickerWelt.ausSchluessel('poney'), isNull);
      expect(StickerWelt.prinzessinnen.titel, 'Prinzessinnen');
      expect(StickerWelt.fahrzeuge.titel, 'Fahrzeuge');
    });
  });

  group('StickerWeltStore', () {
    test('In-Memory speichert und liest die Wahl', () async {
      final store = InMemoryStickerWeltStore();
      expect(store.sofort, isNull, reason: 'erster Start: noch nichts gewählt');
      expect(await store.read(), isNull);
      await store.write(StickerWelt.fahrzeuge);
      expect(store.sofort, StickerWelt.fahrzeuge);
      expect(await store.read(), StickerWelt.fahrzeuge);
    });

    test('Datei-Store: Wahl überlebt einen Neustart (neue Instanz)', () async {
      final ordner = await Directory.systemTemp.createTemp('wizzydo_welt');
      addTearDown(() => ordner.delete(recursive: true));
      final erster = FileStickerWeltStore(verzeichnis: () async => ordner);
      expect(await erster.read(), isNull, reason: 'ohne Datei: noch nicht gewählt');
      await erster.write(StickerWelt.fahrzeuge);
      expect(erster.sofort, StickerWelt.fahrzeuge);

      final zweiter = FileStickerWeltStore(verzeichnis: () async => ordner);
      expect(zweiter.sofort, isNull, reason: 'vor dem Lesen noch unbekannt');
      expect(await zweiter.read(), StickerWelt.fahrzeuge);
      expect(zweiter.sofort, StickerWelt.fahrzeuge);
    });

    test('Datei-Store: beschädigter Inhalt gilt als noch nicht gewählt',
        () async {
      final ordner = await Directory.systemTemp.createTemp('wizzydo_welt');
      addTearDown(() => ordner.delete(recursive: true));
      final datei = File('${ordner.path}/${FileStickerWeltStore.dateiName}');
      await datei.writeAsString('{kein json');
      final store = FileStickerWeltStore(verzeichnis: () async => ordner);
      expect(await store.read(), isNull);

      await datei.writeAsString('{"welt":"poney"}');
      expect(await FileStickerWeltStore(verzeichnis: () async => ordner).read(),
          isNull);
    });

    test('Datei-Store: Schreibfehler ändern die Wahl nicht', () async {
      final store = FileStickerWeltStore(
        verzeichnis: () async => throw StateError('kein Verzeichnis'),
      );
      await expectLater(store.write(StickerWelt.prinzessinnen), completes);
      expect(store.sofort, StickerWelt.prinzessinnen);
    });
  });

  group('StickerWeltController', () {
    test('erster Start: ohne Wahl geladen, Auswahl nötig', () async {
      final store = InMemoryStickerWeltStore();
      final controller = StickerWeltController(store: store);
      addTearDown(controller.dispose);
      expect(controller.wert, isNull);
      expect(controller.geladen, isFalse);
      await controller.lade();
      expect(controller.geladen, isTrue);
      expect(controller.wert, isNull);
    });

    test('gespeicherte Welt wird beim Laden übernommen', () async {
      final store = InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge);
      final controller = StickerWeltController(store: store);
      addTearDown(controller.dispose);
      await controller.lade();
      expect(controller.wert, StickerWelt.fahrzeuge);
      expect(controller.geladen, isTrue);
    });

    test('waehle setzt, speichert dauerhaft und meldet es', () async {
      final store = InMemoryStickerWeltStore();
      final controller = StickerWeltController(store: store);
      addTearDown(controller.dispose);
      var meldungen = 0;
      controller.addListener(() => meldungen++);

      controller.waehle(StickerWelt.fahrzeuge);
      expect(controller.wert, StickerWelt.fahrzeuge);
      expect(controller.geladen, isTrue);
      expect(meldungen, 1);
      await pumpEventQueue();
      expect(await store.read(), StickerWelt.fahrzeuge);
    });
  });

  group('StickerKatalog', () {
    test('jede Welt bringt exakt 15 Motive in Slot-Reihenfolge mit', () {
      expect(StickerWelt.prinzessinnen.sticker.length, 15);
      expect(StickerWelt.prinzessinnen.sticker.first,
          'assets/ui/sticker_prinzessin.png');
      expect(StickerWelt.prinzessinnen.sticker.last,
          'assets/ui/sticker_herz.png');
      expect(StickerWelt.fahrzeuge.sticker.length, 15);
      expect(StickerWelt.fahrzeuge.sticker.first,
          'assets/ui/sticker_polizei.png');
      expect(StickerWelt.fahrzeuge.sticker.last,
          'assets/ui/sticker_rakete.png');
    });

    test('die Welt bestimmt die Grafik jedes Spiel-Stickers', () {
      for (final art in RundenEndeStickerArt.values) {
        for (var index = 0; index < 4; index++) {
          final grafik = StickerKatalog.stickerFuer(art, index, StickerWelt.fahrzeuge);
          expect(StickerWelt.fahrzeuge.sticker, contains(grafik));
          final pGrafik =
              StickerKatalog.stickerFuer(art, index, StickerWelt.prinzessinnen);
          expect(StickerWelt.prinzessinnen.sticker, contains(pGrafik));
          expect(
            pGrafik,
            isNot(grafik),
            reason: '$art/$index: andere Welt, anderer Sticker',
          );
        }
      }
      // Schatzsuche nutzt Slots 5..8 in beiden Welten.
      expect(
        StickerKatalog.stickerFuer(
          RundenEndeStickerArt.schatz,
          0,
          StickerWelt.fahrzeuge,
        ),
        'assets/ui/sticker_hubschrauber.png',
      );
      expect(
        StickerKatalog.stickerFuer(
          RundenEndeStickerArt.schatz,
          1,
          StickerWelt.prinzessinnen,
        ),
        'assets/ui/sticker_diadem.png',
      );
    });

    test('in jeder Welt sind alle Motive in den Spielen erreichbar', () {
      for (final welt in StickerWelt.values) {
        final gesehen = <String>{
          for (var stickerId = 1; stickerId <= 5; stickerId++)
            StickerKatalog.puzzleStickerFuer(stickerId, welt),
          for (final art in RundenEndeStickerArt.values)
            for (var index = 0; index < 4; index++)
              StickerKatalog.stickerFuer(art, index, welt),
        };
        expect(gesehen, welt.sticker.toSet(), reason: '${welt.titel}: alle Motive');
      }
    });
  });

  group('SpielStickerBild', () {
    testWidgets('ohne Welt bleibt das bisherige gemalte Emblem', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Center(
            child: SpielStickerBild(
              art: RundenEndeStickerArt.schatz,
              index: 0,
              size: 110,
            ),
          ),
        ),
      );
      expect(find.byType(SchatzStickerBild), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('mit Welt zeigt es den Sticker der Welt', (tester) async {
      final controller = StickerWeltController(
        store: InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: StickerWeltScope(
            controller: controller,
            child: const Center(
              child: SpielStickerBild(
                art: RundenEndeStickerArt.schatz,
                index: 0,
                size: 110,
              ),
            ),
          ),
        ),
      );
      expect(find.byType(SchatzStickerBild), findsNothing);
      final image = tester.widget<Image>(find.byType(Image));
      expect(assetVon(image), 'assets/ui/sticker_hubschrauber.png');

      // Wechsel der Welt tauscht das Bild, ohne den Baum neu zu hängen.
      controller.waehle(StickerWelt.prinzessinnen);
      await tester.pump();
      expect(assetVon(tester.widget<Image>(find.byType(Image))),
          'assets/ui/sticker_frosch.png');
    });
  });

  group('StickerWeltenScreen (Entwurf 12_sticker_welten)', () {
    const groessen = <Size>[Size(800, 1280), Size(600, 960)];

    for (final groesse in groessen) {
      testWidgets('Aufbau ohne Überlauf bei ${groesse.width.toInt()}×${groesse.height.toInt()}',
          (tester) async {
        tester.view.physicalSize = groesse;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        StickerWelt? gewaehlt;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.bilderbuch,
            home: StickerWeltenScreen(onWahl: (welt) => gewaehlt = welt),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byKey(StickerWeltenKeys.screen), findsOneWidget);
        expect(find.byKey(StickerWeltenKeys.frage), findsOneWidget);
        expect(find.text(StickerWeltenTexte.frage), findsOneWidget);
        expect(find.text(StickerWeltenTexte.hinweis), findsOneWidget);
        expect(find.text('Prinzessinnen'), findsOneWidget);
        expect(find.text('Fahrzeuge'), findsOneWidget);
        for (final welt in StickerWelt.values) {
          expect(find.byKey(StickerWeltenKeys.karte(welt)), findsOneWidget);
        }

        // Touch-Fläche: die ganze Karte (InkWell unter dem Touch-Key), ≥ 72 dp.
        for (final welt in StickerWelt.values) {
          final flaeche = find.descendant(
            of: find.byKey(StickerWeltenKeys.karteTouch(welt)),
            matching: find.byType(InkWell),
          );
          final Size groesseFlaeche = tester.getSize(flaeche.first);
          expect(groesseFlaeche.shortestSide, greaterThanOrEqualTo(72),
              reason: '${welt.titel}: Touch-Ziel');
          // Auch am Rand der Karte ist die Fläche antippbar.
          final zentrum = tester.getCenter(flaeche.first);
          expect(zentrum.dx, greaterThan(72));
          expect(zentrum.dx, lessThan(groesse.width - 72));
        }

        // Die ersten vier Sticker der Welt stehen auf ihrer Karte.
        for (final asset in StickerWelt.prinzessinnen.sticker.take(4)) {
          expect(
            find.descendant(
              of: find.byKey(StickerWeltenKeys.karte(StickerWelt.prinzessinnen)),
              matching: find.byWidgetPredicate(
                (w) => w is Image && assetVon(w) == asset,
              ),
            ),
            findsOneWidget,
          );
        }

        await tester.tap(find.byKey(StickerWeltenKeys.karteTouch(StickerWelt.fahrzeuge)));
        await tester.pump();
        expect(gewaehlt, StickerWelt.fahrzeuge);
      });
    }

    // Entwurf 12_sticker_welten (build.py, wizzy_blase): `padding:0 34px` –
    // die Wizzy-Zeile hat genau einen seitlichen Innenabstand von 34. Der
    // Baustein bringt ihn selbst mit; ein zweites Padding im Screen ließ
    // Wizzy bei 68 beginnen und die Blase 34 zu früh enden.
    for (final groesse in groessen) {
      testWidgets(
          'Wizzy-Zeile: Innenabstand 34 nur einmal bei ${groesse.width.toInt()}×${groesse.height.toInt()}',
          (tester) async {
        tester.view.physicalSize = groesse;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        final s = BilderbuchSkala.fuer(groesse);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.bilderbuch,
            home: BilderbuchSkala(
              faktor: s,
              child: StickerWeltenScreen(onWahl: (_) {}),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);

        final wizzy = find.byWidgetPredicate(
          (w) => w is Image && assetVon(w) == BilderbuchAssets.wizzy,
        );
        expect(wizzy, findsOneWidget);
        expect(
          tester.getTopLeft(wizzy).dx,
          moreOrLessEquals(BilderbuchMasse.wizzyZeilePadding * s, epsilon: 0.5),
          reason: 'Wizzy beginnt 34 dp vom linken Rand',
        );
        // Die Blase (Touch-Fläche) endet 34 dp vor dem rechten Rand.
        expect(
          tester.getTopRight(find.byKey(StickerWeltenKeys.frage)).dx,
          moreOrLessEquals(
            groesse.width - BilderbuchMasse.wizzyZeilePadding * s,
            epsilon: 0.5,
          ),
          reason: 'Blase endet 34 dp vor dem rechten Rand',
        );
      });
    }

    // Entwurf: `linear-gradient(160deg, …)` wie die Spielkarten des Home –
    // oben links Anfangsfarbe, unten rechts Endfarbe; nicht senkrecht.
    testWidgets('Welt-Karten: Verlauf 160° diagonal wie die Home-Spielkarten',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.bilderbuch,
          home: StickerWeltenScreen(onWahl: (_) {}),
        ),
      );
      await tester.pump();
      for (final welt in StickerWelt.values) {
        final verlauf = welt.verlauf;
        expect(verlauf.begin, Alignment.topLeft, reason: welt.titel);
        expect(verlauf.end, Alignment.bottomRight, reason: welt.titel);
        expect(verlauf.begin, BilderbuchFarben.kartePuzzle.begin);
        expect(verlauf.end, BilderbuchFarben.kartePuzzle.end);

        // Und so malt der Screen die Karte auch.
        final deko = tester
            .widgetList<DecoratedBox>(find.descendant(
              of: find.byKey(StickerWeltenKeys.karte(welt)),
              matching: find.byType(DecoratedBox),
            ))
            .map((w) => w.decoration)
            .whereType<BoxDecoration>()
            .firstWhere((d) => d.gradient != null);
        expect(deko.gradient, equals(verlauf));
      }
    });

    testWidgets('Später änderbar unter „Für Eltern“: Tipp auf die Karte wählt',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final gewaehlt = <StickerWelt>[];
      await tester.pumpWidget(
        MaterialApp(
          home: StickerWeltenScreen(
            onWahl: gewaehlt.add,
            onSprechen: () => gewaehlt.add(StickerWelt.prinzessinnen),
          ),
        ),
      );
      await tester.tap(find.byKey(StickerWeltenKeys.karteTouch(StickerWelt.prinzessinnen)));
      await tester.pump();
      expect(gewaehlt, <StickerWelt>[StickerWelt.prinzessinnen]);
    });
  });
}
