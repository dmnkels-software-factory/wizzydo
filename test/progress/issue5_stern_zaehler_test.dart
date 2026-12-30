import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';

/// Issue 5 – Stern-Zähler nach Puzzle erhöhen: Was die Belohnung „+1“ mit
/// Stern verspricht, erscheint im Stern-Zähler oben (`xp`) – genau +1 je
/// gelöstem Puzzle – und überlebt das Neuladen der App (frischer Store und
/// Controller auf derselben SQLite-Datei).
void main() {
  group('ProgressState.registerSolvedPuzzle – xp genau +1', () {
    test('frischer Start: Stern-Zähler 0 → 1, ein Teil frei', () {
      const vorher = ProgressState();

      final nachher = vorher.registerSolvedPuzzle();

      expect(nachher.solvedPuzzles, 1);
      expect(nachher.xp, 1);
    });

    test('bereits gesammelte Sterne bleiben und zählen +1 (24 → 25)', () {
      const vorher = ProgressState(xp: 24);

      final nachher = vorher.registerSolvedPuzzle();

      expect(nachher.xp, 25);
      expect(nachher.solvedPuzzles, 1);
    });

    test('bei vollem Buch gibt es nichts mehr: xp bleibt unverändert', () {
      final voll = const ProgressState().copyWith(
        solvedPuzzles: ProgressState.totalPuzzles,
      );

      expect(voll.registerSolvedPuzzle(), same(voll));
      expect(voll.registerSolvedPuzzle().xp, voll.xp);
    });
  });

  group('Stern aus dem Puzzle überlebt das Neuladen der App (A2)', () {
    late Directory tempOrdner;

    setUp(() {
      tempOrdner = Directory.systemTemp.createTempSync('wizzydo_issue5_');
    });

    tearDown(() {
      if (tempOrdner.existsSync()) {
        tempOrdner.deleteSync(recursive: true);
      }
    });

    File dbDatei() =>
        File('${tempOrdner.path}/${DriftProgressStore.dateiName}');

    test(
      'frischer Start → Puzzle gelöst → App neu geladen: Zähler bleibt 1',
      () async {
        final datei = dbDatei();
        final store1 = DriftProgressStore.datei(datei);
        final controller1 = await ProgressController.ladenAusStore(store1);
        expect(controller1.xp, 0, reason: 'Frischer Start ohne Sterne');

        controller1.onPuzzleSolved();
        await controller1.ausstehendeSpeicherungen;
        expect(controller1.xp, 1, reason: 'Genau 1 Stern für das Puzzle');
        controller1.dispose();
        await store1.schliessen();

        final store2 = DriftProgressStore.datei(datei);
        addTearDown(store2.schliessen);
        final controller2 = await ProgressController.ladenAusStore(store2);
        addTearDown(controller2.dispose);

        expect(controller2.xp, 1, reason: 'Stern-Zähler nach Neuladen');
        expect(controller2.solvedPuzzles, 1);
        expect(controller2.partsOfCurrent, 1);
      },
    );

    test('gespeicherter Stand 24 → Puzzle → 25 → neu geladen: 25', () async {
      final datei = dbDatei();
      final store0 = DriftProgressStore.datei(datei);
      await store0.speichern(
        const ProgressState(
          xp: 24,
          muenzen: 33,
          duellLiga: 1,
          lernstand: Lernstand(klasse: 2),
        ),
      );
      await store0.schliessen();

      final store1 = DriftProgressStore.datei(datei);
      final controller1 = await ProgressController.ladenAusStore(store1);
      expect(controller1.xp, 24, reason: 'Gespeicherter Stand');

      controller1.onPuzzleSolved();
      await controller1.ausstehendeSpeicherungen;
      expect(controller1.xp, 25);
      expect(controller1.muenzen, 33, reason: 'Beutel bleibt');
      expect(controller1.duellLiga, 1, reason: 'Liga bleibt');
      expect(controller1.klasse, 2, reason: 'Klasse bleibt');
      controller1.dispose();
      await store1.schliessen();

      final store2 = DriftProgressStore.datei(datei);
      addTearDown(store2.schliessen);
      final controller2 = await ProgressController.ladenAusStore(store2);
      addTearDown(controller2.dispose);

      expect(controller2.xp, 25, reason: 'Stern-Zähler nach Neuladen');
      expect(controller2.solvedPuzzles, 1);
      expect(controller2.muenzen, 33);
      expect(controller2.duellLiga, 1);
      expect(controller2.klasse, 2);
    });
  });
}
