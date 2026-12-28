import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/ladefehler.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/welten/sticker_katalog.dart' as welten;
import 'package:lernolino/welten/sticker_welt.dart';

import '../golden/golden_helfer.dart';
import '../progress/fortschritt_helfer.dart';
import 'abnahme_helfer.dart';
import 'ladefehler_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP1 (Issue #87 „Spielstand schützen: Ladefehler verwerfen die
/// Daten nicht“) – Kriterium K2:
///
/// „Hält der vorübergehende Fehler über alle Wiederholungen an, startet die
/// App ohne Spielstand und ist nutzbar; `fortschritt.db` bleibt auch nach einer
/// Spielsitzung unverändert auf der Platte und wird beim nächsten Start
/// geladen.“
///
/// Gespielt wie ein Kind es erlebt: Ein früherer Spielstand (jedes Feld
/// belegt, Prinzessinnen-Welt gewählt) liegt in `fortschritt.db`, aber eine
/// zweite SQLite-Verbindung hält die Datei über alle sechs Öffnungsversuche
/// hinweg exklusiv gesperrt. Die App startet dann wie am ersten Tag (Weltwahl,
/// leerer Fortschritt) – das Kind wählt eine Welt, löst ein Puzzle und sieht
/// seinen Fortschritt. Trotzdem bleibt `fortschritt.db` byte-identisch; nichts
/// wird umbenannt. Nach dem Schließen der App und dem Ende der Sperre zeigt der
/// nächste Start wieder den gespeicherten Stand – mit der damals gewählten
/// Welt, nicht der aus der gesperrten Sitzung.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  late Directory tempOrdner;

  setUp(() {
    tempOrdner = Directory.systemTemp.createTempSync('wizzydo_ap87_ap1_k2_');
  });

  tearDown(() {
    if (tempOrdner.existsSync()) {
      tempOrdner.deleteSync(recursive: true);
    }
  });

  /// Alle Dateien des Verzeichnisses mit Prüfsumme – so sieht die Platte aus.
  Map<String, String> plattenStand() {
    return <String, String>{
      for (final eintrag in tempOrdner.listSync())
        eintrag.path.substring(tempOrdner.path.length + 1): dateiHash(
          File(eintrag.path),
        ),
    };
  }

  testWidgets(
    'AP87-AP1 K2: Hält die Sperre über alle Wiederholungen an, startet die '
    'App ohne Spielstand (Weltwahl, leerer Fortschritt) und ist nutzbar; '
    'fortschritt.db bleibt nach einer Spielsitzung byte-identisch und wird '
    'beim nächsten Start geladen',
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

      // ---- Zweite Verbindung hält die Datei über den ganzen Start ---------
      final sperre = DateiSperre(datei);
      // So sieht die Platte aus, wenn die App startet (die Sperrverbindung
      // selbst legt eine leere WAL-Nebendatei an – die gehört zur Sperre).
      final platteBeimStart = plattenStand();

      // ---- App starten wie main(): laden, dann runApp ---------------------
      final sitzung = await starteAppWieAufDemGeraet(tester, datei, sperre: sperre);

      // Das Laden wurde bis zur Erschöpfung wiederholt: fünf Wartezeiten
      // von 500 ms (insgesamt sechs Versuche).
      expect(
        sitzung.ladeDauer!.inMilliseconds,
        greaterThanOrEqualTo(2500),
        reason: 'Fünf Wiederholungen mit je 500 ms Abstand (insgesamt sechs '
            'Versuche), bevor die App ohne Spielstand startet.',
      );
      // Szenario-Prüfung: Alle Versuche scheiterten an der Sperre.
      expect(sitzung.gemeldet, isNotEmpty, reason: 'Die Sperre wurde gemeldet');
      expect(
        sitzung.gemeldet.map(klassifiziereLadeFehler),
        everyElement(LadeFehlerKlasse.voruebergehend),
        reason: 'Alle gemeldeten Ladefehler sind vorübergehend (SQLITE_BUSY)',
      );

      // ---- Nichts verworfen: keine .defekt-Sicherung ----------------------
      expect(
        defektDatei(datei).existsSync(),
        isFalse,
        reason: 'Auch nach erschöpften Wiederholungen wird nichts umbenannt.',
      );
      expect(datei.existsSync(), isTrue, reason: 'fortschritt.db bleibt da');
      expect(dateiHash(datei), hashVorher);

      // ---- Die App ist gestartet – ohne Spielstand, wie am ersten Tag -----
      // Ohne Stand gibt es auch keine gespeicherte Welt: Die Weltwahl erscheint.
      expect(
        find.byType(WeltwahlScreen).hitTestable(),
        findsOneWidget,
        reason: 'Ohne geladenen Stand startet die App wie am ersten Tag '
            '(Auswahlbildschirm der Sticker-Welt).',
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap87-ap1-k2-weltwahl-ohne-spielstand');

      // Das Kind wählt – diesmal die Fahrzeuge-Welt – und spielt ein Puzzle.
      await waehleWelt(tester, StickerWelt.fahrzeuge);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Ohne Spielstand',
        erwartet: leereAnzeige,
      );
      await oeffnePuzzle(tester);
      expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
      await loesePuzzleUndWeiter(tester, erwartetesTeil: 1);
      expect(
        find.text('Sticker 1 · Teil 1 von 3'),
        findsOneWidget,
        reason: 'Das gelöste Puzzle zählt in der Sitzung.',
      );
      await zurueckZumHome(tester);
      erwarteHomeKarten(
        tester,
        wo: 'Nach der Sitzung',
        puzzle: 1,
        schaetze: 0,
        markt: 0,
        urkunden: 0,
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap87-ap1-k2-home-nach-sitzung');

      // ---- Nach der Spielsitzung: die Datei ist unverändert ---------------
      await sitzung.controller.ausstehendeSpeicherungen;
      // Echte SQLite-Schreiboperation der Welt-Wahl abwarten.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      expect(
        dateiHash(datei),
        hashVorher,
        reason: 'fortschritt.db ist nach der Spielsitzung byte-identisch – '
            'die Sitzung ohne Spielstand schreibt nichts hinein.',
      );
      expect(
        defektDatei(datei).existsSync(),
        isFalse,
        reason: 'Keine Sicherung ist entstanden.',
      );
      expect(
        plattenStand(),
        platteBeimStart,
        reason: 'Das Verzeichnis ist seit dem App-Start unverändert (keine '
            'neuen, gelöschten oder umgeschriebenen Dateien).',
      );

      // ---- App schließen, Sperre endet, nächster Start --------------------
      await schliesseApp(tester, sitzung);
      sperre.aufheben();

      final sitzung2 = await starteAppWieAufDemGeraet(tester, datei);
      expect(
        sitzung2.gemeldet,
        isEmpty,
        reason: 'Ohne Sperre lädt der nächste Start fehlerfrei.',
      );
      // Der nächste Start lädt den gespeicherten Stand.
      erwarteHomeScreen(tester);
      expect(
        find.byType(WeltwahlScreen),
        findsNothing,
        reason: 'Die gespeicherte Welt-Wahl ist wieder da – keine Auswahl.',
      );
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nächster Start nach dem Ende der Sperre',
        erwartet: FortschrittsAnzeige.vonStand(vollerStand),
      );
      // Die Welt von damals (Prinzessinnen), nicht die aus der gesperrten
      // Sitzung gewählte (Fahrzeuge).
      await erwarteMotivImBuch(
        tester,
        motivAsset: welten.StickerKatalog.prinzessinnenMotive[0].assetPfad,
        slot: 0,
      );
      await ladeBilder(tester);
      await bildschirmfoto(
        tester,
        'ap87-ap1-k2-stickerbuch-naechster-start',
      );
      await zurueckZumHome(tester);
      await oeffnePuzzle(tester);
      expect(
        find.text('Sticker 2 · Teil 1 von 3'),
        findsOneWidget,
        reason: 'Der gespeicherte Fortschritt (4 Puzzles) – nicht das eine '
            'Puzzle der gesperrten Sitzung.',
      );
      await zurueckZumHome(tester);
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap87-ap1-k2-home-naechster-start');
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
