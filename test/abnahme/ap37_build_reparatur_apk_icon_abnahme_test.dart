import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/apk_zip.dart';

/// Abnahme – Build-Reparatur `apk/icon` (PR #66, Issue 37).
///
/// Hintergrund: Nach AP12 scheiterte die Deploy-Prüfung `apk/icon` am
/// Release-APK mit „Icon-Datei res/mipmap-anydpi-v26/ic_launcher.xml fehlt im
/// Paket“, weil 30 unnötige Build-/Debugger-Metadaten das Inhaltsverzeichnis
/// vergrößerten und bei `unzip -l … | grep -q` unter `pipefail` SIGPIPE
/// (Exit 141) auslösten.
///
/// Dieser Test prüft ausschließlich das vorab gebaute Release-APK (kein eigener
/// APK-Bau, keine Textprüfung von `build.gradle.kts`/`README.md`/`pubspec.yaml`):
/// 1. Alle per `aapt2 dump badging` aufgelösten Icon-Pfade liegen unbeschädigt
///    im Paket; `res/mipmap-anydpi-v26/ic_launcher.xml` ist unkomprimiert
///    (STORED) und gültiges `<adaptive-icon>`-XML.
/// 2. Keine der ausgeschlossenen Build-/Debugger-Metadaten
///    (`META-INF/*.version`, `DebugProbesKt.bin`, `kotlin-tooling-metadata.json`)
///    sind im Release-APK enthalten.
/// 3. Das Nachbilden der Pipe-Prüfung (`set -o pipefail; unzip -l "$apk" |
///    grep -qF "$icon"`) läuft für jeden Icon-Pfad mit Exit-Code 0 durch (kein
///    SIGPIPE / Exit 141).
/// 4. Die vollständige Artefakt-Prüfung (`pruefeApkArtefakt`) besteht unverändert
///    (minSdk 28, Rename, Sound-Dateien, Offline-Assets, ABIs, Signatur, Budget).
void main() {
  group('Build-Reparatur apk/icon (PR #66, Issue 37)', () {
    test(
      'Release-APK enthält alle Icon-Pfade unbeschädigt, schließt unnötige '
      'Build-Metadaten aus und besteht die Pipe-Prüfung ohne SIGPIPE',
      () async {
        final apk = File(apkStandardPfad);
        if (!apk.existsSync()) {
          markTestSkipped(
            'Kein vorab gebautes Release-APK unter $apkStandardPfad – dieser '
            'Test baut nicht selbst; die Factory prüft das gebaute Artefakt '
            'zusätzlich über apk/minsdk und apk/icon.',
          );
          return;
        }

        final apkBytes = apk.readAsBytesSync();
        final zip = ApkZip.von(apkBytes);

        // 1) Ausgeschlossene Build-/Debugger-Metadaten fehlen vollständig.
        final unerwuenschteMetadaten = zip.namen.where((name) {
          if (name == 'DebugProbesKt.bin') return true;
          if (name == 'kotlin-tooling-metadata.json') return true;
          if (name.startsWith('META-INF/') && name.endsWith('.version')) {
            return true;
          }
          return false;
        }).toList()
          ..sort();
        expect(
          unerwuenschteMetadaten,
          isEmpty,
          reason:
              'Build-/Debugger-Metadaten gehören nicht ins Release-APK: '
              '$unerwuenschteMetadaten',
        );

        // 2) Adaptive-Icon-XML liegt unkomprimiert (STORED) und nicht leer vor.
        const adaptiveIcon = 'res/mipmap-anydpi-v26/ic_launcher.xml';
        expect(
          zip.enthaelt(adaptiveIcon),
          isTrue,
          reason: '$adaptiveIcon fehlt im Release-APK.',
        );
        expect(
          zip.kompressionsMethode(adaptiveIcon),
          0,
          reason: '$adaptiveIcon muss unkomprimiert (STORED) gepackt sein.',
        );
        expect(
          zip.unkomprimierteGroesse(adaptiveIcon),
          greaterThan(0),
          reason: '$adaptiveIcon darf nicht leer sein.',
        );

        // 3) aapt2-Badging + XML-Tree + pruefeApkArtefakt.
        String? badgingAusgabe;
        final aapt2 = _findeAapt2();
        if (aapt2 != null) {
          final badging = await Process.run(aapt2, [
            'dump',
            'badging',
            apk.path,
          ]);
          expect(
            badging.exitCode,
            0,
            reason: 'aapt2 dump badging schlug fehl: ${badging.stderr}',
          );
          badgingAusgabe = badging.stdout as String;

          final iconPfade = iconPfadeAusBadging(badgingAusgabe);
          expect(
            iconPfade,
            contains(adaptiveIcon),
            reason: 'aapt2 dump badging muss $adaptiveIcon nennen.',
          );
          for (final pfad in iconPfade) {
            expect(
              zip.enthaelt(pfad),
              isTrue,
              reason: 'Von aapt2 gemeldeter Icon-Pfad $pfad fehlt im Paket.',
            );
          }

          final xmlTree = await Process.run(aapt2, [
            'dump',
            'xmltree',
            apk.path,
            '--file',
            adaptiveIcon,
          ]);
          expect(
            xmlTree.exitCode,
            0,
            reason: 'aapt2 dump xmltree schlug fehl: ${xmlTree.stderr}',
          );
          final xmlText = xmlTree.stdout as String;
          expect(xmlText, contains('E: adaptive-icon'));
          expect(xmlText, contains('E: background'));
          expect(xmlText, contains('E: foreground'));

          // 4) Pipe-Prüfung wie in einer Shell-Prüfung unter pipefail
          //    (unzip -l "$apk" | grep -qF "$icon"): darf nicht an SIGPIPE
          //    (Exit 141) scheitern.
          if (_kommandoVerfuegbar('bash') &&
              _kommandoVerfuegbar('unzip') &&
              _kommandoVerfuegbar('grep')) {
            for (final pfad in iconPfade) {
              final pipePruefung = await Process.run('bash', [
                '-o',
                'pipefail',
                '-c',
                'unzip -l "\$1" | grep -qF "\$2"',
                '--',
                apk.path,
                pfad,
              ]);
              expect(
                pipePruefung.exitCode,
                0,
                reason:
                    'unzip -l | grep -qF unter pipefail scheiterte für $pfad '
                    '(Exit ${pipePruefung.exitCode}, stderr: '
                    '${pipePruefung.stderr}).',
              );
            }
          }
        }

        // 5) Vollständiger Artefakt-Vertrag unverändert erfüllt (inkl. minSdk 28).
        final manifest = zip.inhalt('AndroidManifest.xml');
        expect(manifest, isNotNull, reason: 'AndroidManifest.xml fehlt.');
        final versionName =
            AxmlLeser.stringAttribut(manifest!, 'manifest', 'versionName');
        expect(versionName, isNotNull);

        final ergebnis = pruefeApkArtefakt(
          apkBytes,
          erwarteteVersion: versionName!,
          badgingAusgabe: badgingAusgabe,
        );
        expect(
          ergebnis.ok,
          isTrue,
          reason:
              'pruefeApkArtefakt nach Build-Reparatur fehlgeschlagen: '
              '${ergebnis.fehler}',
        );
      },
    );
  });
}

