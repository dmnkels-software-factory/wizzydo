import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/progress/progress_state.dart';

/// Löst [n] Puzzles nacheinander und gibt den resultierenden Zustand zurück.
ProgressState solve(int n, [ProgressState start = const ProgressState()]) {
  var state = start;
  for (var i = 0; i < n; i++) {
    state = state.registerSolvedPuzzle();
  }
  return state;
}

void main() {
  group('ProgressState – Belohnungskreislauf (Anforderungen 5–6)', () {
    test('0 Lösungen: leeres Buch, Sticker 1 ist aktuell', () {
      const state = ProgressState();

      expect(state.solvedPuzzles, 0);
      expect(state.bookComplete, isFalse);
      expect(state.currentStickerIndex, 0);
      expect(state.partsOfCurrent, 0);
      expect(state.completedStickers, 0);
    });

    test('1 Lösung schaltet genau 1 Teil frei', () {
      final state = solve(1);

      expect(state.solvedPuzzles, 1);
      expect(state.currentStickerIndex, 0);
      expect(state.partsOfCurrent, 1);
      expect(state.completedStickers, 0);
      expect(state.bookComplete, isFalse);
    });

    test('2 Lösungen: 2/3 Teile, Sticker noch nicht komplett', () {
      final state = solve(2);

      expect(state.currentStickerIndex, 0);
      expect(state.partsOfCurrent, 2);
      expect(state.completedStickers, 0);
    });

    test('3 Lösungen: Sticker 1 komplett, danach Sticker 2 mit 0 Teilen', () {
      final state = solve(3);

      expect(state.solvedPuzzles, 3);
      expect(state.completedStickers, 1);
      expect(state.currentStickerIndex, 1);
      expect(state.partsOfCurrent, 0);
      expect(state.bookComplete, isFalse);
    });

    test('14 Lösungen: Sticker 5 mit 2/3 Teilen, Buch noch nicht voll', () {
      final state = solve(14);

      expect(state.solvedPuzzles, 14);
      expect(state.completedStickers, 4);
      expect(state.currentStickerIndex, 4);
      expect(state.partsOfCurrent, 2);
      expect(state.bookComplete, isFalse);
    });

    test('15 Lösungen: Buch ist voll', () {
      final state = solve(15);

      expect(state.solvedPuzzles, 15);
      expect(state.bookComplete, isTrue);
      expect(state.completedStickers, 5);
      expect(state.currentStickerIndex, 4);
      expect(state.partsOfCurrent, 3);
    });

    test('16. Aufruf klemmt bei 15: keine Vergabe mehr', () {
      final full = solve(15);
      final overflow = full.registerSolvedPuzzle();

      expect(overflow.solvedPuzzles, 15);
      expect(overflow, equals(full));
      expect(solve(16), equals(solve(15)));
    });

    test(
      'registerSolvedPuzzle ist unveränderlich: neuer Zustand, alter bleibt',
      () {
        const before = ProgressState();
        final after = before.registerSolvedPuzzle();

        expect(identical(before, after), isFalse);
        expect(before.solvedPuzzles, 0);
        expect(after.solvedPuzzles, 1);
      },
    );

    test('reset() leert das Buch aus jedem Zustand', () {
      expect(solve(7).reset().solvedPuzzles, 0);
      expect(solve(15).reset(), equals(const ProgressState()));
    });
  });

  group('ProgressState – Slot-Zustände fürs Stickerbuch (Anforderung 7)', () {
    test('Bei 7 Lösungen: 2 Sticker komplett, aktueller zu 1/3, Rest zu', () {
      final state = solve(7);

      expect(
        List<int>.generate(ProgressState.stickerCount, state.partsOfSticker),
        equals(<int>[3, 3, 1, 0, 0]),
      );
    });

    test('Bei vollem Buch haben alle 5 Slots 3 Teile', () {
      final state = solve(15);

      for (var i = 0; i < ProgressState.stickerCount; i++) {
        expect(state.partsOfSticker(i), 3, reason: 'Slot $i');
      }
    });

    test('Ungültige Slot-Indizes werfen', () {
      const state = ProgressState();

      expect(() => state.partsOfSticker(-1), throwsA(isA<AssertionError>()));
      expect(() => state.partsOfSticker(5), throwsA(isA<AssertionError>()));
    });
  });

  group('ProgressState – Konstanten und Wertsemantik', () {
    test('Konstanten entsprechen der Spezifikation (3 Teile, 5 Sticker, 15 Puzzles)', () {
      expect(ProgressState.partsPerSticker, 3);
      expect(ProgressState.stickerCount, 5);
      expect(ProgressState.totalPuzzles, 15);
    });

    test('Zustände mit gleicher Lösungszahl sind gleich', () {
      // Issue 5: Je gelöstem Puzzle 1 Stern (xp) – 4 Lösungen: 4 Sterne.
      expect(solve(4), equals(const ProgressState(solvedPuzzles: 4, xp: 4)));
      expect(
        solve(4).hashCode,
        equals(const ProgressState(solvedPuzzles: 4, xp: 4).hashCode),
      );
      expect(solve(4), isNot(equals(solve(5))));
    });

    test(
      'Jede Lösung gibt genau 1 Stern (xp), wie die Belohnung „+1“ sagt',
      () {
        expect(solve(1).xp, 1);
        expect(solve(3).xp, 3);
        expect(solve(15).xp, 15);
        expect(solve(16).xp, 15, reason: 'Bei vollem Buch gibt es nichts mehr');
        expect(
          const ProgressState(xp: 9).registerSolvedPuzzle().xp,
          10,
          reason: 'Bereits gesammelte Sterne bleiben und zählen +1',
        );
      },
    );
  });

  group('ProgressState – Blitz-Rechen-Duell (N12-3)', () {
    test('Start: Holz-Liga, keine Siege, keine Urkunden', () {
      const state = ProgressState();

      expect(state.duellSiege, 0);
      expect(state.duellLiga, 0);
      expect(state.duellLigaWert, DuellLiga.holz);
      expect(state.duellUrkunden, 0);
    });

    test('Niederlage ändert nichts (keine Bestrafungs-Mechanik)', () {
      const state = ProgressState();

      expect(state.belohneDuellRunde(sieg: false), same(state));
    });

    test('Sieg: 3 XP und ein Sieg für die Liga', () {
      final state = const ProgressState().belohneDuellRunde(sieg: true);

      expect(state.xp, ProgressState.duellXpFuerSieg);
      expect(state.duellSiege, 1);
      expect(state.duellLiga, 0, reason: 'Noch kein Aufstieg');
      expect(state.duellUrkunden, 0);
    });

    test('Dritter Sieg: Aufstieg mit Urkunde, Zähler von vorn', () {
      var state = const ProgressState();
      for (var i = 0; i < 3; i++) {
        state = state.belohneDuellRunde(sieg: true);
      }

      expect(state.duellSiege, 0, reason: 'Nach dem Aufstieg wird neu gezählt');
      expect(state.duellLiga, 1);
      expect(state.duellLigaWert, DuellLiga.bronze);
      expect(state.duellUrkunden, 1, reason: 'Holz-Urkunde ist frei');
      expect(state.xp, 9, reason: '3 Siege × 3 XP');
    });

    test('Bis Gold: vier Urkunden, Gold-Liga bleibt', () {
      var state = const ProgressState();
      for (var i = 0; i < 9; i++) {
        state = state.belohneDuellRunde(sieg: true);
      }

      expect(state.duellLigaWert, DuellLiga.gold);
      expect(state.duellUrkunden, 3, reason: 'Silber-Urkunde nach 9 Siegen');

      // Gold-Liga: dritter Sieg gibt die Gold-Urkunde, Liga bleibt Gold.
      state = state.belohneDuellRunde(sieg: true);
      state = state.belohneDuellRunde(sieg: true);
      state = state.belohneDuellRunde(sieg: true);
      expect(state.duellLigaWert, DuellLiga.gold);
      expect(state.duellUrkunden, 4);
      expect(state.duellSiege, 0);

      // Danach bleibt alles gedeckelt (keine fünfte Urkunde).
      for (var i = 0; i < 3; i++) {
        state = state.belohneDuellRunde(sieg: true);
      }
      expect(state.duellUrkunden, 4);
      expect(state.duellLigaWert, DuellLiga.gold);
    });

    test('Liga-Fortschritt koppelt nicht an Stickerbuch oder Münzen', () {
      final state = const ProgressState().belohneDuellRunde(sieg: true);

      expect(state.solvedPuzzles, 0);
      expect(state.muenzen, ProgressState.startMuenzen);
      expect(state.schatzSticker, 0);
      expect(state.marktSticker, 0);
    });

    test('Zurücksetzen leert auch die Duell-Progression', () {
      var state = const ProgressState();
      for (var i = 0; i < 4; i++) {
        state = state.belohneDuellRunde(sieg: true);
      }
      expect(state.duellUrkunden, 1);

      expect(state.reset().duellSiege, 0);
      expect(state.reset().duellLiga, 0);
      expect(state.reset().duellUrkunden, 0);
    });
  });
}
