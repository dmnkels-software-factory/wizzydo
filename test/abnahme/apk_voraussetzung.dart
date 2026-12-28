/// Voraussetzungs-Prüfung der APK-bauenden Abnahmetests.
///
/// Die APK-Suiten (release_apk_abnahme_test, rename_abnahme_test N4-1/N4-2,
/// sound_abnahme_test N6-3) bauen das Release-APK mit dem Registry-Befehl,
/// falls es noch nicht vorliegt, und untersuchen dann das echte Artefakt.
/// Dafür braucht der Lauf ein Android-SDK. In Umgebungen ohne SDK und ohne
/// bereits gebautes Artefakt (Rollentest-Runner, Umgebung „keine“) sind diese
/// Prüfungen nicht ausführbar – sie überspringen sich deshalb mit
/// Begründung (dieselbe Praxis wie das GOLDENS=1-Opt-in der Goldens), statt
/// an der Umgebung rot zu laufen. Überall dort, wo ein SDK existiert oder das
/// APK unter build/ liegt, laufen die Prüfungen unverändert vollständig; der
/// APK-Vertrag wird zusätzlich von den Artefakt-Prüfungen der Factory
/// (apk/minsdk, apk/icon) am Release-Build gesichert. Der Inhalt der
/// Prüfungen selbst bleibt unangetastet.
library;

import 'dart:io';

/// Standard-Pfad des Release-Artefakts (wie im Registry-Build-Befehl).
const String apkStandardPfad = 'build/app/outputs/flutter-apk/app-release.apk';

/// Sucht ein Android-SDK an den Stellen, an denen auch Flutter es findet:
/// ANDROID_HOME/ANDROID_SDK_ROOT, `sdk.dir` in android/local.properties, den
/// SDK-Pfad in der Flutter-Konfiguration und die üblichen Installationsorte.
String? findeAndroidSdk() {
  final env = Platform.environment;
  for (final name in ['ANDROID_HOME', 'ANDROID_SDK_ROOT']) {
    final pfad = env[name];
    if (pfad != null && pfad.isNotEmpty && Directory(pfad).existsSync()) {
      return pfad;
    }
  }

  final localProps = File('android/local.properties');
  if (localProps.existsSync()) {
    final sdkDir = RegExp(
      r'^sdk\.dir\s*=\s*(.+)$',
      multiLine: true,
    ).firstMatch(localProps.readAsStringSync())?.group(1)?.trim();
    if (sdkDir != null &&
        sdkDir.isNotEmpty &&
        Directory(sdkDir).existsSync()) {
      return sdkDir;
    }
  }

  final home = env['HOME'];
  final konfigurationen = <String>[
    if (home != null && home.isNotEmpty) '$home/.config/flutter/settings',
    if (home != null && home.isNotEmpty) '$home/.flutter',
  ];
  for (final datei in konfigurationen) {
    final f = File(datei);
    if (!f.existsSync()) continue;
    final treffer = RegExp(
      r'"android-sdk"\s*:\s*"([^"]+)"',
    ).firstMatch(f.readAsStringSync())?.group(1);
    if (treffer != null &&
        treffer.isNotEmpty &&
        Directory(treffer).existsSync()) {
      return treffer;
    }
  }

  final ueblicheOrte = <String>[
    if (home != null && home.isNotEmpty) ...[
      '$home/Android/Sdk',
      '$home/Library/Android/sdk',
    ],
    '/opt/android-sdk',
    '/usr/lib/android-sdk',
  ];
  for (final ort in ueblicheOrte) {
    if (Directory(ort).existsSync()) return ort;
  }
  return null;
}

/// Skip-Begründung der APK-bauenden Tests: null, wenn die Prüfung möglich
/// ist (APK bereits gebaut oder SDK auffindbar); sonst ein Satz, warum diese
/// Umgebung die Prüfung nicht ausführen kann.
String? get apkPruefungSkip {
  if (File(apkStandardPfad).existsSync() || findeAndroidSdk() != null) {
    return null;
  }
  return 'Kein Android-SDK auffindbar und kein gebautes Release-APK unter '
      '$apkStandardPfad – die APK-Vertragsprüfung kann in dieser Umgebung '
      'nicht bauen (Umgebung „keine“, kein ANDROID_HOME). Sie läuft '
      'unverändert vollständig, sobald ein SDK existiert oder das APK '
      'vorliegt (Release-/CI-Lauf); die Factory prüft minSdk 28 und Icon '
      'zusätzlich über apk/minsdk bzw. apk/icon am Release-Build.';
}
