import 'dart:io'
    show Directory, File, FileSystemEntity, FileSystemEntityType;
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path_provider/path_provider.dart'
    show getApplicationSupportDirectory;

import '../fehlerberichte/fehler_melder.dart';
import '../games/duell/liga.dart';
import '../mathe/lernstand.dart';
import '../welten/sticker_katalog.dart';
import 'fortschritt_db.dart';
import 'ladefehler.dart';
import 'progress_state.dart';
import 'progress_store.dart';

/// Öffnet die dateibasierte [FortschrittDb] unter [datei] (Test-Doppel für
/// das Öffnen in `DriftProgressStore.laden()`; produktiv
/// `FortschrittDb.datei`).
typedef FortschrittDbOeffner = Future<FortschrittDb> Function(File datei);

/// Wartet die [dauer] zwischen zwei Öffnungsversuchen ab (Test-Doppel;
/// produktiv `Future.delayed`).
typedef LadeWarte = Future<void> Function(Duration dauer);

/// Standard-Fehlermelder für abgefangene Persistenzfehler: der gemeinsame
/// Fehlermelder der App (`meldeGefangenenFehler`) – meldet an Sentry, sofern
/// das SDK aktiv ist (in Tests und lokalen Bauten ohne Schlüssel bleibt Sentry
/// aus).
void standardFortschrittsFehlerMelder(Object fehler, StackTrace stackTrace) =>
    meldeGefangenenFehler(fehler, stackTrace);

/// Dauerhafte Ablage des Fortschritts in einer lokalen drift/SQLite-Datenbank
/// (AP1).
///
/// - **Atomarität:** Jeder Speichervorgang ([speichern]) schreibt alle Zeilen
///   in einer einzigen SQLite-Transaktion (WAL-Modus, `synchronous = NORMAL`).
///   Ein Abbruch mitten im Speichern (z. B. Taskkill) rollt auf den letzten
///   vollständigen Commit zurück.
/// - **Versionierung:** Schema-Version ([FortschrittDb.aktuellesSchema]),
///   hinterlegt im SQLite-Pragma `user_version` und in der `meta`-Tabelle.
/// - **Selbstheilung nur bei echter Beschädigung** (Issue #87 AP1): [laden]
///   klassifiziert jeden Fehler ([klassifiziereLadeFehler]). Nur eine echt
///   beschädigte Datei (`SQLITE_CORRUPT`, `SQLITE_NOTADB`, „file is not a
///   database“, fehlgeschlagene Integritätsprüfung) wird nach
///   `fortschritt.db.defekt` umbenannt – dann startet die App wie bisher mit
///   leerem Stand auf einer frischen Datenbank ([SitzungsModus.normal]). Ist
///   bereits eine Sicherung vorhanden, landet die Datei unter der niedrigsten
///   freien Nummer (`fortschritt.db.defekt-2`, `-3` …); eine vorhandene
///   Sicherung wird nie gelöscht oder überschrieben (Issue #87 AP3).
///   Vorübergehende Fehler (`SQLITE_BUSY`, `SQLITE_LOCKED`, `SQLITE_IOERR`,
///   Dateisystem-Ausnahmen) wiederholt [laden] bis zu [wiederholungen]mal mit
///   [wartezeit] Abstand; endet die Störung, wird der Spielstand normal
///   geladen. Hält sie an oder ist der Fehler „sonstig“ (z. B. eine
///   fehlgeschlagene Migration), läuft die Sitzung auf einer In-Memory-Instanz
///   derselben Datenbank ([SitzungsModus.ohneSpielstand] bzw.
///   [SitzungsModus.mitHinweis]): Datei und Verzeichnis bleiben unverändert,
///   und in dieser Sitzung wird nichts nach `fortschritt.db` geschrieben –
///   alle Schreibpfade laufen über [_oeffneDb], das die geschlossene Datei-DB
///   nicht mehr öffnet. Erst ein Start, der erfolgreich lädt, speichert wieder.
/// - **Reset:** [zuruecksetzen] löscht in einer Transaktion alle Zeilen.
class DriftProgressStore implements ProgressStore {
  /// Produktive Ablage unter `<App-Support>/fortschritt.db`.
  DriftProgressStore.standard({
    Future<Directory> Function()? verzeichnis,
    ProgressFehlerMelder? fehlerMelder,
    DateTime Function()? jetzt,
    @visibleForTesting this._vorAbschlussDerTransaktion,
    @visibleForTesting this._oeffner,
    @visibleForTesting this._warte,
  }) : _dateiLieferant = (() async {
         final ordner = await (verzeichnis ?? getApplicationSupportDirectory)();
         return File('${ordner.path}/$dateiName');
       }),
       _externDb = null,
       _inMemory = false,
       _fehlerMelder = fehlerMelder ?? standardFortschrittsFehlerMelder,
       _jetzt = jetzt ?? DateTime.now;

