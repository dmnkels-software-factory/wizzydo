/// Helfer für die Berechtigungs-Prüfung an Quell-Manifest und Release-APK
/// (AP2 – „INTERNET-Berechtigung für Fehlerberichte“, Spezifikation
/// „Fehlerberichte an Sentry“, Kriterien 4 und 5).
///
/// Geteilt von den Abnahmetests, die den Berechtigungs-Vertrag der App
/// prüfen: `fehlerberichte_ap2_manifest_abnahme_test.dart` (Kriterium 4 und
/// die APK-Hälfte von Kriterium 5) sowie die fortgeschriebenen Offline-Regeln
/// in `icon_abnahme_test.dart` und `sound_abnahme_test.dart` (früher „keine
/// INTERNET-Permission“, jetzt „als einzige Berechtigung INTERNET“).
///
/// Reine Datei- bzw. Artefaktauswertung: kein Netzwerk, kein SDK-Start.
library;

import 'dart:io';

import 'apk_voraussetzung.dart';

/// Die vom Owner freigegebene Berechtigung der Fehlerberichte (Spezifikation
/// „Fehlerberichte an Sentry“, Anforderung 7).
const String internetBerechtigung = 'android.permission.INTERNET';

/// Entfernt XML-Kommentare, damit Beispiele in Kommentaren (etwa Hinweise auf
/// Berechtigungen, die das SDK zur Bauzeit merged) nicht als Deklaration
/// zählen.
String ohneXmlKommentare(String xml) =>
    xml.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');

/// Namen aller Berechtigungen, die ein Quell-Manifest **anfordert**
/// (`<uses-permission>` und die SDK-Varianten `uses-permission-sdk-23` /
/// `uses-permission-sdk-m`), ohne Kommentare. Das ist die Liste, die Android
/// dem Nutzer unter „App-Info → Berechtigungen“ zeigt.
Set<String> quellManifestBerechtigungen(String xml) =>
    RegExp(r'<uses-permission(?:-sdk-[0-9a-z]+)?\s[^>]*?android:name="([^"]+)"')
        .allMatches(ohneXmlKommentare(xml))
        .map((m) => m.group(1)!)
        .toSet();

/// Namen aller Berechtigungen, die ein Quell-Manifest selbst **definiert**
/// (`<permission android:name="…"/>`), ohne Kommentare. Die App definiert
/// keine eigene Berechtigung; eine eigene Definition wäre eine neue.
Set<String> quellManifestDefinierteBerechtigungen(String xml) =>
    RegExp(r'<permission\s[^>]*?android:name="([^"]+)"')
        .allMatches(ohneXmlKommentare(xml))
        .map((m) => m.group(1)!)
        .toSet();

/// Sucht `aapt2` im Android-SDK (neueste build-tools-Version zuerst) – wie
/// `tool/verify_apk.dart`. Ohne SDK oder build-tools: null.
String? findeAapt2() {
  final sdk = findeAndroidSdk();
  if (sdk == null) return null;
  final buildTools = Directory('$sdk/build-tools');
  if (!buildTools.existsSync()) return null;
  final versionen =
      buildTools.listSync().whereType<Directory>().map((d) => d.path).toList()
        ..sort();
  for (final version in versionen.reversed) {
    final kandidat = '$version/aapt2';
    if (File(kandidat).existsSync()) return kandidat;
  }
  return null;
}

/// Berechtigungsliste eines Release-APK, gelesen mit `aapt2 dump badging`
/// (dieselbe Ausgabe, mit der auch der Owner das Artefakt prüft).
class ApkBerechtigungen {
  ApkBerechtigungen({required this.paket, required this.angeforderte});

  /// Paketname (`applicationId`) der App im Artefakt.
  final String paket;

  /// Alle `uses-permission`-Einträge des APK (inkl. `uses-permission-sdk-*`)
  /// in Reihenfolge des Badging, Duplikate entfernt.
  final Set<String> angeforderte;
}

/// Liest die Berechtigungsliste eines APK mit `aapt2 dump badging`.
///
/// Ausgewertet werden die Zeilen `package: name='…'` und
/// `uses-permission: name='…'`. Schlägt das Badging fehl oder fehlt die
/// Paket-Zeile, wird eine [ProcessException] mit der aapt2-Ausgabe geworfen.
Future<ApkBerechtigungen> liesApkBerechtigungen(
  String aapt2,
  String apkPfad,
) async {
  final badging = await Process.run(aapt2, ['dump', 'badging', apkPfad]);
  final ausgabe = '${badging.stdout}';
  if (badging.exitCode != 0) {
    throw ProcessException(
      aapt2,
      ['dump', 'badging', apkPfad],
      'aapt2 dump badging fehlgeschlagen:\n${badging.stderr}',
      badging.exitCode,
    );
  }
  final paket = RegExp(
    r"^package: name='([^']+)'",
    multiLine: true,
  ).firstMatch(ausgabe)?.group(1);
  if (paket == null) {
    throw ProcessException(
      aapt2,
      ['dump', 'badging', apkPfad],
      'Im Badging fehlt die Paket-Zeile (package: name=…). Ausgabe:\n$ausgabe',
    );
  }
  final angeforderte = RegExp(
    r"^uses-permission(?:-sdk-[0-9]+)?:\s*name='([^']+)'",
    multiLine: true,
  ).allMatches(ausgabe).map((m) => m.group(1)!).toSet();
  return ApkBerechtigungen(paket: paket, angeforderte: angeforderte);
}
