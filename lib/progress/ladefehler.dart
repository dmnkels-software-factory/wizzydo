/// Fehlerklassifikation und Sitzungsmodus beim Laden des Spielstands
/// (Issue #87 AP1 „Vorübergehende Ladefehler wiederholen statt Spielstand
/// verwerfen“).
///
/// Bis zu diesem Paket hat `DriftProgressStore.laden()` **jeden** Fehler beim
/// Öffnen von `fortschritt.db` gleich behandelt: Datei nach
/// `fortschritt.db.defekt` umbenennen und leer starten. Damit konnte schon
/// eine kurz gesperrte Datei (`SQLITE_BUSY`) oder ein I/O-Fehler den Spielstand
/// endgültig vernichten – Verwerfen ist unumkehrbar, Erhalten nicht.
///
/// Deshalb klassifiziert [klassifiziereLadeFehler] jede Ausnahme in drei
/// Klassen, und nur die Klasse „beschädigt“ darf die Datei umbenennen:
/// - **beschädigt** (Whitelist): SQLite-Ergebniscodes `SQLITE_CORRUPT` (11)
///   und `SQLITE_NOTADB` (26) bzw. die Meldung „file is not a database“, sowie
///   eine fehlgeschlagene Integritätsprüfung ([FortschrittDateiBeschaedigt]).
/// - **vorübergehend**: `SQLITE_BUSY` (5), `SQLITE_LOCKED` (6), `SQLITE_IOERR`
///   (10) – erkannt über den Basiscode (`extendedResultCode & 0xFF`, damit
///   auch alle `SQLITE_IOERR_*`- und `SQLITE_BUSY_*`-Varianten zählen) – sowie
///   alle `dart:io`-Ausnahmen (`FileSystemException` u. a.).
/// - **sonstig**: alles andere, insbesondere Fehler aus der drift-Migration.
///   Unbekanntes erhält die Datei immer – der sichere Fallback.
///
/// Die Klassifikation ist eine reine Funktion ohne I/O, damit sich die
/// entscheidende Regel isoliert testen lässt.
library;

import 'dart:io' show IOException;

import 'package:drift/drift.dart'
    show CouldNotRollBackException, DriftWrappedException;
import 'package:sqlite3/common.dart' show SqliteException;

/// Art eines Fehlers beim Laden der Fortschrittsdatenbank.
enum LadeFehlerKlasse {
  /// Die Datei ist echt beschädigt (`SQLITE_CORRUPT`, `SQLITE_NOTADB`,
  /// „file is not a database“ oder fehlgeschlagene Integritätsprüfung) –
  /// einzige Klasse, die die Datei nach `fortschritt.db.defekt` umbenennt
  /// (bei bereits vorhandener Sicherung nach der nächsten freien
  /// `.defekt-N`; eine vorhandene Sicherung bleibt immer erhalten).
  beschaedigt,

  /// Vorübergehende Störung (`SQLITE_BUSY`, `SQLITE_LOCKED`, `SQLITE_IOERR`,
  /// Dateisystem-Ausnahmen): das Öffnen wird wiederholt, bevor etwas
  /// verworfen wird.
  voruebergehend,

  /// Alles andere, insbesondere Fehler aus der drift-Migration. Die Datei
  /// bleibt unverändert auf der Platte.
  sonstig,
}

/// Wie die App-Sitzung nach dem Laden läuft.
enum SitzungsModus {
  /// Normal: `fortschritt.db` ist geöffnet (oder frisch angelegt), alle
  /// Lese- und Schreibpfade gehen auf die Datei – auch nach dem Umbenennen
  /// einer echt beschädigten Datei (leerer Stand auf frischer Datei).
  normal,

  /// Die vorübergehende Störung hielt über alle Wiederholungen an: Die App
  /// startet ohne Spielstand auf einer In-Memory-Datenbank und bleibt nutzbar;
  /// `fortschritt.db` bleibt für den nächsten Start erhalten, in dieser
  /// Sitzung wird nichts hineingeschrieben.
  ohneSpielstand,

  /// Ein sonstiger Fehler (z. B. fehlgeschlagene Migration): wie
  /// [ohneSpielstand], aber der Startbildschirm zeigt einmalig einen
  /// kindgerechten Hinweis (AP2).
  mitHinweis,
}

/// Ergebnis von `DriftProgressStore.ladenMitErgebnis()`: In welchem
/// [SitzungsModus] die Sitzung läuft, aus welcher [LadeFehlerKlasse] und
/// [ursache] er ggf. entstand und wie viele Öffnungsversuche ([versuche])
/// nötig waren.
class LadeErgebnis {
  const LadeErgebnis({
    required this.modus,
    this.klasse,
    this.ursache,
    this.versuche = 1,
  });

