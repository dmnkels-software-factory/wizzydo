import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/apk_icon_zuerst.dart'
    show iconEintraege, iconPositionen, iconsStehenNachAnker, ordneApkUm;
import '../../tool/apk_zip.dart';
import 'gradle_text.dart';

/// Abnahme – Build-Reparatur der Deploy-Prüfung `apk/icon` (PR #72 + PR #73 +
/// PR #81, Issue #38), Stand nach Issue #84 (Release ohne Signierschlüssel).
///
/// Hintergrund: Nach AP2/AP3 wuchs das Release-APK auf 158 Einträge; die
/// Werksprüfung `apk/icon` fand `res/mipmap-anydpi-v26/ic_launcher.xml` nicht
/// mehr im Paket, obwohl die Datei gepackt war (Deployment-Lauf 14.12.:
/// „Icon-Datei res/mipmap-anydpi-v26/ic_launcher.xml fehlt im Paket“). Die
/// Reparatur stellt am Ende des Release-Baus (Haken am Ende der Gradle-Aufgabe
/// `assembleRelease` in `android/app/build.gradle.kts`) über
/// `tool/apk_icon_zuerst.dart` die Icon-Einträge direkt hinter das Manifest
/// (an den Anfang von `res/`), hinter ihnen nur noch der Rest von `res/` und
/// `resources.arsc` – wie Android Gradle Plugin sie packt, nur ohne die vor
/// dem Icon einsortierten Sentry-Drawables.
///
/// Befund 17.12. (PR #81): Die Werksprüfung ist `unzip -l | grep -q` unter
/// `set -o pipefail`; `grep -q` beendet die Pipe nach dem Treffer, schreibt
/// `unzip` danach noch weitere Blöcke der Liste, stirbt es an SIGPIPE (Exit
/// 141) – unter Last zuverlässig. Besteht hat bislang nur ein Bau mit dem Icon
/// im letzten 4-KB-Block der Liste.
///
/// Seit Issue #84 (18.12.) baut der Release-Typ ohne `signingConfig`: Das
/// Bau-Artefakt kommt unsigniert aus Android Gradle Plugin
/// (`app-release-unsigned.apk`, von Flutter als `app-release.apk` nach
/// `outputs/flutter-apk/` kopiert) und bleibt nach dem Umsortieren unsigniert;
/// die Factory signiert es bei der Auslieferung mit dem Schlüssel aus dem
/// Environment `wizzydo`. Die Signier-Tests dieser Datei (BR-1b/1c, BR-2a–c,
/// BR-3a, BR-4a–d, BR-6a–e: Neu-Signieren mit dem Debug-Schlüssel des
/// Runners, Optionen `--keystore`/`--sdk`/`--java-home`/`--user-home`) prüften
/// einen Weg, der mit Issue #84 entfallen ist, und sind entfernt.
///
/// Nutzer-Ablauf: Die Factory baut das Release-APK → der Haken stellt um →
/// die Werksprüfung findet das Icon → die Factory signiert das Artefakt → der
/// Owner lädt das APK aus dem GitHub-Release und sideloadet es auf Fire HD 10
/// / Lenovo M10 Plus → Android installiert es (gültige Signatur der
/// Auslieferung, intakte ZIP-Struktur) und der Launcher zeigt das
/// Wizzydo-Icon.
///
/// In der Testumgebung „keine“ gibt es kein Gerät und keinen Launcher; der Weg
/// wird auf der Ebene nachgebildet, die Installation und Launcher speist:
/// - BR-1 am echten, vorab gebauten Release-APK (überspringt ohne APK, baut
///   nie selbst): Icon-Einträge stehen direkt hinter dem Manifest, jeder
///   Eintrag ist intakt, unkomprimierte Daten sind ausgerichtet, ausgeschlossene
///   Metadaten fehlen (BR-1a); im Ausgabeordner liegen keine Reste,
///   Standardwerkzeuge lesen das Paket fehlerfrei und die Werksprüfung apk/icon
///   besteht am ausgelieferten APK (BR-1d); `dart tool/verify_apk.dart` besteht
///   am ausgelieferten Release-APK vollständig (BR-1e).
/// - BR-4e (PR #73): `dart run tool/verify_apk.dart` besteht nur mit Icon
///   direkt hinter dem Manifest – mit Icon nicht hinter dem Manifest Exit 1 mit
///   Positions-Hinweis, nach dem Umsortieren ohne diesen Fehler.
/// - BR-5a (PR #73, „Haken scheitert laut statt stumm“): Quelltext-Vertrag des
///   Bau-Hakens – Erfolg auf quiet (einzige im Bau-Log sichtbare Stufe), jeder
///   Fehler `GradleException` mit der Ausgabe des Werkzeugs, kein stummer
///   Warnungs-Fallback, Fallback auf AGPs eigenen Bau, Dart-Suche; seit
///   Issue #84 nimmt der Haken auch AGPs unsignierten Bau
///   (`app-release-unsigned.apk`) und übergibt dem Werkzeug nur Dart, Skript
///   und APK – kein SDK, kein Java, kein `user.home`, kein Schlüssel. Den
///   echten Bau mit dem Haken führt nur die Factory aus (Tests bauen nie
///   selbst).
void main() {
  group(
    'Build-Reparatur apk/icon (PR #72, Issue #38) – Release-APK nach dem Bau',
    () {
      test('BR-1a: „Bau fertig“: Die Icon-Einträge stehen direkt hinter dem '
          'Manifest (an den Anfang von `res/`, dahinter nur `res/` und '
          '`resources.arsc`), jeder Eintrag ist intakt und unkomprimierte '
          'Daten sind ausgerichtet', () {
        final apk = File(apkStandardPfad);
        if (!apk.existsSync()) {
          markTestSkipped(
            'Kein vorab gebautes Release-APK unter $apkStandardPfad – dieser '
            'Test baut nicht selbst; die Factory prüft das gebaute Artefakt '
            'zusätzlich über apk/icon.',
          );
          return;
        }

        final bytes = apk.readAsBytesSync();
        final zip = ApkZip.von(bytes);
        final namen = zip.namen;

        // Die gescheiterten Läufe: 12.12./14.12. mit dem Icon mitten in der
        // Liste (Position 140 von 158 bzw. 150 von 168), 17.12. mit dem Icon
        // ganz vorn (Position 0/1, Manifest auf 2). Die Werksprüfung
        // (`unzip -l | grep -q` unter pipefail) besteht nur, wenn das Icon im
        // letzten Block der Liste liegt – deshalb direkt hinter dem Manifest,
        // am Anfang von `res/`, wie Android Gradle Plugin es packt.
        const manifestName = 'AndroidManifest.xml';
        final manifestPosition = namen.indexOf(manifestName);
        expect(
          namen.length,
          greaterThan(iconEintraege.length + 1),
          reason: 'Eintragsliste des Release-APK ist verdächtig kurz.',
        );
        expect(
          iconsStehenNachAnker(namen),
          isTrue,
          reason:
              'Die Launcher-Icon-Einträge stehen nicht direkt hinter '
              '$manifestName (Icon-Positionen: ${iconPositionen(namen)}, '
              'Manifest: $manifestPosition) – der Bau-Haken hat das APK nicht '
              'umgestellt (siehe Bau-Log: „apk/icon:“ bzw. „Release-APK bleibt '
              'unverändert“).',
        );
        // Hinter den Icon-Einträgen folgt nur der Rest von `res/` und die
        // Ressourcentabelle – das Listenende, damit die Werksprüfung das Icon
        // im letzten Block findet.
        expect(
          namen
              .skip(manifestPosition + 1 + iconEintraege.length)
              .where((n) => !n.startsWith('res/') && n != 'resources.arsc')
              .toList(),
          isEmpty,
          reason:
              'Hinter den Icon-Einträgen stehen Einträge außerhalb von res/ '
              'und resources.arsc – das Icon liegt nicht am Listenende.',
        );
        expect(namen.toSet().length, namen.length, reason: 'Doppelte Einträge');

        // Jeder Eintrag intakt: Name im Local Header, Prüfsumme der
        // entpackten Daten und Größe stimmen mit dem Zentralverzeichnis
        // überein – das Umschreiben hat nichts verändert oder verschoben.
        for (final e in zip.eintraege) {
          final lokal = e.lokalOffset;
          expect(_u32(bytes, lokal), 0x04034b50, reason: e.name);
          final nameLen = _u16(bytes, lokal + 26);
          expect(
            String.fromCharCodes(bytes, lokal + 30, lokal + 30 + nameLen),
            e.name,
            reason: 'Name im Local Header weicht ab',
          );
          final inhalt = zip.inhalt(e.name)!;
          expect(inhalt.length, e.uncompGroesse, reason: e.name);
          expect(_crc32(inhalt), e.crc32, reason: 'CRC von ${e.name}');
          expect(zip.rohInhalt(e.name)!.length, e.compGroesse, reason: e.name);
        }

        // Unkomprimierte Einträge (Manifest, XML, PNG, resources.arsc) sind
        // 4-Byte-ausgerichtet wie nach zipalign; unkomprimierte .so 16 KiB.
        for (final e in zip.eintraege) {
          if (e.methode != 0) continue;
          final ausrichtung = e.name.endsWith('.so') ? 16384 : 4;
          expect(
            e.datenAnfang(bytes) % ausrichtung,
            0,
            reason: '${e.name} ist nicht $ausrichtung-Byte-ausgerichtet',
          );
        }

        // Die ausgeschlossenen Build-/Metadaten-Dateien (PR #72 + PR #66)
        // fehlen vollständig im Paket, damit das Zentralverzeichnis kompakt
        // bleibt.
        final unerwuenschteMetadaten = namen.where((name) {
          if (name == 'DebugProbesKt.bin') return true;
          if (name == 'kotlin-tooling-metadata.json') return true;
          if (name == 'META-INF/SENTRY_THIRD_PARTY_NOTICES.md') return true;
          if (name.startsWith('META-INF/') && name.endsWith('.version')) {
            return true;
          }
          if (name.startsWith('META-INF/io/sentry/')) return true;
          if (name.startsWith('META-INF/native-image/')) return true;
          if (name.startsWith('kotlin/') && name.endsWith('.kotlin_builtins')) {
            return true;
          }
          return false;
        }).toList()..sort();
        expect(
          unerwuenschteMetadaten,
          isEmpty,
          reason:
              'Ausgeschlossene Build-/Metadaten-Dateien gehören nicht ins '
              'Release-APK: $unerwuenschteMetadaten',
        );

        // Das Icon selbst ist unkomprimiert und nicht leer.
        for (final icon in iconEintraege) {
          expect(zip.kompressionsMethode(icon), 0, reason: icon);
          expect(zip.unkomprimierteGroesse(icon), greaterThan(0), reason: icon);
          // Binäres XML: der Elementname steht im String-Pool.
          expect(
            AxmlLeser.strings(zip.inhalt(icon)!),
            contains('adaptive-icon'),
            reason: '$icon ist kein Adaptive-Icon-XML mehr',
          );
        }
      });

      test('BR-1d: „Auslieferung“: Im Ausgabeordner liegt nur das fertige APK '
          '(keine Signatur- oder Temporär-Reste), Standardwerkzeuge lesen das '
          'Paket fehlerfrei, und die Werksprüfung apk/icon besteht am '
          'ausgelieferten APK: Die Icon-Zeile liegt im letzten Block der '
          'unzip -l-Liste, `unzip -l | grep -q` unter pipefail meldet Exit 0',
          () async {
        final apk = File(apkStandardPfad);
        if (!apk.existsSync()) {
          markTestSkipped(
            'Kein vorab gebautes Release-APK unter $apkStandardPfad – dieser '
            'Test baut nicht selbst; die Factory prüft das gebaute Artefakt '
            'zusätzlich über apk/icon.',
          );
          return;
        }

        // Die Factory lädt genau diese Datei ins GitHub-Release. Reste des
        // Umsortierens oder einer Signatur (v4-Signaturdatei `*.idsig`,
        // Zwischendateien `*.tmp`) gehören nicht in den Ausgabeordner.
        final reste =
            apk.parent
                .listSync()
                .whereType<File>()
                .map((f) => f.uri.pathSegments.last)
                .where(
                  (n) =>
                      n.endsWith('.idsig') ||
                      n.endsWith('.tmp') ||
                      n.contains('.signiert') ||
                      n.contains('ohne-signatur'),
                )
                .toList()
              ..sort();
        expect(
          reste,
          isEmpty,
          reason: 'Reste des Neu-Signierens im Ausgabeordner: $reste',
        );

        // Unabhängiger Leser: unzip prüft CRC und Größe jedes Eintrags.
        if (_kommandoGeht('unzip', const <String>['-v'])) {
          final intigritaet = await Process.run('unzip', ['-tq', apk.path]);
          expect(
            intigritaet.exitCode,
            0,
            reason:
                'unzip -t meldet Fehler am Release-APK:\n'
                '${intigritaet.stdout}${intigritaet.stderr}',
          );
        }

        // Die Werksprüfung apk/icon (PR #81, Befund 17.12.): Sie ist
        // `unzip -l <apk> | grep -q <icon>` unter `set -o pipefail`. `grep -q`
        // beendet nach dem Treffer die Pipe; schreibt `unzip` danach noch
        // einen Block der Liste, stirbt es an SIGPIPE (Exit 141) – unter Last
        // zuverlässig. Das kann nur geschehen, solange hinter der Icon-Zeile
        // noch ein weiterer Block der Ausgabe folgt. `unzip` schreibt auf
        // eine Pipe in 4-KiB-Blöcken (stdio-Puffer), deshalb muss die
        // Icon-Zeile im letzten Block liegen – messbar, unabhängig von der
        // Last zur Laufzeit: „Nichts hinter dem Icon als der Rest von `res/`
        // und `resources.arsc`“ (BR-1a) reicht nur, so lange dieser Rest in
        // einen Block passt.
        if (_kommandoGeht('unzip', const <String>['-v'])) {
          final liste = await Process.run('unzip', ['-l', apk.path]);
          expect(
            liste.exitCode,
            0,
            reason:
                'unzip -l meldet Fehler am Release-APK:\n'
                '${liste.stdout}${liste.stderr}',
          );
          final ausgabe = liste.stdout as String;
          for (final icon in iconEintraege) {
            final zeile = ausgabe.indexOf('$icon\n');
            expect(
              zeile,
              greaterThanOrEqualTo(0),
              reason: '$icon steht nicht in der unzip -l-Liste:\n$ausgabe',
            );
            final rest = ausgabe.length - zeile;
            expect(
              rest,
              lessThanOrEqualTo(4096),
              reason:
                  'Die Zeile von $icon liegt $rest Bytes vor dem Ende der '
                  'unzip -l-Liste – außerhalb des letzten 4-KiB-Blocks. Die '
                  'Werksprüfung apk/icon (unzip -l | grep -q unter pipefail) '
                  'kann dann an SIGPIPE scheitern (Befund 17.12., PR #81).',
            );
          }

          // Dieselbe Pipe wie die Werksprüfung, unter pipefail nachgestellt –
          // mehrfach, weil der SIGPIPE vom Zeitverhalten abhängt. (Ohne Last
          // besteht sie oft auch mit dem Icon mitten in der Liste; die
          // Block-Grenze oben ist die belastbare Prüfung.)
          if (_kommandoGeht('bash', const <String>['-c', 'true'])) {
            for (var i = 0; i < 10; i++) {
              final pipe = await Process.run('bash', <String>[
                '-c',
                'set -o pipefail; unzip -l "\$1" | grep -q "\$2"',
                'apk/icon',
                apk.path,
                iconEintraege.first,
              ]);
              expect(
                pipe.exitCode,
                0,
                reason:
                    'Die Werksprüfung apk/icon (unzip -l | grep -q unter '
                    'pipefail) scheitert am Release-APK (Exit '
                    '${pipe.exitCode}, Durchlauf ${i + 1}):\n'
                    '${pipe.stdout}${pipe.stderr}',
              );
            }
          }
        }
      });

      test(
        'BR-1e: „Verifikation im Bau-Schritt“: `dart run tool/verify_apk.dart` '
        'besteht am ausgelieferten Release-APK vollständig (Exit 0) und '
        'meldet die Icon-Einträge direkt hinter dem Manifest',
        () async {
          final apk = File(apkStandardPfad);
          final dart = _findeDartWieDerHaken();
          if (!apk.existsSync() || dart == null) {
            markTestSkipped(
              'Kein vorab gebautes Release-APK unter $apkStandardPfad oder '
              'keine Dart-Ausführbare – dieser Test baut nicht selbst.',
            );
            return;
          }

          // Seit PR #73/#81 besteht die Bau-Schritt-Prüfung nur noch, wenn
          // die Icon-Einträge direkt hinter dem Manifest stehen; am
          // ausgelieferten APK muss sie deshalb grün sein (minSdk 28, Icon,
          // Rename, Sound, ABIs, Signaturzustand, Budget). Seit Issue #84
          // meldet sie den Signaturzustand des Bau-Artefakts (unsigniert) als
          // Meldung, nicht als Fehler.
          final lauf = await Process.run(dart, <String>[
            'tool/verify_apk.dart',
            apk.path,
          ], workingDirectory: Directory.current.path);
          final ausgabe = '${lauf.stdout}\n${lauf.stderr}';
          expect(
            lauf.exitCode,
            0,
            reason:
                'tool/verify_apk.dart besteht am ausgelieferten Release-APK '
                'nicht (Exit ${lauf.exitCode}):\n$ausgabe',
          );
          expect(
            lauf.stdout as String,
            contains(
              'Icon-Einträge direkt hinter dem Manifest (Werksprüfung apk/icon)',
            ),
            reason:
                'tool/verify_apk.dart meldet die Icon-Einträge nicht als '
                'direkt hinter dem Manifest:\n$ausgabe',
          );
          expect(
            lauf.stdout as String,
            contains('OK: minSdk 28, App-Icon (direkt hinter dem Manifest)'),
          );
        },
      );
    },
  );

  group(
    'Build-Reparatur 2 apk/icon (PR #73, Issue #38) – Verifikation am Ende des '
    'Baus',
    () {
      Directory? tempDir;

      setUp(() {
        tempDir = Directory.systemTemp.createTempSync('ap38_haken_laut');
      });

      tearDown(() {
        if (tempDir?.existsSync() ?? false) {
          tempDir!.deleteSync(recursive: true);
        }
      });

      test(
        'BR-4e: „Verifikation am Ende des Baus“: `dart run tool/verify_apk.dart` '
        'besteht nur, wenn die Icon-Einträge direkt hinter dem Manifest stehen '
        '– mit Icon nicht hinter dem Manifest Exit 1 mit Positions-Hinweis, '
        'nach dem Umsortieren ohne diesen Fehler',
        () async {
          final dart = _findeDartWieDerHaken();
          expect(
            dart,
            isNotNull,
            reason: 'Keine Dart-Ausführbare für tool/verify_apk.dart.',
          );
          final apk = File('${tempDir!.path}/app-release.apk')
            ..writeAsBytesSync(
              _baueApkWieImGescheitertenBau(mitRessourcenTabelle: false),
            );
          Future<ProcessResult> verifiziere() => Process.run(dart!, <String>[
            'run',
            'tool/verify_apk.dart',
            apk.path,
          ], workingDirectory: Directory.current.path);

          // Vor dem Haken: Icon mitten in der Liste – die Verifikation muss
          // scheitern
          // und sagen, wo die Icon-Einträge stehen.
          final vorher = await verifiziere();
          final ausgabeVorher = '${vorher.stdout}\n${vorher.stderr}';
          expect(
            vorher.exitCode,
            1,
            reason:
                'verify_apk.dart darf eine APK mit Icon nicht hinter dem '
                'Manifest nicht '
                'bestehen:\n$ausgabeVorher',
          );
          expect(
            ausgabeVorher,
            contains('Icon-Einträge stehen nicht direkt hinter dem Manifest'),
            reason: 'verify_apk.dart nennt den Grund nicht:\n$ausgabeVorher',
          );
          expect(
            ausgabeVorher,
            contains(
              '{${iconEintraege.first}: 150, '
              '${iconEintraege.last}: 151}',
            ),
            reason: 'verify_apk.dart nennt die Positionen nicht:\n$ausgabeVorher',
          );

          // Der Haken hat umgestellt (unsigniert – der Signaturzustand ist
          // seit Issue #84 eine Meldung von verify_apk.dart, unabhängig von der
          // Position).
          apk.writeAsBytesSync(ordneApkUm(apk.readAsBytesSync()));
          final nachher = await verifiziere();
          final ausgabeNachher = '${nachher.stdout}\n${nachher.stderr}';
          expect(
            ausgabeNachher,
            isNot(
              contains('Icon-Einträge stehen nicht direkt hinter dem Manifest'),
            ),
            reason:
                'verify_apk.dart meldet die Icon-Position trotz '
                'umgestellter APK als Fehler:\n$ausgabeNachher',
          );
          expect(
            nachher.stdout as String,
            contains(
              'Icon-Einträge direkt hinter dem Manifest (Werksprüfung apk/icon)',
            ),
            reason:
                'verify_apk.dart meldet die Icon-Einträge nicht als direkt '
                'hinter dem Manifest:\n$ausgabeNachher',
          );
        },
      );
    },
  );

  group(
    'Build-Reparatur 2 apk/icon (PR #73, Issue #38) – Vertrag des Bau-Haken '
    '(Quelltext)',
    () {
      test('BR-5a: „Vertrag des Haken“ (Wachtest): Der Haken in '
          'android/app/build.gradle.kts hängt am Ende von assembleRelease, '
          'meldet den Erfolg auf quiet-Stufe („apk/icon: …“), macht bei jedem '
          'Fehler den Bau rot (GradleException mit der Ausgabe des Werkzeugs, '
          'kein stummer Warnungs-Fallback), fällt auf AGPs eigenen Bau unter '
          'outputs/apk/release zurück – auch den unsignierten '
          '(`app-release-unsigned.apk`) –, findet Dart auch im entpackten SDK '
          'und übergibt dem Werkzeug nur Dart, Skript und APK (Issue #84: kein '
          'SDK, kein Java, kein user.home, kein Schlüssel)', () {
        // Der echte Bau mit dem Haken läuft nur bei der Factory (Tests bauen
        // nie selbst). Dieser Wachtest hält die Punkte fest, die PR #73 am
        // Haken geändert hat – ein Rückbau würde wieder stumm scheitern.
        final gradle = File('android/app/build.gradle.kts').readAsStringSync();
        final beginn = gradle.indexOf('tasks.configureEach');
        expect(
          beginn,
          greaterThanOrEqualTo(0),
          reason:
              'Der Haken (tasks.configureEach auf assembleRelease) fehlt '
              'in android/app/build.gradle.kts.',
        );
        final haken = gradle.substring(beginn);

        // Läuft am Ende von assembleRelease.
        expect(
          RegExp(r'name\s*==\s*"assembleRelease"').hasMatch(haken),
          isTrue,
          reason: 'Der Haken hängt nicht an assembleRelease.',
        );
        expect(
          RegExp(r'\bdoLast\s*\{').hasMatch(haken),
          isTrue,
          reason: 'Der Haken läuft nicht am Ende der Aufgabe (doLast).',
        );

        // Erfolg auf quiet-Stufe – die einzige Stufe, die `flutter build`
        // (Gradle mit -q) in den Bau-Log schreibt.
        expect(
          RegExp(
            r'logger\.quiet\(\s*"apk/icon:\s*\$\{ausgabe\.trim\(\)\}"\s*\)',
          ).hasMatch(haken),
          isTrue,
          reason:
              'Der Haken meldet den Erfolg nicht mit '
              'logger.quiet("apk/icon: <Ausgabe des Werkzeugs>") – unter '
              'flutter build wäre er unsichtbar.',
        );
        expect(
          haken.indexOf('logger.quiet("apk/icon:'),
          greaterThan(haken.indexOf('if (code != 0)')),
          reason:
              'Der Erfolg wird schon gemeldet, bevor der Exit-Code des '
              'Werkzeugs geprüft ist.',
        );

        // Jeder Fehler macht den Bau rot: Skript fehlt, kein Release-APK,
        // Werkzeug nicht startbar, Exit != 0.
        expect(
          RegExp(
            r'if \(!toolSkript\.isFile\)\s*\{\s*throw GradleException\(\s*'
            r'"apk/icon:',
          ).hasMatch(haken),
          isTrue,
          reason: 'Fehlt das Bau-Werkzeug, wird der Bau nicht rot.',
        );
        expect(
          RegExp(
            r'if \(apks\.isEmpty\(\)\)\s*\{\s*throw GradleException\(\s*'
            r'"apk/icon:',
          ).hasMatch(haken),
          isTrue,
          reason: 'Ohne auffindbares Release-APK wird der Bau nicht rot.',
        );
        expect(
          RegExp(
            r'catch \(e: Exception\)\s*\{\s*throw GradleException\(\s*'
            r'"apk/icon:',
          ).hasMatch(haken),
          isTrue,
          reason: 'Startet das Werkzeug nicht, wird der Bau nicht rot.',
        );
        expect(
          RegExp(
            r'if \(code != 0\)\s*\{\s*throw GradleException\(\s*"apk/icon:',
          ).hasMatch(haken),
          isTrue,
          reason:
              'Endet das Werkzeug mit Exit != 0, wird der Bau nicht rot '
              '(ein unverändertes APK ginge unbemerkt in die Werksprüfung).',
        );
        expect(
          RegExp(r'GradleException\([\s\S]{0,600}ausgabe\.trim\(\)')
              .hasMatch(haken),
          isTrue,
          reason:
              'Die Fehlermeldung des roten Baus enthält nicht die '
              'Ausgabe des Werkzeugs – die Ursache wäre nicht erkennbar.',
        );
        expect(
          RegExp(r'logger\.(warn|lifecycle|info|debug)\(').hasMatch(haken),
          isFalse,
          reason:
              'Der Haken meldet etwas nur auf einer Stufe, die flutter '
              'build (Gradle -q) verschweigt.',
        );

        // Fallback: Kein Release-APK unter outputs/flutter-apk → AGPs
        // eigener Bau unter outputs/apk/release.
        expect(
          RegExp(
            r'releaseApks\(apkIconFlutterOutDir\)\s*\.ifEmpty\s*\{\s*'
            r'releaseApks\(apkIconAgpOutDir\)\s*\}',
          ).hasMatch(haken),
          isTrue,
          reason:
              'Der Haken fällt nicht auf AGPs eigenen Bau zurück, wenn '
              'unter outputs/flutter-apk kein Release-APK liegt.',
        );
        // (Die Ordner legt das Skript oberhalb des Hakens fest.)
        expect(gradle, contains('"outputs/apk/release"'));
        expect(gradle, contains('"outputs/flutter-apk"'));

        // Dart-Suche: Wrapper, entpackte SDK-Ausführbare, sonst PATH.
        expect(
          RegExp(r'"bin/\$\{if \(isWindows\) "dart\.bat" else "dart"\}"')
              .hasMatch(haken),
          isTrue,
        );
        expect(
          RegExp(
            r'"bin/cache/dart-sdk/bin/\$\{if \(isWindows\) "dart\.exe" else '
            r'"dart"\}"',
          ).hasMatch(haken),
          isTrue,
          reason:
              'Der Haken sucht Dart nicht unter '
              '<flutter.sdk>/bin/cache/dart-sdk/bin/dart.',
        );
        expect(
          RegExp(r'wrapper\.isFile -> wrapper\.absolutePath').hasMatch(haken),
          isTrue,
        );
        expect(
          RegExp(r'direkt\.isFile -> direkt\.absolutePath').hasMatch(haken),
          isTrue,
        );

        // Issue #84: Ohne signingConfig benennt Android Gradle Plugin seinen
        // eigenen Bau `app-release-unsigned.apk`. Der Fallback-Ordner darf
        // ihn nicht übersehen – sonst machte der Haken den Bau rot („Kein
        // Release-APK zum Umstellen gefunden“), obwohl das Artefakt da ist.
        final code = ohneKommentare(haken);
        expect(
          RegExp(r'endsWith\(\s*"-release-unsigned\.apk"\s*\)').hasMatch(code),
          isTrue,
          reason:
              'releaseApks nimmt `app-release-unsigned.apk` nicht auf – so '
              'heißt AGPs Bau ohne signingConfig; der Fallback auf '
              'outputs/apk/release fände ihn nicht.',
        );
        expect(
          RegExp(r'endsWith\(\s*"-release\.apk"\s*\)').hasMatch(code),
          isTrue,
          reason: 'releaseApks nimmt `app-release.apk` nicht mehr auf.',
        );

        // Issue #84: Das Werkzeug signiert nicht – der Haken braucht weder
        // SDK noch Java noch user.home noch einen Schlüssel und übergibt nur
        // Dart, Skript und die APK(s). (Eine der alten Optionen lehnt das
        // Werkzeug als „Unbekannte Option“ ab, Exit 2 – der Bau wäre rot.)
        expect(
          code,
          contains('apks.forEach { cmd.add(it.absolutePath) }'),
          reason: 'Der Haken übergibt dem Werkzeug die APK(s) nicht.',
        );
        for (final option in const <String>[
          '--sdk',
          '--java-home',
          '--user-home',
          '--keystore',
        ]) {
          expect(
            code,
            isNot(contains(option)),
            reason:
                'Der Haken übergibt dem Werkzeug noch „$option“ – das '
                'Werkzeug braucht seit Issue #84 weder SDK noch Java noch '
                'user.home noch Schlüssel und lehnt die Option ab (Exit 2, '
                'roter Bau).',
          );
        }
        expect(code, isNot(contains('apksigner')));
        expect(code, isNot(contains('keystore')));
        expect(code, isNot(contains('user.home')));
        expect(
          code,
          isNot(contains('signingConfig')),
          reason:
              'Der Haken konfiguriert selbst eine Signatur – seit Issue #84 '
              'wird das Release-APK unsigniert gebaut und von der Factory '
              'bei der Auslieferung signiert.',
        );
      });
    },
  );
}

