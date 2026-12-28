import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../tool/apk_zip.dart';

/// Quell-Vertrag und Unit-Tests für das Bau-Schritt-Werkzeug
/// `tool/verify_apk.dart` / `tool/apk_zip.dart` (apk/icon, minSdk, Rename,
/// Sound-Dateien, Offline-Assets, Signatur, Größenbudget).
///
/// Seit AP10 prüft `flutter test` nie mehr das Release-APK selbst (kein
/// APK-Bau und kein Öffnen von `app-release.apk` im Testlauf): Die eigentliche
/// Artefakt-Prüfung läuft im Bau-Schritt (`apk/minsdk`, `apk/icon` und
/// `dart run tool/verify_apk.dart`), während dieser Test die Bausteine von
/// `tool/apk_zip.dart` schnell und deterministisch an synthetischen ZIP-/AXML-
/// Daten im Speicher absichert.
void main() {
  group('Quell-Vertrag: Icon-Pfade im Release-APK bleiben Originalpfade', () {
    test(
      'android/gradle.properties schaltet die Ressourcen-Optimierung ab '
      '(android.enableResourceOptimizations=false)',
      () {
        final inhalt = File('android/gradle.properties').readAsStringSync();
        expect(
          RegExp(
            r'^android\.enableResourceOptimizations\s*=\s*false\s*$',
            multiLine: true,
          ).hasMatch(inhalt),
          isTrue,
          reason:
              'Ohne diese Zeile kürzt aapt2 optimize die Ressourcenpfade im '
              'Release-APK auf Hash-Namen (res/BW.xml) – die Deploy-Prüfung '
              'apk/icon fand die Icon-Datei dann nicht im Paket.',
        );
        expect(
          RegExp(
            r'^android\.enableResourceOptimizations\s*=\s*true\s*$',
            multiLine: true,
          ).hasMatch(inhalt),
          isFalse,
          reason:
              'Die Optimierung darf nicht an anderer Stelle eingeschaltet sein.',
        );
      },
    );

    test(
      'Das Adaptive-Icon liegt unter seinem Originalpfad im Quell-Baum, '
      'das Manifest verweist darauf – so heißt es künftig auch im APK',
      () {
        const res = 'android/app/src/main/res';
        const dateien = [
          'mipmap-anydpi-v26/ic_launcher.xml',
          'mipmap-anydpi-v26/ic_launcher_round.xml',
          'mipmap-xxxhdpi/ic_launcher.png',
          'mipmap-xxxhdpi/ic_launcher_foreground.png',
        ];
        for (final d in dateien) {
          expect(File('$res/$d').existsSync(), isTrue, reason: d);
          expect(
            istKonventionellerIconPfad('res/$d'),
            isTrue,
            reason: 'res/$d gilt nicht als konventioneller Icon-Pfad',
          );
        }
        final manifest =
            File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
        expect(manifest, contains('android:icon="@mipmap/ic_launcher"'));
      },
    );

    test(
      'tool/verify_apk.dart nutzt pruefeApkArtefakt mit --require-arm32 ohne '
      'Abhängigkeit auf test/abnahme/',
      () {
        final werkzeug = File('tool/verify_apk.dart').readAsStringSync();
        expect(werkzeug, contains('pruefeApkArtefakt('));
        expect(werkzeug, contains('--require-arm32'));
        expect(werkzeug, contains('zielGeraeteAbis'));
        expect(werkzeug, isNot(contains('test/abnahme')));
      },
    );
  });

  group('Werkzeug apk_zip: Badging-Auswertung', () {
    test(
      'liefert alle Icon-Pfade aus application-icon-Zeilen und der '
      'application-Zeile, in Reihenfolge, ohne Duplikate',
      () {
        const badging = '''
package: name='de.wizzydo.prototype' versionCode='1' versionName='1.5.0'
minSdkVersion:'28'
application-label:'Wizzydo'
application-icon-160:'res/mipmap-anydpi-v26/ic_launcher.xml'
application-icon-240:'res/mipmap-anydpi-v26/ic_launcher.xml'
application-icon-65534:'res/mipmap-anydpi-v26/ic_launcher.xml'
application: label='Wizzydo' icon='res/mipmap-anydpi-v26/ic_launcher.xml'
launchable-activity: name='de.lernolino.lernolino.MainActivity'  label='' icon=''
native-code: 'arm64-v8a'
''';
        expect(iconPfadeAusBadging(badging), [
          'res/mipmap-anydpi-v26/ic_launcher.xml',
        ]);
        expect(iconDichtenAusBadging(badging), {'160', '240', '65534'});
        expect(minSdkAusBadging(badging), '28');
        expect(nativeCodesAusBadging(badging), {'arm64-v8a'});
      },
    );

    test('nativeCodesAusBadging liest Einzel- und Dual-ABI-Zeilen (AP12)', () {
      expect(
        nativeCodesAusBadging("native-code: 'arm64-v8a' 'armeabi-v7a'\n"),
        {'arm64-v8a', 'armeabi-v7a'},
      );
      expect(
        nativeCodesAusBadging("package: name='de.wizzydo.prototype'\n"),
        isEmpty,
      );
    });

    test('minSdkAusBadging versteht sdkVersion und minSdkVersion', () {
      expect(minSdkAusBadging("sdkVersion:'28'\n"), '28');
      expect(minSdkAusBadging("minSdkVersion:'28'\n"), '28');
      expect(minSdkAusBadging("package: name='x'\n"), isNull);
    });

    test(
      'Standard-Badging mit PNGs je Dichte liefert jeden Pfad genau einmal',
      () {
        const badging = '''
application-icon-120:'res/mipmap-mdpi/ic_launcher.png'
application-icon-160:'res/mipmap-mdpi/ic_launcher.png'
application-icon-240:'res/mipmap-hdpi/ic_launcher.png'
application-icon-65534:'res/mipmap-anydpi-v26/ic_launcher.xml'
application: label='Wizzydo' icon='res/mipmap-anydpi-v26/ic_launcher.xml'
launchable-activity: name='x'  label='' icon=''
''';
        expect(iconPfadeAusBadging(badging), [
          'res/mipmap-mdpi/ic_launcher.png',
          'res/mipmap-hdpi/ic_launcher.png',
          'res/mipmap-anydpi-v26/ic_launcher.xml',
        ]);
      },
    );

    test('leeres Badging ohne Icon liefert keine Pfade', () {
      expect(
        iconPfadeAusBadging("package: name=x\nminSdkVersion:'28'\n"),
        isEmpty,
      );
    });

    test('erkennt gekürzte Hash-Pfade als nicht konventionell', () {
      expect(istKonventionellerIconPfad('res/BW.xml'), isFalse);
      expect(istKonventionellerIconPfad('res/9w.png'), isFalse);
      expect(istGekuerzterRessourcenPfad('res/BW.xml'), isTrue);
      expect(istGekuerzterRessourcenPfad('res/mipmap-mdpi/ic_launcher.png'),
          isFalse);
      expect(
        istKonventionellerIconPfad('res/mipmap-mdpi/ic_launcher.png'),
        isTrue,
      );
      expect(
        istKonventionellerIconPfad('res/mipmap-anydpi-v26/ic_launcher.xml'),
        isTrue,
      );
    });
  });

  group('Werkzeug apk_zip: ZIP-, AXML- und Artefakt-Prüfung (synthetisch)', () {
    test('wirft bei Daten ohne End-of-Central-Directory', () {
      expect(() => ApkZip.von(Uint8List(100)), throwsStateError);
    });

    test('liest STORED- und Deflate-Einträge sowie den APK Signing Block', () {
      final bytes = _baueTestZip(
        <String, (Uint8List, bool)>{
          'hallo.txt': (Uint8List.fromList('Hallo Wizzydo'.codeUnits), false),
          'komprimiert.txt': (
            Uint8List.fromList('Deflate-Inhalt'.codeUnits),
            true,
          ),
        },
        signiert: true,
      );
      final zip = ApkZip.von(bytes);
      expect(zip.namen, ['hallo.txt', 'komprimiert.txt']);
      expect(String.fromCharCodes(zip.inhalt('hallo.txt')!), 'Hallo Wizzydo');
      expect(
        String.fromCharCodes(zip.inhalt('komprimiert.txt')!),
        'Deflate-Inhalt',
      );
      expect(zip.kompressionsMethode('hallo.txt'), 0);
      expect(zip.kompressionsMethode('komprimiert.txt'), 8);
      expect(zip.unkomprimierteGroesse('hallo.txt'), 'Hallo Wizzydo'.length);
      expect(
        zip.unkomprimierteGroesse('komprimiert.txt'),
        'Deflate-Inhalt'.length,
      );
      expect(zip.komprimierteGroesse('komprimiert.txt'), isNotNull);
      expect(zip.istSigniert, isTrue);
      expect(zip.istUnsigniert, isFalse);

      final unsigniert = ApkZip.von(
        _baueTestZip(
          <String, (Uint8List, bool)>{
            'a.txt': (Uint8List.fromList('x'.codeUnits), false),
          },
          signiert: false,
        ),
      );
      expect(unsigniert.istSigniert, isFalse);
      expect(unsigniert.istUnsigniert, isTrue);
      expect(unsigniert.signaturDateien, isEmpty);

      // v1/JAR-Signaturdateien unter META-INF zählen als Signatur (AK4,
      // Issue #84: keine Signaturdateien unter META-INF).
      final v1 = ApkZip.von(
        _baueTestZip(
          <String, (Uint8List, bool)>{
            'a.txt': (Uint8List.fromList('x'.codeUnits), false),
            'META-INF/CERT.SF': (Uint8List.fromList('sf'.codeUnits), false),
            'META-INF/CERT.RSA': (Uint8List.fromList('rsa'.codeUnits), false),
            'META-INF/services/l0': (
              Uint8List.fromList('l0'.codeUnits),
              false,
            ),
          },
          signiert: false,
        ),
      );
      expect(v1.istSigniert, isFalse);
      expect(v1.signaturDateien, ['META-INF/CERT.RSA', 'META-INF/CERT.SF']);
      expect(v1.istUnsigniert, isFalse);
    });

    test('AxmlLeser liest minSdk, label und package aus binärem Manifest', () {
      final axml = _baueTestAxml(
        minSdk: 28,
        label: 'Wizzydo',
        paket: 'de.wizzydo.prototype',
        version: '1.5.0',
      );
      expect(AxmlLeser.minSdk(axml), 28);
      expect(AxmlLeser.stringAttribut(axml, 'application', 'label'), 'Wizzydo');
      expect(
        AxmlLeser.stringAttribut(axml, 'manifest', 'package'),
        'de.wizzydo.prototype',
      );
      expect(AxmlLeser.enthaeltText(axml, '1.5.0'), isTrue);
      expect(
        AxmlLeser.enthaeltText(axml, 'android.permission.INTERNET'),
        isTrue,
      );
      expect(
        AxmlLeser.enthaeltText(axml, 'android.intent.action.TTS_SERVICE'),
        isTrue,
      );
    });

    test('pruefeApkArtefakt besteht für ein vollständiges synthetisches APK',
        () {
      final apk = _baueVollstaendigesTestApk();
      final ergebnis = pruefeApkArtefakt(
        apk,
        erwarteteVersion: '1.5.0',
        badgingAusgabe: _gueltigesBadging,
      );
      expect(
        ergebnis.ok,
        isTrue,
        reason: 'Unerwartete Fehler: ${ergebnis.fehler}',
      );
    });

    test('pruefeApkArtefakt meldet fehlendes Sound-Asset, altes Label/Paket, '
        'falsche minSdk und gekürzten Icon-Pfad', () {
      final ohneSound = pruefeApkArtefakt(
        _baueVollstaendigesTestApk(
          entfernen: {'assets/flutter_assets/assets/audio/snap.wav'},
        ),
        erwarteteVersion: '1.5.0',
      );
      expect(ohneSound.ok, isFalse);
      expect(
        ohneSound.fehler.any((f) => f.contains('snap.wav')),
        isTrue,
      );

      final altesLabel = pruefeApkArtefakt(
        _baueVollstaendigesTestApk(label: 'Lernolino'),
        erwarteteVersion: '1.5.0',
      );
      expect(altesLabel.ok, isFalse);
      expect(
        altesLabel.fehler.any((f) => f.contains('Lernolino')),
        isTrue,
      );

      final altesPaket = pruefeApkArtefakt(
        _baueVollstaendigesTestApk(paket: 'de.lernolino.prototype'),
        erwarteteVersion: '1.5.0',
      );
      expect(altesPaket.ok, isFalse);
      expect(
        altesPaket.fehler.any((f) => f.contains('de.lernolino.prototype')),
        isTrue,
      );

      final falscheSdk = pruefeApkArtefakt(
        _baueVollstaendigesTestApk(minSdk: 24),
        erwarteteVersion: '1.5.0',
      );
      expect(falscheSdk.ok, isFalse);
      expect(falscheSdk.fehler.any((f) => f.contains('minSdk')), isTrue);

      final hashPfad = pruefeApkArtefakt(
        _baueVollstaendigesTestApk(
          extraDateien: {'res/BW.xml': Uint8List(4)},
        ),
        erwarteteVersion: '1.5.0',
      );
      expect(hashPfad.ok, isFalse);
      expect(hashPfad.fehler.any((f) => f.contains('res/BW.xml')), isTrue);
    });

    test('Signaturzustand (Issue #84): unsigniert besteht und wird gemeldet, '
        'eine Signatur ist keine Abweichung der Artefakt-Prüfung', () {
      // Das Bau-Artefakt ist seit Issue #84 unsigniert – die Factory signiert
      // bei der Auslieferung. Uns signiert ist der erwartete Zustand.
      final unsigniert = pruefeApkArtefakt(
        _baueVollstaendigesTestApk(signiert: false),
        erwarteteVersion: '1.5.0',
      );
      expect(unsigniert.ok, isTrue, reason: '${unsigniert.fehler}');
      expect(
        unsigniert.meldungen.any((m) => m.contains('Signatur: unsigniert')),
        isTrue,
        reason: '${unsigniert.meldungen}',
      );
      // Ein signiertes APK (älterer Bau) besteht weiterhin, die Signatur wird
      // als Abweichung vom erwarteten Zustand gemeldet.
      final signiert = pruefeApkArtefakt(
        _baueVollstaendigesTestApk(signiert: true),
        erwarteteVersion: '1.5.0',
      );
      expect(signiert.ok, isTrue, reason: '${signiert.fehler}');
      expect(
        signiert.meldungen.any(
          (m) => m.contains('Signatur: APK trägt eine Signatur'),
        ),
        isTrue,
        reason: '${signiert.meldungen}',
      );
    });

    test(
      'AP12: Dual-ABI-APK (arm64-v8a + armeabi-v7a) mit symmetrischen '
      'nativen Bibliotheken besteht mit zielGeraeteAbis und Badging',
      () {
        const libs = <String>[
          'libapp.so',
          'libdartjni.so',
          'libflutter.so',
          'libsentry-android.so',
          'libsentry.so',
          'libsqlite3.so',
        ];
        final extra = <String, Uint8List>{
          for (final lib in libs) 'lib/arm64-v8a/$lib': Uint8List(8),
          for (final lib in libs) 'lib/armeabi-v7a/$lib': Uint8List(8),
        };
        final apk = _baueVollstaendigesTestApk(extraDateien: extra);
        final zip = ApkZip.von(apk);
        expect(zip.nativeBibliothekenJeAbi.keys.toSet(), zielGeraeteAbis);
        expect(zip.nativeBibliothekenJeAbi[abiArm32], libs.toSet());

        final ergebnis = pruefeApkArtefakt(
          apk,
          erwarteteVersion: '1.5.0',
          badgingAusgabe: '$_gueltigesBadging'
              "native-code: 'arm64-v8a' 'armeabi-v7a'\n",
          erforderlicheAbis: zielGeraeteAbis,
        );
        expect(
          ergebnis.ok,
          isTrue,
          reason: 'Unerwartete Fehler: ${ergebnis.fehler}',
        );
        expect(
          ergebnis.meldungen.any(
            (m) => m.contains('arm64-v8a') && m.contains('armeabi-v7a'),
          ),
          isTrue,
        );
      },
    );

    test(
      'AP12: meldet fehlendes armeabi-v7a bei erforderlicheAbis: zielGeraeteAbis',
      () {
        final arm64Nur = pruefeApkArtefakt(
          _baueVollstaendigesTestApk(),
          erwarteteVersion: '1.5.0',
          badgingAusgabe: "$_gueltigesBadging"
              "native-code: 'arm64-v8a'\n",
          erforderlicheAbis: zielGeraeteAbis,
        );
        expect(arm64Nur.ok, isFalse);
        expect(
          arm64Nur.fehler.any(
            (f) => f.contains('Erforderliche ABI fehlt im APK: lib/armeabi-v7a/'),
          ),
          isTrue,
        );
        expect(
          arm64Nur.fehler.any(
            (f) => f.contains('aapt2-Badging nennt ABI „armeabi-v7a“ nicht'),
          ),
          isTrue,
        );
      },
    );

    test(
      'AP12: fängt verwaiste Teil-ABIs (Plugin-.so ohne libflutter.so) und '
      'asymmetrische Plugin-Bibliotheken zuverlässig ab',
      () {
        // Halbe 32-Bit-ABI (nur libsentry.so, ohne libflutter.so/libapp.so):
        // würde auf 32-Bit-Fire-OS-7 installieren und beim Start abstürzen.
        final halbArm32 = pruefeApkArtefakt(
          _baueVollstaendigesTestApk(
            extraDateien: {'lib/armeabi-v7a/libsentry.so': Uint8List(4)},
          ),
          erwarteteVersion: '1.5.0',
        );
        expect(halbArm32.ok, isFalse);
        expect(
          halbArm32.fehler.any((f) => f.contains('Unvollständige ABI lib/armeabi-v7a/')),
          isTrue,
        );

        // Halbe x86_64-ABI (verwaistes libdartjni.so).
        final halbX64 = pruefeApkArtefakt(
          _baueVollstaendigesTestApk(
            extraDateien: {'lib/x86_64/libdartjni.so': Uint8List(4)},
          ),
          erwarteteVersion: '1.5.0',
        );
        expect(halbX64.ok, isFalse);
        expect(
          halbX64.fehler.any((f) => f.contains('Unvollständige ABI lib/x86_64/')),
          isTrue,
        );

        // Asymmetrie: libsqlite3.so liegt in arm64-v8a, fehlt in armeabi-v7a.
        final asymmetrisch = pruefeApkArtefakt(
          _baueVollstaendigesTestApk(
            extraDateien: {
              'lib/arm64-v8a/libsqlite3.so': Uint8List(4),
              'lib/armeabi-v7a/libapp.so': Uint8List(4),
              'lib/armeabi-v7a/libflutter.so': Uint8List(4),
            },
          ),
          erwarteteVersion: '1.5.0',
          erforderlicheAbis: zielGeraeteAbis,
        );
        expect(asymmetrisch.ok, isFalse);
        expect(
          asymmetrisch.fehler.any(
            (f) => f.contains('lib/armeabi-v7a/') && f.contains('libsqlite3.so'),
          ),
          isTrue,
        );
      },
    );
  });
}

