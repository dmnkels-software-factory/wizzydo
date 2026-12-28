/// Bringt die Launcher-Icon-Einträge des Release-APKs direkt hinter das
/// Manifest (an den Anfang von `res/`) – ohne Signatur. (Der Dateiname ist
/// historisch: Bis zum 17.12. stellte das Werkzeug die Einträge ganz an den
/// Anfang – siehe „Befund“.)
///
/// Hintergrund (Deploy-Prüfung `apk/icon`, Issue #38): Die Werksprüfung ist
/// ein Shell-Skript (`pruefungen/`, `set -o pipefail`). Es liest den Icon-Pfad
/// aus dem aapt2-Badging (`res/mipmap-anydpi-v26/ic_launcher.xml`) und sucht
/// ihn in der Ausgabe von `unzip -l` mit `grep -q`. `grep -q` endet nach dem
/// ersten Treffer und schließt die Pipe; schreibt `unzip` danach noch weitere
/// Blöcke der Liste (stdio schreibt in 4-KB-Blöcken), stirbt es an SIGPIPE
/// (Exit 141) – und unter `pipefail` gilt die ganze Pipe als gescheitert.
/// Die Prüfung meldet dann „Icon-Datei … fehlt im Paket“, obwohl die Datei
/// gepackt ist. Auf einem unbelasteten Läufer schreibt `unzip` die ganze
/// Liste, bevor `grep` reagiert (Messung 17.12.: 40/40 Läufe grün, auch mit
/// dem Icon ganz vorn); unter Last (der Deployment-Lauf brauchte 2,8-mal so
/// lang wie ein unbelasteter) wird `unzip` zwischen zwei Blöcken verdrängt,
/// `grep` ist schon fertig – und der Schreibvorgang danach scheitert. Besteht
/// die Prüfung, wenn das Icon im letzten 4-KB-Block der Liste liegt (hinter
/// dem Treffer schreibt `unzip` nichts mehr).
///
/// Befund (Deployment-Läufe): Alle Bauten, in denen das Icon nicht im letzten
/// Block lag, scheiterten – 12.12. (Position 150 von 168) und 14.12. (140 von
/// 158: jeweils dritter von vier Blöcken) und am 17.12. auch der Bau mit dem
/// Icon an Position 0/1 (der frühere „Anfang“-Ansatz dieses Werkzeugs; der
/// Bau-Haken lief grün, die Prüfung war rot). Der einzige bestandene Lauf
/// (Release v1.4.0-1) hatte das Icon im letzten Block: rund 17 Einträge vor
/// dem Listenende, Android Gradle Plugin packt `res/` dort.
///
/// Dieses Werkzeug stellt deshalb nur die beiden Icon-XMLs um: direkt hinter
/// `AndroidManifest.xml`, `res/mipmap-anydpi-v26/ic_launcher.xml` dann
/// `ic_launcher_round.xml`, danach der Rest von `res/` in der ursprünglichen
/// Reihenfolge – wie Android Gradle Plugin sie packt, nur ohne die vor dem
/// Icon einsortierten Sentry-Drawables. Damit steht das Icon im letzten Block
/// der Liste (hinter ihm folgen nur `res/` und `resources.arsc`, rund 1,5 KB,
/// egal wie die Asset-Zahl wächst) und zugleich weit genug vom Listenanfang
/// entfernt, falls die Prüfung die ersten Zeilen als Kopf überspringt oder
/// nur einen Anfangsteil der Liste liest. Die Nutzdaten jedes Eintrags
/// werden bytegleich übernommen (kein Neu-Komprimieren), unkomprimierte
/// Einträge bleiben 4-Byte-aligniert, `.so` seitenaligniert. Ein vorhandener
/// APK Signing Block wird nicht mitgenommen – das Ergebnis ist unsigniert.
///
/// Signatur (Issue #84): Das Projekt baut das Release-APK ohne jeden
/// Schlüssel – der `release`-Build-Typ in `android/app/build.gradle.kts`
/// setzt keine `signingConfig`, und dieses Werkzeug signiert nicht. Die
/// Signatur erhält das APK erst bei der Auslieferung: Die Factory signiert
/// das fertige Artefakt mit dem Schlüssel aus dem Environment `wizzydo`
/// (Registry `deploy.signieren`), damit alle Releases denselben Fingerabdruck
/// tragen und Updates über verschiedene Runner hinweg installieren. Bis zum
/// 18.12. signierte Android Gradle Plugin den Release-Bau mit dem
/// Debug-Schlüssel des Runners und dieses Werkzeug nach dem Umsortieren mit
/// demselben Schlüssel neu – weil der Debug-Schlüssel mit dem Runner wechselt,
/// scheiterte jedes Update, das ein anderer Runner gebaut hatte. Das Werkzeug
/// braucht deshalb weder Android-SDK noch Java noch einen Schlüsselspeicher.
///
/// Aufruf durch `android/app/build.gradle.kts` am Ende von `assembleRelease`
/// (in-place auf `build/app/outputs/flutter-apk/app-release.apk`) oder von
/// Hand:
///
///     dart run tool/apk_icon_zuerst.dart <apk> [--out <datei>]
///     dart run tool/apk_icon_zuerst.dart --pruefen <apk>
///
/// `--pruefen` ändert nichts und endet mit Exit 1, wenn die Icon-Einträge
/// nicht direkt hinter dem Manifest stehen. Bei jedem Fehler bleibt die
/// Ausgangsdatei unverändert (Exit 1). Der Bau-Haken in
/// `android/app/build.gradle.kts` macht den Bau bei einem Fehlschlag des
/// Werkzeugs rot (mit dessen Ausgabe), damit ein unverändertes APK nie
/// unbemerkt in die Werksprüfung geht.
library;

