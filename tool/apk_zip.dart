/// Werkzeug-Bausteine zur Artefakt-Prüfung des Release-APK im Bau-Schritt
/// (`tool/verify_apk.dart`, seit AP10 auch für Rename, Sound-Dateien,
/// Offline-Assets, Manifest-Verträge, Signaturzustand und Größenbudget).
///
/// Reine Dart-Auswertung (ZIP-Zentralverzeichnis, Dekompression, binäres AXML,
/// PNG-Header, aapt2-Badging) ohne Abhängigkeit auf `test/abnahme/`, damit alle
/// Bausteine schnell und isoliert per Unit-Test geprüft werden können
/// (`test/apk_icon_pfad_contract_test.dart`).
library;

import 'dart:io';
import 'dart:typed_data';

/// Standard-Pfad des Release-Artefakts (wie im Registry-Build-Befehl).
const String apkStandardPfad = 'build/app/outputs/flutter-apk/app-release.apk';

/// Erwartete Audio-Assets im Release-APK (N6-3 / `AudioService.allAssets`).
const List<String> erwarteteAudioAssets = <String>[
  'assets/audio/bgm_loop.wav',
  'assets/audio/snap.wav',
  'assets/audio/wrong.wav',
  'assets/audio/solved.wav',
];

/// Erwarteter App-Name im binären Manifest (N4-1).
const String erwartetesAppLabel = 'Wizzydo';

/// Alter App-Name, der im binären Manifest nicht mehr auftauchen darf.
const String altesAppLabel = 'Lernolino';

/// Erwartete applicationId im binären Manifest (N4-2).
const String erwartetesPaket = 'de.wizzydo.prototype';

/// Alte applicationId, die im binären Manifest nicht mehr auftauchen darf.
const String altesPaket = 'de.lernolino.prototype';

/// Standard-Größenbudget für das Sideload-APK (40 MB).
const int standardMaxApkBytes = 40 * 1024 * 1024;

/// 64-Bit-ARM-ABI (Standard auf modernen Android-Tablets).
const String abiArm64 = 'arm64-v8a';

/// 32-Bit-ARM-ABI (AP12: nötig für 32-Bit-Fire-OS-7- und Lenovo-Varianten).
const String abiArm32 = 'armeabi-v7a';

/// Vollständige Zielgeräte-ABIs (Fire HD 10 + Lenovo M10 Plus, AP12).
const Set<String> zielGeraeteAbis = <String>{abiArm64, abiArm32};

/// Flutter-Kernbibliotheken, die in jeder gepackten ABI vorhanden sein müssen.
const Set<String> pflichtFlutterBibliotheken = <String>{
  'libapp.so',
  'libflutter.so',
};

int _u16(Uint8List b, int o) => b[o] | (b[o + 1] << 8);
int _u32(Uint8List b, int o) =>
    b[o] | (b[o + 1] << 8) | (b[o + 2] << 16) | (b[o + 3] << 24);

/// Standardpfad, unter dem die Werks-Artefaktprüfung (apk/minsdk, apk/icon)
/// ihr aapt2 sucht: `${ANDROID_HOME:-/usr/local/lib/android/sdk}` – dort
/// verlinkt `tools/android_sdk_setup.dart` das SDK (Symlink per `sudo -n`).
const String standardSdkPfadWerkspruefung = '/usr/local/lib/android/sdk';

/// SDK-Pfade unabhängig vom Heimatverzeichnis (Ende der Suche von
/// [sucheAndroidSdk]).
const List<String> sdkSystemPfade = <String>[
  '/opt/android-sdk',
  '/usr/lib/android-sdk',
  standardSdkPfadWerkspruefung,
];

/// Sucht ein Android-SDK an denselben Stellen wie Flutter (`ANDROID_HOME`,
/// `ANDROID_SDK_ROOT`, `android/local.properties`, Flutter-Konfiguration,
/// Standardpfade) – Reihenfolge und [userHome] siehe [sucheAndroidSdk].
String? findeAndroidSdk({Map<String, String>? environment, String? userHome}) {
  final env = environment ?? Platform.environment;
  String? sdkDir;
  final localProps = File('android/local.properties');
  if (localProps.existsSync()) {
    final gelesen = RegExp(
      r'^sdk\.dir\s*=\s*(.+)$',
      multiLine: true,
    ).firstMatch(localProps.readAsStringSync())?.group(1)?.trim();
    if (gelesen != null && gelesen.isNotEmpty) sdkDir = gelesen;
  }
  return sucheAndroidSdk(
    environment: env,
    userHome: userHome,
    sdkDirAusLocalProperties: sdkDir,
  );
}

