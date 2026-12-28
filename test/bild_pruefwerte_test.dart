import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

/// Prüfsummenliste `test/bild_pruefwerte.json` (Issue #44, AP4 – Annahme A1
/// der Spezifikation): Nach dem Entfernen des Lieferordners gibt es keine
/// Vorlagen mehr im Repo; die Liste führt deshalb für jede übernommene Datei
/// (15 Launcher-Icon-PNGs, 15 Puzzle-Motive) sowie für die fünf Münzen und die
/// sieben Geldscheine des Spielgelds (Quelle `docs/design/quellen/geld.py`)
/// den SHA-256 der Zieldatei. Dagegen prüfen die
/// Abnahmetests `icon_`, `motive_` und `muenzen_abnahme_test` die
/// Bytegleichheit; dieser Wachtest hält die Liste selbst intakt:
///
/// - Form: `dateien` ist eine Map Zielpfad → SHA-256 (64 Hex-Zeichen,
///   Kleinschreibung), wie die Abnahmetests sie lesen;
/// - vollständig: jeder Dichte-Ordner `mipmap-*` mit seinen drei Icon-Dateien,
///   `motive_01.png` … `motive_15.png`, die fünf Münzen und die sieben Scheine;
/// - stimmig: jeder Eintrag zeigt auf eine vorhandene PNG-Datei, deren
///   SHA-256 genau dem Eintrag entspricht – tauscht jemand ein Bild aus,
///   fällt das hier auf, nicht erst in der Abnahme;
/// - aufgeräumt: der Lieferordner `design/neue-bilder/` existiert nicht mehr.
///
/// `pubspec.yaml` liest dieser Test absichtlich nicht als Text (AP10-24b,
/// `test/testsuite_wachtest_test.dart`).
void main() {
  const pruefwertePfad = 'test/bild_pruefwerte.json';
  const resDir = 'android/app/src/main/res';
  const lieferOrdner = 'design/neue-bilder';

  const pngMagic = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  final hex = RegExp(r'^[0-9a-f]{64}$');

  /// Alle Dichte-Ordner `mipmap-*` (ohne `mipmap-anydpi-v26`, das nur die
  /// Adaptive-Icon-XMLs hält) – dieselbe Sicht wie die Abnahme.
  Set<String> mipmapOrdner() => {
    for (final e in Directory(resDir).listSync())
      if (e is Directory) e.uri.pathSegments.where((s) => s.isNotEmpty).last,
  }.where((n) => n.startsWith('mipmap-') && n != 'mipmap-anydpi-v26').toSet();

  group('Prüfsummenliste test/bild_pruefwerte.json (Issue #44, AP4)', () {
    late Map<String, String> dateien;

    setUpAll(() {
      expect(
        File(pruefwertePfad).existsSync(),
        isTrue,
        reason: '$pruefwertePfad fehlt – AP4 legt sie vor dem Entfernen des '
            'Lieferordners an (Annahme A1).',
      );
      final Object? wurzel = jsonDecode(File(pruefwertePfad).readAsStringSync());
      expect(wurzel, isA<Map<String, dynamic>>(), reason: pruefwertePfad);
      final Object? roh = (wurzel as Map)['dateien'];
      expect(roh, isA<Map<String, dynamic>>(), reason: 'Schlüssel "dateien"');
      dateien = {
        for (final eintrag in (roh as Map).entries)
          eintrag.key as String: eintrag.value as String,
      };
    });

    test('führt die Icon-PNGs jedes mipmap-Ordners, die 15 Motive, die fünf '
        'Münzen und die sieben Scheine – Zielpfad → SHA-256', () {
      final erwartet = <String>{
        for (final ordner in mipmapOrdner()) ...[
          '$resDir/$ordner/ic_launcher.png',
          '$resDir/$ordner/ic_launcher_round.png',
          '$resDir/$ordner/ic_launcher_foreground.png',
        ],
        for (var i = 1; i <= 15; i++)
          'assets/motives/motive_${i.toString().padLeft(2, '0')}.png',
        'assets/ui/muenze_c10.png',
        'assets/ui/muenze_c20.png',
        'assets/ui/muenze_c50.png',
        'assets/ui/muenze_e1.png',
        'assets/ui/muenze_e2.png',
        'assets/ui/schein_5.png',
        'assets/ui/schein_10.png',
        'assets/ui/schein_20.png',
        'assets/ui/schein_50.png',
        'assets/ui/schein_100.png',
        'assets/ui/schein_200.png',
        'assets/ui/schein_500.png',
      };
      expect(
        dateien.keys.toSet(),
        erwartet,
        reason: 'Prüfsummenliste weicht vom erwarteten Bestand ab. Mehr: '
            '${dateien.keys.toSet().difference(erwartet).toList()..sort()}; '
            'weniger: ${erwartet.difference(dateien.keys.toSet()).toList()..sort()}',
      );
    });

    test('jeder Eintrag ist ein SHA-256 (64 Hex-Zeichen, klein) einer '
        'vorhandenen PNG-Datei mit genau dieser Prüfsumme', () {
      for (final eintrag in dateien.entries) {
        final pfad = eintrag.key;
        final soll = eintrag.value;
        expect(hex.hasMatch(soll), isTrue, reason: '$pfad: kein SHA-256 ($soll)');
        final datei = File(pfad);
        expect(datei.existsSync(), isTrue, reason: '$pfad fehlt');
        final bytes = datei.readAsBytesSync();
        expect(
          bytes.length,
          greaterThan(24),
          reason: '$pfad ist zu kurz für eine PNG',
        );
        expect(
          bytes.sublist(0, 8),
          pngMagic,
          reason: '$pfad ist keine PNG-Datei',
        );
        final ist = sha256.convert(bytes).toString();
        expect(
          ist,
          soll,
          reason: '$pfad weicht von der Prüfsumme ab ($ist statt $soll) – '
              'übernommene Bilder werden nicht neu gezeichnet, skaliert, '
              'umgefärbt oder neu kodiert; nach einer Änderung am Spielgeld '
              '(geld.py) wird die Liste nachgezogen.',
        );
      }
    });

    test('der Lieferordner design/neue-bilder/ ist entfernt', () {
      expect(
        Directory(lieferOrdner).existsSync(),
        isFalse,
        reason: '$lieferOrdner ist nach der Übernahme zu entfernen (AP4).',
      );
    });
  });
}
