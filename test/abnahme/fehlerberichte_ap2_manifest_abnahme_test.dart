import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'apk_voraussetzung.dart';
import 'manifest_helfer.dart';

/// Abnahme AP2 – „INTERNET-Berechtigung für Fehlerberichte“ (Spezifikation
/// „Fehlerberichte an Sentry“, PR #34). Kriterien dieses Pakets:
///
/// 4. „Die AndroidManifest.xml der App enthält android.permission.INTERNET;
///    die zuvor vorhandenen Berechtigungen sind unverändert, keine weitere
///    kommt hinzu (Automatischer Teil; der Test liest die Manifest-Datei und
///    vergleicht die Berechtigungsliste).“ [test]
/// 5. „Das Release-APK enthält die Berechtigung INTERNET und keine weiteren
///    neuen Berechtigungen.“ [manuell – Prüfung am Artefakt durch den Owner,
///    Design 2A; die Gruppe FB-AP2-5 liest dieselbe Liste zusätzlich
///    automatisch am Release-APK, wo das Artefakt und ein Android-SDK liegen.]
///
/// Das APK wird nirgends gebaut: Der Vorbau der Factory stellt es bereit
/// (Erkenntnis „test-baut-release-apk-im-testlauf“ – ein Bau im Testlauf
/// lief schon ins Zeitlimit); fehlt es, überspringt sich FB-AP2-5 mit
/// Begründung, wie apk_icon_paket_abnahme_test.dart.
///
/// Was ein Nutzer davon erlebt: Beim Installieren liest Android das Manifest
/// und zeigt unter „App-Info → Berechtigungen“, was die App darf. Vor diesem
/// Paket durfte die App nichts (berechtigungsfreies Manifest); jetzt kommt
/// genau INTERNET dazu – für die Absturz- und Fehlerberichte an Sentry, vom
/// Owner freigegeben (1A) – und nichts sonst: kein Standort, keine Kamera,
/// kein Mikrofon, keine Kontakte, keine Geräte-IDs. Die App selbst lädt
/// weiterhin nichts aus dem Netz; Icon, Audio, Motive und Sticker liegen im
/// APK.
///
/// Die App-interne Berechtigung `<Paket>.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`
/// im Release-APK ist AndroidX (androidx.core, Teil des Flutter-Gerüsts, in
/// jedem früheren Release-APK vorhanden), app-intern mit
/// protectionLevel=signature – kein Nutzerrecht und nicht von Sentry; sie
/// gilt als „zuvor vorhanden“, nicht als neu.
void main() {
  const manifestPfad = 'android/app/src/main/AndroidManifest.xml';
  const internet = internetBerechtigung;

  // ---- Kriterium 4: Berechtigungsliste der AndroidManifest.xml -----------

  group('FB-AP2-4: Berechtigungsliste der AndroidManifest.xml der App', () {
    late String manifest;

    setUp(() {
      manifest = File(manifestPfad).readAsStringSync();
    });

    test('„Installation“: Android liest beim Installieren die Berechtigungsliste '
        '– sie enthält android.permission.INTERNET (die App darf Absturz- und '
        'Fehlerberichte senden)', () {
      expect(
        File(manifestPfad).existsSync(),
        isTrue,
        reason: 'Das Haupt-Manifest der App fehlt: $manifestPfad',
      );
      expect(
        quellManifestBerechtigungen(manifest),
        contains(internet),
        reason:
            'Ohne INTERNET kann die Release-App keine Fehlerberichte '
            'senden (Spezifikation „Fehlerberichte an Sentry“, Anforderung 7).',
      );
    });

    test('„App-Info → Berechtigungen“: zuvor keine Berechtigung, jetzt genau '
        'INTERNET – die zuvor vorhandenen sind unverändert, keine weitere kommt '
        'hinzu', () {
      // Vor diesem Paket war das Quell-Manifest berechtigungsfrei (alle
      // früheren Offline-Abnahmen prüften „keine Berechtigung“). Jetzt
      // kommt genau INTERNET dazu (vom Owner freigegeben) und nichts sonst.
      expect(
        quellManifestBerechtigungen(manifest),
        {internet},
        reason:
            'Im Quell-Manifest darf nur android.permission.INTERNET '
            'stehen (Fehlerberichte) – keine weiteren Berechtigungen.',
      );
      // Die App definiert auch keine eigene Berechtigung und nutzt keine
      // SDK-Varianten (uses-permission-sdk-23/-sdk-m) als Nebenweg.
      expect(quellManifestDefinierteBerechtigungen(manifest), isEmpty);
      final ohneKommentare = ohneXmlKommentare(manifest);
      expect(
        ohneKommentare,
        isNot(contains('uses-permission-sdk')),
        reason: 'SDK-Varianten von uses-permission sind nicht vereinbart.',
      );
      expect(
        ohneKommentare,
        isNot(contains('<permission')),
        reason: 'Die App definiert keine eigene Berechtigung.',
      );
    });

    test('INTERNET steht genau einmal als sauberes uses-permission-Element – '
        'kein Duplikat, kein Kommentar als Schein-Deklaration', () {
      final ohneKommentare = ohneXmlKommentare(manifest);
      expect(
        RegExp(
          r'<uses-permission\s+android:name="android\.permission\.INTERNET"\s*/>',
        ).allMatches(ohneKommentare).length,
        1,
      );
      expect(
        RegExp(r'uses-permission').allMatches(ohneKommentare).length,
        1,
        reason: 'Genau ein uses-permission-Element im gesamten Manifest.',
      );
    });

    test(
      'Kein zweites Manifest der App schmuggelt eine Berechtigung ein: alle '
      'Manifest-Quellen unter android/app/src/ fordern höchstens INTERNET an '
      '(debug/profile: unverändert das Flutter-Template) und definieren keine',
      () {
        final dateien = Directory('android/app/src')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('AndroidManifest.xml'))
            .toList();
        expect(
          dateien.map((f) => f.path),
          containsAll(<String>[
            manifestPfad,
            'android/app/src/debug/AndroidManifest.xml',
            'android/app/src/profile/AndroidManifest.xml',
          ]),
          reason: 'Die Manifest-Dateien der App müssen auffindbar sein.',
        );
        for (final datei in dateien) {
          final xml = datei.readAsStringSync();
          expect(quellManifestBerechtigungen(xml), {
            internet,
          }, reason: '${datei.path}: nur android.permission.INTERNET erlaubt.');
          expect(
            quellManifestDefinierteBerechtigungen(xml),
            isEmpty,
            reason: '${datei.path}: keine eigene Berechtigung.',
          );
        }
      },
    );

    test(
      'Die übrigen Angaben des Haupt-Manifests sind unverändert (Label, Icon, '
      'Portrait, minSdk nur im Gradle-DSL, PROCESS_TEXT-Queries)',
      () {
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
        expect(
          ohneKommentare,
          contains('android.intent.action.PROCESS_TEXT'),
          reason: 'Die PROCESS_TEXT-Queries des Flutter-Templates bleiben.',
        );
      },
    );
  });

  // ---- Kriterium 5, APK-Hälfte: Berechtigungsliste des Release-APK -------

  group('FB-AP2-5: Berechtigungsliste des echten Release-APK', () {
    test(
      '„App installieren“: Das Release-APK fordert INTERNET an und sonst '
      'nichts Neues – als einzige weitere Berechtigung die app-interne '
      'AndroidX-Berechtigung, die schon vorher in jedem Release-APK stand',
      () async {
        // Das APK wird nicht gebaut: Der Vorbau der Factory stellt es bereit;
        // fehlt es, überspringt sich der Test mit Begründung (kein eigener
        // Bau im Testlauf – Erkenntnis „test-baut-release-apk-im-testlauf“,
        // Praxis wie apk_icon_paket_abnahme_test.dart).
        final apk = File(apkStandardPfad);
        if (!apk.existsSync()) {
          markTestSkipped(
            'Kein Release-APK unter $apkStandardPfad – dieser Test baut nicht; '
            'der Vorbau der Factory stellt das Artefakt. Die Liste am fertigen '
            'APK prüft zusätzlich der Owner (Kriterium 5, [manuell]).',
          );
          return;
        }
        final aapt2 = findeAapt2();
        if (aapt2 == null) {
          markTestSkipped(
            'Kein aapt2 im Android-SDK (build-tools) – die Berechtigungsliste '
            'des Release-APK ist ohne SDK nicht lesbar.',
          );
          return;
        }

        // Die Liste, die auch der Owner am Artefakt liest (aapt2 dump badging).
        final berechtigungen = await liesApkBerechtigungen(aapt2, apk.path);
        final angeforderte = berechtigungen.angeforderte;

        // INTERNET ist drin …
        expect(
          angeforderte,
          contains(internet),
          reason:
              'Das Release-APK muss android.permission.INTERNET anfordern '
              '(Spezifikation „Fehlerberichte an Sentry“, Kriterium 5). '
              'Gefunden: $angeforderte',
        );

        // … und sonst nichts Neues: keine einzige weitere Android-Berechtigung
        // (kein Standort, Kamera, Mikrofon, Kontakte, Geräte-IDs, …) …
        final androidBerechtigungen = angeforderte
            .where((p) => p.startsWith('android.permission.'))
            .toSet();
        expect(
          androidBerechtigungen,
          {internet},
          reason:
              'Außer INTERNET darf das Release-APK keine Android-'
              'Berechtigung anfordern. Gefunden: $angeforderte',
        );

        // … und als einzige app-interne Berechtigung die von AndroidX
        // (androidx.core über das Flutter-Gerüst, protectionLevel=signature,
        // in jedem früheren Release-APK vorhanden – nicht von Sentry).
        expect(
          angeforderte,
          {
            internet,
            '${berechtigungen.paket}.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION',
          },
          reason:
              'Das Release-APK enthält eine neue Berechtigung. '
              'Gefunden: $angeforderte',
        );
      },
    );
  });
}
