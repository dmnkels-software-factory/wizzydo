import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';

import 'fortschritt_helfer.dart';

/// AP1 – Puzzle lösen ohne Fortschrittsverlust: `registerSolvedPuzzle` ändert
/// nur `solvedPuzzles` (und den daraus abhängigen Sticker-Fortschritt) sowie
/// `xp` – seit Issue 5 genau +1 Stern je Puzzle, wie die Belohnung „+1“
/// verspricht. Münzen, Liga, Urkunden, Schatz- und Markt-Sticker sowie die
/// Klasse bleiben. Der Ablauf „Mathe-Belohnungen sammeln, dann ein Puzzle
/// lösen“ entspricht dem Abnahmetest auf Logikebene.
void main() {
  group('ProgressState – Puzzle lösen ohne Fortschrittsverlust (AP1)', () {
    test('registerSolvedPuzzle ändert nur solvedPuzzles und xp (+1), alles andere bleibt', () {
      final nach = vollerStand.registerSolvedPuzzle();

      expectErhalten(vollerStand, nach, geaendert: {'solvedPuzzles', 'xp'});
      expect(nach.solvedPuzzles, 5);
      expect(nach.xp, 38, reason: 'Genau 1 Stern dazu (Issue 5)');
      expect(nach.muenzen, 41);
      expect(nach.duellLiga, 2);
      expect(nach.duellLigaWert, DuellLiga.silber);
      expect(nach.duellSiege, 1);
      expect(nach.duellUrkunden, 2);
      expect(nach.schatzSticker, 2);
      expect(nach.marktSticker, 3);
      expect(nach.klasse, 3);
      expect(nach.lernstand, equals(vollerStand.lernstand));
    });

    test(
      'der direkt abhängige Sticker-Fortschritt rückt mit dem Teil weiter',
      () {
        final nach = vollerStand.registerSolvedPuzzle();

        expect(vollerStand.currentStickerIndex, 1);
        expect(nach.currentStickerIndex, 1);
        expect(vollerStand.partsOfCurrent, 1);
        expect(nach.partsOfCurrent, 2);
        expect(nach.completedStickers, vollerStand.completedStickers);
        expect(nach.bookComplete, isFalse);
      },
    );

    test(
      'mehrere Puzzles nacheinander: auch der dritte Zustand bleibt voll',
      () {
        var stand = vollerStand;
        for (var i = 0; i < 3; i++) {
          final vorher = stand;
          stand = stand.registerSolvedPuzzle();
          expectErhalten(vorher, stand, geaendert: {'solvedPuzzles', 'xp'});
        }

        expect(stand.solvedPuzzles, 7);
        expect(stand.xp, 40, reason: 'Drei Puzzles: 3 × 1 Stern dazu');
        expect(stand.muenzen, 41);
        expect(stand.duellUrkunden, 2);
        expect(stand.klasse, 3);
      },
    );

    test('bei vollem Buch bleibt auch der volle Zustand unverändert', () {
      final voll = vollerStand.copyWith(
        solvedPuzzles: ProgressState.totalPuzzles,
      );

      final nach = voll.registerSolvedPuzzle();

      expect(nach, same(voll));
      expectErhalten(voll, nach, geaendert: {});
    });

    test('copyWith ohne Argumente liefert einen gleichen Zustand', () {
      final kopie = vollerStand.copyWith();

      expect(kopie, equals(vollerStand));
      expect(kopie.hashCode, equals(vollerStand.hashCode));
      expectErhalten(vollerStand, kopie, geaendert: {});
    });
  });

  group('Mathe-Belohnungen sammeln, dann ein Puzzle lösen', () {
    test('die Sammlung liefert Liga, Sticker und Klasse', () {
      final stand = sammleMatheBelohnungen();

      expect(stand.solvedPuzzles, 0);
      expect(stand.xp, 22, reason: '3 Duell-Siege × 3 + 8 + 5');
      expect(stand.muenzen, ProgressState.startMuenzen + 7);
      expect(stand.duellLigaWert, DuellLiga.bronze);
      expect(stand.duellSiege, 0);
      expect(stand.duellUrkunden, 1);
      expect(stand.schatzSticker, 1);
      expect(stand.marktSticker, 1);
      expect(stand.klasse, 2);
    });

    test('nach dem Puzzle sind alle gesammelten Werte erhalten', () {
      final gesammelt = sammleMatheBelohnungen();

      final nach = gesammelt.registerSolvedPuzzle();

      expectErhalten(gesammelt, nach, geaendert: {'solvedPuzzles', 'xp'});
      expect(nach.solvedPuzzles, 1);
      expect(nach.xp, gesammelt.xp + 1, reason: 'Ein Stern für das Puzzle');
      expect(nach.muenzen, gesammelt.muenzen);
      expect(nach.duellLiga, gesammelt.duellLiga);
      expect(nach.duellUrkunden, gesammelt.duellUrkunden);
      expect(nach.schatzSticker, gesammelt.schatzSticker);
      expect(nach.marktSticker, gesammelt.marktSticker);
      expect(nach.klasse, gesammelt.klasse);
      expect(nach.lernstand, equals(gesammelt.lernstand));
    });

    test('über den Controller (der Weg der UI) bleibt alles erhalten', () {
      final gesammelt = sammleMatheBelohnungen();
      final controller = ProgressController(initialState: gesammelt);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.onPuzzleSolved();

      expect(notifications, 1);
      expectErhalten(
        gesammelt,
        controller.state,
        geaendert: {'solvedPuzzles', 'xp'},
      );
      expect(controller.solvedPuzzles, 1);
      expect(controller.partsOfCurrent, 1);
      expect(
        controller.xp,
        23,
        reason: '22 gesammelte + 1 Stern für das Puzzle',
      );
      expect(controller.muenzen, ProgressState.startMuenzen + 7);
      expect(controller.duellLigaWert, DuellLiga.bronze);
      expect(controller.duellUrkunden, 1);
      expect(controller.schatzSticker, 1);
      expect(controller.marktSticker, 1);
      expect(controller.klasse, 2);
    });
  });

  group('Helfer expectErhalten', () {
    test(
      'erkennt das alte Fehler-Muster: direkter Konstruktor verwirft alles',
      () {
        // So sah registerSolvedPuzzle vor dem Fix aus: Der Konstruktor bekommt
        // nur solvedPuzzles, alle anderen Felder fallen auf die Startwerte.
        final fehlerhaft = ProgressState(
          solvedPuzzles: vollerStand.solvedPuzzles + 1,
        );

        expect(
          verloreneFelder(
            vollerStand,
            fehlerhaft,
            geaendert: {'solvedPuzzles'},
          ),
          equals(fortschrittsFelder.keys.where((f) => f != 'solvedPuzzles')),
        );
      },
    );

    test('der fixe Übergang verliert nichts', () {
      expect(
        verloreneFelder(
          vollerStand,
          vollerStand.registerSolvedPuzzle(),
          geaendert: {'solvedPuzzles', 'xp'},
        ),
        isEmpty,
      );
    });

    test('meldet nur veränderte Felder, die nicht als geändert gelten', () {
      final nach = vollerStand.copyWith(xp: 50, muenzen: 60);

      expect(verloreneFelder(vollerStand, nach, geaendert: {'xp'}), <String>[
        'muenzen',
      ]);
      expect(
        verloreneFelder(vollerStand, nach, geaendert: {'xp', 'muenzen'}),
        isEmpty,
      );
    });

    test('unbekannte Feldnamen in geaendert werfen', () {
      expect(
        () => verloreneFelder(vollerStand, vollerStand, geaendert: {'xp'}),
        returnsNormally,
      );
      expect(
        () => verloreneFelder(
          vollerStand,
          vollerStand,
          geaendert: {'solvedPuzzle'},
        ),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