bool _kommandoGeht(String befehl, List<String> args) {
  try {
    return Process.runSync(befehl, args).exitCode == 0;
  } on ProcessException {
    return false;
  }
}

// ---------------------------------------------------------------------------
// Synthetische APK im Layout des gescheiterten Baus
// ---------------------------------------------------------------------------

/// APK-ähnliches ZIP mit 168 Einträgen im Layout der gescheiterten Bauten vom
/// 12.12./14.12.: Assets und Bibliotheken zuerst, `AndroidManifest.xml` an
/// Position 134, die Icon-XMLs an Position 150/151 (mitten in `res/`),
/// `resources.arsc` am Ende – unkomprimierte Daten unaligned, dazu ein
/// (gefakter) Signaturblock. Liefert ein gültiges binäres Manifest (minSdk
/// 28). Ohne [mitRessourcenTabelle] fehlt `resources.arsc` (167 Einträge) –
/// für Leser wie `aapt2`, die eine gefakte Tabelle ablehnen.
Uint8List _baueApkWieImGescheitertenBau({
  bool mitRessourcenTabelle = true,
}) {
  final eintraege = <(String, Uint8List, bool)>[];
  final zufall = _Lcg(38);
  void add(String name, int laenge, bool deflate) {
    eintraege.add((name, zufall.bytes(laenge), deflate));
  }

  for (var i = 0; i < 117; i++) {
    add('assets/flutter_assets/assets/ui/sticker_$i.png', 400 + i * 11, false);
  }
  for (var i = 0; i < 10; i++) {
    add(
      'assets/flutter_assets/assets/audio/sound_$i.wav',
      3000 + i * 17,
      false,
    );
  }
  add('classes.dex', 40000, true);
  add('classes2.dex', 25000, true);
  for (final lib in const <String>[
    'libapp.so',
    'libflutter.so',
    'libsqlite3.so',
    'libsentry.so',
  ]) {
    add('lib/arm64-v8a/$lib', 20000, true);
  }
  add('assets/flutter_assets/AssetManifest.bin', 501, false);
  var nummer = 0;
  while (eintraege.length < 134) {
    add(
      'assets/flutter_assets/assets/motives/motiv_${nummer++}.png',
      901,
      false,
    );
  }
  eintraege.add(('AndroidManifest.xml', _baueManifest(), false));
  for (final dichte in const <String>[
    'mdpi',
    'hdpi',
    'xhdpi',
    'xxhdpi',
    'xxxhdpi',
  ]) {
    add('res/mipmap-$dichte/ic_launcher.png', 700 + nummer++, false);
    add('res/mipmap-$dichte/ic_launcher_round.png', 700 + nummer++, false);
    add('res/mipmap-$dichte/ic_launcher_foreground.png', 900 + nummer++, false);
  }
  while (eintraege.length < 150) {
    add('res/drawable/ic_launcher_background.xml', 301, false);
  }
  eintraege.add((
    'res/mipmap-anydpi-v26/ic_launcher.xml',
    Uint8List.fromList('<adaptive-icon/>'.codeUnits),
    false,
  ));
  eintraege.add((
    'res/mipmap-anydpi-v26/ic_launcher_round.xml',
    Uint8List.fromList('<adaptive-icon/>'.codeUnits),
    false,
  ));
  while (eintraege.length < 167) {
    add('res/drawable/extra_${nummer++}.xml', 150 + nummer, false);
  }
  if (mitRessourcenTabelle) add('resources.arsc', 5003, false);
  assert(
    eintraege.length == (mitRessourcenTabelle ? 168 : 167),
    'Einträge: ${eintraege.length}',
  );

  final out = BytesBuilder(copy: false);
  final zentral = <(String, int, int, int, int, int, int)>[];
  for (final (name, roh, deflate) in eintraege) {
    final nameBytes = name.codeUnits;
    final daten = deflate
        ? Uint8List.fromList(ZLibEncoder(raw: true).convert(roh))
        : roh;
    final methode = deflate ? 8 : 0;
    final crc = _crc32(roh);
    final offset = out.length;
    // Local Header mit Extra-Feld, das die Daten unaligned liegen lässt.
    const extra = <int>[0xFF, 0xFF, 2, 0, 0, 0];
    out
      ..add(_le32(0x04034b50))
      ..add(_le16(20))
      ..add(_le16(0x0800))
      ..add(_le16(methode))
      ..add(_le16(0x6020))
      ..add(_le16(0x5841))
      ..add(_le32(crc))
      ..add(_le32(daten.length))
      ..add(_le32(roh.length))
      ..add(_le16(nameBytes.length))
      ..add(_le16(extra.length))
      ..add(nameBytes)
      ..add(extra)
      ..add(daten);
    zentral.add((name, methode, daten.length, roh.length, offset, crc, 0x0800));
  }
  // Gefakter APK Signing Block (nur die Magie) wie nach AGPs Signatur.
  out
    ..add(_le64(8 + 16 + 8))
    ..add('APK Sig Block 42'.codeUnits);
  final cdStart = out.length;
  for (final (name, methode, compLen, uncompLen, offset, crc, flags)
      in zentral) {
    final n = name.codeUnits;
    out
      ..add(_le32(0x02014b50))
      ..add(_le16(20))
      ..add(_le16(20))
      ..add(_le16(flags))
      ..add(_le16(methode))
      ..add(_le16(0x6020))
      ..add(_le16(0x5841))
      ..add(_le32(crc))
      ..add(_le32(compLen))
      ..add(_le32(uncompLen))
      ..add(_le16(n.length))
      ..add(_le16(0))
      ..add(_le16(0))
      ..add(_le16(0))
      ..add(_le16(0))
      ..add(_le32(0))
      ..add(_le32(offset))
      ..add(n);
  }
  final cdGroesse = out.length - cdStart;
  out
    ..add(_le32(0x06054b50))
    ..add(_le16(0))
    ..add(_le16(0))
    ..add(_le16(zentral.length))
    ..add(_le16(zentral.length))
    ..add(_le32(cdGroesse))
    ..add(_le32(cdStart))
    ..add(_le16(0));
  return out.toBytes();
}

