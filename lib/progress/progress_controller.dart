import 'package:flutter/foundation.dart';

import '../games/duell/liga.dart';
import '../mathe/lernstand.dart';
import 'drift_progress_store.dart'
    show DriftProgressStore, standardFortschrittsFehlerMelder;
import 'ladefehler.dart' show LadeErgebnis;
import 'progress_state.dart';
import 'progress_store.dart';

/// Dünne [ChangeNotifier]-Hülle um die reine Logik [ProgressState] (AP2 / AP1).
///
/// Einzige Zustandsquelle für die UI: liest den Fortschritt beim Start über
/// [ProgressStore] (im Produktivbetrieb drift/SQLite via [DriftProgressStore],
/// in Tests optional ohne Store oder mit [InMemoryProgressStore]) und schreibt
/// jede Änderung geordnet in einer Transaktion zurück. Benachrichtigt wird
/// nur bei tatsächlicher Änderung – UI-Updates laufen ausschließlich über
/// ChangeNotifier-Ereignisse (Entwurf, Abschnitt 6).
class ProgressController extends ChangeNotifier {
  /// Erzeugt den Controller; Standard ist das leere Stickerbuch ohne
  /// dauerhafte Ablage (für isolierte Unit-/Widget-Tests).
  ProgressController({
    ProgressState? initialState,
    this._store,
    ProgressFehlerMelder? fehlerMelder,
  }) : _state = initialState ?? const ProgressState(),
       _fehlerMelder = fehlerMelder ?? standardFortschrittsFehlerMelder;

  /// Lädt den gespeicherten Fortschritt aus [store] und liefert einen
  /// einsatzbereiten Controller (App-Start vor `runApp` sowie Neustart-Tests).
  static Future<ProgressController> ladenAusStore(
    ProgressStore store, {
    ProgressFehlerMelder? fehlerMelder,
  }) async {
    final controller = ProgressController(
      store: store,
      fehlerMelder: fehlerMelder,
    );
    await controller.laden();
    return controller;
  }

  ProgressState _state;
  final ProgressStore? _store;
  final ProgressFehlerMelder _fehlerMelder;
  Future<void> _schreibKette = Future<void>.value();
  bool _disposed = false;

  /// Aktueller, unveränderlicher Zustand (reine Logik, AP2).
  ProgressState get state => _state;

  /// Sitzungsmodus der laufenden Sitzung nach dem Laden (Issue #87 AP2): Bei
  /// einer dateibasierten Ablage ([DriftProgressStore]) das `ladeErgebnis`
  /// des letzten Ladens – [LadeErgebnis.modus] `mitHinweis` zeigt der
  /// Startbildschirm einmalig den Hinweis-Dialog. Ohne klassifizierende
  /// Ablage (kein Store, In-Memory) ist es `null` – dort gibt es keinen
  /// Ersatzsitzungs-Modus.
  LadeErgebnis? get ladeErgebnis {
    final store = _store;
    return store is DriftProgressStore ? store.ladeErgebnis : null;
  }

  /// Wartet, bis alle bereits angestoßenen Schreib- und Reset-Vorgänge in der
  /// Ablage abgeschlossen sind.
  Future<void> get ausstehendeSpeicherungen => _schreibKette;

  /// Lädt den gespeicherten Fortschritt aus dem konfigurierten [ProgressStore].
  ///
  /// Ohne Store bleibt der aktuelle Zustand unverändert. Bei einem Lesefehler
  /// wird der Fehler an den Fehlermelder übergeben und mit leerem Stand
  /// weitergearbeitet.
  Future<ProgressState> laden() async {
    final store = _store;
    if (store == null) return _state;
    await _schreibKette;
    try {
      final geladen = await store.laden();
      final next = geladen ?? const ProgressState();
      if (_disposed) return _state;
      if (next != _state) {
        _state = next;
        notifyListeners();
      }
    } on Object catch (fehler, stackTrace) {
      _fehlerMelder(fehler, stackTrace);
      if (_disposed) return _state;
      if (_state != const ProgressState()) {
        _state = const ProgressState();
        notifyListeners();
      }
    }
    return _state;
  }

