import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/game_registry.dart';
import 'package:lernolino/games/markt/stand_screen.dart';
import 'package:lernolino/games/schatzsuche/screen.dart';
import 'package:lernolino/home/spiele_auswahl.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/home_shell.dart';
import 'package:lernolino/ui/widgets/sterne_reihe.dart';
import 'package:material_ui/material_ui.dart';

/// N13 – Home-Spieleauswahl: Registrierung, 2×2-Karten, Navigation und
/// Stern-Zähler (Kriterium N13-1; RU-Filter nach Entwurf Abschnitt 4).
/// Seit dem Bilderbuch-Upgrade (AP1) trägt die Auswahl den Entwurf 01_home
/// (Illustrationen, Sterne, Zähler „0 / 15“) – die Keys `home-<id>` bleiben.

/// Noop-Start (konstante Tear-off-Funktion für const-Bau im Test).
void _noop(SpielId id) {}

void main() {
  group('GameRegistry (N13)', () {
    test('DE listet genau die vier Spiele in Auswahl-Reihenfolge', () {
      final de = GameDefinition.fuerVariante(SpielVariante.de);
      expect(
        de.map((s) => s.id).toList(),
        <SpielId>[
          SpielId.puzzle,
          SpielId.schatzsuche,
          SpielId.markt,
          SpielId.duell,
        ],
        reason: 'N13-1: Die Auswahl bietet Puzzle + die drei Mathe-Spiele.',
      );
      expect(de.map((s) => s.titel), contains('Zahlen-Schatzsuche'));
      expect(
        de.map((s) => s.vorschau).toSet(),
        equals(SpielVorschau.values.toSet()),
        reason: 'Jede Karte hat ihr eigenes 4-Frame-Vorschau-Motiv.',
      );
    });

    test('RU-Filter lässt nur das sprachneutrale Puzzle übrig (N13-2)', () {
      final ru = GameDefinition.fuerVariante(SpielVariante.ru);
      expect(ru, hasLength(1));
      expect(ru.single.id, SpielId.puzzle);
    });

    test('Schlüssel sind eindeutig und ableitbar (home-<id>)', () {
      final ids = GameDefinition.alle.map((s) => 'home-${s.id.name}').toSet();
      expect(ids, hasLength(GameDefinition.alle.length));
      expect(ids, containsAll(<String>['home-puzzle', 'home-schatzsuche',
        'home-markt', 'home-duell']));
    });
  });

  group('SpieleAuswahl (N13-1)', () {
    // Portrait-Zielgröße wie in der Abnahme (die App ist hochkant fixiert);
    // der 800×600-Standard-Viewport der Testumgebung ist kein Zielgerät und
    // passt das Stickerbuch samt Auswahl nicht ohne Überlauf.
    Future<void> pumpeShell(WidgetTester tester, {Size? groesse}) async {
      tester.view.physicalSize = (groesse ?? const Size(600, 960)) * 2;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: HomeShell()));
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('zeigt vier Karten mit Illustration, Sternen und Zähler', (
      tester,
    ) async {
      await pumpeShell(tester);

      for (final key in <String>[
        'home-puzzle',
        'home-schatzsuche',
        'home-markt',
        'home-duell',
      ]) {
        final karte = find.byKey(ValueKey<String>(key));
        expect(karte, findsOneWidget, reason: 'Karte $key muss existieren');
        expect(
          tester.getRect(karte).height,
          greaterThanOrEqualTo(120),
          reason: 'Entwurf 01_home: ganze Karte tappbar, ≥ 120 dp hoch',
        );
        expect(
          tester.getRect(karte).width,
          greaterThanOrEqualTo(48),
        );
        // Illustration aus assets/ui/ und Sterne (Bilderbuch-Stil, AP1).
        expect(
          find.descendant(of: karte, matching: find.byType(Image)),
          findsWidgets,
          reason: 'Karte $key zeigt eine Illustration',
        );
        expect(
          find.descendant(of: karte, matching: find.byType(SterneReihe)),
          findsOneWidget,
          reason: 'Karte $key zeigt Sterne',
        );
      }
      // Titel der vier Spiele stehen auf den Karten …
      expect(find.text('Puzzeln'), findsOneWidget);
      expect(find.text('Schatzsuche'), findsOneWidget);
      expect(find.text('Mathe-Markt'), findsOneWidget);
      expect(find.text('Rechen-Duell'), findsOneWidget);
      // … und jede Karte zeigt ihren Fortschritts-Zähler (Start 0).
      expect(find.text('0 / 15'), findsOneWidget);
      expect(find.text('0 / 4'), findsNWidgets(3));
    });

    testWidgets('startet die Zahlen-Schatzsuche und kehrt zurück', (
      tester,
    ) async {
      await pumpeShell(tester);
      await tester.tap(find.byKey(const ValueKey<String>('home-schatzsuche')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(SchatzsucheScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('schatz-zurueck')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const ValueKey<String>('home-schatzsuche')),
        findsOneWidget,
        reason: 'Zurück an der Auswahl',
      );
    });

    testWidgets('startet den Mathe-Markt und kehrt zurück', (tester) async {
      await pumpeShell(tester);
      await tester.tap(find.byKey(const ValueKey<String>('home-markt')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(MarktScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('markt-zurueck')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const ValueKey<String>('home-markt')),
        findsOneWidget,
        reason: 'Zurück an der Auswahl',
      );
    });

    testWidgets('startet das Blitz-Rechen-Duell und kehrt zurück', (
      tester,
    ) async {
      await pumpeShell(tester);
      await tester.tap(find.byKey(const ValueKey<String>('home-duell')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(DuellScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('duell-zurueck')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const ValueKey<String>('home-duell')),
        findsOneWidget,
        reason: 'Zurück an der Auswahl',
      );
    });

    testWidgets('Puzzle-Karte öffnet den Puzzle-Bereich',
        (tester) async {
      await pumpeShell(tester);

      // Vom Home-Screen (Start seit AP1) öffnet die Karte das Puzzle.
      await tester.tap(find.byKey(const ValueKey<String>('home-puzzle')));
      await tester.pump(const Duration(milliseconds: 800));
      expect(
        find.byWidgetPredicate((w) => w is GameWidget),
        findsOneWidget,
        reason: 'Die Puzzle-Karte öffnet den Puzzle-Bereich.',
      );
      expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
    });

    testWidgets('Stern-Zähler folgen dem Fortschritt (lib/progress)', (
      tester,
    ) async {
      final controller = ProgressController(
        initialState: const ProgressState(
          solvedPuzzles: 7,
          schatzSticker: 2,
          marktSticker: 3,
          duellUrkunden: 1,
        ),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        ProgressScope(
          controller: controller,
          child: const MaterialApp(home: HomeShell()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('7 / 15'), findsOneWidget);
      expect(find.text('2 / 4'), findsOneWidget);
      expect(find.text('3 / 4'), findsOneWidget);
      expect(find.text('1 / 4'), findsOneWidget);
    });

    testWidgets(
      'Vorschau-Loop läuft nur mit aktiven System-Animationen '
      '(MediaQuery.disableAnimations)',
      (tester) async {
        // Standalone gepumpte Auswahl (das Flame-Puzzle der Shell bringt
        // seinen eigenen Ticker mit und würde die Aussage verwaschen).
        Widget baue({required bool animationenAus}) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: animationenAus),
            child: const Scaffold(body: SpieleAuswahl(onStart: _noop)),
          ),
        );

        await tester.pumpWidget(baue(animationenAus: true));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          tester.hasRunningAnimations,
          isFalse,
          reason:
              'Bei disableAnimations darf die Vorschau keinen Ticker starten '
              '(Entwurf N13, Abschnitt 4).',
        );

        await tester.pumpWidget(baue(animationenAus: false));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          tester.hasRunningAnimations,
          isTrue,
          reason: 'Ohne den Schalter läuft die 4-Frame-Loop.',
        );
      },
    );

    testWidgets('RU-Filter rendert nur die Puzzle-Karte', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SpieleAuswahl(
              variante: SpielVariante.ru,
              onStart: (_) {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey<String>('home-puzzle')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('home-schatzsuche')),
          findsNothing);
      expect(find.byKey(const ValueKey<String>('home-markt')), findsNothing);
      expect(find.byKey(const ValueKey<String>('home-duell')), findsNothing);
    });

    // muenzrakete-#11-Standard (beide Zielgerät-Auflösungen, Portrait): keine
    // Überlappung zwischen den Karten, Touch-Targets ≥ 48 dp.
    for (final groesse in <Size>[const Size(600, 960), const Size(800, 1280)]) {
      testWidgets(
        'UI-Standard ${groesse.width}×${groesse.height} dp: Karten überlappen '
        'sich nicht, Touch-Targets ≥ 48 dp',
        (tester) async {
          await pumpeShell(tester, groesse: groesse);

          final karten = <Rect>[
            for (final key in <String>[
              'home-puzzle',
              'home-schatzsuche',
              'home-markt',
              'home-duell',
            ])
              tester.getRect(find.byKey(ValueKey<String>(key))),
          ];
          for (final rect in karten) {
            expect(rect.height, greaterThanOrEqualTo(48));
            expect(rect.width, greaterThanOrEqualTo(48));
          }
          for (var i = 0; i < karten.length; i++) {
            for (var j = i + 1; j < karten.length; j++) {
              expect(
                karten[i].intersect(karten[j]).isEmpty,
                isTrue,
                reason: 'Karte $i und $j dürfen sich nicht überlappen.',
              );
            }
          }
          // Alle Karten liegen sichtbar im Viewport.
          expect(
            karten.every((r) => r.top >= 0 && r.bottom <= groesse.height),
            isTrue,
          );
        },
      );
    }
  });
}

