import 'package:flutter/widgets.dart';

import 'pausen_steuerung.dart';

/// Beobachter des App-Lifecycle an der [PausenSteuerung] (Issue #88 AP1,
/// Entwurf Abschnitt 2): Verlässt die App den Vordergrund, setzt er den Grund
/// [PausenGrund.hintergrund]; mit `resumed` hebt er ihn auf.
///
/// `inactive`, `hidden`, `paused` und `detached` zählen alle als Hintergrund
/// – sie sind die Vorstufe von `paused` (Spezifikation Anforderung 4) und
/// seit AP7 (Issue 37) verhält sich das Duell genau so: Auch eine kurze
/// `inactive`-Unterbrechung (System-Dialog, Benachrichtigung) pausiert, und
/// nach Rückkehr wartet der Drache mindestens 2 s.
///
/// In der App-Wurzel angemeldet, versorgt er jede gekoppelte Steuerung. Ein
/// Spiel-Screen ohne App-Wurzel (isolierte Widget-Tests) meldet seinen
/// eigenen Beobachter an seiner eigenen Steuerung an. Beim [anmelden] wird
/// der vom Binding zuletzt gemeldete Zustand sofort übernommen.
class AppLifecycleBeobachter extends WidgetsBindingObserver {
  AppLifecycleBeobachter(this.steuerung);

  final PausenSteuerung steuerung;

  /// Meldet den Beobachter am Binding an und übernimmt den aktuellen
  /// Lifecycle-Zustand (noch kein Zustand gemeldet: Vordergrund).
  void anmelden() {
    WidgetsBinding.instance.addObserver(this);
    final zustand = WidgetsBinding.instance.lifecycleState;
    didChangeAppLifecycleState(zustand ?? AppLifecycleState.resumed);
  }

  /// Meldet den Beobachter ab (dispose des Eigentümers).
  void abmelden() {
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    steuerung.setzeGrund(
      PausenGrund.hintergrund,
      state != AppLifecycleState.resumed,
    );
  }
}
