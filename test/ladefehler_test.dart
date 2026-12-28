import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/progress/fortschritt_db.dart';
import 'package:lernolino/progress/ladefehler.dart';
import 'package:sqlite3/common.dart' show SqliteException;

/// Klassifikation der Ladefehler (Issue #87 AP1, Anforderung 1): Whitelist
/// der Beschädigungscodes, vorübergehende Codes über den Basiscode, alles
/// Unbekannte erhält die Datei („sonstig“).
void main() {
  group('LadeFehlerKlasse.klassifiziereLadeFehler – beschädigt (Whitelist)', () {
    test('SQLITE_CORRUPT (11) und SQLITE_NOTADB (26) gelten als beschädigt',
        () {
      expect(
        klassifiziereLadeFehler(
          SqliteException(
            extendedResultCode: 11,
            message: 'database disk image is malformed',
          ),
        ),
        LadeFehlerKlasse.beschaedigt,
      );
      expect(
        klassifiziereLadeFehler(
          SqliteException(
            extendedResultCode: 26,
            message: 'file is not a database',
          ),
        ),
        LadeFehlerKlasse.beschaedigt,
      );
    });

    test('extended Codes zählen über ihren Basiscode (SQLITE_CORRUPT_VTAB '
        '267, SQLITE_CORRUPT_SEQUENCE 523, SQLITE_CORRUPT_INDEX 779)', () {
      for (final code in const <int>[267, 523, 779]) {
        expect(
          klassifiziereLadeFehler(
            SqliteException(extendedResultCode: code, message: 'x'),
          ),
          LadeFehlerKlasse.beschaedigt,
          reason: 'Code $code',
        );
      }
    });

    test('die Meldung „file is not a database“ gilt auch ohne Code 26 als '
        'beschädigt (in Nachricht, Erklärung oder toString)', () {
      expect(
        klassifiziereLadeFehler(
          SqliteException(
            extendedResultCode: 1,
            message: 'while executing, file is not a database',
          ),
        ),
        LadeFehlerKlasse.beschaedigt,
      );
      expect(
        klassifiziereLadeFehler(
          SqliteException(
            extendedResultCode: 14,
            message: 'unable to open',
            explanation: 'File Is Not A Database',
          ),
        ),
        LadeFehlerKlasse.beschaedigt,
      );
      expect(
        klassifiziereLadeFehler(
          StateError('SqliteException(26): file is not a database'),
        ),
        LadeFehlerKlasse.beschaedigt,
      );
      expect(
        klassifiziereLadeFehler(
          StateError('database disk image is malformed'),
        ),
        LadeFehlerKlasse.beschaedigt,
      );
    });

    test('eine fehlgeschlagene Integritätsprüfung (FortschrittDateiBeschaedigt) '
        'gilt als beschädigt – bisheriges Verhalten der quick_check-Prüfung',
        () {
      expect(
        klassifiziereLadeFehler(const FortschrittDateiBeschaedigt()),
        LadeFehlerKlasse.beschaedigt,
      );
    });

    test('Hüllen werden aufgebrochen: DriftWrappedException und '
        'CouldNotRollBackException mit Beschädigung als Ursache', () {
      final corrupt = SqliteException(
        extendedResultCode: 26,
        message: 'file is not a database',
      );
      expect(
        klassifiziereLadeFehler(
          DriftWrappedException(message: 'wrap', cause: corrupt),
        ),
        LadeFehlerKlasse.beschaedigt,
      );
      expect(
        klassifiziereLadeFehler(
          CouldNotRollBackException(corrupt, StackTrace.current, corrupt),
        ),
        LadeFehlerKlasse.beschaedigt,
      );
    });
  });

  group('LadeFehlerKlasse.klassifiziereLadeFehler – vorübergehend', () {
    test('SQLITE_BUSY (5), SQLITE_LOCKED (6) und SQLITE_IOERR (10)', () {
      for (final code in const <int>[5, 6, 10]) {
        expect(
          klassifiziereLadeFehler(
            SqliteException(extendedResultCode: code, message: 'x'),
          ),
          LadeFehlerKlasse.voruebergehend,
          reason: 'Code $code',
        );
      }
    });

    test('extended Varianten zählen über den Basiscode (SQLITE_BUSY_SNAPSHOT '
        '517, SQLITE_LOCKED_SHAREDCACHE 262, SQLITE_IOERR_READ 266, '
        'SQLITE_IOERR_SHORT_READ 522, SQLITE_IOERR_WRITE 778)', () {
      for (final code in const <int>[517, 262, 266, 522, 778]) {
        expect(
          klassifiziereLadeFehler(
            SqliteException(extendedResultCode: code, message: 'x'),
          ),
          LadeFehlerKlasse.voruebergehend,
          reason: 'Code $code',
        );
      }
    });

    test('Dateisystem-Ausnahmen aus dart:io gelten als vorübergehend', () {
      expect(
        klassifiziereLadeFehler(
          const FileSystemException('Permission denied', '/x/fortschritt.db'),
        ),
        LadeFehlerKlasse.voruebergehend,
      );
      expect(
        klassifiziereLadeFehler(
          const PathNotFoundException('No such file', OSError('x'), '/y'),
        ),
        LadeFehlerKlasse.voruebergehend,
      );
      expect(
        klassifiziereLadeFehler(
          DriftWrappedException(
            message: 'wrap',
            cause: const FileSystemException('disk I/O error'),
          ),
        ),
        LadeFehlerKlasse.voruebergehend,
      );
    });
  });

  group('LadeFehlerKlasse.klassifiziereLadeFehler – sonstig (sicherer Fallback)',
      () {
    test('unbekannte SQLite-Codes (z. B. SQLITE_CANTOPEN 14, Syntaxfehler 1) '
        'erhalten die Datei', () {
      for (final code in const <int>[14, 1, 7, 8, 9, 13, 19, 20, 25]) {
        expect(
          klassifiziereLadeFehler(
            SqliteException(extendedResultCode: code, message: 'x'),
          ),
          LadeFehlerKlasse.sonstig,
          reason: 'Code $code',
        );
      }
    });

    test('Fehler aus der drift-Migration und alle anderen Ausnahmen sind '
        'sonstig', () {
      expect(
        klassifiziereLadeFehler(StateError('Migration fehlgeschlagen')),
        LadeFehlerKlasse.sonstig,
      );
      expect(
        klassifiziereLadeFehler(const FormatException('kaputt')),
        LadeFehlerKlasse.sonstig,
      );
      expect(
        klassifiziereLadeFehler(
          ArgumentError('kein Datenbankfehler'),
        ),
        LadeFehlerKlasse.sonstig,
      );
      expect(
        klassifiziereLadeFehler(
          DriftWrappedException(
            message: 'wrap',
            cause: StateError('no such table: kinder'),
          ),
        ),
        LadeFehlerKlasse.sonstig,
      );
    });
  });

  group('Echte SQLite-Fehler von einer beschädigten Datei', () {
    late Directory tempOrdner;
    setUp(() => tempOrdner = Directory.systemTemp.createTempSync('ladefehler_'));
    tearDown(() => tempOrdner.deleteSync(recursive: true));

    test('ungültige Bytes am Dateianfang liefern SQLITE_NOTADB → beschädigt',
        () async {
      final datei = File('${tempOrdner.path}/fortschritt.db');
      datei.writeAsBytesSync('KEINE GUELTIGE SQLITE DATEI!!!'.codeUnits);
      final db = FortschrittDb.datei(datei);
      addTearDown(db.close);
      Object? gefangen;
      try {
        await db.istIntakt();
      } on Object catch (e) {
        gefangen = e;
      }
      expect(gefangen, isA<SqliteException>());
      expect((gefangen! as SqliteException).resultCode, 26);
      expect(klassifiziereLadeFehler(gefangen), LadeFehlerKlasse.beschaedigt);
    });
  });
}
