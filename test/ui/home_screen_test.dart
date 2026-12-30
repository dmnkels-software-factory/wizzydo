import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/game_registry.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/widgets/untere_navigation.dart';
import 'package:lernolino/ui/widgets/wizzy_sprechblase.dart';
import 'package:material_ui/material_ui.dart';

/// Home-Screen im Bilderbuch-Stil (AP1, Entwurf 01_home): Aufbau,
/// Zähler-Bindung an den Fortschritt, Rückrufe und Touch-Ziele ≥ 72 dp bei
/// 800 × 1280, 600 × 960 und dem schmalen Test-Format der Abnahme.
void main() {
  const zielgroessen = <Size>[
    Size(800, 1280),
    Size(600, 960),
    Size(520, 915),
  ];

  const karten = <String, String>{
    'home-puzzle': 'Puzzeln',
    'home-schatzsuche': 'Schatzsuche',
    'home-markt': 'Mathe-Markt',
    'home-duell': 'Rechen-Duell',
  };

  Future<void> pumpeHome(
    WidgetTester tester, {
    required Size groesse,
    ProgressController? controller,
    ValueChanged<SpielId>? onSpiel,
    ValueChanged<BilderbuchReiter>? onReiter,
    VoidCallback? onTon,
    VoidCallback? onSprechen,
    bool tonAn = true,
  }) async {
    tester.view.physicalSize = groesse;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final home = HomeScreen(
      onSpiel: onSpiel ?? (_) {},
      onReiter: onReiter ?? (_) {},
      onTon: onTon,
      tonAn: tonAn,
      onSprechen: onSprechen,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.bilderbuch,
        home: controller == null
            ? home
            : ProgressScope(controller: controller, child: home),
      ),
    );
    await tester.pump();
  }

  /// Alle Touch-Ziele des Home-Screens: Karten (Key `home-<id>`), Reiter,
  /// Lautsprecher, Blase (Key `touch-<id>`).
  List<String> touchIds({bool mitTon = true}) => <String>[
    ...karten.keys,
    'touch-nav-spielen',
    'touch-nav-buch',
    if (mitTon) 'touch-ton',
    'touch-sprechblase',
  ];

  Key zielKey(String id) => id.startsWith('touch-') || id.startsWith('home-')
      ? ValueKey<String>(id)
      : touchKey(id);

  for (final groesse in zielgroessen) {
    testWidgets(
      'Aufbau gemäß 01_home bei ${groesse.width.toInt()}×${groesse.height.toInt()} dp, '
      'kein Überlauf, Touch-Ziele ≥ 72 dp',
      (tester) async {
        await pumpeHome(tester, groesse: groesse, onTon: () {});
        expect(tester.takeException(), isNull);

        // Kopfleiste, Sprechblase, vier Karten, Navigation.
        expect(find.byType(Kopfleiste), findsOneWidget);
        expect(find.byType(WizzySprechblase), findsOneWidget);
        expect(find.byType(UntereNavigation), findsOneWidget);
        expect(find.text(HomeTexte.begruessung), findsOneWidget);
        for (final eintrag in karten.entries) {
          expect(find.byKey(ValueKey<String>(eintrag.key)), findsOneWidget);
          expect(find.text(eintrag.value), findsOneWidget);
        }

        // Standard-Fortschritt ohne Scope: Klasse 1 („Stufe 1“, die bisherige
        // Startstufe), 0 Sterne, 20 Münzen.
        expect(find.text('Stufe 1'), findsOneWidget);
        expect(find.text('Zählen bis 10'), findsNothing);
        expect(find.text('0'), findsOneWidget);
        expect(find.text('20'), findsOneWidget);
        expect(find.text('0 / 15'), findsOneWidget);
        expect(find.text('0 / 4'), findsNWidgets(3));

        for (final id in touchIds()) {
          final groesse2 = tester.getSize(find.byKey(zielKey(id)));
          expect(
            groesse2.height,
            greaterThanOrEqualTo(BilderbuchMasse.touchMin),
            reason: '$id ist zu klein: $groesse2',
          );
          expect(
            groesse2.width,
            greaterThanOrEqualTo(BilderbuchMasse.touchMin),
            reason: '$id ist zu schmal: $groesse2',
          );
        }

        // Schrift: Titel der Karten in Fredoka, Blase in Nunito.
        expect(
          tester.widget<Text>(find.text('Puzzeln')).style!.fontFamily,
          'Fredoka',
        );
        expect(
          tester
              .widget<Text>(find.text(HomeTexte.begruessung))
              .style!
              .fontFamily,
          'Nunito',
        );
      },
    );
  }

  testWidgets('Zähler zeigen den Fortschritt aus dem Scope', (tester) async {
    final controller = ProgressController();
    addTearDown(controller.dispose);
    controller
      ..onPuzzleSolved()
      ..onPuzzleSolved()
      ..onSchatzRundeAbgeschlossen(xp: 4)
      ..onMarktRundeAbgeschlossen(xp: 5, muenzen: 3);
    await pumpeHome(
      tester,
      groesse: const Size(800, 1280),
      controller: controller,
    );
    expect(find.text('2 / 15'), findsOneWidget);
    expect(find.text('1 / 4'), findsNWidgets(2), reason: 'Schatzsuche und Markt');
    // XP: 2 × 1 Stern für die Puzzles (Issue 5) + 4 + 5.
    expect(find.text('11'), findsOneWidget, reason: 'XP 2 + 4 + 5');
    expect(find.text('23'), findsOneWidget, reason: 'Münzen 20 + 3');
    expect(find.text('Stufe 1'), findsOneWidget,
        reason: 'Frischer Start: Klasse 1 (bisherige Startstufe)');
    expect(find.text('Zählen bis 10'), findsNothing);

    // Änderung im Controller erscheint ohne Neuaufbau des Screens – das
    // dritte Puzzle zählt die Stern-Pille auf 12.
    controller.onPuzzleSolved();
    await tester.pump();
    expect(find.text('3 / 15'), findsOneWidget);
    expect(find.text('2 / 15'), findsNothing);
    expect(find.text('12'), findsOneWidget, reason: 'Stern-Pille: +1 je Puzzle');
    expect(find.text('11'), findsNothing);
  });

  testWidgets(
      'Stufen-Pille: Einstiegsstufe „Zählen bis 10“, Abstieg erscheint live '
      '(AP5)', (tester) async {
    final controller = ProgressController(
      initialState: const ProgressState(lernstand: Lernstand(klasse: 3)),
    );
    addTearDown(controller.dispose);
    await pumpeHome(
      tester,
      groesse: const Size(800, 1280),
      controller: controller,
    );
    expect(find.text('Stufe 3'), findsOneWidget);
    expect(find.text('Zählen bis 10'), findsNothing);

    // Drei falsche Antworten in Folge im Duell: eine Stufe leichter.
    for (var i = 0; i < Lernstand.abstiegsSchwelle - 1; i++) {
      controller.erfasseMatheAntwort(false, spiel: MatheSpiel.duell);
      await tester.pump();
      expect(find.text('Stufe 3'), findsOneWidget,
          reason: 'Vor dem dritten Fehler in Folge sinkt nichts');
    }
    controller.erfasseMatheAntwort(false, spiel: MatheSpiel.duell);
    await tester.pump();
    expect(find.text('Stufe 2'), findsOneWidget);
    expect(find.text('Stufe 3'), findsNothing);

    // Bis zur Einstiegsstufe hinunter zeigt die Pille „Zählen bis 10“.
    for (var i = 0; i < 2 * Lernstand.abstiegsSchwelle; i++) {
      controller.erfasseMatheAntwort(false, spiel: MatheSpiel.duell);
    }
    await tester.pump();
    expect(controller.klasse, Lernstand.einstiegsStufe);
    expect(find.text('Zählen bis 10'), findsOneWidget);
    expect(find.text('Stufe 1'), findsNothing);
    expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
  });

  testWidgets('Karten, Reiter, Lautsprecher und Blase melden ihr Tippen',
      (tester) async {
    final spiele = <SpielId>[];
    final reiter = <BilderbuchReiter>[];
    var ton = 0, gesprochen = 0;
    await pumpeHome(
      tester,
      groesse: const Size(800, 1280),
      onSpiel: spiele.add,
      onReiter: reiter.add,
      onTon: () => ton++,
      onSprechen: () => gesprochen++,
    );
    for (final key in karten.keys) {
      await tester.tap(find.byKey(ValueKey<String>(key)));
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(spiele, SpielId.values);
    await tester.tap(find.byKey(touchKey('nav-spielen')));
    await tester.tap(find.byKey(touchKey('nav-buch')));
    expect(reiter, <BilderbuchReiter>[
      BilderbuchReiter.spielen,
      BilderbuchReiter.buch,
    ]);
    await tester.tap(find.byKey(touchKey('ton')));
    await tester.tap(find.byKey(touchKey('sprechblase')));
    expect(ton, 1);
    expect(gesprochen, 1);
  });

  testWidgets('ohne Ton-Aktion gibt es keinen Lautsprecher-Knopf', (tester) async {
    await pumpeHome(tester, groesse: const Size(800, 1280));
    expect(find.byKey(touchKey('touch-ton')), findsNothing);
    expect(find.byIcon(Icons.volume_up), findsOneWidget,
        reason: 'Blase trägt weiter ihren Lautsprecher-Kreis');
  });

  testWidgets('Ton aus zeigt den durchgestrichenen Lautsprecher', (tester) async {
    await pumpeHome(
      tester,
      groesse: const Size(800, 1280),
      onTon: () {},
      tonAn: false,
    );
    expect(find.byIcon(Icons.volume_off), findsOneWidget);
  });

  testWidgets('auf 600×960 skaliert der Screen auf 0,75', (tester) async {
    await pumpeHome(tester, groesse: const Size(600, 960));
    final faktor = tester
        .widget<BilderbuchSkala>(
          find.ancestor(
            of: find.byType(Kopfleiste),
            matching: find.byType(BilderbuchSkala),
          ).first,
        )
        .faktor;
    expect(faktor, closeTo(0.75, 1e-9));
    // Karte 360 dp × 0,75 = 270 hoch; Sterne 34 × 0,75 = 25,5.
    expect(
      tester.getSize(find.byKey(const ValueKey<String>('home-puzzle'))).height,
      closeTo(270, 0.01),
    );
  });
}
