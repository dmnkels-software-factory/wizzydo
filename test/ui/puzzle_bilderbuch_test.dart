import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/puzzle/puzzle_fortschritts_karte.dart';
import 'package:lernolino/ui/screens/puzzle_done/puzzle_belohnung.dart';
import 'package:lernolino/ui/widgets/badge.dart';
import 'package:lernolino/ui/widgets/bonbon_knopf.dart';
import 'package:lernolino/ui/widgets/fortschritts_balken.dart';
import 'package:lernolino/ui/widgets/teile_balken.dart';
import 'package:lernolino/ui/widgets/untere_navigation.dart';

/// Puzzle-Screen 02_puzzle und Belohnung 03_puzzle_geschafft im
/// Bilderbuch-Stil (UI-Upgrade AP2): Aufbau, Texte, Touch-Ziele und
/// Layout-Stabilität auf den Zielgrößen (600×960, 800×1280) und im
/// Portrait-Format der Abnahme (520×915).
void main() {
  const Key homePuzzle = ValueKey<String>('home-puzzle');
  const Key navSpielen = ValueKey<String>('touch-nav-spielen');
  const Key navBuch = ValueKey<String>('touch-nav-buch');
  const Key ton = ValueKey<String>('touch-ton');
  const Key zurueck = ValueKey<String>('touch-zurueck');
  const Key weiter = ValueKey<String>('touch-weiter');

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

  Future<void> oeffnePuzzle(WidgetTester tester) async {
    await tester.tap(find.byKey(homePuzzle));
    await tester.pump(const Duration(milliseconds: 800));
    expect(
      find.byWidgetPredicate((w) => w is GameWidget),
      findsOneWidget,
      reason: 'Die Karte „Puzzeln“ öffnet das Puzzle.',
    );
  }

  PuzzleGame spielVon(WidgetTester tester) =>
      tester
              .widget<GameWidget>(
                find.byWidgetPredicate((w) => w is GameWidget),
              )
              .game!
          as PuzzleGame;

  void pruefeZiel(WidgetTester tester, Key key, String wann) {
    expect(
      find.byKey(key).hitTestable(),
      findsOneWidget,
      reason: '$wann: $key fehlt',
    );
    final size = tester.getSize(find.byKey(key));
    expect(size.width, greaterThanOrEqualTo(72), reason: '$wann: $key $size');
    expect(size.height, greaterThanOrEqualTo(72), reason: '$wann: $key $size');
  }

  group('PuzzleFortschrittsKarte', () {
    testWidgets('zeigt Sticker, „Sticker N · Teil T von 3“ und Balken T/3', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: PuzzleFortschrittsKarte(stickerId: 2, teile: 2)),
        ),
      );
      expect(find.text('Sticker 2 · Teil 2 von 3'), findsOneWidget);
      expect(
        tester.widget<FortschrittsBalken>(find.byType(FortschrittsBalken)).wert,
        closeTo(2 / 3, 0.001),
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is Image && assetVon(w) == BilderbuchAssets.stickerHerz,
        ),
        findsOneWidget,
        reason: 'Sticker 2 des Puzzle-Buchs ist das Herz',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('bei vollem Buch „Stickerbuch voll: 5/5“ mit vollem Balken', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PuzzleFortschrittsKarte(
              stickerId: 5,
              teile: 3,
              buchVoll: true,
            ),
          ),
        ),
      );
      expect(find.text('Stickerbuch voll: 5/5'), findsOneWidget);
      expect(
        tester.widget<FortschrittsBalken>(find.byType(FortschrittsBalken)).wert,
        1,
      );
    });
  });

  group('PuzzleBelohnungTexte.zeile', () {
    test(
      'Teil 1/2: noch N Puzzles bis zum Sticker, Teil 3: Sticker komplett',
      () {
        expect(
          PuzzleBelohnungTexte.zeile(1, von: 3, buchVoll: false),
          'Noch 2 Puzzles bis zum Sticker!',
        );
        expect(
          PuzzleBelohnungTexte.zeile(2, von: 3, buchVoll: false),
          'Noch 1 Puzzle bis zum Sticker!',
        );
        expect(
          PuzzleBelohnungTexte.zeile(3, von: 3, buchVoll: false),
          'Sticker komplett!',
        );
        expect(
          PuzzleBelohnungTexte.zeile(3, von: 3, buchVoll: true),
          'Alle Sticker gesammelt!',
        );
      },
    );
  });

  group('PuzzleBelohnung', () {
    Future<void> pump(
      WidgetTester tester, {
      int teile = 1,
      bool buchVoll = false,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PuzzleBelohnung(
              stickerId: 1,
              teile: teile,
              buchVoll: buchVoll,
              onWeiter: () {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('Entwurf 03: Titel, Sticker groß, drei Balken, Badge, Weiter', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text('Super gemacht!'), findsOneWidget);
      expect(find.text('Noch 2 Puzzles bis zum Sticker!'), findsOneWidget);
      expect(find.text('Sticker komplett!'), findsNothing);
      expect(tester.widget<TeileBalken>(find.byType(TeileBalken)).teile, 1);
      expect(tester.widget<TeileBalken>(find.byType(TeileBalken)).von, 3);
      // Issue 5: nur „+1“ mit Stern – das Badge „+10 Punkte“ ist weg (es gibt
      // keine Punkte-Anzeige).
      expect(find.text('+1'), findsOneWidget);
      expect(find.text('+10 Punkte'), findsNothing);
      expect(find.textContaining('Punkte'), findsNothing);
      expect(find.byType(BilderbuchBadge), findsOneWidget);
      expect(
        tester.widget<BilderbuchBadge>(find.byType(BilderbuchBadge)).bild,
        BilderbuchAssets.stern,
      );
      expect(find.text('Weiter'), findsOneWidget);
      pruefeZiel(tester, weiter, 'Belohnung');
      final knopf = tester.widget<BonbonKnopf>(find.byType(BonbonKnopf));
      expect(knopf.farbe, BonbonFarbe.mint, reason: 'Hauptaktion in Mint');
      // „Weiter →“: der Pfeil steht hinter dem Text (Entwurf 03, build.py
      // `Weiter {ICO_PFEIL}`), nicht davor.
      expect(knopf.iconHinten, Icons.arrow_forward);
      expect(knopf.icon, isNull);
      expect(
        tester.getCenter(find.byIcon(Icons.arrow_forward)).dx,
        greaterThan(tester.getCenter(find.text('Weiter')).dx),
        reason: 'Pfeil rechts vom Text',
      );
      expect(
        find.bySemanticsLabel(
          RegExp('Belohnung: Sticker 1, Teil 1 von 3.*', dotAll: true),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('drittes Teil: „Sticker komplett!“, alle Balken gefüllt', (
      tester,
    ) async {
      await pump(tester, teile: 3);
      expect(find.text('Sticker komplett!'), findsOneWidget);
      expect(tester.widget<TeileBalken>(find.byType(TeileBalken)).teile, 3);
      expect(
        tester
            .widget<PuzzleBelohnung>(find.byType(PuzzleBelohnung))
            .stickerKomplett,
        isTrue,
      );
    });

    testWidgets('Buch voll: „Alle Sticker gesammelt!“ statt „komplett“', (
      tester,
    ) async {
      await pump(tester, teile: 3, buchVoll: true);
      expect(find.text('Alle Sticker gesammelt!'), findsOneWidget);
      expect(find.text('Sticker komplett!'), findsNothing);
    });

    testWidgets('„Weiter“ ruft die Rückmeldung auf', (tester) async {
      var aufgerufen = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PuzzleBelohnung(
              stickerId: 1,
              teile: 1,
              onWeiter: () => aufgerufen++,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Weiter'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(aufgerufen, 1);
    });
  });

  group('Puzzle-Screen in der Shell (02_puzzle / 03_puzzle_geschafft)', () {
    for (final (name, groesse) in const <(String, Size)>[
      ('520x915', Size(520, 915)),
      ('600x960', Size(600, 960)),
      ('800x1280', Size(800, 1280)),
    ]) {
      testWidgets('Aufbau 02_puzzle bei $name dp, kein Zurück-Knopf', (
        tester,
      ) async {
        stelleGroesseEin(tester, groesse);
        await tester.pumpWidget(const LernolinoApp());
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        await oeffnePuzzle(tester);

        expect(find.byType(HomeScreen), findsNothing);
        expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
        expect(find.byType(PuzzleFortschrittsKarte), findsOneWidget);
        expect(
          find.byKey(zurueck),
          findsNothing,
          reason: '02_puzzle hat keinen Zurück-Knopf; zurück führt „Spielen“.',
        );
        expect(find.byType(UntereNavigation), findsOneWidget);
        expect(
          tester.widget<UntereNavigation>(find.byType(UntereNavigation)).aktiv,
          BilderbuchReiter.spielen,
        );
        pruefeZiel(tester, ton, 'Puzzle');
        pruefeZiel(tester, navSpielen, 'Puzzle');
        pruefeZiel(tester, navBuch, 'Puzzle');
        expect(find.text('0'), findsOneWidget, reason: 'Stern-Pille (XP)');
        expect(find.text('20'), findsOneWidget, reason: 'Münz-Pille');

        // Spiel: alle Teile in der Ablage, Felder und Teile ≥ 72 dp.
        final game = spielVon(tester);
        expect(game.placedCount, 0);
        for (final slot in game.slots) {
          expect(slot.size.x, greaterThanOrEqualTo(72));
          expect(slot.size.y, greaterThanOrEqualTo(72));
        }
        for (final piece in game.pieces) {
          expect(
            piece.size.x * piece.homeScale,
            greaterThanOrEqualTo(72),
            reason: 'Ablage-Teil ${piece.pieceId}',
          );
        }
        expect(tester.takeException(), isNull, reason: 'kein Überlauf');
      });

      testWidgets(
        'Spielfläche bei $name dp malt kein Schwarz: die Wiese bleibt '
        'um das Brett sichtbar (Entwurf 02)',
        (tester) async {
          stelleGroesseEin(tester, groesse);
          await tester.pumpWidget(const LernolinoApp());
          await tester.pump(const Duration(milliseconds: 300));
          await tester.pump(const Duration(milliseconds: 300));
          await oeffnePuzzle(tester);

          // Flame füllt die Spielfläche mit Game.backgroundColor() (Standard:
          // undurchsichtiges Schwarz). Das Puzzle malt keine eigene Fläche, der
          // Bilderbuch-Hintergrund (Wiese) scheint durch.
          expect(
            spielVon(tester).backgroundColor().a,
            0,
            reason: 'PuzzleGame.backgroundColor() ist durchsichtig',
          );
          final flaeche = find.descendant(
            of: find.byWidgetPredicate((w) => w is GameWidget),
            matching: find.byType(DecoratedBox),
          );
          expect(
            flaeche,
            findsOneWidget,
            reason: 'Die Hintergrund-Box des GameWidget',
          );
          expect(
            (tester.widget<DecoratedBox>(flaeche).decoration as BoxDecoration)
                .color
                ?.a,
            0,
            reason: 'GameWidget malt keinen undurchsichtigen Hintergrund',
          );
        },
      );

      testWidgets('Belohnung 03 nach gelöstem Puzzle bei $name dp', (
        tester,
      ) async {
        stelleGroesseEin(tester, groesse);
        await tester.pumpWidget(const LernolinoApp());
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        await oeffnePuzzle(tester);
        final game = spielVon(tester);

        game.debugCompletePuzzle();
        await tester.pump(const Duration(milliseconds: 700));

        expect(find.text('Super gemacht!'), findsOneWidget);
        expect(
          find.text('Sticker 1 · Teil 1 von 3'),
          findsOneWidget,
          reason: 'Fortschritts-Karte zeigt das neue Teil',
        );
        expect(
          tester
              .widget<FortschrittsBalken>(find.byType(FortschrittsBalken))
              .wert,
          closeTo(1 / 3, 0.001),
        );
        expect(tester.widget<TeileBalken>(find.byType(TeileBalken)).teile, 1);
        expect(find.text('+1'), findsOneWidget);
        expect(find.text('+10 Punkte'), findsNothing);
        expect(find.text('Sticker komplett!'), findsNothing);
        pruefeZiel(tester, weiter, 'Belohnung');
        // Navigation bleibt bedienbar.
        pruefeZiel(tester, navSpielen, 'Belohnung');
        pruefeZiel(tester, navBuch, 'Belohnung');
        expect(tester.takeException(), isNull, reason: 'kein Überlauf');

        // „Weiter“: Belohnung weg, nächste Runde läuft, Fortschritt bleibt.
        await tester.tap(find.text('Weiter'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Super gemacht!'), findsNothing);
        expect(find.byType(TeileBalken), findsNothing);
        expect(game.phase.value, RoundPhase.playing);
        expect(game.placedCount, 0);
        expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);

        // Reiter „Spielen“ führt zurück zum Home-Screen.
        await tester.tap(find.byKey(navSpielen));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(HomeScreen), findsOneWidget);
      });
    }

    testWidgets(
      'Belohnung 03: Spielfläche (Brett, Teile, Konfetti) ist während der '
      'Belohnung unsichtbar – die Karte steht frei auf Wiese und Himmel – '
      'und kommt mit „Weiter“ sofort zurück',
      (tester) async {
        stelleGroesseEin(tester, const Size(800, 1280));
        await tester.pumpWidget(const LernolinoApp());
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        await oeffnePuzzle(tester);
        final game = spielVon(tester);

        Finder flaeche() => find.byWidgetPredicate((w) => w is GameWidget);
        Opacity bild() => tester.widget<Opacity>(
          find.ancestor(of: flaeche(), matching: find.byType(Opacity)).first,
        );
        IgnorePointer eingabe() => tester.widget<IgnorePointer>(
          find
              .ancestor(of: flaeche(), matching: find.byType(IgnorePointer))
              .first,
        );
        final groesseVorher = tester.getSize(flaeche());

        // Vor dem Lösen: Spielfläche sichtbar, Eingabe frei.
        expect(bild().opacity, 1);
        expect(eingabe().ignoring, isFalse);

        game.debugCompletePuzzle();
        // Der Erfolgsmoment (600 ms) läuft noch mit sichtbarem Spiel: Konfetti
        // und Brett-Hüpfer sind Teil des Moments.
        await tester.pump(const Duration(milliseconds: 300));
        expect(game.phase.value, RoundPhase.celebrating);
        expect(bild().opacity, 1, reason: 'Erfolgsmoment läuft sichtbar');

        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Super gemacht!'), findsOneWidget);
        expect(
          bild().opacity,
          0,
          reason:
              'Während der Belohnung ist die Spielfläche unsichtbar '
              '(Entwurf 03_puzzle_geschafft: Karte frei auf Wiese und Himmel, '
              'keine Brett-Teile im Spalt zur Fortschritts-Karte)',
        );
        expect(
          eingabe().ignoring,
          isTrue,
          reason:
              'Spielfläche reagiert während der Belohnung nicht auf Eingaben',
        );
        // Zustand, Größe und Runde bleiben erhalten: GameWidget weiter im Baum,
        // Brett voll, Phase „wartet auf Weiter“, Game-Loop läuft weiter.
        expect(flaeche(), findsOneWidget);
        expect(tester.getSize(flaeche()), groesseVorher);
        expect(game.phase.value, RoundPhase.awaitingNext);
        expect(game.placedCount, 9);
        expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);

        await tester.tap(find.text('Weiter'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Super gemacht!'), findsNothing);
        expect(
          bild().opacity,
          1,
          reason: 'Nach „Weiter“ ist die Spielfläche sofort wieder da',
        );
        expect(eingabe().ignoring, isFalse);
        expect(game.phase.value, RoundPhase.playing);
        expect(game.placedCount, 0);
        expect(tester.takeException(), isNull, reason: 'kein Überlauf');
      },
    );

    testWidgets('15. Puzzle bei 14/15 Welt-Slots: Belohnung „Alle Sticker '
        'gesammelt!“, „Weiter“ zur Feier', (tester) async {
      stelleGroesseEin(tester, const Size(800, 1280));
      final controller = ProgressController(
        initialState: const ProgressState(
          solvedPuzzles: 14,
          schatzSticker: ProgressState.schatzStickerCount,
          marktSticker: ProgressState.marktStickerCount,
          duellUrkunden: 2,
        ),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(LernolinoApp(progressController: controller));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      await oeffnePuzzle(tester);
      final game = spielVon(tester);

      game.debugCompletePuzzle();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Alle Sticker gesammelt!'), findsOneWidget);
      expect(find.text('Super gemacht!'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Weiter'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(controller.state.bookComplete, isTrue);
      expect(controller.state.weltBuchVoll, isTrue);
      expect(
        find.text('Stickerbuch ansehen'),
        findsOneWidget,
        reason: '„Weiter“ leitet zur Abschluss-Feier',
      );
    });
  });
}
