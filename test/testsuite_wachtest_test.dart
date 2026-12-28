import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Wachtests für AP10 (Issue 37, Anforderung 18, Kriterien 23–24):
/// - `dart_test.yaml` setzt kein `concurrency: 1` mehr – `flutter test` läuft
///   parallel.
/// - Keine Testdatei außerhalb `test/abnahme/` startet einen Release-APK-Bau
///   oder liest `app-release.apk` im Testlauf (die vollständige Prüfung über
///   `test/abnahme/` ergänzt die Rolle Test nach Bereinigung der überholten
///   APK-Abnahmen). Ein Bau ist `flutter build apk` – als Text oder als Prozess
///   mit den Argumenten `flutter`/`build`/`apk` – oder ein Prozess mit
///   `gradlew`/`assembleRelease` (dieselbe Erkennung wie im Abnahme-Wachtest
///   `ap37_ap10_testsuite_abnahme_test.dart`, AP10-23a); apksigner, keytool
///   oder `dart tool/verify_apk.dart` auf einer synthetischen APK sind kein Bau.
/// - Golden-Vergleiche (`matchesGoldenFile('goldens/…')`) sind über die
///   gesamte Testsuite (`test/golden/` und `test/abnahme/`) je Screen
///   eindeutig – keine doppelten Goldens desselben Screens (wie früher
///   `home_bilderbuch`/`ap1_home` oder `ligen_bilderbuch`/`ap8_ligen`) und
///   keine verwaisten Golden-PNGs unter `test/golden/goldens/` (für
///   `test/abnahme/goldens/` übernimmt das `ap37_ap10_testsuite_abnahme_test.dart`).
/// - Textprüfungen von `README.md`, `pubspec.yaml` und `build.gradle(.kts)`
///   bleiben nur auf der Whitelist (Fehlerberichte-README in
///   `test/fehlerberichte/datenschutz_wachtest_test.dart`).
void main() {
  group('AP10-23: Parallele Testsuite ohne In-Test-APK-Bau', () {
    test('dart_test.yaml enthält keine concurrency: 1-Einschränkung', () {
      final config = File('dart_test.yaml');
      if (!config.existsSync()) {
        // Ohne dart_test.yaml gilt ohnehin die Standard-Parallelität.
        return;
      }
      final aktiveZeilen = config
          .readAsLinesSync()
          .map((z) {
            final kommentar = z.indexOf('#');
            return (kommentar == -1 ? z : z.substring(0, kommentar)).trim();
          })
          .where((z) => z.isNotEmpty)
          .join('\n');

      expect(
        RegExp(
          r'^concurrency\s*:\s*1\b',
          multiLine: true,
        ).hasMatch(aktiveZeilen),
        isFalse,
        reason:
            'dart_test.yaml darf concurrency: 1 nicht mehr setzen – die '
            'Testsuite muss parallel laufen (AP10, Kriterium 23).',
      );
      expect(
        RegExp(r'^concurrency\s*:', multiLine: true).hasMatch(aktiveZeilen),
        isFalse,
        reason:
            'dart_test.yaml soll keine feste concurrency-Drossel erzwingen.',
      );
    });

    test('keine Testdatei unter test/ (außerhalb test/abnahme/) baut oder '
        'öffnet das Release-APK', () {
      final treffer = <String>[];
      for (final datei in _dartDateienUnter('test', ohneAbnahme: true)) {
        final pfad = _norm(datei.path);
        if (pfad == 'test/testsuite_wachtest_test.dart') continue;
        final code = _ohneKommentare(datei.readAsStringSync());
        if (startetReleaseApkBau(code)) {
          treffer.add('$pfad: startet APK-Bau');
        }
        if (code.contains('app-release.apk')) {
          treffer.add(
            '$pfad: öffnet app-release.apk innerhalb von flutter test',
          );
        }
      }
      expect(
        treffer,
        isEmpty,
        reason:
            'APK-Prüfungen gehören in den Bau-Schritt (apk/minsdk, apk/icon, '
            'tool/verify_apk.dart), nicht in flutter test: $treffer',
      );
    });

    test('Erkennung „startet APK-Bau“: flutter build apk und gradlew/'
        'assembleRelease als Prozess ja; apksigner, keytool oder verify_apk '
        'auf einer synthetischen APK nein', () {
      // Bau – muss auffallen.
      expect(startetReleaseApkBau("const text = 'flutter build apk';"), isTrue);
      expect(startetReleaseApkBau("const text = 'Flutter BUILD APK';"), isTrue);
      expect(
        startetReleaseApkBau(
          "await Process.run('flutter', ['build', 'apk', '--release']);",
        ),
        isTrue,
      );
      expect(
        startetReleaseApkBau(
          "final lauf = await Process.runSync('bash', "
          "['-c', 'cd android && ./gradlew assembleRelease']);",
        ),
        isTrue,
      );
      expect(
        startetReleaseApkBau(
          "await Process.start('./gradlew', ['assembleRelease']);",
        ),
        isTrue,
      );

      // Kein Bau: Signieren bzw. Prüfen einer synthetischen APK (so wie die
      // Unit-Tests des Bau-Werkzeugs in test/apk_icon_zuerst_test.dart es tun).
      expect(
        startetReleaseApkBau(
          "await Process.run(apksigner.path, ['verify', '--verbose', apk.path]);",
        ),
        isFalse,
      );
      expect(
        startetReleaseApkBau(
          "Process.runSync('keytool', ['-genkeypair', '-keystore', ks.path]);",
        ),
        isFalse,
      );
      expect(
        startetReleaseApkBau(
          "await Process.run(java, ['-jar', jar, 'sign', '--out', 'x.apk']);",
        ),
        isFalse,
      );
      expect(
        startetReleaseApkBau(
          "final lauf = await Process.run(dart, "
          "['tool/verify_apk.dart', apk.path]);",
        ),
        isFalse,
      );
      expect(
        startetReleaseApkBau(
          "final bytes = File('beispiel.apk').readAsBytesSync();",
        ),
        isFalse,
        reason: 'Ohne Prozess-Aufruf gibt es keinen Bau.',
      );
    });
  });

  group('AP10-24: Eindeutige Goldens je Screen und Text-Prüfungs-Whitelist', () {
    test('jeder Screen hat über ganz test/ höchstens eine Golden-Testdatei und '
        'keine verwaisten Golden-PNGs', () {
      final screenZuDateien = <String, Set<String>>{};
      final referenzierteMuster = <RegExp>[];

      final goldenAufruf = RegExp(
        r'''matchesGoldenFile\(\s*['"](goldens/[^'"]+)['"]\s*\)''',
      );

      for (final datei in _dartDateienUnter('test', ohneAbnahme: false)) {
        final pfad = _norm(datei.path);
        if (pfad == 'test/testsuite_wachtest_test.dart') continue;
        final code = _ohneKommentare(datei.readAsStringSync());
        final basisOrdner = pfad.substring(0, pfad.lastIndexOf('/'));

        for (final treffer in goldenAufruf.allMatches(code)) {
          final ziel = treffer.group(1)!; // z. B. goldens/ap1_home_$name.png
          final dateiName = ziel.substring('goldens/'.length);
          final screen = _screenFuerGolden(dateiName);
          expect(
            screen,
            isNotNull,
            reason:
                'Unbekanntes Golden-Muster „$ziel“ in $pfad – bitte in '
                '_screenFuerGolden eindeutig einem Screen zuordnen.',
          );
          screenZuDateien.putIfAbsent(screen!, () => <String>{}).add(pfad);

          // RegExp aus dem Ziel-Muster bauen (`$name` / `${...}` → `[^/]+`)
          final vollPfad = '$basisOrdner/$ziel';
          final regexText = vollPfad
              .replaceAll(RegExp(r'\$\{[^}]+\}|\$[A-Za-z_]\w*'), '__VAR__')
              .split('__VAR__')
              .map(RegExp.escape)
              .join('[^/]+');
          referenzierteMuster.add(RegExp('^$regexText\$'));
        }
      }

      // Kein Screen darf von mehr als einer Testdatei per Golden geprüft werden.
      final doppelte = <String, List<String>>{};
      for (final eintrag in screenZuDateien.entries) {
        if (eintrag.value.length > 1) {
          doppelte[eintrag.key] = eintrag.value.toList()..sort();
        }
      }
      expect(
        doppelte,
        isEmpty,
        reason:
            'Doppelte Golden-Prüfungen desselben Screens gefunden '
            '(AP10, Kriterium 24): $doppelte',
      );

      // Jede vorhandene Golden-PNG unter test/golden/goldens/ muss auch
      // referenziert sein (keine Rest-Dateien außerhalb test/abnahme/;
      // verwaiste Abnahme-Goldens unter test/abnahme/goldens/ prüft die Rolle
      // Test in ap37_ap10_testsuite_abnahme_test.dart, damit vorübergehend
      // über `abnahme_veraltet` ausgeklammerte Abnahmetests diesen Wachtest
      // nicht blockieren).
      final verwaist = <String>[];
      final ordner = Directory('test/golden/goldens');
      if (ordner.existsSync()) {
        for (final datei
            in ordner.listSync(recursive: true).whereType<File>()) {
          final pfad = _norm(datei.path);
          if (!pfad.endsWith('.png')) continue;
          final benutzt = referenzierteMuster.any((r) => r.hasMatch(pfad));
          if (!benutzt) {
            verwaist.add(pfad);
          }
        }
      }
      expect(
        verwaist,
        isEmpty,
        reason:
            'Verwaiste Golden-PNGs ohne zugehörigen Test gefunden: $verwaist',
      );
    });

    test('Textprüfungen von README.md, pubspec.yaml und build.gradle(.kts) '
        'außerhalb test/abnahme/ stehen nur auf der Whitelist', () {
      const readmeWhitelist = <String>{
        'test/fehlerberichte/datenschutz_wachtest_test.dart',
      };
      // Wachtest selbst muss weiter existieren (AP6, Kriterium 17).
      for (final pflicht in readmeWhitelist) {
        expect(
          File(pflicht).existsSync(),
          isTrue,
          reason: 'Whitelist-Wachtest $pflicht darf nicht fehlen.',
        );
      }

      final verboten = <String>[];
      final liestReadme = RegExp(r'''File\(\s*['"]README\.md['"]\s*\)''');
      final liestPubspec = RegExp(r'''File\(\s*['"]pubspec\.yaml['"]\s*\)''');
      final liestGradle = RegExp(
        r'''File\(\s*['"][^'"]*build\.gradle(?:\.kts)?['"]\s*\)''',
      );

      for (final datei in _dartDateienUnter('test', ohneAbnahme: true)) {
        final pfad = _norm(datei.path);
        if (pfad == 'test/testsuite_wachtest_test.dart') continue;
        final code = _ohneKommentare(datei.readAsStringSync());

        if (liestReadme.hasMatch(code) && !readmeWhitelist.contains(pfad)) {
          verboten.add('$pfad: liest README.md außerhalb der Whitelist');
        }
        if (liestPubspec.hasMatch(code)) {
          verboten.add('$pfad: liest pubspec.yaml als Text');
        }
        if (liestGradle.hasMatch(code)) {
          verboten.add('$pfad: liest build.gradle(.kts) als Text');
        }
      }

      expect(
        verboten,
        isEmpty,
        reason:
            'Unnötige Textprüfungen von README.md, pubspec.yaml oder '
            'build.gradle(.kts) außerhalb der Whitelist (AP10, Kriterium 24): '
            '$verboten',
      );
    });
  });
}

