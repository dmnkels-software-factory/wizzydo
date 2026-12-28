import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart'
    show MigrationStrategy, Migrator, OpeningDetails;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/data/welt_wahl.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/fortschritt_db.dart';
import 'package:lernolino/progress/ladefehler.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/welten/sticker_welt.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

import 'progress/fortschritt_helfer.dart';

/// `DriftProgressStore.laden()` bei Fehlern (Issue #87 AP1/AP3): Nur eine echt
/// beschädigte Datei wird nach `fortschritt.db.defekt` umbenannt (K4);
/// vorübergehende Fehler werden wiederholt, ohne dass die Datei angerührt
/// wird (K1); sind die Wiederholungen erschöpft, startet die App ohne
/// Spielstand auf einer In-Memory-DB und `fortschritt.db` bleibt auch nach
/// einer Sitzung byte-identisch erhalten (K2). Das Schreib-Gate gilt ebenso
/// für „sonstige“ Fehler (z. B. eine fehlgeschlagene Migration, AP2 zeigt
/// dort den Hinweis). Bei erneuter Beschädigung bleibt eine vorhandene
/// `.defekt`-Sicherung erhalten und es entsteht `.defekt-2` (K5).
void main() {
  late Directory tempOrdner;

  setUp(() {
    tempOrdner = Directory.systemTemp.createTempSync('wizzydo_laden_');
  });

  tearDown(() {
    if (tempOrdner.existsSync()) {
      tempOrdner.deleteSync(recursive: true);
    }
  });

  File dbDatei([String name = DriftProgressStore.dateiName]) =>
      File('${tempOrdner.path}/$name');

  File defektDatei(File datei, [int nummer = 1]) => File(
    '${datei.path}${DriftProgressStore.defektEndung}'
    '${nummer == 1 ? '' : '-$nummer'}',
  );

  /// Legt einen vollen Stand in einer frischen Datei ab und schließt den
  /// Store – so sieht `fortschritt.db` vor einem App-Start aus.
  Future<void> schreibeStand(File datei) async {
    final store = DriftProgressStore.datei(datei);
    await store.speichern(vollerStand);
    await store.schliessen();
  }

  /// Warte-Doppel: löst sofort auf, protokolliert die Dauer und ruft nach dem
  /// [n]-ten Warten [nachWarten] auf (z. B. Sperre freigeben).
  LadeWarte warteDoppel(
    List<Duration> protokoll, {
    int? nach,
    void Function()? nachWarten,
  }) {
    var aufrufe = 0;
    return (dauer) async {
      aufrufe++;
      protokoll.add(dauer);
      if (nach != null && aufrufe == nach) nachWarten?.call();
    };
  }

  SqliteException busy([String meldung = 'database is locked']) =>
      SqliteException(extendedResultCode: 5, message: meldung);

  group('K4/K5 – echt beschädigte Datei wird umbenannt, Sicherungen bleiben', () {
    test('"file is not a database": fortschritt.db → fortschritt.db.defekt, '
        'leerer Start, Klasse beschädigt, ein Versuch, danach frische DB',
        () async {
      final datei = dbDatei();
      datei.writeAsBytesSync('KEINE GUELTIGE SQLITE DATEI!!!'.codeUnits);
      final gemeldet = <Object>[];
      final wartungen = <Duration>[];
      final store = DriftProgressStore.datei(
        datei,
        fehlerMelder: (fehler, _) => gemeldet.add(fehler),
        warte: warteDoppel(wartungen),
      );
      addTearDown(store.schliessen);

      expect(await store.ladenMitErgebnis(), equals(
        const LadeErgebnis(
          modus: SitzungsModus.normal,
          klasse: LadeFehlerKlasse.beschaedigt,
          versuche: 1,
        ),
      ));
      expect(store.sitzungsModus, SitzungsModus.normal);
      expect(store.schreibtInDatei, isTrue);
      expect(gemeldet, hasLength(1));
      expect(gemeldet.single, isA<SqliteException>());
      expect(wartungen, isEmpty, reason: 'Beschädigung wird nicht wiederholt');
      expect(defektDatei(datei).existsSync(), isTrue);
      expect(defektDatei(datei).readAsStringSync(), 'KEINE GUELTIGE SQLITE DATEI!!!');
      expect(datei.existsSync(), isFalse);

      // Danach funktioniert normales Speichern und erneutes Laden auf einer
      // frischen Datenbank (erst der nächste Zugriff legt die Datei neu an).
      expect(await store.laden(), isNull);
      expect(store.ladeErgebnis.modus, SitzungsModus.normal);
      expect(store.ladeErgebnis.versuche, 1);
      expect(datei.existsSync(), isTrue);

      // Frische Datei-DB: speichern und laden funktionieren wieder.
      await store.speichern(vollerStand);
      expect(await store.laden(), equals(vollerStand));
    });

    test('sicherungZiel: ohne Sicherung fortschritt.db.defekt, sonst die '
        'niedrigste freie Nummer (-2, -3 …); ein Verzeichnis zählt als '
        'vergeben', () {
      final basis = File('/app/support/${DriftProgressStore.dateiName}');
      expect(
        DriftProgressStore.sicherungZiel(basis).path,
        '/app/support/${DriftProgressStore.dateiName}.defekt',
      );

      final ordner = Directory('${tempOrdner.path}/sicherung')..createSync();
      final lokaleBasis = File('${ordner.path}/fortschritt.db');
      expect(
        DriftProgressStore.sicherungZiel(lokaleBasis).path,
        '${lokaleBasis.path}.defekt',
        reason: 'ohne Sicherung: .defekt',
      );

      File('${lokaleBasis.path}.defekt').writeAsStringSync('alt');
      expect(
        DriftProgressStore.sicherungZiel(lokaleBasis).path,
        '${lokaleBasis.path}.defekt-2',
        reason: '.defekt vergeben: -2',
      );

      File('${lokaleBasis.path}.defekt-3').writeAsStringSync('drei');
      expect(
        DriftProgressStore.sicherungZiel(lokaleBasis).path,
        '${lokaleBasis.path}.defekt-2',
        reason: 'niedrigste freie Nummer, nicht die höchste + 1',
      );

      File('${lokaleBasis.path}.defekt-2').writeAsStringSync('zwei');
      expect(
        DriftProgressStore.sicherungZiel(lokaleBasis).path,
        '${lokaleBasis.path}.defekt-4',
        reason: '-2 und -3 vergeben: -4',
      );

      Directory('${lokaleBasis.path}.defekt-4').createSync();
      expect(
        DriftProgressStore.sicherungZiel(lokaleBasis).path,
        '${lokaleBasis.path}.defekt-5',
        reason: 'ein Verzeichnis unter dem Namen zählt als vergeben',
      );
    });

    test('K5 – erneute Beschädigung bei vorhandener .defekt: die alte '
        'Sicherung bleibt byte-identisch, es entsteht fortschritt.db.defekt-2, '
        'danach -3; nichts wird gelöscht oder überschrieben', () async {
      final datei = dbDatei();
      const schrott1 = 'ERSTER SCHROTT';
      const schrott2 = 'ZWEITER SCHROTT';
      const schrott3 = 'DRITTER SCHROTT';
      const beschaedigt = LadeErgebnis(
        modus: SitzungsModus.normal,
        klasse: LadeFehlerKlasse.beschaedigt,
        versuche: 1,
      );

      // Erste Beschädigung: fortschritt.db → .defekt (bisheriges Verhalten).
      datei.writeAsStringSync(schrott1);
      final store1 = DriftProgressStore.datei(datei, fehlerMelder: (_, _) {});
      addTearDown(store1.schliessen);
      expect(await store1.ladenMitErgebnis(), equals(beschaedigt));
      expect(defektDatei(datei).readAsStringSync(), schrott1);
      expect(defektDatei(datei, 2).existsSync(), isFalse);
      // Das Kind spielt: frische Datei mit Stand entsteht.
      await store1.speichern(vollerStand);
      await store1.schliessen();
      final hash1 = sha256.convert(defektDatei(datei).readAsBytesSync());
      expect(datei.existsSync(), isTrue);

      // Zweite Beschädigung (Datei mit neuem Schrott überschrieben).
      datei.writeAsStringSync(schrott2);
      final store2 = DriftProgressStore.datei(datei, fehlerMelder: (_, _) {});
      addTearDown(store2.schliessen);
      expect(await store2.ladenMitErgebnis(), equals(beschaedigt));
      expect(
        defektDatei(datei).readAsStringSync(),
        schrott1,
        reason: 'die alte Sicherung bleibt erhalten',
      );
      expect(sha256.convert(defektDatei(datei).readAsBytesSync()), hash1,
          reason: 'alte Sicherung byte-identisch');
      expect(defektDatei(datei, 2).readAsStringSync(), schrott2,
          reason: 'neue Sicherung unter -2');
      expect(datei.existsSync(), isFalse);
      expect(defektDatei(datei, 3).existsSync(), isFalse);
      await store2.speichern(const ProgressState(solvedPuzzles: 2));
      await store2.schliessen();

      // Dritte Beschädigung: -3.
      datei.writeAsStringSync(schrott3);
      final store3 = DriftProgressStore.datei(datei, fehlerMelder: (_, _) {});
      addTearDown(store3.schliessen);
      expect(await store3.ladenMitErgebnis(), equals(beschaedigt));
      expect(defektDatei(datei).readAsStringSync(), schrott1);
      expect(defektDatei(datei, 2).readAsStringSync(), schrott2);
      expect(defektDatei(datei, 3).readAsStringSync(), schrott3);
      expect(datei.existsSync(), isFalse);

      // Danach leerer Start und wieder nutzbar.
      expect(await store3.laden(), isNull);
      expect(store3.sitzungsModus, SitzungsModus.normal);
      await store3.speichern(const ProgressState(solvedPuzzles: 5, xp: 3));
      expect(
        await store3.laden(),
        equals(const ProgressState(solvedPuzzles: 5, xp: 3)),
      );
    });

    test('ist fortschritt.db.defekt ein nicht leeres Verzeichnis, bleibt es '
        'erhalten und die Sicherung landet unter .defekt-2', () async {
      final datei = dbDatei();
      datei.writeAsStringSync('KEINE GUELTIGE SQLITE DATEI!!!');
      final blockierendesZiel = Directory(defektDatei(datei).path)..createSync();
      File('${blockierendesZiel.path}/x').writeAsStringSync('y');

      final store = DriftProgressStore.datei(datei, fehlerMelder: (_, _) {});
      addTearDown(store.schliessen);

      expect(await store.ladenMitErgebnis(), equals(
        const LadeErgebnis(
          modus: SitzungsModus.normal,
          klasse: LadeFehlerKlasse.beschaedigt,
          versuche: 1,
        ),
      ));
      expect(
        File('${blockierendesZiel.path}/x').readAsStringSync(),
        'y',
        reason: 'das Verzeichnis unter .defekt bleibt unangetastet',
      );
      expect(
        defektDatei(datei, 2).readAsStringSync(),
        'KEINE GUELTIGE SQLITE DATEI!!!',
      );
      expect(datei.existsSync(), isFalse);
    });
  });

  group('K1 – vorübergehender Fehler wird wiederholt, nicht verworfen', () {
    test('zweimal SQLITE_BUSY, dann Erfolg: Stand geladen, kein .defekt, '
        'drei Versuche mit 500 ms Abstand, Fehler gemeldet', () async {
      final datei = dbDatei();
      await schreibeStand(datei);
      final hashVorher = sha256.convert(datei.readAsBytesSync());

      final gemeldet = <Object>[];
      final wartungen = <Duration>[];
      var oeffnungen = 0;
      final store = DriftProgressStore.datei(
        datei,
        fehlerMelder: (fehler, _) => gemeldet.add(fehler),
        warte: warteDoppel(wartungen),
        oeffner: (f) async {
          oeffnungen++;
          if (oeffnungen <= 2) throw busy();
          return FortschrittDb.datei(f);
        },
      );
      addTearDown(store.schliessen);

      final stand = await store.laden();

      expect(stand, equals(vollerStand));
      expect(store.ladeErgebnis.modus, SitzungsModus.normal);
      expect(store.ladeErgebnis.klasse, isNull);
      expect(store.ladeErgebnis.versuche, 3);
      expect(oeffnungen, 3);
      expect(wartungen, equals(const <Duration>[
        DriftProgressStore.wartezeit,
        DriftProgressStore.wartezeit,
      ]));
      expect(DriftProgressStore.wartezeit, const Duration(milliseconds: 500));
      // Wiederholte Fehler derselben Klasse melden sich nur einmal (Bremse).
      expect(gemeldet, hasLength(1));
      expect(gemeldet.single, isA<SqliteException>());
      expect(klassifiziereLadeFehler(gemeldet.single),
          LadeFehlerKlasse.voruebergehend);
      expect(defektDatei(datei).existsSync(), isFalse);
      expect(datei.existsSync(), isTrue);
      expect(sha256.convert(datei.readAsBytesSync()), hashVorher,
          reason: 'Wiederholungen ändern die Datei nicht');
      // Danach ist die Datei-DB aktiv und speichert normal.
      expect(store.schreibtInDatei, isTrue);
      await store.speichern(const ProgressState(solvedPuzzles: 7));
      expect(await store.laden(), equals(const ProgressState(solvedPuzzles: 7)));
    });

    test('echte Sperre: zweite Verbindung hält fortschritt.db exklusiv '
        '(locking_mode = EXCLUSIVE, BEGIN EXCLUSIVE); nach Freigabe (Schließen '
        'der Sperre) im dritten Versuch erscheint der gespeicherte Stand, '
        'kein .defekt', () async {
      final datei = dbDatei();
      await schreibeStand(datei);

      // Hinweis zum Verhalten von SQLite: Eine Verbindung im exklusiven
      // Sperrmodus gibt ihre Sperre erst mit dem Schließen frei (ein
      // ROLLBACK allein reicht nicht); die Sperre „endet“ hier also durch
      // close.
      var sperre = sqlite3.open(datei.path);
      addTearDown(() {
        try {
          sperre.execute('ROLLBACK');
        } on Object {
          // Sperre war schon freigegeben.
        }
        sperre.close();
      });
      sperre.execute('PRAGMA locking_mode = EXCLUSIVE');
      sperre.execute('BEGIN EXCLUSIVE');

      final gemeldet = <Object>[];
      final wartungen = <Duration>[];
      final store = DriftProgressStore.datei(
        datei,
        fehlerMelder: (fehler, _) => gemeldet.add(fehler),
        warte: warteDoppel(
          wartungen,
          nach: 2,
          nachWarten: () {
            sperre.execute('ROLLBACK');
            sperre.close();
            // Ersatzverbindung, damit das tearDown keine geschlossene
            // Datenbank erneut schließt.
            sperre = sqlite3.open(':memory:');
          },
        ),
      );
      addTearDown(store.schliessen);

      final stand = await store.laden();

      expect(stand, equals(vollerStand));
      expect(store.ladeErgebnis, equals(
        const LadeErgebnis(modus: SitzungsModus.normal, versuche: 3),
      ));
      expect(wartungen, hasLength(2));
      expect(gemeldet, hasLength(1), reason: 'Bremse: ein Bericht je Klasse');
      expect(
        gemeldet.map(klassifiziereLadeFehler),
        everyElement(LadeFehlerKlasse.voruebergehend),
      );
      expect(defektDatei(datei).existsSync(), isFalse);
      expect(datei.existsSync(), isTrue);
    });

    test('endet die Störung nach dem ersten Versuch, gibt es genau eine '
        'Wartezeit und zwei Versuche', () async {
      final datei = dbDatei();
      await schreibeStand(datei);
      final wartungen = <Duration>[];
      var oeffnungen = 0;
      final store = DriftProgressStore.datei(
        datei,
        fehlerMelder: (_, _) {},
        warte: warteDoppel(wartungen),
        oeffner: (f) async {
          oeffnungen++;
          if (oeffnungen == 1) {
            throw const FileSystemException('Datei kurz gesperrt');
          }
          return FortschrittDb.datei(f);
        },
      );
      addTearDown(store.schliessen);

      expect(await store.laden(), equals(vollerStand));
      expect(store.ladeErgebnis.versuche, 2);
      expect(wartungen, equals(const <Duration>[DriftProgressStore.wartezeit]));
      expect(defektDatei(datei).existsSync(), isFalse);
    });
  });

  group('K2 – Wiederholungen erschöpft: App ohne Spielstand, Datei bleibt', () {
    test('sechsmal SQLITE_BUSY über den Öffner: ohneSpielstand nach sechs '
        'Versuchen und fünf Wartezeiten; Datei bleibt auch nach speichern, '
        'zuruecksetzen, Welt-Wahl und zweitem laden byte-identisch; nächster '
        'Start lädt den Stand', () async {
      final datei = dbDatei();
      await schreibeStand(datei);
      final hashVorher = sha256.convert(datei.readAsBytesSync());
      final walVorher = File('${datei.path}-wal').existsSync()
          ? sha256.convert(File('${datei.path}-wal').readAsBytesSync())
          : null;

      final gemeldet = <Object>[];
      final wartungen = <Duration>[];
      var oeffnungen = 0;
      final store = DriftProgressStore.datei(
        datei,
        fehlerMelder: (fehler, _) => gemeldet.add(fehler),
        warte: warteDoppel(wartungen),
        oeffner: (f) async {
          oeffnungen++;
          throw busy();
        },
      );

      // Kurze Spielsitzung über den Controller-Pfad des Stores.
      expect(await store.laden(), isNull);
      expect(store.ladeErgebnis.modus, SitzungsModus.ohneSpielstand);
      expect(store.ladeErgebnis.klasse, LadeFehlerKlasse.voruebergehend);
      expect(store.ladeErgebnis.versuche, DriftProgressStore.wiederholungen + 1);
      expect(oeffnungen, 6);
      expect(wartungen, hasLength(5));
      expect(wartungen, everyElement(DriftProgressStore.wartezeit));
      expect(gemeldet, hasLength(1),
          reason: 'sechs Versuche, aber ein Bericht je Fehlerklasse (Bremse)');
      expect(store.schreibtInDatei, isFalse);
      expect(defektDatei(datei).existsSync(), isFalse);

      await store.speichern(const ProgressState(solvedPuzzles: 9, xp: 99));
      await store.speichern(const ProgressState(solvedPuzzles: 10, xp: 100));
      await store.zuruecksetzen();
      await store.speichern(const ProgressState(solvedPuzzles: 1));
      // Der Welt-Wahl-Speicher teilt sich die (Ersatz-)DB – auch er schreibt
      // nur in den Speicher.
      final weltStore = DriftStickerWeltStore.mitDatenbankLieferant(
        store.oeffneDatenbank,
      );
      await weltStore.write(StickerWelt.prinzessinnen);
      expect(await weltStore.read(), StickerWelt.prinzessinnen);

      // Zweites laden in derselben Sitzung: bleibt im Speicher, Modus bleibt.
      expect(await store.laden(), equals(const ProgressState(solvedPuzzles: 1)));
      expect(store.sitzungsModus, SitzungsModus.ohneSpielstand);
      expect(oeffnungen, 6, reason: 'kein weiterer Zugriff auf die Datei');
      expect(datei.existsSync(), isTrue);
      expect(
        sha256.convert(datei.readAsBytesSync()),
        hashVorher,
        reason: 'fortschritt.db ist nach der Sitzung byte-identisch',
      );
      expect(
        File('${datei.path}-wal').existsSync()
            ? sha256.convert(File('${datei.path}-wal').readAsBytesSync())
            : null,
        walVorher,
        reason: 'auch die WAL-Datei bleibt unverändert',
      );

      await store.schliessen();

      // Nächster Start (Sperre weg): der gespeicherte Stand erscheint.
      final store2 = DriftProgressStore.datei(datei);
      addTearDown(store2.schliessen);
      expect(await store2.laden(), equals(vollerStand));
      expect(store2.sitzungsModus, SitzungsModus.normal);
    });

    test('echte Sperre über alle sechs Versuche: ohneSpielstand, Datei '
        'byte-identisch; nach Freigabe lädt der nächste Start den Stand',
        () async {
      final datei = dbDatei();
      await schreibeStand(datei);
      final hashVorher = sha256.convert(datei.readAsBytesSync());

      final sperre = sqlite3.open(datei.path);
      sperre.execute('PRAGMA locking_mode = EXCLUSIVE');
      sperre.execute('BEGIN EXCLUSIVE');

      final gemeldet = <Object>[];
      final wartungen = <Duration>[];
      final store = DriftProgressStore.datei(
        datei,
        fehlerMelder: (fehler, _) => gemeldet.add(fehler),
        warte: warteDoppel(wartungen),
      );

      expect(await store.laden(), isNull);
      expect(store.ladeErgebnis.modus, SitzungsModus.ohneSpielstand);
      expect(store.ladeErgebnis.klasse, LadeFehlerKlasse.voruebergehend);
      expect(store.ladeErgebnis.versuche, 6);
      expect(wartungen, hasLength(5));
      expect(gemeldet, hasLength(1), reason: 'ein Bericht je Fehlerklasse');
      expect(
        gemeldet.map(klassifiziereLadeFehler),
        everyElement(LadeFehlerKlasse.voruebergehend),
      );
      await store.speichern(const ProgressState(solvedPuzzles: 3, xp: 5));
      expect(sha256.convert(datei.readAsBytesSync()), hashVorher);
      expect(defektDatei(datei).existsSync(), isFalse);
      await store.schliessen();

      sperre.execute('ROLLBACK');
      sperre.close();

      final store2 = DriftProgressStore.datei(datei);
      addTearDown(store2.schliessen);
      expect(await store2.laden(), equals(vollerStand));
    });
  });

  group('Schreib-Gate für „sonstige“ Fehler (AP2 zeigt hier den Hinweis)', () {
    /// Öffner-Doppel mit einer Datenbank, deren Migration v2→v3 wirft – so
    /// wie eine fehlgeschlagene künftige Migration.
    Future<FortschrittDb> werfendeMigration(File f) async =>
        _WerfendeMigrationsDb(f);

    test('fehlgeschlagene Migration: mitHinweis, kein .defekt, Datei bleibt '
        'auch nach speichern/zuruecksetzen byte-identisch, nächster Start '
        '(mit gesunder Migration) lädt den Stand', () async {
      final datei = dbDatei();
      await schreibeStand(datei);
      // Datei auf Schema 2 zurückstufen, damit die Migration v2→v3 läuft.
      final roh = sqlite3.open(datei.path);
      roh.execute('PRAGMA user_version = 2');
      roh.close();
      final hashVorher = sha256.convert(datei.readAsBytesSync());

      final gemeldet = <Object>[];
      final wartungen = <Duration>[];
      final store = DriftProgressStore.datei(
        datei,
        fehlerMelder: (fehler, _) => gemeldet.add(fehler),
        warte: warteDoppel(wartungen),
        oeffner: werfendeMigration,
      );

      expect(await store.laden(), isNull);
      expect(store.ladeErgebnis.modus, SitzungsModus.mitHinweis);
      expect(store.ladeErgebnis.klasse, LadeFehlerKlasse.sonstig);
      expect(store.ladeErgebnis.ursache, isA<StateError>());
      expect(store.ladeErgebnis.versuche, 1);
      expect(wartungen, isEmpty, reason: 'sonstige Fehler werden nicht wiederholt');
      expect(gemeldet, hasLength(1));
      expect(store.schreibtInDatei, isFalse);
      expect(defektDatei(datei).existsSync(), isFalse);
      expect(datei.existsSync(), isTrue);

      await store.speichern(const ProgressState(solvedPuzzles: 12));
      await store.zuruecksetzen();
      expect(await store.laden(), isNull);
      expect(store.sitzungsModus, SitzungsModus.mitHinweis);
      expect(sha256.convert(datei.readAsBytesSync()), hashVorher);
      await store.schliessen();

      // Nächster Start mit gesunder Migration: Stand (noch auf Schema 2) wird
      // migriert und geladen.
      final store2 = DriftProgressStore.datei(datei);
      addTearDown(store2.schliessen);
      expect(await store2.laden(), equals(vollerStand));
      expect(store2.sitzungsModus, SitzungsModus.normal);
    });

    test('scheitert das Umbenennen im Beschädigungsfall (hier: der Name der '
        'Sicherung überschreitet die maximale Namenslänge des Dateisystems, '
        'wie in einem schreibgeschützten Verzeichnis), bleibt die Datei '
        'unangetastet und die App startet ohne Spielstand', () async {
      // 250 Zeichen Dateiname + „.defekt“ = 257 > NAME_MAX (255): Das
      // Umbenennen scheitert zuverlässig mit ENAMETOOLONG – unabhängig von
      // den Rechten im Temp-Verzeichnis. Die Datei selbst (250 Zeichen) und
      // ihre Nebendateien (-wal/-shm, 254 Zeichen) liegen noch im Rahmen.
      final datei = dbDatei('x' * 250);
      datei.writeAsBytesSync('KEINE GUELTIGE SQLITE DATEI!!!'.codeUnits);

      final gemeldet = <Object>[];
      final store = DriftProgressStore.datei(
        datei,
        fehlerMelder: (fehler, _) => gemeldet.add(fehler),
      );
      addTearDown(store.schliessen);

      expect(await store.laden(), isNull);
      expect(store.ladeErgebnis.modus, SitzungsModus.ohneSpielstand);
      expect(store.ladeErgebnis.klasse, LadeFehlerKlasse.beschaedigt);
      expect(store.schreibtInDatei, isFalse);
      expect(datei.existsSync(), isTrue, reason: 'Datei bleibt unangetastet');
      expect(datei.readAsStringSync(), 'KEINE GUELTIGE SQLITE DATEI!!!');
      expect(gemeldet.length, greaterThanOrEqualTo(2),
          reason: 'Beschädigung und gescheitertes Umbenennen sind gemeldet');
      expect(
        gemeldet.last,
        isA<FileSystemException>(),
        reason: 'Szenario: das Umbenennen selbst scheitert (rename)',
      );
      expect(
        gemeldet.whereType<SqliteException>(),
        hasLength(1),
        reason: 'ein Beschädigungsbericht, trotz zweier Meldungen',
      );

      await store.speichern(vollerStand);
      expect(datei.readAsStringSync(), 'KEINE GUELTIGE SQLITE DATEI!!!');
      expect(store.ladeErgebnis.modus, SitzungsModus.ohneSpielstand);
    });
  });

  group('Ablagen ohne Datei', () {
    test('inMemory: laden ist normal, ein Versuch, speichern lädt wieder',
        () async {
      final store = DriftProgressStore.inMemory();
      addTearDown(store.schliessen);

      expect(await store.ladenMitErgebnis(), equals(
        const LadeErgebnis(modus: SitzungsModus.normal, versuche: 1),
      ));
      await store.speichern(vollerStand);
      expect(await store.laden(), equals(vollerStand));
      expect(store.schreibtInDatei, isTrue);
      await store.schliessen();
      expect(await store.laden(), isNull, reason: 'nach schliessen frisch');
    });

    test('externe Datenbank: Fehler wird gemeldet und klassifiziert, aber '
        'nichts umbenannt (kein Dateischutz für fremde Verbindungen)', () async {
      final datei = dbDatei();
      datei.writeAsBytesSync('KEINE GUELTIGE SQLITE DATEI!!!'.codeUnits);
      final roh = FortschrittDb.datei(datei);
      addTearDown(roh.close);
      final gemeldet = <Object>[];
      final store = DriftProgressStore.mitDatenbank(
        roh,
        fehlerMelder: (fehler, _) => gemeldet.add(fehler),
      );

      expect(await store.laden(), isNull);
      expect(store.ladeErgebnis.modus, SitzungsModus.ohneSpielstand);
      expect(store.ladeErgebnis.klasse, LadeFehlerKlasse.beschaedigt);
      expect(gemeldet, hasLength(1));
      expect(datei.existsSync(), isTrue);
      expect(defektDatei(datei).existsSync(), isFalse);
    });
  });
}

/// [FortschrittDb] mit einer Migration, die beim Upgrade v2→v3 wirft – wie
/// eine fehlgeschlagene künftige Migration.
class _WerfendeMigrationsDb extends FortschrittDb {
  _WerfendeMigrationsDb(File datei) : super(NativeDatabase(datei));

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      throw StateError('Migration von $from nach $to fehlgeschlagen');
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