  /// Dateibasierte Ablage unter einer expliziten [datei] (z. B. für
  /// Neustart-, WAL- und Defektdatei-Tests). [_oeffner] und [_warte] sind
  /// Test-Doppel für das Öffnen bzw. die Wartezeit der Wiederholung in
  /// [laden] (produktiv `FortschrittDb.datei` bzw. `Future.delayed`).
  DriftProgressStore.datei(
    File datei, {
    ProgressFehlerMelder? fehlerMelder,
    DateTime Function()? jetzt,
    @visibleForTesting this._vorAbschlussDerTransaktion,
    @visibleForTesting this._oeffner,
    @visibleForTesting this._warte,
  }) : _dateiLieferant = (() async => datei),
       _externDb = null,
       _inMemory = false,
       _fehlerMelder = fehlerMelder ?? standardFortschrittsFehlerMelder,
       _jetzt = jetzt ?? DateTime.now;

  /// In-Memory-SQLite-Ablage (ohne Dateisystem, für schnelle Unit-Tests).
  DriftProgressStore.inMemory({
    ProgressFehlerMelder? fehlerMelder,
    DateTime Function()? jetzt,
    @visibleForTesting this._vorAbschlussDerTransaktion,
  }) : _dateiLieferant = null,
       _externDb = null,
       _inMemory = true,
       _fehlerMelder = fehlerMelder ?? standardFortschrittsFehlerMelder,
       _jetzt = jetzt ?? DateTime.now,
       _oeffner = null,
       _warte = null;

  /// Nutzt eine bereits erzeugte [FortschrittDb]-Instanz (z. B. zum Prüfen von
  /// `schemaVersion`, `user_version` oder Tabelleninhalten im Test).
  DriftProgressStore.mitDatenbank(
    FortschrittDb datenbank, {
    ProgressFehlerMelder? fehlerMelder,
    DateTime Function()? jetzt,
    @visibleForTesting this._vorAbschlussDerTransaktion,
  }) : _dateiLieferant = null,
       _externDb = datenbank,
       _inMemory = false,
       _fehlerMelder = fehlerMelder ?? standardFortschrittsFehlerMelder,
       _jetzt = jetzt ?? DateTime.now,
       _oeffner = null,
       _warte = null;

  /// Dateiname der Fortschrittsdatenbank im App-Support-Verzeichnis.
  static const String dateiName = 'fortschritt.db';

  /// Endung, unter der eine beschädigte Datenbankdatei gesichert wird.
  static const String defektEndung = '.defekt';

  /// Zahl der Wiederholungen beim vorübergehenden Fehler (insgesamt
  /// [wiederholungen] + 1 Öffnungsversuche).
  static const int wiederholungen = 5;

  /// Abstand zwischen zwei Öffnungsversuchen (max. 2,5 s Wartezeit insgesamt).
  static const Duration wartezeit = Duration(milliseconds: 500);

  /// Profil-ID des aktuellen Standard-Profils (erweiterbar für mehrere Kinder).
  static const int standardKindId = 1;

  /// Feste Zeilen-ID der `meta`-Tabelle.
  static const int standardMetaId = 1;

  /// Bereichs-Schlüssel in `sticker` und `lernstand`.
  static const String bereichPuzzle = 'puzzle';
  static const String bereichSchatz = 'schatz';
  static const String bereichMarkt = 'markt';
  static const String bereichMathe = 'mathe';

