/// Reine Entscheidungslogik für Fehlerberichte (AP6, Issue 37).
///
/// Entkoppelt die Entscheidung „Fehlerberichte an oder aus?“ vom App-Start und
/// vom Sentry-SDK, damit Unit- und Abnahmetests alle Kombinationen aus
/// Build-Modus, Umgebung und Schlüssel ohne Netzwerk und ohne SDK-Start prüfen
/// können.
library;

import 'fehlerberichte.dart';

/// Standard-Umgebung, wenn `FEHLERBERICHTE_UMGEBUNG` zur Bauzeit nicht gesetzt
/// ist (gleicher Wert wie `defaultValue` von `String.fromEnvironment`).
const String standardUmgebung = 'test';

/// `true`, wenn [umgebung] im Release-Build keine Fehlerberichte auslösen darf:
/// die Test-Umgebung (`test`, unabhängig von Groß-/Kleinschreibung und
/// umgebendem Whitespace), eine leere Angabe oder ein unaufgelöster Platzhalter
/// der Registry wie `{fehlerberichte.umgebung}`.
bool istUngueltigeReleaseUmgebung(String umgebung) {
  final bereinigt = umgebung.trim();
  if (bereinigt.isEmpty) return true;
  if (bereinigt.toLowerCase() == standardUmgebung) return true;
  if (bereinigt.startsWith('{') && bereinigt.endsWith('}')) return true;
  return false;
}

/// Reine Entscheidung (Entwurf AP6): Ob Fehlerberichte aktiv sind.
///
/// - Ohne gültigen Schlüssel ([dsnGesetzt] `false`) bleiben Fehlerberichte
///   immer aus.
/// - In einem Release-Build ([releaseBuild] `true`) bleiben Fehlerberichte
///   außerdem aus, wenn [umgebung] `test`, leer oder ein unaufgelöster
///   Platzhalter ist (Anforderung 14 / Kriterium 16: Release-Builds melden
///   nicht unter der Umgebung `test`).
/// - In Nicht-Release-Builds (z. B. Debug/Test mit injiziertem Fake-Starter)
///   reicht ein gültiger Schlüssel unabhängig von der Umgebung.
bool aktiv({
  required bool releaseBuild,
  required String umgebung,
  required bool dsnGesetzt,
}) {
  if (!dsnGesetzt) return false;
  if (releaseBuild && istUngueltigeReleaseUmgebung(umgebung)) return false;
  return true;
}

/// Kombinierte Prüfung mit dem rohen [dsn]-Wert aus `FEHLERBERICHTE_DSN`, der
/// [umgebung] aus `FEHLERBERICHTE_UMGEBUNG` und dem Build-Modus [releaseBuild].
bool fehlerberichteAktivFuerBuild({
  required String dsn,
  required String umgebung,
  required bool releaseBuild,
}) => aktiv(
  releaseBuild: releaseBuild,
  umgebung: umgebung,
  dsnGesetzt: fehlerberichteAktiv(dsn),
);
