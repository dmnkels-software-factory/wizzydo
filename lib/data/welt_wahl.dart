import 'dart:io' show Directory, File;

import 'package:drift/drift.dart';
import 'package:path_provider/path_provider.dart'
    show getApplicationSupportDirectory;
import 'package:sqlite3/common.dart' show SqliteException;

import '../fehlerberichte/fehler_melder.dart';
import '../fehlerberichte/sentry_optionen.dart'
    show bereinigeWeltUndGeschlechtsText;
import '../progress/drift_progress_store.dart' show DriftProgressStore;
import '../progress/fortschritt_db.dart';
import '../welten/sticker_welt.dart';
import '../welten/welt_zustand.dart' show WeltFehlerMelder;

export '../progress/fortschritt_db.dart' show WeltWahlEintraege;

/// Datenzugriff für die lokal gespeicherte Sticker-Welt (Issue #38, AP1,
/// Entwurf Abschnitt 2 und 3).
///
/// Speichert ausschließlich die Singleton-Zeile `id = 1` mit dem Schlüssel der
/// gewählten Welt (`prinzessinnen` oder `fahrzeuge`) in `welt_wahl` – nie das
/// Geschlecht des Kindes.
class WeltWahlDao {
  const WeltWahlDao(this._db);

  /// Feste Zeilen-ID der Singleton-Tabelle `welt_wahl`.
  static const int zeilenId = 1;

  final FortschrittDb _db;

  /// Liest die lokal gespeicherte Wahl; `null` = noch nicht gewählt.
  Future<StickerWelt?> liesWahl() async {
    final zeile = await (_db.select(_db.weltWahlEintraege)
          ..where((t) => t.id.equals(zeilenId)))
        .getSingleOrNull();
    return StickerWelt.ausSchluessel(zeile?.welt);
  }

  /// Speichert [welt] dauerhaft in `welt_wahl` (`id = 1`).
  Future<void> speichereWahl(StickerWelt welt) async {
    await _db.into(_db.weltWahlEintraege).insertOnConflictUpdate(
      WeltWahlEintraegeCompanion.insert(
        id: const Value<int>(zeilenId),
        welt: Value<String?>(welt.schluessel),
      ),
    );
  }
}

/// Dauerhafte Ablage der Sticker-Welt in der lokalen drift/SQLite-Datenbank
/// (`fortschritt.db`, Tabelle `welt_wahl`).
///
/// Teilt sich im Produktivbetrieb über [DriftStickerWeltStore.mitDatenbankLieferant]
/// dieselbe [FortschrittDb]-Verbindung mit [DriftProgressStore], damit nur eine
/// SQLite-Verbindung auf `fortschritt.db` liegt.
class DriftStickerWeltStore implements StickerWeltStore {
  /// Produktive Ablage unter `<App-Support>/fortschritt.db`.
  DriftStickerWeltStore.standard({
    Future<Directory> Function()? verzeichnis,
    WeltFehlerMelder? fehlerMelder,
  }) : _dateiLieferant = (() async {
         final ordner = await (verzeichnis ?? getApplicationSupportDirectory)();
         return File('${ordner.path}/${DriftProgressStore.dateiName}');
       }),
       _dbLieferant = null,
       _externDb = null,
       _inMemory = false,
       _fehlerMelder = fehlerMelder ?? meldeGefangenenFehler;

  /// Dateibasierte Ablage unter einer expliziten SQLite-[datei].
  DriftStickerWeltStore.datei(
    File datei, {
    WeltFehlerMelder? fehlerMelder,
  }) : _dateiLieferant = (() async => datei),
       _dbLieferant = null,
       _externDb = null,
       _inMemory = false,
       _fehlerMelder = fehlerMelder ?? meldeGefangenenFehler;

  /// Reine In-Memory-SQLite-Ablage (Unit- und Widget-Tests ohne Dateisystem).
  DriftStickerWeltStore.inMemory({
    WeltFehlerMelder? fehlerMelder,
  }) : _dateiLieferant = null,
       _dbLieferant = null,
       _externDb = null,
       _inMemory = true,
       _fehlerMelder = fehlerMelder ?? meldeGefangenenFehler;

  /// Nutzt eine bereits bestehende [FortschrittDb]-Instanz (z. B. gemeinsame
  /// DB in Migrations- und Integrationstests).
  DriftStickerWeltStore.mitDatenbank(
    FortschrittDb datenbank, {
    WeltFehlerMelder? fehlerMelder,
  }) : _dateiLieferant = null,
       _dbLieferant = null,
       _externDb = datenbank,
       _inMemory = false,
       _fehlerMelder = fehlerMelder ?? meldeGefangenenFehler;

