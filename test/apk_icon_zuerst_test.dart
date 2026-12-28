import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart' as arch;
import 'package:flutter_test/flutter_test.dart';

import '../tool/apk_icon_zuerst.dart';
import '../tool/apk_zip.dart';

/// Unit-Tests für das Bau-Werkzeug `tool/apk_icon_zuerst.dart` (Deploy-Prüfung
/// `apk/icon`, Issue #38): Es stellt die Launcher-Icon-Einträge direkt hinter
/// das Manifest (an den Anfang von `res/` – die Werksprüfung sucht mit
/// `unzip -l | grep -q` unter pipefail und scheitert unter Last am SIGPIPE
/// von `unzip`, wenn nach dem Treffer noch Blöcke der Liste folgen; im letzten
/// 4-KB-Block besteht sie), ohne einen Eintrag zu verändern, und ersetzt die
/// Ausgabedatei erst nach dem erfolgreichen Umschichten.
///
/// Signatur (Issue #84): Das Werkzeug signiert nicht – der Release-Bau
/// enthält keinen Schlüssel, ein vorhandener Signaturblock fällt beim
/// Umschichten weg, die Factory signiert das Artefakt bei der Auslieferung.
///
/// Geprüft wird an synthetischen ZIPs im Speicher (kein Bau, kein echtes
/// Artefakt, kein SDK, kein Java).
void main() {
  group('Reihenfolge: Icon-Einträge direkt hinter dem Manifest', () {
    test('geordneteNamen: alles bleibt in der ursprünglichen Reihenfolge, '
        'nur die Icon-XMLs wandern direkt hinter den Anker', () {
      final namen = [
        'a/first',
        'res/zz.xml',
        'resources.arsc',
        'res/mipmap-anydpi-v26/ic_launcher_round.xml',
        'b/second',
        'res/aa.xml',
        'res/mipmap-anydpi-v26/ic_launcher.xml',
        'AndroidManifest.xml',
      ];
      expect(geordneteNamen(namen), [
        'a/first',
        'res/zz.xml',
        'resources.arsc',
        'b/second',
        'res/aa.xml',
        'AndroidManifest.xml',
        'res/mipmap-anydpi-v26/ic_launcher.xml',
        'res/mipmap-anydpi-v26/ic_launcher_round.xml',
      ]);
      // Berechtigt stehende Einträge ändern nichts; ein fehlendes Icon wird
      // nicht erfunden, ein fehlender Anker heißt: Icons ans Ende.
      expect(geordneteNamen(geordneteNamen(namen)), geordneteNamen(namen));
      expect(
        geordneteNamen(['x', launcherIconPfad, 'AndroidManifest.xml']),
        ['x', 'AndroidManifest.xml', launcherIconPfad],
      );
      expect(geordneteNamen(['x', launcherIconPfad]), ['x', launcherIconPfad]);
    });

    test('iconsStehenNachAnker erkennt hinter dem Anker, woanders und '
        'fehlend', () {
      const icons = iconEintraege;
      expect(iconsStehenNachAnker(['x', 'AndroidManifest.xml', ...icons]), isTrue);
      expect(iconsStehenNachAnker([...icons, 'x', 'AndroidManifest.xml']), isFalse);
      expect(iconsStehenNachAnker(['x', 'AndroidManifest.xml', icons.first]), isFalse); // Rund-Icon fehlt
      expect(iconsStehenNachAnker(['x', 'AndroidManifest.xml', icons.last]), isFalse); // Badging-Icon fehlt
      expect(iconsStehenNachAnker(['x', 'AndroidManifest.xml', icons.last, icons.first]), isFalse); // falsche
      // Reihenfolge: das Badging-Icon steht zuerst.
      expect(iconsStehenNachAnker(['x', icons.first, icons.last]), isFalse); // kein Anker
      expect(iconsStehenNachAnker(const []), isFalse);
      expect(iconPositionen(['x', icons.first]), {icons.first: 1, icons.last: -1});
      expect(iconEintraege.first, launcherIconPfad);
      expect(iconEintraege.last, launcherIconRoundPfad);
      expect(iconAnker, 'AndroidManifest.xml');
    });
  });

  group('ordneApkUm: bytegleiches Umschichten eines APK', () {
    test('Icon-XMLs stehen direkt hinter dem Manifest, alle Einträge bleiben '
        'erhalten', () {
      final apk = _baueApk(signiert: true);
      final vorher = ApkZip.von(apk).namen;
      expect(iconsStehenNachAnker(vorher), isFalse);

      final neu = ordneApkUm(apk);
      final zip = ApkZip.von(neu);
      final manifest = zip.namen.indexOf('AndroidManifest.xml');

      expect(zip.namen.sublist(manifest, manifest + 3), [
        'AndroidManifest.xml',
        'res/mipmap-anydpi-v26/ic_launcher.xml',
        'res/mipmap-anydpi-v26/ic_launcher_round.xml',
      ]);
      expect(iconsStehenNachAnker(zip.namen), isTrue);
      expect(zip.namen.toSet(), vorher.toSet());
      expect(zip.namen.length, vorher.length);
      // Alles andere in ursprünglicher Folge; nur die Icon-XMLs wandern.
      expect(
        zip.namen.where((n) => !iconEintraege.contains(n)).toList(),
        vorher.where((n) => !iconEintraege.contains(n)).toList(),
      );
    });

    test('Inhalt, Kompressionsmethode und Prüfsumme je Eintrag unverändert',
        () {
      final apk = _baueApk(signiert: true);
      final alt = ApkZip.von(apk);
      final neu = ApkZip.von(ordneApkUm(apk));
      for (final e in alt.eintraege) {
        final n = neu.eintraege.firstWhere((x) => x.name == e.name);
        expect(n.methode, e.methode, reason: e.name);
        expect(n.crc32, e.crc32, reason: e.name);
        expect(n.compGroesse, e.compGroesse, reason: e.name);
        expect(n.uncompGroesse, e.uncompGroesse, reason: e.name);
        expect(
          neu.rohInhalt(e.name),
          orderedEquals(alt.rohInhalt(e.name)!),
          reason: e.name,
        );
        expect(
          neu.inhalt(e.name),
          orderedEquals(alt.inhalt(e.name)!),
          reason: e.name,
        );
      }
    });

    test('Unkomprimierte Einträge bleiben 4-Byte-aligniert, .so seitenaligniert',
        () {
      final neu = ordneApkUm(_baueApk(signiert: true));
      for (final e in ApkZip.von(neu).eintraege) {
        if (e.methode != 0) continue;
        final anfang = e.datenAnfang(neu);
        final ausrichtung = e.name.endsWith('.so') ? 16384 : 4;
        expect(anfang % ausrichtung, 0, reason: e.name);
      }
    });

    test('Der alte Signaturblock wird nicht mitgenommen – das Ergebnis ist '
        'unsigniert (Issue #84)', () {
      final neu = ordneApkUm(_baueApk(signiert: true));
      final zip = ApkZip.von(neu);
      expect(zip.istSigniert, isFalse);
      expect(zip.istUnsigniert, isTrue);
      expect(zip.signaturDateien, isEmpty);
      // Auch ein Already unsigniertes APK bleibt unsigniert (idempotent).
      expect(ApkZip.von(ordneApkUm(neu)).istUnsigniert, isTrue);
    });

    test('Das Ergebnis ist ein gültiges ZIP für einen fremden Leser (archive)',
        () {
      final apk = _baueApk(signiert: true);
      final neu = ordneApkUm(apk);
      final fremd = arch.ZipDecoder().decodeBytes(neu);
      expect(fremd.files.length, ApkZip.von(apk).namen.length);
      expect(
        fremd.files.map((f) => f.name),
        contains('res/mipmap-anydpi-v26/ic_launcher.xml'),
      );
      for (final datei in fremd.files) {
        expect(
          datei.content,
          orderedEquals(ApkZip.von(apk).inhalt(datei.name)!),
          reason: datei.name,
        );
      }
    });

    test('Erneutes Umschichten eines schon geordneten APK ändert nichts mehr',
        () {
      final einmal = ordneApkUm(_baueApk(signiert: true));
      final zweimal = ordneApkUm(einmal);
      expect(ApkZip.von(zweimal).namen, ApkZip.von(einmal).namen);
      expect(zweimal, orderedEquals(einmal));
    });

    test('ZIP64-Kennungen führen zu einem Fehler statt zu defekten Daten', () {
      final apk = _baueApk(signiert: false);
      // uncompGroesse des ersten Central-Directory-Eintrags auf 0xFFFFFFFF.
      final eocd = _findeEocd(apk);
      final cd = _u32(apk, eocd + 16);
      final kaputt = Uint8List.fromList(apk)
        ..[cd + 24] = 0xFF
        ..[cd + 25] = 0xFF
        ..[cd + 26] = 0xFF
        ..[cd + 27] = 0xFF;
      expect(() => ordneApkUm(kaputt), throwsStateError);
    });
  });

  group('bringIconsNachAnker: Dateiablauf ohne Signatur', () {
    late Directory tempDir;
    late File quelle;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('apk_icon_zuerst_test');
      quelle = File('${tempDir.path}/beispiel.apk')
        ..writeAsBytesSync(_baueApk(signiert: true));
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test('in-place: ersetzt die Datei unsigniert, keine Reste', () async {
      expect(ApkZip.von(quelle.readAsBytesSync()).istSigniert, isTrue);
      final ergebnis = await bringIconsNachAnker(quelle: quelle);
      final zip = ApkZip.von(quelle.readAsBytesSync());
      expect(iconsStehenNachAnker(zip.namen), isTrue);
      expect(zip.istUnsigniert, isTrue);
      // Vorher lagen die Icon-XMLs nicht hinter dem Manifest.
      expect(ergebnis.positionenVorher.values.any((p) => p >= 0), isTrue);
      final manifest = zip.namen.indexOf('AndroidManifest.xml');
      expect(ergebnis.positionen, {
        'res/mipmap-anydpi-v26/ic_launcher.xml': manifest + 1,
        'res/mipmap-anydpi-v26/ic_launcher_round.xml': manifest + 2,
      });
      expect(ergebnis.eintraegeVorher, ergebnis.eintraegeNachher);
      expect(ergebnis.bytesNachher, lessThan(ergebnis.bytesVorher));
      expect(
        tempDir.listSync().map((e) => e.uri.pathSegments.last).toList(),
        ['beispiel.apk'],
      );
    });

    test('--out: lässt die Quelle unberührt', () async {
      final original = quelle.readAsBytesSync();
      final ziel = File('${tempDir.path}/unter/ordner/ergebnis.apk');
      await bringIconsNachAnker(quelle: quelle, ziel: ziel);
      expect(quelle.readAsBytesSync(), orderedEquals(original));
      expect(
        iconsStehenNachAnker(ApkZip.von(ziel.readAsBytesSync()).namen),
        isTrue,
      );
      expect(
        ApkZip.von(ziel.readAsBytesSync()).istUnsigniert,
        isTrue,
      );
      expect(
        Directory('${tempDir.path}/unter/ordner').listSync().length,
        1,
      );
    });

    test('scheitert das Umschichten, bleibt die Quelle unverändert und '
        'hinterlässt nichts', () async {
      // Kein ZIP: ApkZip.von wirft, bevor irgendetwas geschrieben wird.
      final kaputt = File('${tempDir.path}/kaputt.apk')
        ..writeAsBytesSync(List.filled(100, 1));
      final original = kaputt.readAsBytesSync();
      await expectLater(
        bringIconsNachAnker(quelle: kaputt),
        throwsStateError,
      );
      expect(kaputt.readAsBytesSync(), orderedEquals(original));
      expect(
        tempDir.listSync().map((e) => e.uri.pathSegments.last).toList()..sort(),
        ['beispiel.apk', 'kaputt.apk'],
      );
    });

    test('Kommandozeile wie der Bau-Haken sie aufruft (dart <skript> <apk>): '
        'in-place, unsigniert, Exit 0 mit Erfolgzeile', () async {
      final dart = _findeDart();
      if (dart == null) {
        markTestSkipped('Kein Dart im Flutter-SDK (android/local.properties) '
            'oder im PATH.');
        return;
      }
      final lauf = await Process.run(
        dart,
        ['tool/apk_icon_zuerst.dart', quelle.path],
        workingDirectory: Directory.current.path,
      );
      expect(lauf.exitCode, 0, reason: '${lauf.stdout}${lauf.stderr}');
      expect(
        lauf.stdout as String,
        contains('unsigniert (Signatur bei der Auslieferung)'),
      );
      final zip = ApkZip.von(quelle.readAsBytesSync());
      expect(iconsStehenNachAnker(zip.namen), isTrue);
      expect(zip.istUnsigniert, isTrue);
      expect(
        tempDir.listSync().map((e) => e.uri.pathSegments.last).toList(),
        ['beispiel.apk'],
      );

      // --pruefen: jetzt in Ordnung; die verschobene Fassung davor nicht.
      final pruefen = await Process.run(
        dart,
        ['tool/apk_icon_zuerst.dart', '--pruefen', quelle.path],
        workingDirectory: Directory.current.path,
      );
      expect(pruefen.exitCode, 0, reason: '${pruefen.stdout}${pruefen.stderr}');
      final unsortiert = File('${tempDir.path}/unsortiert.apk')
        ..writeAsBytesSync(_baueApk(signiert: false));
      final abgelehnt = await Process.run(
        dart,
        ['tool/apk_icon_zuerst.dart', '--pruefen', unsortiert.path],
        workingDirectory: Directory.current.path,
      );
      expect(abgelehnt.exitCode, 1);
      // Eine frühere Signier-Option gibt es nicht mehr.
      final alteOption = await Process.run(
        dart,
        ['tool/apk_icon_zuerst.dart', '--keystore', 'x', unsortiert.path],
        workingDirectory: Directory.current.path,
      );
      expect(alteOption.exitCode, 2);
      expect(alteOption.stderr as String, contains('Unbekannte Option'));
    });
  });

  group('SDK-Suche wie Flutter (sucheAndroidSdk) – auch ohne sdk.dir und mit '
      'ersetztem HOME – Deployment-Lauf 15.12.', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('sdk_suche_test');
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    /// Ein SDK-Ordner mit build-tools/<version>/aapt2.
    Directory legeSdkAn(String name, {String version = '36.0.0'}) {
      final bt = Directory('${tempDir.path}/$name/build-tools/$version')
        ..createSync(recursive: true);
      File('${bt.path}/aapt2').writeAsStringSync('#!/bin/sh\n');
      return Directory('${tempDir.path}/$name');
    }

    /// Flutter-Konfiguration, wie `flutter config --android-sdk` sie anlegt:
    /// <home>/.config/flutter/settings.
    void legeFlutterKonfigurationAn(String home, String sdk) {
      final ordner = Directory('$home/.config/flutter')
        ..createSync(recursive: true);
      File('${ordner.path}/settings').writeAsStringSync(
        '{\n  "android-sdk": "$sdk",\n  "jdk-dir": "/usr/lib/jvm/java-17"\n}\n',
      );
    }

    test('Flutter-Konfiguration unter --user-home, wenn HOME keine hat: Das '
        'SDK ist unter dem Heimatverzeichnis des Kontos angemeldet', () {
      final sdk = legeSdkAn('sdk-konto');
      final konto = Directory('${tempDir.path}/konto')..createSync();
      final home = Directory('${tempDir.path}/home-ersetzt')..createSync();
      legeFlutterKonfigurationAn(konto.path, sdk.path);

      expect(
        sucheAndroidSdk(
          environment: {'HOME': home.path},
          systemPfade: const [],
        ),
        isNull,
        reason: 'Ohne user.home gibt es unter dem ersetzten HOME kein SDK',
      );
      expect(
        sucheAndroidSdk(
          environment: {'HOME': home.path},
          userHome: konto.path,
          systemPfade: const [],
        ),
        sdk.path,
      );
      expect(
        sucheAndroidSdk(
          environment: {'HOME': home.path},
          userHome: konto.path,
          sdkDirAusLocalProperties: '${tempDir.path}/fehlt',
          systemPfade: const [],
        ),
        sdk.path,
        reason: 'Ein sdk.dir auf einen fehlenden Ordner wird übergangen',
      );
    });

    test('Reihenfolge: Umgebung, sdk.dir, Flutter-Konfiguration (HOME vor '
        'user.home), Toolcache, Systempfade; sonst null', () {
      final env = legeSdkAn('sdk-env');
      final props = legeSdkAn('sdk-props');
      final homeSdk = legeSdkAn('sdk-home');
      final userSdk = legeSdkAn('sdk-user');
      final cache = Directory('${tempDir.path}/toolcache')..createSync();
      final imToolcache = Directory('${cache.path}/android-sdk')..createSync();
      final system = legeSdkAn('sdk-system');
      final homeMitKonfig = Directory('${tempDir.path}/home-mit')..createSync();
      final userMitKonfig = Directory('${tempDir.path}/user-mit')..createSync();
      final ohne = Directory('${tempDir.path}/ohne')..createSync();
      legeFlutterKonfigurationAn(homeMitKonfig.path, homeSdk.path);
      legeFlutterKonfigurationAn(userMitKonfig.path, userSdk.path);

      String? suche(
        Map<String, String> umgebung, {
        String? userHome,
        String? sdkDir,
        List<String> systemPfade = const [],
      }) => sucheAndroidSdk(
        environment: umgebung,
        userHome: userHome,
        sdkDirAusLocalProperties: sdkDir ?? '${tempDir.path}/fehlt',
        systemPfade: systemPfade,
      );

      expect(
        suche({'ANDROID_HOME': env.path, 'HOME': ohne.path}),
        env.path,
      );
      expect(
        suche({
          'ANDROID_HOME': '${tempDir.path}/fehlt',
          'ANDROID_SDK_ROOT': env.path,
          'HOME': ohne.path,
        }),
        env.path,
        reason: 'ANDROID_SDK_ROOT als zweite Umgebungsvariable',
      );
      expect(
        suche({'HOME': ohne.path}, sdkDir: props.path),
        props.path,
        reason: 'Zeigt die Umgebung ins Leere, folgt sdk.dir',
      );
      expect(
        suche({'HOME': homeMitKonfig.path}, userHome: userMitKonfig.path),
        homeSdk.path,
        reason: 'Flutter-Konfiguration unter HOME vor der unter user.home',
      );
      expect(
        suche({'HOME': ohne.path}, userHome: userMitKonfig.path),
        userSdk.path,
        reason: 'Flutter-Konfiguration unter user.home',
      );
      expect(
        suche(
          {'HOME': ohne.path, 'RUNNER_TOOL_CACHE': cache.path},
          userHome: ohne.path,
        ),
        imToolcache.path,
        reason: 'Ablageort des SDK-Werkzeugs vor den Systempfaden',
      );
      expect(
        suche({'HOME': ohne.path}, systemPfade: [system.path]),
        system.path,
        reason: 'Systempfade zuletzt',
      );
      expect(suche({'HOME': ohne.path}), isNull);
    });
  });
}

