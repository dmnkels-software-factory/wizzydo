import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/art/icon_art.dart';

/// Prüft das Launcher-Icon (Issue #44 – vom Owner freigegebene Wizzy-Bilder)
/// in jedem Testlauf:
///
/// - Vollständigkeit der Android-Ressourcen (Legacy-/Rund-Icons 48 dp und
///   Adaptive-Icon-Vordergrund 108 dp in allen Dichten, Adaptive-Icon-XMLs,
///   Farbressource `ic_launcher_background`, Manifest-Referenzen),
/// - Bytegleichheit der committeten PNGs mit den gelieferten Bildern aus
///   `design/neue-bilder/` (solange der Ordner existiert; danach gegen die
///   SHA-256-Werte der Prüfsummenliste `test/bild_pruefwerte.json`, AP4),
/// - das Adaptive Icon: Hintergrund `#3A2490` als Farbressource, Vordergrund
///   per `inset` eingebunden (die Bilder selbst werden nie verändert),
/// - Wizzy vollständig in der sicheren Zone (66/108): die Hutspitze und die
///   Füße im gelieferten Vordergrund-Bild liegen nach der Einpassung durch
///   das `inset` innerhalb des 66-dp-Kreises um die Mitte,
/// - das Ersetztsein des früheren Candy-Icons (transparente Ecken der
///   Legacy-Icons, deckender Vordergrund) und
/// - den APK-Packagingvertrag (exakter res/-Bestand, genau eine
///   Icon-Verdrahtung im Manifest).
///
/// Die APK selbst kann `flutter test` nicht öffnen (AAPT2 benennt Ressourcen
/// im Paket um); minSdk und Icon-Pfade prüft der Bau-Schritt (apk/minsdk,
/// apk/icon, `dart run tool/verify_apk.dart`).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const resDir = 'android/app/src/main/res';
  const lieferOrdner = 'design/neue-bilder/android/app/src/main/res';
  const pruefwertePfad = 'test/bild_pruefwerte.json';
  const manifestPath = 'android/app/src/main/AndroidManifest.xml';

  group('Icon-Ressourcen (Issue #44)', () {
    test('Legacy-, Rund-Icon (48 dp) und Vordergrund-Layer (108 dp) liegen in allen Dichten in korrekter Pixelgröße', () {
      for (final entry in IconArt.densities.entries) {
        final dir = '$resDir/mipmap-${entry.key}';
        final legacyPx = IconArt.legacyPx(entry.value);
        final layerPx = IconArt.layerPx(entry.value);
        _expectPngSize(File('$dir/ic_launcher.png'), legacyPx, legacyPx);
        _expectPngSize(File('$dir/ic_launcher_round.png'), legacyPx, legacyPx);
        _expectPngSize(File('$dir/ic_launcher_foreground.png'), layerPx, layerPx);
      }
    });

    test('in den mipmap-Verzeichnissen liegt nichts außer den Icon-Dateien', () {
      for (final density in IconArt.densities.keys) {
        final names = Directory('$resDir/mipmap-$density')
            .listSync()
            .map((e) => e.uri.pathSegments.last)
            .toSet();
        expect(
          names,
          {'ic_launcher.png', 'ic_launcher_round.png', 'ic_launcher_foreground.png'},
          reason: 'mipmap-$density enthält unerwartete Dateien: $names',
        );
      }
      final adaptive = Directory('$resDir/mipmap-anydpi-v26')
          .listSync()
          .map((e) => e.uri.pathSegments.last)
          .toSet();
      expect(adaptive, {'ic_launcher.xml', 'ic_launcher_round.xml'});
    });

    test('die 15 Icon-PNGs sind bytegleich mit den gelieferten Bildern (unverändert übernommen)', () {
      // Referenz: solange der Lieferordner existiert, die Vorlagen darin;
      // nach dem Entfernen (AP4) die Prüfsummenliste (Annahme A1).
      if (!Directory(lieferOrdner).existsSync()) {
        final pruefwerte = _lesePruefwerte(File(pruefwertePfad));
        for (final density in IconArt.densities.keys) {
          for (final name in const [
            'ic_launcher.png',
            'ic_launcher_round.png',
            'ic_launcher_foreground.png',
          ]) {
            final pfad = '$resDir/mipmap-$density/$name';
            final ziel = File(pfad).readAsBytesSync();
            expect(
              pruefwerte,
              contains(pfad),
              reason: 'Prüfsummenliste $pruefwertePfad enthält $pfad nicht.',
            );
            final ist = sha256.convert(ziel).toString();
            expect(
              ist,
              pruefwerte[pfad],
              reason: 'mipmap-$density/$name weicht von der Prüfsumme der '
                  'Vorlage ab ($ist statt ${pruefwerte[pfad]}) – Bilder dürfen '
                  'nicht neu gezeichnet, skaliert oder neu kodiert werden.',
            );
          }
        }
        return;
      }
      for (final density in IconArt.densities.keys) {
        for (final name in const [
          'ic_launcher.png',
          'ic_launcher_round.png',
          'ic_launcher_foreground.png',
        ]) {
          final ziel = File('$resDir/mipmap-$density/$name').readAsBytesSync();
          final vorlage = File('$lieferOrdner/mipmap-$density/$name').readAsBytesSync();
          expect(
            ziel,
            orderedEquals(vorlage),
            reason: 'mipmap-$density/$name weicht von der Vorlage ab '
                '(${ziel.length} vs. ${vorlage.length} Bytes) – Bilder dürfen '
                'nicht neu gezeichnet, skaliert oder neu kodiert werden.',
          );
        }
      }
    });

    test('beide Adaptive-Icon-XMLs nutzen die Farbressource als Hintergrund und den Vordergrund per inset', () {
      for (final name in ['ic_launcher.xml', 'ic_launcher_round.xml']) {
        final xml = File('$resDir/mipmap-anydpi-v26/$name').readAsStringSync();
        expect(xml, contains('<adaptive-icon'), reason: name);
        expect(xml, contains('<background android:drawable="@color/ic_launcher_background"/>'), reason: name);
        expect(
          xml,
          isNot(contains('@drawable/ic_launcher_background')),
          reason: '$name referenziert noch das alte Gradient-Drawable.',
        );
        expect(xml, contains('<inset'), reason: name);
        expect(xml, contains('android:drawable="@mipmap/ic_launcher_foreground"'), reason: name);
        for (final seite in const ['Left', 'Top', 'Right', 'Bottom']) {
          expect(
            xml,
            contains('android:inset$seite="${IconArt.vordergrundInsetDp}dp"'),
            reason: '$name: inset$seite muss ${IconArt.vordergrundInsetDp}dp sein',
          );
        }
      }
    });

    test('values/colors.xml hält #3A2490 als ic_launcher_background', () {
      final xml = File('$resDir/values/colors.xml').readAsStringSync();
      expect(
        RegExp(r'<color\s+name="ic_launcher_background">#3A2490</color>').hasMatch(xml),
        isTrue,
        reason: 'Farbressource ic_launcher_background (#3A2490) fehlt:\n$xml',
      );
    });

    test('das Manifest nutzt das Icon samt roundIcon – genau eine Verdrahtung je Sorte', () {
      final manifest = File(manifestPath).readAsStringSync();
      expect(RegExp(r'android:icon\s*=').allMatches(manifest).length, 1);
      expect(RegExp(r'android:roundIcon\s*=').allMatches(manifest).length, 1);
      expect(manifest, contains('android:icon="@mipmap/ic_launcher"'));
      expect(manifest, contains('android:roundIcon="@mipmap/ic_launcher_round"'));
      expect(manifest, isNot(contains('activity-alias')));
    });

    test('res/ enthält ausschließlich die erwarteten Dateien – keine Alt-Drawables, keine konkurrierenden Icon-Quellen', () {
      final expected = <String>{
        'drawable-v21/launch_background.xml',
        'drawable/launch_background.xml',
        'mipmap-anydpi-v26/ic_launcher.xml',
        'mipmap-anydpi-v26/ic_launcher_round.xml',
        'values-night/styles.xml',
        'values/colors.xml',
        'values/styles.xml',
        for (final density in IconArt.densities.keys) ...[
          'mipmap-$density/ic_launcher.png',
          'mipmap-$density/ic_launcher_foreground.png',
          'mipmap-$density/ic_launcher_round.png',
        ],
      };
      final actual = <String>{
        for (final file in Directory(resDir).listSync(recursive: true).whereType<File>())
          file.path.substring(file.path.indexOf('res/') + 4),
      };
      expect(
        actual,
        expected,
        reason:
            'res/ weicht vom erwarteten Bestand ab. Mehr: ${actual.difference(expected).toList()}; '
            'weniger: ${expected.difference(actual).toList()}',
      );
    });
  });

  group('Adaptive Icon: Wizzy vollständig in der sicheren Zone (66/108)', () {
    test('das inset verkleinert den Vordergrund genau auf die sichtbare 72-dp-Fläche', () {
      // Kleiner: der Bildrand läge innen sichtbar (Rahmen aus der Farbfläche);
      // größer: Wizzy unnötig klein. 18 dp = (108 − 72) / 2 ist die Android-Vorgabe
      // für den unsichtbaren Rand.
      expect(
        IconArt.vordergrundInsetDp,
        (IconArt.layerSize - IconArt.sichtbareKante) ~/ 2,
        reason: 'inset muss den Rand des 108-dp-Layers (18 dp) treffen.',
      );
    });

    test(
        'Hutspitze und Füße des gelieferten Vordergrunds liegen nach dem inset innerhalb des 66-dp-Kreises',
        () async {
      // Pixelmaß des xxxhdpi-Vordergrunds (108 dp → 432 px, 4 px je dp).
      const px = 432;
      const center = px / 2;
      final bytes = await _decodeToRgba('$resDir/mipmap-xxxhdpi/ic_launcher_foreground.png');
      expect(bytes.length, px * px * 4, reason: 'Vordergrund xxxhdpi muss 432×432 px sein');

      // Einpassung aus dem Drawable: Skalierung (108 − 2·inset)/108 um die Mitte.
      final xml = File('$resDir/mipmap-anydpi-v26/ic_launcher.xml').readAsStringSync();
      final insets = RegExp(r'android:inset(?:Left|Top|Right|Bottom)="(\d+)dp"')
          .allMatches(xml)
          .map((m) => int.parse(m.group(1)!))
          .toSet();
      expect(insets, hasLength(1), reason: 'inset muss auf allen vier Seiten gleich sein: $xml');
      final scale = (IconArt.layerSize - 2 * insets.single) / IconArt.layerSize;
      final radiusPx = IconArt.safeZone / 2 * (px / IconArt.layerSize);

      double abstandNachInset(int x, int y) =>
          math.sqrt(math.pow(x + 0.5 - center, 2) + math.pow(y + 0.5 - center, 2)) * scale;

      // Hutspitze: oberstes dunkelblaues Pixel im mittleren Band (der
      // Hintergrund darüber ist der helle Lila-Schein).
      int? hutSpitzeY;
      for (var y = 0; y < px && hutSpitzeY == null; y++) {
        for (var x = 200; x < 232; x++) {
          final (r, g, b, a) = _pixel(bytes, px, x, y);
          if (a > 128 && r < 90 && g < 90 && b < 160) {
            hutSpitzeY = y;
            break;
          }
        }
      }
      expect(hutSpitzeY, isNotNull, reason: 'Keine Hutspitze (dunkelblau) im Vordergrund gefunden.');
      expect(
        abstandNachInset(center.toInt(), hutSpitzeY!),
        lessThan(radiusPx),
        reason: 'Die Hutspitze ragt nach dem inset über die sichere Zone hinaus.',
      );

      // Füße: orangefarbene Pixel im unteren mittleren Band – der äußerte
      // Punkt von Wizzy. Ohne inset lägen sie bei rund 45 dp von der Mitte,
      // also außerhalb des 33-dp-Radius.
      var maxFussAbstand = 0.0;
      var fussPixel = 0;
      for (var y = px ~/ 2; y < px; y++) {
        for (var x = 160; x < 272; x++) {
          final (r, g, b, a) = _pixel(bytes, px, x, y);
          if (a > 128 && r > 215 && g > 110 && g < 200 && b < 110) {
            fussPixel++;
            final d = abstandNachInset(x, y);
            if (d > maxFussAbstand) maxFussAbstand = d;
          }
        }
      }
      expect(fussPixel, greaterThan(20), reason: 'Keine Füße (orange) im Vordergrund gefunden.');
      expect(
        maxFussAbstand,
        lessThan(radiusPx),
        reason: 'Die Füße ragen nach dem inset (Skalierung $scale) über die sichere '
            'Zone hinaus (${maxFussAbstand.toStringAsFixed(1)} px von ${radiusPx.toStringAsFixed(1)} px).',
      );
    });
  });

  group('Committete Icon-PNGs: neues Wizzy-Bild statt Candy-Icon', () {
    test('die Legacy-Icons haben transparente Ecken (abgerundete Form) – das alte Icon war vollflächig', () async {
      for (final entry in IconArt.densities.entries) {
        final px = IconArt.legacyPx(entry.value);
        for (final name in ['ic_launcher.png', 'ic_launcher_round.png']) {
          final bytes = await _decodeToRgba('$resDir/mipmap-${entry.key}/$name');
          for (final (x, y) in [(1, 1), (px - 2, 1), (1, px - 2), (px - 2, px - 2)]) {
            expect(
              _alpha(bytes, px, x, y),
              0,
              reason: '${entry.key}/$name: Ecke ($x,$y) muss transparent sein',
            );
          }
          // Bildmitte deckend und lila (dunkler Grund der Wizzy-Grafik), nicht
          // Türkis/Gelb des früheren Candy-Icons.
          final (r, g, b, a) = _pixel(bytes, px, px ~/ 2, px ~/ 2);
          expect(a, 255, reason: '${entry.key}/$name: Mitte muss deckend sein');
          expect(b, greaterThan(r), reason: '${entry.key}/$name: Mitte muss ins Lila gehen (RGB $r,$g,$b)');
        }
      }
    });

    test('der Vordergrund ist deckend (vollflächiges Bild mit eigenem Lila-Grund)', () async {
      const px = 432;
      final bytes = await _decodeToRgba('$resDir/mipmap-xxxhdpi/ic_launcher_foreground.png');
      for (final (x, y) in [(0, 0), (px - 1, 0), (0, px - 1), (px - 1, px - 1)]) {
        expect(_alpha(bytes, px, x, y), 255, reason: 'Vordergrund-Pixel ($x,$y) muss deckend sein');
      }
    });
  });
}