  /// Dünne Weiterleitungen für die UI (AP3 Puzzle-Screen, AP4 Stickerbuch).
  int get solvedPuzzles => _state.solvedPuzzles;

  bool get bookComplete => _state.bookComplete;

  int get currentStickerIndex => _state.currentStickerIndex;

  int get partsOfCurrent => _state.partsOfCurrent;

  int get completedStickers => _state.completedStickers;

  /// Gesammelte XP über alle Spiele (N10-4).
  int get xp => _state.xp;

  /// Freigeschaltete Schatz-Sticker: 0..4 (N10-4).
  int get schatzSticker => _state.schatzSticker;

  /// Freigeschaltete Markt-Sticker (Waren): 0..4 (N11-4).
  int get marktSticker => _state.marktSticker;

  /// Münz-Bestand des Belohnungssystems (N11-1): Der Mathe-Markt bezahlt
  /// aus diesem Beutel und jede Runde zahlt einen Bonus ein.
  int get muenzen => _state.muenzen;

  /// Siege in der aktuellen Duell-Liga (N12-3).
  int get duellSiege => _state.duellSiege;

  /// Aktuelle Duell-Liga als 0-basierter Index (0 = Holz, N12-3).
  int get duellLiga => _state.duellLiga;

  /// Freigeschaltete Duell-Urkunden: 0..4 (N12-3).
  int get duellUrkunden => _state.duellUrkunden;

  /// Aktuelle Duell-Liga als Aufzählung (N12-3).
  DuellLiga get duellLigaWert => _state.duellLigaWert;

  /// Aktuelle Stufe der Mathe-Geraden (N10-3, Entscheidung A; AP5): 0 =
  /// Einstiegsstufe für Vorschulkinder, sonst Klassenstufe 1..4.
  int get klasse => _state.klasse;

  /// Aufgedeckte Teile des Stickers an Position [stickerIndex] (0-basiert).
  int partsOfSticker(int stickerIndex) => _state.partsOfSticker(stickerIndex);

  /// Weltunabhängig freigeschaltete Sticker-Slots 0..14 (Issue #38 AP2).
  Set<int> get freigeschalteteSlots => _state.freigeschalteteSlots;

  /// Anzahl der freigeschalteten weltunabhängigen Sticker-Slots (0..15).
  int get anzahlFreigeschalteteSlots => _state.anzahlFreigeschalteteSlots;

  /// Ob der weltunabhängige Slot [slotIndex] (0..14) freigeschaltet ist.
  bool istSlotFreigeschaltet(int slotIndex) =>
      _state.istSlotFreigeschaltet(slotIndex);

  /// Ob alle 15 weltunabhängigen Sticker gesammelt sind (Issue #38 K9).
  bool get weltBuchVoll => _state.weltBuchVoll;

  /// Schaltet den weltunabhängigen Slot [slotIndex] (0..14) explizit frei.
  void schalteWeltSlotFrei(int slotIndex) {
    _apply(_state.schalteWeltSlotFrei(slotIndex));
  }

  /// Meldet ein gelöstes Puzzle (Anforderung 5): schaltet genau 1 Teil des
  /// aktuellen Stickers frei. Bei vollem Buch (Anforderung 6) keine Vergabe
  /// und keine Benachrichtigung mehr.
  void onPuzzleSolved() {
    _apply(_state.registerSolvedPuzzle());
  }

  /// Meldet eine Mathe-Antwort der Mathe-Spiele an den gemeinsamen Lernstand
  /// (N10-3, Entscheidung A: automatischer Aufstieg bei stabilen Erfolgen,
  /// app-weit; AP5: Abstieg nach drei Fehlern in Folge im selben [spiel], ein
  /// Spielwechsel setzt den Fehlerzähler zurück).
  void erfasseMatheAntwort(bool richtig, {MatheSpiel? spiel}) {
    _apply(_state.erfasseMatheAntwort(richtig, spiel: spiel));
  }

