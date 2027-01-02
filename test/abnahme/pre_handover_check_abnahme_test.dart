import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Abnahme AP1 – Gate-Skript `tools/pre_handover_check.dart` (Issue „Prüfung
/// ergänzen: bestehende-tests-nach-verhaltensaenderung-nicht-angepasst“,
/// PR #33). Kein App-Code, kein Bildschirm – deshalb keine Bildschirmfotos.
///
/// Geprüfte Akzeptanzkriterien der Spezifikation (AP1):
/// 1. „Ein Skript des Projekts führt `flutter test` über alle Dateien unter
///    `test/` aus und endet mit Exit-Code ≠ 0, sobald irgendein Test
///    fehlschlägt; belegt durch einen Probelauf mit absichtlich
///    fehlschlagendem Test, dessen Fehlschlag in der Ausgabe erkennbar ist
///    und dessen Probe-Datei danach wieder entfernt ist.“ [test]
/// 2. „Nach einer Verhaltensänderung werden veraltete Goldens und alte
///    Abnahmetests schon vor der Übergabe rot gemeldet; belegt durch eine
///    Probe mit nicht angepasstem Golden (Exit-Code ≠ 0, Golden-Fehlschlag
///    in der Ausgabe).“ [test]
/// 3. „Bei grüner statischer Analyse und grüner voller Suite endet das
///    Skript mit Exit-Code 0 und meldet die Übergabe als freigegeben.“
///    [test]
/// 4. „Bei fehlgeschlagener Prüfung gibt das Skript einen deutschen
///    Sperr-Hinweis aus, der die gesperrte Übergabe, den fehlgeschlagenen
///    Schritt und den erneuten Aufruf nennt.“ [test]
///
/// Was eine Rolle der Factory vor der Übergabe erlebt: Sie ruft von der
/// Projektwurzel `dart run tools/pre_handover_check.dart` auf, sieht die
/// ungefilterte Ausgabe von `flutter analyze` und `flutter test` (alle
/// Dateien unter `test/`) und am Ende entweder die Freigabe oder den
/// Sperr-Hinweis mit dem fehlgeschlagenen Schritt und dem erneuten Aufruf.
/// Der Exit-Code entscheidet, ob die Übergabe zustande kommt.
///
/// Ablauf (Reihenfolge wie der Hinweis der Spezifikation – erst grün, dann
/// rot): Jeder Lauf startet das echte Skript als Kindprozess und ist ein
/// echter Volllauf (Analyse plus volle Suite); die drei Läufe dauern zusammen
/// etwa dreimal eine Suite. Deshalb kein Timeout je Lauf (`Timeout.none`): Ein
/// zu knappes Timeout würde diesen Probe-Test rot und damit das Gate sperren,
/// obwohl die Suite in Ordnung ist.
///
/// 1. Grüner Lauf – aktueller Stand ohne Störung: Exit-Code 0 und
///    Freigabe-Meldung; Analyse läuft vor der Suite, beide Ausgaben kommen
///    durch (Kriterium 3).
/// 2. Roter Lauf – zwei temporäre Dateien außerhalb von `test/abnahme/`
///    (`test/zz_pre_handover_probe/`): ein absichtlich fehlschlagender Test
///    und ein Golden-Test ohne Referenzdatei („nicht angepasstes Golden“).
///    Erwartet: Exit-Code ≠ 0, Sperr-Hinweis mit „Schritt: flutter test“ und
///    erneuten Aufruf, beide Fehlschläge in der Ausgabe erkennbar; danach
///    sind die Probendateien wieder entfernt (Kriterien 1, 2, 4).
/// 3. Analyse-roter Lauf – eine temporäre Datei mit Analyse-Fehler:
///    Exit-Code ≠ 0, Sperr-Hinweis mit „Schritt: flutter analyze“ – der
///    fehlgeschlagene Schritt wird beim Namen genannt (Kriterium 4). Läuft
///    kurz, weil das Skript nach dem ersten roten Schritt endet.
///
/// Rekursionsschutz: Das Skript setzt für seinen `flutter test`-Lauf
/// `PRE_HANDOVER_CHECK=1`; im verschachtelten Lauf überspringt sich diese
/// Datei, damit nicht erneut das Skript startet.
///
/// Probendateien und diese Datei müssen analyse-sauber sein, sonst scheitert
/// der rote Lauf an `flutter analyze` statt an `flutter test`. Die Probe
/// führt ihr Golden absichtlich nicht unter `goldens/`, damit der
/// Golden-Wachtest (AP10-24) im roten Lauf kein unbekanntes Muster meldet;
/// `autoUpdateGoldenFiles` bleibt unangetastet (sonst legte Flutter die
/// fehlende PNG an).
void main() {
  final verschachtelt = Platform.environment[rekursionsSchutzVariable] == '1';

  group('PHC-AP1 Übergabeprüfung (tools/pre_handover_check.dart)', () {
    setUpAll(() {
      // Reste eines abgebrochenen Laufs dürfen den grünen Lauf rot machen.
      entferneProbeOrdner();
      expect(
        File(skriptPfad).existsSync(),
        isTrue,
        reason: '$skriptPfad fehlt – das Gate-Skript (AP1) ist nicht da.',
      );
    });

    test('PHC-AP1 K3 „Grüner Lauf“: Ohne Störung endet das Skript mit '
        'Exit-Code 0, die Analyse läuft vor der Suite, beide Ausgaben kommen '
        'durch und die Übergabe wird freigegeben', () async {
      expect(
        Directory(probeOrdner).existsSync(),
        isFalse,
        reason: 'Vor dem grünen Lauf darf keine Probendatei liegen.',
      );

      final lauf = await skriptLaufenLassen();

      expect(
        lauf.exitCode,
        0,
        reason: 'Exit-Code ${lauf.exitCode} statt 0.\n${lauf.diagnose}',
      );
      expect(
        lauf.stdout,
        contains('Übergabe freigegeben'),
        reason: 'Freigabe-Meldung fehlt.\n${lauf.diagnose}',
      );
      expect(
        lauf.stdout,
        isNot(contains('ÜBERGABE GESPERRT')),
        reason: 'Trotz grünem Lauf gesperrt.\n${lauf.diagnose}',
      );

      // Erst flutter analyze, danach flutter test – beide Ausgaben
      // unverändert durchgereicht.
      final analyse = lauf.ausgabe.indexOf('No issues found');
      expect(
        analyse,
        greaterThanOrEqualTo(0),
        reason:
            'Die Ausgabe von flutter analyze („No issues found“) fehlt '
            'im Durchreichen.\n${lauf.diagnose}',
      );
      final suite = RegExp(r'All (other )?tests passed!')
          .firstMatch(lauf.ausgabe);
      expect(
        suite,
        isNotNull,
        reason:
            'Die Abschlussmeldung von flutter test fehlt im '
            'Durchreichen.\n${lauf.diagnose}',
      );
      expect(
        suite!.start,
        greaterThan(analyse),
        reason:
            'flutter test muss nach flutter analyze laufen.\n'
            '${lauf.diagnose}',
      );
    }, timeout: Timeout.none);

    test('PHC-AP1 K1/K2/K4 „Roter Lauf“: Ein absichtlich fehlschlagender Test '
        'und ein Golden ohne Referenz unter test/ sperren die Übergabe '
        '(Exit-Code ≠ 0, Sperr-Hinweis mit Schritt flutter test und erneutem '
        'Aufruf), beide Fehlschläge stehen in der Ausgabe, die Probendateien '
        'sind danach entfernt', () async {
      // Reste entfernen und in jedem Fall wieder aufräumen – auch wenn
      // dieser Test abbricht (addTearDown läuft beim Ende des Tests).
      entferneProbeOrdner();
      addTearDown(entferneProbeOrdner);

      final fehlschlagDatei = File(
        '$probeOrdner/zz_probe_fehlschlag_test.dart',
      );
      final goldenDatei = File('$probeOrdner/zz_probe_golden_test.dart');
      Directory(probeOrdner).createSync(recursive: true);
      fehlschlagDatei.writeAsStringSync(probeFehlschlagQuelle);
      goldenDatei.writeAsStringSync(probeGoldenQuelle);
      expect(
        fehlschlagDatei.existsSync() && goldenDatei.existsSync(),
        isTrue,
        reason: 'Probendateien konnten nicht angelegt werden.',
      );

      try {
        final lauf = await skriptLaufenLassen();

        // Kriterium 1: Jeder fehlgeschlagene Test → Exit-Code ≠ 0, und
        // der Fehlschlag ist in der Ausgabe erkennbar (als rot markierter
        // Test „[E]“).
        expect(
          lauf.exitCode,
          isNot(0),
          reason:
              'Trotz rotem Test Exit-Code ${lauf.exitCode}.\n'
              '${lauf.diagnose}',
        );
        expect(
          RegExp('$markerFehlschlag[^\\n]*\\[E\\]').hasMatch(lauf.ausgabe),
          isTrue,
          reason:
              'Der absichtlich fehlgeschlagene Test $markerFehlschlag '
              'ist in der Ausgabe nicht als Fehlschlag erkennbar.\n'
              '${lauf.diagnose}',
        );

        // Kriterium 2: Das nicht angepasste Golden wird rot gemeldet.
        expect(
          RegExp('$markerGolden[^\\n]*\\[E\\]').hasMatch(lauf.ausgabe),
          isTrue,
          reason:
              'Der Golden-Fehlschlag $markerGolden ist in der Ausgabe '
              'nicht als Fehlschlag erkennbar.\n${lauf.diagnose}',
        );
        expect(
          RegExp(
            'golden[^\\n]*$markerGolden',
            caseSensitive: false,
          ).hasMatch(lauf.ausgabe),
          isTrue,
          reason:
              'Die Ausgabe nennt keinen Golden-Vergleich für '
              '$markerGolden.\n${lauf.diagnose}',
        );

        // Kriterium 4: Deutscher Sperr-Hinweis mit gesperrter Übergabe,
        // fehlgeschlagenem Schritt und erneutem Aufruf.
        expect(
          lauf.stdout,
          contains('ÜBERGABE GESPERRT'),
          reason: 'Sperr-Hinweis fehlt.\n${lauf.diagnose}',
        );
        expect(
          lauf.stdout,
          contains('Schritt: flutter test'),
          reason:
              'Der Sperr-Hinweis nennt den Schritt flutter test '
              'nicht.\n${lauf.diagnose}',
        );
        expect(
          lauf.stdout,
          contains('Keine Übergabe an die nächste Rolle'),
          reason:
              'Der Sperr-Hinweis nennt die Regel (keine Übergabe) '
              'nicht.\n${lauf.diagnose}',
        );
        expect(
          lauf.stdout,
          contains('dart run tools/pre_handover_check.dart'),
          reason:
              'Der Sperr-Hinweis nennt den erneuten Aufruf '
              'nicht.\n${lauf.diagnose}',
        );
        expect(
          lauf.stdout,
          isNot(contains('Übergabe freigegeben')),
          reason: 'Trotz Rot freigegeben.\n${lauf.diagnose}',
        );
      } finally {
        entferneProbeOrdner();
      }

      // Kriterium 1: „dessen Probe-Datei danach wieder entfernt ist“.
      expect(
        Directory(probeOrdner).existsSync(),
        isFalse,
        reason:
            'Probendateien unter $probeOrdner sind nach dem Lauf nicht '
            'entfernt.',
      );
    }, timeout: Timeout.none);

    test('PHC-AP1 K4 „Analyse-roter Lauf“: Schlägt die statische Analyse fehl, '
        'sperrt das Skript mit Exit-Code ≠ 0 und nennt im Sperr-Hinweis den '
        'Schritt flutter analyze und den erneuten Aufruf', () async {
      entferneProbeOrdner();
      addTearDown(entferneProbeOrdner);

      final analyseDatei = File('$probeOrdner/zz_probe_analyse_test.dart');
      Directory(probeOrdner).createSync(recursive: true);
      analyseDatei.writeAsStringSync(probeAnalyseQuelle);

      try {
        final lauf = await skriptLaufenLassen();

        expect(
          lauf.exitCode,
          isNot(0),
          reason:
              'Trotz Analyse-Fehler Exit-Code ${lauf.exitCode}.\n'
              '${lauf.diagnose}',
        );
        expect(
          lauf.ausgabe,
          contains(markerAnalyse),
          reason:
              'Der Analyse-Fehler $markerAnalyse steht nicht in der '
              'Ausgabe.\n${lauf.diagnose}',
        );
        expect(
          lauf.stdout,
          contains('ÜBERGABE GESPERRT'),
          reason: 'Sperr-Hinweis fehlt.\n${lauf.diagnose}',
        );
        expect(
          lauf.stdout,
          contains('Schritt: flutter analyze'),
          reason:
              'Der Sperr-Hinweis nennt den Schritt flutter analyze '
              'nicht.\n${lauf.diagnose}',
        );
        expect(
          lauf.stdout,
          contains('Keine Übergabe an die nächste Rolle'),
          reason: 'Sperr-Regel fehlt.\n${lauf.diagnose}',
        );
        expect(
          lauf.stdout,
          contains('dart run tools/pre_handover_check.dart'),
          reason: 'Erneuter Aufruf fehlt.\n${lauf.diagnose}',
        );
        expect(
          lauf.stdout,
          isNot(contains('Übergabe freigegeben')),
          reason: 'Trotz Rot freigegeben.\n${lauf.diagnose}',
        );
      } finally {
        entferneProbeOrdner();
      }
      expect(
        Directory(probeOrdner).existsSync(),
        isFalse,
        reason: 'Probendateien unter $probeOrdner nicht entfernt.',
      );
    }, timeout: Timeout.none);
  }, skip: verschachtelt ? rekursionsHinweis : false);
}

/// Umgebungsvariable des Rekursionsschutzes (Wert `1` nur im vom Skript
/// gestarteten `flutter test`-Lauf).
const rekursionsSchutzVariable = 'PRE_HANDOVER_CHECK';

/// Überspringungs-Grund im verschachtelten Lauf.
const rekursionsHinweis =
    '$rekursionsSchutzVariable=1: Dieser Lauf wurde vom Skript selbst '
    'gestartet – kein zweiter verschachtelter Durchlauf.';

/// Das Gate-Skript und sein Aufruf von der Projektwurzel.
const skriptPfad = 'tools/pre_handover_check.dart';
const skriptArgumente = <String>['run', skriptPfad];

/// Probendateien liegen außerhalb von `test/abnahme/`.
const probeOrdner = 'test/zz_pre_handover_probe';

/// Marker, an denen ein Fehlschlag in der Ausgabe erkennbar ist.
const markerFehlschlag = 'PROBE_ABSICHTLICHER_FEHLSCHLAG';
const markerGolden = 'PROBE_GOLDEN_OHNE_REFERENZ';
const markerAnalyse = 'PROBE_ANALYSE_FEHLER';

/// Absichtlich fehlschlagender Test (analyse-sauber, damit der rote Lauf
/// an `flutter test` scheitert und nicht an der Analyse).
const probeFehlschlagQuelle =
    '''
import 'package:flutter_test/flutter_test.dart';

/// Probe der Übergabeprüfung: schlägt absichtlich fehl.
void main() {
  test('$markerFehlschlag schlägt absichtlich fehl', () {
    fail('$markerFehlschlag: absichtlich roter Test der Übergabeprüfung');
  });
}
''';

/// Golden-Test ohne Referenzdatei („nicht angepasstes Golden“) – schlägt
/// fehl, weil die PNG nicht existiert und nichts automatisch erzeugt wird.
/// Import wie im Projekt (`material_ui`, nicht das missbilligte
/// `package:flutter/material.dart`, dessen Info-Hinweis die Analyse rot
/// machen würde).
const probeGoldenQuelle =
    '''
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Probe der Übergabeprüfung: Golden-Test ohne Referenzdatei.
void main() {
  testWidgets('$markerGolden Golden fehlt', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('$markerGolden'))),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$markerGolden.png'),
    );
  });
}
''';

/// Datei mit Analyse-Fehler (undefinierter Name) – `flutter analyze` wird rot.
const probeAnalyseQuelle =
    '''
// Probe der Übergabeprüfung: absichtlicher Analyse-Fehler ($markerAnalyse).
void main() {
  $markerAnalyse;
}
''';

/// Ergebnis eines Laufs des Gate-Skripts.
class SkriptLauf {
  const SkriptLauf({
    required this.exitCode,
    required this.stdout,
    required this.stderr,
  });

  final int exitCode;
  final String stdout;
  final String stderr;

  /// stdout und stderr vereinigt – Flutter schreibt teils nach stderr.
  String get ausgabe => '$stdout\n$stderr';

  /// Kurze Diagnose für Fehlermeldungen: Ende von stdout und stderr.
  String get diagnose =>
      '--- Ende stdout ---\n${schwanz(stdout)}\n'
      '--- Ende stderr ---\n${schwanz(stderr)}';
}

/// Startet das Gate-Skript wie eine Rolle der Factory (von der
/// Projektwurzel, `dart run tools/pre_handover_check.dart`), sammelt seine
/// Ausgabe und wartet auf den Exit-Code. Bricht der Test ab, wird der
/// Prozess spätestens beim Ende des Tests beendet.
Future<SkriptLauf> skriptLaufenLassen() async {
  final prozess = await Process.start(
    'dart',
    skriptArgumente,
    workingDirectory: Directory.current.path,
  );
  addTearDown(prozess.kill);

  final stdoutPuffer = StringBuffer();
  final stderrPuffer = StringBuffer();
  final decoder = const Utf8Decoder(allowMalformed: true);
  final gesammelt = Future.wait<void>([
    prozess.stdout.transform(decoder).forEach(stdoutPuffer.write),
    prozess.stderr.transform(decoder).forEach(stderrPuffer.write),
  ]);
  final exitCode = await prozess.exitCode;
  await gesammelt;

  return SkriptLauf(
    exitCode: exitCode,
    stdout: stdoutPuffer.toString(),
    stderr: stderrPuffer.toString(),
  );
}

/// Entfernt das Probendatei-Verzeichnis samt Resten (idempotent).
void entferneProbeOrdner() {
  final ordner = Directory(probeOrdner);
  if (ordner.existsSync()) {
    ordner.deleteSync(recursive: true);
  }
}

/// Letzte [laenge] Zeichen von [text] (die Meldungen des Skripts stehen am
/// Ende der Ausgabe).
String schwanz(String text, [int laenge = 4000]) =>
    text.length <= laenge ? text : '…${text.substring(text.length - laenge)}';
