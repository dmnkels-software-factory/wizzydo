/// Lesen von Kotlin-Gradle-Skripten (`*.gradle.kts`) als Text für
/// Abnahmetests, die Bau-Konfiguration prüfen, die am Artefakt allein nicht
/// sichtbar ist: AK1 in `test/abnahme/signierung_test.dart` (keine
/// `signingConfig` im Release-Build-Typ) und BR-5a in
/// `test/abnahme/ap38_build_reparatur_apk_icon_abnahme_test.dart` (Vertrag des
/// Bau-Hakens).
///
/// Das Kommentar- und Klammerlesen kennt die Kotlin-Syntax, soweit sie in den
/// Projekt-Skripten vorkommt: `//`-Zeilen- und `/* */`-Blockkommentare,
/// Zeichenketten `"…"` und `"""…"""` mit Escape-Folgen und Schablonen `${…}`
/// (darin wieder Klammern und Zeichenketten).
library;

import 'dart:io';

/// Ordner, die kein Projektinhalt sind: Zwischenerzeugnisse des Baus, der
/// Pub-Werkzeuge und des Repos.
const Set<String> keineProjektordner = <String>{
  'build',
  '.dart_tool',
  '.git',
  '.gradle',
  '.kotlin',
};

/// [quelle] ohne `//`-Zeilen- und `/* */`-Blockkommentare. Kommentarzeichen
/// werden Zeichen für Zeichen durch Leerzeichen ersetzt (Zeilenumbrüche
/// bleiben), damit Positionen erhalten bleiben. Ein `//` innerhalb einer
/// Zeichenkette (z. B. eine URL) ist kein Kommentar.
String ohneKommentare(String quelle) {
  final ausgabe = StringBuffer();
  var i = 0;
  while (i < quelle.length) {
    final c = quelle[i];
    if (c == '/' && i + 1 < quelle.length && quelle[i + 1] == '/') {
      final zeilenende = quelle.indexOf('\n', i);
      final stop = zeilenende == -1 ? quelle.length : zeilenende;
      ausgabe.write(' ' * (stop - i));
      i = stop;
      continue;
    }
    if (c == '/' && i + 1 < quelle.length && quelle[i + 1] == '*') {
      final ende = quelle.indexOf('*/', i + 2);
      final stop = ende == -1 ? quelle.length : ende + 2;
      ausgabe.write(
        quelle.substring(i, stop).replaceAll(RegExp(r'[^\n]'), ' '),
      );
      i = stop;
      continue;
    }
    if (c == '"') {
      final ende = zeichenketteEnde(quelle, i);
      ausgabe.write(quelle.substring(i, ende));
      i = ende;
      continue;
    }
    ausgabe.write(c);
    i++;
  }
  return ausgabe.toString();
}

/// Lage des Blocks `{ … }`, der im [code] (ohne Kommentare) auf den
/// Bezeichner [name] folgt (`buildTypes {`, `release {`): `anfang` ist der
/// Index des Bezeichners, `ende` der Index hinter der schließenden `}` – null,
/// wenn es keinen gibt oder die Klammer nicht geschlossen ist.
({int anfang, int ende})? blockSpanne(String code, String name) {
  final beginn = RegExp('\\b${RegExp.escape(name)}\\s*\\{').firstMatch(code);
  if (beginn == null) return null;
  final ende = klammerAusdruckEnde(code, beginn.end - 1);
  if (ende == -1) return null;
  return (anfang: beginn.start, ende: ende);
}

/// Inhalt des Blocks `{ … }`, der im [code] (ohne Kommentare) auf den
/// Bezeichner [name] folgt (`buildTypes {`, `release {`) – null, wenn es
/// keinen gibt oder die Klammer nicht geschlossen ist (siehe [blockSpanne]).
String? block(String code, String name) {
  final spanne = blockSpanne(code, name);
  if (spanne == null) return null;
  final oeffnende = code.indexOf('{', spanne.anfang);
  return code.substring(oeffnende + 1, spanne.ende - 1);
}

