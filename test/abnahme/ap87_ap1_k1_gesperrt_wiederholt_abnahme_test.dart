import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/ladefehler.dart';
import 'package:lernolino/welten/sticker_katalog.dart' as welten;
import 'package:lernolino/welten/sticker_welt.dart';

import '../golden/golden_helfer.dart';
import '../progress/fortschritt_helfer.dart';
import 'abnahme_helfer.dart';
import 'ladefehler_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP1 (Issue #87 „Spielstand schützen: Ladefehler verwerfen die
/// Daten nicht“) – Kriterium K1:
///
/// „Bei gesperrter `fortschritt.db` (`SQLITE_BUSY`) wird die Datei nicht
/// umbenannt; das Laden wird wiederholt, und sobald die Sperre endet, erscheint
/// der gespeicherte Spielstand mit Fortschritt und Weltwahl.“
///
/// Gespielt wie ein Kind es erlebt: Ein früherer Spielstand (jedes Feld
/// belegt, Prinzessinnen-Welt gewählt) liegt in `fortschritt.db`. Beim Start
/// hält eine zweite SQLite-Verbindung die Datei exklusiv gesperrt (so wie ein
/// anderer Prozess sie kurz halten könnte) – die App darf sie deshalb nicht
/// verwerfen, sondern muss es erneut versuchen. Die Sperre endet nach 700 ms,
/// also zwischen dem zweiten und dritten Öffnungsversuch; das Laden wartet
/// mit den produktiven 500 ms je Versuch (die Testuhr dreht weiter). Dann
/// erscheint der ganze gespeicherte Stand auf dem Bildschirm: Home (Stufe,
/// Sterne, Münzen, vier Karten), Stickerbuch in der Prinzessinnen-Welt, Duell
/// (Liga-Band), Puzzle (Fortschritts-Karte). Keine `.defekt`-Sicherung ist
/// entstanden.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  late Directory tempOrdner;

  setUp(() {
    tempOrdner = Directory.systemTemp.createTempSync('wizzydo_ap87_ap1_k1_');
  });

  tearDown(() {
    if (tempOrdner.existsSync()) {
      tempOrdner.deleteSync(recursive: true);
    }
  });

  testWidgets(
    'AP87-AP1 K1: Gesperrte fortschritt.db (SQLITE_BUSY) wird nicht '
    'umbenannt; das Laden wiederholt sich, und sobald die Sperre endet, '
    'erscheint der gespeicherte Spielstand mit Fortschritt und Weltwahl '
    '(Prinzessinnen-Welt)',
    (tester) async {
      final datei = File(
        '${tempOrdner.path}/${DriftProgressStore.dateiName}',
      );

      // ---- Frühere Sitzung: Stand und Welt-Wahl liegen in der Datei -------
      await schreibeStand(
        datei,
        stand: vollerStand,
        welt: StickerWelt.prinzessinnen,
      );
      final hashVorher = dateiHash(datei);

      // ---- Zweite Verbindung hält die Datei exklusiv ----------------------
      final sperre = DateiSperre(datei);

      // ---- App starten wie main(): laden, dann runApp ---------------------
      // Die Sperre endet nach 700 ms – mitten in den Wiederholungen (nach dem
      // zweiten fehlgeschlagenen Versuch, vor dem dritten).
      final sitzung = await starteAppWieAufDemGeraet(
        tester,
        datei,
        sperre: sperre,
        waehrendDesLadens: (testzeit) {
          if (sperre.aktiv && testzeit >= const Duration(milliseconds: 700)) {
            sperre.aufheben();
          }
        },
      );

      // Das Laden wurde wiederholt: Der Start hat mindestens die Wartezeit
      // von 500 ms gedauert (der erste Versuch scheiterte an der Sperre).
      expect(
        sitzung.ladeDauer!.inMilliseconds,
        greaterThanOrEqualTo(500),
        reason: 'Das Laden muss nach dem gesperrten ersten Versuch wiederholt '
            'werden (Wartezeit 500 ms je Versuch).',
      );
      expect(
        sitzung.ladeDauer!.inMilliseconds,
        lessThan(2500),
        reason: 'Die Sperre endete vor der Erschöpfung der Wiederholungen '
            '(2,5 s) – der Start braucht nicht alle sechs Versuche.',
      );
      // Szenario-Prüfung: Das Öffnen scheiterte wirklich an der Sperre
      // (SQLITE_BUSY), nicht an etwas anderem.
      expect(sitzung.gemeldet, isNotEmpty, reason: 'Die Sperre wurde gemeldet');
      expect(
        sitzung.gemeldet.map(klassifiziereLadeFehler),
        everyElement(LadeFehlerKlasse.voruebergehend),
        reason: 'Alle gemeldeten Ladefehler sind vorübergehend (SQLITE_BUSY)',
      );

      // ---- Die Datei wurde nicht umbenannt --------------------------------
      expect(
        defektDatei(datei).existsSync(),
        isFalse,
        reason: 'Eine gesperrte Datei wird nicht nach .defekt umbenannt.',
      );
      expect(datei.existsSync(), isTrue, reason: 'fortschritt.db bleibt da');
      expect(
        dateiHash(datei),
        hashVorher,
        reason: 'fortschritt.db ist byte-identisch zu vor dem Start',
      );

      // ---- Der gespeicherte Spielstand erscheint --------------------------
      erwarteHomeScreen(tester);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach dem Ende der Sperre',
        erwartet: FortschrittsAnzeige.vonStand(vollerStand),
      );

      // Weltwahl mitgeladen: Das Stickerbuch zeigt die Prinzessinnen-Welt.
      await erwarteMotivImBuch(
        tester,
        motivAsset: welten.StickerKatalog.prinzessinnenMotive[0].assetPfad,
        slot: 0,
      );
      await ladeBilder(tester);
      await bildschirmfoto(
        tester,
        'ap87-ap1-k1-stickerbuch-prinzessinnen-nach-sperre',
      );
      await zurueckZumHome(tester);

      // Fortschritt im Puzzle: Das zweite Puzzle-Sticker ist bei Teil 1.
      await oeffnePuzzle(tester);
      expect(
        find.text('Sticker 2 · Teil 1 von 3'),
        findsOneWidget,
        reason: 'Die Fortschritts-Karte zeigt den gespeicherten Fortschritt '
            '(4 gelöste Puzzles).',
      );
      await zurueckZumHome(tester);
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap87-ap1-k1-home-nach-sperre');

      // Auch nach dem Start bleibt die Sicherung aus.
      expect(defektDatei(datei).existsSync(), isFalse);
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}
