/// Artefakt-Prüfung des gebauten Release-APK im Bau-Schritt (N13/AP10).
///
/// Prüft das fertige APK (`build/app/outputs/flutter-apk/app-release.apk` oder
/// per erstem CLI-Argument) außerhalb von `flutter test` – ohne selbst zu
/// bauen:
/// - **minSdk 28** (binäres `AndroidManifest.xml` und `aapt2 dump badging`),
/// - **App-Icon** (aapt2-Badging-Einträge aller Dichten, Originalpfade im
///   Paket ohne Hash-Kürzung, vollständige PNG-Familie, Icon-Einträge direkt
///   hinter dem Manifest für die Werksprüfung `apk/icon`),
/// - **Rename** (`android:label="Wizzydo"`, `package="de.wizzydo.prototype"`,
///   kein alter Name/Paketname),
/// - **Sound-Dateien** (alle vier WAVs unter `assets/flutter_assets/assets/audio/`),
/// - **Offline-Assets** (15 Puzzle-Motive, 5 Sticker),
/// - **Manifest-Verträge** (`versionName` aus `pubspec.yaml`, `INTERNET`,
///   `TTS_SERVICE`),
/// - **Native Bibliotheken** (`arm64-v8a` immer, mit `--require-arm32`
///   zusätzlich `armeabi-v7a` für 32-Bit-Fire-OS-7-/Lenovo-Zielgeräte; AP12),
/// - **Signaturzustand & Größenbudget (< 40 MB)**: Das Bau-Artefakt ist seit
///   Issue #84 unsigniert (das Projekt baut ohne Schlüssel, die Factory
///   signiert bei der Auslieferung); eine vorhandene Signatur wird gemeldet,
///   ist aber kein Fehler der Artefakt-Prüfung.
///
/// Aufruf nach dem Release-Bau:
/// `dart run tool/verify_apk.dart [--require-arm32] [pfad/zur/app-release.apk]`
/// Exit-Code 0 = alle Prüfungen bestanden.
library;

import 'dart:io';

import 'apk_icon_zuerst.dart' show iconPositionen, iconsStehenNachAnker;
import 'apk_zip.dart';