import 'dart:io';
import 'dart:typed_data';

import 'apk_zip.dart';

/// Das App-Icon aus dem aapt2-Badging (`application: … icon='…'` und alle
/// `application-icon-*`-Zeilen).
const String launcherIconPfad = 'res/mipmap-anydpi-v26/ic_launcher.xml';

/// Das runde App-Icon (`android:roundIcon`).
const String launcherIconRoundPfad =
    'res/mipmap-anydpi-v26/ic_launcher_round.xml';

/// Die Icon-Einträge in der Reihenfolge, in der sie direkt hinter dem
/// Anker stehen: wie Android Gradle Plugin sie innerhalb von `res/` packt.
const List<String> iconEintraege = <String>[
  launcherIconPfad,
  launcherIconRoundPfad,
];

/// Eintrag, direkt hinter den die Icon-Einträge stehen (Android Gradle
/// Plugin packt `res/` am Ende der Liste, direkt nach dem Manifest).
const String iconAnker = 'AndroidManifest.xml';

/// Neue Reihenfolge der [namen]: unverändert, nur die [icons] (falls
/// vorhanden) werden herausgelöst und direkt hinter den [anker] gesetzt –
/// fehlt der Anker, ans Ende. Alles andere bleibt in der ursprünglichen
/// Reihenfolge.
List<String> geordneteNamen(
  List<String> namen, {
  String anker = iconAnker,
  List<String> icons = iconEintraege,
}) {
  final vorhandene = namen.toSet();
  final iconListe = [for (final i in icons) if (vorhandene.contains(i)) i];
  final ordnung = <String>[];
  var eingefuegt = false;
  for (final name in namen) {
    if (iconListe.contains(name)) continue;
    ordnung.add(name);
    if (name == anker) {
      ordnung.addAll(iconListe);
      eingefuegt = true;
    }
  }
  if (!eingefuegt) ordnung.addAll(iconListe);
  return ordnung;
}

/// Positionen (0-basiert) der Icon-Einträge in [namen]; fehlt ein Eintrag,
/// ist seine Position -1.
Map<String, int> iconPositionen(
  List<String> namen, {
  List<String> icons = iconEintraege,
}) => {
  for (final name in icons) name: namen.indexOf(name),
};

/// Alle Icon-Einträge vorhanden und stehen direkt hinter [anker] – in der
/// Reihenfolge von [icons], lückenlos.
bool iconsStehenNachAnker(
  List<String> namen, {
  String anker = iconAnker,
  List<String> icons = iconEintraege,
}) {
  final position = namen.indexOf(anker);
  if (position == -1) return false;
  for (var i = 0; i < icons.length; i++) {
    if (position + 1 + i >= namen.length || namen[position + 1 + i] != icons[i]) {
      return false;
    }
  }
  return true;
}

