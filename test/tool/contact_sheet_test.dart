import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/screens/book/sticker_art.dart';
import 'package:lernolino/screens/book/sticker_repository.dart';
import 'package:lernolino/screens/puzzle/motive_png.dart';
import 'package:lernolino/screens/puzzle/puzzle_repository.dart';

/// Baut Kontaktbögen nach `build/art_review/` – rein internes
/// Review-Werkzeug (kein App-Asset): die ausgelieferten Puzzle-Motive
/// (`assets/motives/`, seit Issue #44 die Owner-Bilder) und die
/// Sticker-Kunst-Malerei. Standardmäßig übersprungen:
///
/// ```sh
/// flutter test --dart-define=CONTACT_SHEET=true test/tool/contact_sheet_test.dart
/// ```
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final enabled =
      const bool.fromEnvironment('CONTACT_SHEET') ||
      Platform.environment['CONTACT_SHEET'] == '1';
  const skipReason = 'nur bei Bedarf: --dart-define=CONTACT_SHEET=true';

  test('Kontaktbogen Motive (4×4) und Sticker (farbig + Silhouette)', () async {
    final out = Directory('build/art_review')..createSync(recursive: true);

    // Motive: 4 Spalten × 4 Reihen, Zelle 250 px – die committeten PNGs,
    // synchron in Dart entpackt und gerastert (wie der Test-Modus der App;
    // `decodeImageFromPixelsSync` ist im Skia-Gerät der Test-Umgebung nicht
    // implementiert).
    const cell = 250.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, 1000, 1000));
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 1000, 1000),
      Paint()..color = const Color(0xFF3A3357),
    );
    for (final spec in PuzzleRepository().all) {
      final roh = dekodierePngRgba(File(spec.asset).readAsBytesSync());
      final image = rastereRgba(roh);
      final col = (spec.id - 1) % 4;
      final row = (spec.id - 1) ~/ 4;
      final offset = Offset(col * cell + 5, row * cell + 5);
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        offset & const Size(cell - 10, cell - 10),
        Paint()..filterQuality = FilterQuality.medium,
      );
      image.dispose();
    }
    await _write(out, 'motives.png', recorder, 1000, 1000);

    // Sticker: 5 farbige oben, 5 Silhouetten unten, Zelle 240 px.
    const sc = 240.0;
    final rec = ui.PictureRecorder();
    final stickerCanvas = Canvas(rec, const Rect.fromLTWH(0, 0, 1200, 520));
    stickerCanvas.drawRect(
      const Rect.fromLTWH(0, 0, 1200, 520),
      Paint()..color = const Color(0xFF3A3357),
    );
    for (final spec in StickerRepository().all) {
      for (var row = 0; row < 2; row++) {
        stickerCanvas.save();
        stickerCanvas.translate((spec.id - 1) * sc + 6, row * 260 + 6);
        StickerArtPainter(
          spec: spec,
          muted: row == 1,
        ).paint(stickerCanvas, Size.square(sc - 12));
        stickerCanvas.restore();
      }
    }
    await _write(out, 'stickers.png', rec, 1200, 520);
    stdout.writeln('+ ${out.path}/motives.png & stickers.png');
  }, skip: enabled ? false : skipReason);
}

Future<void> _write(
  Directory out,
  String name,
  ui.PictureRecorder recorder,
  int w,
  int h,
) async {
  final image = await recorder.endRecording().toImage(w, h);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  await File('${out.path}/$name').writeAsBytes(data!.buffer.asUint8List());
  image.dispose();
}
