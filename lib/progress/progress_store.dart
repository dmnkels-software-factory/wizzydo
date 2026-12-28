import 'progress_state.dart';

/// Callback zum Melden abgefangener Persistenz-Fehler (z. B. defekte
/// Datenbankdatei oder Schreibfehler) – im Produktivbetrieb an Sentry (falls
/// aktiv), in Tests frei injizierbar.
typedef ProgressFehlerMelder = void Function(
  Object fehler,
  StackTrace stackTrace,
);

/// Dauerhafte Ablage des App-Fortschritts (AP1).
///
/// Im Produktivbetrieb liegt dahinter die lokale drift/SQLite-Datenbank
/// (`DriftProgressStore`); Unit- und Widget-Tests können stattdessen
/// [InMemoryProgressStore] oder einen eigenen Wrapper injizieren.
abstract class ProgressStore {
  /// Lädt den zuletzt vollständig gespeicherten Fortschritt.
  ///
  /// Gibt `null` zurück, wenn noch kein Stand vorliegt (erster Start) oder der
  /// Fortschritt per [zuruecksetzen] geleert wurde.
  Future<ProgressState?> laden();

  /// Speichert [zustand] vollständig und atomar (in einer Transaktion).
  Future<void> speichern(ProgressState zustand);

  /// Löscht den gesamten gespeicherten Fortschritt dauerhaft („Nochmal von
  /// vorn“).
  Future<void> zuruecksetzen();

  /// Gibt offene Ressourcen (z. B. die Datenbankverbindung) frei.
  Future<void> schliessen() async {}
}

/// Reine In-Memory-Ablage für Tests ohne Dateisystem.
class InMemoryProgressStore implements ProgressStore {
  /// Erzeugt eine In-Memory-Ablage; [initial] `null` entspricht einem frischen
  /// Start ohne gespeicherten Stand.
  InMemoryProgressStore({ProgressState? initial}) : _zustand = initial;

  ProgressState? _zustand;

  /// Aktuell gespeicherter Stand (`null` = leer / zurückgesetzt).
  ProgressState? get aktuellerStand => _zustand;

  @override
  Future<ProgressState?> laden() async => _zustand;

  @override
  Future<void> speichern(ProgressState zustand) async {
    _zustand = zustand;
  }

  @override
  Future<void> zuruecksetzen() async {
    _zustand = null;
  }

  @override
  Future<void> schliessen() async {}
}
