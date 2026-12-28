import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/markt/runde.dart';
import 'package:lernolino/games/markt/stand_screen.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/games/schatzsuche/screen.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../golden/golden_helfer.dart';

/// Issue #89 AP2 – „Neuer Sticker“ ab Runde 5 nur bei echtem Fund.
///
/// Fehlerfall vorher: Markt und Schatzsuche schalten in den Runden 1–4 je ein
/// Motiv frei (vier Motive je Spiel). Ab der 5. Runde kommt nichts mehr dazu –
/// das Rundenende zeigte aber weiterhin die Karte „Neuer Sticker“ mit dem
/// letzten (längst bekannten) Motiv, weil es den Zähler für die Anzeige auf
/// den Katalog klemmte (`marktSticker - 1` bzw. `schatzSticker - 1`).
///
/// Jetzt entscheidet die Runde selbst über den Hinweis: `neuerSticker` ist
/// wahr genau dann, wenn die Belohnung den Sticker-Zähler wachsen ließ (Design:
/// „entsteht beim Freischalten – wahr genau dann, wenn der Sticker noch nicht
/// im Album war“). Ohne neuen Sticker sieht das Rundenende aus wie ohne
/// Sticker-Karte (kein Platzhalter, keine Lücke); Sterne, XP und Münzen der
/// Runde bleiben unverändert.
///
/// Wie `stand_screen_test` laufen die Abläufe im kleinsten Zielgerät
/// (600 × 960 dp) mit den Schriften der App, damit nichts überläuft.
void main() {
  setUpAll(ladeBilderbuchSchriften);

  /// Logische Portrait-Zielgröße Fire HD 10 (600 × 960 dp).
  const Size zielGroesse = Size(600, 960);

  /// Key des Sticker-Namens im Rundenende
  /// ([RundenEndeViewData.stickerNameKey] der Spiel-`id`).
  Key stickerName(String id) => ValueKey<String>('$id-sticker-name');

  void setzeGroesse(WidgetTester tester) {
    tester.view.physicalSize = zielGroesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  group('Regression: Mathe-Markt', () {
    late ProgressController controller;

    /// Pumpt den Markt mit einem vorbelegten Fortschritt ([marktSticker]
    /// Waren-Motive schon frei); die Runde treibt der Test über die Test-Seam.
    Future<MarktRunde> pumpeMarkt(
      WidgetTester tester, {
      required int marktSticker,
    }) async {
      setzeGroesse(tester);
      controller = ProgressController(
        initialState: ProgressState(marktSticker: marktSticker),
      );
      addTearDown(controller.dispose);
      final runde = MarktRunde(
        klasse: 1,
        rng: math.Random(42),
        antwortMelder: controller.erfasseMatheAntwort,
      );
      await tester.pumpWidget(
        ProgressScope(
          controller: controller,
          child: MaterialApp(
            theme: AppTheme.bilderbuch,
            home: MarktScreen(runde: runde),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      return runde;
    }

    /// Löst den aktuellen Auftrag und lässt das Lob über den Ticker des
    /// Screens verstreichen (2 s > [MarktRunde.lobDauer]).
    Future<void> loeseAuftrag(WidgetTester tester, MarktRunde runde) async {
      runde.debugLoeseAuftrag();
      await tester.pump(const Duration(seconds: 2));
    }

    /// Fünf Kundenaufträge → Rundenende.
    Future<void> spieleBisEnde(WidgetTester tester, MarktRunde runde) async {
      for (var auftrag = 0; auftrag < 5; auftrag++) {
        await loeseAuftrag(tester, runde);
      }
      await tester.pump(const Duration(milliseconds: 200));
      expect(runde.phase, MarktRundenPhase.abgeschlossen);
    }

    testWidgets(
      'A2.1 – 5. Runde (alle vier Motive schon frei): Rundenende ohne '
      '„Neuer Sticker“, Rest der Belohnung bleibt',
      (tester) async {
        final runde = await pumpeMarkt(tester, marktSticker: 4);
        final slotsVor = controller.anzahlFreigeschalteteSlots;
        await spieleBisEnde(tester, runde);

        expect(find.byType(RundenEndeScreen), findsOneWidget);
        expect(find.text('Runde geschafft!'), findsOneWidget);
        expect(
          find.text('Neuer Sticker'),
          findsNothing,
          reason: 'Ab der 5. Runde schaltet der Markt keinen Sticker mehr frei '
              '– die Karte „Neuer Sticker“ darf nicht erscheinen',
        );
        expect(
          find.byKey(stickerName('markt')),
          findsNothing,
          reason: 'Kein Sticker-Name unter dem Key der Abnahme',
        );
        expect(
          find.text('Bonbon-Blume'),
          findsNothing,
          reason: 'Das vierte Motiv ist längst im Album – keine Anzeige',
        );
        // Der Rest der Rundenbelohnung ist unverändert da.
        expect(
          find.text('+${runde.ergebnis!.xp} XP'),
          findsOneWidget,
          reason: 'XP-Badge bleibt',
        );
        expect(
          find.text('+${runde.ergebnis!.muenzBonus}'),
          findsOneWidget,
          reason: 'Münz-Badge bleibt',
        );
        expect(controller.marktSticker, 4, reason: 'Zähler bleibt geklemmt');
        expect(controller.xp, runde.ergebnis!.xp);
        expect(
          controller.muenzen,
          ProgressState.startMuenzen + runde.ergebnis!.muenzBonus,
        );
        expect(
          controller.anzahlFreigeschalteteSlots,
          slotsVor,
          reason: 'Die 5. Runde schaltet auch keinen Welt-Slot frei',
        );
      },
    );

    testWidgets(
      '4. Runde (letztes Motiv): „Neuer Sticker“ zeigt „Bonbon-Blume“',
      (tester) async {
        final runde = await pumpeMarkt(tester, marktSticker: 3);
        await spieleBisEnde(tester, runde);

        expect(find.text('Neuer Sticker'), findsOneWidget);
        expect(
          tester.widget<Text>(find.byKey(stickerName('markt'))).data,
          'Bonbon-Blume',
          reason: 'Das vierte Waren-Motiv ist neu – der Hinweis bleibt',
        );
        expect(controller.marktSticker, 4);
      },
    );

    testWidgets(
      '1. Runde: „Neuer Sticker“ zeigt „Glücks-Apfel“ (Verhalten wie bisher)',
      (tester) async {
        final runde = await pumpeMarkt(tester, marktSticker: 0);
        await spieleBisEnde(tester, runde);

        expect(find.text('Neuer Sticker'), findsOneWidget);
        expect(
          tester.widget<Text>(find.byKey(stickerName('markt'))).data,
          'Glücks-Apfel',
        );
        expect(controller.marktSticker, 1);
      },
    );
  });

  group('Regression: Schatzsuche', () {
    late ProgressController controller;

    /// Pumpt die Schatzsuche mit einem vorbelegten Fortschritt
    /// ([schatzSticker] Motive schon frei); die Runde treibt der Test über
    /// die Test-Seam (`debugLoeseTruhe`/`tick`), wie `schatzsuche_screen_test`.
    Future<SchatzRunde> pumpeSchatz(
      WidgetTester tester, {
      required int schatzSticker,
    }) async {
      setzeGroesse(tester);
      controller = ProgressController(
        initialState: ProgressState(schatzSticker: schatzSticker),
      );
      addTearDown(controller.dispose);
      final runde = SchatzRunde(
        klasse: 1,
        rng: math.Random(42),
        antwortMelder: controller.erfasseMatheAntwort,
      );
      await tester.pumpWidget(
        ProgressScope(
          controller: controller,
          child: MaterialApp(home: SchatzsucheScreen(runde: runde)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      return runde;
    }

    /// Alle Truhen öffnen, Lauf und Zeitfenster verstreichen lassen →
    /// Rundenende.
    Future<void> spieleBisEnde(WidgetTester tester, SchatzRunde runde) async {
      while (runde.phase != SchatzRundenPhase.abgeschlossen) {
        if (runde.phase == SchatzRundenPhase.frage) {
          runde.debugLoeseTruhe();
        } else {
          runde.tick(SchatzRunde.wechselDauer);
        }
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(milliseconds: 200));
    }

    testWidgets(
      'A2.2 – 5. Runde (alle vier Motive schon frei): Rundenende ohne '
      '„Neuer Sticker“, Rest der Belohnung bleibt',
      (tester) async {
        final runde = await pumpeSchatz(tester, schatzSticker: 4);
        final slotsVor = controller.anzahlFreigeschalteteSlots;
        await spieleBisEnde(tester, runde);

        expect(find.byType(RundenEndeScreen), findsOneWidget);
        expect(find.text('Runde geschafft!'), findsOneWidget);
        expect(
          find.text('Neuer Sticker'),
          findsNothing,
          reason: 'Ab der 5. Runde schaltet die Schatzsuche keinen Sticker '
              'mehr frei – die Karte „Neuer Sticker“ darf nicht erscheinen',
        );
        expect(
          find.byKey(stickerName('schatz')),
          findsNothing,
          reason: 'Kein Sticker-Name unter dem Key der Abnahme',
        );
        expect(
          find.text('Zauberschlüssel'),
          findsNothing,
          reason: 'Das vierte Motiv ist längst im Album – keine Anzeige',
        );
        // Der Rest der Rundenbelohnung ist unverändert da.
        expect(
          find.text('+${runde.ergebnis!.xp} XP'),
          findsOneWidget,
          reason: 'XP-Badge bleibt',
        );
        expect(controller.schatzSticker, 4, reason: 'Zähler bleibt geklemmt');
        expect(controller.xp, runde.ergebnis!.xp);
        expect(
          controller.anzahlFreigeschalteteSlots,
          slotsVor,
          reason: 'Die 5. Runde schaltet auch keinen Welt-Slot frei',
        );
      },
    );

    testWidgets(
      '4. Runde (letztes Motiv): „Neuer Sticker“ zeigt „Zauberschlüssel“',
      (tester) async {
        final runde = await pumpeSchatz(tester, schatzSticker: 3);
        await spieleBisEnde(tester, runde);

        expect(find.text('Neuer Sticker'), findsOneWidget);
        expect(
          tester.widget<Text>(find.byKey(stickerName('schatz'))).data,
          'Zauberschlüssel',
          reason: 'Das vierte Schatz-Motiv ist neu – der Hinweis bleibt',
        );
        expect(controller.schatzSticker, 4);
      },
    );

    testWidgets(
      '1. Runde: „Neuer Sticker“ zeigt „Funkel-Juwel“ (Verhalten wie bisher)',
      (tester) async {
        final runde = await pumpeSchatz(tester, schatzSticker: 0);
        await spieleBisEnde(tester, runde);

        expect(find.text('Neuer Sticker'), findsOneWidget);
        expect(
          tester.widget<Text>(find.byKey(stickerName('schatz'))).data,
          'Funkel-Juwel',
        );
        expect(controller.schatzSticker, 1);
      },
    );
  });
}
