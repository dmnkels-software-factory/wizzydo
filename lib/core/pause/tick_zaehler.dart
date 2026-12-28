/// Test-Seam von Issue #88 AP5 („Ticker wirklich gestoppt, nicht nur
/// gemutet“): Ein spielzeitführender Screen, der seine Tick-Callbacks zählt.
///
/// Duell- und Markt-Screen implementieren die Schnittstelle; Tests lesen sie
/// über `tester.state(find.byType(DuellScreen)) as TickZaehler`.
/// [tickAufrufe] zählt **jeden** Aufruf des Ticker-Callbacks des Screens –
/// auch einen, der das Spiel danach nicht weiter treibt (Pause, Vorlesen) –,
/// damit ein noch laufender Ticker nach Rundenende oder im Hintergrund
/// auffällt, obwohl sich das Spiel nicht mehr ändert. [tickerAktiv] meldet,
/// ob der Ticker des Screens gerade Frames anfordert.
abstract interface class TickZaehler {
  /// Anzahl der Tick-Callbacks des Screens seit seinem Start.
  int get tickAufrufe;

  /// Ob der Spiel-Ticker des Screens läuft (Frames anfordert) – unabhängig
  /// von kurzen Eigenanimationen wie Wobble oder Hinweis-Banner.
  bool get tickerAktiv;
}