  /// Wo das Kind nach dem aktuellen Stand rechnet (AP5b) – die Wahl, die der
  /// Eltern-Bereich anzeigt: [RechenStart.vorschule] in der Einstiegsstufe,
  /// sonst [RechenStart.grundschule].
  RechenStart get rechenStart => _state.lernstand.rechenStart;

  /// Eltern-Bereich (AP5b, Anforderung 10 des Issue 37): „Vorschule“ lässt
  /// das Kind in der Einstiegsstufe beginnen („Zählen und Plus bis 10“),
  /// „Grundschule“ in der bisherigen Startstufe Klasse 1. Die Wahl gilt
  /// app-weit für die drei Mathe-Spiele, wird sofort sichtbar und dauerhaft
  /// gespeichert; ein Stand, der schon so liegt, bleibt unverändert.
  void waehleRechenStart(RechenStart start) {
    _apply(_state.waehleRechenStart(start));
  }

  /// Eltern-Bereich (Issue #8 AP2): Eltern wählen die Stufe 1 bis 4 direkt
  /// (Stufe n = Klasse n). Die Wahl gilt app-weit für die drei Mathe-Spiele,
  /// wird sofort sichtbar und dauerhaft gespeichert: Der Lernstand steht in
  /// der gewählten Klasse, das Antwortfenster ist leer, der Fehlerzähler 0
  /// (`ProgressState.waehleStufe`). Liegt der Stand schon so, bleibt alles
  /// unverändert (keine Benachrichtigung, kein Speichern).
  void waehleStufe(int stufe) {
    _apply(_state.waehleStufe(stufe));
  }

  /// Schreibt eine abgeschlossene Schatzsuche-Runde ein (N10-4): XP dazu und
  /// das nächste Schatz-Sticker-Motiv frei (max. 4).
  void onSchatzRundeAbgeschlossen({required int xp}) {
    _apply(_state.belohneSchatzRunde(xp: xp));
  }

  /// Schreibt eine abgeschlossene Mathe-Markt-Runde ein (N11-4): XP dazu
  /// (1 je Kundenauftrag), Münz-Bonus in den Beutel und das nächste
  /// Markt-Sticker-Motiv frei (max. 4).
  void onMarktRundeAbgeschlossen({required int xp, required int muenzen}) {
    _apply(_state.belohneMarktRunde(xp: xp, muenzen: muenzen));
  }

  /// Schreibt ein abgeschlossenes Duell ein (N12-3): 3 XP je Sieg, Siege für
  /// die Liga-Progression; nach 3 Siegen Aufstieg mit Urkunden-Sticker. Eine
  /// Niederlage ändert nichts (keine Bestrafungs-Mechanik).
  void onDuellRundeAbgeschlossen({required bool sieg}) {
    _apply(_state.belohneDuellRunde(sieg: sieg));
  }

  /// Leert das Stickerbuch („Nochmal von vorn“ in der Abschluss-Anzeige,
  /// Entwurf, Abschnitt 4) und löscht den gespeicherten Stand dauerhaft.
  void resetAll() {
    final next = _state.reset();
    final geaendert = next != _state;
    _state = next;
    if (geaendert) {
      notifyListeners();
    }
    final store = _store;
    if (store != null) {
      _einreihen(store.zuruecksetzen);
    }
  }

  void _apply(ProgressState next) {
    if (next == _state) {
      // Gleich dem gespeicherten Fortschritt, aber z. B. mit fortgezähltem
      // Fehlerzähler des Lernstands (Sitzungszustand, nicht Teil der
      // Gleichheit, AP5): still übernehmen – nichts Sichtbares ändert sich,
      // es wird weder benachrichtigt noch gespeichert.
      if (!identical(next, _state)) _state = next;
      return;
    }
    _state = next;
    notifyListeners();
    final store = _store;
    if (store != null) {
      _einreihen(() => store.speichern(next));
    }
  }

  void _einreihen(Future<void> Function() aktion) {
    final vorher = _schreibKette;
    _schreibKette = vorher.then((_) async {
      try {
        await aktion();
      } on Object catch (fehler, stackTrace) {
        _fehlerMelder(fehler, stackTrace);
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
