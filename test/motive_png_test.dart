import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/screens/puzzle/motive_png.dart';
import 'package:lernolino/screens/puzzle/puzzle_repository.dart';

/// Unit-Tests des synchronen PNG-Ladens (`lib/screens/puzzle/motive_png.dart`),
/// mit dem der Test-Modus von `MotiveAssets` die echten Motiv-PNGs lädt
/// (Issue #44 AP2b): Die 15 ausgelieferten Motive dekodieren pixelgleich mit
/// der Engine, alle Zeilen-Filter und Farbtypen stimmen mit der Engine
/// überein, ein handgerechnetes Beispiel prüft Sub/Up unabhängig davon, die
/// Rasterung gibt die Pixel unverändert als Bild her, und nicht unterstützte
/// Dateien melden einen Fehler statt Unsinn zu liefern.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const signatur = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

  /// Premultipliziertes RGBA der Engine-Dekodierung (Referenz wie auf dem
  /// Gerät) – braucht den echten Event-Lauf.
  Future<Uint8List> engineRgba(ui.Image image) async {
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<Uint8List> engineDekodiert(Uint8List png) async {
    final codec = await ui.instantiateImageCodec(png);
    return engineRgba((await codec.getNextFrame()).image);
  }

  /// Die Pixel des Dekoders tragen gerades Alpha (wie im PNG); die Engine
  /// liefert sie premultipliziert. Für den Vergleich premultiplizieren wir
  /// mit Skias Rundung – Rundungs-Unterschiede bleiben möglich.
  Uint8List premul(Uint8List gerade) {
    final out = Uint8List(gerade.length);
    for (var i = 0; i < gerade.length; i += 4) {
      final a = gerade[i + 3];
      for (var k = 0; k < 3; k++) {
        out[i + k] = (gerade[i + k] * a + 127) ~/ 255;
      }
      out[i + 3] = a;
    }
    return out;
  }

  /// Größte Abweichung je Kanal zwischen zwei gleich großen RGBA-Puffern.
  int groessteAbweichung(Uint8List a, Uint8List b) {
    expect(a.length, b.length, reason: 'Puffer unterschiedlicher Länge');
    var max = 0;
    for (var i = 0; i < a.length; i++) {
      final d = (a[i] - b[i]).abs();
      if (d > max) max = d;
    }
    return max;
  }

  Uint8List chunk(String typ, List<int> daten) {
    final b = BytesBuilder()
      ..add((ByteData(4)..setUint32(0, daten.length)).buffer.asUint8List())
      ..add(typ.codeUnits)
      ..add(daten)
      ..add(
        (ByteData(
          4,
        )..setUint32(0, crc32(typ.codeUnits, daten))).buffer.asUint8List(),
      );
    return b.takeBytes();
  }

  /// Baut ein kleines nicht verflochtenes 8-Bit-PNG mit den gefilterten
  /// Zeilen [zeilen] (je Zeile: Filterbyte + Samples).
  Uint8List bauePng({
    required int breite,
    required int hoehe,
    required int farbtyp,
    required List<int> zeilen,
    int farbtiefe = 8,
    int verflechtung = 0,
    List<int>? palette,
    List<int>? transparenz,
  }) {
    final b = BytesBuilder()
      ..add(signatur)
      ..add(
        chunk('IHDR', [
          ..._u32(breite),
          ..._u32(hoehe),
          farbtiefe,
          farbtyp,
          0,
          0,
          verflechtung,
        ]),
      );
    if (palette != null) b.add(chunk('PLTE', palette));
    if (transparenz != null) b.add(chunk('tRNS', transparenz));
    b
      ..add(chunk('IDAT', ZLibEncoder().convert(zeilen)))
      ..add(chunk('IEND', const []));
    return b.takeBytes();
  }

  group('Die 15 ausgelieferten Motive dekodieren wie die Engine', () {
    for (final spec in PuzzleRepository().all) {
      test('${spec.asset}: 1024 × 1024, RGBA wie die Engine', () async {
        final png = File(spec.asset).readAsBytesSync();
        final bild = dekodierePngRgba(png);

        expect(bild.width, 1024);
        expect(bild.height, 1024);
        expect(bild.rgba.length, 1024 * 1024 * 4);

        final referenz = await engineDekodiert(png);
        // Skia rundet die Premultiplikation beim Dekodieren; unser
        // premultipliziertes Ergebnis darf davon um höchstens 1 je Kanal abweichen.
        expect(
          groessteAbweichung(premul(bild.rgba), referenz),
          lessThanOrEqualTo(1),
          reason: '${spec.asset}: Pixel weichen von der Engine-Dekodierung ab',
        );
      });
    }

    test(
      'über alle 15 Motive: weniger als 1 Promille der Kanäle weicht ab',
      () async {
        var abweichend = 0, gesamt = 0;
        for (final spec in PuzzleRepository().all) {
          final png = File(spec.asset).readAsBytesSync();
          final bild = premul(dekodierePngRgba(png).rgba);
          final referenz = await engineDekodiert(png);
          for (var i = 0; i < bild.length; i++) {
            if (bild[i] != referenz[i]) abweichend++;
          }
          gesamt += bild.length;
        }
        expect(abweichend, lessThan(gesamt ~/ 1000));
      },
    );
  });

  group('Zeilen-Filter und Farbtypen (Referenz: Engine-Dekodierung)', () {
    /// 3×2 RGBA-Pixel (ohne Filterbytes) mit halbtransparenten Werten.
    final pixel = <int>[
      200, 10, 30, 255, 20, 200, 40, 128, 0, 0, 0, 255, //
      90, 90, 90, 255, 1, 2, 3, 0, 250, 250, 250, 200,
    ];
    const zeile = 12;

    /// Dieselben Pixel, jede Zeile mit Filter [filter] kodiert.
    List<int> gefiltert(int filter) {
      final zeilen = <int>[];
      for (var y = 0; y < 2; y++) {
        zeilen.add(filter);
        for (var i = 0; i < zeile; i++) {
          final index = y * zeile + i;
          final links = i >= 4 ? pixel[index - 4] : 0;
          final oben = y > 0 ? pixel[index - zeile] : 0;
          final obenLinks = y > 0 && i >= 4 ? pixel[index - zeile - 4] : 0;
          final roh = switch (filter) {
            1 => pixel[index] - links,
            2 => pixel[index] - oben,
            3 => pixel[index] - ((links + oben) >> 1),
            _ => pixel[index] - _paeth(links, oben, obenLinks),
          };
          zeilen.add(roh & 0xFF);
        }
      }
      return zeilen;
    }

    /// Der Dekoder darf von der Engine (premultipliziert) um höchstens 1 je
    /// Kanal abweichen.
    Future<void> stimmtMitEngine(Uint8List png, String wo) async {
      final bild = dekodierePngRgba(png);
      expect(
        groessteAbweichung(premul(bild.rgba), await engineDekodiert(png)),
        lessThanOrEqualTo(1),
        reason: '$wo: Pixel weichen von der Engine ab',
      );
    }

    test('RGBA (Farbtyp 6) ohne Filter', () async {
      final png = bauePng(
        breite: 3,
        hoehe: 2,
        farbtyp: 6,
        zeilen: [0, ...pixel.sublist(0, zeile), 0, ...pixel.sublist(zeile)],
      );
      await stimmtMitEngine(png, 'RGBA');
      final bild = dekodierePngRgba(png);
      // Pixel 1 bleibt mit geradem Alpha unverändert.
      expect(bild.rgba.sublist(4, 8), [20, 200, 40, 128]);
    });

    test('RGB (Farbtyp 2) wird zu opakem RGBA', () async {
      final png = bauePng(
        breite: 2,
        hoehe: 2,
        farbtyp: 2,
        // Zeile 0: (255,0,0), (0,255,0); Zeile 1: (10,20,30), (200,200,200).
        zeilen: [0, 255, 0, 0, 0, 255, 0, 0, 10, 20, 30, 200, 200, 200],
      );
      await stimmtMitEngine(png, 'RGB');
      final bild = dekodierePngRgba(png);
      expect(bild.rgba.sublist(0, 4), [255, 0, 0, 255]);
      expect(bild.rgba.sublist(8, 12), [10, 20, 30, 255]);
      expect(bild.rgba.sublist(12, 16), [200, 200, 200, 255]);
    });

    test('Grau (Farbtyp 0) und Grau + Alpha (Farbtyp 4)', () async {
      final grau = bauePng(
        breite: 2,
        hoehe: 1,
        farbtyp: 0,
        zeilen: [0, 7, 250],
      );
      await stimmtMitEngine(grau, 'Grau');
      expect(dekodierePngRgba(grau).rgba, [7, 7, 7, 255, 250, 250, 250, 255]);

      final grauAlpha = bauePng(
        breite: 2,
        hoehe: 1,
        farbtyp: 4,
        zeilen: [0, 200, 128, 100, 255],
      );
      await stimmtMitEngine(grauAlpha, 'Grau + Alpha');
      expect(dekodierePngRgba(grauAlpha).rgba, [
        200,
        200,
        200,
        128,
        100,
        100,
        100,
        255,
      ]);
    });

    test('Palette (Farbtyp 3) mit tRNS', () async {
      final png = bauePng(
        breite: 3,
        hoehe: 1,
        farbtyp: 3,
        palette: [255, 0, 0, 0, 255, 0, 0, 0, 255],
        transparenz: [255, 128, 0],
        zeilen: [0, 0, 1, 2],
      );
      await stimmtMitEngine(png, 'Palette');
      expect(dekodierePngRgba(png).rgba, [
        255,
        0,
        0,
        255,
        0,
        255,
        0,
        128,
        0,
        0,
        255,
        0,
      ]);
    });

    test(
      'Sub-, Up-, Average- und Paeth-Filter ergeben dieselben Pixel',
      () async {
        final referenz = dekodierePngRgba(
          bauePng(
            breite: 3,
            hoehe: 2,
            farbtyp: 6,
            zeilen: [0, ...pixel.sublist(0, zeile), 0, ...pixel.sublist(zeile)],
          ),
        ).rgba;
        for (final filter in const <int>[1, 2, 3, 4]) {
          final png = bauePng(
            breite: 3,
            hoehe: 2,
            farbtyp: 6,
            zeilen: gefiltert(filter),
          );
          final bild = dekodierePngRgba(png);
          expect(
            groessteAbweichung(premul(bild.rgba), await engineDekodiert(png)),
            lessThanOrEqualTo(1),
            reason: 'Filter $filter (Engine)',
          );
          expect(bild.rgba, referenz, reason: 'Filter $filter (ungefiltert)');
        }
      },
    );
  });

  test('Handgerechnetes Beispiel: Sub- und Up-Filter', () {
    // 2 × 2 RGBA. Zeile 0 mit Filter Sub, Zeile 1 mit Filter Up.
    final png = bauePng(
      breite: 2,
      hoehe: 2,
      farbtyp: 6,
      zeilen: [
        1, 10, 20, 30, 255, 5, 5, 5, 0, //
        2, 1, 1, 1, 0, 240, 0, 0, 0,
      ],
    );
    final bild = dekodierePngRgba(png);
    expect(bild.width, 2);
    expect(bild.height, 2);
    // Zeile 0 (Sub): (10,20,30,255) und (10+5, 20+5, 30+5, 255+0).
    // Zeile 1 (Up):  (11,21,31,255) und (15+240=255, 25, 35, 255).
    expect(bild.rgba, [
      10, 20, 30, 255, 15, 25, 35, 255, //
      11, 21, 31, 255, 255, 25, 35, 255,
    ]);
  });

  group('Rasterung: die Pixel landen unverändert im Bild', () {
    test(
      'kleines Bild mit Alpha: rastereRgba gibt die dekodierten Pixel her',
      () async {
        final png = bauePng(
          breite: 3,
          hoehe: 2,
          farbtyp: 6,
          zeilen: [
            0, 200, 10, 30, 255, 20, 200, 40, 128, 0, 0, 0, 255, //
            0, 90, 90, 90, 255, 1, 2, 3, 0, 250, 250, 250, 200,
          ],
        );
        final roh = dekodierePngRgba(png);
        final image = rastereRgba(roh);
        expect((image.width, image.height), (3, 2));
        // Skia premultipliziert die Farbstopps beim Rastern (in Gleitkomma) –
        // gegen unser premultipliziertes Ergebnis sind höchstens 2 je Kanal
        // Rundungs-Unterschied zulässig.
        expect(
          groessteAbweichung(await engineRgba(image), premul(roh.rgba)),
          lessThanOrEqualTo(2),
        );
      },
    );

    test('ladePngSync: echtes Motiv synchron als 1024-px-Bild, Pixel wie die Engine', () async {
      final spec = PuzzleRepository().all[2];
      final uhr = Stopwatch()..start();
      final image = ladePngSync(
        spec.asset,
      ); // kein await: die Funktion ist synchron.
      final dauer = uhr.elapsedMilliseconds;
      expect((image.width, image.height), (1024, 1024));
      final referenz = premul(
        dekodierePngRgba(File(spec.asset).readAsBytesSync()).rgba,
      );
      expect(
        groessteAbweichung(await engineRgba(image), referenz),
        lessThanOrEqualTo(2),
      );
      // ignore: avoid_print
      print('ladePngSync ${spec.asset}: $dauer ms');
    });
  });

  group('Nicht unterstützte oder kaputte Dateien melden einen Fehler', () {
    test('keine PNG-Signatur', () {
      expect(
        () => dekodierePngRgba(Uint8List.fromList(List<int>.filled(64, 0x23))),
        throwsA(isA<FormatException>()),
      );
    });

    test('zu kurz', () {
      expect(
        () => dekodierePngRgba(Uint8List.fromList(signatur)),
        throwsA(isA<FormatException>()),
      );
    });

    test('16 Bit je Sample', () {
      expect(
        () => dekodierePngRgba(
          bauePng(
            breite: 1,
            hoehe: 1,
            farbtyp: 6,
            farbtiefe: 16,
            zeilen: [0, 0, 0, 0, 0, 0, 0, 0],
          ),
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('verflochten (Adam7)', () {
      expect(
        () => dekodierePngRgba(
          bauePng(
            breite: 1,
            hoehe: 1,
            farbtyp: 6,
            verflechtung: 1,
            zeilen: [0, 0, 0, 0, 0],
          ),
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('IDAT zu kurz für die Bildgröße', () {
      expect(
        () => dekodierePngRgba(
          bauePng(breite: 4, hoehe: 4, farbtyp: 6, zeilen: [0, 0, 0, 0, 0]),
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('Chunk reicht über das Dateiende', () {
      // IEND (12 Bytes), das CRC des IDAT-Chunks und vier IDAT-Bytes fehlen:
      // Die Längenangabe des IDAT-Chunks zeigt hinter das Dateiende.
      final png = bauePng(
        breite: 1,
        hoehe: 1,
        farbtyp: 6,
        zeilen: [0, 1, 2, 3, 4],
      );
      expect(
        () => dekodierePngRgba(Uint8List.sublistView(png, 0, png.length - 20)),
        throwsA(isA<FormatException>()),
      );
    });

    test('fehlende Datei: ladePngSync wirft eine FileSystemException', () {
      expect(
        () => ladePngSync('assets/motives/fehlt.png'),
        throwsA(isA<FileSystemException>()),
      );
    });
  });
}

int _paeth(int a, int b, int c) {
  final p = a + b - c;
  final pa = (p - a).abs(), pb = (p - b).abs(), pc = (p - c).abs();
  if (pa <= pb && pa <= pc) return a;
  if (pb <= pc) return b;
  return c;
}

/// 32-Bit-Wert big-endian als vier Bytes (IHDR-Felder).
List<int> _u32(int wert) => [
  (wert >> 24) & 0xFF,
  (wert >> 16) & 0xFF,
  (wert >> 8) & 0xFF,
  wert & 0xFF,
];

/// CRC-32 (PNG) über Chunk-Typ und Daten.
int crc32(List<int> a, List<int> b) {
  var crc = 0xFFFFFFFF;
  for (final byte in <int>[...a, ...b]) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}
