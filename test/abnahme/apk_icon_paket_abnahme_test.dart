import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import 'apk_ressourcen_leser.dart';
import 'apk_voraussetzung.dart';

/// Abnahme – Deploy-Prüfung `apk/icon` / „Icon-Pfade im Release-APK“
/// (Issue #24, Bugfix nach dem Deployment-Lauf vom 07.12.; Hintergrund des
/// Adaptive Icons seit Issue #44).
///
/// Nutzer-Ablauf: Der Owner lädt das Release-APK `app-release.apk` aus dem
/// GitHub-Release, sideloadet es auf Fire HD 10 / Lenovo M10 Plus – und der
/// Launcher zeigt das Wizzydo-Icon. In der Testumgebung „keine“ gibt es kein
/// Gerät und keinen Launcher; der Weg wird deshalb auf der Ebene nachgebildet,
/// die den Launcher speist: das echte Artefakt (APK) und die Auflösung des
/// App-Icons durch das Paket-System (`aapt2 dump badging` – dieselbe Quelle,
/// aus der die Artefakt-Prüfung apk/icon der Factory den Icon-Pfad liest).
///
/// Hintergrund: Im 1.5.0-Bau vom 07.12. hatte aapt2 alle Ressourcenpfade auf
/// Hash-Namen gekürzt (`res/mipmap-anydpi-v26/ic_launcher.xml` → `res/BW.xml`).
/// Die Datei war gepackt, die Deploy-Prüfung apk/icon meldete aber „Icon-Datei
/// res/BW.xml fehlt im Paket“ und der Release wurde nicht veröffentlicht.
/// Frühere Releases lagen unter ihren Originalpfaden und bestanden. Dieser
/// Test sichert den Vertrag am Artefakt, damit das nicht wieder bis zum
/// Deployment auffällt:
///
/// - „Das APK hat ein App-Icon“: Badging nennt `application-icon-<Dichte>`
///   für alle Standarddichten und `icon='…'` der Anwendung.
/// - „und es liegt im Paket“: jeder dieser Pfade ist eine Datei im APK.
/// - „unter lesbaren Originalpfaden“: die Icon-Pfade tragen
///   `ic_launcher…` unter `res/mipmap-…/`, das Paket enthält keine gekürzten
///   `res/XX.ext`-Einträge (Ressourcen-Optimierung aus).
/// - „Launcher rendert es scharf“: Vordergrund und Legacy-PNGs liegen je
///   Dichte unter Originalpfaden.
/// - „Hintergrund ist dunkles Lila“ (Issue #44, Kriterium 2): Das im Paket
///   kompilierte Adaptive Icon verweist auf die Farbressource
///   `@color/ic_launcher_background`, und die Ressourcentabelle des APK
///   (`resources.arsc`) löst sie auf #3A2490 – der Weg, den der Launcher
///   geht. Das frühere Gradient-Drawable (`res/drawable/
///   ic_launcher_background.xml`) ist nicht mehr im Paket.
///
/// Das APK wird nicht gebaut: Der Vorbau der Factory stellt es bereit; fehlt
/// es, überspringt sich der Test mit Begründung (kein eigener Bau im
/// Testlauf). Die Prüfung am frisch gebauten Artefakt übernimmt zusätzlich die
/// Artefakt-Prüfung apk/icon der Factory.
void main() {
  const apkPfad = apkStandardPfad;
  const hintergrundFarbe = 0x3A2490;

  group('Abnahme apk/icon (Issue #24, Bugfix Icon-Pfade im Release-APK)', () {
    test(
      '„Sideload auf dem Tablet“: Das Paket-System löst ein App-Icon auf und '
      'die Icon-Datei liegt im Paket – für alle Dichten (Spiegel der '
      'Artefakt-Prüfung apk/icon)',
      () async {
        final apk = File(apkPfad);
        if (!apk.existsSync()) {
          markTestSkipped(
            'Kein Release-APK unter $apkPfad – dieser Test baut nicht; '
            'der Vorbau der Factory stellt das Artefakt, seine Prüfung '
            'übernimmt die Artefakt-Prüfung apk/icon.',
          );
          return;
        }
        final aapt2 = _findeAapt2();
        if (aapt2 == null) {
          markTestSkipped(
            'Kein aapt2 im Android-SDK (build-tools) – das Badging des APK '
            'ist ohne SDK nicht lesbar.',
          );
          return;
        }

        // So wie der Launcher das Icon des Pakets über das Paket-System
        // auflöst: aapt2 liest Manifest und resources.arsc des APK.
        final badging = await Process.run(aapt2, ['dump', 'badging', apkPfad]);
        expect(
          badging.exitCode,
          0,
          reason: 'aapt2 dump badging schlug fehl: ${badging.stderr}',
        );
        final ausgabe = badging.stdout as String;

        // „Das APK hat ein App-Icon“ – für jede Standarddichte eines
        // Tablets (mdpi bis xxxhdpi) und als Adaptive Icon (65534).
        final iconJeDichte = _leseIconJeDichte(ausgabe);
        final anwendungsIcon = _leseAnwendungsIcon(ausgabe);
        expect(
          iconJeDichte.keys,
          containsAll(['160', '240', '320', '480', '640', '65534']),
          reason: 'Badging nennt nicht für jede Dichte ein App-Icon.',
        );
        expect(
          anwendungsIcon,
          isNotNull,
          reason: 'Badging nennt kein icon= für die Anwendung.',
        );

        // „und es liegt im Paket“ – jeder aufgelöste Pfad ist eine Datei im
        // APK. (Dies ist die Prüfung, die am 07.12. mit res/BW.xml scheiterte.)
        final zip = ZipDecoder().decodeBytes(apk.readAsBytesSync());
        final aufgeloestePfade = {...iconJeDichte.values, ?anwendungsIcon};
        for (final pfad in aufgeloestePfade) {
          expect(
            zip.findFile(pfad),
            isNotNull,
            reason: 'Icon-Datei $pfad fehlt im Paket (Badging nennt sie).',
          );
        }
      },
    );

    test('„Launcher zeigt das Icon“: Icon-Pfade im Paket sind lesbare '
        'Originalpfade (keine gekürzten Hash-Namen), Adaptive-Icon-Ebenen und '
        'Legacy-PNGs liegen je Dichte', () {
      final apk = File(apkPfad);
      if (!apk.existsSync()) {
        markTestSkipped(
          'Kein Release-APK unter $apkPfad – dieser Test baut nicht; '
          'der Vorbau der Factory stellt das Artefakt.',
        );
        return;
      }
      final zip = ZipDecoder().decodeBytes(apk.readAsBytesSync());
      final dateien = zip.files.map((f) => f.name).toSet();

      // Adaptive Icon (Android 8+, minSdk 28) – das ist das Icon, das der
      // Launcher auf Fire HD 10 und Lenovo M10 Plus tatsächlich lädt.
      const adaptiveIcon = 'res/mipmap-anydpi-v26/ic_launcher.xml';
      const rundIcon = 'res/mipmap-anydpi-v26/ic_launcher_round.xml';
      expect(
        dateien,
        containsAll([adaptiveIcon, rundIcon]),
        reason:
            'Adaptive Icon liegt nicht unter seinem Originalpfad '
            '(res/mipmap-anydpi-v26/…) im Paket – gekürzte Hash-Pfade '
            '(z. B. res/BW.xml) lassen die Artefakt-Prüfung apk/icon '
            'scheitern (Deployment-Lauf 07.12.).',
      );

      // Kein gekürzter Ressourcen-Pfad im ganzen Paket: Die
      // Ressourcen-Optimierung von aapt2 ist aus (android/
      // gradle.properties: enableResourceOptimizations=false).
      final gekuerzt = dateien.where(_istGekuerzterPfad).toList()..sort();
      expect(
        gekuerzt,
        isEmpty,
        reason:
            'Gekürzte Ressourcen-Pfade im Paket – Icon-Pfade sind dann '
            'nicht mehr stabil (apk/icon): $gekuerzt',
      );

      // Adaptive-Icon-Ebenen: Vordergrund sowie Rund-Icon in jeder Dichte,
      // die ein Legacy-Icon hat – der Launcher wählt die passende Dichte
      // scharf. (Den Hintergrund prüft der eigene Test unten über die
      // Ressourcentabelle: Seit Issue #44 ist er die Farbressource
      // `@color/ic_launcher_background` in resources.arsc, keine Datei.)
      final dichteVerzeichnis = RegExp(
        r'^res/(mipmap-(mdpi|hdpi|xhdpi|xxhdpi|xxxhdpi)[^/]*)/',
      );
      final legacyJeDichte = <String, String>{};
      for (final name in dateien) {
        if (!name.endsWith('/ic_launcher.png')) continue;
        final m = dichteVerzeichnis.firstMatch(name);
        if (m != null) legacyJeDichte[m.group(2)!] = m.group(1)!;
      }
      expect(
        legacyJeDichte.keys,
        containsAll(['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']),
        reason:
            'Legacy-Icon-PNGs fehlen in einer Dichte unter Originalpfaden: '
            '${legacyJeDichte.keys.toList()..sort()}',
      );
      for (final verzeichnis in legacyJeDichte.values) {
        for (final name in [
          'ic_launcher_foreground.png',
          'ic_launcher_round.png',
        ]) {
          expect(
            dateien,
            contains('res/$verzeichnis/$name'),
            reason: 'res/$verzeichnis/$name fehlt im Paket.',
          );
        }
      }
    });

    test('„Homescreen zeigt das Symbol auf dunkellilam Grund“: Das kompilierte '
        'Adaptive Icon des APK verweist auf die Farbressource '
        'ic_launcher_background = #3A2490 (Issue #44, Kriterium 2) und der '
        'Vordergrund auf das Wizzy-Bild – das alte Gradient-Drawable ist weg', () {
      final apk = File(apkPfad);
      if (!apk.existsSync()) {
        markTestSkipped(
          'Kein Release-APK unter $apkPfad – dieser Test baut nicht; '
          'der Vorbau der Factory stellt das Artefakt.',
        );
        return;
      }
      final zip = ZipDecoder().decodeBytes(apk.readAsBytesSync());
      final dateien = zip.files.map((f) => f.name).toSet();

      // Ressourcentabelle des Pakets lesen – dieselbe Quelle, aus der der
      // Launcher `@color/ic_launcher_background` auflöst.
      final arsc = zip.findFile('resources.arsc');
      expect(
        arsc,
        isNotNull,
        reason:
            'resources.arsc fehlt im Paket – der Launcher könnte keine '
            'Ressource des Adaptive Icons auflösen.',
      );
      final tabelle = leseRessourcenTabelle(
        Uint8List.fromList(arsc!.content as List<int>),
      );
      final farbe = tabelle.values.where(
        (e) => e.typ == 'color' && e.schluessel == 'ic_launcher_background',
      );
      expect(
        farbe,
        hasLength(1),
        reason:
            'Farbressource color/ic_launcher_background fehlt in '
            'resources.arsc (gefunden: ${tabelle.values.where((e) => e.typ == 'color').toList()}).',
      );
      expect(
        farbe.single.rgb,
        hintergrundFarbe,
        reason:
            'color/ic_launcher_background muss #3A2490 sein, ist '
            '${farbe.single.rgb == null ? farbe.single : rgbAlsHex(farbe.single.rgb!)}.',
      );

      // Beide Adaptive Icons (quadratisch und rund) – wie der Launcher sie
      // liest: Hintergrund = genau diese Farbressource, Vordergrund = das
      // Wizzy-Bild @mipmap/ic_launcher_foreground.
      for (final name in const [
        'res/mipmap-anydpi-v26/ic_launcher.xml',
        'res/mipmap-anydpi-v26/ic_launcher_round.xml',
      ]) {
        final eintrag = zip.findFile(name);
        expect(
          eintrag,
          isNotNull,
          reason:
              '$name fehlt im Paket – der Launcher hätte kein Adaptive Icon.',
        );
        final xml = Uint8List.fromList(eintrag!.content as List<int>);
        final hintergrund = loeseXmlRessource(
          xml,
          'background',
          'drawable',
          tabelle,
        );
        expect(
          hintergrund,
          isNotNull,
          reason:
              '$name: <background android:drawable> verweist auf keine '
              'Ressource der Tabelle.',
        );
        expect(
          hintergrund!.schluessel,
          'ic_launcher_background',
          reason:
              '$name: Hintergrund muss ic_launcher_background sein '
              '(ist ${hintergrund.typ}/${hintergrund.schluessel}).',
        );
        expect(
          hintergrund.rgb,
          hintergrundFarbe,
          reason:
              '$name: Hintergrundfarbe muss #3A2490 sein, ist '
              '${hintergrund.rgb == null ? hintergrund : rgbAlsHex(hintergrund.rgb!)}.',
        );

        final vordergrund =
            loeseXmlRessource(xml, 'inset', 'drawable', tabelle) ??
            loeseXmlRessource(xml, 'foreground', 'drawable', tabelle);
        expect(
          vordergrund,
          isNotNull,
          reason:
              '$name: <foreground> verweist auf keine Ressource der Tabelle.',
        );
        expect(
          vordergrund!.schluessel,
          'ic_launcher_foreground',
          reason:
              '$name: Vordergrund muss das Wizzy-Bild @mipmap/'
              'ic_launcher_foreground sein (ist ${vordergrund.typ}/${vordergrund.schluessel}).',
        );
        expect(
          vordergrund.typ,
          'mipmap',
          reason:
              '$name: Vordergrund muss aus @mipmap kommen, nicht aus '
              '@drawable (altes Vektor-Icon).',
        );
      }

      // Das frühere Gradient-Drawable des N2-Icons ist nicht mehr im Paket –
      // der Hintergrund lebt nur noch als Farbressource.
      expect(
        dateien,
        isNot(contains('res/drawable/ic_launcher_background.xml')),
        reason:
            'Das alte Gradient-Drawable ic_launcher_background.xml liegt '
            'noch im Paket – es würde den #3A2490-Grund überdecken.',
      );
    });
  });
}