/// SDK-Suche ohne Dateisystem-Lesen von `android/local.properties` (der Wert
/// kommt als [sdkDirAusLocalProperties], damit Tests ihn vorgeben können).
/// Reihenfolge:
/// 1. `ANDROID_HOME`, `ANDROID_SDK_ROOT` der [environment],
/// 2. `sdk.dir` aus `android/local.properties`,
/// 3. Flutter-Konfiguration (`"android-sdk": …` in
///    `<HOME>/.config/flutter/settings` oder `<HOME>/.flutter`), danach
///    dasselbe unter [userHome] – die Java-Eigenschaft `user.home` des
///    Bau-Prozesses (Option `--user-home` der Werkzeuge). `HOME` kann vom
///    Heimatverzeichnis des Kontos abweichen, unter dem `flutter config` das
///    SDK angemeldet hat: Im Deployment-Lauf vom 15.12. (`flutter test` vor
///    dem Bau schreibt `local.properties` nur mit `flutter.sdk`, ohne
///    `sdk.dir`; die Abnahmetests ersetzen `HOME`) fand `apk_icon_zuerst.dart`
///    so kein SDK („Kein apksigner im Android-SDK gefunden“).
/// 4. Ablageort von `tools/android_sdk_setup.dart`:
///    `$RUNNER_TOOL_CACHE/android-sdk`, sonst `<home>/android-sdk`,
/// 5. übliche Pfade je Heimatverzeichnis (`<home>/Android/Sdk`,
///    `<home>/Library/Android/sdk`) und [systemPfade].
String? sucheAndroidSdk({
  required Map<String, String> environment,
  String? userHome,
  String? sdkDirAusLocalProperties,
  List<String> systemPfade = sdkSystemPfade,
}) {
  for (final name in const ['ANDROID_HOME', 'ANDROID_SDK_ROOT']) {
    final pfad = environment[name];
    if (pfad != null && pfad.isNotEmpty && Directory(pfad).existsSync()) {
      return pfad;
    }
  }
  if (sdkDirAusLocalProperties != null &&
      sdkDirAusLocalProperties.isNotEmpty &&
      Directory(sdkDirAusLocalProperties).existsSync()) {
    return sdkDirAusLocalProperties;
  }

  // Heimatverzeichnisse: HOME der Umgebung, dazu user.home des Bau-Prozesses
  // (ohne Doppelte, in dieser Reihenfolge).
  final homes = <String>{
    for (final h in <String?>[environment['HOME'], userHome])
      if (h != null && h.isNotEmpty) h,
  }.toList();
  for (final home in homes) {
    for (final datei in <String>[
      '$home/.config/flutter/settings',
      '$home/.flutter',
    ]) {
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
  }

  final toolCache = environment['RUNNER_TOOL_CACHE'];
  final ueblicheOrte = <String>[
    if (toolCache != null && toolCache.isNotEmpty) '$toolCache/android-sdk',
    for (final home in homes) ...[
      '$home/android-sdk',
      '$home/Android/Sdk',
      '$home/Library/Android/sdk',
    ],
    ...systemPfade,
  ];
  for (final ort in ueblicheOrte) {
    if (Directory(ort).existsSync()) return ort;
  }
  return null;
}

/// Liest die Version (`^version:\s*(…)`) aus einem `pubspec.yaml`-Text.
String? lesePubspecVersion(String pubspecInhalt) => RegExp(
      r'^version:\s*([0-9A-Za-z.+-]+)',
      multiLine: true,
    ).firstMatch(pubspecInhalt)?.group(1);

/// Minimaler ZIP-Leser für APKs: Zentralverzeichnis, gespeicherte und
/// Deflate-komprimierte Einträge sowie APK-Signaturblock (v2/v3).
class ApkZip {
  ApkZip._(
    this._bytes,
    this._namen,
    this._eintraege,
    this._eintraegeWerte,
    this._cdOffset,
  );

  final Uint8List _bytes;
  final List<String> _namen;
  final Map<String, ApkEintrag> _eintraege;
  final List<ApkEintrag> _eintraegeWerte;
  final int _cdOffset;

  /// Alle Eintragsnamen in Paket-Reihenfolge.
  List<String> get namen => List<String>.unmodifiable(_namen);

  bool enthaelt(String name) => _eintraege.containsKey(name);

  /// Komprimierte Größe eines Eintrags im ZIP-Archiv (in Bytes).
  int? komprimierteGroesse(String name) => _eintraege[name]?.compGroesse;

  /// Unkomprimierte Größe eines Eintrags im ZIP-Archiv (in Bytes).
  int? unkomprimierteGroesse(String name) => _eintraege[name]?.uncompGroesse;

  /// ZIP-Kompressionsmethode eines Eintrags (`0` = STORED, `8` = Deflate).
  int? kompressionsMethode(String name) => _eintraege[name]?.methode;

  /// Gruppiert alle `.so`-Dateien unter `lib/<abi>/<datei>.so` je ABI.
  Map<String, Set<String>> get nativeBibliothekenJeAbi {
    final ergebnis = <String, Set<String>>{};
    for (final name in _namen) {
      if (!name.startsWith('lib/') || !name.endsWith('.so')) continue;
      final teile = name.split('/');
      if (teile.length != 3 || teile[1].isEmpty || teile[2].isEmpty) continue;
      ergebnis.putIfAbsent(teile[1], () => <String>{}).add(teile[2]);
    }
    return ergebnis;
  }

  /// Dekomprimierter Inhalt eines Eintrags (STORED oder Raw-Deflate).
  Uint8List? inhalt(String name) {
    final roh = rohInhalt(name);
    if (roh == null) return null;
    final methode = _eintraege[name]!.methode;
    if (methode == 0) return roh;
    if (methode == 8) {
      return Uint8List.fromList(ZLibDecoder(raw: true).convert(roh));
    }
    throw StateError('$name: unbehandelte ZIP-Methode $methode.');
  }

  /// Komprimierter Inhalt eines Eintrags, bytegleich wie im Archiv gespeichert
  /// (STORED: die Nutzdaten selbst, DEFLATE: der Raw-Deflate-Block). Zum
  /// verlustfreien Umschreiben eines APK in eine andere Eintragsreihenfolge
  /// (`tool/apk_icon_zuerst.dart`), ohne etwas neu zu komprimieren.
  Uint8List? rohInhalt(String name) {
    final e = _eintraege[name];
    if (e == null) return null;
    final anfang = e.datenAnfang(_bytes);
    if (anfang + e.compGroesse > _bytes.length) {
      throw StateError('Datenbereich von $name außerhalb des Archivs.');
    }
    return Uint8List.sublistView(_bytes, anfang, anfang + e.compGroesse);
  }

  /// Alle Einträge in Paket-Reihenfolge mit ihren Zentralverzeichnis-Feldern
  /// (Kompressionsmethode, Prüfsumme, Größen, Zeitstempel, Flags).
  List<ApkEintrag> get eintraege =>
      List<ApkEintrag>.unmodifiable(_eintraegeWerte);

  /// v2/v3-Signatur: Der APK Signing Block endet unmittelbar vor dem
  /// Central Directory mit dem Magic „APK Sig Block 42“.
  bool get istSigniert {
    if (_cdOffset < 24) return false;
    const magic = 'APK Sig Block 42';
    for (var i = 0; i < magic.length; i++) {
      if (_bytes[_cdOffset - 16 + i] != magic.codeUnitAt(i)) return false;
    }
    return true;
  }

  /// Dateien der v1/JAR-Signatur unter `META-INF` (`.SF`, `.RSA`, `.DSA`,
  /// `.EC`), sortiert.
  List<String> get signaturDateien => [
    for (final name in _namen)
      if (name.startsWith('META-INF/') &&
          const ['.SF', '.RSA', '.DSA', '.EC'].any((e) => name.endsWith(e)))
        name,
  ]..sort();

  /// Unsigniert: weder APK Signing Block (v2/v3) noch `META-INF`-
  /// Signaturdateien (v1) – der Zustand, in dem das Projekt das Release-APK
  /// baut (Issue #84: Die Signatur erfolgt erst bei der Auslieferung).
  bool get istUnsigniert => !istSigniert && signaturDateien.isEmpty;

  /// Liest das Zentralverzeichnis; wirft, wenn das Archiv kein ZIP ist.
  factory ApkZip.von(Uint8List bytes) {
    final sucheAb = bytes.length > 66000 ? bytes.length - 66000 : 0;
    var eocd = -1;
    for (var i = bytes.length - 22; i >= sucheAb; i--) {
      if (_u32(bytes, i) == 0x06054b50) {
        eocd = i;
        break;
      }
    }
    if (eocd < 0) {
      throw StateError('Kein ZIP: End-of-Central-Directory fehlt.');
    }
    final anzahl = _u16(bytes, eocd + 10);
    final cdOffset = _u32(bytes, eocd + 16);
    var pos = cdOffset;
    final namen = <String>[];
    final eintraege = <String, ApkEintrag>{};
    final eintraegeWerte = <ApkEintrag>[];
    for (var i = 0; i < anzahl; i++) {
      if (pos + 46 > bytes.length || _u32(bytes, pos) != 0x02014b50) {
        throw StateError('Central-Directory-Eintrag $i beschädigt.');
      }
      final flags = _u16(bytes, pos + 8);
      final methode = _u16(bytes, pos + 10);
      final zeit = _u16(bytes, pos + 12);
      final datum = _u16(bytes, pos + 14);
      final crc32 = _u32(bytes, pos + 16);
      final compGroesse = _u32(bytes, pos + 20);
      final uncompGroesse = _u32(bytes, pos + 24);
      final nameLen = _u16(bytes, pos + 28);
      final extraLen = _u16(bytes, pos + 30);
      final commentLen = _u16(bytes, pos + 32);
      final lokalOffset = _u32(bytes, pos + 42);
      final nameBytes = bytes.sublist(pos + 46, pos + 46 + nameLen);
      final name = String.fromCharCodes(nameBytes);
      namen.add(name);
      final eintrag = ApkEintrag(
        name: name,
        nameBytes: nameBytes,
        flags: flags,
        methode: methode,
        zeit: zeit,
        datum: datum,
        crc32: crc32,
        compGroesse: compGroesse,
        uncompGroesse: uncompGroesse,
        lokalOffset: lokalOffset,
      );
      eintraegeWerte.add(eintrag);
      eintraege[name] = eintrag;
      pos += 46 + nameLen + extraLen + commentLen;
    }
    return ApkZip._(bytes, namen, eintraege, eintraegeWerte, cdOffset);
  }
}

/// Ein Eintrag eines APK/ZIP mit den Feldern aus dem Zentralverzeichnis.
class ApkEintrag {
  ApkEintrag({
    required this.name,
    required this.nameBytes,
    required this.flags,
    required this.methode,
    required this.zeit,
    required this.datum,
    required this.crc32,
    required this.compGroesse,
    required this.uncompGroesse,
    required this.lokalOffset,
  });

  final String name;

  /// Dateiname bytegleich aus dem Zentralverzeichnis (kein Neu-Kodieren).
  final List<int> nameBytes;
  final int flags;

  /// ZIP-Kompressionsmethode (`0` = STORED, `8` = Deflate).
  final int methode;
  final int zeit;
  final int datum;
  final int crc32;
  final int compGroesse;
  final int uncompGroesse;
  final int lokalOffset;

  /// Offset der Nutzdaten dieses Eintrags im Archiv (nach dem Local-Header).
  int datenAnfang(Uint8List archiv) {
    final lokal = lokalOffset;
    if (lokal + 30 > archiv.length || _u32(archiv, lokal) != 0x04034b50) {
      throw StateError('Local-Header von $name beschädigt.');
    }
    final nameLen = _u16(archiv, lokal + 26);
    final extraLen = _u16(archiv, lokal + 28);
    return lokal + 30 + nameLen + extraLen;
  }
}

/// Minimaler Leser für kompiliertes (binäres) AndroidManifest (AXML).
class AxmlLeser {
  const AxmlLeser._();

  /// Alle Strings aus dem String-Pool (`RES_STRING_POOL_TYPE`, UTF-8/UTF-16LE).
  static List<String> strings(Uint8List b) {
    final ergebnis = <String>[];
    var pos = 8;
    while (pos + 8 <= b.length) {
      final typ = _u16(b, pos);
      final groesse = _u32(b, pos + 4);
      if (groesse < 8 || pos + groesse > b.length) break;
      if (typ == 0x0001) {
        final anzahl = _u32(b, pos + 8);
        final flags = _u32(b, pos + 16);
        final datenStart = _u32(b, pos + 20);
        final utf8 = (flags & 0x100) != 0;
        for (var i = 0; i < anzahl; i++) {
          final offset = _u32(b, pos + 28 + i * 4);
          var q = pos + datenStart + offset;
          if (q >= b.length) break;
          if (utf8) {
            int laenge8() {
              final erste = b[q];
              if (erste & 0x80 != 0) {
                final wert = ((erste & 0x7f) << 8) | b[q + 1];
                q += 2;
                return wert;
              }
              q += 1;
              return erste;
            }

            laenge8(); // Zeichenzahl.
            final byteLaenge = laenge8();
            if (q + byteLaenge > b.length) break;
            ergebnis.add(String.fromCharCodes(b.sublist(q, q + byteLaenge)));
          } else {
            var n = _u16(b, q);
            if (n & 0x8000 != 0) {
              n = ((n & 0x7fff) << 16) | _u16(b, q + 2);
              q += 4;
            } else {
              q += 2;
            }
            final units = <int>[];
            for (var k = 0; k < n && q + k * 2 + 2 <= b.length; k++) {
              units.add(_u16(b, q + k * 2));
            }
            ergebnis.add(String.fromCharCodes(units));
          }
        }
      }
      pos += groesse;
    }
    return ergebnis;
  }

  /// Liest das String-Attribut [attribut] eines Elements [element] im binären
  /// AndroidManifest (z. B. `<application android:label>` oder
  /// `<manifest package>`).
  static String? stringAttribut(
    Uint8List b,
    String element,
    String attribut,
  ) {
    final pool = strings(b);
    var pos = 8;
    while (pos + 8 <= b.length) {
      final typ = _u16(b, pos);
      final groesse = _u32(b, pos + 4);
      if (groesse < 8 || pos + groesse > b.length) break;
      if (typ == 0x0102) {
        final nameIdx = _u32(b, pos + 20);
        final name = nameIdx < pool.length ? pool[nameIdx] : '';
        if (name == element) {
          final attrStart = _u16(b, pos + 24);
          final attrSize = _u16(b, pos + 26);
          final attrCount = _u16(b, pos + 28);
          final attrsAb = pos + 16 + attrStart;
          for (var i = 0; i < attrCount; i++) {
            final a = attrsAb + i * attrSize;
            if (a + 20 > b.length) break;
            final attrNameIdx = _u32(b, a + 4);
            final attrName =
                attrNameIdx < pool.length ? pool[attrNameIdx] : '';
            if (attrName != attribut) continue;
            final dataType = b[a + 15];
            final data = _u32(b, a + 16);
            if (dataType == 0x03) {
              return data < pool.length ? pool[data] : null;
            }
            return '@${data.toRadixString(16)}';
          }
        }
      }
      pos += groesse;
    }
    return null;
  }

  /// Liest `android:minSdkVersion` aus `<uses-sdk>` (INT_DEC oder STRING).
  /// Liefert -1, wenn das Attribut fehlt.
  static int minSdk(Uint8List b) {
    final pool = strings(b);
    var ergebnis = -1;
    var pos = 8;
    while (pos + 8 <= b.length) {
      final typ = _u16(b, pos);
      final groesse = _u32(b, pos + 4);
      if (groesse < 8 || pos + groesse > b.length) break;
      if (typ == 0x0102) {
        final nameIdx = _u32(b, pos + 20);
        final name = nameIdx < pool.length ? pool[nameIdx] : '';
        if (name == 'uses-sdk') {
          final attrStart = _u16(b, pos + 24);
          final attrSize = _u16(b, pos + 26);
          final attrCount = _u16(b, pos + 28);
          final attrsAb = pos + 16 + attrStart;
          for (var i = 0; i < attrCount; i++) {
            final a = attrsAb + i * attrSize;
            if (a + 20 > b.length) break;
            final attrNameIdx = _u32(b, a + 4);
            final attrName =
                attrNameIdx < pool.length ? pool[attrNameIdx] : '';
            if (attrName != 'minSdkVersion') continue;
            final dataType = b[a + 15];
            final data = _u32(b, a + 16);
            if (dataType == 0x10) {
              ergebnis = data;
            } else {
              var idx = data;
              if (dataType != 0x03) idx = _u32(b, a + 8);
              if (idx < pool.length) {
                ergebnis = int.tryParse(pool[idx]) ?? -1;
              }
            }
          }
        }
      }
      pos += groesse;
    }
    return ergebnis;
  }

  /// Prüft, ob [text] als String im AXML-String-Pool oder als UTF-8-/UTF-16LE-
  /// Bytefolge in [b] vorkommt.
  static bool enthaeltText(Uint8List b, String text) {
    if (strings(b).contains(text)) return true;
    final utf8 = text.codeUnits;
    final utf16 = <int>[
      for (final c in text.codeUnits) ...[c & 0xFF, (c >> 8) & 0xFF],
    ];
    return _enthaeltBytes(b, utf8) || _enthaeltBytes(b, utf16);
  }
}

bool _enthaeltBytes(Uint8List heuhaufen, List<int> nadel) {
  if (nadel.isEmpty || nadel.length > heuhaufen.length) return false;
  outer:
  for (var i = 0; i <= heuhaufen.length - nadel.length; i++) {
    for (var j = 0; j < nadel.length; j++) {
      if (heuhaufen[i + j] != nadel[j]) continue outer;
    }
    return true;
  }
  return false;
}

/// Icon-Pfade aus einem aapt2-Badging: alle Werte der Zeilen
/// `application-icon-NNN:'pfad'` sowie der Pfad hinter `icon='…'` der
/// `application:`-Zeile – in Reihenfolge des Auftritts, ohne Duplikate.
List<String> iconPfadeAusBadging(String badging) {
  final pfade = <String>[];
  final iconZeile = RegExp(r"^application-icon-\d+:'([^']+)'", multiLine: true);
  final applicationZeile = RegExp(
    r"^application:.*\bicon='([^']+)'",
    multiLine: true,
  );
  for (final m in iconZeile.allMatches(badging)) {
    final p = m.group(1)!;
    if (!pfade.contains(p)) pfade.add(p);
  }
  for (final m in applicationZeile.allMatches(badging)) {
    final p = m.group(1)!;
    if (!pfade.contains(p)) pfade.add(p);
  }
  return pfade;
}

/// Alle Icon-Dichten (`160`, `240`, ..., `65534`) aus einem aapt2-Badging.
Set<String> iconDichtenAusBadging(String badging) => {
      for (final m in RegExp(
        r"^application-icon-(\d+):'([^']+)'",
        multiLine: true,
      ).allMatches(badging))
        m.group(1)!,
    };

/// Liest `sdkVersion:'…'` bzw. `minSdkVersion:'…'` aus dem aapt2-Badging.
String? minSdkAusBadging(String badging) => RegExp(
      r"(?:min)?[sS]dkVersion:\s*'(\d+)'",
    ).firstMatch(badging)?.group(1);

/// Liest alle ABIs aus der `native-code:`-Zeile eines aapt2-Badgings
/// (z. B. `native-code: 'arm64-v8a' 'armeabi-v7a'`).
Set<String> nativeCodesAusBadging(String badging) {
  final abis = <String>{};
  for (final zeile in badging.split('\n')) {
    final getrimmt = zeile.trim();
    if (!getrimmt.startsWith('native-code:')) continue;
    for (final m in RegExp(r"'([^']+)'").allMatches(getrimmt)) {
      final abi = m.group(1)!;
      if (abi.isNotEmpty) abis.add(abi);
    }
  }
  return abis;
}

/// Konventioneller (nicht gekürzter) Android-Ressourcenpfad: ein
/// Unterverzeichnis unter `res/`, im Dateinamen das Launcher-Icon.
bool istKonventionellerIconPfad(String pfad) =>
    RegExp(r'^res/[a-z0-9-]+/[^/]*ic_launcher[^/]*\.(xml|png)$').hasMatch(pfad);

/// Gekürzter Hash-Pfad (aapt2-Ressourcen-Optimierung): Datei direkt unter
/// `res/` mit ein bis drei Zeichen Namen, z. B. `res/BW.xml`.
bool istGekuerzterRessourcenPfad(String name) =>
    RegExp(r'^res/[A-Za-z0-9_]{1,3}\.[a-z]+$').hasMatch(name);

/// IHDR-Kantenlängen (Breite, Höhe) eines PNG am Datenanfang.
(int, int) pngGroesse(Uint8List png, String name) {
  const magic = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  if (png.length < 24) {
    throw StateError('$name: zu kurz für PNG-Header.');
  }
  for (var i = 0; i < magic.length; i++) {
    if (png[i] != magic[i]) {
      throw StateError('$name: keine PNG-Signatur.');
    }
  }
  if (String.fromCharCodes(png.sublist(12, 16)) != 'IHDR') {
    throw StateError('$name: IHDR fehlt am PNG-Anfang.');
  }
  final view = ByteData.sublistView(png, 16, 24);
  return (view.getUint32(0), view.getUint32(4));
}

/// Ergebnis der vollständigen Artefakt-Prüfung des Release-APK.
class ApkPruefErgebnis {
  const ApkPruefErgebnis({
    required this.fehler,
    required this.meldungen,
  });

  final List<String> fehler;
  final List<String> meldungen;

  bool get ok => fehler.isEmpty;
}

/// Prüft das komplette Release-APK (Bau-Schritt-Verifikation für AP10/AP12):
/// - minSdk 28 (AXML und optional Badging)
/// - Rename: `android:label="Wizzydo"`, `package="de.wizzydo.prototype"`,
///   kein alter Name / altes Paket
/// - Icon: Adaptive-XMLs (Originalpfade ohne Hash-Kürzung) + PNG-Familie je
///   Dichte (Legacy 48 dp, Vordergrund 108 dp) + optional aapt2-Badging
/// - Sound-Dateien: alle 4 Audio-WAVs im APK
/// - Offline-Assets: 15 Puzzle-Motive und 5 Sticker
/// - Manifest: `versionName` aus `pubspec.yaml`, `INTERNET`, `TTS_SERVICE`
/// - Native Bibliotheken: jede geforderte ABI (Standard: `arm64-v8a`; mit
///   `erforderlicheAbis: zielGeraeteAbis` zusätzlich `armeabi-v7a`) sowie
///   Konsistenz aller gepackten ABIs (keine verwaisten Plugin-ABIs ohne
///   `libflutter.so`/`libapp.so`, symmetrische `.so`-Bestände zwischen
///   `arm64-v8a` und `armeabi-v7a`)
/// - Signaturzustand (unsigniert erwartet – Signatur bei der Auslieferung,
///   Issue #84; als Meldung, nicht als Fehler) & Größenbudget (< 40 MB)
ApkPruefErgebnis pruefeApkArtefakt(
  Uint8List apkBytes, {
  required String erwarteteVersion,
  String? badgingAusgabe,
  int maxGroesseBytes = standardMaxApkBytes,
  Set<String> erforderlicheAbis = const <String>{abiArm64},
}) {
  final fehler = <String>[];
  final meldungen = <String>[];

  late final ApkZip zip;
  try {
    zip = ApkZip.von(apkBytes);
  } catch (e) {
    return ApkPruefErgebnis(
      fehler: <String>['Ungültiges APK/ZIP: $e'],
      meldungen: const <String>[],
    );
  }

  // 1) Binäres AndroidManifest: minSdk, Rename, Version, INTERNET, TTS_SERVICE
  final manifest = zip.inhalt('AndroidManifest.xml');
  if (manifest == null) {
    fehler.add('AndroidManifest.xml fehlt im APK.');
  } else {
    final minSdk = AxmlLeser.minSdk(manifest);
    if (minSdk != 28) {
      fehler.add('minSdk im binären Manifest ist $minSdk (erwartet: 28).');
    } else {
      meldungen.add('minSdk (Manifest): 28');
    }

    final label = AxmlLeser.stringAttribut(manifest, 'application', 'label');
    if (label != erwartetesAppLabel) {
      fehler.add(
        'App-Label im Manifest ist „$label“ (erwartet: „$erwartetesAppLabel“).',
      );
    } else {
      meldungen.add('Rename Label: $label');
    }

    final alleStrings = AxmlLeser.strings(manifest);
    if (alleStrings.contains(altesAppLabel)) {
      fehler.add(
        'Alter App-Name „$altesAppLabel“ taucht im Manifest noch auf.',
      );
    }

    final paket = AxmlLeser.stringAttribut(manifest, 'manifest', 'package');
    if (paket != erwartetesPaket) {
      fehler.add(
        'applicationId/package im Manifest ist „$paket“ '
        '(erwartet: „$erwartetesPaket“).',
      );
    } else {
      meldungen.add('Rename Paket: $paket');
    }

    if (alleStrings.any((s) => s.contains(altesPaket))) {
      fehler.add('Altes Paket „$altesPaket“ taucht im Manifest noch auf.');
    }

    if (!AxmlLeser.enthaeltText(manifest, erwarteteVersion)) {
      fehler.add(
        'versionName „$erwarteteVersion“ fehlt im binären Manifest.',
      );
    } else {
      meldungen.add('versionName: $erwarteteVersion');
    }

    if (!AxmlLeser.enthaeltText(manifest, 'android.permission.INTERNET')) {
      fehler.add(
        'Berechtigung android.permission.INTERNET fehlt im Manifest (Sentry).',
      );
    }

    if (!AxmlLeser.enthaeltText(manifest, 'android.intent.action.TTS_SERVICE')) {
      fehler.add(
        'Abfrage android.intent.action.TTS_SERVICE fehlt im Manifest '
        '(Vorlesen ab Android 11).',
      );
    }
  }

  // 2) Icon: Originalpfade, keine gekürzten Hash-Namen, PNG-Familie
  // (Seit Issue #44 ist der Hintergrund des Adaptive Icons die Farbressource
  // `@color/ic_launcher_background` in resources.arsc – dafür gibt es keine
  // Datei unter res/drawable/ mehr, die hier geprüft werden könnte.)
  const pflichtIconDateien = <String>[
    'res/mipmap-anydpi-v26/ic_launcher.xml',
    'res/mipmap-anydpi-v26/ic_launcher_round.xml',
  ];
  for (final pfad in pflichtIconDateien) {
    if (!zip.enthaelt(pfad)) {
      fehler.add('Icon-Ressource fehlt unter Originalpfad: $pfad');
    }
  }

  final gekuerzt = zip.namen.where(istGekuerzterRessourcenPfad).toList()
    ..sort();
  if (gekuerzt.isNotEmpty) {
    fehler.add(
      'Gekürzte Ressourcen-Pfade im APK (Resource-Optimierung aktiv): '
      '$gekuerzt',
    );
  }

  const dichteFaktoren = <double>[1.0, 1.5, 2.0, 3.0, 4.0];
  final erwarteteKanten = <int, int>{};
  for (final faktor in dichteFaktoren) {
    final legacy = (48 * faktor).round();
    erwarteteKanten[legacy] = (erwarteteKanten[legacy] ?? 0) + 2;
    final layer = (108 * faktor).round();
    erwarteteKanten[layer] = (erwarteteKanten[layer] ?? 0) + 1;
  }
  final resPngs = zip.namen.where(
    (n) => n.startsWith('res/') && n.endsWith('.png'),
  );
  final gefundeneKanten = <int, int>{};
  for (final name in resPngs) {
    final png = zip.inhalt(name);
    if (png == null) continue;
    try {
      final (breite, hoehe) = pngGroesse(png, name);
      if (breite != hoehe) {
        fehler.add('Icon-PNG $name ist nicht quadratisch ($breite×$hoehe).');
      } else {
        gefundeneKanten[breite] = (gefundeneKanten[breite] ?? 0) + 1;
      }
    } catch (e) {
      fehler.add('Icon-PNG $name unlesbar: $e');
    }
  }
  for (final eintrag in erwarteteKanten.entries) {
    final gefunden = gefundeneKanten[eintrag.key] ?? 0;
    if (gefunden < eintrag.value) {
      fehler.add(
        'Icon-PNG mit Kante ${eintrag.key} px fehlt im APK '
        '(erwartet ≥ ${eintrag.value}, gefunden $gefunden).',
      );
    }
  }

  // 3) Badging (optional, wenn aapt2 lief)
  if (badgingAusgabe != null) {
    final badgingMinSdk = minSdkAusBadging(badgingAusgabe);
    if (badgingMinSdk != '28') {
      fehler.add('minSdk im aapt2-Badging ist „$badgingMinSdk“ (erwartet: 28).');
    }
    final dichten = iconDichtenAusBadging(badgingAusgabe);
    for (final pflicht in const ['160', '240', '320', '480', '640', '65534']) {
      if (!dichten.contains(pflicht)) {
        fehler.add('aapt2-Badging nennt kein application-icon-$pflicht.');
      }
    }
    final iconPfade = iconPfadeAusBadging(badgingAusgabe);
    if (iconPfade.isEmpty) {
      fehler.add('aapt2-Badging nennt keine Icon-Pfade.');
    }
    for (final pfad in iconPfade) {
      if (!zip.enthaelt(pfad)) {
        fehler.add('Badging-Icon-Pfad fehlt im Paket: $pfad');
      }
      if (!istKonventionellerIconPfad(pfad)) {
        fehler.add('Badging-Icon-Pfad ist kein Originalpfad: $pfad');
      }
    }
    final badgingAbis = nativeCodesAusBadging(badgingAusgabe);
    if (badgingAbis.isNotEmpty) {
      for (final abi in erforderlicheAbis) {
        if (!badgingAbis.contains(abi)) {
          fehler.add(
            'aapt2-Badging nennt ABI „$abi“ nicht in native-code '
            '(gefunden: ${(badgingAbis.toList()..sort()).join(', ')}).',
          );
        }
      }
    }
    meldungen.add('aapt2-Badging: minSdk=$badgingMinSdk, Icons=${iconPfade.length}');
  }

  // 4) Sound-Dateien (N6-3)
  var soundFehlt = false;
  for (final asset in erwarteteAudioAssets) {
    final pfad = 'assets/flutter_assets/$asset';
    if (!zip.enthaelt(pfad)) {
      fehler.add('Sound-Asset fehlt im APK: $pfad');
      soundFehlt = true;
    }
  }
  if (!soundFehlt) {
    meldungen.add('Sound-Assets: ${erwarteteAudioAssets.length}/4 gepackt');
  }

  // 5) Offline-Assets (15 Motive, 5 Sticker)
  final motive = zip.namen
      .where((n) => n.startsWith('assets/flutter_assets/assets/motives/'))
      .length;
  final sticker = zip.namen
      .where((n) => n.startsWith('assets/flutter_assets/assets/stickers/'))
      .length;
  if (motive != 15) {
    fehler.add('Puzzle-Motive im APK: $motive (erwartet: 15).');
  }
  if (sticker != 5) {
    fehler.add('Sticker im APK: $sticker (erwartet: 5).');
  }
  if (motive == 15 && sticker == 5) {
    meldungen.add('Offline-Assets: 15 Motive, 5 Sticker');
  }

  // 6) Native Bibliotheken (erforderliche ABIs + Konsistenz aller gepackten
  //    ABIs, damit keine halben Plugin-ABIs ohne libflutter.so/libapp.so
  //    oder ohne libsqlite3.so/libsentry.so entstehen – AP12)
  final libsJeAbi = zip.nativeBibliothekenJeAbi;
  for (final abi in (erforderlicheAbis.toList()..sort())) {
    final libs = libsJeAbi[abi];
    if (libs == null || libs.isEmpty) {
      fehler.add('Erforderliche ABI fehlt im APK: lib/$abi/');
      continue;
    }
    for (final pflicht in pflichtFlutterBibliotheken) {
      if (!libs.contains(pflicht)) {
        fehler.add('Native Bibliothek fehlt: lib/$abi/$pflicht');
      }
    }
  }
  final abis = libsJeAbi.keys.toList()..sort();
  for (final abi in abis) {
    final libs = libsJeAbi[abi]!;
    for (final pflicht in pflichtFlutterBibliotheken) {
      if (!libs.contains(pflicht) && !erforderlicheAbis.contains(abi)) {
        fehler.add(
          'Unvollständige ABI lib/$abi/ im APK ($pflicht fehlt; '
          'verwaiste Plugin-Bibliotheken würden beim Start abstürzen).',
        );
      }
    }
  }
  if (libsJeAbi.containsKey(abiArm64) && libsJeAbi.containsKey(abiArm32)) {
    final nurInArm64 = libsJeAbi[abiArm64]!.difference(libsJeAbi[abiArm32]!).toList()
      ..sort();
    final nurInArm32 = libsJeAbi[abiArm32]!.difference(libsJeAbi[abiArm64]!).toList()
      ..sort();
    if (nurInArm64.isNotEmpty) {
      fehler.add(
        'lib/$abiArm32/ fehlen native Bibliotheken gegenüber $abiArm64: '
        '${nurInArm64.join(', ')}',
      );
    }
    if (nurInArm32.isNotEmpty) {
      fehler.add(
        'lib/$abiArm64/ fehlen native Bibliotheken gegenüber $abiArm32: '
        '${nurInArm32.join(', ')}',
      );
    }
  }
  final abiDetails = <String>[];
  for (final abi in abis) {
    final libs = libsJeAbi[abi]!.toList()..sort();
    var compSumme = 0;
    for (final lib in libs) {
      compSumme += zip.komprimierteGroesse('lib/$abi/$lib') ?? 0;
    }
    final mb = (compSumme / (1000 * 1000)).toStringAsFixed(1);
    abiDetails.add('$abi (${libs.length} libs, $mb MB)');
  }
  meldungen.add('ABIs: ${abiDetails.join('; ')}');

  // 7) Signaturzustand & Größenbudget. Seit Issue #84 baut das Projekt das
  //    Release-APK ohne Schlüssel: Das Bau-Artefakt ist unsigniert, die
  //    Factory signiert es bei der Auslieferung. Ein signiertes Bau-Artefakt
  //    ist daher kein Fehler der Artefakt-Prüfung (minSdk, Icon, Rename …),
  //    sondern wird als Abweichung vom erwarteten Zustand gemeldet.
  if (zip.istUnsigniert) {
    meldungen.add(
      'Signatur: unsigniert (kein APK Signing Block, keine META-INF-'
      'Signaturdateien) – Signatur bei der Auslieferung',
    );
  } else {
    final teile = <String>[
      if (zip.istSigniert) 'APK Signing Block v2/v3',
      if (zip.signaturDateien.isNotEmpty) zip.signaturDateien.join(', '),
    ];
    meldungen.add(
      'Signatur: APK trägt eine Signatur (${teile.join('; ')}) – seit '
      'Issue #84 baut das Projekt ohne Schlüssel; Signatur bei der Auslieferung',
    );
  }

  if (apkBytes.length >= maxGroesseBytes) {
    final mb = (apkBytes.length / (1000 * 1000)).toStringAsFixed(1);
    fehler.add('APK-Größe $mb MB überschreitet Budget von 40 MB.');
  } else {
    final mb = (apkBytes.length / (1000 * 1000)).toStringAsFixed(1);
    meldungen.add('APK-Größe: $mb MB');
  }

  return ApkPruefErgebnis(fehler: fehler, meldungen: meldungen);
}
