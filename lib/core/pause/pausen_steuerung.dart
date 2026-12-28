import 'package:flutter/foundation.dart';

/// Warum ein Spiel gerade pausiert (Issue #88 AP1, Entwurf Abschnitt 3).
///
/// Die [PausenSteuerung] sammelt die Gründe; ist einer aktiv, steht das
/// spielzeitführende Spiel still. Mehrere Gründe können gleichzeitig aktiv
/// sein (z. B. Eltern-Bereich offen, während die App in den Hintergrund geht)
/// – erst wenn der letzte wegfällt, läuft das Spiel an gleicher Stelle weiter.
enum PausenGrund {
  /// Der Eltern-Bereich wird geöffnet: Erwachsenen-Sperre und Eltern-Sheet
  /// (`showElternBereich`), vom langen Druck auf den Lautsprecher bis das
  /// Sheet geschlossen ist.
  elternbereich,

  /// Ein modales Bottom-Sheet ist offen (`AppBottomSheet.zeigen`; fremde
  /// `showModalBottomSheet`-Aufrufe zählt der [PausenNavigatorBeobachter]
  /// der App-Wurzel mit).
  bottomSheet,

  /// Die App ist nicht im Vordergrund (`AppLifecycleState` ≠ `resumed`;
  /// `inactive`/`hidden` sind die Vorstufe von `paused` und zählen mit).
  hintergrund,
}

/// Zentrale Pausenquelle aller Spiele (Issue #88 AP1, Entwurf Abschnitt 1).
///
/// Der Zustand ist die Menge [aktiveGruende]; [pausiert] ist `true`, sobald
/// sie nicht leer ist. Geändert wird sie nur vom Eltern-Bereich, vom
/// Sheet-Einstieg [AppBottomSheet] und vom Lifecycle-Beobachter der
/// App-Wurzel. Spiele lesen sie über eine [PausenKoppelung]
/// (lib/core/pause/pausierbar.dart) und bekommen jeden Wechsel von [pausiert]
/// genau einmal gemeldet. Benachrichtigt wird nur bei echter Änderung.
///
/// Zählweise: [setzeGrund] ist idempotent (Eltern-Bereich, Hintergrund);
/// [grundHinzu]/[grundWeg] zählen verschachtelte Sheets mit einem
/// Tiefenzähler – der Grund gilt erst als weg, wenn das letzte Sheet
/// geschlossen ist.
class PausenSteuerung extends ChangeNotifier {
  /// Erzeugt eine Steuerung ohne aktive Gründe (nicht pausiert).
  PausenSteuerung();

  final Map<PausenGrund, int> _tiefe = <PausenGrund, int>{};

  /// Ob mindestens ein Grund aktiv ist.
  bool get pausiert => aktiveGruende.isNotEmpty;

  /// Die aktuell aktiven Gründe (unveränderliche Menge, bei jedem Aufruf
  /// neu gebaut).
  Set<PausenGrund> get aktiveGruende => Set<PausenGrund>.unmodifiable(
    PausenGrund.values.where((grund) => (_tiefe[grund] ?? 0) > 0),
  );

  /// Setzt [grund] idempotent: `aktiv` meldet ihn einmal an, `false` hebt ihn
  /// auf. Für Quellen, die ihren Zustand selbst kennen (Eltern-Bereich offen
  /// oder nicht, App im Vordergrund oder nicht); ein erneutes Anmelden ohne
  /// Zwischenabmeldung ändert nichts.
  void setzeGrund(PausenGrund grund, bool aktiv) {
    final tiefe = _tiefe[grund] ?? 0;
    if (aktiv ? tiefe > 0 : tiefe == 0) return;
    _aendern(() => _tiefe[grund] = aktiv ? 1 : 0);
  }

  /// Meldet [grund] an (Tiefenzähler): Jeder Aufruf braucht genau einen
  /// zugehörigen [grundWeg] – verschachtelte Sheets halten den Grund so lange
  /// oben, bis das letzte geschlossen ist.
  void grundHinzu(PausenGrund grund) =>
      _aendern(() => _tiefe[grund] = (_tiefe[grund] ?? 0) + 1);

  /// Hebt einen [grundHinzu] auf; ohne zugehörigen Aufruf geschieht nichts.
  void grundWeg(PausenGrund grund) {
    final tiefe = _tiefe[grund] ?? 0;
    if (tiefe == 0) return;
    _aendern(() => _tiefe[grund] = tiefe - 1);
  }

  /// Führt [aenderung] aus und benachrichtigt nur, wenn sich [pausiert] oder
  /// die Menge [aktiveGruende] wirklich geändert hat (ein geschachteltes
  /// zweites Sheet bleibt ohne Meldung).
  void _aendern(void Function() aenderung) {
    final vorherPausiert = pausiert;
    final vorherige = aktiveGruende;
    aenderung();
    if (pausiert != vorherPausiert ||
        !setEquals(aktiveGruende, vorherige)) {
      notifyListeners();
    }
  }
}
