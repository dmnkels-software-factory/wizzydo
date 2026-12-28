import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:material_ui/material_ui.dart';

import '../audio_test_doubles.dart';
import 'abnahme_helfer.dart';
import 'manifest_helfer.dart';

/// Abnahmetests N6/N7 – Akustische Rückmeldung (Nachtrag 3, PR #14).
///
/// Die Tests starten die echte App-Wurzel aus `main.dart` und spielen den
/// Ablauf durch, wie ein Kind ihn erlebt: App öffnen (Musik startet, seit AP1
/// auf dem Home-Screen 01_home), Bereiche wechseln, das Puzzle über die Karte
/// „Puzzeln“ öffnen, Teile per Touch ziehen (richtig, daneben, ganz lösen),
/// den Lautsprecher-Knopf der Kopfleiste tippen. Geprüft wird am injizierten
/// aufzeichnenden Backend (RecordingSoundBackend) – so ist jede Auslösung
/// headless deterministisch nachweisbar (Anforderung 8 der Nachtrag-3-
/// Spezifikation), ohne Audiogerät.
void main() {
  late RecordingSoundBackend backend;

  Future<void> starteAppMitTon(WidgetTester tester) async {
    stellePixelDarstellungEin(tester);
    await tester.pumpWidget(LernolinoApp(soundBackend: backend));
    // Erste Bilder dekodieren, Home-Screen einschwingen lassen (App-Start).
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
  }

  setUp(() {
    backend = RecordingSoundBackend();
  });

  testWidgets(
    'N6-1: App starten und beide Bereiche durchwechseln – die '
    'Hintergrundmusik läuft ab Start als Schleife durchgehend weiter und ist '
    'deutlich leiser konfiguriert als die Effekte',
    (tester) async {
      await starteAppMitTon(tester);

      // Musik startet automatisch mit dem App-Start …
      final loops = backend.callsOf('startLoop');
      expect(loops, hasLength(1), reason: 'Musik muss ab App-Start laufen');
      expect(loops.single.asset, AudioService.bgmAsset);
      final bgmVolume = loops.single.volume!;

      // … und läuft in beiden Bereichen durchgehend weiter.
      await wechsleReiter(tester, 'Stickerbuch');
      await wechsleReiter(tester, 'Puzzeln');
      await wechsleReiter(tester, 'Stickerbuch');

      expect(
        backend.callsOf('startLoop'),
        hasLength(1),
        reason: 'Die Schleife darf beim Bereichswechsel nicht neu starten',
      );
      expect(
        backend.callsOf('stopLoop').length +
            backend.callsOf('pauseLoop').length,
        0,
        reason: 'Reiterwechsel darf die Musik weder stoppen noch pausieren',
      );

      // Deutlich leiser als die Effekte: Referenz-Effekt (Einrast-Ton) im
      // selben Lauf provozieren und die konfigurierten Lautstärken vergleichen
      // (Entwurf N6: Verhältnis BGM : Effekt ≤ 0,4).
      await wechsleReiter(tester, 'Puzzeln');
      final game = spielVon(tester);
      await zieheTeilZuSlot(tester, game, 0, 0);
      expect(game.pieces[0].placed, isTrue, reason: 'Vorbedingung');
      final effekt = backend.plays
          .singleWhere((call) => call.asset == AudioService.snapAsset);
      expect(
        bgmVolume,
        lessThanOrEqualTo(0.4 * effekt.volume!),
        reason:
            'BGM ($bgmVolume) muss deutlich leiser konfiguriert sein als die '
            'Effekte (${effekt.volume})',
      );
    },
  );

  testWidgets(
    'N6-2: Den Schalter (Standard: an) betätigen – die Musik stoppt; '
    'erneut betätigen – sie läuft sofort wieder, beides ohne App-Neustart',
    (tester) async {
      await starteAppMitTon(tester);
      expect(backend.callsOf('startLoop'), hasLength(1));
      // Standardzustand „an“ ist sichtbar: Lautsprecher an.
      expect(
        find.descendant(
          of: lautstaerkeKnopf(),
          matching: find.byIcon(Icons.volume_up),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: lautstaerkeKnopf(),
          matching: find.byIcon(Icons.volume_off),
        ),
        findsNothing,
      );

      // Erster Tipp: Musik stoppt, Schalter zeigt „aus“.
      await tippeTonSchalter(tester);
      expect(backend.callsOf('stopLoop'), hasLength(1));
      expect(backend.callsOf('startLoop'), hasLength(1));
      expect(
        find.descendant(
          of: lautstaerkeKnopf(),
          matching: find.byIcon(Icons.volume_off),
        ),
        findsOneWidget,
      );

      // Zweiter Tipp: Musik sofort wieder da – ohne App-Neustart (dieselbe
      // App-Instanz, kein erneutes pumpWidget der Wurzel).
      await tippeTonSchalter(tester);
      expect(backend.callsOf('startLoop'), hasLength(2));
      expect(
        find.descendant(
          of: lautstaerkeKnopf(),
          matching: find.byIcon(Icons.volume_up),
        ),
        findsOneWidget,
      );
    },
  );

  test(
    'N6-3: Alle Audio-Assets liegen lizenzneutral (eigener Generator) und '
    'vollständig deklariert/ladbar; das Manifest deklariert als einzige '
    'Berechtigung INTERNET (nur für die Fehlerberichte)',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();

      // Lizenzneutral: Quelle ist der hauseigene, committete Synthese-
      // Generator – keine fremden Audio-Dateien.
      expect(
        File('tool/generate_audio.dart').existsSync(),
        isTrue,
        reason: 'Audio-Quelle muss der eigene Generator sein (lizenzneutral)',
      );

      // Vollständig: alle vier Dateien existieren und sind über das Bundle
      // ladbar (beweist zugleich ihre Asset-Deklaration ohne Text-Scan).
      for (final asset in AudioService.allAssets) {
        expect(
          File(asset).existsSync(),
          isTrue,
          reason: '$asset fehlt unter assets/audio/',
        );
        final data = await rootBundle.load(asset);
        expect(
          data.lengthInBytes,
          greaterThan(1024),
          reason: '$asset muss im Bundle liegen und Substanz haben',
        );
      }

      // Netz nur für die Fehlerberichte an Sentry: Das Quell-Manifest
      // deklariert als einzige Berechtigung INTERNET (Spezifikation
      // „Fehlerberichte an Sentry“, Anforderung 7; löst die alte
      // Offline-Regel „keine INTERNET-Permission“ ab, Owner-Freigabe 1A).
      // Die Audio-Assets bleiben komplett im APK – nichts wird nachgeladen.
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      expect(
        quellManifestBerechtigungen(manifest),
        {internetBerechtigung},
        reason:
            'Im Quell-Manifest darf nur android.permission.INTERNET stehen '
            '(Fehlerberichte) – keine weiteren Berechtigungen.',
      );
    },
  );

  testWidgets(
    'N7-1: Ein Teil ins richtige Feld ziehen – beim Einrasten ertönt der '
    'kurze positive Ton',
    (tester) async {
      await starteAppMitTon(tester);
      await oeffnePuzzle(tester);
      final game = spielVon(tester);

      await zieheTeilZuSlot(tester, game, 0, 0);

      expect(
        game.pieces[0].placed,
        isTrue,
        reason: 'Teil muss eingerastet sein',
      );
      final plays = backend.plays;
      expect(plays, hasLength(1), reason: 'Genau ein Ton beim Einrasten');
      expect(plays.single.asset, AudioService.snapAsset);
      expect(plays.single.volume, AudioService.effectVolume);
    },
  );

  testWidgets(
    'N7-2: Ein Teil daneben ablegen – beim Zurückfedern ertönt der kurze '
    'weiche Klang',
    (tester) async {
      await starteAppMitTon(tester);
      await oeffnePuzzle(tester);
      final game = spielVon(tester);

      // Teil 0 bewusst auf das falsche Feld 8 legen.
      await zieheTeilZuSlot(tester, game, 0, 8);

      expect(
        game.pieces[0].placed,
        isFalse,
        reason: 'Fehlablage darf nicht einrasten – Teil federt zurück',
      );
      final plays = backend.plays;
      expect(plays, hasLength(1), reason: 'Genau ein Klang bei der Fehlablage');
      expect(plays.single.asset, AudioService.wrongAsset);
      expect(plays.single.volume, AudioService.effectVolume);
    },
  );

  testWidgets(
    'N7-3: Ein Puzzle lösen (9/9) – der Erfolgsklang ertönt synchron zum '
    'Erfolgsmoment (Konfetti und Brett-Hüpfer), genau einmal',
    (tester) async {
      await starteAppMitTon(tester);
      await oeffnePuzzle(tester);
      final game = spielVon(tester);
      final konfettiVorher = game.confetti.activeParticleCount;

      await lostPuzzleDurchTouch(tester, game);

      // Erfolgsmoment läuft (Konfetti + Phase feiert) …
      expect(game.placedCount, 9);
      expect(game.phase.value, RoundPhase.celebrating);
      expect(
        game.confetti.activeParticleCount,
        greaterThan(konfettiVorher),
        reason: 'Konfetti müssen zum Erfolgsklang laufen',
      );

      // … und der Erfolgsklang ist genau im Tick des 9. Einrastens gefeuert:
      // direkt nach dem letzten Einrast-Ton, genau einmal pro Runde.
      final solved = backend.plays
          .where((call) => call.asset == AudioService.solvedAsset)
          .toList();
      expect(solved, hasLength(1), reason: 'Genau ein Erfolgsklang pro Runde');
      expect(backend.plays.last.asset, AudioService.solvedAsset);
      expect(
        backend.plays[backend.plays.length - 2].asset,
        AudioService.snapAsset,
        reason: 'Erfolgsklang synchron zum 9. Einrasten (nach dem Snap-Ton)',
      );
      expect(
        backend.plays.where((call) => call.asset == AudioService.snapAsset),
        hasLength(9),
        reason: 'Alle 9 Einrast-Momente waren hörbar',
      );
    },
  );

  testWidgets(
    'N7-4: Schalter aus – es ertönt weder Musik noch irgendein Effekt (auch '
    'nicht beim Einrasten, Lösen oder bei Fehlablage); Schalter an – alles '
    'wie gewohnt',
    (tester) async {
      await starteAppMitTon(tester);
      await oeffnePuzzle(tester);
      final game = spielVon(tester);

      // Schalter ausschalten (Standard ist an, Musik läuft).
      expect(backend.callsOf('startLoop'), hasLength(1));
      await tester.tap(lautstaerkeKnopf());
      await tester.pump(const Duration(milliseconds: 250));
      expect(backend.callsOf('stopLoop'), hasLength(1));
      final logNachAus = backend.calls.length;

      // Richtige Ablage, Fehlablage und komplettes Lösen – alles stumm.
      await zieheTeilZuSlot(tester, game, 0, 0);
      await zieheTeilZuSlot(tester, game, 1, 8);
      while (game.pieces.any((p) => !p.placed)) {
        final piece = game.pieces.firstWhere((p) => !p.placed);
        await zieheTeilZuSlot(tester, game, piece.pieceId, piece.pieceId);
      }
      expect(game.phase.value, RoundPhase.celebrating);
      expect(
        backend.calls.length,
        logNachAus,
        reason:
            'Im Aus-Zustand darf keine Musik und kein Effekt (Einrasten, '
            'Lösen, Fehlablage) das Backend erreichen',
      );

      // Belohnung wegwischen und weiterspielen …
      await tester.pump(const Duration(milliseconds: 700));
      await tippeWeiter(tester);

      // … Schalter wieder an: Musik sofort, Effekte wie gewohnt.
      await tester.tap(lautstaerkeKnopf());
      await tester.pump(const Duration(milliseconds: 250));
      expect(backend.callsOf('startLoop'), hasLength(2));
      final naechsteRunde = spielVon(tester);
      await zieheTeilZuSlot(tester, naechsteRunde, 0, 0);
      expect(
        backend.plays.where((call) => call.asset == AudioService.snapAsset),
        hasLength(1),
        reason: 'Nach dem Einschalten ertönt der Einrast-Ton wieder',
      );
    },
  );
}