(int, int, int, int) _pixel(Uint8List bytes, int px, int x, int y) {
  final i = (y * px + x) * 4;
  return (bytes[i], bytes[i + 1], bytes[i + 2], bytes[i + 3]);
}

/// Liest die Prüfsummenliste `test/bild_pruefwerte.json` (Annahme A1) als
/// Zielpfad → SHA-256; Einträge ohne 64 Hex-Zeichen zählt sie nicht.
Map<String, String> _lesePruefwerte(File datei) {
  expect(
    datei.existsSync(),
    isTrue,
    reason: '${datei.path} fehlt – ohne Lieferordner ist die Bytegleichheit '
        'nur über die Prüfsummenliste prüfbar.',
  );
  final hex = RegExp(r'^[0-9a-fA-F]{64}$');
  final Object? roh = jsonDecode(datei.readAsStringSync());
  expect(roh, isA<Map<String, dynamic>>(), reason: datei.path);
  final Object? dateien = (roh as Map)['dateien'];
  expect(dateien, isA<Map<String, dynamic>>(), reason: 'Schlüssel "dateien"');
  return {
    for (final eintrag in (dateien as Map).entries)
      if (eintrag.value is String && hex.hasMatch(eintrag.value as String))
        eintrag.key as String: (eintrag.value as String).toLowerCase(),
  };
}