/// Ordnet eine Golden-Datei (`goldens/<name>`) eindeutig ihrem Screen/Zustand
/// zu, damit doppelte Goldens desselben Screens (z. B. `home_bilderbuch` vs.
/// `ap1_home`, `ligen_bilderbuch` vs. `ap8_ligen`) zuverlässig auffallen.
String? _screenFuerGolden(String dateiName) {
  final klein = dateiName.toLowerCase();
  if (klein.contains('duell_rundenverlust')) return 'duell_rundenverlust';
  if (klein.contains('rundenende')) return 'rundenende';
  if (klein.contains('puzzle_geschafft')) return 'puzzle_geschafft';
  if (klein.contains('prinzessin') &&
      (klein.contains('buch_voll') || klein.contains('feier'))) {
    return 'buch_voll_prinzessinnen';
  }
  if (klein.contains('fahrzeug') &&
      (klein.contains('buch_voll') || klein.contains('feier'))) {
    return 'buch_voll_fahrzeuge';
  }
  if (klein.contains('buch_voll')) return 'buch_voll';
  if (klein.contains('weltwahl')) return 'weltwahl';
  if (klein.contains('sticker_welt')) return 'sticker_welten';
  if (klein.contains('prinzessin') &&
      (klein.contains('stickerbuch') || klein.contains('buch'))) {
    return 'stickerbuch_prinzessinnen';
  }
  if (klein.contains('fahrzeug') &&
      (klein.contains('stickerbuch') || klein.contains('buch'))) {
    return 'stickerbuch_fahrzeuge';
  }
  if (klein.contains('stickerbuch') || klein.startsWith('book_')) {
    return 'stickerbuch';
  }
  if (klein.contains('home')) return 'home';
  if (klein.contains('puzzle')) return 'puzzle';
  if (klein.contains('schatzsuche')) return 'schatzsuche';
  if (klein.contains('markt')) return 'markt';
  if (klein.contains('duell')) return 'duell';
  if (klein.contains('ligen')) return 'ligen';
  if (klein.contains('eltern')) return 'eltern';
  return null;
}