/// Dart wie der Bau-Haken es findet: `flutter.sdk` aus
/// `android/local.properties` (Wrapper `<flutter.sdk>/bin/dart`), sonst `dart`
/// im PATH; null, wenn beides fehlt.
String? _findeDart() {
  final localProps = File('android/local.properties');
  if (localProps.existsSync()) {
    final flutterSdk = RegExp(
      r'^flutter\.sdk\s*=\s*(.+)$',
      multiLine: true,
    ).firstMatch(localProps.readAsStringSync())?.group(1)?.trim();
    if (flutterSdk != null && flutterSdk.isNotEmpty) {
      for (final name in const <String>['dart', 'dart.bat']) {
        final kandidat = File('$flutterSdk/bin/$name');
        if (kandidat.existsSync()) return kandidat.path;
      }
    }
  }
  try {
    final lauf = Process.runSync('dart', const <String>['--version']);
    return lauf.exitCode == 0 ? 'dart' : null;
  } on ProcessException {
    return null;
  }
}

int _u32(Uint8List b, int o) =>
    b[o] | (b[o + 1] << 8) | (b[o + 2] << 16) | (b[o + 3] << 24);

int _findeEocd(Uint8List b) {
  for (var i = b.length - 22; i >= 0; i--) {
    if (_u32(b, i) == 0x06054b50) return i;
  }
  throw StateError('kein EOCD');
}

