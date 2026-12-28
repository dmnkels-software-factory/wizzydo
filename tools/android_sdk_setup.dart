// Bootstrap eines minimalen Android-SDK für den Build-Runner.
//
// Hintergrund: Der self-hosted Runner (NAS-Runner) liefert Flutter, Gradle
// und JDK mit, aber kein Android-SDK. `flutter build apk --release` bricht
// deshalb mit "[!] No Android SDK found" ab. Dieses Werkzeug lädt die nötigen
// SDK-Komponenten direkt von https://dl.google.com/android/repository/ und
// legt sie unter dem Runner-Toolcache ab – ohne Android Studio und ohne
// sdkmanager (das selbst Java aus dem SDK-Verzeichnis erwartet).
//
// Aufruf (aus dem Repo-Stamm):
//   dart run tools/android_sdk_setup.dart
// Optionen:
//   --sdk-dir <pfad>   Zielverzeichnis (Standard: $RUNNER_TOOL_CACHE/android-sdk,
//                       Fallback $HOME/android-sdk)
//
// Anschließend meldet das Werkzeug das SDK selbst bei Flutter an (flutter config).
//
// Das Werkzeug ist idempotent: Bereits installierte Komponenten (erkennbar an
// ihrer source.properties) werden übersprungen.
//
// Zusätzlich stellt es das SDK am Standardpfad der Werks-Artefaktprüfung
// bereit: `pruefungen/lib.sh` (aapt2_finden) sucht aapt2 ausschließlich
// unter ${ANDROID_HOME:-/usr/local/lib/android/sdk}/build-tools/*/aapt2 –
// nicht im PATH und nicht über den flutter-config-Eintrag. Ohne diesen
// Schritt läuft `flutter build apk --release` zwar durch, aber die
// Deploy-Prüfungen apk/minsdk und apk/icon brechen mit
// „aapt2 nicht gefunden (kein Android-SDK auf dem Runner)“ ab. Das SDK
// wird dafür als Symlink an den Standardpfad verlinkt (mit `sudo -n`,
// weil /usr/local/lib root-owned ist; der Runner-Nutzer hat passwordless
// sudo).
import 'dart:io';

import 'package:archive/archive.dart';

const repoBase = 'https://dl.google.com/android/repository/';

/// Komponenten, die ein `flutter build apk --release` mit Flutter 3.50
/// (compileSdk/targetSdk 36) und AGP 9.x minimal braucht.
const komponenten = <SdkKomponente>[
  SdkKomponente(
    zip: 'commandlinetools-linux-16111833_latest.zip',
    ziel: 'cmdline-tools/latest',
    wurzel: 'cmdline-tools',
    beschreibung: 'Android SDK Command-line Tools (latest)',
  ),
  SdkKomponente(
    zip: 'platform-tools_r37.0.3-linux.zip',
    ziel: 'platform-tools',
    wurzel: 'platform-tools',
    beschreibung: 'Android SDK Platform-Tools',
  ),
  SdkKomponente(
    zip: 'platform-36_r02.zip',
    ziel: 'platforms/android-36',
    wurzel: 'android-36',
    beschreibung: 'Android SDK Platform 36',
  ),
  SdkKomponente(
    zip: 'build-tools_r36_linux.zip',
    wurzel: null, // Wurzelverzeichnis im ZIP wird ermittelt.
    ziel: 'build-tools/36.0.0',
    beschreibung: 'Android SDK Build-Tools 36.0.0',
  ),
];

class SdkKomponente {
  const SdkKomponente({
    required this.zip,
    required this.ziel,
    required this.wurzel,
    required this.beschreibung,
  });

  final String zip;
  final String ziel;
  final String? wurzel;
  final String beschreibung;
}

/// Lizenz-Hashes, die `sdkmanager --licenses` auch akzeptieren würde
/// (offizielle, öffentlich dokumentierte Prüfsummen).
const lizenzen = <String, List<String>>{
  'android-sdk-license': [
    '24333f8a63b6825ea9c5514f83c2829b004d1fee',
    'd56f5187479451eabf01fb78af6dfcb131a6481e',
    'd975f751698a77b662f1254ddbe0e9316c9a4e56',
  ],
  'android-sdk-preview-license': [
    '84831b9409646a918e30573bab4c9c91346d9abd',
  ],
};

