import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/duell/liga_screen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/duel/liga_keys.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';

import '../../tool/apk_zip.dart';
import '../golden/golden_helfer.dart';

/// Abnahme AP10 (Issue 37 – „Testsuite beschleunigen“, PR #63).
///
/// Geprüfte Akzeptanzkriterien der Spezifikation:
/// 23. „Keine Testdatei baut mehr das Release-APK; die Testsuite läuft ohne
///     `concurrency: 1` parallel und grün durch.“ (`[schritt:flutter test]`;
///     dieser Wachtest ergänzt die Prüfung über das gesamte `test/`-Verzeichnis
///     einschließlich `test/abnahme/`.)
/// 24. „Doppelte Golden-Prüfungen desselben Screens sind zusammengelegt;
///     Text-Prüfungen von README, pubspec.yaml und build.gradle bleiben nur
///     mit echtem Nutzen.“ (`[test]`)
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(ladeBilderbuchSchriften);

  Future<void> ladeBilder(WidgetTester tester) async {
    await tester.pump();
    for (final element in find.byType(Image).evaluate().toList()) {
      final provider = (element.widget as Image).image;
      await tester.runAsync(
        () => precacheImage(provider, element, onError: (_, _) {}),
      );
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> bildschirmfoto(
    WidgetTester tester,
    Finder wurzel,
    String name,
  ) async {
    Directory('build/abnahme-bilder').createSync(recursive: true);
    final vorher = autoUpdateGoldenFiles;
    autoUpdateGoldenFiles = true;
    try {
      await expectLater(
        wurzel,
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } finally {
      autoUpdateGoldenFiles = vorher;
    }
  }

  // ---- Kriterium 23: Kein In-Test-APK-Bau, parallele Testsuite ------------

  group('AP10-23 (Issue 37) Keine Testdatei baut mehr das Release-APK; '
      'parallele Testsuite ohne concurrency: 1', () {
    test('AP10-23a: Keine Testdatei im gesamten test/-Verzeichnis (inkl. '
        'test/abnahme/) startet einen Release-APK-Bau und dart_test.yaml '
        'setzt kein concurrency: 1 mehr', () {
      // 1) Keine concurrency: 1-Drossel in dart_test.yaml.
      final config = File('dart_test.yaml');
      if (config.existsSync()) {
        final aktiveZeilen = config
            .readAsLinesSync()
            .map((z) {
              final kommentar = z.indexOf('#');
              return (kommentar == -1 ? z : z.substring(0, kommentar)).trim();
            })
            .where((z) => z.isNotEmpty)
            .join('\n');
        expect(
          RegExp(r'^concurrency\s*:', multiLine: true).hasMatch(aktiveZeilen),
          isFalse,
          reason:
              'dart_test.yaml darf keine concurrency-Drossel (insb. '
              'concurrency: 1) mehr setzen – die Testsuite muss parallel '
              'laufen (AP10, Kriterium 23).',
        );
      }

      // 2) Keine einzige Dart-Datei unter test/ (auch nicht in
      //    test/abnahme/) startet `flutter build apk` oder einen
      //    APK-Bau-Subprozess. Ein Gradle-Bau ist ein Prozess, dem
      //    `gradlew` oder die Aufgabe `assembleRelease` als Argument
      //    mitgegeben wird – nicht ein Prozess (apksigner, keytool) in
      //    einer Datei, die das Wort nur in Testnamen, Meldungen oder
      //    Regeldrucken führt (Wachtest auf den Bau-Haken, PR #73; die
      //    Erkennung prüft der eigene Test „AP10-23a (Erkennung)“).
      final bautApkVerstoesse = <String>[];
      final selbst = <String>{
        'test/testsuite_wachtest_test.dart',
        'test/abnahme/ap37_ap10_testsuite_abnahme_test.dart',
      };
      for (final datei in _alleDartDateienUnter('test')) {
        final pfad = _norm(datei.path);
        if (selbst.contains(pfad)) continue;
        final code = _ohneKommentare(datei.readAsStringSync());

        if (_startetReleaseApkBau(code)) {
          bautApkVerstoesse.add(pfad);
        }
      }
      expect(
        bautApkVerstoesse,
        isEmpty,
        reason:
            'Keine Testdatei darf das Release-APK innerhalb von '
            '`flutter test` bauen – APK-Prüfungen gehören in den '
            'Bau-Schritt: $bautApkVerstoesse',
      );

      // 3) Die früheren APK-bauenden Abnahmen (release_apk, rename, sound)
      //    sind bereinigt: release_apk ist entfernt, rename und sound
      //    enthalten keinen APK-Bau mehr.
      expect(
        File('test/abnahme/release_apk_abnahme_test.dart').existsSync(),
        isFalse,
        reason:
            'release_apk_abnahme_test.dart (In-Test-APK-Bau) ist durch '
            'die Bau-Schritt-Prüfung ersetzt.',
      );
      for (final pfad in const [
        'test/abnahme/rename_abnahme_test.dart',
        'test/abnahme/sound_abnahme_test.dart',
      ]) {
        expect(File(pfad).existsSync(), isTrue, reason: pfad);
        final code = _ohneKommentare(File(pfad).readAsStringSync());
        expect(
          code,
          isNot(contains('Process.run')),
          reason: '$pfad darf keinen APK-Bau mehr ausführen.',
        );
      }
    });

    test('AP10-23a (Erkennung): „startet APK-Bau“ erkennt flutter build apk '
        'und gradlew/assembleRelease als Prozessargument; apksigner, keytool '
        'oder verify_apk auf einer synthetischen APK und ein Prozess in einer '
        'Datei, die assembleRelease nur in Testnamen oder Regeldrucken führt, '
        'sind kein Bau', () {
      // Bau – muss auffallen.
      expect(
        _startetReleaseApkBau("const text = 'flutter build apk';"),
        isTrue,
      );
      expect(
        _startetReleaseApkBau("const text = 'Flutter BUILD APK';"),
        isTrue,
      );
      expect(
        _startetReleaseApkBau(
          "await Process.run('flutter', ['build', 'apk', '--release']);",
        ),
        isTrue,
      );
      expect(
        _startetReleaseApkBau(
          "await Process.runSync('bash', "
          "['-c', 'cd android && ./gradlew assembleRelease']);",
        ),
        isTrue,
      );
      expect(
        _startetReleaseApkBau(
          "await Process.start('./gradlew', ['assembleRelease']);",
        ),
        isTrue,
      );
      expect(
        _startetReleaseApkBau(
          "await Process.run('gradlew.bat', ['assembleRelease']);",
        ),
        isTrue,
      );
      expect(
        _startetReleaseApkBau(
          "await Process.runSync('sh', "
          "['-c', 'cd android && gradle assembleRelease']);",
        ),
        isTrue,
      );
      expect(
        _startetReleaseApkBau(
          "const script = '''\ncd android\n./gradlew assembleRelease\n''';\n"
          "await Process.run('bash', [script]);",
        ),
        isTrue,
        reason: 'gradlew in einem mehrzeiligen Shell-Skript ist ein Bau.',
      );

      // Kein Bau: Signieren bzw. Prüfen einer synthetischen APK – so wie
      // die Unit-Tests des Bau-Werkzeugs (test/apk_icon_zuerst_test.dart)
      // und die Abnahme der Build-Reparatur (PR #73) es tun.
      expect(
        _startetReleaseApkBau(
          "await Process.run(apksigner.path, "
          "['verify', '--verbose', apk.path]);",
        ),
        isFalse,
      );
      expect(
        _startetReleaseApkBau(
          "Process.runSync('keytool', "
          "['-genkeypair', '-keystore', ks.path]);",
        ),
        isFalse,
      );
      expect(
        _startetReleaseApkBau(
          "await Process.run(java, ['-jar', jar, 'sign', '--out', 'x.apk']);",
        ),
        isFalse,
      );
      expect(
        _startetReleaseApkBau(
          "final lauf = await Process.run(dart, "
          "['tool/verify_apk.dart', apk.path]);",
        ),
        isFalse,
      );
      expect(
        _startetReleaseApkBau(
          "final bytes = File('beispiel.apk').readAsBytesSync();",
        ),
        isFalse,
        reason: 'Ohne Prozess-Aufruf gibt es keinen Bau.',
      );
      // Der Wachtest auf den Bau-Haken (PR #73, BR-5a in
      // ap38_build_reparatur_apk_icon_abnahme_test.dart): Der Prozess ist
      // apksigner, `assembleRelease` steht nur in Testnamen, Meldungen
      // und Regeldrucken – die Datei baut nicht.
      expect(
        _startetReleaseApkBau(
          "final signatur = await Process.run(apksigner.path, "
          "['verify', '--verbose', apk.path]);\n"
          "final gradle = File('android/app/build.gradle.kts')"
          ".readAsStringSync();\n"
          "RegExp(r'name\\s*==\\s*\"assembleRelease\"').hasMatch(haken);\n"
          "test('BR-5a: Der Haken in android/app/build.gradle.kts hängt am "
          "Ende von assembleRelease', () {});\n"
          "reason: 'Der Haken hängt nicht an assembleRelease.',",
        ),
        isFalse,
        reason:
            'Ein Prozess neben dem Wort assembleRelease in Testnamen '
            'oder Regeldrucken ist kein Gradle-Bau.',
      );
    });

    test('AP10-23b: Die ausgelagerte Bau-Schritt-Prüfung (tool/verify_apk.dart '
        'und tool/apk_zip.dart) prüft minSdk, Icon, Rename und Sound-Dateien '
        'ohne Abhängigkeit auf test/abnahme/ und besteht am vorab gebauten '
        'Release-APK', () {
      final cli = File('tool/verify_apk.dart');
      expect(cli.existsSync(), isTrue, reason: 'tool/verify_apk.dart fehlt');
      final cliCode = _ohneKommentare(cli.readAsStringSync());
      expect(cliCode, contains('pruefeApkArtefakt'));
      expect(cliCode, isNot(contains('test/abnahme')));
      expect(
        RegExp(r'''Process\.(run|runSync|start)\s*\(\s*['"]flutter['"]''')
            .hasMatch(cliCode),
        isFalse,
        reason: 'tool/verify_apk.dart prüft nur, baut das APK nicht selbst.',
      );

      // Am vorab gebauten Release-APK prüfen – nie selbst bauen.
      final apkDatei = File(apkStandardPfad);
      if (!apkDatei.existsSync()) {
        markTestSkipped(
          'Kein vorab gebautes Release-APK unter $apkStandardPfad – '
          'dieser Test baut nicht selbst.',
        );
        return;
      }

      final apkBytes = apkDatei.readAsBytesSync();
      final zip = ApkZip.von(apkBytes);
      final manifest = zip.inhalt('AndroidManifest.xml');
      expect(manifest, isNotNull, reason: 'AndroidManifest.xml fehlt');
      final versionName = AxmlLeser.stringAttribut(
        manifest!,
        'manifest',
        'versionName',
      );
      expect(
        versionName,
        isNotNull,
        reason: 'versionName muss im binären Manifest stehen.',
      );

      final ergebnis = pruefeApkArtefakt(
        apkBytes,
        erwarteteVersion: versionName!,
      );
      expect(
        ergebnis.ok,
        isTrue,
        reason:
            'Bau-Schritt-Prüfung pruefeApkArtefakt am Release-APK '
            'fehlgeschlagen: ${ergebnis.fehler}',
      );
      expect(
        ergebnis.meldungen.any((m) => m.contains('minSdk (Manifest): 28')),
        isTrue,
      );
      expect(
        ergebnis.meldungen.any((m) => m.contains('Rename Label: Wizzydo')),
        isTrue,
      );
      expect(
        ergebnis.meldungen.any(
          (m) => m.contains('Rename Paket: de.wizzydo.prototype'),
        ),
        isTrue,
      );
      expect(
        ergebnis.meldungen.any((m) => m.contains('Sound-Assets: 4/4')),
        isTrue,
      );
    });
  });

  // ---- Kriterium 24: Zusammengelegte Goldens & Text-Prüfungen mit Nutzen --

  group('AP10-24 (Issue 37) Doppelte Golden-Prüfungen desselben Screens sind '
      'zusammengelegt; Text-Prüfungen von README, pubspec.yaml und build.gradle '
      'bleiben nur mit echtem Nutzen', () {
    test('AP10-24a: Jeder Screen hat über ganz test/ höchstens eine '
        'Golden-Testdatei, alle zusammengelegten Doppel-Suites unter '
        'test/golden/ sind entfernt, alle kanonischen Screens bleiben '
        'abgedeckt und keine Golden-PNG ist verwaist', () {
      // Die ehemals doppelten Golden-Dateien (u. a. home_bilderbuch vs.
      // ap1_home und ligen_bilderbuch vs. ap8_ligen) dürfen nicht mehr
      // existieren.
      const entfernteDuplikate = <String>[
        'test/golden/home_golden_test.dart',
        'test/golden/home_bilderbuch_golden_test.dart',
        'test/golden/ligen_golden_test.dart',
        'test/golden/markt_golden_test.dart',
        'test/golden/schatzsuche_golden_test.dart',
        'test/golden/stickerbuch_bilderbuch_golden_test.dart',
        'test/golden/buch_voll_feier_golden_test.dart',
        'test/golden/eltern_bereich_golden_test.dart',
        'test/golden/sticker_welten_golden_test.dart',
        'test/golden/book_screen_golden_test.dart',
      ];
      for (final pfad in entfernteDuplikate) {
        expect(
          File(pfad).existsSync(),
          isFalse,
          reason:
              'Doppelte Golden-Suite $pfad muss zusammengelegt/entfernt '
              'sein (AP10, Kriterium 24).',
        );
      }

      final screenZuDateien = <String, Set<String>>{};
      final referenzierteMuster = <RegExp>[];
      final goldenAufruf = RegExp(
        r'''matchesGoldenFile\(\s*['"](goldens/[^'"]+)['"]\s*\)''',
      );
      final selbst = <String>{
        'test/testsuite_wachtest_test.dart',
        'test/abnahme/ap37_ap10_testsuite_abnahme_test.dart',
      };

      for (final datei in _alleDartDateienUnter('test')) {
        final pfad = _norm(datei.path);
        if (selbst.contains(pfad)) continue;
        final code = _ohneKommentare(datei.readAsStringSync());
        final basisOrdner = pfad.substring(0, pfad.lastIndexOf('/'));

        for (final treffer in goldenAufruf.allMatches(code)) {
          final ziel = treffer.group(1)!;
          final dateiName = ziel.substring('goldens/'.length);
          final screen = _screenFuerGolden(dateiName);
          expect(
            screen,
            isNotNull,
            reason: 'Unbekanntes Golden „$ziel“ in $pfad.',
          );
          screenZuDateien.putIfAbsent(screen!, () => <String>{}).add(pfad);

          final vollPfad = '$basisOrdner/$ziel';
          final regexText = vollPfad
              .replaceAll(RegExp(r'\$\{[^}]+\}|\$[A-Za-z_]\w*'), '__VAR__')
              .split('__VAR__')
              .map(RegExp.escape)
              .join('[^/]+');
          referenzierteMuster.add(RegExp('^$regexText\$'));
        }
      }

      // Kein Screen in mehr als einer Golden-Testdatei.
      final doppelte = <String, List<String>>{
        for (final e in screenZuDateien.entries)
          if (e.value.length > 1) e.key: (e.value.toList()..sort()),
      };
      expect(
        doppelte,
        isEmpty,
        reason:
            'Doppelte Golden-Prüfungen desselben Screens gefunden: '
            '$doppelte',
      );

      // Alle kanonischen Screens behalten genau eine Golden-Suite (kein
      // versehentlicher Verlust bei der Zusammenlegung).
      const kanonischeScreens = <String>{
        'home',
        'puzzle',
        'puzzle_geschafft',
        'stickerbuch_prinzessinnen',
        'stickerbuch_fahrzeuge',
        'buch_voll_prinzessinnen',
        'buch_voll_fahrzeuge',
        'schatzsuche',
        'markt',
        'duell',
        'duell_rundenverlust',
        'ligen',
        'rundenende',
        'eltern',
        'weltwahl',
      };
      expect(
        screenZuDateien.keys.toSet(),
        containsAll(kanonischeScreens),
        reason:
            'Kanonische Golden-Abdeckung unvollständig: gefunden '
            '${screenZuDateien.keys.toList()..sort()}',
      );

      // Keine verwaisten Golden-PNGs irgendwo unter test/**/goldens/.
      final verwaist = <String>[];
      for (final datei in Directory(
        'test',
      ).listSync(recursive: true).whereType<File>()) {
        final pfad = _norm(datei.path);
        if (!pfad.endsWith('.png') || !pfad.contains('/goldens/')) continue;
        if (!referenzierteMuster.any((r) => r.hasMatch(pfad))) {
          verwaist.add(pfad);
        }
      }
      expect(
        verwaist,
        isEmpty,
        reason: 'Verwaiste Golden-PNGs ohne Test: $verwaist',
      );
    });

    test('AP10-24b: Text-Prüfungen von README.md, pubspec.yaml und '
        'build.gradle(.kts) stehen über das gesamte test/-Verzeichnis (inkl. '
        'test/abnahme/) ausschließlich auf der Nutzwert-Whitelist', () {
      // Erlaubte README-Textprüfungen – nur mit echtem Nutzen:
      // - Datenschutz-Wachtest und Datenschutz-Abnahme (AP6, Kriterium 17).
      // - Bedenkzeit-Abnahme (Issue #9 AP1, Kriterium 3): Die README muss die
      //   neue Drachen-Formel beschreiben, die alte Formel darf in keiner
      //   Schreibweise mehr vorkommen – genau das liest dieser Test am Text.
      // - Übergabeprüfung-Abnahme (Issue „Prüfung ergänzen: bestehende-tests-
      //   nach-verhaltensaenderung-nicht-angepasst“, AP2, Kriterium 5): Die
      //   README muss im Abschnitt „Übergabeprüfung“ den exakten Aufruf, die
      //   Regel für beide Übergabepunkte (Entwicklung → Test, Test → Review),
      //   die Sperrregel bei roter Suite und den Sperr-Meldetext dokumentieren
      //   – genau das liest dieser Test am Text.
      const readmeWhitelist = <String>{
        'test/fehlerberichte/datenschutz_wachtest_test.dart',
        'test/abnahme/ap37_ap6_sentry_datenschutz_abnahme_test.dart',
        'test/abnahme/rechen_duell_bedenkzeit_test.dart',
        'test/abnahme/uebergabepruefung_readme_test.dart',
      };
      for (final pflicht in readmeWhitelist) {
        expect(
          File(pflicht).existsSync(),
          isTrue,
          reason:
              'Whitelist-Test mit echtem Nutzen darf nicht fehlen: $pflicht',
        );
      }

      // Entfernte reine Text-Vertragstests ohne Mehrwert.
      for (final entfernt in const [
        'test/version_contract_test.dart',
        'test/rename_contract_test.dart',
        'test/build_robustheit_test.dart',
        'test/abnahme/release_build_abnahme_test.dart',
      ]) {
        expect(
          File(entfernt).existsSync(),
          isFalse,
          reason: 'Unnötiger Text-Vertragstest $entfernt gehört entfernt.',
        );
      }

      // Erlaubte build.gradle(.kts)-Textprüfungen – nur mit echtem Nutzen:
      // - der Wachtest auf den Bau-Haken am Ende von assembleRelease (PR #73,
      //   BR-5a in test/abnahme/ap38_build_reparatur_apk_icon_abnahme_test.dart).
      //   Er hält fest, was am Artefakt allein nicht prüfbar ist: Erfolg auf
      //   quiet (einzige im Bau-Log sichtbare Stufe), jeder Fehler macht den
      //   Bau rot (GradleException mit der Ausgabe des Werkzeugs), Fallback
      //   auf AGPs eigenen Bau, Dart-Suche. Genau diese Punkte fehlten am
      //   14.12. (Bau grün, apk/icon rot, keine Ursache im Log); ein Rückbau
      //   würde wieder stumm scheitern. Der echte Bau mit dem Haken läuft
      //   nur bei der Factory.
      // - der AK1-Dateitest auf den Release-Build-Typ (Issue #84, AP1, in
      //   test/abnahme/signierung_test.dart): keine `signingConfig` im
      //   `release`-Block, keine Debug-Signatur des Runners, keine
      //   Signier-Geheimnisse in Gradle-Dateien, keine Keystore-Datei – die
      //   Signatur liegt seit Issue #84 bei der Auslieferung (Factory); am
      //   gebauten Artefakt wäre eine Rückkehr zum Debug-Schlüssel nur unter
      //   dem Runner erkennbar, der gerade baut.
      const gradleWhitelist = <String>{
        'test/abnahme/ap38_build_reparatur_apk_icon_abnahme_test.dart',
        'test/abnahme/signierung_test.dart',
      };
      for (final pflicht in gradleWhitelist) {
        expect(
          File(pflicht).existsSync(),
          isTrue,
          reason:
              'Whitelist-Test mit echtem Nutzen darf nicht fehlen: '
              '$pflicht',
        );
      }

      final selbst = <String>{
        'test/testsuite_wachtest_test.dart',
        'test/abnahme/ap37_ap10_testsuite_abnahme_test.dart',
      };
      final liestReadme = RegExp(r'''File\(\s*['"]README\.md['"]\s*\)''');
      final liestPubspec = RegExp(r'''File\(\s*['"]pubspec\.yaml['"]\s*\)''');
      final liestGradle = RegExp(
        r'''File\(\s*['"][^'"]*build\.gradle(?:\.kts)?['"]\s*\)''',
      );

      final verstoesse = <String>[];
      for (final datei in _alleDartDateienUnter('test')) {
        final pfad = _norm(datei.path);
        if (selbst.contains(pfad)) continue;
        final code = _ohneKommentare(datei.readAsStringSync());

        if (liestReadme.hasMatch(code) && !readmeWhitelist.contains(pfad)) {
          verstoesse.add('$pfad: liest README.md außerhalb der Whitelist');
        }
        if (liestPubspec.hasMatch(code)) {
          verstoesse.add('$pfad: liest pubspec.yaml als Text');
        }
        if (liestGradle.hasMatch(code) && !gradleWhitelist.contains(pfad)) {
          verstoesse.add('$pfad: liest build.gradle(.kts) als Text');
        }
      }

      expect(
        verstoesse,
        isEmpty,
        reason:
            'Unnötige Text-Prüfungen von README.md, pubspec.yaml oder '
            'build.gradle(.kts) über ganz test/ gefunden (AP10, '
            'Kriterium 24): $verstoesse',
      );
    });

    for (final (name, groesse) in const <(String, Size)>[
      ('600x960', Size(600, 960)),
      ('800x1280', Size(800, 1280)),
    ]) {
      testWidgets(
        'AP10-24c ($name dp): Echter Ablauf über die zusammengelegten '
        'kanonischen Screens (Home → Rechen-Duell → Ligen → zurück zu Home) '
        'läuft fehlerfrei und ohne Überlauf',
        (tester) async {
          tester.view.physicalSize = groesse * 2;
          tester.view.devicePixelRatio = 2.0;
          addTearDown(tester.view.reset);
          tester.platformDispatcher.textScaleFactorTestValue = 1.0;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          await tester.pumpWidget(const LernolinoApp());
          await ladeBilder(tester);
          await tester.pump(const Duration(milliseconds: 300));

          expect(find.byType(HomeScreen), findsOneWidget);
          expect(find.text('Was spielen wir heute?'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await bildschirmfoto(
            tester,
            find.byType(LernolinoApp),
            'ap10-testsuite-home-$name',
          );

          // Rechen-Duell → Liga-Badge → kanonischer Ligen-Screen.
          await tester.tap(find.byKey(const ValueKey<String>('home-duell')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await ladeBilder(tester);
          expect(find.byKey(DuellKeys.drache), findsOneWidget);

          await tester.tap(
            find.byKey(const ValueKey<String>('touch-liga-info')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await ladeBilder(tester);
          expect(find.byType(LigaScreen), findsOneWidget);
          expect(find.text(LigaTexte.titel), findsOneWidget);
          expect(tester.takeException(), isNull);
          await bildschirmfoto(
            tester,
            find.byType(LernolinoApp),
            'ap10-testsuite-ligen-$name',
          );

          // Zurück ins Duell und zurück auf den Home-Screen.
          await tester.tap(
            find.descendant(
              of: find.byType(LigaScreen),
              matching: find.byKey(const ValueKey<String>('touch-zurueck')),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byType(LigaScreen), findsNothing);

          await tester.tap(find.byKey(const ValueKey<String>('touch-zurueck')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byType(HomeScreen), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}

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

Iterable<File> _alleDartDateienUnter(String wurzel) sync* {
  final ordner = Directory(wurzel);
  if (!ordner.existsSync()) return;
  for (final datei in ordner.listSync(recursive: true).whereType<File>()) {
    final pfad = _norm(datei.path);
    if (pfad.endsWith('.dart')) yield datei;
  }
}

String _norm(String pfad) => pfad.replaceAll('\\', '/');

String _ohneKommentare(String quelle) {
  final ohneBlock = quelle.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
  final zeilen = <String>[];
  for (final zeile in ohneBlock.split('\n')) {
    final pos = zeile.indexOf('//');
    zeilen.add(pos == -1 ? zeile : zeile.substring(0, pos));
  }
  return zeilen.join('\n');
}

/// Erkennt im Testcode (ohne Kommentare) den Start eines Release-APK-Baus –
/// in den ersten beiden Punkten dieselbe Erkennung wie im Testsuite-Wachtest
/// `test/testsuite_wachtest_test.dart` (AP10-23), hier für ganz `test/`
/// einschließlich `test/abnahme/`:
/// - `flutter build apk` als Text,
/// - ein Prozess in einer Datei mit den Literalen `flutter`, `build`, `apk`,
/// - ein Prozess, dem `gradlew` oder die Aufgabe `assembleRelease` als
///   Argument mitgegeben wird: `gradlew` irgendwo im Code (auch im Pfad oder
///   in einem mehrzeiligen Shell-Skript), `assembleRelease` als
///   eigenständiges String-Literal (`['assembleRelease']`) oder als Aufgabe
///   hinter `gradle` in einem Shell-Befehl
///   (`'cd android && gradle assembleRelease'`).
///
/// Kein Bau: ein Prozess (apksigner, keytool, `dart tool/verify_apk.dart`) in
/// einer Datei, die `assembleRelease` nur in Testnamen, Meldungen oder
/// Regeldrucken führt – so prüft `ap38_build_reparatur_apk_icon_abnahme_test.dart`
/// (PR #73) den Bau-Haken als Quelltext und das Bau-Werkzeug als Prozess,
/// ohne zu bauen. Die Erkennung ist selbst getestet („AP10-23a (Erkennung)“).
bool _startetReleaseApkBau(String code) {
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
  if (flutterBuildApk) return true;
  if (RegExp(r'\bgradlew\b').hasMatch(code)) return true;
  return _stringLiterale(code).any(
    (inhalt) =>
        inhalt.trim() == 'assembleRelease' ||
        (RegExp(r'(?:^|[\s/&|;])gradle\b').hasMatch(inhalt) &&
            inhalt.contains('assembleRelease')),
  );
}

/// Einzeilige String-Literale einer Dart-Quelltextdatei (einfache oder
/// doppelte Anführungszeichen, auch roh `r'…'`), jeweils ohne `r` und
/// Anführungszeichen. Ein mehrzeiliges `'''…'''` zerfällt in ein leeres und
/// ein einzeiliges Literal – für die Bau-Erkennung reicht das (siehe
/// `_startetReleaseApkBau`).
Iterable<String> _stringLiterale(String code) sync* {
  final literal = RegExp(
    r'''(?:r)?'(?:\\.|[^'\\\n])*'|(?:r)?"(?:\\.|[^"\\\n])*"''',
  );
  for (final treffer in literal.allMatches(code)) {
    var text = treffer.group(0)!;
    if (text.startsWith('r')) text = text.substring(1);
    yield text.substring(1, text.length - 1);
  }
}
