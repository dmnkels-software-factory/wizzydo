import 'dart:io' as io;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Synchron dekodiertes PNG: Pixel in **geradem** (nicht premultipliziertem)
/// RGBA, wie im PNG gespeichert – Bytes R, G, B, A je Pixel, zeilenweise von
/// oben links.
class PngRohbild {
  const PngRohbild({
    required this.width,
    required this.height,
    required this.rgba,
  });

  /// Breite in Pixeln (IHDR).
  final int width;

  /// Höhe in Pixeln (IHDR).
  final int height;

  /// `width * height * 4` Bytes, RGBA mit geradem Alpha.
  final Uint8List rgba;
}

/// Lädt ein PNG **synchron** als zeichenbares [ui.Image] – der Weg des
/// Test-Modus ([MotiveAssets]) an der Engine-Dekodierung vorbei: Die Engine
/// liefert dekodierte Bilder (`instantiateImageCodec`, `getNextFrame`,
/// `decodeImageFromPixels`) erst über den echten Event-Lauf, der unter der
/// Fake-Async-Umgebung von Widget-Tests still steht; `decodeImageFromPixelsSync`
/// ist im Skia-Gerät der Test-Umgebung nicht implementiert. Synchron gehen nur
/// [dekodierePngRgba] (reines Dart) und die Rasterung eines Bilds
/// ([rastereRgba]) – auf dem Gerät läuft stattdessen die Engine-Dekodierung.
///
/// [dateiPfad] liegt unter `flutter test` im Paketordner (Arbeitsverzeichnis
/// der Tests). Nicht unterstützte oder kaputte Dateien werfen eine
/// [FormatException] bzw. [io.FileSystemException]; der Aufrufer fällt dann
/// auf die Malerei zurück.
ui.Image ladePngSync(String dateiPfad) =>
    rastereRgba(dekodierePngRgba(io.File(dateiPfad).readAsBytesSync()));

/// Rastert [roh] in ein [ui.Image] – pixelgenau und synchron: Jede Bildzeile
/// wird als 1 px hoher Balken mit einem linearen Farbverlauf gemalt, dessen
/// Farbstopps an den Pixelgrenzen liegen (jeder Pixel doppelt, vor und nach
/// seiner Kante) – dazwischen ist die Farbe konstant, Skia rundet nicht.
/// `Picture.toImageSync` ist neben `Picture.toImage` die einzige Bild-Erzeugung,
/// die ohne den echten Event-Lauf auskommt. Die Alpha wird von Skia
/// premultipliziert, wie bei der Engine-Dekodierung.
ui.Image rastereRgba(PngRohbild roh) {
  final breite = roh.width, hoehe = roh.height;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(
    recorder,
    ui.Rect.fromLTWH(0, 0, breite.toDouble(), hoehe.toDouble()),
  );
  final paint = ui.Paint()..isAntiAlias = false;
  final farben = List<ui.Color>.filled(breite * 2, const ui.Color(0x00000000));
  final stopps = Float64List(breite * 2);
  for (var y = 0; y < hoehe; y++) {
    final zeile = y * breite * 4;
    for (var x = 0; x < breite; x++) {
      final q = zeile + x * 4;
      final farbe = ui.Color.fromARGB(
        roh.rgba[q + 3],
        roh.rgba[q],
        roh.rgba[q + 1],
        roh.rgba[q + 2],
      );
      farben[2 * x] = farbe;
      farben[2 * x + 1] = farbe;
      stopps[2 * x] = x / breite;
      stopps[2 * x + 1] = (x + 1) / breite;
    }
    paint.shader = ui.Gradient.linear(
      ui.Offset(0, y.toDouble()),
      ui.Offset(breite.toDouble(), y.toDouble()),
      farben,
      stopps,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(0, y.toDouble(), breite.toDouble(), 1),
      paint,
    );
  }
  return recorder.endRecording().toImageSync(breite, hoehe);
}