const String _gueltigesBadging = '''
package: name='de.wizzydo.prototype' versionCode='1' versionName='1.5.0'
minSdkVersion:'28'
application-label:'Wizzydo'
application-icon-160:'res/mipmap-anydpi-v26/ic_launcher.xml'
application-icon-240:'res/mipmap-anydpi-v26/ic_launcher.xml'
application-icon-320:'res/mipmap-anydpi-v26/ic_launcher.xml'
application-icon-480:'res/mipmap-anydpi-v26/ic_launcher.xml'
application-icon-640:'res/mipmap-anydpi-v26/ic_launcher.xml'
application-icon-65534:'res/mipmap-anydpi-v26/ic_launcher.xml'
application: label='Wizzydo' icon='res/mipmap-anydpi-v26/ic_launcher.xml'
''';

Uint8List _baueVollstaendigesTestApk({
  int minSdk = 28,
  String label = 'Wizzydo',
  String paket = 'de.wizzydo.prototype',
  String version = '1.5.0',
  bool signiert = true,
  Set<String> entfernen = const <String>{},
  Map<String, Uint8List> extraDateien = const <String, Uint8List>{},
}) {
  final eintraege = <String, (Uint8List, bool)>{
    'AndroidManifest.xml': (
      _baueTestAxml(
        minSdk: minSdk,
        label: label,
        paket: paket,
        version: version,
      ),
      false,
    ),
    'res/mipmap-anydpi-v26/ic_launcher.xml': (Uint8List(4), false),
    'res/mipmap-anydpi-v26/ic_launcher_round.xml': (Uint8List(4), false),
    'lib/arm64-v8a/libapp.so': (Uint8List(4), false),
    'lib/arm64-v8a/libflutter.so': (Uint8List(4), false),
    for (final audio in erwarteteAudioAssets)
      'assets/flutter_assets/$audio': (Uint8List(4), false),
    for (var i = 1; i <= 15; i++)
      'assets/flutter_assets/assets/motives/motive_$i.png': (
        Uint8List(4),
        false,
      ),
    for (var i = 1; i <= 5; i++)
      'assets/flutter_assets/assets/stickers/sticker_$i.png': (
        Uint8List(4),
        false,
      ),
  };
  const dichten = <(String, int, int)>[
    ('mdpi', 48, 108),
    ('hdpi', 72, 162),
    ('xhdpi', 96, 216),
    ('xxhdpi', 144, 324),
    ('xxxhdpi', 192, 432),
  ];
  for (final (dichte, legacy, layer) in dichten) {
    eintraege['res/mipmap-$dichte/ic_launcher.png'] = (
      _minimalesPng(legacy, legacy),
      false,
    );
    eintraege['res/mipmap-$dichte/ic_launcher_round.png'] = (
      _minimalesPng(legacy, legacy),
      false,
    );
    eintraege['res/mipmap-$dichte/ic_launcher_foreground.png'] = (
      _minimalesPng(layer, layer),
      false,
    );
  }
  for (final entry in extraDateien.entries) {
    eintraege[entry.key] = (entry.value, false);
  }
  for (final name in entfernen) {
    eintraege.remove(name);
  }
  return _baueTestZip(eintraege, signiert: signiert);
}