void main(List<String> args) {
  var erfordereArm32 = false;
  final positionale = <String>[];
  for (final arg in args) {
    if (arg == '--require-arm32') {
      erfordereArm32 = true;
    } else if (arg.startsWith('-')) {
      stderr.writeln(
        'Unbekannte Option „$arg“. Nutzung: '
        'dart run tool/verify_apk.dart [--require-arm32] [pfad/zur/apk]',
      );
      exit(2);
    } else {
      positionale.add(arg);
    }
  }
  final apkPfad = positionale.isNotEmpty ? positionale.first : apkStandardPfad;
  final apk = File(apkPfad);
  if (!apk.existsSync()) {
    stderr.writeln(
      'Kein Release-APK unter ${apk.path} – zuerst '
      '`flutter build apk --release --target-platform android-arm,android-arm64` '
      'ausführen.',
    );
    exit(2);
  }

  final pubspecDatei = File('pubspec.yaml');
  if (!pubspecDatei.existsSync()) {
    stderr.writeln('pubspec.yaml nicht im Arbeitsverzeichnis gefunden.');
    exit(2);
  }
  final erwarteteVersion = lesePubspecVersion(pubspecDatei.readAsStringSync());
  if (erwarteteVersion == null) {
    stderr.writeln('pubspec.yaml enthält keine gültige version-Zeile.');
    exit(2);
  }

  String? badgingAusgabe;
  final aapt2 = _findeAapt2();
  if (aapt2 != null) {
    stdout.writeln('aapt2: $aapt2');
    final badging = Process.runSync(aapt2, ['dump', 'badging', apk.path]);
    if (badging.exitCode != 0) {
      stderr.writeln('aapt2 dump badging fehlgeschlagen:\n${badging.stderr}');
      exit(2);
    }
    badgingAusgabe = badging.stdout as String;
    stdout.writeln('--- badging (Kopf) ---');
    stdout.writeln(badgingAusgabe.split('\n').take(12).join('\n'));
    stdout.writeln('--- ende badging (Kopf) ---');
  } else {
    stdout.writeln(
      'Hinweis: Kein aapt2 gefunden – prüfe APK rein über ZIP & binäres '
      'AndroidManifest.',
    );
  }

  final apkBytes = apk.readAsBytesSync();
  final erforderlicheAbis =
      erfordereArm32 ? zielGeraeteAbis : const <String>{abiArm64};
  final ergebnis = pruefeApkArtefakt(
    apkBytes,
    erwarteteVersion: erwarteteVersion,
    badgingAusgabe: badgingAusgabe,
    erforderlicheAbis: erforderlicheAbis,
  );
  for (final zeile in ergebnis.meldungen) {
    stdout.writeln('  ✓ $zeile');
  }

  // Werksprüfung apk/icon: Die Launcher-Icon-Einträge müssen direkt hinter
  // dem Manifest stehen (Bau-Haken `tool/apk_icon_zuerst.dart` am Ende von
  // `assembleRelease`); die Werksprüfung (`unzip -l | grep -q` unter
  // pipefail) besteht mit dem Icon im ersten Block der Liste nicht
  // (SIGPIPE, siehe Werkzeug).
  var iconsNachAnker = false;
  var iconPositionenText = '<ZIP nicht lesbar>';
  try {
    final namen = ApkZip.von(apkBytes).namen;
    iconsNachAnker = iconsStehenNachAnker(namen);
    iconPositionenText = '${iconPositionen(namen)}';
    if (iconsNachAnker) {
      stdout.writeln(
        '  ✓ Icon-Einträge direkt hinter dem Manifest (Werksprüfung apk/icon)',
      );
    }
  } catch (_) {
    // ZIP-Fehler stehen bereits in ergebnis.fehler.
  }

  // Detailübersicht der gepackten nativen Bibliotheken je ABI.
  try {
    final zip = ApkZip.von(apkBytes);
    final libsJeAbi = zip.nativeBibliothekenJeAbi;
    for (final abi in (libsJeAbi.keys.toList()..sort())) {
      final libs = libsJeAbi[abi]!.toList()..sort();
      stdout.writeln('  ABI $abi:');
      for (final lib in libs) {
        final pfad = 'lib/$abi/$lib';
        final comp = zip.komprimierteGroesse(pfad) ?? 0;
        final uncomp = zip.unkomprimierteGroesse(pfad) ?? 0;
        final methode = zip.kompressionsMethode(pfad) == 0 ? 'STORED' : 'DEFLATE';
        final compMb = (comp / (1000 * 1000)).toStringAsFixed(2);
        final uncompMb = (uncomp / (1000 * 1000)).toStringAsFixed(2);
        stdout.writeln('    - $lib ($methode, $compMb MB / $uncompMb MB)');
      }
    }
  } catch (_) {
    // ZIP-Fehler stehen bereits in ergebnis.fehler.
  }

  if (!ergebnis.ok || !iconsNachAnker) {
    stderr.writeln('APK-Artefakt-Prüfung fehlgeschlagen:');
    for (final f in ergebnis.fehler) {
      stderr.writeln('  ✗ $f');
    }
    if (!iconsNachAnker) {
      stderr.writeln(
        '  ✗ Icon-Einträge stehen nicht direkt hinter dem Manifest '
        '($iconPositionenText) – die Werksprüfung apk/icon würde das Icon '
        'nicht finden. Bau-Log auf „apk/icon:“ prüfen; notfalls `dart run '
        'tool/apk_icon_zuerst.dart <apk>` nachholen.',
      );
    }
    if (ergebnis.fehler.any(
      (f) => f.contains('Originalpfad') || f.contains('Gekürzte'),
    )) {
      stderr.writeln(
        'Hinweis: Gekürzte Pfade (z. B. res/BW.xml) bedeuten, dass die '
        'Ressourcen-Optimierung noch läuft – '
        'android.enableResourceOptimizations=false in '
        'android/gradle.properties prüfen und das APK neu bauen.',
      );
    }
    if (ergebnis.fehler.any((f) => f.contains(abiArm32))) {
      stderr.writeln(
        'Hinweis: Für 32-Bit-Zielgeräte (Fire HD 10 / Lenovo M10 Plus) mit '
        '`--target-platform android-arm,android-arm64` bauen.',
      );
    }
    exit(1);
  }

  stdout.writeln(
    'OK: minSdk 28, App-Icon (direkt hinter dem Manifest), Rename (Wizzydo / '
    'de.wizzydo.prototype), Sound-Dateien, Offline-Assets, Manifest, ABIs, '
    'Signaturzustand (siehe Meldung oben; erwartet: unsigniert, Signatur bei '
    'der Auslieferung) und Größenbudget.',
  );
}

/// Sucht aapt2 im SDK (numerisch neueste build-tools-Version zuerst).
String? _findeAapt2() {
  final sdk = findeAndroidSdk();
  if (sdk == null) return null;
  final buildTools = Directory('$sdk/build-tools');
  if (!buildTools.existsSync()) return null;
  final versionen =
      buildTools.listSync().whereType<Directory>().map((d) => d.path).toList()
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
