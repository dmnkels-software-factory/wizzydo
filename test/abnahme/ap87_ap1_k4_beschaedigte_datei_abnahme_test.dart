import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/ladefehler.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/welten/sticker_welt.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'ladefehler_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP1 (Issue #87 „Spielstand schützen: Ladefehler verwerfen die
/// Daten nicht“) – Kriterium K4:
///
/// „Bei echt beschädigter Datei („file is not a database“) benennt die App sie
/// in `fortschritt.db.defekt` um und startet leer – bestehendes Verhalten
/// bleibt erhalten.“
///
/// Gespielt wie ein Kind es erlebt: `fortschritt.db` enthält keine gültige
/// SQLite-Datenbank (ungültige Bytes am Dateianfang – SQLite meldet „file is
/// not a database“). Die App startet leer wie am ersten Tag (Weltwahl, kein
/// Fortschritt), ist voll nutzbar (Puzzle lösen, Fortschritt zählt), und die
/// beschädigte Datei liegt unangetastet als `fortschritt.db.defekt`. Nach
/// einem Neustart ist der neue Fortschritt gespeichert – auf einer frischen
/// `fortschritt.db`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  late Directory tempOrdner;

  setUp(() {
    tempOrdner = Directory.systemTemp.createTempSync('wizzydo_ap87_ap1_k4_');
  });

  tearDown(() {
    if (tempOrdner.existsSync()) {
      tempOrdner.deleteSync(recursive: true);
    }
  });

  /// Ungültige Bytes am Dateianfang – SQLite meldet „file is not a database“.
  const schrott = 'KEINE GUELTIGE SQLITE DATEI!!!';

  testWidgets(
    'AP87-AP1 K4: Echt beschädigte fortschritt.db („file is not a database“) '
    'wird nach fortschritt.db.defekt umbenannt; die App startet leer und ist '
    'nutzbar; nach einem Neustart ist der neue Fortschritt gespeichert',
    (tester) async {
      final datei = File(
        '${tempOrdner.path}/${DriftProgressStore.dateiName}',
      );
      datei.writeAsBytesSync(schrott.codeUnits);
      final hashBeschaedigt = dateiHash(datei);

      // ---- App starten wie main(): laden, dann runApp ---------------------
      final sitzung = await starteAppWieAufDemGeraet(tester, datei);

      // Szenario-Prüfung: Der Ladefehler war eine echte Beschädigung.
      expect(sitzung.gemeldet, isNotEmpty, reason: 'Die Beschädigung gemeldet');
      expect(
        sitzung.gemeldet.map(klassifiziereLadeFehler),
        everyElement(LadeFehlerKlasse.beschaedigt),
        reason: 'Alle gemeldeten Ladefehler sind echte Beschädigungen',
      );

      // ---- Umbenannt: die Sicherung trägt den beschädigten Inhalt ---------
      expect(
        defektDatei(datei).existsSync(),
        isTrue,
        reason: 'Die beschädigte Datei wird nach fortschritt.db.defekt '
            'umbenannt (bestehendes Verhalten).',
      );
      expect(defektDatei(datei).readAsStringSync(), schrott);
      expect(dateiHash(defektDatei(datei)), hashBeschaedigt);
      expect(
        File('${defektDatei(datei).path}-2').existsSync(),
        isFalse,
        reason: 'Es gibt nur die eine Sicherung.',
      );

      // ---- Leerer Start wie am ersten Tag: Weltwahl, kein Fortschritt -----
      expect(
        find.byType(WeltwahlScreen).hitTestable(),
        findsOneWidget,
        reason: 'Ohne Spielstand startet die App leer – mit der Weltwahl.',
      );

      await waehleWelt(tester, StickerWelt.prinzessinnen);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Leerer Start nach der Beschädigung',
        erwartet: leereAnzeige,
      );

      // ---- Nutzbar: Puzzle lösen, Fortschritt zählt -----------------------
      await oeffnePuzzle(tester);
      expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
      await loesePuzzleUndWeiter(tester, erwartetesTeil: 1);
      expect(
        find.text('Sticker 1 · Teil 1 von 3'),
        findsOneWidget,
        reason: 'Das gelöste Puzzle zählt auf dem frischen Stand.',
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
      await sitzung.controller.ausstehendeSpeicherungen;
      // Echte SQLite-Schreiboperation der Welt-Wahl abwarten.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );

      // ---- Frische fortschritt.db entstanden; die Sicherung bleibt --------
      expect(
        datei.existsSync(),
        isTrue,
        reason: 'Auf der frischen Datenbank wird der neue Stand gespeichert.',
      );
      expect(
        dateiHash(datei),
        isNot(hashBeschaedigt),
        reason: 'fortschritt.db ist eine neue, gültige Datenbank.',
      );
      expect(defektDatei(datei).readAsStringSync(), schrott);

      // ---- Neustart: der neue Fortschritt ist gespeichert -----------------
      await schliesseApp(tester, sitzung);
      final sitzung2 = await starteAppWieAufDemGeraet(tester, datei);
      expect(
        sitzung2.gemeldet,
        isEmpty,
        reason: 'Die frische Datenbank lädt fehlerfrei.',
      );
      erwarteHomeScreen(tester);
      expect(
        find.byType(WeltwahlScreen),
        findsNothing,
        reason: 'Die gewählte Welt ist gespeichert.',
      );
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach dem Neustart',
        // Issue 5: Das gelöste Puzzle hat den Stern-Zähler auf 1 gebracht.
        erwartet: leereAnzeige.kopie(puzzle: 1, sterne: 1),
      );
      await oeffnePuzzle(tester);
      expect(
        find.text('Sticker 1 · Teil 1 von 3'),
        findsOneWidget,
        reason: 'Das Puzzle der Sitzung ist nach dem Neustart noch da.',
      );
      await zurueckZumHome(tester);
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap87-ap1-k4-home-neustart');

      // Die Sicherung der beschädigten Datei liegt weiterhin – genau einmal.
      expect(defektDatei(datei).readAsStringSync(), schrott);
      expect(File('${defektDatei(datei).path}-2').existsSync(), isFalse);
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