Future<void> main(List<String> args) async {
  final sdkDir = _sdkDir(args);
  stdout.writeln('SDK-Ziel: $sdkDir');
  Directory(sdkDir).createSync(recursive: true);
  final downloadDir = Directory('$sdkDir/.downloads')
    ..createSync(recursive: true);

  for (final k in komponenten) {
    await _installiere(k, sdkDir, downloadDir);
  }

  _schreibeLizenzen(sdkDir);
  _exponiereFuerArtefaktPruefungen(sdkDir);
  _flutterKonfigurieren(sdkDir);
  _bericht(sdkDir);
}

/// Meldet das SDK (und das JDK) bei Flutter an, damit kein manueller Schritt nötig ist.
void _flutterKonfigurieren(String sdkDir) {
  final jdkDir = _findeJdk();
  final args = ['config', '--android-sdk', sdkDir, if (jdkDir != null) ...['--jdk-dir', jdkDir]];
  final r = Process.runSync('flutter', args, runInShell: true);
  if (r.exitCode != 0) {
    stderr.writeln('flutter config fehlgeschlagen: ${r.stderr}');
    exit(1);
  }
  stdout.writeln('[ok] Flutter nutzt das SDK unter $sdkDir');
}

String _sdkDir(List<String> args) {
  final i = args.indexOf('--sdk-dir');
  if (i != -1 && i + 1 < args.length) {
    return args[i + 1];
  }
  final toolCache = Platform.environment['RUNNER_TOOL_CACHE'];
  if (toolCache != null && toolCache.isNotEmpty) {
    return '$toolCache/android-sdk';
  }
  return '${Platform.environment['HOME']}/android-sdk';
}

Future<void> _installiere(
  SdkKomponente k,
  String sdkDir,
  Directory downloadDir,
) async {
  final zielPfad = '$sdkDir/${k.ziel}';
  if (File('$zielPfad/source.properties').existsSync()) {
    stdout.writeln('[ok] ${k.beschreibung} bereits vorhanden');
    return;
  }
  final zipFile = File('${downloadDir.path}/${k.zip}');
  if (!zipFile.existsSync() || zipFile.lengthSync() == 0) {
    stdout.writeln('[lade] ${k.zip} …');
    await _lade(repoBase + k.zip, zipFile);
  }
  stdout.writeln('[packe] ${k.zip} -> ${k.ziel}');
  _entpacke(zipFile, zielPfad, k.wurzel);
  stdout.writeln('[fertig] ${k.beschreibung}');
}

Future<void> _lade(String url, File ziel) async {
  Object? letzterFehler;
  for (var versuch = 1; versuch <= 3; versuch++) {
    try {
      final client = HttpClient();
      final req = await client.getUrl(Uri.parse(url));
      final res = await req.close();
      if (res.statusCode != 200) {
        throw HttpException('HTTP ${res.statusCode} für $url');
      }
      final sink = ziel.openWrite();
      var byte = 0;
      var gemeldetMiB = -25;
      await for (final chunk in res) {
        sink.add(chunk);
        byte += chunk.length;
        final mib = byte >> 20;
        if (mib - gemeldetMiB >= 25) {
          gemeldetMiB = mib;
          stdout.writeln('  … $mib MiB');
        }
      }
      await sink.close();
      client.close();
      if (letzterFehler != null) {
        stdout.writeln('  (nach $versuch Versuchen erfolgreich)');
      }
      return;
    } catch (e) {
      letzterFehler = e;
      if (ziel.existsSync()) {
        ziel.deleteSync();
      }
      stdout.writeln('  Versuch $versuch fehlgeschlagen: $e');
      await Future<void>.delayed(Duration(seconds: 3 * versuch));
    }
  }
  throw StateError('Download fehlgeschlagen: $url ($letzterFehler)');
}

