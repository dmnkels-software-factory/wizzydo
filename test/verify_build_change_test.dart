import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/verify_build_change.dart';

/// Unit-Tests für das Prüfskript `tool/verify_build_change.dart` (Issue
/// „Prüfung ergänzen: build-aenderung-nicht-mit-pipeline-befehl-
/// verifiziert“, AP1): Es entscheidet anhand der übergebenen
/// Änderungsliste, ob der Prüfbau nötig ist (Pfad unter `android/`, Endung
/// `.gradle`, Dateiname `pubspec.yaml`, Pfad unter `tool/`), überspringt ihn
/// sonst mit Meldung und Exit-Code 0 und sperrt im Stand AP1 bei
/// build-relevanter Änderung mit Exit-Code 2, bis der Prüfbau (AP2) läuft.
///
/// Alles ohne Bau: Die Entscheidung ist eine reine Funktion, der Ablauf wird
/// direkt (`skriptMain` mit String-Puffer) und einmal als Prozesslauf
/// (`dart run …`, nur Skip-Lauf) geprüft.
void main() {
  group('istBuildRelevant: je Pfadart ein Trigger (AK1)', () {
    test('Pfad unter android/ ist build-relevant', () {
      for (final pfad in const [
        'android/app/src/main/AndroidManifest.xml',
        'android/app/build.gradle.kts',
        'android/gradle.properties',
        'android/settings.gradle',
      ]) {
        expect(istBuildRelevant([pfad]), isTrue, reason: pfad);
        expect(ersterBuildRelevanterPfad([pfad]), pfad, reason: pfad);
      }
    });

    test('Datei mit Endung .gradle ist build-relevant – auch außerhalb von '
        'android/ und unabhängig von der Groß-/Kleinschreibung', () {
      for (final pfad in const ['build.gradle', 'android/app/build.gradle']) {
        expect(istBuildRelevant([pfad]), isTrue, reason: pfad);
      }
      expect(istBuildRelevant(['BUILD.GRADLE']), isTrue);
      expect(ersterBuildRelevanterPfad(['BUILD.GRADLE']), 'BUILD.GRADLE');
    });

    test('Datei namens pubspec.yaml ist build-relevant – auch in einem '
        'Unterverzeichnis', () {
      expect(istBuildRelevant(['pubspec.yaml']), isTrue);
      expect(ersterBuildRelevanterPfad(['pubspec.yaml']), 'pubspec.yaml');
      expect(istBuildRelevant(['example/pubspec.yaml']), isTrue);
    });

    test('Pfad unter tool/ ist build-relevant', () {
      for (final pfad in const [
        'tool/verify_apk.dart',
        'tool/verify_build_change.dart',
        'tool/unter/ordner/datei.txt',
      ]) {
        expect(istBuildRelevant([pfad]), isTrue, reason: pfad);
        expect(ersterBuildRelevanterPfad([pfad]), pfad, reason: pfad);
      }
    });

    test('ersterBuildRelevanterPfad liefert den ersten Treffer in '
        'Listenreihenfolge', () {
      expect(
        ersterBuildRelevanterPfad([
          'lib/main.dart',
          'README.md',
          'tool/verify_apk.dart',
          'android/app/build.gradle',
        ]),
        'tool/verify_apk.dart',
      );
    });
  });

  group('kein Trigger ohne build-relevanten Pfad (AK2)', () {
    test('lib/, test/, README.md, docs/, assets/ lösen keinen Bau aus', () {
      expect(
        istBuildRelevant([
          'lib/main.dart',
          'lib/ui/screens/home/home_screen.dart',
          'test/verify_build_change_test.dart',
          'test/abnahme/ap1_home_abnahme_test.dart',
          'README.md',
          'docs/fehlerberichte.md',
          'assets/ui/wizzy.png',
          'analysis_options.yaml',
          'dart_test.yaml',
        ]),
        isFalse,
      );
      expect(ersterBuildRelevanterPfad(['lib/main.dart', 'README.md']), isNull);
      expect(istBuildRelevant(const []), isFalse);
    });

    test('Ähnliche Namen ohne Regelbezug sind kein Trigger: toolbox/, '
        'androidx/, my.pubspec.yaml, pubspec.lock, gradle ohne Punkt', () {
      for (final pfad in const [
        'toolbox/x.dart',
        'androidx/foo.dart',
        'androidtools/x.gradle.md',
        'my.pubspec.yaml',
        'pubspec.lock',
        'docs/pubspec.yaml.md',
        'lib/gradle',
        'lib/build.gradle.bak',
        'tools/android_sdk_setup.dart',
        'tool',
      ]) {
        expect(istBuildRelevant([pfad]), isFalse, reason: pfad);
      }
    });

    test('Leerzeilen und Zeilen nur aus Leerraum werden ignoriert', () {
      expect(istBuildRelevant(['', '   ', '\t', '\r']), isFalse);
      expect(ersterBuildRelevanterPfad(['', '  ', 'lib/a.dart']), isNull);
    });
  });

  group('Normalisierung der Pfade', () {
    test('trimmen, Backslash → Schrägstrich, führendes ./ entfernen', () {
      expect(normalisierePfad('  lib/a.dart  '), 'lib/a.dart');
      expect(
        normalisierePfad(r'android\app\build.gradle'),
        'android/app/build.gradle',
      );
      expect(normalisierePfad('./pubspec.yaml'), 'pubspec.yaml');
      expect(normalisierePfad('.\\.\\tool\\x.dart'), 'tool/x.dart');
      expect(normalisierePfad('././lib/a.dart'), 'lib/a.dart');
      expect(
        normalisierePfad(r'.\android\app\build.gradle.kts'),
        'android/app/build.gradle.kts',
      );
    });

    test('normalisierte Formen werden als build-relevant erkannt und '
        'normalisiert gemeldet', () {
      expect(
        ersterBuildRelevanterPfad([r'.\android\app\build.gradle.kts']),
        'android/app/build.gradle.kts',
      );
      expect(ersterBuildRelevanterPfad([' ./pubspec.yaml ']), 'pubspec.yaml');
      expect(ersterBuildRelevanterPfad(['lib/a.dart\r']), isNull);
    });
  });

  group('Feste Konstanten des Skripts', () {
    test(
      'Platzhalter sind erfundene feste Werte und stecken im Bau-Befehl',
      () {
        expect(platzhalterDsn, 'https://public@pruefbau.invalid/1');
        expect(platzhalterUmgebung, 'pruefbau');
        expect(
          bauBefehlArgumente,
          contains('--dart-define=FEHLERBERICHTE_DSN=$platzhalterDsn'),
        );
        expect(
          bauBefehlArgumente,
          contains(
            '--dart-define=FEHLERBERICHTE_UMGEBUNG=$platzhalterUmgebung',
          ),
        );
        expect(bauBefehl, contains(platzhalterDsn));
        expect(bauBefehl, contains(platzhalterUmgebung));
      },
    );

    test('BAU-BEFEHL-Zeile entspricht Programm plus Argumentliste des '
        'Pipeline-Befehls (Release, android-arm64)', () {
      expect(bauBefehl, 'flutter ${bauBefehlArgumente.join(' ')}');
      expect(bauBefehl, startsWith('flutter '));
      expect(bauBefehlArgumente, contains('--release'));
      expect(bauBefehlArgumente, contains('--target-platform'));
      expect(bauBefehlArgumente, contains('android-arm64'));
    });

    test('Exit-Codes und Prüfnamen sind fest', () {
      expect(exitCodeOk, 0);
      expect(exitCodeBedienfehler, 1);
      expect(exitCodeBau, 2);
      expect(exitCodeVerifyApk, 3);
      expect(exitCodeApkIcon, 4);
      expect(pruefungBau, 'Bau');
      expect(pruefungVerifyApk, 'verify_apk');
      expect(pruefungApkIcon, 'apk-icon');
      expect(
        ergebnisFehlgeschlagen(pruefungBau),
        'ERGEBNIS: FEHLGESCHLAGEN (Bau)',
      );
      expect(
        fehlgeschlagenZeile(pruefungVerifyApk, 'Exit 1'),
        'FEHLGESCHLAGEN: verify_apk – Exit 1',
      );
      expect(
        bauEntscheidungBuildRelevant('tool/x.dart'),
        'BAU-ENTSCHEIDUNG: build-relevant (tool/x.dart)',
      );
    });
  });

  group('skriptMain im Direktaufruf', () {
    late Directory temp;
    late StringSink ausgabe;

    String schreibeListe(String inhalt) {
      final datei = File('${temp.path}/geaendert.txt')
        ..writeAsStringSync(inhalt, flush: true);
      return datei.path;
    }

    setUp(() {
      temp = Directory.systemTemp.createTempSync('verify_build_change_');
      ausgabe = StringBuffer();
    });

    tearDown(() {
      if (temp.existsSync()) temp.deleteSync(recursive: true);
    });

    test('ohne build-relevante Änderung (nur lib/, test/, README.md): '
        'Überspringen wird gemeldet, Exit-Code 0, keine Sperr-Zeile', () {
      final datei = schreibeListe(
        'lib/main.dart\n'
        'test/verify_build_change_test.dart\n'
        'README.md\n',
      );

      final code = skriptMain(['--geaendert', datei], ausgabe: ausgabe);

      final text = ausgabe.toString();
      expect(code, exitCodeOk);
      expect(text, contains(modusPruefbau));
      expect(text, contains(bauEntscheidungUebersprungen));
      expect(text, contains('BAU-ENTSCHEIDUNG: übersprungen'));
      expect(text, contains(ergebnisOk));
      expect(text, isNot(contains('FEHLGESCHLAGEN')));
      expect(text, isNot(contains('build-relevant (')));
      expect('ERGEBNIS:'.allMatches(text).length, 1);
    });

    test('mit build-relevanter Änderung (Stand AP1): Entscheidung nennt den '
        'ersten Pfad, Sperre mit Nennung „Bau“ und Exit-Code 2 – kein Bau '
        'wird übersprungen und keiner als bestanden gemeldet', () {
      final datei = schreibeListe(
        'lib/main.dart\n'
        'README.md\n'
        './tool/verify_apk.dart\n'
        'android/app/build.gradle\n',
      );

      final code = skriptMain(['--geaendert', datei], ausgabe: ausgabe);

      final text = ausgabe.toString();
      expect(code, exitCodeBau);
      expect(text, contains(modusPruefbau));
      expect(
        text,
        contains('BAU-ENTSCHEIDUNG: build-relevant (tool/verify_apk.dart)'),
      );
      expect(text, contains('FEHLGESCHLAGEN: Bau – '));
      expect(text, contains('ERGEBNIS: FEHLGESCHLAGEN (Bau)'));
      expect(text, isNot(contains(ergebnisOk)));
      expect(text, isNot(contains('übersprungen')));
      expect('ERGEBNIS:'.allMatches(text).length, 1);
    });

    test(
      'fehlende Eingabedatei: Meldung mit Dateipfad, Nutzung, Exit-Code 1',
      () {
        final code = skriptMain([
          '--geaendert',
          '${temp.path}/gibt-es-nicht.txt',
        ], ausgabe: ausgabe);

        final text = ausgabe.toString();
        expect(code, exitCodeBedienfehler);
        expect(text, contains('FEHLER: Eingabedatei'));
        expect(text, contains('gibt-es-nicht.txt'));
        expect(text, contains('ist nicht lesbar'));
        expect(text, contains(nutzung));
        expect(text, isNot(contains('ERGEBNIS:')));
      },
    );

    test('Bedienfehler: keine Argumente, --geaendert ohne Datei, doppeltes '
        '--geaendert, unbekannte Option und positionales Argument – jeweils '
        'Nutzung und Exit-Code 1', () {
      for (final args in const <List<String>>[
        [],
        ['--geaendert'],
        ['--geaendert', 'a.txt', '--geaendert', 'b.txt'],
        ['--apk', 'x.apk'],
        ['--help'],
        ['lib/main.dart'],
      ]) {
        ausgabe = StringBuffer();
        final code = skriptMain(args, ausgabe: ausgabe);
        final text = ausgabe.toString();
        expect(code, exitCodeBedienfehler, reason: '$args');
        expect(text, startsWith('FEHLER: '), reason: '$args');
        expect(text, contains(nutzung), reason: '$args');
        expect(text, isNot(contains('ERGEBNIS:')), reason: '$args');
      }
    });

    test('parseArgumente: gültige Form liefert die Datei', () {
      final argumente = parseArgumente(['--geaendert', 'liste.txt']);
      expect(argumente.ok, isTrue);
      expect(argumente.geaendertDatei, 'liste.txt');
      expect(argumente.fehler, isNull);
    });
  });

  group('Prozesslauf (dart run tool/verify_build_change.dart)', () {
    test('Skip-Lauf: nur lib/, test/ und README.md geändert – Exit-Code 0, '
        'Überspringen und ERGEBNIS: OK in der Ausgabe', () async {
      final temp = Directory.systemTemp.createTempSync('verify_build_change_');
      addTearDown(() => temp.deleteSync(recursive: true));
      final datei = File('${temp.path}/geaendert.txt')
        ..writeAsStringSync(
          'lib/main.dart\r\n'
          '\r\n'
          'test/abnahme/ap1_home_abnahme_test.dart\r\n'
          'README.md\r\n',
          flush: true,
        );

      final prozess = await Process.run('dart', [
        'run',
        'tool/verify_build_change.dart',
        '--geaendert',
        datei.path,
      ], workingDirectory: Directory.current.path);
      final text = '${prozess.stdout}\n${prozess.stderr}';

      expect(prozess.exitCode, exitCodeOk, reason: text);
      expect(text, contains(modusPruefbau));
      expect(text, contains(bauEntscheidungUebersprungen));
      expect(text, contains(ergebnisOk));
      expect(text, isNot(contains('FEHLGESCHLAGEN')));
      expect(text, isNot(contains('FEHLER:')));
    }, timeout: const Timeout(Duration(minutes: 2)));
  });
}
