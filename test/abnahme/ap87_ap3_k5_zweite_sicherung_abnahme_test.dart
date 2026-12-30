import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/ladefehler.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/welten/sticker_katalog.dart' as welten;
import 'package:lernolino/welten/sticker_welt.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'ladefehler_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP3 (Issue #87 „Spielstand schützen: Ladefehler verwerfen die
/// Daten nicht“) – Kriterium K5:
///
/// „Existiert bereits eine `fortschritt.db.defekt` und die Datei ist erneut
/// beschädigt, bleibt die alte Sicherung erhalten und es entsteht eine zweite
/// (`fortschritt.db.defekt-2`); nichts wird stillschweigend gelöscht oder
/// überschrieben.“
///
/// Gespielt wie ein Kind die Geschichte aus dem Issue erlebt („Beim zweiten
/// solchen Ereignis wird die alte `.defekt` gelöscht. Damit ist der Stand
/// endgültig weg.“): Die `fortschritt.db` war schon einmal beschädigt – die
/// App hat sie als `fortschritt.db.defekt` beiseitegelegt und das Kind hat
/// leer neu angefangen (Welt gewählt, Puzzle gelöst). Dann wird die neue
/// `fortschritt.db` erneut beschädigt. Beim nächsten Start muss die alte
/// Sicherung unangetastet bleiben und die neue Beschädigung als
/// `fortschritt.db.defekt-2` daneben liegen – nichts darf verschwinden. Die
/// App startet wieder leer, ist voll nutzbar (Welt wählen, Puzzle lösen),
/// und nach einem Neustart ist der neue Fortschritt gespeichert – beide
/// Sicherungen liegen weiterhin byte-identisch da.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  late Directory tempOrdner;

  setUp(() {
    tempOrdner = Directory.systemTemp.createTempSync('wizzydo_ap87_ap3_k5_');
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

  /// Wartet, bis die Sitzung alles gespeichert hat (Controller-Pendenzen und
  /// die echte SQLite-Schreiboperation der Welt-Wahl).
  Future<void> warteAufSpeichern(WidgetTester tester, LadefehlerSitzung s) async {
    await s.controller.ausstehendeSpeicherungen;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
  }

  /// Die kindliche Sitzung nach einem leeren Start: Welt wählen, [teile]
  /// Puzzleteile lösen (drei Teile ergeben den ersten Sticker), zurück zum
  /// Home – dort zählen die gelösten Teile.
  Future<void> spieleEineRunde(
    WidgetTester tester, {
    required StickerWelt welt,
    required int teile,
    required String wo,
  }) async {
    await waehleWelt(tester, welt);
    await erwarteGanzenFortschritt(tester, wo: wo, erwartet: leereAnzeige);
    await oeffnePuzzle(tester);
    expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
    for (var teil = 1; teil <= teile; teil++) {
      await loesePuzzleUndWeiter(tester, erwartetesTeil: teil);
      // Drei Teile ergeben einen Sticker; danach zeigt das nächste Puzzle
      // schon den nächsten Sticker („Sticker 2 · Teil 0 von 3“).
      final sticker = teil ~/ 3 + 1;
      expect(
        find.text('Sticker $sticker · Teil ${teil % 3} von 3'),
        findsOneWidget,
        reason: '$wo: Das gelöste Puzzle zählt auf dem frischen Stand.',
      );
    }
    await zurueckZumHome(tester);
    erwarteHomeKarten(
      tester,
      wo: '$wo – Home',
      puzzle: teile,
      schaetze: 0,
      markt: 0,
      urkunden: 0,
    );
  }

  testWidgets(
    'AP87-AP3 K5: Existiert bereits eine fortschritt.db.defekt und die Datei '
    'ist erneut beschädigt, bleibt die alte Sicherung erhalten und es '
    'entsteht eine zweite (fortschritt.db.defekt-2); nichts wird '
    'stillschweigend gelöscht oder überschrieben – die App startet leer, ist '
    'nutzbar, und nach einem Neustart ist der neue Fortschritt gespeichert',
    (tester) async {
      final datei = File(
        '${tempOrdner.path}/${DriftProgressStore.dateiName}',
      );
      // Den Namen der zweiten (dritten) Sicherung bildet der Test selbst
      // (der Helfer kennt nur die erste).
      final zweiteSicherung = File(
        '${datei.path}${DriftProgressStore.defektEndung}-2',
      );
      final dritteSicherung = File(
        '${datei.path}${DriftProgressStore.defektEndung}-3',
      );

      /// Ungültige Bytes am Dateianfang – SQLite meldet „file is not a
      /// database“. Zwei verschiedene, damit jede Sicherung ihrem Inhalt
      /// nach unterscheidbar ist.
      const schrott1 = 'ERSTE BESCHAEDIGTE SQLITE DATEI!!!';
      const schrott2 = 'ZWEITE BESCHAEDIGTE SQLITE DATEI!!!';

      // ---- Erste Beschädigung: .defekt entsteht (bisheriges Verhalten) ----
      datei.writeAsBytesSync(schrott1.codeUnits);
      final sitzung1 = await starteAppWieAufDemGeraet(tester, datei);

      expect(
        sitzung1.gemeldet.map(klassifiziereLadeFehler),
        everyElement(LadeFehlerKlasse.beschaedigt),
        reason: 'Szenario: Der erste Start sah eine echte Beschädigung.',
      );
      expect(
        defektDatei(datei).readAsStringSync(),
        schrott1,
        reason: 'Die erste beschädigte Datei liegt als fortschritt.db.defekt.',
      );
      final hashErsteSicherung = dateiHash(defektDatei(datei));
      expect(
        zweiteSicherung.existsSync(),
        isFalse,
        reason: 'Nach der ersten Beschädigung gibt es genau eine Sicherung.',
      );

      // Das Kind fängt leer an und spielt eine Runde.
      expect(
        find.byType(WeltwahlScreen).hitTestable(),
        findsOneWidget,
        reason: 'Nach der ersten Beschädigung startet die App leer.',
      );
      await spieleEineRunde(
        tester,
        welt: StickerWelt.prinzessinnen,
        teile: 1,
        wo: 'Leerer Start nach der ersten Beschädigung',
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap87-ap3-k5-home-erste-sitzung');
      await warteAufSpeichern(tester, sitzung1);
      await schliesseApp(tester, sitzung1);

      // Der neue Fortschritt liegt in einer frischen fortschritt.db; die
      // erste Sicherung liegt weiterhin da.
      expect(
        datei.existsSync(),
        isTrue,
        reason: 'Nach der ersten Sitzung ist der neue Stand gespeichert.',
      );
      expect(dateiHash(datei), isNot(hashErsteSicherung));
      expect(defektDatei(datei).readAsStringSync(), schrott1);

      // ---- Zweite Beschädigung der neuen fortschritt.db -------------------
      datei.writeAsBytesSync(schrott2.codeUnits);
      final hashSchrott2 = dateiHash(datei);
      // So sieht die Platte aus, wenn die App zum zweiten Mal startet.
      final platteVorStart = plattenStand();
      expect(platteVorStart[DriftProgressStore.dateiName], hashSchrott2);
      expect(
        platteVorStart['${DriftProgressStore.dateiName}'
            '${DriftProgressStore.defektEndung}'],
        hashErsteSicherung,
      );

      // ---- App starten: alte Sicherung bleibt, -2 entsteht ---------------
      final sitzung2 = await starteAppWieAufDemGeraet(tester, datei);

      expect(
        sitzung2.gemeldet.map(klassifiziereLadeFehler),
        everyElement(LadeFehlerKlasse.beschaedigt),
        reason: 'Szenario: Der zweite Start sah die erneute Beschädigung.',
      );
      expect(
        defektDatei(datei).existsSync(),
        isTrue,
        reason: 'Die alte Sicherung fortschritt.db.defekt bleibt erhalten.',
      );
      expect(
        defektDatei(datei).readAsStringSync(),
        schrott1,
        reason: 'Die alte Sicherung wurde nicht überschrieben.',
      );
      expect(
        dateiHash(defektDatei(datei)),
        hashErsteSicherung,
        reason: 'Die alte Sicherung ist byte-identisch zu vor dem Start.',
      );
      expect(
        zweiteSicherung.existsSync(),
        isTrue,
        reason: 'Die erneute Beschädigung wird als fortschritt.db.defekt-2 '
            'gesichert – neben der alten, nicht statt ihr.',
      );
      expect(
        zweiteSicherung.readAsStringSync(),
        schrott2,
        reason: 'Die zweite Sicherung trägt die zweite Beschädigung.',
      );
      expect(
        dateiHash(zweiteSicherung),
        hashSchrott2,
        reason: 'Die beschädigte Datei wurde umbenannt (identisch zu '
            'fortschritt.db vor dem Start), nicht neu geschrieben.',
      );
      expect(
        dritteSicherung.existsSync(),
        isFalse,
        reason: 'Es gibt genau zwei Sicherungen.',
      );
      // Nichts gelöscht: Jede Datei von vor dem Start (außer der
      // umbenannten fortschritt.db) liegt noch mit gleicher Prüfsumme da.
      final platteNachStart = plattenStand();
      for (final eintrag in platteVorStart.entries) {
        if (eintrag.key == DriftProgressStore.dateiName) continue;
        expect(
          platteNachStart[eintrag.key],
          eintrag.value,
          reason: '${eintrag.key} ist durch den Start nicht gelöscht oder '
              'überschrieben worden.',
        );
      }
      expect(
        platteNachStart['${DriftProgressStore.dateiName}'
            '${DriftProgressStore.defektEndung}-2'],
        hashSchrott2,
        reason: 'Die zweite Sicherung steht auf der Platte.',
      );

      // ---- Die App ist wieder leer gestartet, wie am ersten Tag ----------
      expect(
        find.byType(WeltwahlScreen).hitTestable(),
        findsOneWidget,
        reason: 'Nach der erneuten Beschädigung startet die App leer '
            '(Auswahlbildschirm der Sticker-Welt).',
      );
      await ladeBilder(tester);
      await bildschirmfoto(
        tester,
        'ap87-ap3-k5-weltwahl-nach-zweiter-beschaedigung',
      );

      // Das Kind spielt – diesmal die Fahrzeuge-Welt – und schafft den
      // ersten Sticker komplett (drei Teile): So lässt sich die Welt-Wahl
      // später im Stickerbuch ablesen.
      await spieleEineRunde(
        tester,
        welt: StickerWelt.fahrzeuge,
        teile: 3,
        wo: 'Leerer Start nach der zweiten Beschädigung',
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap87-ap3-k5-home-zweite-sitzung');
      await warteAufSpeichern(tester, sitzung2);
      await schliesseApp(tester, sitzung2);

      // ---- Nach der Sitzung: beide Sicherungen unangetastet, neuer Stand --
      expect(
        defektDatei(datei).readAsStringSync(),
        schrott1,
        reason: 'Die alte Sicherung ist nach der Spielsitzung noch da.',
      );
      expect(dateiHash(defektDatei(datei)), hashErsteSicherung);
      expect(
        zweiteSicherung.readAsStringSync(),
        schrott2,
        reason: 'Die zweite Sicherung ist nach der Spielsitzung noch da.',
      );
      expect(dateiHash(zweiteSicherung), hashSchrott2);
      expect(
        datei.existsSync(),
        isTrue,
        reason: 'Der neue Fortschritt ist in einer frischen fortschritt.db.',
      );
      expect(
        dateiHash(datei),
        isNot(hashSchrott2),
        reason: 'fortschritt.db ist eine neue, gültige Datenbank.',
      );
      expect(
        dritteSicherung.existsSync(),
        isFalse,
        reason: 'Die Spielsitzung legt keine weitere Sicherung an.',
      );
      // Nichts gelöscht: alles, was vor dem Start da war (außer der
      // umbenannten fortschritt.db), plus die zweite Sicherung. Die
      // Nebendateien der neuen Live-Datenbank (`-wal`, `-shm`) gehören zum
      // SQLite-WAL-Betrieb und verschwinden beim Schließen – keine Sicherung.
      final platteNachSitzung = plattenStand();
      final geschuetzt = Map<String, String>.from(platteVorStart)
        ..remove(DriftProgressStore.dateiName)
        ..['${DriftProgressStore.dateiName}'
            '${DriftProgressStore.defektEndung}-2'] = hashSchrott2;
      for (final eintrag in geschuetzt.entries) {
        expect(
          platteNachSitzung[eintrag.key],
          eintrag.value,
          reason: '${eintrag.key} ist durch die Spielsitzung nicht gelöscht '
              'oder überschrieben worden.',
        );
      }

      // ---- Neustart: der neue Fortschritt ist gespeichert -----------------
      final sitzung3 = await starteAppWieAufDemGeraet(tester, datei);
      expect(
        sitzung3.gemeldet,
        isEmpty,
        reason: 'Die frische Datenbank lädt fehlerfrei.',
      );
      erwarteHomeScreen(tester);
      expect(
        find.byType(WeltwahlScreen),
        findsNothing,
        reason: 'Die gewählte Welt (Fahrzeuge) ist gespeichert.',
      );
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach dem Neustart',
        // Drei gelöste Puzzleteile – und seit Issue 5 je 1 Stern dafür.
        erwartet: FortschrittsAnzeige.vonStand(
          const ProgressState(solvedPuzzles: 3, xp: 3),
        ),
      );
      await erwarteMotivImBuch(
        tester,
        motivAsset: welten.StickerKatalog.fahrzeugeMotive[0].assetPfad,
        slot: 0,
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap87-ap3-k5-stickerbuch-neustart');
      await zurueckZumHome(tester);
      await oeffnePuzzle(tester);
      expect(
        find.text('Sticker 2 · Teil 0 von 3'),
        findsOneWidget,
        reason: 'Die drei Puzzleteile der zweiten Sitzung (erster Sticker '
            'komplett) sind nach dem Neustart da.',
      );
      await zurueckZumHome(tester);
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap87-ap3-k5-home-neustart');

      // Beide Sicherungen liegen weiterhin, byte-identisch; keine dritte.
      expect(
        defektDatei(datei).readAsStringSync(),
        schrott1,
        reason: 'Erste Sicherung nach dem Neustart erhalten.',
      );
      expect(
        zweiteSicherung.readAsStringSync(),
        schrott2,
        reason: 'Zweite Sicherung nach dem Neustart erhalten.',
      );
      expect(dritteSicherung.existsSync(), isFalse);
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