void _entpacke(File zip, String zielPfad, String? wurzel) {
  final archive = ZipDecoder().decodeBytes(zip.readAsBytesSync());
  // Wurzelverzeichnis im ZIP ermitteln, falls nicht bekannt.
  String? prefix = wurzel;
  if (prefix == null) {
    final topDirs = archive
        .map((e) => e.name.split('/').first)
        .toSet();
    if (topDirs.length == 1 && !topDirs.first.contains('.')) {
      prefix = topDirs.first;
    }
  }
  final zielDir = Directory(zielPfad);
  if (zielDir.existsSync()) {
    zielDir.deleteSync(recursive: true);
  }
  zielDir.createSync(recursive: true);
  var dateien = 0;
  for (final entry in archive) {
    if (entry.isDirectory) {
      continue;
    }
    var name = entry.name;
    if (prefix != null) {
      if (!name.startsWith('$prefix/')) {
        continue;
      }
      name = name.substring(prefix.length + 1);
    }
    if (name.isEmpty) {
      continue;
    }
    final out = File('$zielPfad/$name')
      ..createSync(recursive: true)
      ..writeAsBytesSync(entry.content);
    dateien++;
    // Ausführungsbits (0x49 = 0o111) aus den ZIP-Metadaten übernehmen.
    if ((entry.unixPermissions & 0x49) != 0) {
      _chmodPlusX(out.path);
    }
  }
  stdout.writeln('  $dateien Dateien entpackt');
}

void _chmodPlusX(String pfad) {
  try {
    final result = Process.runSync('chmod', ['+x', pfad]);
    if (result.exitCode != 0) {
      stderr.writeln('  chmod +x $pfad: ${result.stderr}');
    }
  } catch (e) {
    stderr.writeln('  chmod +x $pfad fehlgeschlagen: $e');
  }
}

void _schreibeLizenzen(String sdkDir) {
  final dir = Directory('$sdkDir/licenses')..createSync(recursive: true);
  lizenzen.forEach((name, hashes) {
    File('${dir.path}/$name').writeAsStringSync('${hashes.join('\n')}\n');
  });
  stdout.writeln('[ok] Lizenzen akzeptiert (${lizenzen.keys.join(', ')})');
}

/// Standard-Suchpfad der Werks-Artefaktprüfung (`aapt2_finden` in
/// pruefungen/lib.sh): `${ANDROID_HOME:-/usr/local/lib/android/sdk}`.
const standardSdkPfad = '/usr/local/lib/android/sdk';

/// Macht aapt2 des SDK für die Werksprüfung auffindbar.
///
/// Die Deploy-Prüfungen apk/minsdk und apk/icon rufen aapt2 über den Pfad
/// `${ANDROID_HOME:-/usr/local/lib/android/sdk}/build-tools/*/aapt2` ab.
/// Sieht der Primary-Pfad kein aapt2, bricht der Deploy-Lauf rot – deshalb
/// beendet ein Misserfolg hier das Werkzeug mit Exit-Code 1.
void _exponiereFuerArtefaktPruefungen(String sdkDir) {
  if (_aapt2UeberPfad(sdkDir) == null) {
    stdout.writeln(
        '[warn] Unter $sdkDir liegt kein aapt2 – Exposition übersprungen');
    return;
  }
  final env = Platform.environment;
  final primaer = _gefuellt(env['ANDROID_HOME']) ?? standardSdkPfad;
  final ziele = <String>{
    primaer,
    if (_gefuellt(env['ANDROID_SDK_ROOT']) != null) env['ANDROID_SDK_ROOT']!,
  }.toList();

  var primaerOk = _exponiere(primaer, sdkDir);
  for (final ziel in ziele) {
    if (ziel == primaer) continue;
    _exponiere(ziel, sdkDir); // Nebenziel: nur best effort.
  }
  if (!primaerOk) {
    stderr.writeln('''
FEHLER: aapt2 ist über $primaer nicht erreichbar.
Die Werksprüfung (apk/minsdk, apk/icon) sucht aapt2 nur unter
\${ANDROID_HOME:-$standardSdkPfad}/build-tools/*/aapt2 und würde rot.
Ursachen siehe Meldungen oben (z. B. kein passwordless sudo).''');
    exit(1);
  }
}

/// Zeigt [ziel] (falls dort noch kein SDK mit aapt2 liegt) auf [sdkDir].
/// Liefert true, wenn aapt2 über [ziel] erreichbar ist.
bool _exponiere(String ziel, String sdkDir) {
  final vorhandenes = _aapt2UeberPfad(ziel);
  if (vorhandenes != null) {
    stdout.writeln('[ok] $ziel enthält bereits aapt2 ($vorhandenes)');
    return true;
  }
  if (FileSystemEntity.typeSync(ziel, followLinks: false) ==
      FileSystemEntityType.directory) {
    stdout.writeln(
        '[warn] $ziel ist ein echtes Verzeichnis ohne aapt2 – unangetastet');
    return false;
  }
  final eltern = File(ziel).parent.path;
  if (!Directory(eltern).existsSync() && !_verzeichnisAnlegen(eltern)) {
    stdout.writeln('[warn] $eltern lässt sich nicht anlegen');
    return false;
  }
  if (!_verlinken(sdkDir, ziel)) {
    stdout.writeln(
        '[warn] $ziel lässt sich nicht auf $sdkDir verlinken');
    return false;
  }
  final aapt2 = _aapt2UeberPfad(ziel);
  if (aapt2 == null) {
    stdout.writeln('[warn] Verlinkung ok, aber kein aapt2 unter $ziel');
    return false;
  }
  stdout.writeln('[ok] $ziel -> $sdkDir (aapt2: $aapt2)');
  return true;
}