  final Future<File> Function()? _dateiLieferant;
  final FortschrittDb? _externDb;
  final bool _inMemory;
  final ProgressFehlerMelder _fehlerMelder;
  final DateTime Function() _jetzt;
  final void Function()? _vorAbschlussDerTransaktion;
  final FortschrittDbOeffner? _oeffner;
  final LadeWarte? _warte;

  /// Echte Datei-DB – nur in [SitzungsModus.normal] gesetzt; in den
  /// Ersatzsitzungen bleibt sie geschlossen.
  FortschrittDb? _dateiDb;

  /// In-Memory-DB: Fallback der Ersatzsitzungen (dateibasierte Ablage) oder
  /// die reguläre Ablage des `inMemory`-Konstruktors.
  FortschrittDb? _memoryDb;
  File? _aufgeloesteDatei;

  LadeErgebnis _ladeErgebnis = const LadeErgebnis(modus: SitzungsModus.normal);

  bool get _istDateiBasiert => _dateiLieferant != null;

  /// Ergebnis des letzten [laden]: Sitzungsmodus, ggf. Fehlerklasse und
  /// Zahl der Versuche (vor dem ersten [laden] `normal`).
  LadeErgebnis get ladeErgebnis => _ladeErgebnis;

  /// Sitzungsmodus, in dem die Ablage seit dem letzten [laden] läuft.
  SitzungsModus get sitzungsModus => _ladeErgebnis.modus;

  /// Ob diese Sitzung nach `fortschritt.db` schreibt (`false` in
  /// [SitzungsModus.ohneSpielstand] und [SitzungsModus.mitHinweis] – dann
  /// läuft die Ablage im Speicher).
  bool get schreibtInDatei =>
      !_istDateiBasiert || sitzungsModus == SitzungsModus.normal;

  /// Öffnet (falls nötig) die zugrundeliegende [FortschrittDb] (wird auch von
  /// `DriftStickerWeltStore` geteilt, damit nur eine Datenbankverbindung auf
  /// `fortschritt.db` offen liegt). In einer Ersatzsitzung
  /// ([SitzungsModus.ohneSpielstand]/[SitzungsModus.mitHinweis]) liefert die
  /// Methode die In-Memory-DB – auch der Welt-Wahl-Speicher schreibt dann
  /// nichts in die Datei.
  Future<FortschrittDb> oeffneDatenbank() => _oeffneDb();

  Future<FortschrittDb> _oeffneDb() async {
    if (_externDb != null) return _externDb;
    final dateiDb = _dateiDb;
    if (dateiDb != null) return dateiDb;
    final memoryDb = _memoryDb;
    if (memoryDb != null) return memoryDb;
    if (_inMemory) {
      return _memoryDb = FortschrittDb.inMemory();
    }
    return _dateiDb = await _oeffneDateiDb();
  }

  Future<FortschrittDb> _oeffneDateiDb() async {
    final datei = await _ermittleDatei();
    if (!datei.parent.existsSync()) {
      datei.parent.createSync(recursive: true);
    }
    return (_oeffner ?? _standardOeffner)(datei);
  }

  /// Produktives Öffnen: `FortschrittDb.datei` (WAL-Modus).
  static Future<FortschrittDb> _standardOeffner(File datei) async =>
      FortschrittDb.datei(datei);

  Future<File> _ermittleDatei() async {
    if (_aufgeloesteDatei != null) return _aufgeloesteDatei!;
    return _aufgeloesteDatei = await _dateiLieferant!();
  }

  @override
  Future<ProgressState?> laden() async {
    final zustand = await _ladenZustand();
    return zustand;
  }

  /// Liest den Spielstand und klassifiziert dabei jeden Fehler (siehe
  /// Bibliothekskommentar): Öffnen, Integritätsprüfung und erste Lesung
  /// liegen im selben Versuch, weil Migrationsfehler von drift sich oft erst
  /// bei der ersten Abfrage zeigen. Liefert das [LadeErgebnis] (auch als
  /// [ladeErgebnis] abfragbar); der gelesene Stand ist der Rückgabewert von
  /// [laden] (`null` = leer).
  Future<LadeErgebnis> ladenMitErgebnis() async {
    await _ladenZustand();
    return _ladeErgebnis;
  }