/// Minimales gültiges binäres AndroidManifest (UTF-16LE-String-Pool) mit
/// XML-Namespace, `<manifest package versionCode versionName>`,
/// `<uses-sdk android:minSdkVersion>` (mit Resource-ID-Map) und
/// `<application android:label>`.
Uint8List _baueManifest({int minSdk = 28}) {
  // Attribute mit Android-Resource-ID müssen vorn im String-Pool stehen
  // (Index 0..N-1 entspricht der Reihenfolge in RES_XML_RESOURCE_MAP_TYPE).
  const resIds = <int>[
    0x01010001, // label
    0x0101020c, // minSdkVersion
    0x0101021b, // versionCode
    0x0101021c, // versionName
  ];
  final pool = <String>[
    'label', // 0 -> 0x01010001
    'minSdkVersion', // 1 -> 0x0101020c
    'versionCode', // 2 -> 0x0101021b
    'versionName', // 3 -> 0x0101021c
    'android', // 4
    'http://schemas.android.com/apk/res/android', // 5
    'manifest', // 6
    'package', // 7
    'de.wizzydo.prototype', // 8
    '1.5.0', // 9
    'uses-sdk', // 10
    'application', // 11
    'Wizzydo', // 12
  ];
  const androidNs = 5;
  final offsets = <int>[];
  final stringDaten = BytesBuilder();
  for (final s in pool) {
    offsets.add(stringDaten.length);
    stringDaten.add(_le16(s.length));
    for (final c in s.codeUnits) {
      stringDaten.add(_le16(c));
    }
    stringDaten.add(_le16(0));
  }
  while (stringDaten.length % 4 != 0) {
    stringDaten.addByte(0);
  }

  final stringsStart = 28 + pool.length * 4;
  final poolGroesse = stringsStart + stringDaten.length;
  final poolChunk = BytesBuilder()
    ..add(_le16(0x0001))
    ..add(_le16(28))
    ..add(_le32(poolGroesse))
    ..add(_le32(pool.length))
    ..add(_le32(0))
    ..add(_le32(0))
    ..add(_le32(stringsStart))
    ..add(_le32(0));
  for (final o in offsets) {
    poolChunk.add(_le32(o));
  }
  poolChunk.add(stringDaten.toBytes());

  final resMapChunk = BytesBuilder()
    ..add(_le16(0x0180)) // RES_XML_RESOURCE_MAP_TYPE
    ..add(_le16(8))
    ..add(_le32(8 + resIds.length * 4));
  for (final id in resIds) {
    resMapChunk.add(_le32(id));
  }

  Uint8List nsEvent(int typ) =>
      (BytesBuilder()
            ..add(_le16(typ))
            ..add(_le16(16))
            ..add(_le32(24))
            ..add(_le32(1))
            ..add(_le32(0xFFFFFFFF))
            ..add(_le32(4)) // prefix "android"
            ..add(_le32(androidNs)))
          .toBytes();

  Uint8List startElement(
    int nameIdx,
    List<(int nsIdx, int attrNameIdx, int dataType, int data)> attrs,
  ) {
    final groesse = 36 + attrs.length * 20;
    final b = BytesBuilder()
      ..add(_le16(0x0102))
      ..add(_le16(16))
      ..add(_le32(groesse))
      ..add(_le32(1))
      ..add(_le32(0xFFFFFFFF))
      ..add(_le32(0xFFFFFFFF))
      ..add(_le32(nameIdx))
      ..add(_le16(20))
      ..add(_le16(20))
      ..add(_le16(attrs.length))
      ..add(_le16(0))
      ..add(_le16(0))
      ..add(_le16(0));
    for (final (nsIdx, attrNameIdx, dataType, data) in attrs) {
      b
        ..add(_le32(nsIdx))
        ..add(_le32(attrNameIdx))
        ..add(_le32(dataType == 0x03 ? data : 0xFFFFFFFF))
        ..add(_le16(8))
        ..addByte(0)
        ..addByte(dataType)
        ..add(_le32(data));
    }
    return b.toBytes();
  }

  Uint8List endElement(int nameIdx) =>
      (BytesBuilder()
            ..add(_le16(0x0103))
            ..add(_le16(16))
            ..add(_le32(24))
            ..add(_le32(1))
            ..add(_le32(0xFFFFFFFF))
            ..add(_le32(0xFFFFFFFF))
            ..add(_le32(nameIdx)))
          .toBytes();

  final inhalt = BytesBuilder()
    ..add(poolChunk.toBytes())
    ..add(resMapChunk.toBytes())
    ..add(nsEvent(0x0100)) // START_NAMESPACE
    ..add(
      startElement(6, [
        (0xFFFFFFFF, 7, 0x03, 8), // package="de.wizzydo.prototype"
        (androidNs, 2, 0x10, 1), // android:versionCode=1
        (androidNs, 3, 0x03, 9), // android:versionName="1.5.0"
      ]),
    )
    ..add(startElement(10, [(androidNs, 1, 0x10, minSdk)])) // <uses-sdk>
    ..add(endElement(10))
    ..add(
      startElement(11, [
        (androidNs, 0, 0x03, 12), // android:label="Wizzydo"
      ]),
    )
    ..add(endElement(11))
    ..add(endElement(6))
    ..add(nsEvent(0x0101)); // END_NAMESPACE

  final gesamt = 8 + inhalt.length;
  return (BytesBuilder()
        ..add(_le16(0x0003))
        ..add(_le16(8))
        ..add(_le32(gesamt))
        ..add(inhalt.toBytes()))
      .toBytes();
}