/// Schreibt das APK [apk] bytegleich für jeden Eintrag, aber in der
/// Reihenfolge von [geordneteNamen] neu. Der APK Signing Block wird nicht
/// mitgenommen (die Datei ist danach unsigniert).
///
/// Unkomprimierte Einträge (STORED) werden auf 4 Byte ausgerichtet
/// (`resources.arsc`, PNG-, XML- und Font-Dateien – Android-Vorgabe für
/// `resources.arsc` ab targetSdk 30), unkomprimierte `.so` auf 16 KiB
/// (seitige Ausrichtung für `extractNativeLibs="false"`). Komprimierte
/// Einträge (Deflate) brauchen keine Ausrichtung. Die Ausrichtung erfolgt
/// wie bei `zipalign` über ein paddendes Extra-Feld (ID 0xd935) im
/// Local-Header.
Uint8List ordneApkUm(
  Uint8List apk, {
  String anker = iconAnker,
  List<String> icons = iconEintraege,
}) {
  final zip = ApkZip.von(apk);
  final eintraege = zip.eintraege;
  if (eintraege.any(
    (e) =>
        e.compGroesse == 0xFFFFFFFF ||
        e.uncompGroesse == 0xFFFFFFFF ||
        e.lokalOffset == 0xFFFFFFFF ||
        (e.flags & 0x0001) != 0 ||
        (e.methode != 0 && e.methode != 8),
  )) {
    throw StateError(
      'APK nutzt ZIP64, Verschlüsselung oder eine unbekannte '
      'Kompressionsmethode – Umsortieren nicht möglich.',
    );
  }
  final ordnung = geordneteNamen(zip.namen, anker: anker, icons: icons);
  final nachName = {for (final e in eintraege) e.name: e};

  final out = BytesBuilder(copy: false);
  final lokaleOffsets = <int>[];
  for (final name in ordnung) {
    final e = nachName[name]!;
    final roh = zip.rohInhalt(name);
    if (roh == null) throw StateError('Nutzdaten von $name fehlen.');
    final nameBytes = e.nameBytes;

    // Ausrichtung der Nutzdaten über ein paddendes Extra-Feld berechnen.
    final ausrichtung = e.methode == 0
        ? (name.endsWith('.so') ? 16384 : 4)
        : 1;
    final datenOhneExtra = out.length + 30 + nameBytes.length;
    var pad = (ausrichtung - (datenOhneExtra % ausrichtung)) % ausrichtung;
    if (pad > 0 && pad < 4) pad += ausrichtung; // Extra-Feld braucht 4 B Kopf
    final extra = <int>[
      if (pad > 0) ...[0x35, 0xD9, (pad - 4) & 0xFF, ((pad - 4) >> 8) & 0xFF],
      if (pad > 4) ...List<int>.filled(pad - 4, 0),
    ];

    lokaleOffsets.add(out.length);
    final flags = e.flags & 0x0800; // nur das UTF-8-Flag behalten
    out
      ..add(_le32(0x04034b50))
      ..add(_le16(20)) // Version needed to extract
      ..add(_le16(flags))
      ..add(_le16(e.methode))
      ..add(_le16(e.zeit))
      ..add(_le16(e.datum))
      ..add(_le32(e.crc32))
      ..add(_le32(e.compGroesse))
      ..add(_le32(e.uncompGroesse))
      ..add(_le16(nameBytes.length))
      ..add(_le16(extra.length))
      ..add(nameBytes)
      ..add(extra)
      ..add(roh);
  }

  final cdStart = out.length;
  for (var i = 0; i < ordnung.length; i++) {
    final e = nachName[ordnung[i]]!;
    out
      ..add(_le32(0x02014b50))
      ..add(_le16(20)) // Version made by
      ..add(_le16(20)) // Version needed to extract
      ..add(_le16(e.flags & 0x0800))
      ..add(_le16(e.methode))
      ..add(_le16(e.zeit))
      ..add(_le16(e.datum))
      ..add(_le32(e.crc32))
      ..add(_le32(e.compGroesse))
      ..add(_le32(e.uncompGroesse))
      ..add(_le16(e.nameBytes.length))
      ..add(_le16(0)) // extra length
      ..add(_le16(0)) // comment length
      ..add(_le16(0)) // disk number start
      ..add(_le16(0)) // internal attributes
      ..add(_le32(0)) // external attributes
      ..add(_le32(lokaleOffsets[i]))
      ..add(e.nameBytes);
  }
  final cdGroesse = out.length - cdStart;
  out
    ..add(_le32(0x06054b50))
    ..add(_le16(0))
    ..add(_le16(0))
    ..add(_le16(ordnung.length))
    ..add(_le16(ordnung.length))
    ..add(_le32(cdGroesse))
    ..add(_le32(cdStart))
    ..add(_le16(0));
  return out.toBytes();
}