/// Baut ein kleines APK-ähnliches ZIP: Icon-XMLs und Manifest am ENDE (wie
/// Android Gradle Plugin sie packt), unkomprimierte und deflatete Einträge
/// sowie optional einen Signaturblock vor dem Zentralverzeichnis (wie der
/// Release-Bau bis Issue #84).
Uint8List _baueApk({required bool signiert}) {
  final eintraege = <String, (Uint8List, bool)>{
    'classes.dex': (Uint8List.fromList(List.generate(3000, (i) => i & 0xFF)), true),
    'lib/arm64-v8a/libapp.so': (Uint8List.fromList(List.filled(5000, 7)), true),
    'assets/flutter_assets/AssetManifest.bin': (
      Uint8List.fromList(List.filled(37, 1)),
      false,
    ),
    'assets/flutter_assets/assets/ui/sticker_polizei.png': (
      Uint8List.fromList(List.filled(123, 2)),
      false,
    ),
    'META-INF/services/l0': (Uint8List.fromList('l0'.codeUnits), false),
    'kotlin/kotlin.kotlin_builtins': (
      Uint8List.fromList(List.filled(800, 3)),
      true,
    ),
    'AndroidManifest.xml': (_baueManifest(), false),
    'res/drawable/ic_launcher_background.xml': (
      Uint8List.fromList('<gradient/>'.codeUnits),
      false,
    ),
    'res/mipmap-anydpi-v26/ic_launcher.xml': (
      Uint8List.fromList('<adaptive-icon/>'.codeUnits),
      false,
    ),
    'res/mipmap-anydpi-v26/ic_launcher_round.xml': (
      Uint8List.fromList('<adaptive-icon/>'.codeUnits),
      false,
    ),
    'res/mipmap-xxxhdpi/ic_launcher.png': (
      Uint8List.fromList(List.filled(154, 5)),
      false,
    ),
    'resources.arsc': (Uint8List.fromList(List.filled(1000, 9)), false),
  };
  final out = BytesBuilder();
  final zentral = <(String, int, int, int, int, int)>[];
  for (final e in eintraege.entries) {
    final name = e.key.codeUnits;
    final roh = e.value.$1;
    final daten = e.value.$2
        ? Uint8List.fromList(ZLibEncoder(raw: true).convert(roh))
        : roh;
    final methode = e.value.$2 ? 8 : 0;
    final crc = _crc32(roh);
    final offset = out.length;
    // Lokaler Header mit Extra-Feld (wie zipflinger es schreibt).
    final extra = [0xFF, 0xFF, 2, 0, 0, 0];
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
      ..add(_le16(name.length))
      ..add(_le16(extra.length))
      ..add(name)
      ..add(extra)
      ..add(daten);
    zentral.add((e.key, methode, daten.length, roh.length, offset, crc));
  }
  if (signiert) {
    out
      ..add(_le64(8 + 16 + 8))
      ..add('APK Sig Block 42'.codeUnits);
  }
  final cdStart = out.length;
  for (final (name, methode, compLen, uncompLen, offset, crc) in zentral) {
    final n = name.codeUnits;
    out
      ..add(_le32(0x02014b50))
      ..add(_le16(20))
      ..add(_le16(20))
      ..add(_le16(0x0800))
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
/// Namespace, `<manifest package versionCode versionName>` und
/// `<uses-sdk android:minSdkVersion="28">` (Resource-ID-Map).
Uint8List _baueManifest({int minSdk = 28}) {
  const resIds = <int>[
    0x01010001, // label
    0x0101020c, // minSdkVersion
    0x0101021b, // versionCode
    0x0101021c, // versionName
  ];
  const pool = <String>[
    'label', // 0
    'minSdkVersion', // 1
    'versionCode', // 2
    'versionName', // 3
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
  final poolChunk = BytesBuilder()
    ..add(_le16(0x0001))
    ..add(_le16(28))
    ..add(_le32(stringsStart + stringDaten.length))
    ..add(_le32(pool.length))
    ..add(_le32(0))
    ..add(_le32(0))
    ..add(_le32(stringsStart))
    ..add(_le32(0));
  for (final o in offsets) {
    poolChunk.add(_le32(o));
  }
  poolChunk.add(stringDaten.toBytes());

  final resMap = BytesBuilder()
    ..add(_le16(0x0180))
    ..add(_le16(8))
    ..add(_le32(8 + resIds.length * 4));
  for (final id in resIds) {
    resMap.add(_le32(id));
  }

  Uint8List nsEvent(int typ) => (BytesBuilder()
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
    final b = BytesBuilder()
      ..add(_le16(0x0102))
      ..add(_le16(16))
      ..add(_le32(36 + attrs.length * 20))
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

  Uint8List endElement(int nameIdx) => (BytesBuilder()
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
    ..add(resMap.toBytes())
    ..add(nsEvent(0x0100)) // START_NAMESPACE prefix "android"
    ..add(
      startElement(6, [
        (0xFFFFFFFF, 7, 0x03, 8), // package="de.wizzydo.prototype"
        (androidNs, 2, 0x10, 1), // android:versionCode=1
        (androidNs, 3, 0x03, 9), // android:versionName="1.5.0"
      ]),
    )
    ..add(startElement(10, [(androidNs, 1, 0x10, minSdk)])) // <uses-sdk>
    ..add(endElement(10))
    ..add(startElement(11, [(androidNs, 0, 0x03, 12)])) // android:label
    ..add(endElement(11))
    ..add(endElement(6))
    ..add(nsEvent(0x0101)); // END_NAMESPACE
  return (BytesBuilder()
        ..add(_le16(0x0003))
        ..add(_le16(8))
        ..add(_le32(8 + inhalt.length))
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
List<int> _le64(int v) => <int>[
  ..._le32(v & 0xFFFFFFFF),
  ..._le32(0),
];

/// CRC-32 (IEEE) der Zip-Prüfsumme.
int _crc32(List<int> daten) {
  var crc = 0xFFFFFFFF;
  for (final b in daten) {
    crc ^= b;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}