  Future<ProgressState?> _ladenZustand() async {
    if (!_istDateiBasiert) {
      return _ladenOhneDatei();
    }
    // Ersatzsitzung läuft bereits: weiter im Speicher, die Datei wird in
    // dieser Sitzung nicht mehr angefasst.
    if (_memoryDb != null) {
      return _leseZustand(_memoryDb!);
    }
    return _ladenAusDatei();
  }

  /// In-Memory- und externe Ablage ohne Dateischutz: Fehler melden, leeren
  /// Stand liefern; eine eigene In-Memory-DB wird beim nächsten Öffnen frisch
  /// angelegt.
  Future<ProgressState?> _ladenOhneDatei() async {
    try {
      final db = await _oeffneDb();
      final zustand = await _leseZustand(db);
      _ladeErgebnis = const LadeErgebnis(modus: SitzungsModus.normal);
      return zustand;
    } on Object catch (fehler, stackTrace) {
      _fehlerMelder(fehler, stackTrace);
      await _gibMemoryDbFrei();
      _ladeErgebnis = LadeErgebnis(
        modus: SitzungsModus.ohneSpielstand,
        klasse: klassifiziereLadeFehler(fehler),
        ursache: fehler,
      );
      return null;
    }
  }

  Future<ProgressState?> _ladenAusDatei() async {
    var versuch = 0;
    // Wiederholte Fehler derselben Klasse fluten die Fehlerberichte nicht:
    // je Fehlerklasse genau eine Meldung je Laden (Muster `Fehlermeldebremse`).
    final ladeBremse = Fehlermeldebremse(melden: _fehlerMelder);
    while (true) {
      versuch++;
      try {
        final db = await _oeffneDb();
        final intakt = await db.istIntakt();
        if (!intakt) {
          throw const FortschrittDateiBeschaedigt();
        }
        final zustand = await _leseZustand(db);
        _ladeErgebnis = LadeErgebnis(
          modus: SitzungsModus.normal,
          versuche: versuch,
        );
        return zustand;
      } on Object catch (fehler, stackTrace) {
        final klasse = klassifiziereLadeFehler(fehler);
        ladeBremse.melde(fehler, stackTrace, quelle: klasse.name);
        // Die Verbindung des fehlgeschlagenen Versuchs wird geschlossen; der
        // nächste Versuch (oder das Umbenennen) beginnt mit einer frischen.
        await _gibDateiDbFrei();
        if (klasse == LadeFehlerKlasse.voruebergehend &&
            versuch <= wiederholungen) {
          await (_warte ?? _warteEcht)(wartezeit);
          continue;
        }
        switch (klasse) {
          case LadeFehlerKlasse.beschaedigt:
            final umbenannt = await _benenneBeschaedigteDateiUm();
            _ladeErgebnis = LadeErgebnis(
              modus: umbenannt
                  ? SitzungsModus.normal
                  : SitzungsModus.ohneSpielstand,
              klasse: klasse,
              ursache: fehler,
              versuche: versuch,
            );
            if (!umbenannt) await _starteErsatzsitzung();
            return null;
          case LadeFehlerKlasse.voruebergehend:
            _ladeErgebnis = LadeErgebnis(
              modus: SitzungsModus.ohneSpielstand,
              klasse: klasse,
              ursache: fehler,
              versuche: versuch,
            );
            await _starteErsatzsitzung();
            return null;
          case LadeFehlerKlasse.sonstig:
            _ladeErgebnis = LadeErgebnis(
              modus: SitzungsModus.mitHinweis,
              klasse: klasse,
              ursache: fehler,
              versuche: versuch,
            );
            await _starteErsatzsitzung();
            return null;
        }
      }
    }
  }

  /// Ersatz-DB der Sitzung anlegen (Struktur wie eine frische Datei über
  /// `onCreate`); die Datei-DB bleibt geschlossen.
  Future<void> _starteErsatzsitzung() async {
    _memoryDb ??= FortschrittDb.inMemory();
    await _memoryDb!.istIntakt();
  }