Iterable<File> _dartDateienUnter(
  String wurzel, {
  required bool ohneAbnahme,
}) sync* {
  final ordner = Directory(wurzel);
  if (!ordner.existsSync()) return;
  for (final datei in ordner.listSync(recursive: true).whereType<File>()) {
    final pfad = _norm(datei.path);
    if (!pfad.endsWith('.dart')) continue;
    if (ohneAbnahme && pfad.startsWith('test/abnahme/')) continue;
    yield datei;
  }
}

/// Erkennt im Testcode (ohne Kommentare) den Start eines Release-APK-Baus:
/// `flutter build apk` als Text, ein Prozess mit den Literalen `flutter`,
/// `build` und `apk` (Argumentliste) oder ein Prozess mit `gradlew` bzw.
/// `assembleRelease` – dieselbe Erkennung wie im Abnahme-Wachtest
/// `ap37_ap10_testsuite_abnahme_test.dart` (AP10-23a), der ganz `test/`
/// einschließlich `test/abnahme/` prüft. apksigner, keytool oder
/// `dart tool/verify_apk.dart` auf einer synthetischen APK bauen nichts.
bool startetReleaseApkBau(String code) {
  if (RegExp(r'flutter\s+build\s+apk', caseSensitive: false).hasMatch(code)) {
    return true;
  }
  if (!RegExp(r'Process\.(run|runSync|start)\s*\(').hasMatch(code)) {
    return false;
  }
  final flutterBuildApk =
      RegExp(r'''['"]flutter['"]''').hasMatch(code) &&
      RegExp(r'''['"]build['"]''').hasMatch(code) &&
      RegExp(r'''['"]apk['"]''').hasMatch(code);
  return flutterBuildApk || RegExp(r'gradlew|assembleRelease').hasMatch(code);
}

String _norm(String pfad) => pfad.replaceAll('\\', '/');

/// Entfernt `//`-Zeilenkommentare und `/* ... */`-Blockkommentare, damit
/// erklärende Kommentare keinen falschen Treffer im Wachtest auslösen.
String _ohneKommentare(String quelle) {
  final ohneBlock = quelle.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
  final zeilen = <String>[];
  for (final zeile in ohneBlock.split('\n')) {
    final pos = zeile.indexOf('//');
    zeilen.add(pos == -1 ? zeile : zeile.substring(0, pos));
  }
  return zeilen.join('\n');
}
