import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/duell/duell_sticker.dart';
import 'package:lernolino/games/markt/markt_sticker.dart';
import 'package:lernolino/games/schatzsuche/schatz_sticker.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';
import 'package:lernolino/ui/sticker/puzzle_buch_sticker.dart';
import 'package:lernolino/ui/widgets/buch_reiter.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/widgets/untere_navigation.dart';
import 'package:lernolino/ui/widgets/wizzy_sprechblase.dart';
import 'package:material_ui/material_ui.dart';

/// Stickerbuch im Bilderbuch-Stil (AP3, Entwurf 04_stickerbuch): Aufbau,
/// Slot-Zustände und Zähler-Bindung an den Fortschritt, Reiterwechsel ohne
/// Ladezeit, Play-Knopf, wirkungsloses Halten auf der Buch-Seite und
/// Touch-Ziele ≥ 72 dp bei 800 × 1280, 600 × 960 und dem schmalen Test-Format
/// der Abnahme.
void main() {
  const zielgroessen = <Size>[
    Size(800, 1280),
    Size(600, 960),
    Size(520, 915),
  ];

  /// Stand wie im Entwurf 04_stickerbuch: zwei Sticker komplett, Blume mit
  /// einem Teil, 24 Sterne; dazu 2 Schatz- und 1 Markt-Sticker.
  const entwurfsStand = ProgressState(
    solvedPuzzles: 7,
    xp: 24,
    schatzSticker: 2,
    marktSticker: 1,
    muenzen: 38,
  );

  /// Asset-Pfad eines [Image]: `Image.asset` mit `cacheWidth` verpackt den
  /// Provider in ein `ResizeImage`, daher der Blick hinein.
  String assetVon(Image image) {
    final provider = image.image;
    if (provider is AssetImage) return provider.assetName;
    if (provider is ResizeImage) {
      return (provider.imageProvider as AssetImage).assetName;
    }
    return provider.toString();
  }

  Finder bild(String asset) => find.byWidgetPredicate(
    (w) => w is Image && assetVon(w) == asset,
  );

  /// Grafik innerhalb der Buch-Seite (die Reiter nutzen denselben Stern
  /// als Symbol).
  Finder slotBild(String asset) => find.descendant(
    of: find.byKey(StickerbuchScreen.seiteKey),
    matching: bild(asset),
  );

  Future<void> pumpe(
    WidgetTester tester, {
    required Size groesse,
    ProgressState? stand,
    ProgressController? controller,
    VoidCallback? onPlay,
    ValueChanged<BilderbuchReiter>? onReiter,
    VoidCallback? onTon,
    VoidCallback? onSprechen,
  }) async {
    tester.view.physicalSize = groesse;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final screen = StickerbuchScreen(
      stand: stand,
      onPlay: onPlay,
      onReiter: onReiter,
      onTon: onTon,
      onSprechen: onSprechen,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.bilderbuch,
        home: controller == null
            ? screen
            : ProgressScope(controller: controller, child: screen),
      ),
    );
    await tester.pump();
  }

  /// Alle Touch-Ziele des Stickerbuchs (Puzzle-Reiter mit aktuellem Slot).
  const touchIds = <String>[
    'touch-buch-puzzle',
    'touch-buch-schaetze',
    'touch-buch-markt',
    'touch-buch-urkunden',
    'touch-buch-play',
    'touch-nav-spielen',
    'touch-nav-buch',
    'touch-ton',
    'touch-sprechblase',
  ];

  group('Aufbau gemäß 04_stickerbuch', () {
    for (final groesse in zielgroessen) {
      testWidgets(
        'bei ${groesse.width.toInt()}×${groesse.height.toInt()} dp: Kopfleiste, '
        'vier Reiter, Buch-Seite, Sprechblase, Navigation; kein Überlauf; '
        'Touch-Ziele ≥ 72 dp',
        (tester) async {
          await pumpe(tester, groesse: groesse, stand: entwurfsStand, onTon: () {});
          expect(tester.takeException(), isNull);

          // Kopfleiste: Titel links, Stern-Pille, Lautsprecher – kein
          // Zurück-Knopf, keine Münz-Pille (Entwurf).
          expect(find.byType(Kopfleiste), findsOneWidget);
          expect(find.text(StickerbuchTexte.titel), findsOneWidget);
          expect(find.text('24'), findsOneWidget);
          expect(find.text('38'), findsNothing);
          expect(find.byKey(const ValueKey<String>('touch-zurueck')), findsNothing);

          // Reiter-Leiste mit den vier Reitern (Puzzle aktiv).
          expect(find.byType(BuchReiterLeiste), findsOneWidget);
          for (final reiter in BuchReiter.values) {
            expect(find.text(BuchReiterLeiste.textVon(reiter)), findsOneWidget);
            expect(
              find.descendant(
                of: find.byType(BuchReiterLeiste),
                matching: bild(BuchReiterLeiste.bildVon(reiter)),
              ),
              findsOneWidget,
            );
          }
          expect(
            find.bySemanticsLabel(RegExp('Puzzle')),
            findsWidgets,
          );

          // Buch-Seite: Titel, Zähler „2 / 5“, Slots.
          expect(find.text('Puzzle-Sticker'), findsOneWidget);
          expect(find.text('2 / 5'), findsOneWidget);
          expect(find.byKey(StickerbuchScreen.seiteKey), findsOneWidget);

          // Slots: zwei vollständig (Stern, Herz farbig), Blume aktuell
          // (grau, Play-Knopf), Krone und Ballon verborgen.
          expect(slotBild(BilderbuchAssets.stickerStern), findsOneWidget);
          expect(slotBild(BilderbuchAssets.stickerHerz), findsOneWidget);
          expect(slotBild(BilderbuchAssets.stickerBlume), findsOneWidget);
          expect(slotBild(BilderbuchAssets.stickerKrone), findsNothing);
          expect(slotBild(BilderbuchAssets.stickerBallon), findsNothing);
          expect(find.bySemanticsLabel('Sticker 1 komplett'), findsOneWidget);
          expect(find.bySemanticsLabel('Sticker 2 komplett'), findsOneWidget);
          expect(find.bySemanticsLabel('Aktueller Sticker 3, Teil 1 von 3'), findsOneWidget);
          expect(find.bySemanticsLabel('Noch verborgener Sticker 4'), findsOneWidget);
          expect(find.bySemanticsLabel('Noch verborgener Sticker 5'), findsOneWidget);
          expect(find.bySemanticsLabel('Weiter puzzeln'), findsOneWidget);
          // Wizzy in der sechsten Zelle der Seite und in der Sprechblase.
          expect(slotBild(BilderbuchAssets.wizzy), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(WizzySprechblase),
              matching: bild(BilderbuchAssets.wizzy),
            ),
            findsOneWidget,
          );

          // Sprechblase und untere Navigation („Stickerbuch“ aktiv).
          expect(find.byType(WizzySprechblase), findsOneWidget);
          expect(find.text('Noch 2 Puzzles bis zur Blume!'), findsOneWidget);
          final nav = find.byType(UntereNavigation);
          expect(nav, findsOneWidget);
          final navWidget = tester.widget<UntereNavigation>(nav);
          expect(navWidget.aktiv, BilderbuchReiter.buch);

          for (final id in touchIds) {
            final size = tester.getSize(find.byKey(ValueKey<String>(id)));
            expect(size.width, greaterThanOrEqualTo(BilderbuchMasse.touchMin),
                reason: '$id ist zu schmal: $size');
            expect(size.height, greaterThanOrEqualTo(BilderbuchMasse.touchMin),
                reason: '$id ist zu klein: $size');
          }

          // Schrift: Titel der Seite in Fredoka, Blase in Nunito.
          expect(tester.widget<Text>(find.text('Puzzle-Sticker')).style!.fontFamily,
              'Fredoka');
          expect(
            tester.widget<Text>(find.text('Noch 2 Puzzles bis zur Blume!')).style!.fontFamily,
            'Nunito',
          );
        },
      );
    }

    testWidgets('Ohne Scope: leeres Buch, Sticker 1 aktuell mit Play-Knopf',
        (tester) async {
      await pumpe(tester, groesse: const Size(800, 1280), onTon: () {});
      expect(find.text('0 / 5'), findsOneWidget);
      expect(find.text('0'), findsOneWidget, reason: 'Stern-Pille = XP');
      expect(find.bySemanticsLabel('Aktueller Sticker 1, Teil 0 von 3'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Noch verborgener Sticker')), findsNWidgets(4));
      expect(find.bySemanticsLabel(RegExp('komplett')), findsNothing);
      expect(find.text('Noch 3 Puzzles bis zum Stern!'), findsOneWidget);
    });
  });

  group('Zähler und Slots folgen dem Fortschritt aus dem Scope', () {
    testWidgets('Fortschritt im Controller erscheint sofort', (tester) async {
      final controller = ProgressController();
      addTearDown(controller.dispose);
      await pumpe(tester, groesse: const Size(800, 1280), controller: controller);
      expect(find.text('0 / 5'), findsOneWidget);

      controller.onPuzzleSolved();
      controller.onPuzzleSolved();
      await tester.pump();
      expect(find.text('0 / 5'), findsOneWidget);
      expect(find.bySemanticsLabel('Aktueller Sticker 1, Teil 2 von 3'), findsOneWidget);
      expect(find.text('Noch 1 Puzzle bis zum Stern!'), findsOneWidget);

      controller.onPuzzleSolved();
      await tester.pump();
      expect(find.text('1 / 5'), findsOneWidget);
      expect(find.bySemanticsLabel('Sticker 1 komplett'), findsOneWidget);
      expect(slotBild(BilderbuchAssets.stickerStern), findsOneWidget);
      expect(find.bySemanticsLabel('Aktueller Sticker 2, Teil 0 von 3'), findsOneWidget);
      expect(find.text('Noch 3 Puzzles bis zum Herzen!'), findsOneWidget);
    });

    testWidgets('Buch voll: 5 / 5, alle Sticker komplett, jubelnde Wizzy, kein Play',
        (tester) async {
      await pumpe(
        tester,
        groesse: const Size(800, 1280),
        stand: const ProgressState(solvedPuzzles: ProgressState.totalPuzzles, xp: 30),
        onPlay: () => fail('Bei vollem Buch gibt es keinen Play-Knopf'),
      );
      expect(find.text('5 / 5'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'Sticker \d komplett')), findsNWidgets(5));
      expect(find.bySemanticsLabel('Weiter puzzeln'), findsNothing);
      expect(find.byKey(const ValueKey<String>('touch-buch-play')), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Noch verborgener')), findsNothing);
      expect(find.text(StickerbuchTexte.wizzyBuchVoll), findsOneWidget);
      expect(bild(BilderbuchAssets.wizzyJubel), findsOneWidget);
      for (final asset in puzzleBuchSticker) {
        expect(slotBild(asset), findsOneWidget);
      }
    });
  });

  group('Reiterwechsel ohne Ladezeit', () {
    testWidgets('Schätze, Markt, Urkunden zeigen ihre Sticker und Zähler',
        (tester) async {
      await pumpe(tester, groesse: const Size(800, 1280), stand: entwurfsStand, onTon: () {});

      await tester.tap(find.byKey(const ValueKey<String>('touch-buch-schaetze')));
      await tester.pump();
      expect(find.text('Schatz-Sticker'), findsOneWidget);
      expect(find.text('2 / 4'), findsOneWidget);
      expect(find.byType(SchatzStickerBild), findsNWidgets(2));
      expect(find.bySemanticsLabel('Schatz-Sticker 1: Funkel-Juwel'), findsOneWidget);
      expect(find.bySemanticsLabel('Noch verborgener Schatz-Sticker 3'), findsOneWidget);
      expect(find.text('In der Schatzsuche warten noch 2 Schatz-Sticker auf dich!'),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('touch-buch-play')), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('touch-buch-markt')));
      await tester.pump();
      expect(find.text('Markt-Sticker'), findsOneWidget);
      expect(find.text('1 / 4'), findsOneWidget);
      expect(find.byType(MarktStickerBild), findsOneWidget);
      expect(find.text('Im Mathe-Markt warten noch 3 Markt-Sticker auf dich!'),
          findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('touch-buch-urkunden')));
      await tester.pump();
      expect(
        find.descendant(
          of: find.byKey(StickerbuchScreen.seiteKey),
          matching: find.text('Urkunden'),
        ),
        findsOneWidget,
        reason: 'Titel der Buch-Seite im Urkunden-Reiter',
      );
      expect(find.text('0 / 4'), findsOneWidget);
      expect(find.byType(DuellUrkundeBild), findsNothing);
      expect(
        find.bySemanticsLabel('Noch verborgener Urkunden-Sticker 1'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('Noch verborgener')), findsNWidgets(4));
      expect(find.text('Im Duell gegen Funki warten noch 4 Urkunden auf dich!'),
          findsOneWidget);

      // Zurück zum Puzzle-Reiter: derselbe Stand, kein Neuaufbau.
      await tester.tap(find.byKey(const ValueKey<String>('touch-buch-puzzle')));
      await tester.pump();
      expect(find.text('Puzzle-Sticker'), findsOneWidget);
      expect(find.text('2 / 5'), findsOneWidget);
      expect(find.bySemanticsLabel('Weiter puzzeln'), findsOneWidget);
    });

    testWidgets('Volle Reihen der Mathe-Spiele: alle Motive sichtbar, Jubel',
        (tester) async {
      await pumpe(
        tester,
        groesse: const Size(800, 1280),
        stand: const ProgressState(
          schatzSticker: ProgressState.schatzStickerCount,
          marktSticker: ProgressState.marktStickerCount,
          duellUrkunden: ProgressState.duellUrkundenCount,
        ),
      );
      final faelle = <(BuchReiter, String, Finder)>[
        (BuchReiter.schaetze, 'Alle Schatz-Sticker sind da!', find.byType(SchatzStickerBild)),
        (BuchReiter.markt, 'Alle Markt-Sticker sind da!', find.byType(MarktStickerBild)),
        (BuchReiter.urkunden, 'Alle Urkunden sind da!', find.byType(DuellUrkundeBild)),
      ];
      for (final (reiter, text, motive) in faelle) {
        await tester.tap(find.byKey(ValueKey<String>('touch-${BuchReiterLeiste.idVon(reiter)}')));
        await tester.pump();
        expect(find.text(text), findsOneWidget);
        expect(find.text('4 / 4'), findsOneWidget);
        expect(motive, findsNWidgets(4));
        expect(find.bySemanticsLabel(RegExp('Noch verborgene')), findsNothing);
        expect(bild(BilderbuchAssets.wizzyJubel), findsOneWidget);
      }
    });
  });

  group('Rückrufe', () {
    testWidgets('Play-Knopf des aktuellen Slots meldet onPlay', (tester) async {
      var plays = 0;
      await pumpe(tester, groesse: const Size(800, 1280), onPlay: () => plays++);
      expect(plays, 0);
      await tester.tap(find.byKey(const ValueKey<String>('touch-buch-play')));
      await tester.pump();
      expect(plays, 1);
    });

    testWidgets('Lautsprecher, Sprechblase und Reiter der Navigation melden sich',
        (tester) async {
      var ton = 0, sprechen = 0;
      final reiter = <BilderbuchReiter>[];
      await pumpe(
        tester,
        groesse: const Size(800, 1280),
        onTon: () => ton++,
        onSprechen: () => sprechen++,
        onReiter: reiter.add,
      );
      await tester.tap(find.byKey(const ValueKey<String>('touch-ton')));
      await tester.tap(find.byKey(const ValueKey<String>('touch-sprechblase')));
      await tester.tap(find.byKey(const ValueKey<String>('touch-nav-spielen')));
      expect(ton, 1);
      expect(sprechen, 1);
      expect(reiter, <BilderbuchReiter>[BilderbuchReiter.spielen]);
    });

    testWidgets(
        'Halten auf der Buch-Seite bleibt wirkungslos: 10 s gedrückt halten '
        'füllt nichts, der Fortschritt aus dem Scope bleibt unverändert '
        '(kein versteckter Entwickler-Zugang, auch nicht in Debug-Builds)',
        (tester) async {
      final controller = ProgressController(initialState: entwurfsStand);
      addTearDown(controller.dispose);
      await pumpe(
        tester,
        groesse: const Size(800, 1280),
        controller: controller,
      );
      expect(find.text('2 / 5'), findsOneWidget);
      final vorher = controller.state;

      final halt = await tester.startGesture(
        tester.getCenter(find.byKey(StickerbuchScreen.seiteKey)),
      );
      await tester.pump(const Duration(seconds: 10));
      // Noch während der Finger liegt: kein Fortschritt.
      expect(controller.state, vorher,
          reason: 'Halten darf den Fortschritt nicht verändern');
      expect(find.text('2 / 5'), findsOneWidget);
      await halt.up();
      await tester.pump(const Duration(seconds: 1));

      expect(controller.state, vorher,
          reason: 'Auch nach dem Loslassen bleibt alles wie es war');
      expect(find.text('2 / 5'), findsOneWidget);
      expect(find.bySemanticsLabel('Aktueller Sticker 3, Teil 1 von 3'), findsOneWidget);
      expect(find.text('Noch 2 Puzzles bis zur Blume!'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Noch verborgener Sticker')), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Halten auf der Buch-Seite eines leeren Buchs bleibt wirkungslos',
        (tester) async {
      final controller = ProgressController();
      addTearDown(controller.dispose);
      await pumpe(
        tester,
        groesse: const Size(600, 960),
        controller: controller,
      );
      final halt = await tester.startGesture(
        tester.getCenter(find.byKey(StickerbuchScreen.seiteKey)),
      );
      await tester.pump(const Duration(seconds: 10));
      await halt.up();
      await tester.pump(const Duration(seconds: 1));

      expect(controller.state, const ProgressState());
      expect(controller.state.bookComplete, isFalse);
      expect(find.text('0 / 5'), findsOneWidget);
      expect(find.bySemanticsLabel('Aktueller Sticker 1, Teil 0 von 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Texte der Sprechblase', () {
    test('Puzzle: Singular und Plural, Zielform je Sticker', () {
      expect(StickerbuchTexte.wizzyPuzzle(teile: 0, stickerId: 1), 'Noch 3 Puzzles bis zum Stern!');
      expect(StickerbuchTexte.wizzyPuzzle(teile: 1, stickerId: 3), 'Noch 2 Puzzles bis zur Blume!');
      expect(StickerbuchTexte.wizzyPuzzle(teile: 2, stickerId: 2), 'Noch 1 Puzzle bis zum Herzen!');
      expect(StickerbuchTexte.wizzyPuzzle(teile: 2, stickerId: 4), 'Noch 1 Puzzle bis zur Krone!');
      expect(StickerbuchTexte.wizzyPuzzle(teile: 2, stickerId: 5), 'Noch 1 Puzzle bis zum Ballon!');
    });

    test('Mathe-Spiele: Rest, Einzahl, voll', () {
      expect(
        StickerbuchTexte.wizzySammel(BuchReiter.schaetze, wert: 2, von: 4),
        'In der Schatzsuche warten noch 2 Schatz-Sticker auf dich!',
      );
      expect(
        StickerbuchTexte.wizzySammel(BuchReiter.markt, wert: 3, von: 4),
        'Im Mathe-Markt wartet noch 1 Markt-Sticker auf dich!',
      );
      expect(
        StickerbuchTexte.wizzySammel(BuchReiter.urkunden, wert: 4, von: 4),
        'Alle Urkunden sind da!',
      );
    });
  });

  group('Konventionen', () {
    test('Tokens des Stickerbuchs folgen 04_stickerbuch', () {
      expect(BilderbuchFarben.buchSeiteVon, const Color(0xFFFFF3DD));
      expect(BilderbuchFarben.buchSeiteBis, const Color(0xFFFFE6BF));
      expect(BilderbuchFarben.buchSeiteRand, const Color(0xFFE9C58E));
      expect(BilderbuchFarben.slotVoll, const Color(0xFFFFFDF8));
      expect(BilderbuchFarben.slotBalkenLeer, const Color(0xFFE3DDFB));
      expect(BilderbuchFarben.slotZuRand, const Color(0xFFC9BEF5));
      expect(BilderbuchFarben.schloss, const Color(0xFFB9ADEB));
      expect(BilderbuchRadien.buchSeite, 44);
      expect(BilderbuchRadien.buchSlot, 32);
      expect(BilderbuchMasse.buchSlotHoehe, 210);
      expect(BilderbuchMasse.buchSlotSticker, 170);
      expect(BilderbuchMasse.buchReiterHoehe, 64);
      expect(BilderbuchSchrift.buchTitel.fontFamily, 'Fredoka');
      expect(BilderbuchSchrift.buchTitel.fontSize, 32);
      expect(BilderbuchSchrift.buchReiter.fontSize, 26);
      for (final pfad in <String>[
        BilderbuchAssets.ligaHolz,
        BilderbuchAssets.ligaBronze,
        BilderbuchAssets.ligaSilber,
        BilderbuchAssets.ligaGold,
      ]) {
        expect(File(pfad).existsSync(), isTrue, reason: pfad);
      }
    });

    test('keine Hex-/Radius-/TextStyle-Literale in den Bilderbuch-Dateien des Stickerbuchs',
        () {
      for (final datei in const <String>[
        'lib/ui/screens/sticker_book/stickerbuch_screen.dart',
        'lib/ui/widgets/buch_reiter.dart',
      ]) {
        final quelltext = File(datei).readAsStringSync();
        expect(RegExp(r'Color\(0x').hasMatch(quelltext), isFalse,
            reason: '$datei: Hex-Farbe außerhalb app_theme.dart');
        expect(RegExp(r'Radius\.circular\(\s*\d').hasMatch(quelltext), isFalse,
            reason: '$datei: Radius-Literal außerhalb app_theme.dart');
        expect(RegExp(r'\bTextStyle\(').hasMatch(quelltext), isFalse,
            reason: '$datei: TextStyle-Literal außerhalb app_theme.dart');
      }
    });
  });

  /// Farbe des Bildschirms an [punkt] (logische Koordinaten) – das, was ein
  /// Nutzer dort sieht (Muster `captureImage` aus flutter_test: Ebene der
  /// RenderView, Bild über `runAsync`).
  Future<Color> farbeAmPunkt(WidgetTester tester, Offset punkt) async {
    final wurzel = tester.binding.renderViews.first;
    final ebene = wurzel.debugLayer! as OffsetLayer;
    final farbe = await tester.runAsync(() async {
      final image = await ebene.toImage(wurzel.paintBounds);
      try {
        final bytes = await image.toByteData();
        final massstab =
            image.width /
            (tester.view.physicalSize.width / tester.view.devicePixelRatio);
        final x = (punkt.dx * massstab).floor();
        final y = (punkt.dy * massstab).floor();
        final i = (y * image.width + x) * 4;
        return Color.fromARGB(
          bytes!.getUint8(i + 3),
          bytes.getUint8(i),
          bytes.getUint8(i + 1),
          bytes.getUint8(i + 2),
        );
      } finally {
        image.dispose();
      }
    });
    return farbe!;
  }

  /// Undurchsichtige Farbe in der Nähe von [ziel] (größte Kanal-Abweichung
  /// höchstens [toleranz]).
  bool istFarbe(Color c, Color ziel, {int toleranz = 14}) {
    final argb = c.toARGB32();
    final zielArgb = ziel.toARGB32();
    if ((argb >> 24) & 0xFF != 255) return false;
    for (final shift in const <int>[16, 8, 0]) {
      if ((((argb >> shift) & 0xFF) - ((zielArgb >> shift) & 0xFF)).abs() >
          toleranz) {
        return false;
      }
    }
    return true;
  }

  group('Gelb-Ring des aktuellen Slots (04_stickerbuch)', () {
    test('Schatten-Reihenfolge: weicher Schatten hinten, Gelb-Dunkel-Unterrand, '
        'Gelb-Ring zuoberst (Flutter malt den ersten Schatten hinten, CSS '
        'umgekehrt – sonst liegt Gelb-Dunkel über dem ganzen Ring)', () {
      for (final skala in const <double>[0.75, 1.0]) {
        final schatten = BilderbuchSchatten.buchSlotAktuell(skala);
        expect(schatten, hasLength(3), reason: 'Skala $skala');
        expect(schatten.first.color, BilderbuchFarben.slotAktuellSchatten);
        expect(schatten.first.spreadRadius, 0);
        expect(schatten[1].color, BilderbuchFarben.gelbDunkel);
        expect(schatten[1].offset, Offset(0, 6 * skala));
        expect(schatten[1].spreadRadius, 6 * skala);
        expect(schatten.last.color, BilderbuchFarben.gelb);
        expect(schatten.last.offset, Offset.zero);
        expect(schatten.last.spreadRadius, 6 * skala);
      }
    });

    for (final groesse in const <Size>[Size(800, 1280), Size(600, 960)]) {
      testWidgets(
        'bei ${groesse.width.toInt()}×${groesse.height.toInt()} dp: Ring '
        'links, rechts, oben und unten in Gelb, Gelb-Dunkel nur als Unterrand',
        (tester) async {
          await pumpe(tester, groesse: groesse, stand: entwurfsStand, onTon: () {});
          // Grafiken dekodieren (Image.asset dekodiert asynchron – in Tests
          // nur über runAsync + precacheImage), wie in der Abnahme.
          await tester.pump();
          for (final element in find.byType(Image).evaluate().toList()) {
            final provider = (element.widget as Image).image;
            await tester.runAsync(
              () => precacheImage(provider, element, onError: (_, _) {}),
            );
          }
          await tester.pump(const Duration(milliseconds: 100));

          final r = tester.getRect(
            find.bySemanticsLabel('Aktueller Sticker 3, Teil 1 von 3'),
          );
          final skala = BilderbuchSkala.fuer(groesse);
          expect(r.height, closeTo(BilderbuchMasse.buchSlotHoehe * skala, 1));

          Future<void> erwarteFarbe(Offset punkt, Color ziel, String was) async {
            final c = await farbeAmPunkt(tester, punkt);
            expect(
              istFarbe(c, ziel),
              isTrue,
              reason: '$was bei $punkt zeigt $c, erwartet $ziel (Entwurf 04).',
            );
          }

          // Ring (6 dp) um den Slot: Gelb auf allen vier Seiten …
          await erwarteFarbe(
            Offset(r.left - 3 * skala, r.center.dy),
            BilderbuchFarben.gelb,
            'Gelb-Ring (links)',
          );
          await erwarteFarbe(
            Offset(r.right + 3 * skala, r.center.dy),
            BilderbuchFarben.gelb,
            'Gelb-Ring (rechts)',
          );
          await erwarteFarbe(
            Offset(r.center.dx, r.top - 3 * skala),
            BilderbuchFarben.gelb,
            'Gelb-Ring (oben)',
          );
          await erwarteFarbe(
            Offset(r.center.dx, r.bottom + 3 * skala),
            BilderbuchFarben.gelb,
            'Gelb-Ring (unten)',
          );
          // … und Gelb-Dunkel nur als 6 dp Unterrand unter dem Ring.
          await erwarteFarbe(
            Offset(r.center.dx, r.bottom + 9 * skala),
            BilderbuchFarben.gelbDunkel,
            'Gelb-Dunkel-Unterrand',
          );
        },
      );
    }
  });
}