  static Future<void> _warteEcht(Duration dauer) => Future<void>.delayed(dauer);

  @override
  Future<void> speichern(ProgressState zustand) async {
    final db = await _oeffneDb();
    await db.transaction(() async {
      await _loescheAlleTabellen(db);

      await db.into(db.kinderEintraege).insert(
        KinderEintraegeCompanion.insert(
          id: const Value<int>(standardKindId),
          xp: zustand.xp,
          muenzen: zustand.muenzen,
        ),
      );

      await db.into(db.stickerEintraege).insert(
        StickerEintraegeCompanion.insert(
          kindId: standardKindId,
          bereich: bereichPuzzle,
          anzahl: zustand.solvedPuzzles,
        ),
      );
      await db.into(db.stickerEintraege).insert(
        StickerEintraegeCompanion.insert(
          kindId: standardKindId,
          bereich: bereichSchatz,
          anzahl: zustand.schatzSticker,
        ),
      );
      await db.into(db.stickerEintraege).insert(
        StickerEintraegeCompanion.insert(
          kindId: standardKindId,
          bereich: bereichMarkt,
          anzahl: zustand.marktSticker,
        ),
      );

      for (final slotIndex in zustand.freigeschalteteSlots) {
        await db.into(db.stickerSlotEintraege).insert(
          StickerSlotEintraegeCompanion.insert(
            kindId: standardKindId,
            slotIndex: slotIndex,
          ),
        );
      }

      // Test-Seam: wirft im Abbruch-Test genau zwischen teilweiser
      // Neuschreibung und Commit, damit SQLite den Rollback beweisen muss.
      _vorAbschlussDerTransaktion?.call();

      await db.into(db.ligenEintraege).insert(
        LigenEintraegeCompanion.insert(
          kindId: const Value<int>(standardKindId),
          ligaIndex: zustand.duellLiga,
          name: zustand.duellLigaWert.name,
          siege: zustand.duellSiege,
        ),
      );

      for (var i = 0; i < zustand.duellUrkunden; i++) {
        await db.into(db.urkundenEintraege).insert(
          UrkundenEintraegeCompanion.insert(
            kindId: standardKindId,
            typ: DuellLiga.fuerIndex(i).name,
          ),
        );
      }

      await db.into(db.lernstandEintraege).insert(
        LernstandEintraegeCompanion.insert(
          kindId: standardKindId,
          bereich: bereichMathe,
          stufe: zustand.lernstand.klasse,
          fenster: kodiereFenster(zustand.lernstand.fenster),
        ),
      );

      await db.into(db.metaEintraege).insert(
        MetaEintraegeCompanion.insert(
          id: const Value<int>(standardMetaId),
          schemaVersion: FortschrittDb.aktuellesSchema,
          gespeichertAt: _jetzt(),
        ),
      );
    });
  }

  @override
  Future<void> zuruecksetzen() async {
    final db = await _oeffneDb();
    await db.transaction(() async {
      await _loescheAlleTabellen(db);
    });
  }

  @override
  Future<void> schliessen() async {
    final dateiDb = _dateiDb;
    final memoryDb = _memoryDb;
    _dateiDb = null;
    _memoryDb = null;
    if (dateiDb != null) {
      await dateiDb.close();
    }
    if (memoryDb != null) {
      await memoryDb.close();
    }
  }