/// Deterministischer Pseudozufall (LCG), damit CRC-Prüfungen wirklich prüfen.
class _Lcg {
  _Lcg(this.seed);

  final int seed;
  late int _state = seed;

  Uint8List bytes(int laenge) {
    final out = Uint8List(laenge);
    for (var i = 0; i < laenge; i++) {
      _state = (_state * 1103515245 + 12345) & 0x7FFFFFFF;
      out[i] = (_state >> 16) & 0xFF;
    }
    return out;
  }
}

int _u16(Uint8List b, int o) => b[o] | (b[o + 1] << 8);
int _u32(Uint8List b, int o) =>
    b[o] | (b[o + 1] << 8) | (b[o + 2] << 16) | (b[o + 3] << 24);

List<int> _le16(int v) => <int>[v & 0xFF, (v >> 8) & 0xFF];
List<int> _le32(int v) => <int>[
  v & 0xFF,
  (v >> 8) & 0xFF,
  (v >> 16) & 0xFF,
  (v >> 24) & 0xFF,
];
List<int> _le64(int v) => <int>[..._le32(v & 0xFFFFFFFF), ..._le32(0)];

final List<int> _crcTabelle = _baueCrcTabelle();

List<int> _baueCrcTabelle() {
  final tabelle = List<int>.filled(256, 0);
  for (var n = 0; n < 256; n++) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? (c >> 1) ^ 0xEDB88320 : c >> 1;
    }
    tabelle[n] = c;
  }
  return tabelle;
}

