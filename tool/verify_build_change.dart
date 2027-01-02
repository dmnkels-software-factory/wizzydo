/// Prüfskript für build-relevante Änderungen (Issue „Prüfung ergänzen:
/// build-aenderung-nicht-mit-pipeline-befehl-verifiziert“).
///
/// Das Skript liest die im Pull Request geänderten Pfade (Option
/// `--geaendert <datei>`, ein Pfad pro Zeile, z. B. aus
/// `git diff --name-only`) und entscheidet, ob darunter eine
/// build-relevante Änderung ist:
/// - **keine** build-relevante Änderung → der aufwendige Prüfbau wird
///   übersprungen (`BAU-ENTSCHEIDUNG: übersprungen …`), Exit-Code 0;
/// - **build-relevante** Änderung → `BAU-ENTSCHEIDUNG: build-relevant`
///   mit dem ersten Pfad. Stand AP1 endet das Skript hier mit der Sperre
///   (`FEHLGESCHLAGEN: Bau – …`, Exit-Code 2), bis der Prüfbau mit dem
///   exakten Pipeline-Befehl und die APK-Prüfungen folgen (AP2/AP3). So wird
///   ein Prüfbau nie als bestanden gemeldet, ohne gelaufen zu sein.
///
/// Build-relevant ist ein Pfad, wenn er unter `android/` oder `tool/` liegt,
/// auf `.gradle` endet (auch `.gradle.kts`, Groß-/Kleinschreibung egal) oder
/// `pubspec.yaml` heißt (auch in Unterverzeichnissen). Alles andere –
/// `lib/`, `test/`, `README.md`, `docs/` … – löst keinen Prüfbau aus.
///
/// Aufruf (aus der Projektwurzel):
///   `dart run tool/verify_build_change.dart --geaendert <datei>`
///
/// Exit-Codes: 0 = ok oder übersprungen; 1 = Bedienfehler (Argumente,
/// fehlende Eingabedatei); 2 = Bau (inkl. Vorbereitung, fehlende APK);
/// 3 = verify_apk; 4 = apk-icon. Bei Exit-Code ≠ 0 bleibt die Übergabe
/// aus (der Aufrufer wertet den Exit-Code aus).
///
/// Ausgabe: UTF-8, deutsche Meldungen, eine Zeile je Schritt, am Ende genau
/// eine `ERGEBNIS:`-Zeile. Nur `dart:io`/`dart:convert`, keine Secrets; die
/// Kernlogik (Entscheidung, Argumente, Ablauf) ist importierbar und hat beim
/// Import keine Nebenwirkungen.
library;

import 'dart:convert';
import 'dart:io';

// ---------------------------------------------------------------------------
// Konstanten
// ---------------------------------------------------------------------------

/// Platzhalter für `FEHLERBERICHTE_DSN` im Prüfbau (erfundener Wert, kein
/// Secret; die APK-Prüfungen werten nur den APK-Inhalt aus).
const platzhalterDsn = 'https://public@pruefbau.invalid/1';

/// Platzhalter für `FEHLERBERICHTE_UMGEBUNG` im Prüfbau (erfunden).
const platzhalterUmgebung = 'pruefbau';

/// Release-APK des Pipeline-Baus, relativ zur Projektwurzel.
const releaseApkPfad = 'build/app/outputs/flutter-apk/app-release.apk';

/// Argumente des exakten Bau-Befehls der Pipeline (hinter `flutter`); die
/// beiden `--dart-define`s tragen die festen Platzhalter, keinen echten
/// Schlüssel.
const bauBefehlArgumente = <String>[
  'build',
  'apk',
  '--release',
  '--target-platform',
  'android-arm64',
  '--dart-define=FEHLERBERICHTE_DSN=$platzhalterDsn',
  '--dart-define=FEHLERBERICHTE_UMGEBUNG=$platzhalterUmgebung',
];

/// Der exakte Bau-Befehl der Pipeline, wie das Skript ihn protokolliert
/// (`BAU-BEFEHL: …`) – identisch zu `flutter` + [bauBefehlArgumente].
const bauBefehl =
    'flutter build apk --release --target-platform android-arm64 '
    '--dart-define=FEHLERBERICHTE_DSN=$platzhalterDsn '
    '--dart-define=FEHLERBERICHTE_UMGEBUNG=$platzhalterUmgebung';