  Future<ProgressState?> _leseZustand(FortschrittDb db) {
    return db.transaction(() async {
      final kinder = await db.select(db.kinderEintraege).get();
      if (kinder.isEmpty) {
        return null;
      }
      final kind = kinder.first;

      final stickerZeilen = await (db.select(db.stickerEintraege)
            ..where((t) => t.kindId.equals(kind.id)))
          .get();
      final liga = await (db.select(db.ligenEintraege)
            ..where((t) => t.kindId.equals(kind.id)))
          .getSingleOrNull();
      final urkunden = await (db.select(db.urkundenEintraege)
            ..where((t) => t.kindId.equals(kind.id)))
          .get();
      final lernstandZeile = await (db.select(db.lernstandEintraege)
            ..where(
              (t) =>
                  t.kindId.equals(kind.id) & t.bereich.equals(bereichMathe),
            ))
          .getSingleOrNull();
      final slotZeilen = await (db.select(db.stickerSlotEintraege)
            ..where((t) => t.kindId.equals(kind.id)))
          .get();

      var solvedPuzzles = 0;
      var schatzSticker = 0;
      var marktSticker = 0;
      for (final zeile in stickerZeilen) {
        switch (zeile.bereich) {
          case bereichPuzzle:
            solvedPuzzles = zeile.anzahl;
          case bereichSchatz:
            schatzSticker = zeile.anzahl;
          case bereichMarkt:
            marktSticker = zeile.anzahl;
        }
      }

      // Ohne Lernstand-Zeile (ganz alte Stände) gilt die bisherige
      // Startstufe Klasse 1; Stufe 0 ist seit AP5 die Einstiegsstufe.
      final klasse = (lernstandZeile?.stufe ?? Lernstand.startStufe).clamp(
        Lernstand.minStufe,
        Lernstand.maxKlasse,
      );
      final fenster = dekodiereFenster(lernstandZeile?.fenster ?? '');

      final geklemmtePuzzles = solvedPuzzles.clamp(
        0,
        ProgressState.totalPuzzles,
      );
      final geklemmteSchaetze = schatzSticker.clamp(
        0,
        ProgressState.schatzStickerCount,
      );
      final geklemmterMarkt = marktSticker.clamp(
        0,
        ProgressState.marktStickerCount,
      );
      final geklemmteUrkunden = urkunden.length.clamp(
        0,
        ProgressState.duellUrkundenCount,
      );

      final gespeicherteSlots =
          slotZeilen
              .map((z) => z.slotIndex)
              .where((i) => i >= 0 && i < StickerKatalog.anzahlSlots)
              .toSet()
              .toList()
            ..sort();
      final abgeleiteteSlots = StickerKatalog.abgeleiteteSlots(
        completedPuzzles: (geklemmtePuzzles ~/ ProgressState.partsPerSticker)
            .clamp(0, ProgressState.stickerCount),
        schatzSticker: geklemmteSchaetze,
        marktSticker: geklemmterMarkt,
        duellUrkunden: geklemmteUrkunden,
      );
      final List<int>? expliziteSlots;
      if (slotZeilen.isEmpty && abgeleiteteSlots.isNotEmpty) {
        // Sicherheits-Fallback: falls `sticker_slots` leer war, leitet
        // ProgressState die Slots aus den Spiel-Zählern ab.
        expliziteSlots = null;
      } else if (_gleicheListe(gespeicherteSlots, abgeleiteteSlots)) {
        expliziteSlots = null;
      } else {
        expliziteSlots = List<int>.unmodifiable(gespeicherteSlots);
      }

      return ProgressState(
        solvedPuzzles: geklemmtePuzzles,
        xp: math.max(0, kind.xp),
        schatzSticker: geklemmteSchaetze,
        marktSticker: geklemmterMarkt,
        muenzen: math.max(0, kind.muenzen),
        duellSiege: (liga?.siege ?? 0).clamp(0, DuellLiga.siegeBisAufstieg),
        duellLiga: (liga?.ligaIndex ?? 0).clamp(0, DuellLiga.anzahl - 1),
        duellUrkunden: geklemmteUrkunden,
        lernstand: Lernstand(klasse: klasse, fenster: fenster),
        weltStickerSlots: expliziteSlots,
      );
    });
  }

