import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Akzeptanzkriterium 4 (AP2 – INTERNET-Berechtigung für Fehlerberichte),
/// Quell-Seite: `android/app/src/main/AndroidManifest.xml` deklariert
/// `android.permission.INTERNET`; die zuvor vorhandenen Berechtigungen (keine)
/// sind unverändert, keine weitere kommt hinzu.
///
/// Reine Dateiprüfung ohne Build, ohne SDK, ohne Netzwerk. Die Hälfte am
/// Release-APK (Kriterium 5: gemergtes Manifest) prüft der Owner am Artefakt
/// (Spezifikation, Design 2A).
void main() {
  const manifestPfad = 'android/app/src/main/AndroidManifest.xml';

  late String manifest;

  setUp(() {
    manifest = File(manifestPfad).readAsStringSync();
  });

  group('Quell-Manifest der App (AP2)', () {
    test('deklariert android.permission.INTERNET für die Fehlerberichte', () {
      expect(
        quellManifestBerechtigungen(manifest),
        contains('android.permission.INTERNET'),
        reason: 'Ohne INTERNET kann die Release-App keine Fehlerberichte '
            'senden (Spezifikation „Fehlerberichte an Sentry“, Anforderung 7).',
      );
    });

    test('INTERNET ist die einzige deklarierte Berechtigung – keine weitere '
        'kommt hinzu', () {
      // Vor diesem Paket war das Quell-Manifest berechtigungsfrei; jetzt
      // kommt genau INTERNET dazu (vom Owner freigegeben) und nichts sonst.
      expect(
        quellManifestBerechtigungen(manifest),
        {'android.permission.INTERNET'},
      );
    });

    test('INTERNET steht in genau einem sauberen uses-permission-Element', () {
      final elemente = RegExp(
        r'<uses-permission\s+android:name="android\.permission\.INTERNET"\s*/>',
      ).allMatches(manifest);
      expect(elemente.length, 1);
    });

    test('die App definiert keine eigene <permission> und keine SDK-Varianten '
        '(uses-permission-sdk-*)', () {
      final ohneKommentare = ohneXmlKommentare(manifest);
      expect(ohneKommentare, isNot(contains('<permission')));
      expect(ohneKommentare, isNot(contains('uses-permission-sdk')));
    });

    test('die übrigen Manifest-Angaben sind unverändert (Label, Icon, '
        'Portrait-Lock, minSdk nur im Gradle-DSL)', () {
      // Ohne Kommentare: Der minSdk-Hinweis im Manifest nennt <uses-sdk>
      // als Text, deklariert es aber nicht (seit AGP 9 Build-Fehler).
      final ohneKommentare = ohneXmlKommentare(manifest);
      expect(ohneKommentare, contains('android:label="Wizzydo"'));
      expect(ohneKommentare, contains('android:icon="@mipmap/ic_launcher"'));
      expect(
        ohneKommentare,
        contains('android:roundIcon="@mipmap/ic_launcher_round"'),
      );
      expect(
        ohneKommentare,
        contains('android:screenOrientation="portrait"'),
      );
      expect(ohneKommentare, isNot(contains('<uses-sdk')));
    });
  });

  group('Auswertung quellManifestBerechtigungen', () {
    test('liest alle uses-permission-Elemente, auch mit Zusatzattributen', () {
      const xml = '<manifest>\n'
          '  <uses-permission android:name="android.permission.INTERNET"/>\n'
          '  <uses-permission\n'
          '      android:name="android.permission.CAMERA"\n'
          '      android:maxSdkVersion="28"/>\n'
          '</manifest>';
      expect(quellManifestBerechtigungen(xml), {
        'android.permission.INTERNET',
        'android.permission.CAMERA',
      });
    });

    test('XML-Kommentare zählen nicht als Deklaration', () {
      const xml = '<manifest>\n'
          '  <!-- Beispiel: <uses-permission android:name="X"/> -->\n'
          '  <uses-permission android:name="android.permission.INTERNET"/>\n'
          '</manifest>';
      expect(quellManifestBerechtigungen(xml), {
        'android.permission.INTERNET',
      });
    });

    test('ein Manifest ohne Berechtigungen liefert eine leere Menge', () {
      expect(quellManifestBerechtigungen('<manifest/>'), isEmpty);
    });
  });
}

/// Entfernt XML-Kommentare, damit Beispiele in Kommentaren (z. B. Hinweise
/// auf Berechtigungen, die das SDK zur Bauzeit merged) nicht als Deklaration
/// zählen.
String ohneXmlKommentare(String xml) => xml.replaceAll(
  RegExp(r'<!--.*?-->', dotAll: true),
  '',
);

/// Namen aller im Quell-Manifest deklarierten Berechtigungen: `uses-permission`
/// und die SDK-Varianten `uses-permission-sdk-23`/`-sdk-m`.
Set<String> quellManifestBerechtigungen(String xml) => RegExp(
  r'<uses-permission(?:-sdk-[0-9a-z]+)?\s[^>]*?android:name="([^"]+)"',
).allMatches(ohneXmlKommentare(xml)).map((m) => m.group(1)!).toSet();