bool _kommandoVerfuegbar(String befehl) {
  try {
    final res = Process.runSync('sh', ['-c', 'command -v "\$1"', '--', befehl]);
    return res.exitCode == 0;
  } on ProcessException {
    return false;
  }
}

String? _findeAapt2() {
  final sdk = findeAndroidSdk();
  if (sdk == null) return null;
  final buildTools = Directory('$sdk/build-tools');
  if (!buildTools.existsSync()) return null;
  final versionen = buildTools
      .listSync()
      .whereType<Directory>()
      .map((d) => d.path)
      .toList()
    ..sort((a, b) => _vergleiche(_versionTeile(b), _versionTeile(a)));
  for (final version in versionen) {
    final kandidat = '$version/aapt2';
    if (File(kandidat).existsSync()) return kandidat;
  }
  return null;
}

List<int> _versionTeile(String pfad) {
  final name = pfad.split(Platform.pathSeparator).last;
  return name
      .split('.')
      .map(
        (t) => int.tryParse(RegExp(r'\d+').firstMatch(t)?.group(0) ?? '') ?? 0,
      )
      .toList();
}

int _vergleiche(List<int> a, List<int> b) {
  for (var i = 0; i < a.length && i < b.length; i++) {
    if (a[i] != b[i]) return a[i] - b[i];
  }
  return a.length - b.length;
}