  static bool _gleicheListe(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<void> _loescheAlleTabellen(FortschrittDb db) async {
    await db.delete(db.stickerSlotEintraege).go();
    await db.delete(db.stickerEintraege).go();
    await db.delete(db.ligenEintraege).go();
    await db.delete(db.urkundenEintraege).go();
    await db.delete(db.lernstandEintraege).go();
    await db.delete(db.kinderEintraege).go();
    await db.delete(db.metaEintraege).go();
  }

  /// Schließt die Datei-DB der laufenden Sitzung, ohne dass der App-Start
  /// hängt: Eine beschädigte oder gesperrte Verbindung darf beim Schließen
  /// scheitern – gemeldet wird der Fehler trotzdem.
  Future<void> _gibDateiDbFrei() async {
    final dateiDb = _dateiDb;
    _dateiDb = null;
    if (dateiDb == null) return;
    try {
      await dateiDb.close();
    } on Object catch (fehler, stackTrace) {
      _fehlerMelder(fehler, stackTrace);
    }
  }

  Future<void> _gibMemoryDbFrei() async {
    final memoryDb = _memoryDb;
    _memoryDb = null;
    if (memoryDb == null) return;
    try {
      await memoryDb.close();
    } on Object catch (fehler, stackTrace) {
      _fehlerMelder(fehler, stackTrace);
    }
  }

  /// Ziel, unter das eine beschädigte [basis] (`fortschritt.db`) gesichert
  /// wird: `fortschritt.db.defekt`, ist dieser Name schon vergeben (Datei
  /// oder Verzeichnis), die niedrigste freie Nummer `fortschritt.db.defekt-2`,
  /// `-3` … (Issue #87 AP3). Eine vorhandene Sicherung wird nie gelöscht oder
  /// überschrieben – reine Namensvergabe ohne I/O außer der Existenzprüfung.
  @visibleForTesting
  static File sicherungZiel(File basis) {
    File kandidat(int nummer) =>
        File('${basis.path}$defektEndung${nummer == 1 ? '' : '-$nummer'}');
    var nummer = 1;
    // `typeSync` statt `File.existsSync`: Auch ein Verzeichnis unter dem
    // Namen ist vergeben (ein Umbenennen dorthin scheitert).
    while (FileSystemEntity.typeSync(kandidat(nummer).path) !=
        FileSystemEntityType.notFound) {
      nummer++;
    }
    return kandidat(nummer);
  }

  /// Benennt eine echt beschädigte Datei nach [sicherungZiel] um, räumt die
  /// Nebendateien (`-wal`, `-shm`, `-journal`) weg und meldet Fehler beim
  /// Umbenennen. Eine bereits vorhandene `.defekt`-Sicherung bleibt erhalten
  /// (das Ziel ist immer ein freier Name). `false`, wenn das Umbenennen
  /// scheiterte (z. B. schreibgeschütztes Verzeichnis) – dann bleibt die
  /// Datei unangetastet.
  Future<bool> _benenneBeschaedigteDateiUm() async {
    if (!_istDateiBasiert) return true;
    try {
      final datei = await _ermittleDatei();
      final defektDatei = sicherungZiel(datei);
      if (datei.existsSync()) {
        datei.renameSync(defektDatei.path);
      }
      for (final suffix in const <String>['-wal', '-shm', '-journal']) {
        final nebenDatei = File('${datei.path}$suffix');
        if (nebenDatei.existsSync()) {
          nebenDatei.deleteSync();
        }
      }
      return true;
    } on Object catch (fehler, stackTrace) {
      _fehlerMelder(fehler, stackTrace);
      return false;
    }
  }

  /// Kodiert das Antwortfenster des Lernstands kompakt als `1`/`0`-Folge.
  @visibleForTesting
  static String kodiereFenster(List<bool> fenster) =>
      fenster.map((richtig) => richtig ? '1' : '0').join();

  /// Dekodiert eine gespeicherte `1`/`0`-Folge zurück in höchstens
  /// [Lernstand.fensterLaenge] Antworten.
  @visibleForTesting
  static List<bool> dekodiereFenster(String roh) {
    if (roh.isEmpty) return const <bool>[];
    final eintraege = <bool>[];
    for (var i = 0; i < roh.length; i++) {
      final zeichen = roh[i];
      if (zeichen == '1') {
        eintraege.add(true);
      } else if (zeichen == '0') {
        eintraege.add(false);
      }
    }
    if (eintraege.length <= Lernstand.fensterLaenge) {
      return eintraege;
    }
    return eintraege.sublist(eintraege.length - Lernstand.fensterLaenge);
  }
}
