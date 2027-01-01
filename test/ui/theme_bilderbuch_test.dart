import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:material_ui/material_ui.dart';

/// Tokens, Schriften und Assets des Bilderbuch-Stils (AP1, Anforderung 1):
/// Die Werte in `lib/app_theme.dart` entsprechen `factory/KONVENTIONEN.md`,
/// Fredoka/Nunito und `assets/ui/` sind über das Asset-Bundle ladbar.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('Farben der Konvention', () {
    test('Tinte, Lila, Mint, Gelb, Koralle, Pink, Kartenrand', () {
      expect(BilderbuchFarben.ink, const Color(0xFF2A1E5C));
      expect(BilderbuchFarben.ink2, const Color(0xFF6B6394));
      expect(BilderbuchFarben.lila, const Color(0xFF7B5CFF));
      expect(BilderbuchFarben.lilaDunkel, const Color(0xFF5B3FE0));
      expect(BilderbuchFarben.lilaHell, const Color(0xFFEDE8FF));
      expect(BilderbuchFarben.mint, const Color(0xFF2FCB9F));
      expect(BilderbuchFarben.mintDunkel, const Color(0xFF18A47E));
      expect(BilderbuchFarben.gelb, const Color(0xFFFFC93C));
      expect(BilderbuchFarben.gelbDunkel, const Color(0xFFE3A100));
      expect(BilderbuchFarben.koralle, const Color(0xFFFF6B6B));
      expect(BilderbuchFarben.pink, const Color(0xFFFF6FA5));
      expect(BilderbuchFarben.kartenRand, const Color(0xFFDCD5F7));
      expect(BilderbuchFarben.karte, const Color(0xFFFFFFFF));
    });

    test('Karten-Verläufe der Home-Auswahl folgen 01_home', () {
      expect(
        BilderbuchFarben.kartePuzzle.colors,
        const [Color(0xFF9C82FF), Color(0xFF6A4BEB)],
      );
      expect(
        BilderbuchFarben.karteSchatz.colors,
        const [Color(0xFF5FD0E8), Color(0xFF2E9EC9)],
      );
      expect(
        BilderbuchFarben.karteMarkt.colors,
        const [Color(0xFFFFB36B), Color(0xFFFF7A45)],
      );
      expect(
        BilderbuchFarben.karteDuell.colors,
        const [Color(0xFF6EE08F), Color(0xFF22A85E)],
      );
    });
  });

  group('Radien und Maße', () {
    test('Karte 32, große Karte 40, Knopf halbe Höhe', () {
      expect(BilderbuchRadien.karte, 32);
      expect(BilderbuchRadien.karteGross, 40);
      expect(BilderbuchMasse.knopfHoehe, 96);
    });

    test('Touch-Ziele bleiben unter der 72-dp-Grenze nie kleiner', () {
      expect(BilderbuchMasse.touchMin, 72);
      expect(BilderbuchMasse.hauptknopf, greaterThanOrEqualTo(72));
      expect(BilderbuchMasse.knopfHoehe, greaterThanOrEqualTo(72));
      expect(BilderbuchMasse.rund, greaterThanOrEqualTo(72));
      expect(BilderbuchMasse.navReiterHoehe, greaterThanOrEqualTo(72));
      expect(BilderbuchMasse.antwortHoehe, greaterThanOrEqualTo(72));
      final skala = const BilderbuchSkala(faktor: 0.5, child: SizedBox());
      expect(skala.touch(72), 72);
      expect(skala.touch(104), 72);
      expect(skala.dp(104), 52);
    });

    test('Truhe öffnen und Edelsteinflug (Issue #11 AP1/AP2): 800 ms, Wackeln '
        'bis 0,4, offen 180 → 255 → 200, Flug 700 ms, 48 → 24, Bogen 175, '
        'Puls 1,5 in 350 ms, Wizzy 0,4 … 0,9', () {
      expect(BilderbuchMasse.truheOeffnenDauer, const Duration(milliseconds: 800));
      expect(BilderbuchMasse.truheWackelnBis, 0.4);
      expect(BilderbuchMasse.truheAktuell, 180);
      expect(BilderbuchMasse.truheOffenGross, 255);
      expect(BilderbuchMasse.truheOffen, 200);
      expect(BilderbuchMasse.edelsteinFlugDauer, const Duration(milliseconds: 700));
      expect(BilderbuchMasse.edelsteinStart, 48);
      expect(BilderbuchMasse.edelsteinZiel, 24);
      expect(BilderbuchMasse.edelsteinBogen, 175);
      expect(BilderbuchMasse.fackelPulsDauer, const Duration(milliseconds: 350));
      expect(BilderbuchMasse.fackelPulsSkala, 1.5);
      expect(BilderbuchMasse.wizzyLaufVon, 0.4);
      expect(BilderbuchMasse.wizzyLaufBis, 0.9);
    });
  });

  group('Schriften', () {
    test('Fredoka für Überschriften/Zahlen/Knöpfe, Nunito für Text', () {
      for (final stil in <TextStyle>[
        BilderbuchSchrift.titel,
        BilderbuchSchrift.zaehler,
        BilderbuchSchrift.kartenTitel,
        BilderbuchSchrift.knopf,
        BilderbuchSchrift.spruch,
        BilderbuchSchrift.antwort,
        BilderbuchSchrift.nav,
      ]) {
        expect(stil.fontFamily, 'Fredoka', reason: '$stil');
      }
      for (final stil in <TextStyle>[
        BilderbuchSchrift.blase,
        BilderbuchSchrift.text,
        BilderbuchSchrift.textKlein,
      ]) {
        expect(stil.fontFamily, 'Nunito', reason: '$stil');
      }
      expect(BilderbuchSchrift.blase.fontWeight, FontWeight.w800);
      expect(BilderbuchSchrift.knopf.fontSize, 34);
      expect(BilderbuchSchrift.knopf.fontWeight, FontWeight.w700);
    });

    test('beide Schriftfamilien sind mit allen Gewichten über das Bundle ladbar',
        () async {
      for (final datei in const <String>[
        'Fredoka-500.ttf',
        'Fredoka-600.ttf',
        'Fredoka-700.ttf',
        'Nunito-600.ttf',
        'Nunito-700.ttf',
        'Nunito-800.ttf',
      ]) {
        expect(File('assets/fonts/$datei').existsSync(), isTrue, reason: datei);
        final daten = await rootBundle.load('assets/fonts/$datei');
        expect(daten.lengthInBytes, greaterThan(1024), reason: datei);
      }
    });

    test('AppTheme.bilderbuch: Nunito als Basis, Fredoka für Headlines, Lila primär',
        () {
      final theme = AppTheme.bilderbuch;
      expect(theme.textTheme.headlineLarge?.fontFamily, 'Fredoka');
      expect(theme.textTheme.headlineLarge?.fontSize, 40);
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Nunito');
      expect(theme.textTheme.labelLarge?.fontFamily, 'Fredoka');
      expect(theme.colorScheme.primary, BilderbuchFarben.lila);
      expect(theme.colorScheme.secondary, BilderbuchFarben.mint);
      expect(theme.colorScheme.onSurface, BilderbuchFarben.ink);
    });
  });

  group('Grafiken', () {
    test('assets/ui-Grafiken sind über das Bundle ladbar', () async {
      final wizzy = await rootBundle.load(BilderbuchAssets.wizzy);
      expect(wizzy.lengthInBytes, greaterThan(1024));
    });

    test('Schatten- und Konfetti-Tokens des Puzzles (AP2): weicher Schatten '
        'Tinte 12 %, durchsichtige Fläche, Konfetti-Ecken 4', () {
      expect(BilderbuchFarben.schattenWeich, const Color(0x1F2A1E5C));
      expect(BilderbuchFarben.durchsichtig, const Color(0x00000000));
      expect(BilderbuchRadien.konfetti, 4);
      // Flutter-Schatten (Karte, runde Knöpfe, Blase) und die Flame-Brettkarte
      // teilen denselben weichen Schatten.
      expect(BilderbuchSchatten.karte[1].color, BilderbuchFarben.schattenWeich);
      expect(BilderbuchSchatten.rund[1].color, BilderbuchFarben.schattenWeich);
      expect(BilderbuchSchatten.blase[1].color, BilderbuchFarben.schattenWeich);
    });

    test('Konvention „Farben, Radien, Schriften nur über app_theme.dart“: '
        'Bilderbuch-Dateien des Puzzles und der Feier ohne Literale', () {
      for (final datei in const <String>[
        'lib/screens/puzzle/board_card.dart',
        'lib/screens/puzzle/board_slot.dart',
        'lib/screens/puzzle/confetti.dart',
        'lib/screens/puzzle/puzzle_piece.dart',
        'lib/screens/puzzle/puzzle_game.dart',
        'lib/screens/puzzle/puzzle_screen.dart',
        'lib/ui/screens/puzzle/puzzle_fortschritts_karte.dart',
        'lib/ui/screens/puzzle_done/puzzle_belohnung.dart',
        'lib/ui/screens/book_complete/buch_voll_feier.dart',
        'lib/games/schatzsuche/welt.dart',
        'lib/ui/screens/treasure_hunt/schatzsuche_screen.dart',
        'lib/ui/screens/treasure_hunt/schatz_karte.dart',
        'lib/ui/screens/treasure_hunt/schatz_slots.dart',
        'lib/ui/screens/treasure_hunt/schatz_frage_block.dart',
        'lib/ui/screens/treasure_hunt/antwort_kristall.dart',
        'lib/ui/screens/treasure_hunt/fackel_pille.dart',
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

    test('jede in Tokens genannte Grafik liegt in assets/ui/', () {
      final pfade = <String>[
        BilderbuchAssets.wizzy,
        BilderbuchAssets.wizzyJubel,
        BilderbuchAssets.drache,
        BilderbuchAssets.dracheDenkt,
        BilderbuchAssets.dracheFreut,
        BilderbuchAssets.bgWiese,
        BilderbuchAssets.bgKarte,
        BilderbuchAssets.bgArena,
        BilderbuchAssets.bgMarkt,
        BilderbuchAssets.truhe,
        BilderbuchAssets.truheOffen,
        BilderbuchAssets.truheStrahlen,
        BilderbuchAssets.truheDeckelOffen,
        BilderbuchAssets.truheSchatz,
        BilderbuchAssets.truheKoerper,
        BilderbuchAssets.edelstein,
        BilderbuchAssets.kristallLila,
        BilderbuchAssets.kristallMint,
        BilderbuchAssets.kristallGelb,
        BilderbuchAssets.kristallPink,
        BilderbuchAssets.stern,
        BilderbuchAssets.sternLeer,
        BilderbuchAssets.flamme,
        BilderbuchAssets.muenze,
        BilderbuchAssets.markise,
        BilderbuchAssets.puzzleteil,
        BilderbuchAssets.apfel,
        BilderbuchAssets.ball,
        BilderbuchAssets.buch,
        BilderbuchAssets.schatzkarte,
        BilderbuchAssets.stickerStern,
        BilderbuchAssets.schein5,
        BilderbuchAssets.schein10,
        BilderbuchAssets.schein20,
        BilderbuchAssets.schein50,
        BilderbuchAssets.schein100,
        BilderbuchAssets.schein200,
        BilderbuchAssets.schein500,
      ];
      for (final pfad in pfade) {
        expect(pfad, startsWith('assets/ui/'));
        expect(File(pfad).existsSync(), isTrue, reason: pfad);
      }
    });
  });
}