/// Exit-Code: ok oder übersprungen.
const exitCodeOk = 0;

/// Exit-Code: Bedienfehler (Argumente, fehlende Eingabedatei).
const exitCodeBedienfehler = 1;

/// Exit-Code: Bau fehlgeschlagen (inkl. Vorbereitung, fehlende APK).
const exitCodeBau = 2;

/// Exit-Code: `tool/verify_apk.dart` fehlgeschlagen.
const exitCodeVerifyApk = 3;

/// Exit-Code: Icon-Prüfung (apk-icon) fehlgeschlagen.
const exitCodeApkIcon = 4;

/// Name des Schritts „Bau“ in FEHLGESCHLAGEN-/ERGEBNIS-Zeile.
const pruefungBau = 'Bau';

/// Name der Prüfung `tool/verify_apk.dart` in FEHLGESCHLAGEN-/ERGEBNIS-Zeile.
const pruefungVerifyApk = 'verify_apk';

/// Name der Icon-Prüfung in FEHLGESCHLAGEN-/ERGEBNIS-Zeile.
const pruefungApkIcon = 'apk-icon';

/// Kopfzeile im Prüfbau-Modus.
const modusPruefbau = 'MODUS: PRUEFBAU';

/// Entscheidung bei build-relevanter Änderung; [pfad] ist der erste
/// build-relevante Pfad der Liste.
String bauEntscheidungBuildRelevant(String pfad) =>
    'BAU-ENTSCHEIDUNG: build-relevant ($pfad)';

/// Entscheidung ohne build-relevante Änderung (Prüfbau übersprungen).
const bauEntscheidungUebersprungen =
    'BAU-ENTSCHEIDUNG: übersprungen (keine build-relevante Änderung)';

/// Zeile eines fehlgeschlagenen Schritts bzw. einer gescheiterten Prüfung.
String fehlgeschlagenZeile(String schritt, String grund) =>
    'FEHLGESCHLAGEN: $schritt – $grund';

/// Abschlusszeile bei Erfolg.
const ergebnisOk = 'ERGEBNIS: OK';

/// Abschlusszeile bei Fehlschlag; [pruefung] ist wörtlich `Bau`, `verify_apk`
/// oder `apk-icon`.
String ergebnisFehlgeschlagen(String pruefung) =>
    'ERGEBNIS: FEHLGESCHLAGEN ($pruefung)';

/// Grundtext der Sperre im Stand AP1 (Prüfbau folgt mit AP2).
const grundPruefbauFolgt =
    'Prüfbau mit dem exakten Pipeline-Befehl ist in diesem Stand noch nicht '
    'implementiert (folgt mit AP2) – Übergabe gesperrt, bis der Prüfbau '
    'gelaufen ist';

/// Bedienungs-Hinweis (bei fehlenden oder unbekannten Argumenten).
const nutzung =
    'Nutzung: dart run tool/verify_build_change.dart --geaendert <datei> '
    '(Datei mit den geänderten Pfaden, ein Pfad pro Zeile)';

// ---------------------------------------------------------------------------
// Entscheidung: build-relevante Pfade
// ---------------------------------------------------------------------------

/// Normalisiert einen Pfad aus der Änderungsliste: trimmen, `\` → `/`,
/// führende `./` entfernen.
String normalisierePfad(String pfad) {
  var p = pfad.trim().replaceAll('\\', '/');
  while (p.startsWith('./')) {
    p = p.substring(2);
  }
  return p;
}

/// Ob ein einzelner Pfad (roh oder normalisiert) build-relevant ist.
bool istBuildRelevantPfad(String pfad) {
  final p = normalisierePfad(pfad);
  if (p.isEmpty) return false;
  if (p.startsWith('android/')) return true;
  if (p.startsWith('tool/')) return true;
  final name = p.split('/').last;
  if (name == 'pubspec.yaml') return true;
  final klein = name.toLowerCase();
  return klein.endsWith('.gradle') || klein.endsWith('.gradle.kts');
}

/// Der erste build-relevante Pfad der Änderungsliste (normalisiert) oder
/// `null`, wenn keiner der Pfade build-relevant ist.
String? ersterBuildRelevanterPfad(Iterable<String> pfade) {
  for (final roh in pfade) {
    final p = normalisierePfad(roh);
    if (p.isNotEmpty && istBuildRelevantPfad(p)) return p;
  }
  return null;
}