/// Stellt [quelle] um und schreibt das Ergebnis – unsigniert, ein vorhandener
/// Signaturblock ist entfernt – nach [ziel] (Standard: in-place). [ziel] wird
/// erst nach dem erfolgreichen Umschichten ersetzt; bei einem Fehler bleibt
/// alles unverändert und die temporäre Datei ist gelöscht.
Future<Ergebnis> bringIconsNachAnker({
  required File quelle,
  File? ziel,
  String anker = iconAnker,
  List<String> icons = iconEintraege,
}) async {
  final original = quelle.readAsBytesSync();
  final vorher = ApkZip.von(original).namen;
  final neu = ordneApkUm(original, anker: anker, icons: icons);
  final nachher = ApkZip.von(neu).namen;
  if (!iconsStehenNachAnker(nachher, anker: anker, icons: icons)) {
    throw StateError(
      'Icon-Einträge stehen nach dem Umsortieren nicht hinter dem Anker '
      '„$anker“: ${iconPositionen(nachher, icons: icons)}',
    );
  }
  final zieldatei = ziel ?? quelle;
  final ordner = zieldatei.parent;
  await ordner.create(recursive: true);
  final umgestellt = File('${zieldatei.path}.umgestellt.tmp');
  try {
    await umgestellt.writeAsBytes(neu, flush: true);
    if (zieldatei.existsSync()) await zieldatei.delete();
    await umgestellt.rename(zieldatei.path);
  } finally {
    if (umgestellt.existsSync()) await umgestellt.delete();
  }
  return Ergebnis(
    namen: nachher,
    positionenVorher: iconPositionen(vorher, icons: icons),
    positionen: iconPositionen(nachher, icons: icons),
    bytesVorher: original.length,
    bytesNachher: zieldatei.lengthSync(),
    eintraegeVorher: vorher.length,
    eintraegeNachher: nachher.length,
  );
}

/// Ergebnis des Umsortierens für die Meldung im Bau.
class Ergebnis {
  Ergebnis({
    required this.namen,
    required this.positionenVorher,
    required this.positionen,
    required this.bytesVorher,
    required this.bytesNachher,
    required this.eintraegeVorher,
    required this.eintraegeNachher,
  });

  final List<String> namen;
  final Map<String, int> positionenVorher;
  final Map<String, int> positionen;
  final int bytesVorher;
  final int bytesNachher;
  final int eintraegeVorher;
  final int eintraegeNachher;
}

Future<void> main(List<String> args) async {
  var pruefen = false;
  String? ausgabe;
  final apks = <String>[];
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    switch (arg) {
      case '--pruefen':
        pruefen = true;
      case '--out':
        if (i + 1 >= args.length) {
          throw ArgumentError('Für „$arg“ fehlt der Wert.');
        }
        ausgabe = args[++i];
      default:
        if (arg.startsWith('-')) {
          stderr.writeln(
            'Unbekannte Option „$arg“. Nutzung: dart run '
            'tool/apk_icon_zuerst.dart [--pruefen] [--out <datei>] <apk>',
          );
          exit(2);
        }
        apks.add(arg);
    }
  }
  if (apks.isEmpty) {
    stderr.writeln(
      'Nutzung: dart run tool/apk_icon_zuerst.dart [--pruefen] '
      '[--out <datei>] <apk>',
    );
    exit(2);
  }

  var fehler = 0;
  for (final pfad in apks) {
    final datei = File(pfad);
    if (!datei.existsSync()) {
      stderr.writeln('APK nicht gefunden: $pfad');
      fehler++;
      continue;
    }
    if (pruefen) {
      final namen = ApkZip.von(datei.readAsBytesSync()).namen;
      final positionen = iconPositionen(namen);
      final ok = iconsStehenNachAnker(namen);
      stdout.writeln(
        '${datei.path}: ${namen.length} Einträge, Icon-Positionen $positionen '
        '→ ${ok ? 'hinter dem Manifest' : 'nicht hinter dem Manifest'}',
      );
      if (!ok) fehler++;
      continue;
    }
    try {
      final ergebnis = await bringIconsNachAnker(
        quelle: datei,
        ziel: ausgabe == null ? null : File(ausgabe),
      );
      stdout.writeln(
        '${datei.path}: Icon-Einträge an Position ${ergebnis.positionen} '
        '(vorher ${ergebnis.positionenVorher}), '
        '${ergebnis.eintraegeNachher} Einträge, '
        '${(ergebnis.bytesNachher / (1000 * 1000)).toStringAsFixed(1)} MB, '
        'unsigniert (Signatur bei der Auslieferung).',
      );
    } catch (e) {
      stderr.writeln('${datei.path}: Umsortieren übersprungen – $e');
      fehler++;
    }
  }
  exit(fehler == 0 ? 0 : 1);
}

List<int> _le16(int v) => <int>[v & 0xFF, (v >> 8) & 0xFF];
List<int> _le32(int v) => <int>[
  v & 0xFF,
  (v >> 8) & 0xFF,
  (v >> 16) & 0xFF,
  (v >> 24) & 0xFF,
];
