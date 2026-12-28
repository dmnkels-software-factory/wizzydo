import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_piece.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP8 (Issue 37 „Puzzle-Teil nur mit einem Finger ziehen“):
///
/// Akzeptanzkriterien der Spezifikation (Abschnitt 4, Nr. 19 und 20):
/// 19. „Ein Puzzle-Teil lässt sich nicht mit zwei Fingern doppelt bewegen.“
/// 20. „Das Teil wird beim Loslassen des ersten Fingers nicht abgelegt,
///      solange der zweite Finger noch aufliegt.“
///
/// Alle Tests starten die echte App-Wurzel (`LernolinoApp` aus `main.dart`) in
/// den Tablet-Zielgrößen (Fire HD 10: 600×960 dp, Lenovo M10 Plus: 800×1280 dp),
/// öffnen das Puzzle wie ein Kind über die Home-Karte „Puzzeln“ und prüfen den
/// gesamten Ablauf über echte Multi-Touch-Gesten (`startGesture`, `moveBy`,
/// `up`, `cancel`), Ton-Rückmeldungen (`AudioService`), sichtbare UI-Zustände
/// (Fortschritts-Karte, Belohnungs-Overlay, Home-Zähler) und Bildschirmfotos.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Startet die echte App-Wurzel in [groesse] mit aufzeichnendem Sound-Backend
  /// und öffnet das Puzzle über die Home-Karte „Puzzeln“.
  Future<({PuzzleGame game, RecordingSoundBackend sound})>
  starteAppUndOeffnePuzzle(
    WidgetTester tester, {
    required Size groesse,
  }) async {
    stelleGroesseEin(tester, groesse);
    final sound = RecordingSoundBackend();
    await tester.pumpWidget(
      LernolinoApp(key: UniqueKey(), soundBackend: sound),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    await oeffnePuzzle(tester);
    await ladeBilder(tester);
    final game = spielVon(tester);
    expect(
      game.session,
      isNotNull,
      reason: 'Puzzle-Runde muss nach dem Öffnen geladen sein.',
    );
    sound.calls.clear();
    return (game: game, sound: sound);
  }

  Offset spielUrsprung(WidgetTester tester) {
    final box =
        tester.renderObject(find.byWidgetPredicate((w) => w is GameWidget))
            as RenderBox;
    return box.localToGlobal(Offset.zero);
  }

  Offset teilMitteGlobal(WidgetTester tester, PuzzlePiece teil) =>
      spielUrsprung(tester) + teil.absoluteCenter.toOffset();

  Offset slotMitteGlobal(WidgetTester tester, PuzzleGame game, int slotId) =>
      spielUrsprung(tester) + game.slots[slotId].slotCenter.toOffset();

  List<String> gespielteEffekte(RecordingSoundBackend sound) => sound.plays
      .map((call) => call.asset)
      .whereType<String>()
      .toList(growable: false);

  group(
    'AP8-19 (Issue 37) Ein Puzzle-Teil lässt sich nicht mit zwei Fingern doppelt bewegen',
    () {
      for (final (name, groesse) in geraete) {
        testWidgets(
          'AP8-19a ($name): Zwei Finger auf demselben Teil – gemeinsames, '
          'einseitiges und gegenläufiges Ziehen verschiebt nur einfach mit '
          'dem ersten Finger',
          (tester) async {
            final start = await starteAppUndOeffnePuzzle(
              tester,
              groesse: groesse,
            );
            final game = start.game;
            final sound = start.sound;
            final teil = game.pieces[4];
            final startPos = teil.position.clone();
            final mitte = teilMitteGlobal(tester, teil);

            // Zwei Finger fassen dasselbe Puzzle-Teil.
            final finger1 = await tester.startGesture(mitte);
            await tester.pump(const Duration(milliseconds: 30));
            final finger2 = await tester.startGesture(
              mitte + const Offset(10, 8),
            );
            await tester.pump(const Duration(milliseconds: 30));

            // 1. Beide Finger ziehen gemeinsam in dieselbe Richtung (zwei Schritte):
            // das Teil darf sich nicht um das Doppelte bewegen.
            const schrittA = Offset(24, -70);
            const schrittB = Offset(-16, -40);
            await finger1.moveBy(schrittA);
            await finger2.moveBy(schrittA);
            await tester.pump(const Duration(milliseconds: 30));
            await finger1.moveBy(schrittB);
            await finger2.moveBy(schrittB);
            await tester.pump(const Duration(milliseconds: 30));

            final erwartetNachGemeinsam =
                startPos +
                Vector2(schrittA.dx + schrittB.dx, schrittA.dy + schrittB.dy);
            expect(
              teil.position.x,
              closeTo(erwartetNachGemeinsam.x, 1.0),
              reason:
                  '$name: Bei gleichzeitigem Ziehen beider Finger darf sich das '
                  'Teil in X nur einfach (nicht doppelt) bewegen.',
            );
            expect(
              teil.position.y,
              closeTo(erwartetNachGemeinsam.y, 1.0),
              reason:
                  '$name: Bei gleichzeitigem Ziehen beider Finger darf sich das '
                  'Teil in Y nur einfach (nicht doppelt) bewegen.',
            );

            await bildschirmfoto(tester, 'ap8-puzzle-zwei-finger-ziehen-$name');

            // 2. Nur der zweite Finger bewegt sich quer über die Fläche:
            // das Teil bleibt an Ort und Stelle.
            await finger2.moveBy(const Offset(90, -110));
            await tester.pump(const Duration(milliseconds: 30));
            expect(
              teil.position.x,
              closeTo(erwartetNachGemeinsam.x, 1.0),
              reason: '$name: Der zweite Finger darf das Teil nicht verschieben.',
            );
            expect(
              teil.position.y,
              closeTo(erwartetNachGemeinsam.y, 1.0),
              reason: '$name: Der zweite Finger darf das Teil nicht verschieben.',
            );

            // 3. Gegenläufige Bewegung beider Finger: nur Finger 1 zählt.
            const delta1 = Offset(32, -38);
            const delta2 = Offset(-85, 95);
            await finger1.moveBy(delta1);
            await finger2.moveBy(delta2);
            await tester.pump(const Duration(milliseconds: 30));
            expect(
              teil.position.x,
              closeTo(erwartetNachGemeinsam.x + delta1.dx, 1.0),
              reason: '$name: Gegenläufige Bewegung des zweiten Fingers ignoriert.',
            );
            expect(
              teil.position.y,
              closeTo(erwartetNachGemeinsam.y + delta1.dy, 1.0),
              reason: '$name: Gegenläufige Bewegung des zweiten Fingers ignoriert.',
            );

            // 4. Finger 1 zieht das Teil ins Ziel-Feld; nach dem Loslassen
            // beider Finger rastet es sauber ein.
            final aktuell = teilMitteGlobal(tester, teil);
            final ziel = slotMitteGlobal(tester, game, 4);
            await finger1.moveBy(ziel - aktuell);
            await tester.pump(const Duration(milliseconds: 30));
            await finger2.up();
            await tester.pump(const Duration(milliseconds: 40));
            await finger1.up();
            await tester.pump(const Duration(milliseconds: 250));

            expect(teil.placed, isTrue);
            expect(game.placedCount, 1);
            expect(
              gespielteEffekte(sound),
              <String>[AudioService.snapAsset],
              reason: '$name: Nach dem Ablegen im Feld ertönt der Einrast-Ton.',
            );
            expect(tester.takeException(), isNull);
          },
        );
      }

      testWidgets(
        'AP8-19b: Zweiter und dritter Finger setzen mitten im Zug auf – '
        'nur der erste Finger führt, danach lässt sich das ganze Puzzle lösen',
        (tester) async {
          final start = await starteAppUndOeffnePuzzle(
            tester,
            groesse: grossGeraet,
          );
          final game = start.game;
          final teil = game.pieces[5];
          final startMitte = teilMitteGlobal(tester, teil);

          // Finger 1 zieht das Teil aus der Ablage an.
          final finger1 = await tester.startGesture(startMitte);
          await tester.pump(const Duration(milliseconds: 30));
          await finger1.moveBy(const Offset(-20, -110));
          await tester.pump(const Duration(milliseconds: 30));

          final posNachAnzug = teil.position.clone();
          final neueMitte = teilMitteGlobal(tester, teil);

          // Mitten im Zug legen Finger 2 und Finger 3 auf demselben Teil auf.
          final finger2 = await tester.startGesture(
            neueMitte + const Offset(8, -6),
          );
          final finger3 = await tester.startGesture(
            neueMitte + const Offset(-8, 6),
          );
          await tester.pump(const Duration(milliseconds: 30));

          // Finger 2 und 3 ziehen wild weg, Finger 1 bleibt stehen.
          await finger2.moveBy(const Offset(120, -90));
          await finger3.moveBy(const Offset(-95, 80));
          await tester.pump(const Duration(milliseconds: 30));
          expect(teil.position.x, closeTo(posNachAnzug.x, 1.0));
          expect(teil.position.y, closeTo(posNachAnzug.y, 1.0));

          // Finger 1 zieht das Teil gezielt ins richtige Feld, während Finger 2
          // und 3 ebenfalls mitziehen.
          final zielDelta = slotMitteGlobal(tester, game, 5) - neueMitte;
          await finger1.moveBy(zielDelta);
          await finger2.moveBy(zielDelta);
          await finger3.moveBy(zielDelta);
          await tester.pump(const Duration(milliseconds: 30));

          expect(
            teil.position.x,
            closeTo(game.slots[5].slotCenter.x, 1.5),
            reason: 'Trotz drei Fingern landet das Teil exakt am Ziel von Finger 1.',
          );
          expect(teil.position.y, closeTo(game.slots[5].slotCenter.y, 1.5));

          await finger3.up();
          await finger2.up();
          await finger1.up();
          await tester.pump(const Duration(milliseconds: 200));
          expect(teil.placed, isTrue);

          // Übrige 8 Teile lösen → Belohnung „Super gemacht!“ → „Weiter“.
          for (final rest in game.pieces.where((p) => !p.placed)) {
            await zieheTeilZuSlot(tester, game, rest.pieceId, rest.pieceId);
          }
          await erwarteBelohnungsOverlay(tester, erwartetesTeil: 1);
          await tippeWeiter(tester);
          expect(game.placedCount, 0);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'AP8-19c: Zwei verschiedene Teile bleiben gleichzeitig ziehbar; '
        'bereits platziertes Teil ignoriert Zwei-Finger-Zug',
        (tester) async {
          final start = await starteAppUndOeffnePuzzle(
            tester,
            groesse: grossGeraet,
          );
          final game = start.game;
          final sound = start.sound;
          final teilA = game.pieces[0];
          final teilB = game.pieces[8];
          final vonA = teilMitteGlobal(tester, teilA);
          final vonB = teilMitteGlobal(tester, teilB);
          final nachA = slotMitteGlobal(tester, game, 0);
          final nachB = slotMitteGlobal(tester, game, 8);

          // Zwei verschiedene Teile gleichzeitig mit je einem Finger ins Brett ziehen.
          final gA = await tester.startGesture(vonA);
          final gB = await tester.startGesture(vonB);
          await tester.pump(const Duration(milliseconds: 30));
          await gA.moveBy(nachA - vonA);
          await gB.moveBy(nachB - vonB);
          await tester.pump(const Duration(milliseconds: 30));

          await gA.up();
          await tester.pump(const Duration(milliseconds: 120));
          expect(teilA.placed, isTrue);
          expect(teilB.placed, isFalse);

          await gB.up();
          await tester.pump(const Duration(milliseconds: 250));
          expect(teilB.placed, isTrue);
          expect(game.placedCount, 2);

          // Bereits platziertes Teil A mit zwei Fingern anfassen und ziehen:
          // es bleibt im Feld, kein Ton.
          sound.calls.clear();
          final platzPos = teilA.position.clone();
          final p1 = await tester.startGesture(nachA);
          final p2 = await tester.startGesture(nachA + const Offset(6, 6));
          await tester.pump(const Duration(milliseconds: 30));
          await p1.moveBy(const Offset(80, 90));
          await p2.moveBy(const Offset(-50, 70));
          await tester.pump(const Duration(milliseconds: 30));
          await p1.up();
          await p2.up();
          await tester.pump(const Duration(milliseconds: 100));

          expect(teilA.position.x, closeTo(platzPos.x, 0.5));
          expect(teilA.position.y, closeTo(platzPos.y, 0.5));
          expect(gespielteEffekte(sound), isEmpty);
          expect(tester.takeException(), isNull);
        },
      );
    },
  );

  group(
    'AP8-20 (Issue 37) Das Teil wird beim Loslassen des ersten Fingers nicht abgelegt, solange der zweite Finger noch aufliegt',
    () {
      for (final (name, groesse) in geraete) {
        testWidgets(
          'AP8-20a ($name): Über dem Ziel-Feld legt Loslassen des ersten '
          'Fingers nicht ab – erst der zweite Finger legt ab (und Wegziehen '
          'nach dem ersten Loslassen verhindert das Einrasten)',
          (tester) async {
            final start = await starteAppUndOeffnePuzzle(
              tester,
              groesse: groesse,
            );
            final game = start.game;
            final sound = start.sound;

            // Teil 4 über sein Ziel-Feld ziehen und Finger 1 loslassen.
            final teil4 = game.pieces[4];
            final von4 = teilMitteGlobal(tester, teil4);
            final ziel4 = slotMitteGlobal(tester, game, 4);

            final f1 = await tester.startGesture(von4);
            await tester.pump(const Duration(milliseconds: 30));
            final f2 = await tester.startGesture(von4 + const Offset(10, 8));
            await tester.pump(const Duration(milliseconds: 30));

            await f1.moveBy(ziel4 - von4);
            await tester.pump(const Duration(milliseconds: 30));

            // Ersten Finger loslassen, während zweiter Finger noch aufliegt.
            await f1.up();
            await tester.pump(const Duration(milliseconds: 300));

            expect(
              teil4.placed,
              isFalse,
              reason:
                  '$name: Solange der zweite Finger aufliegt, darf das Teil '
                  'über dem Ziel-Feld nicht einrasten.',
            );
            expect(teil4.dragging, isTrue);
            expect(game.slots[4].occupied, isFalse);
            expect(game.placedCount, 0);
            expect(
              gespielteEffekte(sound),
              isEmpty,
              reason: '$name: Kein Einrast- oder Fehlton beim ersten Loslassen.',
            );
            expect(teil4.position.x, closeTo(game.slots[4].slotCenter.x, 1.5));
            expect(teil4.position.y, closeTo(game.slots[4].slotCenter.y, 1.5));

            await bildschirmfoto(
              tester,
              'ap8-puzzle-erster-finger-los-$name',
            );

            // Zweiten (letzten) Finger loslassen: jetzt rastet Teil 4 ein.
            await f2.up();
            await tester.pump(const Duration(milliseconds: 250));

            expect(teil4.placed, isTrue);
            expect(teil4.dragging, isFalse);
            expect(game.slots[4].occupied, isTrue);
            expect(game.placedCount, 1);
            expect(gespielteEffekte(sound), <String>[AudioService.snapAsset]);

            // Gegenprobe mit Teil 1: über Ziel-Feld ziehen, Finger 1 loslassen,
            // dann zieht Finger 2 das Teil vom Ziel-Feld weg und lässt erst
            // abseits los → es darf NICHT eingerastet sein, sondern federt
            // mit Fehlton in die Ablage zurück.
            sound.calls.clear();
            final teil1 = game.pieces[1];
            final von1 = teilMitteGlobal(tester, teil1);
            final ziel1 = slotMitteGlobal(tester, game, 1);

            final g1 = await tester.startGesture(von1);
            await tester.pump(const Duration(milliseconds: 30));
            final g2 = await tester.startGesture(von1 + const Offset(-8, 8));
            await tester.pump(const Duration(milliseconds: 30));

            await g1.moveBy(ziel1 - von1);
            await tester.pump(const Duration(milliseconds: 30));

            await g1.up();
            await tester.pump(const Duration(milliseconds: 120));
            expect(teil1.placed, isFalse);
            expect(gespielteEffekte(sound), isEmpty);

            // Finger 2 zieht es weg vom Ziel-Feld (zurück Richtung Ablage) und
            // lässt es abseits los.
            await g2.moveBy(const Offset(0, 260));
            await tester.pump(const Duration(milliseconds: 30));
            await g2.up();
            await tester.pump(const Duration(milliseconds: 450));

            expect(
              teil1.placed,
              isFalse,
              reason:
                  '$name: Da Finger 1 nicht abgelegt hat und Finger 2 es weg '
                  'gezogen hat, darf das Teil nicht im Ziel-Feld einrasten.',
            );
            expect(game.slots[1].occupied, isFalse);
            expect(game.placedCount, 1);
            expect(teil1.position.x, closeTo(teil1.home.x, 1.0));
            expect(teil1.position.y, closeTo(teil1.home.y, 1.0));
            expect(gespielteEffekte(sound), <String>[AudioService.wrongAsset]);
            expect(tester.takeException(), isNull);
          },
        );
      }

      testWidgets(
        'AP8-20b: Abseits des Ziel-Felds federt Loslassen des ersten Fingers '
        'nicht zurück – Umgreifen auf Finger 2 zieht ohne Sprung ins Feld; '
        'ebenso legt Loslassen des zweiten Fingers zuerst nicht ab',
        (tester) async {
          final start = await starteAppUndOeffnePuzzle(
            tester,
            groesse: grossGeraet,
          );
          final game = start.game;
          final sound = start.sound;

          // Teil 7 halbwegs aus der Ablage ziehen (deutlich abseits von Slot 7).
          final teil7 = game.pieces[7];
          final von7 = teilMitteGlobal(tester, teil7);
          final ziel7 = slotMitteGlobal(tester, game, 7);
          final halbweg = (ziel7 - von7) * 0.45;
          final restweg = (ziel7 - von7) - halbweg;

          final f1 = await tester.startGesture(von7);
          await tester.pump(const Duration(milliseconds: 30));
          await f1.moveBy(halbweg);
          await tester.pump(const Duration(milliseconds: 30));

          final uebergabePos = teil7.position.clone();
          final mitte7 = teilMitteGlobal(tester, teil7);
          final f2 = await tester.startGesture(mitte7 + const Offset(10, 6));
          await tester.pump(const Duration(milliseconds: 30));

          // Ersten Finger abseits loslassen: kein Zurückfedern, kein Sprung, kein Fehlton.
          await f1.up();
          await tester.pump(const Duration(milliseconds: 250));

          expect(teil7.dragging, isTrue);
          expect(teil7.placed, isFalse);
          expect(teil7.position.x, closeTo(uebergabePos.x, 1.0));
          expect(teil7.position.y, closeTo(uebergabePos.y, 1.0));
          expect(gespielteEffekte(sound), isEmpty);

          // Zweiter Finger übernimmt nahtlos und schiebt den Rest ins Feld.
          await f2.moveBy(restweg);
          await tester.pump(const Duration(milliseconds: 30));
          expect(teil7.position.x, closeTo(game.slots[7].slotCenter.x, 1.5));
          expect(teil7.position.y, closeTo(game.slots[7].slotCenter.y, 1.5));

          await f2.up();
          await tester.pump(const Duration(milliseconds: 250));
          expect(teil7.placed, isTrue);
          expect(gespielteEffekte(sound), <String>[AudioService.snapAsset]);

          // Umgekehrte Reihenfolge bei Teil 3: Finger 2 lässt zuerst los,
          // Finger 1 hält weiter – abgelegt wird erst beim Loslassen von Finger 1.
          sound.calls.clear();
          final teil3 = game.pieces[3];
          final von3 = teilMitteGlobal(tester, teil3);
          final ziel3 = slotMitteGlobal(tester, game, 3);

          final a1 = await tester.startGesture(von3);
          await tester.pump(const Duration(milliseconds: 30));
          final a2 = await tester.startGesture(von3 + const Offset(8, -8));
          await tester.pump(const Duration(milliseconds: 30));
          await a1.moveBy(ziel3 - von3);
          await tester.pump(const Duration(milliseconds: 30));

          await a2.up();
          await tester.pump(const Duration(milliseconds: 200));
          expect(teil3.dragging, isTrue);
          expect(teil3.placed, isFalse);
          expect(gespielteEffekte(sound), isEmpty);

          await a1.up();
          await tester.pump(const Duration(milliseconds: 250));
          expect(teil3.dragging, isFalse);
          expect(teil3.placed, isTrue);
          expect(gespielteEffekte(sound), <String>[AudioService.snapAsset]);
          expect(tester.takeException(), isNull);
        },
      );

      for (final (name, groesse) in geraete) {
        testWidgets(
          'AP8-20c ($name): End-to-End 9. Teil mit zwei Fingern – weder '
          'Lösung noch Belohnung beim ersten Loslassen; erst der zweite '
          'Finger löst das Puzzle, zeigt die Belohnung und zählt auf Home hoch',
          (tester) async {
            final start = await starteAppUndOeffnePuzzle(
              tester,
              groesse: groesse,
            );
            final game = start.game;
            final sound = start.sound;

            // Erste acht Teile normal einrasten.
            for (var i = 0; i < 8; i++) {
              await zieheTeilZuSlot(tester, game, i, i);
            }
            expect(game.placedCount, 8);
            expect(find.text('Super gemacht!'), findsNothing);
            sound.calls.clear();

            // Neuntes (letztes) Teil mit zwei Fingern über das letzte Feld ziehen.
            final letztes = game.pieces[8];
            final von = teilMitteGlobal(tester, letztes);
            final ziel = slotMitteGlobal(tester, game, 8);

            final f1 = await tester.startGesture(von);
            await tester.pump(const Duration(milliseconds: 30));
            final f2 = await tester.startGesture(von + const Offset(8, 8));
            await tester.pump(const Duration(milliseconds: 30));

            await f1.moveBy(ziel - von);
            await tester.pump(const Duration(milliseconds: 30));

            // Ersten Finger loslassen: 800 ms abwarten (> 600 ms Belohnungs-Timer).
            // Es darf weder eingerastet noch gelöst noch die Belohnung sichtbar sein.
            await f1.up();
            await tester.pump(const Duration(milliseconds: 800));

            expect(letztes.dragging, isTrue);
            expect(letztes.placed, isFalse);
            expect(game.placedCount, 8);
            expect(game.phase.value, RoundPhase.playing);
            expect(find.text('Super gemacht!'), findsNothing);
            expect(gespielteEffekte(sound), isEmpty);

            // Zweiten (letzten) Finger loslassen: 9. Teil rastet ein,
            // Erfolgsklang ertönt, Belohnung erscheint.
            await f2.up();
            await tester.pump(const Duration(milliseconds: 80));

            expect(letztes.placed, isTrue);
            expect(game.placedCount, 9);
            expect(game.phase.value, RoundPhase.celebrating);
            expect(
              gespielteEffekte(sound),
              containsAllInOrder(<String>[
                AudioService.snapAsset,
                AudioService.solvedAsset,
              ]),
            );

            await erwarteBelohnungsOverlay(tester, erwartetesTeil: 1);
            await ladeBilder(tester);
            await bildschirmfoto(tester, 'ap8-puzzle-belohnung-$name');

            // „Weiter“ startet die nächste Runde; zurück über „Spielen“ zum Home
            // zeigt den gespeicherten Fortschritt („1 / 15“ auf der Puzzle-Karte).
            await tippeWeiter(tester);
            expect(game.placedCount, 0);
            expect(find.text('Super gemacht!'), findsNothing);

            await tester.tap(find.byKey(navSpielen));
            await tester.pump(const Duration(milliseconds: 400));
            erwarteHomeScreen(tester);
            expect(
              find.descendant(
                of: find.byKey(homePuzzle),
                matching: find.text('1 / 15'),
              ),
              findsOneWidget,
              reason: '$name: Home-Karte zeigt das gelöste Puzzle (1 / 15).',
            );
            expect(tester.takeException(), isNull);
          },
        );
      }

      testWidgets(
        'AP8-20d: Drei Finger sowie Abbruch (cancel) des ersten Fingers '
        'legen nicht ab; Abbruch des letzten Fingers federt ohne Drop zurück',
        (tester) async {
          final start = await starteAppUndOeffnePuzzle(
            tester,
            groesse: grossGeraet,
          );
          final game = start.game;
          final sound = start.sound;

          // Drei Finger auf Teil 2 über dem Ziel-Feld:
          // Abbruch von Finger 1 und Loslassen von Finger 2 legen nicht ab;
          // erst Finger 3 rastet ein.
          final teil2 = game.pieces[2];
          final von2 = teilMitteGlobal(tester, teil2);
          final ziel2 = slotMitteGlobal(tester, game, 2);

          final f1 = await tester.startGesture(von2);
          final f2 = await tester.startGesture(von2 + const Offset(8, 0));
          final f3 = await tester.startGesture(von2 + const Offset(-8, 0));
          await tester.pump(const Duration(milliseconds: 30));

          await f1.moveBy(ziel2 - von2);
          await tester.pump(const Duration(milliseconds: 30));

          await f1.cancel();
          await tester.pump(const Duration(milliseconds: 120));
          expect(teil2.dragging, isTrue);
          expect(teil2.placed, isFalse);
          expect(gespielteEffekte(sound), isEmpty);

          await f2.up();
          await tester.pump(const Duration(milliseconds: 120));
          expect(teil2.dragging, isTrue);
          expect(teil2.placed, isFalse);
          expect(gespielteEffekte(sound), isEmpty);

          await f3.up();
          await tester.pump(const Duration(milliseconds: 250));
          expect(teil2.dragging, isFalse);
          expect(teil2.placed, isTrue);
          expect(gespielteEffekte(sound), <String>[AudioService.snapAsset]);

          // Abbruch (cancel) des letzten Fingers über Ziel-Feld 6:
          // darf NICHT einrasten und keinen Drop-Ton auslösen, sondern federt zurück.
          sound.calls.clear();
          final teil6 = game.pieces[6];
          final von6 = teilMitteGlobal(tester, teil6);
          final ziel6 = slotMitteGlobal(tester, game, 6);

          final c1 = await tester.startGesture(von6);
          final c2 = await tester.startGesture(von6 + const Offset(6, 6));
          await tester.pump(const Duration(milliseconds: 30));
          await c1.moveBy(ziel6 - von6);
          await tester.pump(const Duration(milliseconds: 30));

          await c1.up();
          await tester.pump(const Duration(milliseconds: 100));
          expect(teil6.dragging, isTrue);
          expect(teil6.placed, isFalse);

          await c2.cancel();
          await tester.pump(const Duration(milliseconds: 450));
          expect(teil6.dragging, isFalse);
          expect(teil6.placed, isFalse);
          expect(game.slots[6].occupied, isFalse);
          expect(teil6.position.x, closeTo(teil6.home.x, 1.0));
          expect(teil6.position.y, closeTo(teil6.home.y, 1.0));
          expect(gespielteEffekte(sound), isEmpty);
          expect(tester.takeException(), isNull);
        },
      );
    },
  );
}