Uint8List _minimalesPng(int breite, int hoehe) {
  final out = BytesBuilder()
    ..add(const <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
    ..add(const <int>[0, 0, 0, 13])
    ..add('IHDR'.codeUnits);
  final dim = ByteData(8)
    ..setUint32(0, breite)
    ..setUint32(4, hoehe);
  out.add(dim.buffer.asUint8List());
  return out.toBytes();
}

/// Baut ein minimales gültiges ZIP-Archiv im Speicher (STORED oder Deflate,
/// optional mit APK Signing Block vor dem Central Directory).
Uint8List _baueTestZip(
  Map<String, (Uint8List, bool)> dateien, {
  required bool signiert,
}) {
  final out = BytesBuilder();
  final eintraege = <(String, int, int, int, int)>[];

  for (final e in dateien.entries) {
    final nameBytes = e.key.codeUnits;
    final roh = e.value.$1;
    final deflate = e.value.$2;
    final nutzdaten =
        deflate ? Uint8List.fromList(ZLibEncoder(raw: true).convert(roh)) : roh;
    final methode = deflate ? 8 : 0;
    final offset = out.length;

    out
      ..add(_le32(0x04034b50))
      ..add(_le16(20))
      ..add(_le16(0))
      ..add(_le16(methode))
      ..add(_le16(0))
      ..add(_le16(0))
      ..add(_le32(0))
      ..add(_le32(nutzdaten.length))
      ..add(_le32(roh.length))
      ..add(_le16(nameBytes.length))
      ..add(_le16(0))
      ..add(nameBytes)
      ..add(nutzdaten);

    eintraege.add((e.key, methode, nutzdaten.length, roh.length, offset));
  }

  if (signiert) {
    out
      ..add(Uint8List(8))
      ..add('APK Sig Block 42'.codeUnits);
  }

  final cdStart = out.length;
  for (final (name, methode, compLen, uncompLen, lokalOffset) in eintraege) {
    final nameBytes = name.codeUnits;
    out
      ..add(_le32(0x02014b50))
      ..add(_le16(20))
      ..add(_le16(20))
      ..add(_le16(0))
      ..add(_le16(methode))
      ..add(_le16(0))
      ..add(_le16(0))
      ..add(_le32(0))
      ..add(_le32(compLen))
      ..add(_le32(uncompLen))
      ..add(_le16(nameBytes.length))
      ..add(_le16(0))
      ..add(_le16(0))
      ..add(_le16(0))
      ..add(_le16(0))
      ..add(_le32(0))
      ..add(_le32(lokalOffset))
      ..add(nameBytes);
  }
  final cdGroesse = out.length - cdStart;

  out
    ..add(_le32(0x06054b50))
    ..add(_le16(0))
    ..add(_le16(0))
    ..add(_le16(eintraege.length))
    ..add(_le16(eintraege.length))
    ..add(_le32(cdGroesse))
    ..add(_le32(cdStart))
    ..add(_le16(0));

  return out.toBytes();
}

/// Baut ein minimales binäres AndroidManifest (AXML) mit UTF-16LE-String-Pool
/// und Start-Elementen für `<manifest>`, `<uses-sdk>` und `<application>`.
Uint8List _baueTestAxml({
  required int minSdk,
  required String label,
  required String paket,
  required String version,
}) {
  final pool = <String>[
    'manifest',
    'package',
    paket,
    'uses-sdk',
    'minSdkVersion',
    'application',
    'label',
    label,
    version,
    'android.permission.INTERNET',
    'android.intent.action.TTS_SERVICE',
  ];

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
    ..add(_le16(0x0001)) // RES_STRING_POOL_TYPE
    ..add(_le16(28))
    ..add(_le32(poolGroesse))
    ..add(_le32(pool.length))
    ..add(_le32(0)) // styleCount
    ..add(_le32(0)) // flags (UTF-16LE)
    ..add(_le32(stringsStart))
    ..add(_le32(0)); // stylesStart
  for (final o in offsets) {
    poolChunk.add(_le32(o));
  }
  poolChunk.add(stringDaten.toBytes());

  Uint8List startElement(
    int nameIdx,
    List<(int attrNameIdx, int dataType, int data)> attrs,
  ) {
    final groesse = 36 + attrs.length * 20;
    final b = BytesBuilder()
      ..add(_le16(0x0102)) // RES_XML_START_ELEMENT_TYPE
      ..add(_le16(16))
      ..add(_le32(groesse))
      ..add(_le32(1)) // lineNumber
      ..add(_le32(0xFFFFFFFF)) // comment
      ..add(_le32(0xFFFFFFFF)) // ns
      ..add(_le32(nameIdx))
      ..add(_le16(20)) // attrStart ab attrExt
      ..add(_le16(20)) // attrSize
      ..add(_le16(attrs.length))
      ..add(_le16(0)) // idIndex
      ..add(_le16(0)) // classIndex
      ..add(_le16(0)); // styleIndex
    for (final (attrNameIdx, dataType, data) in attrs) {
      b
        ..add(_le32(0xFFFFFFFF)) // ns
        ..add(_le32(attrNameIdx))
        ..add(_le32(dataType == 0x03 ? data : 0xFFFFFFFF)) // rawValue
        ..add(_le16(8)) // typedValue.size
        ..addByte(0) // res0
        ..addByte(dataType)
        ..add(_le32(data));
    }
    return b.toBytes();
  }

  final inhalt = BytesBuilder()
    ..add(poolChunk.toBytes())
    ..add(startElement(0, [(1, 0x03, 2)])) // <manifest package="...">
    ..add(startElement(3, [(4, 0x10, minSdk)])) // <uses-sdk minSdkVersion=...>
    ..add(startElement(5, [(6, 0x03, 7)])); // <application label="...">

  final gesamt = 8 + inhalt.length;
  return (BytesBuilder()
        ..add(_le16(0x0003)) // RES_XML_TYPE
        ..add(_le16(8))
        ..add(_le32(gesamt))
        ..add(inhalt.toBytes()))
      .toBytes();
}

List<int> _le16(int v) => <int>[v & 0xFF, (v >> 8) & 0xFF];
List<int> _le32(int v) => <int>[
      v & 0xFF,
      (v >> 8) & 0xFF,
      (v >> 16) & 0xFF,
      (v >> 24) & 0xFF,
    ];