/// Index hinter der `}`, die die `{` an [oeffnende] schließt. Verschachtelte
/// Klammern und Zeichenketten (auch `${…}`-Schablonen darin) werden
/// übersprungen; -1, wenn die Klammer nicht geschlossen ist. Kommentare müssen
/// bereits entfernt sein ([ohneKommentare]).
int klammerAusdruckEnde(String s, int oeffnende) {
  var tiefe = 0;
  var i = oeffnende;
  while (i < s.length) {
    final c = s[i];
    if (c == '"') {
      i = zeichenketteEnde(s, i);
      continue;
    }
    if (c == '{') {
      tiefe++;
    } else if (c == '}') {
      tiefe--;
      if (tiefe == 0) return i + 1;
    }
    i++;
  }
  return -1;
}

/// Index hinter der schließenden Anführung der Zeichenkette, die an
/// [oeffnende] beginnt (`"…"` oder `"""…"""`); [s].length, wenn sie nicht
/// geschlossen ist. Eine Schablone `${…}` wird als Klammerausdruck gelesen
/// (siehe [klammerAusdruckEnde]), `$name` übersprungen.
int zeichenketteEnde(String s, int oeffnende) {
  final dreifach = s.startsWith('"""', oeffnende);
  var i = oeffnende + (dreifach ? 3 : 1);
  while (i < s.length) {
    final c = s[i];
    if (c == r'\') {
      i += 2;
      continue;
    }
    if (c == r'$' && i + 1 < s.length) {
      if (s[i + 1] == '{') {
        final ende = klammerAusdruckEnde(s, i + 1);
        if (ende == -1) return s.length;
        i = ende;
      } else {
        i += 2;
      }
      continue;
    }
    if (c == '"') {
      if (dreifach) {
        if (s.startsWith('"""', i)) return i + 3;
      } else {
        return i + 1;
      }
    }
    i++;
  }
  return s.length;
}

/// Gradle-Dateien unter [wurzel] – `*.gradle`, `*.gradle.kts` und
/// `gradle.properties` – ohne Bau- und Cache-Ordner, Pfade normalisiert mit
/// `/`, sortiert.
List<String> gradleDateienUnter(String wurzel) {
  return dateienUnter(wurzel)
      .where(
        (pfad) =>
            pfad.endsWith('.gradle') ||
            pfad.endsWith('.gradle.kts') ||
            pfad.endsWith('/gradle.properties') ||
            pfad == 'gradle.properties',
      )
      .toList()
    ..sort();
}

/// Alle Dateien unter [wurzel] (Pfade normalisiert mit `/`), rekursiv, ohne
/// die Ordner [ohne] (Standard: [keineProjektordner]) auf jeder Ebene und ohne
/// symbolischen Verknüpfungen zu folgen.
Iterable<String> dateienUnter(
  String wurzel, {
  Set<String> ohne = keineProjektordner,
}) sync* {
  final stapel = <Directory>[Directory(wurzel)];
  while (stapel.isNotEmpty) {
    final ordner = stapel.removeLast();
    if (!ordner.existsSync()) continue;
    for (final eintrag in ordner.listSync(followLinks: false)) {
      if (eintrag is Directory) {
        if (ohne.contains(_name(eintrag.path))) continue;
        stapel.add(eintrag);
      } else if (eintrag is File) {
        yield _normalisiert(eintrag.path);
      }
    }
  }
}

/// Pfad mit `/` und ohne führendes `./` (wie `Directory('.')` ihn liefert).
String _normalisiert(String pfad) {
  final teile = pfad.replaceAll('\\', '/').split('/');
  if (teile.first == '.') teile.removeAt(0);
  return teile.join('/');
}

String _name(String pfad) {
  final normalisiert = pfad.replaceAll('\\', '/');
  final teile = normalisiert.split('/');
  return teile.last.isEmpty ? teile[teile.length - 2] : teile.last;
}