/// Ob die Änderungsliste mindestens einen build-relevanten Pfad enthält.
bool istBuildRelevant(Iterable<String> pfade) =>
    ersterBuildRelevanterPfad(pfade) != null;

// ---------------------------------------------------------------------------
// Eingabe
// ---------------------------------------------------------------------------

/// Liest die Änderungsliste (ein Pfad pro Zeile) als UTF-8; wirft eine
/// [FileSystemException], wenn die Datei fehlt oder nicht lesbar ist.
List<String> leseAenderungsliste(String datei) {
  final bytes = File(datei).readAsBytesSync();
  return utf8.decode(bytes, allowMalformed: true).split('\n');
}

/// Geprüfte Kommandozeilenargumente: entweder [geaendertDatei] oder eine
/// [fehler]meldung (Bedienfehler, Exit-Code 1).
class Argumente {
  const Argumente({this.geaendertDatei, this.fehler});

  /// Pfad der Datei mit den geänderten Pfaden.
  final String? geaendertDatei;

  /// Meldung des Bedienfehlers, wenn die Argumente unbrauchbar sind.
  final String? fehler;

  bool get ok => fehler == null;
}

/// Prüft die Argumente: genau `--geaendert <datei>` ist gültig.
Argumente parseArgumente(List<String> args) {
  String? geaendert;
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--geaendert') {
      if (i + 1 >= args.length) {
        return const Argumente(
          fehler: 'Nach --geaendert fehlt der Dateipfad der Änderungsliste.',
        );
      }
      if (geaendert != null) {
        return const Argumente(fehler: '--geaendert wurde mehrfach angegeben.');
      }
      geaendert = args[++i];
    } else if (arg.startsWith('-')) {
      return Argumente(fehler: 'Unbekannte Option „$arg“.');
    } else {
      return Argumente(
        fehler:
            'Überraschendes Argument „$arg“ – nur --geaendert <datei> '
            'ist erlaubt.',
      );
    }
  }
  if (geaendert == null) {
    return const Argumente(
      fehler: 'Es fehlt --geaendert <datei> mit der Änderungsliste.',
    );
  }
  return Argumente(geaendertDatei: geaendert);
}

// ---------------------------------------------------------------------------
// Ablauf
// ---------------------------------------------------------------------------

/// Ablauf des Skripts ohne Prozessende (testbar): Entscheidet anhand der
/// Änderungsliste, ob der Prüfbau nötig ist, schreibt die Ausgabezeilen in
/// [ausgabe] (Standard: `stdout`) und liefert den Exit-Code.
int skriptMain(List<String> args, {StringSink? ausgabe}) {
  final out = ausgabe ?? stdout;

  final argumente = parseArgumente(args);
  if (!argumente.ok) {
    out.writeln('FEHLER: ${argumente.fehler}');
    out.writeln(nutzung);
    return exitCodeBedienfehler;
  }
  final datei = argumente.geaendertDatei!;

  out.writeln(modusPruefbau);

  final List<String> zeilen;
  try {
    zeilen = leseAenderungsliste(datei);
  } on FileSystemException catch (e) {
    out.writeln(
      'FEHLER: Eingabedatei $datei ist nicht lesbar '
      '(${e.osError?.message ?? e.message}).',
    );
    out.writeln(nutzung);
    return exitCodeBedienfehler;
  }

  final treffer = ersterBuildRelevanterPfad(zeilen);
  if (treffer == null) {
    out.writeln(bauEntscheidungUebersprungen);
    out.writeln(ergebnisOk);
    return exitCodeOk;
  }

  out.writeln(bauEntscheidungBuildRelevant(treffer));
  // Stand AP1: Der Prüfbau selbst folgt mit AP2 – bis dahin gesperrt, damit
  // die Übergabe nie auf eine nicht gelaufene Bau-Prüfung gestützt wird.
  out.writeln(fehlgeschlagenZeile(pruefungBau, grundPruefbauFolgt));
  out.writeln(ergebnisFehlgeschlagen(pruefungBau));
  return exitCodeBau;
}

Future<void> main(List<String> args) async {
  final code = skriptMain(args);
  await stdout.flush();
  exit(code);
}
