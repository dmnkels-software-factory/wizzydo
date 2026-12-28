import 'package:flutter/widgets.dart';

/// Bestehende Keys der Zahlen-Schatzsuche (N10) – sie bleiben trotz des
/// Bilderbuch-Looks stabil (Abnahme der Rolle Test, `abnahme_helfer`).
/// Die interaktiven Bausteine tragen zusätzlich die `touch-`-Keys der
/// Konvention (`touch-zurueck`, `touch-ton`, `touch-antwort-<n>`).
abstract final class SchatzKeys {
  /// Zurück-Knopf der Kopfleiste (umschließt `touch-zurueck`).
  static const Key zurueck = ValueKey<String>('schatz-zurueck');

  /// Der Zauberspruch (Aufgabentext) auf dem Spruch-Band – genau ein `Text`
  /// darunter, damit die Abnahme ihn lesen und ausrechnen kann.
  static const Key zauberspruch = ValueKey<String>('schatz-zauberspruch');

  /// Hinweis nach einer falschen Antwort. Ein abgelaufenes Zeitfenster zeigt
  /// ihn nicht (Issue #2): Nachdenken kostet keinen Versuch.
  static const Key hinweis = ValueKey<String>('schatz-hinweis');

  /// Lob-Band während des Laufs zur nächsten Truhe.
  static const Key lob = ValueKey<String>('schatz-lob');

  /// Antwort-Kristall [index] (umschließt `touch-antwort-<index>`).
  static Key antwort(int index) => ValueKey<String>('schatz-antwort-$index');
}

/// Texte der Schatzsuche im Bilderbuch-Stil (Entwurf 05_schatzsuche; die
/// Hinweis- und Lob-Texte sind unverändert, die Abnahme prüft sie).
abstract final class SchatzTexte {
  /// Badge über dem Spruch-Band.
  static const String zauberspruch = 'Zauberspruch';

  static const String hinweis = 'Fast! Probier es nochmal.';

  /// Hinweis-Banner bei einem wiederholten Tipp auf eine bereits gezählte
  /// falsche Option (Issue 86, Entwurf Abschnitt 4): ein Hinweis, keine
  /// Fehlerreaktion – kein Ton, kein orangenes Wackeln, kein weiterer Fehler.
  static const String hinweisWiederholt =
      'Schon probiert! Such eine andere Zahl.';

  static const String lob = 'Super! Die Truhe ist offen!';

  /// Lücke im Spruch-Band.
  static const String frage = '?';
}
