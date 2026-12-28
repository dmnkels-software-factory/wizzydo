import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_repository.dart';

/// N1 – Lösungserkennung und Rundenphase auf Ursachenebene.
///
/// Die Erkennung ist ein reiner, synchron prüfbarer Zähler (`placedCount`),
/// der nach **jeder** Platzierungs-Mutation geprüft wird – nicht mehr an
/// einzelne Platzierungspfade gekoppelt und ohne Countdown, der bei
/// pausiertem Game-Loop stehen bleiben kann (Ursachen a und c des
/// gemeldeten Fehlers „Puzzle fertig – nichts passiert“).
void main() {
  group('isBoardSolved (rein)', () {
    test('0 bis 8 platzierte Teile sind ungelöst', () {
      for (var count = 0; count < PuzzleRepository.piecesPerPuzzle; count++) {
        expect(
          isBoardSolved(count),
          isFalse,
          reason: '$count Teile dürfen nicht als gelöst gelten',
        );
      }
    });

    test('9 (und mehr) platzierte Teile sind gelöst', () {
      expect(isBoardSolved(PuzzleRepository.piecesPerPuzzle), isTrue);
      expect(isBoardSolved(PuzzleRepository.piecesPerPuzzle + 3), isTrue);
    });
  });

  group('PuzzleGame: placedCount-Invariante und Phase', () {
    Future<void> pumpGame(
      WidgetTester tester, {
      required PuzzleGame game,
    }) async {
      await tester.pumpWidget(GameWidget(game: game));
      await tester.pump(const Duration(milliseconds: 400));
    }

    PuzzleSpec specOf() => PuzzleRepository().all.first;

    Offset originOf(WidgetTester tester) =>
        (tester.renderObject(
          find.byWidgetPredicate((w) => w is GameWidget),
        ) as RenderBox).localToGlobal(Offset.zero);

    /// Echter Touch-Drag eines noch nicht platzierten Teils in sein Feld.
    Future<bool> dragUnplacedPiece(
      WidgetTester tester,
      PuzzleGame game, {
      Vector2? toSlotCenter,
    }) async {
      final piece = game.pieces.firstWhere((p) => !p.placed, orElse: () => game.pieces.first);
      if (piece.placed) return false;
      final target =
          toSlotCenter ?? game.slots[piece.pieceId].slotCenter;
      final origin = originOf(tester);
      final from = origin + piece.absoluteCenter.toOffset();
      final to = origin + target.toOffset();
      final gesture = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.moveBy(to - from);
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 80));
      return true;
    }

    testWidgets('Runde startet bei 0 platzierten Teilen in Phase playing', (
      tester,
    ) async {
      final game = PuzzleGame(onPuzzleSolved: (_) {});
      await pumpGame(tester, game: game);
      await game.loadPuzzle(specOf());
      await tester.pump(const Duration(milliseconds: 100));

      expect(game.phase.value, RoundPhase.playing);
      expect(game.placedCount, 0);
      expect(game.session, isNotNull);
    });

    testWidgets('jedes Einrasten zählt, danebenlegen nicht', (tester) async {
      final game = PuzzleGame(onPuzzleSolved: (_) {});
      await pumpGame(tester, game: game);
      await game.loadPuzzle(specOf());
      await tester.pump(const Duration(milliseconds: 100));

      // Richtiges Feld.
      expect(await dragUnplacedPiece(tester, game), isTrue);
      expect(game.placedCount, 1, reason: 'Richtig platziert zählt');
      expect(game.phase.value, RoundPhase.playing);

      // Daneben (mitten zwischen zwei Felder, weit außerhalb der Toleranz).
      final stray = game.slots.first.slotCenter +
          Vector2(PuzzleGame.boardMaxEdge, PuzzleGame.boardMaxEdge);
      final before = game.placedCount;
      final piece = game.pieces.firstWhere((p) => !p.placed);
      final origin = originOf(tester);
      final from = origin + piece.absoluteCenter.toOffset();
      final to = origin + stray.toOffset();
      final gesture = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.moveBy(to - from);
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 120));
      expect(game.placedCount, before, reason: 'Daneben zählt nicht');
      expect(piece.placed, isFalse);
      expect(game.phase.value, RoundPhase.playing);
    });

    testWidgets(
      '9. Teil: celebrating im selben Tick, Konfetti sofort, genau eine Meldung',
      (tester) async {
        var notifications = 0;
        Object? notifiedSpec;
        final game = PuzzleGame(
          onPuzzleSolved: (spec) {
            notifications++;
            notifiedSpec = spec;
          },
        );
        await pumpGame(tester, game: game);
        await game.loadPuzzle(specOf());
        await tester.pump(const Duration(milliseconds: 100));
        expect(game.confetti.activeParticleCount, 0);

        for (var i = 0; i < PuzzleRepository.piecesPerPuzzle; i++) {
          expect(await dragUnplacedPiece(tester, game), isTrue);
          if (i < PuzzleRepository.piecesPerPuzzle - 1) {
            expect(
              game.phase.value,
              RoundPhase.playing,
              reason: 'vor dem 9. Teil ist nichts gelöst',
            );
          }
        }

        // N1: Übergang und Erfolgsmoment passieren mit dem Einrasten selbst –
        // nicht erst nach Ablauf eines Countdowns.
        expect(game.phase.value, RoundPhase.celebrating);
        expect(game.placedCount, PuzzleRepository.piecesPerPuzzle);
        expect(
          game.confetti.activeParticleCount,
          greaterThan(0),
          reason: 'Konfetti muss sofort losgehen',
        );
        expect(notifications, 1, reason: 'genau eine Meldung pro Runde');
        expect(notifiedSpec, isNotNull);
      },
    );

    testWidgets(
      'nach celebrating feuert nichts nach (Guard über die Phase)',
      (tester) async {
        var notifications = 0;
        final game = PuzzleGame(onPuzzleSolved: (_) => notifications++);
        await pumpGame(tester, game: game);
        await game.loadPuzzle(specOf());
        await tester.pump(const Duration(milliseconds: 100));

        game.debugCompletePuzzle();
        expect(notifications, 1);
        expect(game.phase.value, RoundPhase.celebrating);

        // Erneute Platzier-Versuche (auch über den Test-Pfad) dürfen die
        // Runde nicht erneut auslösen.
        game.debugCompletePuzzle();
        expect(notifications, 1, reason: 'kein zweiter Übergang pro Runde');
        expect(game.phase.value, RoundPhase.celebrating);
      },
    );

    testWidgets(
      'Drops ohne geladene Runde werden verschluckt: kein Teil platziert '
      '(Regeneration von Ursache a – still verworfene Platzierungen)',
      (tester) async {
        var notifications = 0;
        final game = PuzzleGame(onPuzzleSolved: (_) => notifications++);
        // Absichtlich OHNE loadPuzzle: exakt das Startfenster auf dem Gerät,
        // in dem das Motiv noch dekodiert wird (session == null).
        await pumpGame(tester, game: game);
        expect(game.session, isNull);
        expect(game.phase.value, RoundPhase.playing);

        expect(await dragUnplacedPiece(tester, game), isTrue);
        expect(
          game.placedCount,
          0,
          reason: 'ohne Runde darf kein Teil einrasten',
        );
        expect(game.phase.value, RoundPhase.playing);
        expect(notifications, 0);

        // Nach dem Laden ist die Runde unberührt spiel- und lösbar.
        await game.loadPuzzle(specOf());
        await tester.pump(const Duration(milliseconds: 100));
        expect(game.placedCount, 0);
        for (var i = 0; i < PuzzleRepository.piecesPerPuzzle; i++) {
          expect(await dragUnplacedPiece(tester, game), isTrue);
        }
        expect(game.phase.value, RoundPhase.celebrating);
        expect(notifications, 1);
      },
    );

    testWidgets('loadNextPuzzle resettet auf playing und zählt neu', (
      tester,
    ) async {
      var notifications = 0;
      final game = PuzzleGame(onPuzzleSolved: (_) => notifications++);
      await pumpGame(tester, game: game);
      await game.loadPuzzle(specOf());
      await tester.pump(const Duration(milliseconds: 100));

      game.debugCompletePuzzle();
      expect(game.phase.value, RoundPhase.celebrating);

      await game.loadNextPuzzle();
      await tester.pump(const Duration(milliseconds: 100));
      expect(game.phase.value, RoundPhase.playing);
      expect(game.placedCount, 0, reason: 'neue Runde startet leer');
      expect(game.session!.spec.id, specOf().id + 1, reason: 'nächstes Motiv');
      expect(game.session!.isSolved, isFalse);
      expect(notifications, 1, reason: 'Meldung bleibt genau eine');
    });

    testWidgets('awaitingNext bleibt löschbar: nächste Runde spielbar', (
      tester,
    ) async {
      final game = PuzzleGame(onPuzzleSolved: (_) {});
      await pumpGame(tester, game: game);
      await game.loadPuzzle(specOf());
      await tester.pump(const Duration(milliseconds: 100));

      game.debugCompletePuzzle();
      game.phase.value = RoundPhase.awaitingNext; // gesetzt vom Screen (N1)

      await game.loadNextPuzzle();
      await tester.pump(const Duration(milliseconds: 100));
      expect(game.phase.value, RoundPhase.playing);
    });

    testWidgets(
      'Brett-Hüpfer nach dem 9. Teil: Felder und Teile wachsen um ihre Mitte, '
      'die Feldmitten bleiben, danach liegt alles wieder auf 1,0',
      (tester) async {
        final game = PuzzleGame(onPuzzleSolved: (_) {});
        await pumpGame(tester, game: game);
        await game.loadPuzzle(specOf());
        await tester.pump(const Duration(milliseconds: 100));

        final mitten = {
          for (final slot in game.slots) slot.slotIndex: slot.slotCenter.clone(),
        };
        final ecken = {
          for (final slot in game.slots) slot.slotIndex: slot.position.clone(),
        };

        game.debugCompletePuzzle();
        expect(game.phase.value, RoundPhase.celebrating);

        // Der Hüpfer beginnt erst nach dem Snap-Bounce des letzten Teils
        // (250 ms) – vorher bleiben die Felder in Ruhe.
        await tester.pump(const Duration(milliseconds: 100));
        expect(game.slots.every((s) => s.scale.x == 1), isTrue);

        var gesehen = false;
        var groessterMassstab = 1.0;
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          final s = game.slots.first.scale.x;
          if (s <= 1) continue;
          gesehen = true;
          groessterMassstab = math.max(groessterMassstab, s);
          for (final slot in game.slots) {
            expect(slot.scale.x, closeTo(s, 1e-9), reason: 'Felder hüpfen gemeinsam');
            expect(slot.scale.y, closeTo(s, 1e-9));
            // Visuelle Mitte (Ecke + skalierte halbe Kante) bleibt am Platz
            // (Vector2 rechnet in float32, daher Toleranz 1e-3).
            final mitte = slot.position + slot.size * (s / 2);
            expect(mitten[slot.slotIndex]!.x - mitte.x, closeTo(0, 1e-3));
            expect(mitten[slot.slotIndex]!.y - mitte.y, closeTo(0, 1e-3));
          }
          // Die eingelegten Teile hüpfen mit dem Brett (Snap-Bounce 220 ms ist
          // vor dem Hüpfer fertig).
          expect(
            game.pieces.every((p) => p.scale.x == s),
            isTrue,
            reason: 'Teile folgen dem Feld-Maßstab $s',
          );
        }
        expect(gesehen, isTrue, reason: 'Hüpfer muss innerhalb von 700 ms laufen');
        expect(groessterMassstab, lessThanOrEqualTo(1.05 + 1e-9));

        // Nach dem Hüpfer (400 ms) liegt alles wieder ruhig auf dem Platz.
        await tester.pump(const Duration(milliseconds: 600));
        for (final slot in game.slots) {
          expect(slot.scale.x, 1);
          expect(slot.position.x, closeTo(ecken[slot.slotIndex]!.x, 1e-9));
          expect(slot.position.y, closeTo(ecken[slot.slotIndex]!.y, 1e-9));
          expect(slot.slotCenter.x, closeTo(mitten[slot.slotIndex]!.x, 1e-9));
          expect(slot.slotCenter.y, closeTo(mitten[slot.slotIndex]!.y, 1e-9));
        }
        expect(game.pieces.every((p) => p.scale.x == 1), isTrue);
      },
    );
  });
}