/// CRC-32 (IEEE) wie im ZIP-Zentralverzeichnis.
int _crc32(List<int> daten) {
  var crc = 0xFFFFFFFF;
  for (final b in daten) {
    crc = _crcTabelle[(crc ^ b) & 0xFF] ^ (crc >> 8);
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

// ---------------------------------------------------------------------------
// Dart-Ausführbare wie der Haken sie findet
// ---------------------------------------------------------------------------

/// Wert aus `android/local.properties` (wie der Haken ihn über `Properties`
/// liest), oder null.
String? _localProperty(String schluessel) {
  final datei = File('android/local.properties');
  if (!datei.existsSync()) return null;
  final wert = RegExp(
    '^${RegExp.escape(schluessel)}\\s*=\\s*(.+)\$',
    multiLine: true,
  ).firstMatch(datei.readAsStringSync())?.group(1)?.trim();
  return (wert == null || wert.isEmpty) ? null : wert;
}

/// Dart-Ausführbare wie der Haken sie findet (PR #73): der Wrapper
/// `<flutter.sdk>/bin/dart`, sonst die entpackte SDK-Ausführbare unter
/// `bin/cache/dart-sdk/bin/dart`, sonst `dart` im PATH.
String? _findeDartWieDerHaken() {
  final flutterSdk = _localProperty('flutter.sdk');
  if (flutterSdk != null) {
    for (final pfad in const <String>[
      'bin/dart',
      'bin/cache/dart-sdk/bin/dart',
    ]) {
      final kandidat = File('$flutterSdk/$pfad');
      if (kandidat.existsSync()) return kandidat.path;
    }
  }
  return _kommandoGeht('dart', const <String>['--version']) ? 'dart' : null;
}
