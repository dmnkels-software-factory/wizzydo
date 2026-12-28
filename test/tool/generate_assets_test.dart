import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/screens/book/sticker_art.dart';
import 'package:lernolino/screens/book/sticker_repository.dart';

/// Generiert die Sticker-PNG-Assets des Prototyps (AP5) aus der
/// Kunst-Malerei.
///
/// Die App selbst lädt im Betrieb nur die committeten PNGs – dieses Werkzeug
/// ist deren Quelle. Es läuft standardmäßig **übersprungen** und wird nur bei
/// Änderungen an `StickerArtPainter` bewusst ausgeführt:
///
/// ```sh
/// flutter test --dart-define=GENERATE_ASSETS=true test/tool/generate_assets_test.dart
/// ```
///
/// Danach die erzeugten Dateien sichten (z. B. `git diff --stat assets/`) und
/// bewusst mitcommitten. Existenz, Größe und Dekodierbarkeit der Assets prüft
/// `test/assets_test.dart` in jedem Lauf.
///
/// Die 15 Puzzle-Motive unter `assets/motives/` werden hier **nicht** mehr
/// geschrieben: Seit Issue #44 sind sie die bytegleich übernommenen Bilder des
/// Owners – die Malerei in `MotiveArt` ist nur noch der Not-Fallback der App.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final enabled =
      const bool.fromEnvironment('GENERATE_ASSETS') ||
      Platform.environment['GENERATE_ASSETS'] == '1';
  const skipReason =
      'Asset-Generator – nur bei Bedarf: flutter test '
      '--dart-define=GENERATE_ASSETS=true test/tool/generate_assets_test.dart';

  test('schreibt die 5 Sticker nach assets/stickers/ (512 px)', () async {
    final size = Size.square(StickerArtPainter.assetSize.toDouble());
    for (final spec in StickerRepository().all) {
      final image = await _rasterSticker(spec, size);
      final file = await _writePng(
        'assets/stickers/sticker_${spec.id.toString().padLeft(2, '0')}.png',
        image,
      );
      image.dispose();
      stdout.writeln('+ ${file.path} (${_kb(file)} KB)');
    }
  }, skip: enabled ? false : skipReason);
}

/// Rastert einen Sticker: dieselbe Malerei wie in `StickerPicture`.
Future<ui.Image> _rasterSticker(StickerSpec spec, Size size) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, Offset.zero & size);
  StickerArtPainter(spec: spec).paint(canvas, size);
  return recorder.endRecording().toImage(
    size.width.round(),
    size.height.round(),
  );
}

Future<File> _writePng(String path, ui.Image image) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(path)..createSync(recursive: true);
  await file.writeAsBytes(data!.buffer.asUint8List());
  return file;
}

String _kb(File file) =>
    ((file.lengthSync() + 512) / 1024).round().toString().padLeft(5);