/// Höchste aapt2-Version unter `<basis>/build-tools/*/aapt2` oder null
/// (denselben Lookup wie aapt2_finden, inkl. sort -V | tail -1).
String? _aapt2UeberPfad(String basis) {
  final buildTools = Directory('$basis/build-tools');
  if (!buildTools.existsSync()) {
    return null;
  }
  final versionen = <String>[];
  for (final eintrag in buildTools.listSync()) {
    if (eintrag is Directory && File('${eintrag.path}/aapt2').existsSync()) {
      versionen.add(eintrag.path.split(Platform.pathSeparator).last);
    }
  }
  if (versionen.isEmpty) {
    return null;
  }
  versionen.sort(_versionVergleich);
  return '$basis/build-tools/${versionen.last}/aapt2';
}

/// Versionen wie „36.0.0“ und „35.1.0-rc3“ vergleichen (wie sort -V).
int _versionVergleich(String a, String b) {
  List<int> zahlen(String v) => v
      .split(RegExp('[^0-9]'))
      .where((t) => t.isNotEmpty)
      .map(int.parse)
      .toList();
  final ta = zahlen(a);
  final tb = zahlen(b);
  for (var i = 0; i < ta.length && i < tb.length; i++) {
    final d = ta[i].compareTo(tb[i]);
    if (d != 0) {
      return d;
    }
  }
  return ta.length.compareTo(tb.length);
}

bool _verzeichnisAnlegen(String pfad) {
  try {
    Directory(pfad).createSync(recursive: true);
    return true;
  } on FileSystemException {
    return _sudo(['mkdir', '-p', pfad]) != null;
  }
}

/// Legt einen Symlink [link] -> [ziel] an; ohne Schreibrecht im
/// Elternverzeichnis (z. B. /usr/local/lib) über `sudo -n ln -sfn`.
bool _verlinken(String ziel, String link) {
  try {
    if (FileSystemEntity.typeSync(link, followLinks: false) ==
        FileSystemEntityType.link) {
      Link(link).deleteSync();
    }
    Link(link).createSync(ziel);
    return true;
  } on FileSystemException {
    return _sudo(['ln', '-sfn', ziel, link]) != null;
  }
}

/// Führt `sudo -n <args>` aus; null bei Misserfolg (z. B. Passwort nötig).
ProcessResult? _sudo(List<String> args) {
  final ergebnis = Process.runSync('sudo', ['-n', ...args]);
  if (ergebnis.exitCode == 0) {
    return ergebnis;
  }
  stdout.writeln(
      '[info] sudo ${args.join(' ')} fehlgeschlagen (Exit ${ergebnis.exitCode}): '
      '${(ergebnis.stderr as String).trim()}');
  return null;
}

String? _gefuellt(String? wert) =>
    (wert == null || wert.isEmpty) ? null : wert;

void _bericht(String sdkDir) {
  final aapt2 = _aapt2UeberPfad(standardSdkPfad);
  stdout.writeln('''
SDK fertig unter: $sdkDir
aapt2 für die Werksprüfung (apk/minsdk, apk/icon): ${aapt2 ?? 'nicht über $standardSdkPfad erreichbar'}

Flutter ist auf dieses SDK eingestellt. Danach: flutter build apk --release''');
}

String? _findeJdk() {
  const kandidaten = [
    '/usr/lib/jvm/java-21-openjdk-amd64',
    '/usr/lib/jvm/java-17-openjdk-amd64',
    '/usr/lib/jvm/java-17-openjdk',
  ];
  for (final k in kandidaten) {
    if (File('$k/bin/java').existsSync()) {
      return k;
    }
  }
  return null;
}
