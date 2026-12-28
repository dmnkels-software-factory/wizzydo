import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/screens/puzzle/puzzle_repository.dart';

void main() {
  group('PuzzleRepository', () {
    test('liefert genau 15 Motive mit eindeutigen IDs und Assets', () {
      final repository = PuzzleRepository();
      final specs = repository.all;

      expect(specs, hasLength(PuzzleRepository.motiveCount));
      expect(specs.map((s) => s.id).toSet(), hasLength(15));
      expect(specs.map((s) => s.asset).toSet(), hasLength(15));
      expect(specs.first.id, 1);
      expect(specs.last.id, 15);
    });

    test('specForPuzzleNumber ist 1-basiert und wiederholt round-robin', () {
      final repository = PuzzleRepository();

      expect(repository.specForPuzzleNumber(1).id, 1);
      expect(repository.specForPuzzleNumber(15).id, 15);
      // Nach dem 15. Puzzle geht es mit Motiv 1 weiter (keine Belohnung mehr,
      // Anforderung 6 – das Puzzeln darf aber weitergehen).
      expect(repository.specForPuzzleNumber(16).id, 1);
      expect(repository.specForPuzzleNumber(17).id, 2);
      expect(repository.specForPuzzleNumber(31).id, 1);
    });

    test('Ablage-Shuffle liefert alle 9 Teile genau einmal', () {
      for (var run = 0; run < 25; run++) {
        final order = PuzzleRepository.shuffledTrayOrder();
        expect(order, hasLength(PuzzleRepository.piecesPerPuzzle));
        expect(order.toSet(), equals(<int>{0, 1, 2, 3, 4, 5, 6, 7, 8}));
      }
    });

    test('Ablage-Shuffle ist nie die sortierte Folge', () {
      for (var run = 0; run < 25; run++) {
        final order = PuzzleRepository.shuffledTrayOrder();
        expect(order, isNot(equals(<int>[0, 1, 2, 3, 4, 5, 6, 7, 8])));
      }
    });

    test('Ablage-Shuffle ist mit festem Random deterministisch', () {
      final a = PuzzleRepository.shuffledTrayOrder(Random(42));
      final b = PuzzleRepository.shuffledTrayOrder(Random(42));
      expect(a, equals(b));
    });
  });

  group('PuzzleSession (Lösungserkennung)', () {
    PuzzleSession sessionWithOrder(List<int> order) => PuzzleSession(
      spec: const PuzzleSpec(id: 1, asset: 'a', hueSeed: 1),
      trayOrder: order,
    );

    test('startet ungelöst mit 9 Teilen in der Ablage', () {
      final session = sessionWithOrder(<int>[8, 7, 6, 5, 4, 3, 2, 1, 0]);

      expect(session.isSolved, isFalse);
      expect(session.trayOrder, hasLength(9));
      expect(session.unplacedPieces, equals(session.trayOrder));
    });

    test('9 von 9 platzierten Teilen lösen das Puzzle (Anforderung 4)', () {
      final session = sessionWithOrder(<int>[3, 1, 0, 8, 5, 2, 7, 6, 4]);

      var placed = 0;
      for (final pieceId in session.trayOrder) {
        expect(session.isSolved, isFalse);
        expect(session.place(pieceId), isTrue);
        placed++;
        if (placed < 9) continue;
        expect(session.isSolved, isTrue);
      }
      expect(placed, 9);
      expect(session.unplacedPieces, isEmpty);
    });

    test('doppeltes Platzieren desselben Teils zählt nicht doppelt', () {
      final session = sessionWithOrder(<int>[0, 1, 2, 3, 4, 5, 6, 7, 8]);

      expect(session.place(4), isTrue);
      expect(session.place(4), isFalse);
      expect(session.isPlaced(4), isTrue);
      expect(session.isSolved, isFalse);
    });

    test('ungültige trayOrder und pieceIds werden abgelehnt', () {
      expect(
        () => sessionWithOrder(<int>[0, 1, 2, 3, 4, 5, 6, 7]),
        throwsA(isA<AssertionError>()),
      );
      final session = sessionWithOrder(<int>[0, 1, 2, 3, 4, 5, 6, 7, 8]);
      expect(() => session.place(9), throwsA(isA<RangeError>()));
      expect(() => session.place(-1), throwsA(isA<RangeError>()));
    });

    test('unplacedPieces folgt der Ablage-Reihenfolge', () {
      final session = sessionWithOrder(<int>[5, 2, 8, 0, 7, 1, 6, 4, 3]);

      session.place(2);
      session.place(0);

      expect(session.unplacedPieces, equals(<int>[5, 8, 7, 1, 6, 4, 3]));
    });
  });
}
