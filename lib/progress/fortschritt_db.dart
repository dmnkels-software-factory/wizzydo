import 'dart:io' show File;

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart' show Database;

import '../welten/sticker_katalog.dart';

part 'fortschritt_db.g.dart';

/// Metadaten des gespeicherten Fortschritts (Schema-Version und Zeitpunkt des
/// letzten vollständigen Schreibvorgangs).
class MetaEintraege extends Table {
  @override
  String get tableName => 'meta';

  IntColumn get id => integer()();

  IntColumn get schemaVersion => integer().named('schema_version')();

  DateTimeColumn get gespeichertAt => dateTime().named('gespeichert_at')();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Basisdaten eines Kinderprofils (XP und Münz-Beutel).
class KinderEintraege extends Table {
  @override
  String get tableName => 'kinder';

  IntColumn get id => integer()();

  IntColumn get xp => integer()();

  IntColumn get muenzen => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Freigeschaltete Sticker-Bestände je Spielbereich (`puzzle`, `schatz`,
/// `markt`).
class StickerEintraege extends Table {
  @override
  String get tableName => 'sticker';

  IntColumn get kindId => integer()
      .named('kind_id')
      .references(KinderEintraege, #id, onDelete: KeyAction.cascade)();

  TextColumn get bereich => text()();

  IntColumn get anzahl => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{kindId, bereich};
}

/// Liga-Stand im Blitz-Rechen-Duell (Liga-Index, Name und Siege in der
/// aktuellen Liga).
class LigenEintraege extends Table {
  @override
  String get tableName => 'ligen';

  IntColumn get kindId => integer()
      .named('kind_id')
      .references(KinderEintraege, #id, onDelete: KeyAction.cascade)();

  IntColumn get ligaIndex => integer().named('liga_index')();

  TextColumn get name => text()();

  IntColumn get siege => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{kindId};
}

/// Freigeschaltete Duell-Urkunden (eine Zeile je geschaffter Liga).
class UrkundenEintraege extends Table {
  @override
  String get tableName => 'urkunden';

  IntColumn get kindId => integer()
      .named('kind_id')
      .references(KinderEintraege, #id, onDelete: KeyAction.cascade)();

  TextColumn get typ => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{kindId, typ};
}

/// Gemeinsamer Lernstand je Bereich (`mathe`: Klassenstufe und gleitendes
/// Antwortfenster der letzten bis zu 10 Antworten).
class LernstandEintraege extends Table {
  @override
  String get tableName => 'lernstand';

  IntColumn get kindId => integer()
      .named('kind_id')
      .references(KinderEintraege, #id, onDelete: KeyAction.cascade)();

  TextColumn get bereich => text()();

  IntColumn get stufe => integer()();

  TextColumn get fenster => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{kindId, bereich};
}

/// Lokal gespeicherte Wahl der Sticker-Welt (Issue #38, AP1, Schema-Version 2):
/// Singleton-Zeile (`id = 1`) mit ausschließlich der gewählten Welt
/// (`prinzessinnen` / `fahrzeuge` / `NULL`). Es wird bewusst kein Geschlecht
/// gespeichert.
class WeltWahlEintraege extends Table {
  @override
  String get tableName => 'welt_wahl';

  IntColumn get id => integer()();

  TextColumn get welt => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Weltunabhängig freigeschaltete Sticker-Slots 0..14 (Issue #38, AP2,
/// Schema-Version 3): jeder Eintrag steht für eine feste Slot-Position im
/// 15-Motiv-Stickerbuch (`StickerKatalog.anzahlSlots`). Beim Wechsel der
/// Sticker-Welt bleiben exakt diese Slots erhalten.
class StickerSlotEintraege extends Table {
  @override
  String get tableName => 'sticker_slots';

  IntColumn get kindId => integer()
      .named('kind_id')
      .references(KinderEintraege, #id, onDelete: KeyAction.cascade)();

  IntColumn get slotIndex => integer().named('slot_index')();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{kindId, slotIndex};
}

/// Lokale drift/SQLite-Datenbank für den dauerhaften Fortschritt (AP1).
///
/// Das Schema trägt [aktuellesSchema] (zugleich im SQLite-Pragma
/// `user_version`); künftige Schemaänderungen laufen schrittweise über
/// [migration]. Dateibasierte Verbindungen schalten `WAL` und
/// `synchronous = NORMAL` ein, sodass jeder Schreibvorgang in einer Transaktion
/// atomar und robust gegen Abbruch (Taskkill) bleibt.
@DriftDatabase(
  tables: <Type>[
    MetaEintraege,
    KinderEintraege,
    StickerEintraege,
    LigenEintraege,
    UrkundenEintraege,
    LernstandEintraege,
    WeltWahlEintraege,
    StickerSlotEintraege,
  ],
)
class FortschrittDb extends _$FortschrittDb {
  FortschrittDb(super.e);

  /// Öffnet eine dateibasierte Datenbank unter [datei] mit WAL-Modus.
  factory FortschrittDb.datei(File datei) => FortschrittDb(
    NativeDatabase(datei, setup: _konfiguriereVerbindung),
  );

  /// Öffnet eine reine In-Memory-Datenbank (für Tests ohne Dateisystem).
  factory FortschrittDb.inMemory() => FortschrittDb(
    NativeDatabase.memory(setup: _konfiguriereVerbindung),
  );

  /// Aktuelle Schema-Version der Fortschrittsdatenbank:
  /// - Version 2 (Issue #38 AP1): Tabelle `welt_wahl`.
  /// - Version 3 (Issue #38 AP2): Tabelle `sticker_slots` für weltunabhängige
  ///   Slot-Indizes 0..14 inkl. Migration bestehender Spielstände.
  static const int aktuellesSchema = 3;

  @override
  int get schemaVersion => aktuellesSchema;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      for (var version = from + 1; version <= to; version++) {
        await _migriereAufVersion(m, version);
      }
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Liest das SQLite-Pragma `user_version` (entspricht [schemaVersion]).
  Future<int> leseUserVersion() async {
    final zeile = await customSelect('PRAGMA user_version').getSingle();
    return zeile.read<int>('user_version');
  }

  /// Liest den aktiven SQLite-Journal-Modus (z. B. `wal` bei Dateidatenbank).
  Future<String> leseJournalModus() async {
    final zeile = await customSelect('PRAGMA journal_mode').getSingle();
    return zeile.read<String>('journal_mode');
  }

  /// Prüft die strukturelle Integrität der Datenbank (`PRAGMA quick_check`).
  /// Gibt `true` zurück, wenn SQLite exakt `ok` meldet.
  Future<bool> istIntakt() async {
    final zeilen = await customSelect('PRAGMA quick_check').get();
    if (zeilen.length != 1) return false;
    final wert = zeilen.first.data.values.first;
    return wert is String && wert.toLowerCase() == 'ok';
  }

  static void _konfiguriereVerbindung(Database rawDb) {
    rawDb.execute('PRAGMA journal_mode = WAL;');
    rawDb.execute('PRAGMA synchronous = NORMAL;');
    rawDb.execute('PRAGMA foreign_keys = ON;');
  }

  Future<void> _migriereAufVersion(Migrator m, int zielVersion) async {
    if (zielVersion == 2) {
      // Schema-Version 2 (Issue #38 AP1): ergänzt `welt_wahl` für bestehende
      // Spielstände; alle bereits gesammelten Sticker und Fortschritte bleiben
      // unverändert erhalten.
      await m.createTable(weltWahlEintraege);
    } else if (zielVersion == 3) {
      // Schema-Version 3 (Issue #38 AP2): ergänzt weltunabhängige
      // `sticker_slots` (0..14) und überführt bestehende Spielstände
      // verlustfrei in Slot-Indizes.
      await m.createTable(stickerSlotEintraege);
      await _migriereAlteStickerInSlots();
    }
  }

  /// Überführt bestehende Sticker- und Urkunden-Stände (Schema v1/v2) sowie
  /// etwaige Alt-Motivschlüssel verlustfrei in `sticker_slots` (0..14).
  Future<void> _migriereAlteStickerInSlots() async {
    final kinder = await customSelect('SELECT id FROM kinder').get();
    for (final kind in kinder) {
      final kindId = kind.read<int>('id');
      final stickerZeilen = await customSelect(
        'SELECT bereich, anzahl FROM sticker WHERE kind_id = ?',
        variables: <Variable<Object>>[Variable.withInt(kindId)],
      ).get();
      final urkundenZeilen = await customSelect(
        'SELECT typ FROM urkunden WHERE kind_id = ?',
        variables: <Variable<Object>>[Variable.withInt(kindId)],
      ).get();

      var solvedPuzzles = 0;
      var schatzSticker = 0;
      var marktSticker = 0;
      final direkteSlots = <int>{};

      for (final zeile in stickerZeilen) {
        final bereich = zeile.read<String>('bereich');
        final anzahl = zeile.read<int>('anzahl');
        switch (bereich) {
          case 'puzzle':
            solvedPuzzles = anzahl;
          case 'schatz':
            schatzSticker = anzahl;
          case 'markt':
            marktSticker = anzahl;
          default:
            if (anzahl > 0) {
              final gemappterSlot = StickerKatalog.migriereMotivSchluesselZuSlot(
                bereich,
              );
              if (gemappterSlot != null) {
                direkteSlots.add(gemappterSlot);
              }
            }
        }
      }

      final abgeleitet = StickerKatalog.abgeleiteteSlots(
        completedPuzzles: (solvedPuzzles ~/ 3).clamp(0, 5),
        schatzSticker: schatzSticker,
        marktSticker: marktSticker,
        duellUrkunden: urkundenZeilen.length,
      );

      final alleSlots = <int>{...abgeleitet, ...direkteSlots}.toList()..sort();
      for (final slot in alleSlots) {
        await customStatement(
          'INSERT OR IGNORE INTO sticker_slots (kind_id, slot_index) '
          'VALUES (?, ?)',
          <Object>[kindId, slot],
        );
      }
    }
  }
}
