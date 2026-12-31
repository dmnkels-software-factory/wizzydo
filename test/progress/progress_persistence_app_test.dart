import 'dart:io';

import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/ui/screens/book_complete/buch_voll_feier.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/welten/sticker_welt.dart';

import '../helfer/sperre_helfer.dart';

void main() {
  late Directory tempOrdner;

  setUp(() {
    tempOrdner = Directory.systemTemp.createTempSync('wizzydo_app_ap1_');
  });

  tearDown(() {
    if (tempOrdner.existsSync()) {
      tempOrdner.deleteSync(recursive: true);
    }
  });

  void stelleTabletEin(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1280);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  File dbDatei() => File('${tempOrdner.path}/${DriftProgressStore.dateiName}');

  testWidgets('AP1-1 (Ende-zu-Ende): Stickerbuch, Ligen, Urkunden und '
      'Lernstand überleben App-Neustart mit SQLite-Datei', (tester) async {
    stelleTabletEin(tester);
    final datei = dbDatei();

    // ---- Sitzung 1: Fortschritt sammeln ----
    // Die Prinzessinnen-Welt ist explizit gewählt: Ihr 15-Slot-Buch zeigt den
    // gespeicherten Freischaltstand am deutlichsten (Issue #38 AP2).
    final weltStore = InMemoryStickerWeltStore(initial: StickerWelt.prinzessinnen);
    final store1 = DriftProgressStore.datei(datei);
    final controller1 = await ProgressController.ladenAusStore(store1);

    await tester.pumpWidget(
      LernolinoApp(
        key: const ValueKey<String>('sitzung-1'),
        progressController: controller1,
        stickerWeltStore: weltStore,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(HomeScreen), findsOneWidget);

    // Fortschritt über den App-Scope sammeln (alle Bereiche).
    final scopeController = ProgressScope.of(
      tester.element(find.byType(HomeScreen)),
    );
    for (var i = 0; i < 4; i++) {
      scopeController.onPuzzleSolved();
    }
    scopeController.onSchatzRundeAbgeschlossen(xp: 9);
    scopeController.onMarktRundeAbgeschlossen(xp: 5, muenzen: 11);
    for (var i = 0; i < DuellLiga.siegeBisAufstieg; i++) {
      scopeController.onDuellRundeAbgeschlossen(sieg: true);
    }
    // Issue 8: Der Aufstieg braucht 16 richtige Antworten (von höchstens 20
    // im Fenster). Zuerst zwei falsche (drei in Folge wären ein Abstieg,
    // AP5), dann 16 richtige – aus der Startstufe Klasse 1 in Klasse 2.
    for (var i = 0; i < Lernstand.abstiegsSchwelle - 1; i++) {
      scopeController.erfasseMatheAntwort(false);
    }
    for (var i = 0; i < Lernstand.aufstiegsSchwelle; i++) {
      scopeController.erfasseMatheAntwort(true);
    }
    await tester.pump();
    await scopeController.ausstehendeSpeicherungen;
    final gespeicherterStand = scopeController.state;

    // App beenden (Widget-Baum entfernen, Controller & DB schließen).
    await tester.pumpWidget(const SizedBox.shrink());
    controller1.dispose();
    await store1.schliessen();

    // ---- Sitzung 2: kompletter Neustart mit neuer Store- & App-Instanz ----
    final store2 = DriftProgressStore.datei(datei);
    addTearDown(store2.schliessen);
    final controller2 = await ProgressController.ladenAusStore(store2);
    addTearDown(controller2.dispose);

    await tester.pumpWidget(
      LernolinoApp(
        key: const ValueKey<String>('sitzung-2'),
        progressController: controller2,
        stickerWeltStore: weltStore,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    final geladen = ProgressScope.of(tester.element(find.byType(HomeScreen)));
    expect(geladen.state, equals(gespeicherterStand));
    expect(geladen.solvedPuzzles, 4);
    expect(geladen.schatzSticker, 1);
    expect(geladen.marktSticker, 1);
    expect(geladen.duellLiga, 1);
    expect(geladen.duellUrkunden, 1);
    // 16 von 20 richtigen (Issue 8): ein Aufstieg – aus der bisherigen
    // Startstufe Klasse 1 in Klasse 2.
    expect(geladen.klasse, Lernstand.startStufe + 1);
    expect(find.text('Stufe 2'), findsOneWidget);

    // Sichtbare Prüfung im Prinzessinnen-Stickerbuch: 4 freigeschaltete Slots
    // (Puzzle 0, Schatz 5, Markt 9, Duell 13) von 15.
    await tester.tap(find.byKey(const ValueKey<String>('touch-nav-buch')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.bySemanticsLabel('4 von 15 Stickern'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Sticker 1 freigeschaltet: prinzessin'),
      findsOneWidget,
    );
  });

  testWidgets('AP1-1b: LernolinoApp(progressStore:) lädt gespeicherten '
      'Fortschritt automatisch beim Start', (tester) async {
    stelleTabletEin(tester);
    final datei = dbDatei();

    // Stand vorab in SQLite ablegen.
    final vorabStore = DriftProgressStore.datei(datei);
    const erwarteterStand = ProgressState(
      solvedPuzzles: 6,
      xp: 42,
      schatzSticker: 2,
      marktSticker: 2,
      muenzen: 55,
      duellSiege: 1,
      duellLiga: 2,
      duellUrkunden: 2,
      lernstand: Lernstand(klasse: 3),
    );
    await vorabStore.speichern(erwarteterStand);
    await vorabStore.schliessen();

    // App nur mit progressStore starten (ohne vorgefertigten Controller).
    final appStore = DriftProgressStore.datei(datei);
    addTearDown(appStore.schliessen);

    await tester.pumpWidget(
      LernolinoApp(
        key: const ValueKey<String>('store-seam'),
        progressStore: appStore,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    final geladen = ProgressScope.of(tester.element(find.byType(HomeScreen)));
    expect(geladen.state, equals(erwarteterStand));
  });

  testWidgets('AP1-3 (Ende-zu-Ende): 15. Puzzle → Feier → „Nochmal von vorn“ '
      'setzt Fortschritt im Speicher und in SQLite dauerhaft zurück',
      (tester) async {
    stelleTabletEin(tester);
    final datei = dbDatei();

    // 14 gelöste Puzzles plus vollständiger Mathe-Fortschritt (14 von 15
    // Welt-Slots frei; das 15. Puzzle füllt Slot 4 → 15/15 → Welt-Feier).
    const vorLetztemPuzzle = ProgressState(
      solvedPuzzles: 14,
      xp: 88,
      schatzSticker: ProgressState.schatzStickerCount,
      marktSticker: ProgressState.marktStickerCount,
      muenzen: 64,
      duellSiege: 2,
      duellLiga: 2,
      duellUrkunden: 2,
      lernstand: Lernstand(klasse: 3, fenster: <bool>[true, true]),
    );
    final store1 = DriftProgressStore.datei(datei);
    await store1.speichern(vorLetztemPuzzle);
    final controller1 = await ProgressController.ladenAusStore(store1);

    await tester.pumpWidget(
      LernolinoApp(
        key: const ValueKey<String>('feier-sitzung'),
        progressController: controller1,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    // Vom Home ins Puzzle, das 15. Puzzle lösen → Belohnung → „Weiter“ → Feier.
    await tester.tap(find.byKey(const ValueKey<String>('home-puzzle')));
    await tester.pump(const Duration(milliseconds: 800));
    final gameWidget = tester.widget<GameWidget<PuzzleGame>>(
      find.byWidgetPredicate((w) => w is GameWidget),
    );
    gameWidget.game!.debugCompletePuzzle();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(controller1.bookComplete, isTrue);

    await tester.tap(find.text('Weiter'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CelebrationScreen), findsOneWidget);

    // „Nochmal von vorn“ antippen → Erwachsenen-Sperre (Issue #85 AP1), noch
    // kein Reset; erst nach bestandener Sperre wird im Speicher und in
    // SQLite zurückgesetzt.
    final vollerStand = controller1.state;
    await tester.tap(find.text(BuchVollTexte.nochmalVonVorn));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(SperreKeys.dialog), findsOneWidget,
        reason: 'Ein Tipp allein öffnet nur die Sperre.');
    expect(controller1.state, equals(vollerStand),
        reason: 'Vor bestandener Sperre bleibt der Fortschritt unverändert.');
    await loeseSperre(tester);
    expect(find.byKey(SperreKeys.dialog), findsNothing);
    await controller1.ausstehendeSpeicherungen;

    expect(find.byType(CelebrationScreen), findsNothing);
    expect(controller1.state, equals(const ProgressState()));
    expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);

    // App beenden und neu starten.
    await tester.pumpWidget(const SizedBox.shrink());
    controller1.dispose();
    await store1.schliessen();

    final store2 = DriftProgressStore.datei(datei);
    addTearDown(store2.schliessen);
    final controller2 = await ProgressController.ladenAusStore(store2);
    addTearDown(controller2.dispose);

    expect(await store2.laden(), isNull);
    expect(controller2.state, equals(const ProgressState()));
  });
}
