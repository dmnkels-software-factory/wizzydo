import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/book_complete/buch_voll_feier.dart';
import 'package:lernolino/ui/sticker/puzzle_buch_sticker.dart';
import 'package:lernolino/ui/widgets/bonbon_knopf.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:material_ui/material_ui.dart';

/// Abschluss-Feier bei vollem Stickerbuch (AP4, Entwurf 10_buch_voll):
/// Aufbau (Titel, Zeile, Bühne mit Krone und Wizzy, fünf Sticker, zwei
/// Knöpfe), Maße des Entwurfs, Rückrufe, Touch-Ziele ≥ 72 dp bei
/// 800 × 1280, 600 × 960 und dem schmalen Test-Format der Abnahme, das
/// einmalige Konfetti-Einfallen ohne Loop und die Tokens der Konvention.
void main() {
  const zielgroessen = <Size>[Size(800, 1280), Size(600, 960), Size(520, 915)];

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

  Finder bild(String asset) =>
      find.byWidgetPredicate((w) => w is Image && assetVon(w) == asset);

  Finder knopf(String id) => find.byKey(touchKey(id));

  Future<void> pumpe(
    WidgetTester tester, {
    required Size groesse,
    bool animate = false,
    bool disableAnimations = false,
    VoidCallback? onViewBook,
    VoidCallback? onRestart,
  }) async {
    tester.view.physicalSize = groesse;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.bilderbuch,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: CelebrationScreen(
            onViewBook: onViewBook ?? () {},
            onRestart: onRestart ?? () {},
            animate: animate,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  KonfettiMalerei konfetti(WidgetTester tester) =>
      tester
              .widget<CustomPaint>(
                find.byWidgetPredicate(
                  (w) => w is CustomPaint && w.painter is KonfettiMalerei,
                ),
              )
              .painter!
          as KonfettiMalerei;

  group('Aufbau gemäß 10_buch_voll', () {
    for (final groesse in zielgroessen) {
      testWidgets(
        'bei ${groesse.width.toInt()}×${groesse.height.toInt()} dp: Titel, '
        'Zeile, Bühne mit Krone und Wizzy, fünf Sticker, zwei Knöpfe; kein '
        'Überlauf; Touch-Ziele ≥ 72 dp',
        (tester) async {
          await pumpe(tester, groesse: groesse);
          expect(tester.takeException(), isNull);

          // Titel und Zeile in Weiß bzw. Lila-Hell.
          expect(find.text(BuchVollTexte.titel), findsOneWidget);
          expect(
            find.text('Du hast alle 5 Sticker gesammelt.'),
            findsOneWidget,
          );
          final titel = tester.widget<Text>(find.text(BuchVollTexte.titel));
          expect(titel.style?.color, BilderbuchFarben.karte);
          expect(
            tester
                .widget<Text>(find.text('Du hast alle 5 Sticker gesammelt.'))
                .style
                ?.color,
            BilderbuchFarben.feierText,
          );
          // Ohne Scaffold (Goldens) dürfte Text sonst den Fehler-Stil der
          // App-Wurzel erben (gelbe Unterstreichung) – die Feier bringt ihr
          // eigenes Material mit.
          for (final text in const <String>[
            'Buch voll!',
            'Du hast alle 5 Sticker gesammelt.',
          ]) {
            final standard = DefaultTextStyle.of(
              tester.element(find.text(text)),
            ).style;
            expect(
              standard.decoration,
              isNot(TextDecoration.underline),
              reason: text,
            );
          }

          // Bühne: die Krone groß (die Reihe zeigt sie ein zweites Mal klein),
          // der jubelnde Wizzy rechts darunter – nicht die normale Wizzy.
          final s = BilderbuchSkala.fuer(groesse);
          expect(bild(BilderbuchAssets.stickerKrone), findsNWidgets(2));
          expect(bild(BilderbuchAssets.wizzyJubel), findsOneWidget);
          expect(bild(BilderbuchAssets.wizzy), findsNothing);
          final krone = tester.getRect(
            bild(BilderbuchAssets.stickerKrone).first,
          );
          final wizzy = tester.getRect(bild(BilderbuchAssets.wizzyJubel));
          expect(krone.width, closeTo(360 * s, 0.01));
          expect(krone.height, closeTo(360 * s, 0.01));
          expect(wizzy.width, closeTo(200 * s, 0.01));
          expect(wizzy.height, closeTo(200 * s, 0.01));
          expect(
            wizzy.left,
            lessThan(krone.right),
            reason: 'Wizzy überlappt die Krone',
          );
          expect(wizzy.top, greaterThan(krone.top));

          // Reihe: genau die fünf Puzzle-Buch-Sticker (die Krone der Bühne
          // kommt als Sticker ein zweites Mal vor) – je 118 × s groß.
          for (final asset in puzzleBuchSticker) {
            expect(
              bild(asset),
              asset == BilderbuchAssets.stickerKrone
                  ? findsNWidgets(2)
                  : findsOneWidget,
              reason: asset,
            );
            final kachelBild = tester.getRect(bild(asset).last).size;
            expect(
              kachelBild.width,
              closeTo(BilderbuchMasse.feierStickerBreite * s, 0.01),
              reason: asset,
            );
            expect(
              kachelBild.height,
              closeTo(BilderbuchMasse.feierStickerBreite * s, 0.01),
              reason: asset,
            );
          }
          expect(find.byKey(CelebrationScreen.reiheKey), findsOneWidget);
          expect(
            find.bySemanticsLabel('Alle 5 Sticker gesammelt'),
            findsOneWidget,
          );
          for (var i = 1; i <= 5; i++) {
            expect(
              find.bySemanticsLabel(
                'Sticker $i: ${puzzleBuchStickerNamen[i - 1]}',
              ),
              findsOneWidget,
            );
          }

          // Knöpfe: Gelb mit Buch-Symbol, Weiß mit Pfeil-Kreis; Keys
          // `touch-…`, Touch-Ziel ≥ 72 dp, innerhalb des Bildschirms.
          final buch = tester.widget<BonbonKnopf>(
            find.byType(BonbonKnopf).at(0),
          );
          expect(buch.farbe, BonbonFarbe.gelb);
          expect(buch.label, 'Stickerbuch ansehen');
          expect(buch.icon, Icons.auto_stories);
          final nochmal = tester.widget<BonbonKnopf>(
            find.byType(BonbonKnopf).at(1),
          );
          expect(nochmal.farbe, BonbonFarbe.weiss);
          expect(nochmal.label, 'Nochmal von vorn');
          expect(nochmal.icon, Icons.refresh);
          for (final id in const <String>[feierKnopfBuch, feierKnopfNochmal]) {
            expect(knopf(id), findsOneWidget);
            final rect = tester.getRect(knopf(id));
            expect(
              rect.height,
              greaterThanOrEqualTo(BilderbuchMasse.touchMin),
              reason: id,
            );
            expect(
              rect.width,
              greaterThanOrEqualTo(BilderbuchMasse.touchMin),
              reason: id,
            );
            expect(rect.bottom, lessThanOrEqualTo(groesse.height), reason: id);
            expect(rect.left, greaterThanOrEqualTo(0), reason: id);
            expect(rect.right, lessThanOrEqualTo(groesse.width), reason: id);
          }
          // Die Knöpfe füllen die Breite zwischen den 90-dp-Rändern.
          expect(
            tester.getRect(knopf(feierKnopfBuch)).left,
            closeTo(BilderbuchMasse.feierKnopfSeiten * s, 0.01),
          );
          expect(
            tester.getRect(knopf(feierKnopfNochmal)).bottom,
            closeTo(groesse.height - BilderbuchMasse.feierKnopfUnten * s, 0.01),
          );

          // Konfetti: ein Maler, im Ruhestand (animate = false).
          expect(konfetti(tester).fortschritt, 1);

          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('Maße des Entwurfs bei 800 × 1280: Knöpfe 96 hoch, Kachel 134, '
        'Titel Fredoka 700/64, Zeile Nunito 800/28', (tester) async {
      await pumpe(tester, groesse: const Size(800, 1280));

      expect(
        tester.getRect(knopf(feierKnopfBuch)).height,
        BilderbuchMasse.knopfHoehe,
      );
      final kachel = tester.getRect(
        find
            .ancestor(
              of: find.descendant(
                of: find.byKey(CelebrationScreen.reiheKey),
                matching: bild(BilderbuchAssets.stickerStern),
              ),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        kachel.size,
        const Size(134, 134),
        reason: '118 Bild + 2 × 8 Innenabstand',
      );
      final reihe = tester.getRect(find.byKey(CelebrationScreen.reiheKey));
      expect(reihe.center.dx, closeTo(400, 0.5), reason: 'Reihe mittig');
      expect(reihe.width, closeTo(5 * 134 + 4 * 16, 0.5));

      final titel = tester.widget<Text>(find.text(BuchVollTexte.titel)).style!;
      expect(titel.fontFamily, BilderbuchSchrift.fredoka);
      expect(titel.fontWeight, FontWeight.w700);
      expect(titel.fontSize, 64);
      expect(titel.shadows?.single.offset, const Offset(0, 5));
      final zeile = tester
          .widget<Text>(find.text('Du hast alle 5 Sticker gesammelt.'))
          .style!;
      expect(zeile.fontFamily, BilderbuchSchrift.nunito);
      expect(zeile.fontWeight, FontWeight.w800);
      expect(zeile.fontSize, 28);

      // Titel beginnt 90 dp unter dem oberen Rand (Abstand oben).
      expect(
        tester.getRect(find.text(BuchVollTexte.titel)).top,
        closeTo(BilderbuchMasse.feierOben, 0.5),
      );
    });
  });

  group('Texte', () {
    test('Zeile nennt die Zahl der Sticker des Puzzle-Buchs', () {
      expect(ProgressState.stickerCount, 5);
      expect(
        BuchVollTexte.zeile(ProgressState.stickerCount),
        'Du hast alle 5 Sticker gesammelt.',
      );
      expect(BuchVollTexte.reiheSemantics(5), 'Alle 5 Sticker gesammelt');
      expect(BuchVollTexte.titel, 'Buch voll!');
    });
  });

  group('Rückrufe', () {
    testWidgets('„Stickerbuch ansehen“ meldet sich', (tester) async {
      var gesehen = 0;
      await pumpe(
        tester,
        groesse: const Size(800, 1280),
        onViewBook: () => gesehen++,
      );
      await tester.tap(find.text('Stickerbuch ansehen'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(gesehen, 1);
    });

    testWidgets('„Nochmal von vorn“ meldet sich', (tester) async {
      var neu = 0;
      await pumpe(
        tester,
        groesse: const Size(800, 1280),
        onRestart: () => neu++,
      );
      await tester.tap(knopf(feierKnopfNochmal));
      await tester.pump(const Duration(milliseconds: 100));
      expect(neu, 1);
    });
  });

  group('Konfetti', () {
    test(
      'zwölf Stückel des Entwurfs in Token-Farben, innerhalb des Rahmens',
      () {
        expect(feierKonfetti.length, 12);
        const tokenFarben = <Color>[
          BilderbuchFarben.gelb,
          BilderbuchFarben.pink,
          BilderbuchFarben.mint,
          BilderbuchFarben.lila,
          BilderbuchFarben.himmel,
          BilderbuchFarben.koralle,
        ];
        for (final stueck in feierKonfetti) {
          expect(tokenFarben, contains(stueck.farbe));
          expect(stueck.x, inInclusiveRange(0, 800 - stueck.breite));
          expect(stueck.y, inInclusiveRange(0, 1280 - stueck.hoehe));
        }
        expect(feierKonfetti.first.drehung, 20);
        expect(feierKonfetti.last.farbe, BilderbuchFarben.himmel);
      },
    );

    testWidgets('ohne animate ruht das Konfetti sofort (Entwurfs-Positionen)', (
      tester,
    ) async {
      await pumpe(tester, groesse: const Size(800, 1280), animate: false);
      expect(konfetti(tester).fortschritt, 1);
      await tester.pump(const Duration(seconds: 2));
      expect(konfetti(tester).fortschritt, 1);
    });

    testWidgets('mit animate fällt es einmal ein und ruht dann – kein Loop', (
      tester,
    ) async {
      await pumpe(tester, groesse: const Size(800, 1280), animate: true);
      expect(
        konfetti(tester).fortschritt,
        0,
        reason: 'Start über den Entwurfs-Positionen',
      );
      await tester.pump(BilderbuchMasse.feierKonfettiDauer ~/ 2);
      final mitte = konfetti(tester).fortschritt;
      expect(mitte, inExclusiveRange(0, 1));
      await tester.pump(BilderbuchMasse.feierKonfettiDauer);
      expect(konfetti(tester).fortschritt, 1, reason: 'Ruhestand = Entwurf');
      // Kein Loop: nach weiterer Zeit unverändert, pumpAndSettle kommt zur Ruhe.
      await tester.pump(const Duration(seconds: 3));
      expect(konfetti(tester).fortschritt, 1);
      await tester.pumpAndSettle();
      expect(konfetti(tester).fortschritt, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'MediaQuery.disableAnimations lässt das Konfetti trotz animate ruhen',
      (tester) async {
        await pumpe(
          tester,
          groesse: const Size(800, 1280),
          animate: true,
          disableAnimations: true,
        );
        expect(konfetti(tester).fortschritt, 1);
        await tester.pump(const Duration(seconds: 2));
        expect(konfetti(tester).fortschritt, 1);
      },
    );
  });

  group('Tokens der Konvention (app_theme.dart)', () {
    test('Feier: radialer Lila-Verlauf, Textfarben, Kachel, Lichtschein', () {
      expect(BilderbuchFarben.feier.colors, const <Color>[
        Color(0xFF8F74FF),
        Color(0xFF5B3FE0),
        Color(0xFF2E1F8C),
      ]);
      expect(BilderbuchFarben.feier.stops, const <double>[0, 0.45, 1]);
      expect(BilderbuchFarben.feier.center, const Alignment(0, -0.24));
      expect(BilderbuchFarben.feier.radius, 1.11);
      expect(BilderbuchFarben.feierText, const Color(0xFFE3DBFF));
      expect(BilderbuchFarben.feierKachel, const Color(0x29FFFFFF));
      expect(BilderbuchFarben.feierTitelSchatten, const Color(0x2E000000));
      expect(BilderbuchFarben.feierScheinVon, const Color(0x8CFFEC96));
      expect(BilderbuchFarben.feierScheinBis, const Color(0x00FFEC96));
      expect(BilderbuchRadien.feierKachel, 30);
      expect(BilderbuchMasse.feierKroneBreite, 360);
      expect(BilderbuchMasse.feierWizzyBreite, 200);
      expect(BilderbuchMasse.feierStickerBreite, 118);
      expect(BilderbuchMasse.feierKnopfSeiten, 90);
    });

    test('Konvention „Farben, Radien, Schriften nur über app_theme.dart“: '
        'Feier-Datei ohne Literale', () {
      final quelltext = File(
        'lib/ui/screens/book_complete/buch_voll_feier.dart',
      ).readAsStringSync();
      expect(
        RegExp(r'Color\(0x').hasMatch(quelltext),
        isFalse,
        reason: 'Hex-Farbe außerhalb app_theme.dart',
      );
      expect(
        RegExp(r'Radius\.circular\(\s*\d').hasMatch(quelltext),
        isFalse,
        reason: 'Radius-Literal außerhalb app_theme.dart',
      );
      expect(
        RegExp(r'\bTextStyle\(').hasMatch(quelltext),
        isFalse,
        reason: 'TextStyle-Literal außerhalb app_theme.dart',
      );
    });
  });
}
