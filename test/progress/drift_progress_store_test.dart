import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/fortschritt_db.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/progress/progress_store.dart';

import 'fortschritt_helfer.dart';

void main() {
  late Directory tempOrdner;

  setUp(() {
    tempOrdner = Directory.systemTemp.createTempSync('wizzydo_ap1_test_');
  });

  tearDown(() {
    if (tempOrdner.existsSync()) {
      tempOrdner.deleteSync(recursive: true);
    }
  });

  File dbDatei([String name = DriftProgressStore.dateiName]) =>
      File('${tempOrdner.path}/$name');

  group('FortschrittDb – Schema, Versionierung und WAL', () {
    test('schemaVersion ist aktuell und spiegelt sich in PRAGMA user_version '
        'und meta-Tabelle wider', () async {
      final zeitpunkt = DateTime.utc(2026, 12, 8, 16, 30);
      final db = FortschrittDb.inMemory();
      addTearDown(db.close);
      final store = DriftProgressStore.mitDatenbank(db, jetzt: () => zeitpunkt);

      expect(db.schemaVersion, FortschrittDb.aktuellesSchema);
      expect(FortschrittDb.aktuellesSchema, 3);

      await store.speichern(vollerStand);

      expect(await db.leseUserVersion(), FortschrittDb.aktuellesSchema);
      final meta = await db.select(db.metaEintraege).get();
      expect(meta, hasLength(1));
      expect(meta.single.schemaVersion, FortschrittDb.aktuellesSchema);
      expect(meta.single.gespeichertAt.toUtc(), zeitpunkt);
    });

    test('dateibasierte Datenbank aktiviert WAL-Modus und besteht '
        'Integritätsprüfung', () async {
      final datei = dbDatei();
      final store = DriftProgressStore.datei(datei);
      addTearDown(store.schliessen);

      await store.speichern(vollerStand);
      final db = await store.oeffneDatenbank();

      expect((await db.leseJournalModus()).toLowerCase(), 'wal');
      expect(await db.istIntakt(), isTrue);
      expect(await db.leseUserVersion(), FortschrittDb.aktuellesSchema);
    });
  });

  group('DriftProgressStore – Speichern, Laden und Neustart', () {
    test('frischer Store liefert null', () async {
      final store = DriftProgressStore.inMemory();
      addTearDown(store.schliessen);

      expect(await store.laden(), isNull);
    });

    test('alle Fortschrittsfelder (Stickerbuch, Ligen, Urkunden, Lernstand '
        'inkl. Fenster, XP, Münzen) überleben Speichern und Neustart auf '
        'Platte', () async {
      final datei = dbDatei();
      const stand = ProgressState(
        solvedPuzzles: 11,
        xp: 142,
        schatzSticker: 3,
        marktSticker: 4,
        muenzen: 87,
        duellSiege: 2,
        duellLiga: 3,
        duellUrkunden: 3,
        lernstand: Lernstand(
          klasse: 4,
          fenster: <bool>[true, false, true, true, false, true, true],
        ),
      );

      final store1 = DriftProgressStore.datei(datei);
      final controller1 = await ProgressController.ladenAusStore(store1);
      expect(controller1.state, equals(const ProgressState()));
      await store1.speichern(stand);
      controller1.dispose();
      await store1.schliessen();

      // Simulierter Neustart / Taskkill: komplett neue Store- und
      // Controller-Instanz auf derselben SQLite-Datei.
      final store2 = DriftProgressStore.datei(datei);
      addTearDown(store2.schliessen);
      final controller2 = await ProgressController.ladenAusStore(store2);
      addTearDown(controller2.dispose);

      expect(controller2.state, equals(stand));
      expect(controller2.solvedPuzzles, 11);
      expect(controller2.completedStickers, 3);
      expect(controller2.partsOfCurrent, 2);
      expect(controller2.xp, 142);
      expect(controller2.schatzSticker, 3);
      expect(controller2.marktSticker, 4);
      expect(controller2.muenzen, 87);
      expect(controller2.duellSiege, 2);
      expect(controller2.duellLiga, 3);
      expect(controller2.duellUrkunden, 3);
      expect(controller2.klasse, 4);
      expect(
        controller2.state.lernstand.fenster,
        equals(const <bool>[true, false, true, true, false, true, true]),
      );
    });

    test('Taskkill-Simulation (WAL ohne sauberes Schließen): neue Verbindung '
        'liest den zuletzt committeten Stand direkt aus dem WAL', () async {
      final vorher = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      addTearDown(
        () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = vorher,
      );

      final datei = dbDatei();
      final store1 = DriftProgressStore.datei(datei);
      addTearDown(store1.schliessen);

      await store1.speichern(vollerStand);

      // Kein store1.schliessen() vorab – neue Verbindung liest trotzdem den
      // vollständigen, committeten Stand.
      final store2 = DriftProgressStore.datei(datei);
      addTearDown(store2.schliessen);
      expect(await store2.laden(), equals(vollerStand));
    });

    test('Grenzwerte (leeres Buch und volles Buch) überleben Roundtrip',
        () async {
      final store = DriftProgressStore.inMemory();
      addTearDown(store.schliessen);

      const voll = ProgressState(
        solvedPuzzles: ProgressState.totalPuzzles,
        xp: 999,
        schatzSticker: ProgressState.schatzStickerCount,
        marktSticker: ProgressState.marktStickerCount,
        muenzen: 0,
        duellSiege: 3,
        duellLiga: 3,
        duellUrkunden: ProgressState.duellUrkundenCount,
        lernstand: Lernstand(
          klasse: Lernstand.maxKlasse,
          fenster: <bool>[
            true,
            true,
            false,
            true,
            false,
            true,
            true,
            false,
            true,
            true,
          ],
        ),
      );

      await store.speichern(voll);
      expect(await store.laden(), equals(voll));

      // Danach auf einen kleineren Stand überschreiben (z. B. weniger
      // Urkunden): es dürfen keine alten Urkunden-Zeilen zurückbleiben.
      const kleiner = ProgressState(
        solvedPuzzles: 1,
        duellUrkunden: 1,
        lernstand: Lernstand(klasse: 2),
      );
      await store.speichern(kleiner);
      expect(await store.laden(), equals(kleiner));
    });

    test('Standard-Ablage legt fortschritt.db im übergebenen Verzeichnis an',
        () async {
      final store = DriftProgressStore.standard(
        verzeichnis: () async => tempOrdner,
      );
      addTearDown(store.schliessen);

      await store.speichern(vollerStand);

      expect(dbDatei().existsSync(), isTrue);
      expect(await store.laden(), equals(vollerStand));
    });

    test('Fenster-Kodierung und -Dekodierung klemmt auf höchstens 20 Einträge '
        '(Lernstand.fensterLaenge, Issue 8)', () {
      const fenster = <bool>[true, false, true, true, false];
      final kodiert = DriftProgressStore.kodiereFenster(fenster);
      expect(kodiert, '10110');
      expect(DriftProgressStore.dekodiereFenster(kodiert), equals(fenster));
      expect(DriftProgressStore.dekodiereFenster(''), isEmpty);
      expect(Lernstand.fensterLaenge, 20);

      // Überlange Zeichenfolge behält nur die letzten 20 Einträge.
      expect(
        DriftProgressStore.dekodiereFenster('00000111111111111111111111'),
        equals(List<bool>.filled(20, true)),
      );
    });
  });

  group('Abbruch-Sicherheit (Transaktion & Rollback)', () {
    test('Abbruch mitten in der Transaktion rollt komplett auf den letzten '
        'guten Stand zurück (kein halb geschriebener Stand)', () async {
      final datei = dbDatei();
      var abbruchAktiv = false;

      const letzterGuterStand = ProgressState(
        solvedPuzzles: 6,
        xp: 55,
        schatzSticker: 2,
        marktSticker: 1,
        muenzen: 44,
        duellSiege: 2,
        duellLiga: 1,
        duellUrkunden: 1,
        lernstand: Lernstand(klasse: 2, fenster: <bool>[true, true, false]),
      );
      const abgebrochenerStand = ProgressState(
        solvedPuzzles: 15,
        xp: 999,
        schatzSticker: 4,
        marktSticker: 4,
        muenzen: 250,
        duellSiege: 0,
        duellLiga: 3,
        duellUrkunden: 4,
        lernstand: Lernstand(klasse: 4, fenster: <bool>[false]),
      );

      final store1 = DriftProgressStore.datei(
        datei,
        vorAbschlussDerTransaktion: () {
          if (abbruchAktiv) {
            throw StateError('Simulierter Taskkill mitten im Speichern');
          }
        },
      );

      // 1. Ersten guten Stand vollständig committen.
      await store1.speichern(letzterGuterStand);

      // 2. Zweiten Schreibvorgang mitten in der Transaktion abbrechen –
      //    zu diesem Zeitpunkt waren kinder & sticker bereits neu geschrieben.
      abbruchAktiv = true;
      await expectLater(
        () => store1.speichern(abgebrochenerStand),
        throwsA(isA<StateError>()),
      );
      await store1.schliessen();

      // 3. Neustart mit neuer Store-Instanz: der letzte gute Stand ist
      //    vollständig und unverfälscht vorhanden.
      final store2 = DriftProgressStore.datei(datei);
      addTearDown(store2.schliessen);
      expect(await store2.laden(), equals(letzterGuterStand));
    });

    test('ProgressController meldet abgebrochenes Speichern an den '
        'Fehlermelder, stürzt nicht ab und Neustart lädt den letzten guten '
        'Stand', () async {
      final datei = dbDatei();
      var abbruchAktiv = false;
      final gemeldeteFehler = <Object>[];

      final store1 = DriftProgressStore.datei(
        datei,
        vorAbschlussDerTransaktion: () {
          if (abbruchAktiv) {
            throw StateError('Abbruch mitten im Speichern');
          }
        },
      );

      final controller1 = await ProgressController.ladenAusStore(
        store1,
        fehlerMelder: (fehler, _) => gemeldeteFehler.add(fehler),
      );
      controller1.onPuzzleSolved();
      controller1.onSchatzRundeAbgeschlossen(xp: 9);
      await controller1.ausstehendeSpeicherungen;
      final guterStand = controller1.state;

      // Jetzt bricht das nächste Speichern mitten in der Transaktion ab.
      abbruchAktiv = true;
      controller1.onMarktRundeAbgeschlossen(xp: 5, muenzen: 12);
      await controller1.ausstehendeSpeicherungen;

      expect(gemeldeteFehler, hasLength(1));
      expect(gemeldeteFehler.single, isA<StateError>());

      controller1.dispose();
      await store1.schliessen();

      // Neustart liest den letzten vollständig committeten Stand.
      final store2 = DriftProgressStore.datei(datei);
      addTearDown(store2.schliessen);
      final controller2 = await ProgressController.ladenAusStore(store2);
      addTearDown(controller2.dispose);

      expect(controller2.state, equals(guterStand));
    });
  });

  group('Selbstheilung bei beschädigter Datenbankdatei', () {
    test('defekte fortschritt.db wird nach fortschritt.db.defekt umbenannt, '
        'Fehler wird gemeldet, App startet leer und kann danach wieder '
        'speichern', () async {
      final datei = dbDatei();
      final walDatei = File('${datei.path}-wal');
      final shmDatei = File('${datei.path}-shm');
      datei.writeAsBytesSync('KEINE GUELTIGE SQLITE DATEI!!!'.codeUnits);
      walDatei.writeAsBytesSync('kaputtes wal'.codeUnits);
      shmDatei.writeAsBytesSync('kaputtes shm'.codeUnits);

      final gemeldeteFehler = <Object>[];
      final store = DriftProgressStore.datei(
        datei,
        fehlerMelder: (fehler, _) => gemeldeteFehler.add(fehler),
      );
      addTearDown(store.schliessen);

      final geladen = await store.laden();

      expect(geladen, isNull);
      expect(gemeldeteFehler, hasLength(1));
      final defektDatei = File('${datei.path}${DriftProgressStore.defektEndung}');
      expect(defektDatei.existsSync(), isTrue);
      expect(defektDatei.readAsStringSync(), 'KEINE GUELTIGE SQLITE DATEI!!!');
      expect(walDatei.existsSync(), isFalse);
      expect(shmDatei.existsSync(), isFalse);

      // Danach funktioniert normales Speichern und erneutes Laden auf einer
      // frischen Datenbank.
      await store.speichern(vollerStand);
      expect(await store.laden(), equals(vollerStand));
    });
  });

  group('Reset „Nochmal von vorn“', () {
    test('zuruecksetzen leert die Datenbank dauerhaft über Neustart hinweg',
        () async {
      final datei = dbDatei();
      final store1 = DriftProgressStore.datei(datei);
      final controller1 = await ProgressController.ladenAusStore(store1);

      controller1.onPuzzleSolved();
      controller1.onSchatzRundeAbgeschlossen(xp: 10);
      controller1.onMarktRundeAbgeschlossen(xp: 5, muenzen: 8);
      controller1.onDuellRundeAbgeschlossen(sieg: true);
      controller1.erfasseMatheAntwort(true);
      await controller1.ausstehendeSpeicherungen;
      expect(await store1.laden(), isNotNull);

      controller1.resetAll();
      await controller1.ausstehendeSpeicherungen;

      expect(controller1.state, equals(const ProgressState()));
      expect(await store1.laden(), isNull);
      controller1.dispose();
      await store1.schliessen();

      // Neustart nach „Nochmal von vorn“: Stand bleibt leer.
      final store2 = DriftProgressStore.datei(datei);
      addTearDown(store2.schliessen);
      final controller2 = await ProgressController.ladenAusStore(store2);
      addTearDown(controller2.dispose);

      expect(await store2.laden(), isNull);
      expect(controller2.state, equals(const ProgressState()));
    });
  });

  group('ProgressController – Persistenz-Integration & Reihenfolge', () {
    test('alle Spiel-Übergänge schreiben geordnet in den Store und überleben '
        'Neustart', () async {
      final store = DriftProgressStore.inMemory();
      addTearDown(store.schliessen);

      final c1 = await ProgressController.ladenAusStore(store);
      c1.onPuzzleSolved();
      c1.onPuzzleSolved();
      c1.onSchatzRundeAbgeschlossen(xp: 8);
      c1.onMarktRundeAbgeschlossen(xp: 4, muenzen: 9);
      for (var i = 0; i < 3; i++) {
        c1.onDuellRundeAbgeschlossen(sieg: true);
      }
      // Issue 8: Erst zwei falsche (drei in Folge wären ein Abstieg), dann
      // 16 richtige – ein Aufstieg.
      for (var i = 0; i < Lernstand.abstiegsSchwelle - 1; i++) {
        c1.erfasseMatheAntwort(false);
      }
      for (var i = 0; i < Lernstand.aufstiegsSchwelle; i++) {
        c1.erfasseMatheAntwort(true);
      }
      await c1.ausstehendeSpeicherungen;
      final erwartet = c1.state;
      c1.dispose();

      final c2 = await ProgressController.ladenAusStore(store);
      addTearDown(c2.dispose);

      expect(c2.state, equals(erwartet));
      expect(c2.solvedPuzzles, 2);
      expect(c2.schatzSticker, 1);
      expect(c2.marktSticker, 1);
      expect(c2.duellLiga, 1);
      expect(c2.duellUrkunden, 1);
      // 16 von 20 richtigen (Issue 8): ein Aufstieg – aus der bisherigen
      // Startstufe Klasse 1 in Klasse 2.
      expect(c2.klasse, Lernstand.startStufe + 1);
    });

    test('Schreib-Reihenfolge bleibt auch bei langsamem erstem Schreiben '
        'erhalten (Puzzle + sofortiges resetAll → leer)', () async {
      final erstesSchreiben = Completer<void>();
      final inner = InMemoryProgressStore();
      var schreibAufrufe = 0;
      final langsamerStore = _VerzoegerterStore(
        inner,
        beiSpeichern: (zustand) async {
          schreibAufrufe++;
          if (schreibAufrufe == 1) {
            await erstesSchreiben.future;
          }
          await inner.speichern(zustand);
        },
      );

      final controller = ProgressController(store: langsamerStore);
      addTearDown(controller.dispose);

      controller.onPuzzleSolved();
      controller.resetAll();

      erstesSchreiben.complete();
      await controller.ausstehendeSpeicherungen;

      expect(await inner.laden(), isNull);
    });

    test('InMemoryProgressStore unterstützt laden, speichern und zuruecksetzen',
        () async {
      final store = InMemoryProgressStore();
      expect(await store.laden(), isNull);

      await store.speichern(vollerStand);
      expect(await store.laden(), equals(vollerStand));

      await store.zuruecksetzen();
      expect(await store.laden(), isNull);
    });

    test('ein fehlgeschlagenes Schreiben blockiert nachfolgende Speicherungen '
        'nicht', () async {
      final inner = InMemoryProgressStore();
      var ersterFehler = true;
      final gemeldet = <Object>[];
      final store = _VerzoegerterStore(
        inner,
        beiSpeichern: (zustand) async {
          if (ersterFehler) {
            ersterFehler = false;
            throw StateError('Einmaliger Schreibfehler');
          }
          await inner.speichern(zustand);
        },
      );

      final controller = ProgressController(
        store: store,
        fehlerMelder: (fehler, _) => gemeldet.add(fehler),
      );
      addTearDown(controller.dispose);

      controller.onPuzzleSolved(); // schlägt fehl
      controller.onPuzzleSolved(); // muss trotzdem committen
      await controller.ausstehendeSpeicherungen;

      expect(gemeldet, hasLength(1));
      expect((await inner.laden())?.solvedPuzzles, 2);
    });
  });
}

class _VerzoegerterStore implements ProgressStore {
  _VerzoegerterStore(this._inner, {required this.beiSpeichern});

  final ProgressStore _inner;
  final Future<void> Function(ProgressState zustand) beiSpeichern;

  @override
  Future<ProgressState?> laden() => _inner.laden();

  @override
  Future<void> speichern(ProgressState zustand) => beiSpeichern(zustand);

  @override
  Future<void> zuruecksetzen() => _inner.zuruecksetzen();

  @override
  Future<void> schliessen() => _inner.schliessen();
}
