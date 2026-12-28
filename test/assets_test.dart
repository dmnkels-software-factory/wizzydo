import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/screens/book/sticker_art.dart';
import 'package:lernolino/screens/book/sticker_repository.dart';
import 'package:lernolino/screens/puzzle/motive_art.dart';
import 'package:lernolino/screens/puzzle/motive_cache.dart';
import 'package:lernolino/screens/puzzle/puzzle_repository.dart';

/// Prüft die ausgelieferten Assets (AP5) in jedem Testlauf: Existenz im
/// Bundle, PNG-Format, Dekodierung und die entworfenen Größen (Motive 1024,
/// Sticker 512 – Entwurf Abschnitt 6) sowie ein kompaktes APK-Budget
/// (≤ 40 MB gesamt, Entwurf Abschnitt 6).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Motiv-Assets (15 × PNG, 1024 px)', () {
    test('jedes Motiv liegt im Bundle und dekodiert zu 1024 × 1024', () async {
      for (final spec in PuzzleRepository().all) {
        final data = await rootBundle.load(spec.asset);
        expect(data.lengthInBytes, greaterThan(2048), reason: '${spec.asset} ist verdächtig klein');

        final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        final frame = await codec.getNextFrame();
        expect(
          frame.image.width,
          MotiveArt.size,
          reason: '${spec.asset}: Breite entspricht nicht MotiveArt.size',
        );
        expect(frame.image.height, MotiveArt.size, reason: spec.asset);
        frame.image.dispose();
      }
    });

    test('die Dateien sind PNGs und höchstens 1 MB klein', () {
      // Issue #44: Die Motive sind die vom Owner gelieferten Bilder (bis ca.
      // 525 KB je Datei) und werden bytegleich übernommen – das Budget je
      // Datei liegt deshalb bei 1 MB; das Gesamt-Budget (unterer Test) bleibt.
      for (final spec in PuzzleRepository().all) {
        final bytes = File(spec.asset).readAsBytesSync();
        _expectPng(bytes, spec.asset);
        expect(
          bytes.length,
          lessThan(1024 * 1024),
          reason: '${spec.asset} ist zu groß fürs APK-Budget.',
        );
      }
    });
  });

  group('Sticker-Assets (5 × PNG, 512 px)', () {
    test('jeder Sticker liegt im Bundle und dekodiert zu 512 × 512', () async {
      for (final spec in StickerRepository().all) {
        final data = await rootBundle.load(spec.asset);
        final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        final frame = await codec.getNextFrame();
        expect(
          frame.image.width,
          StickerArtPainter.assetSize,
          reason: '${spec.asset}: Breite entspricht nicht assetSize',
        );
        expect(frame.image.height, StickerArtPainter.assetSize, reason: spec.asset);
        frame.image.dispose();
      }
    });

    test('die Dateien sind PNGs und höchstens 96 KB klein', () {
      for (final spec in StickerRepository().all) {
        final bytes = File(spec.asset).readAsBytesSync();
        _expectPng(bytes, spec.asset);
        expect(bytes.length, lessThan(96 * 1024), reason: spec.asset);
      }
    });
  });

  test('alle Assets zusammen bleiben weit unter dem APK-Budget (≤ 40 MB)', () {
    var total = 0;
    for (final spec in PuzzleRepository().all) {
      total += File(spec.asset).lengthSync();
    }
    for (final spec in StickerRepository().all) {
      total += File(spec.asset).lengthSync();
    }
    expect(
      total,
      lessThan(20 * 1024 * 1024),
      reason: 'Assets gesamt: $total Bytes – APK-Budget ist 40 MB.',
    );
  });

  group('LruImageCache – aktuelles + nächstes Motiv (Entwurf Abschnitt 6)', () {
    test('behält nur die letzten „capacity“ Einträge', () async {
      final cache = LruImageCache(capacity: 2);
      final a = await _solidImage();
      final b = await _solidImage();
      final cc = await _solidImage();

      cache
        ..put('motive_01', a)
        ..put('motive_02', b)
        ..put('motive_03', cc);

      expect(cache.keys, <String>['motive_02', 'motive_03']);
    });

    test('Zugriff aktualisiert die LRU-Reihenfolge (Wechselrunde bleibt warm)', () async {
      final cache = LruImageCache(capacity: 2);
      final a = await _solidImage();
      final b = await _solidImage();
      final cc = await _solidImage();

      cache
        ..put('motive_01', a)
        ..put('motive_02', b);
      // Aktuelles Motiv wird (durch Spielen) berührt …
      expect(cache.get('motive_01'), same(a));
      // … deshalb fliegt beim Vorladen des nächsten das ältere raus.
      cache.put('motive_03', cc);
      expect(cache.keys, <String>['motive_01', 'motive_03']);
    });

    test('get liefert null für unbekannte Schlüssel, clear leert den Cache', () async {
      final cache = LruImageCache(capacity: 2);
      expect(cache.get('unbekannt'), isNull);
      cache.put('x', await _solidImage());
      expect(cache.length, 1);
      cache.clear();
      expect(cache.length, 0);
      expect(cache.get('x'), isNull);
    });
  });
}

/// PNG-Magic-Bytes prüfen (Signature: 89 50 4E 47 0D 0A 1A 0A).
void _expectPng(Uint8List bytes, String path) {
  const magic = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  expect(bytes.length, greaterThan(magic.length), reason: '$path ist zu kurz');
  for (var i = 0; i < magic.length; i++) {
    expect(bytes[i], magic[i], reason: '$path ist kein PNG (Byte $i)');
  }
}

/// Kleines Testbild (8 × 8) zum Befüllen des LruImageCache.
Future<ui.Image> _solidImage() async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder, const Rect.fromLTWH(0, 0, 8, 8)).drawRect(
    const Rect.fromLTWH(0, 0, 8, 8),
    Paint()..color = const Color(0xFF2FC4B2),
  );
  return recorder.endRecording().toImage(8, 8);
}
