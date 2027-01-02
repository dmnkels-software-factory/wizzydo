// Prüfung vor der Übergabe (Pre-Handover-Gate): `flutter analyze` und danach
// `flutter test` ohne Pfadargument – also über alle Dateien unter `test/`,
// nicht nur die des aktuellen Arbeitspakets – nacheinander ausführen, die
// Ausgabe beider Befehle unverändert durchreichen und den Exit-Code des ersten
// fehlgeschlagenen Schritts übernehmen.
//
// Hintergrund (Issue „Prüfung ergänzen: bestehende-tests-nach-
// verhaltensaenderung-nicht-angepasst“): Nach einer Verhaltensänderung wurden
// veraltete Goldens und alte Abnahmetests bisher erst beim Deployment rot,
// weil nur die Dateien des eigenen Arbeitspakets liefen. Das Gate macht diese
// Fehler schon vor der Übergabe (Entwicklung → Test, Test → Review) sichtbar;
// bei Exit-Code ≠ 0 kommt keine Übergabe zustande.
//
// Aufruf (aus der Projektwurzel):
//   dart run tools/pre_handover_check.dart
//
// Exit-Codes:
//   0                             beide Schritte grün – Übergabe freigegeben
//   Exit-Code des ersten          Übergabe gesperrt (jedenfalls ≠ 0)
//     fehlgeschlagenen Schritts
//   2                             Startfehler: nicht aus der Projektwurzel
//                                 aufgerufen (keine pubspec.yaml im
//                                 Arbeitsverzeichnis) oder `flutter` nicht
//                                 startbar
//
// Rekursionsschutz: Der vom Skript gestartete `flutter test`-Lauf bekommt die
// Umgebungsvariable PRE_HANDOVER_CHECK=1 (alle übrigen Variablen bleiben
// erhalten). Der Probe-Abnahmetest des Skripts überspringt sich bei gesetzter
// Variable, damit im verschachtelten Lauf nicht erneut das Skript startet.
//
// Nur `dart:io` – keine Paketabhängigkeiten, kein Netz, keine Secrets.
import 'dart:io';

/// Umgebungsvariable des Rekursionsschutzes (Wert `1` nur im vom Skript
/// gestarteten `flutter test`-Prozess und dessen Kindern).
const rekursionsSchutzVariable = 'PRE_HANDOVER_CHECK';

/// Exit-Code bei Startfehlern (nicht aus der Projektwurzel, `flutter` nicht
/// startbar).
const exitCodeStartfehler = 2;

/// Ein Schritt des Gates.
class Schritt {
  const Schritt(this.name, this.argumente, {required this.rekursionsSchutz});

  /// Name im Sperr-Hinweis und in der Kopfzeile, z. B. `flutter analyze`.
  final String name;

  /// Argumente hinter `flutter`; `flutter test` bewusst ohne Pfadargument,
  /// damit alle Dateien unter `test/` laufen.
  final List<String> argumente;

  /// Ob der gestartete Prozess die Umgebungsvariable
  /// [rekursionsSchutzVariable] bekommt.
  final bool rekursionsSchutz;
}

/// Feste Reihenfolge: erst die statische Analyse, dann die volle Testsuite.
/// Nach dem ersten Fehlschlag wird gestoppt – ist beides rot, ist zuerst der
/// Analyse-Fehler zu beheben.
const schritte = <Schritt>[
  Schritt('flutter analyze', ['analyze'], rekursionsSchutz: false),
  Schritt('flutter test', ['test'], rekursionsSchutz: true),
];

const freigabeMeldung =
    'Prüfung vor der Übergabe bestanden (flutter analyze + alle Tests grün) – '
    'Übergabe freigegeben.';

/// Sperr-Hinweis als drei Zeilen: gesperrte Übergabe mit dem fehlgeschlagenen
/// Schritt, Regel und erneuter Aufruf.
String sperrMeldung(String schritt) =>
    'ÜBERGABE GESPERRT – Prüfung vor der Übergabe fehlgeschlagen '
    '(Schritt: $schritt).\n'
    'Keine Übergabe an die nächste Rolle. Fehler beheben und erneut ausführen:\n'
    '  dart run tools/pre_handover_check.dart';

Future<void> main() async {
  if (!File('pubspec.yaml').existsSync()) {
    await _schreibe(
      stderr,
      'pre_handover_check: Bitte aus der Projektwurzel aufrufen – im '
      'Arbeitsverzeichnis ${Directory.current.path} liegt keine pubspec.yaml. '
      'Aufruf: dart run tools/pre_handover_check.dart',
    );
    await _beenden(exitCodeStartfehler);
    return;
  }

  for (final schritt in schritte) {
    await _schreibe(stdout, '[pre_handover_check] ${schritt.name}');
    final exitCode = await _ausfuehren(schritt);
    if (exitCode == null) {
      // Prozess nicht startbar – Meldung steht bereits auf stderr.
      await _schreibe(stdout, sperrMeldung(schritt.name));
      await _beenden(exitCodeStartfehler);
      return;
    }
    if (exitCode != 0) {
      await _schreibe(stdout, sperrMeldung(schritt.name));
      await _beenden(exitCode);
      return;
    }
  }

  await _schreibe(stdout, freigabeMeldung);
  await _beenden(0);
}

/// Startet `flutter <argumente>` aus der Projektwurzel, reicht Ein- und
/// Ausgabe unverändert durch und liefert den Exit-Code des Prozesses – oder
/// `null`, wenn sich der Prozess nicht starten ließ (einzeilige Meldung auf
/// stderr).
Future<int?> _ausfuehren(Schritt schritt) async {
  final umgebung = schritt.rekursionsSchutz
      ? {...Platform.environment, rekursionsSchutzVariable: '1'}
      : null;
  try {
    final prozess = await Process.start(
      'flutter',
      schritt.argumente,
      mode: ProcessStartMode.inheritStdio,
      environment: umgebung,
    );
    return await prozess.exitCode;
  } on ProcessException catch (e) {
    await _schreibe(
      stderr,
      'pre_handover_check: `${schritt.name}` ließ sich nicht starten '
      '(${e.message}).',
    );
    return null;
  }
}

/// Schreibt [text] auf [ausgabe] und hält die Reihenfolge der Ausgabe stabil:
/// Erst nach dem Leeren des Puffers folgt die unverändert durchgereichte
/// Ausgabe des nächsten Prozesses.
Future<void> _schreibe(Stdout ausgabe, String text) async {
  ausgabe.writeln(text);
  await ausgabe.flush();
}

Future<void> _beenden(int code) async {
  await stdout.flush();
  await stderr.flush();
  exit(code);
}