int _alpha(Uint8List bytes, int px, int x, int y) => bytes[(y * px + x) * 4 + 3];

/// Dekodiert eine committete PNG-Datei zu RGBA (Dateisystem, nicht Bundle).
Future<Uint8List> _decodeToRgba(String path) async {
  final file = File(path);
  expect(file.existsSync(), isTrue, reason: '$path fehlt');
  final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
  final frame = await codec.getNextFrame();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
  frame.image.dispose();
  return data!.buffer.asUint8List();
}

/// Prüft PNG-Signatur und IHDR-Kantenlänge (ohne Dekodierung).
void _expectPngSize(File file, int width, int height) {
  expect(file.existsSync(), isTrue, reason: '${file.path} fehlt');
  final bytes = file.readAsBytesSync();
  const magic = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  expect(bytes.length, greaterThan(24), reason: '${file.path} ist zu kurz');
  for (var i = 0; i < magic.length; i++) {
    expect(bytes[i], magic[i], reason: '${file.path} ist kein PNG (Byte $i)');
  }
  expect(String.fromCharCodes(bytes.sublist(12, 16)), 'IHDR', reason: file.path);
  final view = ByteData.sublistView(bytes, 16, 24);
  expect(view.getUint32(0), width, reason: '${file.path}: IHDR-Breite');
  expect(view.getUint32(4), height, reason: '${file.path}: IHDR-Höhe');
}
