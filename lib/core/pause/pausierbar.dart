import 'pausen_steuerung.dart';

/// Ein Spiel, das auf die zentrale [PausenSteuerung] reagiert (Issue #88 AP1,
/// Entwurf Abschnitt 2): Pause heißt Tick-Quelle stoppen, Fortsetzen heißt an
/// gleicher Stelle weiter – ohne Nachholjagd der pausierten Zeit.
abstract class Pausierbar {
  /// Die Tick-Quelle des Spiels stoppen; die Spieluhr steht still.
  void pausieren();

  /// An gleicher Stelle weiterlaufen lassen.
  void fortsetzen();
}

/// Koppelt ein [Pausierbar] an die [PausenSteuerung]: Bei jedem Wechsel von
/// [PausenSteuerung.pausiert] wird genau einmal [Pausierbar.pausieren]
/// bzw. [Pausierbar.fortsetzen] aufgerufen – gleich welcher Grund es auslöst
/// und gleich ob Gründe gleichzeitig aktiv sind oder einander ablösen.
///
/// [koppeln] gleicht den Zustand sofort ab (pausiert → `pausieren`, sonst
/// `fortsetzen`), damit ein Spiel, das unter einem offenen Eltern-Bereich
/// startet, von Anfang an stillsteht. [trennen] hebt die Kopplung auf
/// (dispose des Spiels); der State wird nicht mehr angefasst.
class PausenKoppelung {
  PausenKoppelung({required this.steuerung, required this.ziel});

  final PausenSteuerung steuerung;
  final Pausierbar ziel;

  bool _gekoppelt = false;
  bool _pausiert = false;

  /// Ob das [ziel] aktuell pausiert ist (letzter abgeglichener Zustand).
  bool get pausiert => _pausiert;

  /// Meldet die Kopplung an und gleicht den Zustand ab.
  void koppeln() {
    if (_gekoppelt) return;
    _gekoppelt = true;
    steuerung.addListener(_onAenderung);
    _abgleichen(erzwingen: true);
  }

  /// Meldet die Kopplung ab; ein erneutes [koppeln] ist möglich.
  void trennen() {
    if (!_gekoppelt) return;
    _gekoppelt = false;
    steuerung.removeListener(_onAenderung);
  }

  void _onAenderung() => _abgleichen(erzwingen: false);

  void _abgleichen({required bool erzwingen}) {
    final jetzt = steuerung.pausiert;
    if (!erzwingen && jetzt == _pausiert) return;
    _pausiert = jetzt;
    if (jetzt) {
      ziel.pausieren();
    } else {
      ziel.fortsetzen();
    }
  }
}