  /// Teilt eine von außen verwaltete Datenbankverbindung (z. B.
  /// `DriftProgressStore.oeffneDatenbank`), ohne sie selbst zu schließen.
  DriftStickerWeltStore.mitDatenbankLieferant(
    Future<FortschrittDb> Function() lieferant, {
    WeltFehlerMelder? fehlerMelder,
  }) : _dateiLieferant = null,
       _dbLieferant = lieferant,
       _externDb = null,
       _inMemory = false,
       _fehlerMelder = fehlerMelder ?? meldeGefangenenFehler;

  final Future<File> Function()? _dateiLieferant;
  final Future<FortschrittDb> Function()? _dbLieferant;
  final FortschrittDb? _externDb;
  final bool _inMemory;
  final WeltFehlerMelder _fehlerMelder;

  FortschrittDb? _eigeneDb;
  StickerWelt? _gelesen;

  @override
  StickerWelt? get sofort => _gelesen;

  Future<FortschrittDb> _oeffneDb() async {
    if (_dbLieferant != null) return _dbLieferant();
    if (_externDb != null) return _externDb;
    if (_eigeneDb != null) return _eigeneDb!;
    if (_inMemory) {
      return _eigeneDb = FortschrittDb.inMemory();
    }
    final datei = await _dateiLieferant!();
    if (!datei.parent.existsSync()) {
      datei.parent.createSync(recursive: true);
    }
    return _eigeneDb = FortschrittDb.datei(datei);
  }

  @override
  Future<StickerWelt?> read() async {
    try {
      final db = await _oeffneDb();
      return _gelesen = await WeltWahlDao(db).liesWahl();
    } on Object catch (fehler, stackTrace) {
      _fehlerMelder(
        _bereinigeSpeicherFehler(fehler, vorgang: 'read'),
        stackTrace,
      );
      return _gelesen = null;
    }
  }

  @override
  Future<void> write(StickerWelt welt) async {
    _gelesen = welt;
    try {
      final db = await _oeffneDb();
      await WeltWahlDao(db).speichereWahl(welt);
    } on Object catch (fehler, stackTrace) {
      _fehlerMelder(
        _bereinigeSpeicherFehler(fehler, vorgang: 'write'),
        stackTrace,
      );
    }
  }

  /// Schließt eine selbst geöffnete Datenbankverbindung (geteilte/externe
  /// Verbindungen bleiben unberührt).
  Future<void> schliessen() async {
    final db = _eigeneDb;
    _eigeneDb = null;
    if (db != null) {
      await db.close();
    }
  }
}

/// Datenschutz-sichere Hülle für abgefangene Speicherfehler der Tabelle
/// `welt_wahl` (Issue #38 AP1, Kriterium 4): übernimmt weder SQL-Bind-Parameter
/// noch Welt-/Geschlechtsbegriffe.
class WeltWahlSpeicherFehler implements Exception {
  const WeltWahlSpeicherFehler({
    required this.vorgang,
    required this.fehlertyp,
    this.beschreibung,
  });

  /// Ausgelöster Vorgang (`read` oder `write`).
  final String vorgang;

  /// Bereinigter Fehlertyp.
  final String fehlertyp;

  /// Bereinigte Fehlerbeschreibung ohne Bind-Parameter.
  final String? beschreibung;

  @override
  String toString() {
    if (beschreibung == null || beschreibung!.isEmpty) {
      return 'WeltWahlSpeicherFehler($vorgang, $fehlertyp)';
    }
    return 'WeltWahlSpeicherFehler($vorgang, $fehlertyp): $beschreibung';
  }
}

/// Bereitet abgefangene Speicherfehler aus `welt_wahl` für Fehlerberichte auf:
/// bei [SqliteException] (direkt oder in [DriftWrappedException]) werden
/// SQL-Statement und Bind-Parameter vollständig verworfen, sodass die gewählte
/// Welt nie in die Fehlermeldung gelangt; verbleibende Texte werden zusätzlich
/// gegen Welt- und Geschlechtsbegriffe bereinigt.
Object _bereinigeSpeicherFehler(Object fehler, {required String vorgang}) {
  final ursache = fehler is DriftWrappedException ? fehler.cause : fehler;
  if (ursache is SqliteException) {
    return SqliteException(
      extendedResultCode: ursache.extendedResultCode,
      message: bereinigeWeltUndGeschlechtsText(ursache.message),
      explanation: ursache.explanation == null
          ? null
          : bereinigeWeltUndGeschlechtsText(ursache.explanation!),
      operation: ursache.operation == null
          ? null
          : bereinigeWeltUndGeschlechtsText(ursache.operation!),
    );
  }
  return WeltWahlSpeicherFehler(
    vorgang: vorgang,
    fehlertyp: bereinigeWeltUndGeschlechtsText('${ursache.runtimeType}'),
    beschreibung: bereinigeWeltUndGeschlechtsText('$ursache'),
  );
}
