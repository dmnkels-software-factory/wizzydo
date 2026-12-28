import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';

void main() {
  group('ProgressController – Schreiben des Fortschritts', () {
    test('startet mit leerem Stickerbuch', () {
      final controller = ProgressController();

      expect(controller.state, equals(const ProgressState()));
      expect(controller.solvedPuzzles, 0);
      expect(controller.bookComplete, isFalse);
      expect(controller.currentStickerIndex, 0);
      expect(controller.partsOfCurrent, 0);
      expect(controller.completedStickers, 0);
    });

    test('onPuzzleSolved zählt hoch und benachrichtigt genau einmal', () {
      final controller = ProgressController();
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.onPuzzleSolved();

      expect(controller.solvedPuzzles, 1);
      expect(controller.partsOfCurrent, 1);
      expect(notifications, 1);

      controller.onPuzzleSolved();

      expect(controller.solvedPuzzles, 2);
      expect(notifications, 2);
    });

    test('drei Lösungen: Sticker komplett, nächster beginnt mit 0 Teilen', () {
      final controller = ProgressController();

      for (var i = 0; i < 3; i++) {
        controller.onPuzzleSolved();
      }

      expect(controller.completedStickers, 1);
      expect(controller.currentStickerIndex, 1);
      expect(controller.partsOfCurrent, 0);
      expect(controller.partsOfSticker(0), 3);
      expect(controller.partsOfSticker(1), 0);
    });

    test('15 Lösungen: Buch voll, Weiterleitungen stimmen', () {
      final controller = ProgressController();

      for (var i = 0; i < 15; i++) {
        controller.onPuzzleSolved();
      }

      expect(controller.bookComplete, isTrue);
      expect(controller.completedStickers, 5);
      expect(controller.state.solvedPuzzles, 15);
    });

    test('bei vollem Buch: keine Vergabe und keine Benachrichtigung mehr', () {
      final controller = ProgressController();
      for (var i = 0; i < 15; i++) {
        controller.onPuzzleSolved();
      }
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.onPuzzleSolved();
      controller.onPuzzleSolved();

      expect(controller.solvedPuzzles, 15);
      expect(notifications, 0);
    });

    test('resetAll leert das Buch und benachrichtigt', () {
      final controller = ProgressController();
      for (var i = 0; i < 14; i++) {
        controller.onPuzzleSolved();
      }
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.resetAll();

      expect(controller.solvedPuzzles, 0);
      expect(controller.state, equals(const ProgressState()));
      expect(notifications, 1);
    });

    test('resetAll ohne Fortschritt benachrichtigt nicht', () {
      final controller = ProgressController();
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.resetAll();

      expect(controller.solvedPuzzles, 0);
      expect(notifications, 0);
    });

    test('übernimmt einen Startzustand (z. B. für Tests der UI)', () {
      final controller = ProgressController(
        initialState: const ProgressState(solvedPuzzles: 7),
      );

      expect(controller.solvedPuzzles, 7);
      expect(controller.currentStickerIndex, 2);
      expect(controller.partsOfCurrent, 1);
    });
  });

  group('ProgressController – Blitz-Rechen-Duell (N12-3)', () {
    test('onDuellRundeAbgeschlossen schreibt Sieg, XP und Aufstieg', () {
      final controller = ProgressController(initialState: const ProgressState(
        duellSiege: 2,
      ));
      var notifications = 0;
      controller.addListener(() => notifications++);

      expect(controller.duellLigaWert, DuellLiga.holz);
      controller.onDuellRundeAbgeschlossen(sieg: true);

      expect(controller.duellSiege, 0, reason: 'Aufstieg: Zähler von vorn');
      expect(controller.duellLiga, 1);
      expect(controller.duellLigaWert, DuellLiga.bronze);
      expect(controller.duellUrkunden, 1);
      expect(controller.xp, 3);
      expect(notifications, 1);
    });

    test('Niederlage benachrichtigt nicht (keine Änderung, keine Strafe)',
        () {
      final controller = ProgressController();
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.onDuellRundeAbgeschlossen(sieg: false);

      expect(controller.duellSiege, 0);
      expect(controller.xp, 0);
      expect(notifications, 0);
    });
  });
}
