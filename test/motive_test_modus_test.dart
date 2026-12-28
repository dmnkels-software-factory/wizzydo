import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/screens/puzzle/motive_cache.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_repository.dart';

/// Test-Modus von [MotiveAssets] (Issue #44 AP2b): Unter `flutter test` lädt
/// das Puzzle die **echten** Motiv-PNGs – synchron in Dart entpackt, damit
/// der Future auch unter Fake-Async (ohne `runAsync`) vollendet. Goldens und
/// Abnahme-Bildschirmfotos zeigen damit dieselben Bilder wie das Gerät; die
/// Malerei ([MotiveArt]) bleibt nur der Not-Fallback.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Premultipliziertes RGBA der Engine-Dekodierung (Referenz wie auf dem
  /// Gerät), gelesen im echten Event-Lauf.
  Future<_Rgba> engineRgba(WidgetTester tester, String asset) async {
    final png = File(asset).readAsBytesSync();
    return (await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(png);
      final frame = await codec.getNextFrame();
      try {
        return await _Rgba.vonBild(frame.image);
      } finally {
        frame.image.dispose();
      }
    }))!;
  }

  /// Pixel eines im Test-Modus geladenen Bildes. `toByteData` vollendet nur
  /// im echten Event-Lauf – das Bild selbst ist aber schon vor dem ersten
  /// Pump zeichenbar (die Widget-Tests der Abnahme zeichnen es ohne runAsync).
  Future<_Rgba> bildRgba(WidgetTester tester, ui.Image image) async {
    return (await tester.runAsync(() => _Rgba.vonBild(image)))!;
  }

  /// Mittlere Abweichung der RGB-Kanäle an regelmäßig verteilten Pixeln; das
  /// Alpha muss exakt übereinstimmen.
  double abweichung(_Rgba a, _Rgba b, int anzahl) {
    expect((a.width, a.height), (b.width, b.height));
    var summe = 0.0;
    var n = 0;
    final schritt = (a.width * a.height) ~/ anzahl;
    for (var p = 0; p < a.width * a.height; p += schritt) {
      for (var k = 0; k < 3; k++) {
        summe += (a.bytes[p * 4 + k] - b.bytes[p * 4 + k]).abs();
        n++;
      }
      expect(
        a.bytes[p * 4 + 3],
        b.bytes[p * 4 + 3],
        reason: 'Alpha bei Pixel $p',
      );
    }
    return summe / n;
  }

  testWidgets(
    'load liefert im Test-Modus das echte PNG – der Future vollendet ohne '
    'runAsync, die Pixel stimmen mit der Engine-Dekodierung überein',
    (tester) async {
      final spec = PuzzleRepository().all[0];
      // Kein runAsync: Ein Future, der auf den echten Event-Lauf angewiesen
      // ist, würde hier hängen (Timeout) – so wie die Engine-Dekodierung.
      final image = await MotiveAssets.load(spec)
          .timeout(const Duration(seconds: 5));
      expect(image.width, 1024);
      expect(image.height, 1024);

      final referenz = await engineRgba(tester, spec.asset);
      final bild = await bildRgba(tester, image);
      expect(abweichung(bild, referenz, 4000), lessThanOrEqualTo(2.0));
    },
  );

  testWidgets(
    'PuzzleGame lädt die Runde im Test-Modus ohne runAsync, die Teile zeigen '
    'das echte Motiv; ein fehlendes Asset fällt auf die Malerei zurück',
    (tester) async {
      final game = PuzzleGame(onPuzzleSolved: (_) {});
      await tester.pumpWidget(GameWidget(game: game));
      await tester.pump(const Duration(milliseconds: 400));
      await game.loadPuzzle(PuzzleRepository().all[1]);
      expect(game.session, isNotNull);
      expect(game.pieces, isNotEmpty);
      for (final piece in game.pieces) {
        expect(
          piece.srcRect.width,
          closeTo(1024 / PuzzleRepository.boardColumns, 1e-9),
        );
      }
      final referenz = await engineRgba(
        tester,
        PuzzleRepository().all[1].asset,
      );
      final motiv = await bildRgba(tester, game.pieces.first.motiveImage);
      expect(abweichung(motiv, referenz, 2000), lessThanOrEqualTo(2.0));

      // Fehlendes Asset: Der Fehler wird gemeldet, nicht geschluckt …
      const fehlt = PuzzleSpec(
        id: 99,
        asset: 'assets/motives/fehlt.png',
        hueSeed: 1,
      );
      var gemeldet = false;
      await MotiveAssets.load(fehlt).then<void>(
        (_) {},
        onError: (Object _) {
          gemeldet = true;
        },
      );
      expect(gemeldet, isTrue);
      // … und die Runde lädt über die Malerei – das Spiel bleibt spielbar.
      await game.loadPuzzle(fehlt);
      expect(
        game.session,
        isNotNull,
        reason: 'Fallback-Malerei lädt die Runde',
      );
      expect(
        game.pieces.first.srcRect.width,
        closeTo(1024 / PuzzleRepository.boardColumns, 1e-9),
      );
    },
  );

  testWidgets(
    'der Test-Modus berührt den Geräte-Cache nicht (der Beweis-Pfad der '
    'Abnahmetests zum echten Dekodieren bleibt eindeutig) und wiederholt das '
    'Bild je Asset',
    (tester) async {
      final spec = PuzzleRepository().all[14];
      expect(MotiveAssets.debugCache.get(spec.asset), isNull);
      final erstes = await MotiveAssets.load(spec);
      final zweites = await MotiveAssets.load(spec);
      expect(identical(erstes, zweites), isTrue);
      expect(MotiveAssets.debugCache.get(spec.asset), isNull);
      expect(MotiveAssets.debugCache.length, 0);
    },
  );
}

/// Premultipliziertes RGBA mit Maßen.
class _Rgba {
  const _Rgba(this.width, this.height, this.bytes);

  static Future<_Rgba> vonBild(ui.Image image) async {
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    return _Rgba(image.width, image.height, data!.buffer.asUint8List());
  }

  final int width;
  final int height;
  final Uint8List bytes;
}
