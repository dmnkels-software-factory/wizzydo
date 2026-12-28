import 'package:flutter/widgets.dart' show Image, Semantics;
import 'package:flutter_test/flutter_test.dart';

import 'package:lernolino/screens/puzzle/motive_cache.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/stickerbuch/stickerbuch_screen.dart';

import 'abnahme_helfer.dart';

/// Abnahme des Gerätemangels „Puzzleteile lassen sich nicht ablegen“ (Owner,
/// 20.11., nach Sideload von Release 1.1.0-1 auf dem Pixel 7 Pro).
///
/// Der Mangel trat ausschließlich auf dem **echten Asset-Pfad** auf (rootBundle
/// + Dekodierung des PNG-Motivs): Die Runde lud nie, jedes Teil federte nach
/// dem Loslassen zurück – auch auf den richtigen Feldern. Die bisherigen
/// Abnahmetests konnten diesen Pfad nicht erreichen, weil der Test-Modus das
/// Motiv deterministisch selbst malt (`MotiveArt.paint`).
///
/// Diese Abnahme erzwingt den Geräte-Ablauf (`MotiveAssets.debugUseRealDecode`
/// → echte Dekodierung über rootBundle/Codec/LRU-Cache) und spielt ihn wie ein
/// Nutzer durch: App starten, Runde per echter Dekodierung laden lassen, Teile
/// ziehen – richtige Felder müssen einrasten, falsche weich zurückfedern – bis
/// zur Belohnung, „Weiter“ und der nächsten Runde, auch mehrfach in Folge.
void main() {
  testWidgets(
    'Echter Asset-Pfad (Gerätemangel 20.11.): App starten, Runde lädt per '
    'echter PNG-Dekodierung – richtige Felder rasten ein, falsche federn '
    'zurück, Belohnung „Super gemacht!“ (Teil 1 von 3) erscheint, „Weiter“ '
    'lädt die nächste Runde',
    (tester) async {
      stellePixelDarstellungEin(tester);
      // Geräte-Ablauf erzwingen: echtes Motiv-Asset dekodieren statt der
      // deterministischen Test-Malerei (genau der Pfad, der auf dem Pixel
      // 7 Pro hängenging).
      MotiveAssets.debugUseRealDecode = true;
      addTearDown(() => MotiveAssets.debugUseRealDecode = false);

      await starteApp(tester);
      await oeffnePuzzle(tester);
      final game = spielVon(tester);

      // Zustand „Runde noch nicht geladen“ (Dekodierung läuft noch, wie auf
      // dem Gerät direkt nach dem Öffnen des Puzzles): Die App muss sichtbar
      // reagieren – das Teil federt zurück, nichts bleibt stehen oder stürzt ab.
      expect(
        game.session,
        isNull,
        reason: 'Direkt nach dem Öffnen des Puzzles ist die Runde noch nicht geladen.',
      );
      await zieheTeilZuSlot(tester, game, 0, 0);
      expect(
        game.placedCount,
        0,
        reason:
            'Im Lade-Fenster darf kein Teil einrasten – es muss sichtbar '
            'zurück in die Ablage federn (kein Stillstehen).',
      );

      // Die echte Dekodierung trifft ein (auf dem Gerät nach wenigen
      // Millisekunden) – die Runde muss damit spielbar werden.
      await warteAufGeladeneRunde(tester, game, 1);
      expect(
        game.session,
        isNotNull,
        reason:
            'Nach der echten Asset-Dekodierung muss die Runde geladen sein '
            '(Kern des Gerätemangels: Runde lud nie, jedes Feld federte zurück).',
      );
      // Beweis für den echten Geräte-Pfad: Das Motiv liegt dekodiert im
      // LRU-Cache – die Test-Malerei berührt den Cache nie.
      expect(
        MotiveAssets.debugCache.get('assets/motives/motive_01.png'),
        isNotNull,
        reason: 'Motiv 1 muss über die echte Dekodierung in den Cache kommen.',
      );

      // Falsches Feld (ganz anderes Eck): weich zurückfedern, nicht einrasten.
      await zieheTeilZuSlot(tester, game, 0, 8);
      expect(
        game.placedCount,
        0,
        reason: 'Ein falsches Feld darf nie einrasten.',
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(game.pieces[0].isAnimating, isFalse);
      expect(
        game.pieces[0].position.x,
        closeTo(game.pieces[0].home.x, 1.0),
        reason: 'Fehlversuch muss in die Ablage zurückfedern.',
      );
      expect(
        game.pieces[0].position.y,
        closeTo(game.pieces[0].home.y, 1.0),
        reason: 'Fehlversuch muss in die Ablage zurückfedern.',
      );

      // Richtiges Feld: Das Teil rastet ein – genau das, was auf dem Gerät
      // nicht mehr funktionierte – mit sichtbarem Snap-Feedback (Sternchen).
      final konfettiVorher = game.confetti.activeParticleCount;
      await zieheTeilZuSlot(tester, game, 0, 0);
      expect(
        game.placedCount,
        1,
        reason:
            'Auf dem echten Asset-Pfad muss das richtige Teil einrasten '
            '(Gerätemangel: „auch auf den richtigen Feldern“ federte zurück).',
      );
      expect(
        game.confetti.activeParticleCount,
        greaterThan(konfettiVorher),
        reason: 'Beim Einrasten müssen Sternchen aufblitzen (sichtbares Feedback).',
      );

      // Rest der Runde per Touch lösen (Teil 0 sitzt bereits) →
      // Erfolgsmoment + Belohnungs-Overlay.
      final restliche = game.pieces.where((p) => !p.placed).toList();
      for (final piece in restliche) {
        await zieheTeilZuSlot(tester, game, piece.pieceId, piece.pieceId);
      }
      expect(game.placedCount, 9);
      expect(game.phase.value, RoundPhase.celebrating);
      expect(
        game.confetti.activeParticleCount,
        greaterThan(0),
        reason: 'Konfetti müssen mit dem 9. Teil starten.',
      );
      // Belohnung nach Entwurf 03_puzzle_geschafft (AP2): „Super gemacht!“
      // mit einem gefüllten Teile-Balken.
      await erwarteBelohnungsOverlay(
        tester,
        erwartetesTeil: 1,
        erwarteterTitel: 'Super gemacht!',
      );

      // „Weiter“ lädt das nächste Motiv über den echten Pfad – die neue Runde
      // ist sofort wieder spielbar.
      await tippeWeiter(tester);
      await warteAufGeladeneRunde(tester, game, 2);
      expect(game.session, isNotNull, reason: 'Zweite Runde muss geladen sein.');
      expect(game.session!.spec.id, 2, reason: '„Weiter“ lädt das nächste Motiv.');
      expect(game.placedCount, 0);
      expect(game.phase.value, RoundPhase.playing);
      expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);

      final zweites = game.pieces.firstWhere((p) => !p.placed);
      await zieheTeilZuSlot(tester, game, zweites.pieceId, zweites.pieceId);
      expect(
        game.placedCount,
        1,
        reason: 'Auch die zweite Runde muss auf dem echten Pfad einrasten.',
      );
    },
  );

  testWidgets(
    'Echter Asset-Pfad, wiederholtes Lösen: drei Runden in Folge – '
    'Erfolgsmoment und Belohnung kommen jedes Mal zuverlässig (dritter '
    'Teile-Balken = „Sticker komplett!“), danach beginnt der nächste Sticker',
    (tester) async {
      stellePixelDarstellungEin(tester);
      MotiveAssets.debugUseRealDecode = true;
      addTearDown(() => MotiveAssets.debugUseRealDecode = false);

      await starteApp(tester);
      await oeffnePuzzle(tester);
      final game = spielVon(tester);
      await warteAufGeladeneRunde(tester, game, 1);

      for (var runde = 1; runde <= 3; runde++) {
        expect(
          game.session,
          isNotNull,
          reason: 'Runde $runde muss über die echte Dekodierung geladen sein.',
        );
        await lostPuzzleDurchTouch(tester, game);

        expect(game.placedCount, 9, reason: 'Runde $runde gelöst');
        expect(
          game.phase.value,
          RoundPhase.celebrating,
          reason: 'Erfolgsmoment muss in Runde $runde zuverlässig kommen.',
        );
        expect(
          game.confetti.activeParticleCount,
          greaterThan(0),
          reason: 'Konfetti in Runde $runde',
        );

        // Titel immer „Super gemacht!“; „Sticker komplett!“ steht beim dritten
        // Teil unter den Teile-Balken (Entwurf 03_puzzle_geschafft).
        await erwarteBelohnungsOverlay(
          tester,
          erwartetesTeil: runde,
          erwarteterTitel: 'Super gemacht!',
        );
        expect(
          find.text('Sticker komplett!'),
          runde == 3 ? findsOneWidget : findsNothing,
          reason: '„Sticker komplett!“ nur beim dritten Teil (Runde $runde)',
        );
        await tippeWeiter(tester);
        await warteAufGeladeneRunde(tester, game, runde + 1);
      }

      // Nach 3 gelösten Puzzles ist Sticker 1 vollständig (Slot 0 im
      // 15-Slot-Welt-Stickerbuch, Issue #38 AP3), der nächste Sticker beginnt.
      expect(find.text('Sticker 2 · Teil 0 von 3'), findsOneWidget);
      await wechsleReiter(tester, 'Stickerbuch');
      expect(
        tester
            .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
            .properties
            .label,
        '1 von 15 Stickern',
      );
      expect(
        find.descendant(
          of: find.byKey(StickerbuchKeys.slot(0)),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
    },
  );
}

/// Lässt die echte Asset-Dekodierung wie auf dem Gerät ankommen und wartet,
/// bis die Runde [motiveId] geladen ist (realer Zeitverlauf über `runAsync`).
Future<void> warteAufGeladeneRunde(
  WidgetTester tester,
  PuzzleGame game,
  int motiveId,
) async {
  await tester.runAsync(() async {
    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while ((game.session == null || game.session!.spec.id != motiveId) &&
        DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
  });
  await tester.pump(const Duration(milliseconds: 120));
}
