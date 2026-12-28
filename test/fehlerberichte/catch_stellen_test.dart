import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Wachtest zum Inventar der Fangstellen (AP3 „Bewusst abgefangene Fehler an
/// Sentry melden“, Spezifikation Anforderung 8): Jeder `catch`- oder
/// `on … {`-Block unter `lib/`, der einen Fehler abfängt und weiterlaufen
/// lässt, meldet ihn an die Fehlerberichte – über `meldeGefangenenFehler`,
/// einen injizierten `fehlerMelder`/`_fehlerMelder`, die `_melde`-Hilfen
/// bzw. eine `Fehlermeldebremse`, oder `Sentry.captureException`. Ein
/// bewusster Verzicht trägt im Block den Kommentar
/// `// kein-fehlerbericht: <Grund>` – mit Grund, damit die Ausnahme begrenzt
/// bleibt. Das Inventar aller Stellen liegt in `docs/fehlerberichte.md`;
/// dieser Test hält es aktuell (neue Fangstellen fallen sofort auf).
void main() {
  group('AP3-8: Jede Fangstelle unter lib/ meldet ihren Fehler', () {
    test('kein catch/on-Block verschluckt einen Fehler ohne Meldung oder '
        'gekennzeichneten Verzicht', () {
      final verstoesse = <String>[];
      var meldend = 0;
      var verzicht = 0;
      for (final datei in _dartDateienUnter('lib')) {
        final ergebnis = _pruefe(datei.readAsStringSync(), _norm(datei.path));
        verstoesse.addAll(ergebnis.verstoesse);
        meldend += ergebnis.meldend;
        verzicht += ergebnis.verzicht;
      }

      expect(
        verstoesse,
        isEmpty,
        reason:
            'Diese Fangstellen fangen einen Fehler ab und laufen weiter, '
            'ohne ihn zu melden (AP3, Anforderung 8): $verstoesse – entweder '
            'melden (meldeGefangenenFehler / fehlerMelder) oder im Block '
            '`// kein-fehlerbericht: <Grund>` tragen und in '
            'docs/fehlerberichte.md aufnehmen.',
      );
      // Sanity: Der Scanner findet die bekannten Stellen (33 meldende, zwei
      // gekennzeichnete Verzichte – siehe docs/fehlerberichte.md).
      expect(meldend, greaterThanOrEqualTo(30), reason: 'meldende Fangstellen');
      expect(
        verzicht,
        greaterThanOrEqualTo(2),
        reason: 'gekennzeichnete Verzichte',
      );
    });

    test(
      'das Inventar docs/fehlerberichte.md nennt jede Datei mit Fangstelle',
      () {
        final inventar = File('docs/fehlerberichte.md');
        expect(
          inventar.existsSync(),
          isTrue,
          reason:
              'Inventar der Fangstellen fehlt (Entwurf AP3: Liste in '
              'docs/fehlerberichte.md).',
        );
        final text = inventar.readAsStringSync();
        final fehlend = <String>[];
        for (final datei in _dartDateienUnter('lib')) {
          final pfad = _norm(datei.path);
          if (_fangstellen(_maskiere(datei.readAsStringSync())).isEmpty) {
            continue;
          }
          if (!text.contains(pfad)) fehlend.add(pfad);
        }
        expect(
          fehlend,
          isEmpty,
          reason:
              'Dateien mit Fangstellen, die das Inventar nicht nennt: '
              '$fehlend',
        );
      },
    );
  });

  group('Erkennung: Scanner', () {
    const quelle = '''
void f() {
  // catch (_) {} im Kommentar zählt nicht
  final text = 'catch (_) { meldeGefangenenFehler(x, y); }';
  try {
    g();
  } on Foo catch (e, st) {
    meldeGefangenenFehler(e, st);
  } on Bar {
    // kein-fehlerbericht: erwartet hier
  } catch (e) {
    werfeMeldung(e);
  } finally {
    i();
  }
}
''';

    test('findet catch- und on-Blöcke, ignoriert Kommentare und Texte', () {
      final stellen = _fangstellen(_maskiere(quelle));
      expect(stellen, hasLength(3));
      final ruempfe = stellen
          .map((s) => _maskiere(quelle).substring(s.rumpfStart, s.rumpfEnde))
          .toList();
      expect(ruempfe[0], contains('meldeGefangenenFehler'));
      expect(ruempfe[1], isNot(contains('kein-fehlerbericht')));
      expect(ruempfe[2], contains('werfeMeldung'));
    });

    test('ein stummer catch-Block fällt als Verstoß auf, ein gekennzeichneter '
        'Verzicht nicht', () {
      const still = '''
void f() {
  try {
    g();
  } catch (_) {
    // absichtlich ignorieren
  } on FormatException catch (e, st) {
    fehlerMelder?.call(e, st);
  } on StateError {
    // kein-fehlerbericht: nur ein Test
  }
}
''';
      final ergebnis = _pruefe(still, 'lib/beispiel.dart');
      expect(ergebnis.verstoesse, ['lib/beispiel.dart:4']);
      expect(ergebnis.meldend, 1);
      expect(ergebnis.verzicht, 1);
    });
  });
}

/// Prüft [quelle] (Datei [pfad]): Verstöße als `pfad:Zeile`, Zahl der
/// meldenden und der gekennzeichneten Blöcke.
({List<String> verstoesse, int meldend, int verzicht}) _pruefe(
  String quelle,
  String pfad,
) {
  final maske = _maskiere(quelle);
  final verstoesse = <String>[];
  var meldend = 0;
  var verzicht = 0;
  for (final stelle in _fangstellen(maske)) {
    final rumpf = maske.substring(stelle.rumpfStart, stelle.rumpfEnde);
    if (_melderMuster.any((muster) => muster.hasMatch(rumpf))) {
      meldend++;
      continue;
    }
    final roh = quelle.substring(stelle.rumpfStart, stelle.rumpfEnde);
    if (RegExp(r'kein-fehlerbericht:\s*\S').hasMatch(roh)) {
      verzicht++;
      continue;
    }
    final zeile = '\n'.allMatches(maske.substring(0, stelle.beginn)).length + 1;
    verstoesse.add('$pfad:$zeile');
  }
  return (verstoesse: verstoesse, meldend: meldend, verzicht: verzicht);
}

/// Eine Fangstelle: Beginn des Schlüsselworts bzw. `on` und Grenzen des
/// Rumpfs (ohne die geschweiften Klammern).
typedef _Fangstelle = ({int beginn, int rumpfStart, int rumpfEnde});

final List<RegExp> _melderMuster = <RegExp>[
  RegExp(r'\bmeldeGefangenenFehler\s*\('),
  RegExp(r'\b_?fehlerMelder\s*(\?\s*\.\s*call)?\s*\('),
  RegExp(r'\b_melde\s*\('),
  RegExp(r'\w*Bremse\s*\.\s*melde\s*\('),
  RegExp(r'\bSentry\s*\.\s*captureException\s*\('),
  RegExp(r'\.\s*meldeException\s*\('),
];

/// Alle `catch (…)`- und `} on Typ {`-Blöcke in [maske] (maskierter Code
/// ohne Kommentare und Zeichenketten-Inhalte).
List<_Fangstelle> _fangstellen(String maske) {
  final stellen = <_Fangstelle>[];
  for (final m in RegExp(r'\bcatch\s*\(').allMatches(maske)) {
    final klammerZu = _nachKlammerZu(maske, m.end - 1);
    if (klammerZu == -1) continue;
    // Nach der Parameterliste folgt (ggf. nach Whitespace) der Rumpf `{ … }`.
    final rumpfEnde = _nachKlammerZu(maske, klammerZu + 1, '{', '}');
    if (rumpfEnde == -1) continue;
    final rumpfStart = maske.indexOf('{', klammerZu + 1);
    stellen.add((
      beginn: m.start,
      rumpfStart: rumpfStart + 1,
      rumpfEnde: rumpfEnde,
    ));
  }
  for (final m in RegExp(
    r'\}\s*on\s+[A-Za-z_][A-Za-z0-9_<>,\s?]*\{',
  ).allMatches(maske)) {
    final klammerAuf = m.end - 1;
    final rumpfEnde = _nachKlammerZu(maske, klammerAuf, '{', '}');
    if (rumpfEnde == -1) continue;
    stellen.add((
      beginn: m.start + 1,
      rumpfStart: klammerAuf + 1,
      rumpfEnde: rumpfEnde,
    ));
  }
  stellen.sort((a, b) => a.beginn.compareTo(b.beginn));
  return stellen;
}

/// Index der zum Zeichen an [von] gehörigen schließenden Klammer – bei `(`…
/// `)` bzw. [auf]/[zu] mit Verschachtelung; `-1`, wenn keine folgt.
int _nachKlammerZu(String text, int von, [String auf = '(', String zu = ')']) {
  if (von >= text.length || text[von] != auf) {
    // Nur Whitespace bis zur öffnenden Klammer erlaubt.
    var i = von;
    while (i < text.length && RegExp(r'\s').hasMatch(text[i])) {
      i++;
    }
    if (i >= text.length || text[i] != auf) return -1;
    von = i;
  }
  var tiefe = 0;
  for (var i = von; i < text.length; i++) {
    if (text[i] == auf) tiefe++;
    if (text[i] == zu) {
      tiefe--;
      if (tiefe == 0) return i;
    }
  }
  return -1;
}

Iterable<File> _dartDateienUnter(String wurzel) sync* {
  for (final datei in Directory(
    wurzel,
  ).listSync(recursive: true).whereType<File>()) {
    if (datei.path.endsWith('.dart')) yield datei;
  }
}

String _norm(String pfad) => pfad.replaceAll('\\', '/');

/// Ersetzt Kommentare und Inhalte von Zeichenketten (inklusive
/// Interpolationen) durch Leerzeichen – Zeilenenden bleiben, damit
/// Zeilennummern und Klammer-Zählung stabil sind.
String _maskiere(String quelle) {
  final zeichen = quelle.split('');
  var i = 0;
  while (i < zeichen.length) {
    final c = zeichen[i];
    final next = i + 1 < zeichen.length ? zeichen[i + 1] : '';
    if (c == '/' && next == '/') {
      final ende = quelle.indexOf('\n', i);
      i = _leere(zeichen, i, ende == -1 ? zeichen.length : ende);
    } else if (c == '/' && next == '*') {
      final ende = quelle.indexOf('*/', i + 2);
      i = _leere(zeichen, i, ende == -1 ? zeichen.length : ende + 2);
    } else if (c == "'" || c == '"') {
      i = _maskiereZeichenkette(quelle, zeichen, i, roh: false);
    } else if (c == 'r' &&
        (next == "'" || next == '"') &&
        (i == 0 || !RegExp(r'[A-Za-z0-9_$]').hasMatch(zeichen[i - 1]))) {
      i = _maskiereZeichenkette(quelle, zeichen, i + 1, roh: true);
    } else {
      i++;
    }
  }
  return zeichen.join();
}

int _leere(List<String> zeichen, int von, int bis) {
  for (var k = von; k < bis; k++) {
    if (zeichen[k] != '\n') zeichen[k] = ' ';
  }
  return bis;
}

/// Maskiert die Zeichenkette ab dem öffnenden Anführungszeichen [start] und
/// liefert den Index hinter ihrem Ende.
int _maskiereZeichenkette(
  String quelle,
  List<String> zeichen,
  int start, {
  required bool roh,
}) {
  final anf = quelle[start];
  final dreifach = quelle.startsWith(anf * 3, start);
  var i = start + (dreifach ? 3 : 1);
  while (i < quelle.length) {
    final c = quelle[i];
    if (c == '\\' && !roh) {
      i += 2;
      continue;
    }
    if (c == '\$' && i + 1 < quelle.length && quelle[i + 1] == '{') {
      i = _ueberspringeInterpolation(quelle, zeichen, i + 2);
      continue;
    }
    if (c == anf && (!dreifach || quelle.startsWith(anf * 3, i))) {
      final ende = i + (dreifach ? 3 : 1);
      return _leere(zeichen, start, ende);
    }
    i++;
  }
  return _leere(zeichen, start, quelle.length);
}

/// Überspringt den Code einer `${…}`-Interpolation (mit eigenen
/// Zeichenketten und Klammern) und liefert den Index hinter `}`.
int _ueberspringeInterpolation(String quelle, List<String> zeichen, int start) {
  var tiefe = 1;
  var i = start;
  while (i < quelle.length && tiefe > 0) {
    final c = quelle[i];
    final next = i + 1 < quelle.length ? quelle[i + 1] : '';
    if (c == '{') {
      tiefe++;
      i++;
    } else if (c == '}') {
      tiefe--;
      i++;
    } else if (c == "'" || c == '"') {
      i = _maskiereZeichenkette(quelle, zeichen, i, roh: false);
    } else if (c == '/' && (next == '/' || next == '*')) {
      if (next == '/') {
        final ende = quelle.indexOf('\n', i);
        i = ende == -1 ? quelle.length : ende;
      } else {
        final ende = quelle.indexOf('*/', i + 2);
        i = ende == -1 ? quelle.length : ende + 2;
      }
    } else {
      i++;
    }
  }
  return i;
}
