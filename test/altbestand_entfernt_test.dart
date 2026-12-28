import 'dart:io';

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/duell/liga_screen.dart';
import 'package:lernolino/games/markt/stand_screen.dart';
import 'package:lernolino/games/schatzsuche/screen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/screens/puzzle/puzzle_screen.dart';
import 'package:lernolino/ui/screens/book_complete/buch_voll_feier.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/duel/liga_keys.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/ui/widgets/untere_navigation.dart';
import 'package:material_ui/material_ui.dart';

/// Prüfungen für AP11 (Issue 37 – „Altbestand entfernen“, Kriterien 25–26):
/// - Kriterium 25 (Wachtest Dateiabwesenheit): `book_screen`,
///   `celebration_screen`, `sticker_slot`, `star_progress` und `kid_nav_bar`
///   samt ihrer dedizierten Alt-Tests sind aus dem Code entfernt; keine Datei
///   unter `lib/` oder `test/` (außerhalb `test/abnahme/`) importiert noch die
///   entfernten Pfade.
/// - Kriterium 26 (Erreichbarkeit): Die App startet über die echte Wurzel
///   (`LernolinoApp`) in beiden Zielgrößen (600×960 und 800×1280 dp), und alle
///   vier Spiele (Puzzle, Zahlen-Schatzsuche, Mathe-Markt, Blitz-Rechen-Duell
///   inkl. Liga-Übersicht) sowie das Stickerbuch und die Abschluss-Feier sind
///   erreichbar.
void main() {
  const entfernteLibDateien = <String>[
    'lib/screens/book/book_screen.dart',
    'lib/screens/book/celebration_screen.dart',
    'lib/screens/book/sticker_slot.dart',
    'lib/widgets/star_progress.dart',
    'lib/widgets/kid_nav_bar.dart',
  ];

  const entfernteDateinamen = <String>{
    'book_screen.dart',
    'celebration_screen.dart',
    'sticker_slot.dart',
    'star_progress.dart',
    'kid_nav_bar.dart',
  };

  const entfernteAltTests = <String>[
    'test/book_screen_test.dart',
    'test/celebration_screen_test.dart',
    'test/sticker_slot_test.dart',
    'test/star_progress_test.dart',
    'test/kid_nav_bar_test.dart',
  ];

  const entfernteImportFragmente = <String>[
    'screens/book/book_screen.dart',
    'screens/book/celebration_screen.dart',
    'screens/book/sticker_slot.dart',
    'widgets/star_progress.dart',
    'widgets/kid_nav_bar.dart',
  ];

  group('AP11-25: Altbestand samt zugehöriger Tests ist entfernt', () {
    test('die fünf Alt-Dateien existieren nirgends mehr unter lib/', () {
      for (final pfad in entfernteLibDateien) {
        expect(
          File(pfad).existsSync(),
          isFalse,
          reason: 'Alt-Datei $pfad muss entfernt sein (AP11, Kriterium 25).',
        );
      }

      final funde = <String>[];
      for (final datei
          in Directory('lib').listSync(recursive: true).whereType<File>()) {
        final norm = _norm(datei.path);
        final name = norm.split('/').last;
        if (entfernteDateinamen.contains(name)) {
          funde.add(norm);
        }
      }
      expect(
        funde,
        isEmpty,
        reason: 'Keine der fünf Alt-Dateien darf unter lib/ liegen: $funde',
      );
    });

    test('die fünf dedizierten Alt-Testdateien sind entfernt', () {
      for (final pfad in entfernteAltTests) {
        expect(
          File(pfad).existsSync(),
          isFalse,
          reason:
              'Zugehöriger Alt-Test $pfad muss entfernt sein (AP11, Kriterium 25).',
        );
      }
    });

    test('keine Datei unter lib/ oder test/ (außerhalb test/abnahme/) '
        'importiert noch eine der fünf entfernten Alt-Dateien', () {
      final treffer = <String>[];
      for (final wurzel in const <String>['lib', 'test']) {
        for (final datei
            in Directory(wurzel).listSync(recursive: true).whereType<File>()) {
          final norm = _norm(datei.path);
          if (!norm.endsWith('.dart')) continue;
          if (norm == 'test/altbestand_entfernt_test.dart') continue;
          if (norm.startsWith('test/abnahme/')) continue;

          final code = _ohneKommentare(datei.readAsStringSync());
          for (final fragment in entfernteImportFragmente) {
            if (code.contains(fragment)) {
              treffer.add('$norm → $fragment');
            }
          }
        }
      }
      expect(
        treffer,
        isEmpty,
        reason: 'Verbliebene Referenzen auf entfernten Altbestand: $treffer',
      );

      // Kanonische Nachfolger bleiben erhalten.
      for (final nachfolger in const <String>[
        'lib/ui/screens/sticker_book/stickerbuch_screen.dart',
        'lib/ui/screens/book_complete/buch_voll_feier.dart',
        'lib/ui/widgets/untere_navigation.dart',
      ]) {
        expect(
          File(nachfolger).existsSync(),
          isTrue,
          reason: 'Kanonischer Screen $nachfolger muss erhalten bleiben.',
        );
      }
    });
  });

  group('AP11-26: App startet und alle bestehenden Spiele sind erreichbar', () {
    for (final (name, groesse) in const <(String, Size)>[
      ('600x960', Size(600, 960)),
      ('800x1280', Size(800, 1280)),
    ]) {
      testWidgets(
        'App startet ($name dp) und alle vier Spiele sowie das Stickerbuch '
        'sind vom Home-Screen aus erreichbar und führen sauber zurück',
        (tester) async {
          tester.view.physicalSize = groesse * 2;
          tester.view.devicePixelRatio = 2.0;
          addTearDown(tester.view.reset);
          tester.platformDispatcher.textScaleFactorTestValue = 1.0;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          await tester.pumpWidget(
            const LernolinoApp(schatzSeed: 7, marktSeed: 7, duellSeed: 7),
          );
          await tester.pump(const Duration(milliseconds: 300));
          await tester.pump(const Duration(milliseconds: 300));

          expect(find.byType(HomeScreen), findsOneWidget);
          expect(find.text('Was spielen wir heute?'), findsOneWidget);
          expect(find.byType(UntereNavigation), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 1. Spiel: Puzzle (Shell-Bereich)
          await tester.tap(find.byKey(const ValueKey<String>('home-puzzle')));
          await tester.pump(const Duration(milliseconds: 600));
          expect(find.byType(PuzzleScreen), findsOneWidget);
          expect(
            find.byWidgetPredicate((w) => w is GameWidget),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          await tester.tap(
            find.descendant(
              of: find.byType(PuzzleScreen),
              matching: find.byKey(const ValueKey<String>('touch-nav-spielen')),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);

          // 2. Spiel: Zahlen-Schatzsuche (Route)
          await tester.tap(
            find.byKey(const ValueKey<String>('home-schatzsuche')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byType(SchatzsucheScreen), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(
            find.descendant(
              of: find.byType(SchatzsucheScreen),
              matching: find.byKey(const ValueKey<String>('touch-zurueck')),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byType(SchatzsucheScreen), findsNothing);
          expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);

          // 3. Spiel: Mathe-Markt (Route)
          await tester.tap(find.byKey(const ValueKey<String>('home-markt')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byType(MarktScreen), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(
            find.descendant(
              of: find.byType(MarktScreen),
              matching: find.byKey(const ValueKey<String>('touch-zurueck')),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byType(MarktScreen), findsNothing);
          expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);

          // 4. Spiel: Blitz-Rechen-Duell (Route + Liga-Übersicht)
          await tester.tap(find.byKey(const ValueKey<String>('home-duell')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byType(DuellScreen), findsOneWidget);
          expect(find.byKey(DuellKeys.drache), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(
            find.byKey(const ValueKey<String>('touch-liga-info')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byType(LigaScreen), findsOneWidget);
          expect(find.text(LigaTexte.titel), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(
            find.descendant(
              of: find.byType(LigaScreen),
              matching: find.byKey(const ValueKey<String>('touch-zurueck')),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byType(LigaScreen), findsNothing);

          await tester.tap(
            find.descendant(
              of: find.byType(DuellScreen),
              matching: find.byKey(const ValueKey<String>('touch-zurueck')),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byType(DuellScreen), findsNothing);
          expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);

          // Stickerbuch über die untere Navigation erreichbar und zurück.
          await tester.tap(
            find.descendant(
              of: find.byType(HomeScreen),
              matching: find.byKey(const ValueKey<String>('touch-nav-buch')),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byType(StickerbuchScreen).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(
            find.descendant(
              of: find.byType(StickerbuchScreen),
              matching: find.byKey(const ValueKey<String>('touch-nav-spielen')),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'Erster Start mit Sticker-Welt-Auswahl führt auf den Home-Screen mit '
      'allen vier Spielkarten',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1280) * 2;
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          LernolinoApp(stickerWeltStore: InMemoryStickerWeltStore()),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(WeltwahlScreen), findsOneWidget);

        await tester.tap(
          find.byKey(WeltwahlKeys.karteTouch(StickerWelt.prinzessinnen)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1200));
        await tester.pump();

        expect(find.byType(WeltwahlScreen), findsNothing);
        expect(find.byType(HomeScreen), findsOneWidget);
        for (final key in const <String>[
          'home-puzzle',
          'home-schatzsuche',
          'home-markt',
          'home-duell',
        ]) {
          expect(find.byKey(ValueKey<String>(key)), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Abschluss-Feier (CelebrationScreen) läuft direkt über '
      'lib/ui/screens/book_complete/buch_voll_feier.dart',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1280);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        var buchAnsehen = 0;
        var neustart = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: CelebrationScreen(
              onViewBook: () => buchAnsehen++,
              onRestart: () => neustart++,
              animate: false,
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Buch voll!'), findsOneWidget);
        await tester.tap(find.text('Stickerbuch ansehen'));
        await tester.pump();
        await tester.tap(find.text('Nochmal von vorn'));
        await tester.pump();
        expect(buchAnsehen, 1);
        expect(neustart, 1);
        expect(tester.takeException(), isNull);
      },
    );
  });
}

String _norm(String pfad) => pfad.replaceAll('\\', '/');

String _ohneKommentare(String quelle) {
  final ohneBlock = quelle.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
  final zeilen = <String>[];
  for (final zeile in ohneBlock.split('\n')) {
    final pos = zeile.indexOf('//');
    zeilen.add(pos == -1 ? zeile : zeile.substring(0, pos));
  }
  return zeilen.join('\n');
}