  /// Sitzungsmodus, den die App ab jetzt nutzt.
  final SitzungsModus modus;

  /// Fehlerklasse, die zu diesem Ergebnis führte; `null` beim fehlerfreien
  /// Laden.
  final LadeFehlerKlasse? klasse;

  /// Der abgefangene Fehler des letzten Versuchs; `null` beim fehlerfreien
  /// Laden.
  final Object? ursache;

  /// Zahl der Öffnungsversuche (1 ohne Störung, sonst bis zur höchsten
  /// Wiederholung).
  final int versuche;

  @override
  bool operator ==(Object other) =>
      other is LadeErgebnis &&
      other.modus == modus &&
      other.klasse == klasse &&
      other.versuche == versuche;

  @override
  int get hashCode => Object.hash(modus, klasse, versuche);

  @override
  String toString() =>
      'LadeErgebnis($modus, klasse: $klasse, versuche: $versuche'
      '${ursache == null ? '' : ', ursache: $ursache'})';
}

/// Wirft `DriftProgressStore.laden()`, wenn `PRAGMA quick_check` die Datei
/// als strukturell beschädigt meldet – die Datei ließ sich öffnen, ist aber
/// nicht mehr intakt. Gilt als [LadeFehlerKlasse.beschaedigt].
class FortschrittDateiBeschaedigt implements Exception {
  const FortschrittDateiBeschaedigt([this.meldung = _standardMeldung]);

  static const String _standardMeldung =
      'SQLite-Integritätsprüfung (quick_check) der Fortschrittsdatenbank '
      'fehlgeschlagen.';

  /// Beschreibung der fehlgeschlagenen Prüfung (technischer Kontext).
  final String meldung;

  @override
  String toString() => 'FortschrittDateiBeschaedigt: $meldung';
}

/// SQLite-Ergebniscodes (Basiscodes) der Whitelist – Nummerierung wie in
/// der SQLite-Liste „Result and Error Codes“ (rescode).
const int sqliteCorrupt = 11;
const int sqliteNotADb = 26;
const int sqliteBusy = 5;
const int sqliteLocked = 6;
const int sqliteIoErr = 10;

/// Meldungen, die eine echt beschädigte Datei eindeutig benennen – als
/// Texterkennung für Fehler, die den Beschädigungscode nicht (mehr) tragen
/// (z. B. in eine andere Ausnahme gehüllt).
final RegExp _beschaedigungsMuster = RegExp(
  r'file is not a database|database disk image is malformed',
  caseSensitive: false,
);

/// Klassifiziert [fehler] aus dem Laden der Fortschrittsdatenbank – reine
/// Funktion ohne I/O (siehe Bibliothekskommentar für die drei Klassen).
///
/// Hüllen wie [DriftWrappedException] und [CouldNotRollBackException] werden
/// bis zur ursprünglichen Ausnahme aufgebrochen.
LadeFehlerKlasse klassifiziereLadeFehler(Object fehler) {
  var ursache = fehler;
  var tiefe = 0;
  while (tiefe < _maxHuellenTiefe) {
    if (ursache is DriftWrappedException && ursache.cause != null) {
      ursache = ursache.cause!;
    } else if (ursache is CouldNotRollBackException) {
      ursache = ursache.cause;
    } else {
      break;
    }
    tiefe++;
  }

  if (ursache is FortschrittDateiBeschaedigt) {
    return LadeFehlerKlasse.beschaedigt;
  }
  if (ursache is SqliteException) {
    final code = ursache.resultCode;
    if (code == sqliteCorrupt || code == sqliteNotADb) {
      return LadeFehlerKlasse.beschaedigt;
    }
    if (code == sqliteBusy || code == sqliteLocked || code == sqliteIoErr) {
      return LadeFehlerKlasse.voruebergehend;
    }
    if (_beschaedigungsMuster.hasMatch('${ursache.message} '
        '${ursache.explanation ?? ''}')) {
      return LadeFehlerKlasse.beschaedigt;
    }
    return LadeFehlerKlasse.sonstig;
  }
  if (ursache is IOException) {
    return LadeFehlerKlasse.voruebergehend;
  }
  if (_beschaedigungsMuster.hasMatch('$ursache')) {
    return LadeFehlerKlasse.beschaedigt;
  }
  return LadeFehlerKlasse.sonstig;
}

/// Schutz gegen zyklische Hüllen beim Aufbrechen.
const int _maxHuellenTiefe = 8;