/// Alle `application-icon-<Dichte>:'pfad'`-Zeilen des Badgings.
Map<String, String> _leseIconJeDichte(String badging) {
  final ergebnis = <String, String>{};
  for (final zeile in badging.split('\n')) {
    final m = RegExp(r"^application-icon-(\d+):'([^']+)'")
        .firstMatch(zeile.trim());
    if (m != null) ergebnis[m.group(1)!] = m.group(2)!;
  }
  return ergebnis;
}

/// Pfad hinter `icon='…'` der `application:`-Zeile.
String? _leseAnwendungsIcon(String badging) {
  for (final zeile in badging.split('\n')) {
    if (!zeile.startsWith('application:')) continue;
    final m = RegExp(r"\bicon='([^']+)'").firstMatch(zeile);
    if (m != null) return m.group(1)!;
  }
  return null;
}

/// Neueste build-tools-Version mit aapt2 (numerisch nach Versionsteilen).
String? _findeAapt2() {
  final sdk = findeAndroidSdk();
  if (sdk == null) return null;
  final buildTools = Directory('$sdk/build-tools');
  if (!buildTools.existsSync()) return null;
  final versionen =
      buildTools.listSync().whereType<Directory>().map((d) => d.path).toList()
        ..sort(
          (a, b) => _vergleicheVersionen(
            _versionSchluessel(b),
            _versionSchluessel(a),
          ),
        );
  for (final version in versionen) {
    final kandidat = '$version/aapt2';
    if (File(kandidat).existsSync()) return kandidat;
  }
  return null;
}

List<int> _versionSchluessel(String pfad) {
  final name = pfad.split(Platform.pathSeparator).last;
  return name
      .split('.')
      .map(
        (teil) =>
            int.tryParse(RegExp(r'\d+').firstMatch(teil)?.group(0) ?? '') ?? 0,
      )
      .toList();
}

/// Vergleicht zwei Versionsschlüssel Teil für Teil (fallend: neuere zuerst).
int _vergleicheVersionen(List<int> a, List<int> b) {
  for (var i = 0; i < a.length && i < b.length; i++) {
    if (a[i] != b[i]) return a[i] - b[i];
  }
  return a.length - b.length;
}

/// Gekürzte Hash-Pfad (aapt2-Ressourcen-Optimierung): Datei direkt unter
/// `res/` mit ein bis drei Zeichen Namen, z. B. `res/BW.xml`.
bool _istGekuerzterPfad(String name) =>
    RegExp(r'^res/[A-Za-z0-9_]{1,3}\.[a-z]+$').hasMatch(name);