/// Dekodiert ein PNG **synchron** in gerades RGBA – rein in Dart: `dart:io`-
/// zlib entpackt die IDAT-Daten, die Zeilen-Filter werden per Hand gelöst.
///
/// Unterstützt werden nicht verflochtene PNGs mit 8 Bit je Sample und den
/// Farbtypen Grau (0), RGB (2), Palette (3), Grau + Alpha (4) und RGBA (6) –
/// alle ausgelieferten Puzzle-Motive sind RGBA. Alles andere wirft
/// [FormatException]. CRC-Summen werden nicht geprüft.
PngRohbild dekodierePngRgba(Uint8List bytes) {
  const signatur = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  if (bytes.length < signatur.length + 12 + 13 + 12) {
    throw const FormatException('PNG ist zu kurz für Signatur, IHDR und IEND');
  }
  for (var i = 0; i < signatur.length; i++) {
    if (bytes[i] != signatur[i]) {
      throw FormatException('keine PNG-Signatur (Byte $i)', bytes[i]);
    }
  }

  final view = ByteData.sublistView(bytes);
  var position = signatur.length;
  var breite = 0, hoehe = 0;
  var farbtiefe = 0, farbtyp = -1, verflechtung = -1;
  var hatIhdr = false;
  Uint8List? palette;
  Uint8List? transparenz;
  final idat = BytesBuilder(copy: false);

  while (position + 8 <= bytes.length) {
    final laenge = view.getUint32(position);
    final anfang = position + 8;
    if (anfang + laenge + 4 > bytes.length) {
      throw const FormatException('PNG-Chunk reicht über das Dateiende');
    }
    final typ = String.fromCharCodes(bytes, position + 4, anfang);
    if (typ == 'IHDR') {
      if (hatIhdr) throw const FormatException('doppeltes IHDR');
      if (laenge != 13) {
        throw const FormatException('IHDR ist nicht 13 Bytes lang');
      }
      hatIhdr = true;
      breite = view.getUint32(anfang);
      hoehe = view.getUint32(anfang + 4);
      farbtiefe = bytes[anfang + 8];
      farbtyp = bytes[anfang + 9];
      if (bytes[anfang + 10] != 0) {
        throw const FormatException('unbekannte Kompressions-Methode');
      }
      if (bytes[anfang + 11] != 0) {
        throw const FormatException('unbekannte Filter-Methode');
      }
      verflechtung = bytes[anfang + 12];
    } else if (typ == 'PLTE') {
      palette = Uint8List.sublistView(bytes, anfang, anfang + laenge);
    } else if (typ == 'tRNS') {
      transparenz = Uint8List.sublistView(bytes, anfang, anfang + laenge);
    } else if (typ == 'IDAT') {
      idat.add(Uint8List.sublistView(bytes, anfang, anfang + laenge));
    } else if (typ == 'IEND') {
      break;
    }
    position = anfang + laenge + 4;
  }
  if (!hatIhdr) throw const FormatException('PNG ohne IHDR');
  if (breite <= 0 || hoehe <= 0) {
    throw FormatException('PNG mit leerer Bildgröße ($breite × $hoehe)');
  }
  if (farbtiefe != 8) {
    throw FormatException(
      'PNG mit $farbtiefe Bit je Sample – nur 8 Bit unterstützt',
    );
  }
  if (verflechtung != 0) {
    throw const FormatException(
      'verflochtenes PNG (Adam7) – nicht unterstützt',
    );
  }
  final samples = switch (farbtyp) {
    0 => 1,
    2 => 3,
    3 => 1,
    4 => 2,
    6 => 4,
    _ => throw FormatException('PNG mit unbekanntem Farbtyp $farbtyp'),
  };
  if (farbtyp == 3 && palette == null) {
    throw const FormatException('Paletten-PNG ohne PLTE');
  }

  final roh = io.ZLibDecoder().convert(idat.takeBytes());
  final zeilenBytes = breite * samples;
  if (roh.length < hoehe * (zeilenBytes + 1)) {
    throw FormatException(
      'IDAT entpackt zu ${roh.length} Bytes – erwartet werden mindestens '
      '${hoehe * (zeilenBytes + 1)}',
    );
  }

  final rgba = Uint8List(breite * hoehe * 4);
  var vorherige = Uint8List(zeilenBytes); // Zeile −1 ist laut PNG alles Null.
  var zeile = Uint8List(zeilenBytes);
  for (var y = 0; y < hoehe; y++) {
    final anfang = y * (zeilenBytes + 1);
    final filter = roh[anfang];
    for (var i = 0; i < zeilenBytes; i++) {
      final wert = roh[anfang + 1 + i];
      final links = i >= samples ? zeile[i - samples] : 0;
      final oben = vorherige[i];
      final obenLinks = i >= samples ? vorherige[i - samples] : 0;
      zeile[i] =
          (switch (filter) {
            0 => wert,
            1 => wert + links,
            2 => wert + oben,
            3 => wert + ((links + oben) >> 1),
            4 => wert + _paeth(links, oben, obenLinks),
            _ => throw FormatException(
              'unbekannter Zeilen-Filter $filter in Zeile $y',
            ),
          }) &
          0xFF;
    }

    final ziel = y * breite * 4;
    switch (farbtyp) {
      case 6:
        // RGBA: Zeile unverändert übernehmen.
        rgba.setRange(ziel, ziel + breite * 4, zeile);
      case 2:
        for (var x = 0; x < breite; x++) {
          final q = x * 3, z = ziel + x * 4;
          rgba[z] = zeile[q];
          rgba[z + 1] = zeile[q + 1];
          rgba[z + 2] = zeile[q + 2];
          rgba[z + 3] = 0xFF;
        }
      case 0:
        for (var x = 0; x < breite; x++) {
          final z = ziel + x * 4;
          final g = zeile[x];
          rgba[z] = g;
          rgba[z + 1] = g;
          rgba[z + 2] = g;
          rgba[z + 3] = 0xFF;
        }
      case 4:
        for (var x = 0; x < breite; x++) {
          final q = x * 2, z = ziel + x * 4;
          rgba[z] = zeile[q];
          rgba[z + 1] = zeile[q];
          rgba[z + 2] = zeile[q];
          rgba[z + 3] = zeile[q + 1];
        }
      case 3:
        for (var x = 0; x < breite; x++) {
          final eintrag = zeile[x];
          if (eintrag * 3 + 2 >= palette!.length) {
            throw FormatException('Paletten-Index $eintrag außerhalb der PLTE');
          }
          final z = ziel + x * 4;
          rgba[z] = palette[eintrag * 3];
          rgba[z + 1] = palette[eintrag * 3 + 1];
          rgba[z + 2] = palette[eintrag * 3 + 2];
          rgba[z + 3] = eintrag < (transparenz?.length ?? 0)
              ? transparenz![eintrag]
              : 0xFF;
        }
    }

    final tmp = vorherige;
    vorherige = zeile;
    zeile = tmp;
  }
  return PngRohbild(width: breite, height: hoehe, rgba: rgba);
}

/// Paeth-Predictor (PNG-Spezifikation, Filtertyp 4).
int _paeth(int a, int b, int c) {
  final p = a + b - c;
  final pa = (p - a).abs();
  final pb = (p - b).abs();
  final pc = (p - c).abs();
  if (pa <= pb && pa <= pc) return a;
  if (pb <= pc) return b;
  return c;
}
