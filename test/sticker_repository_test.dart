import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/book/sticker_repository.dart';

void main() {
  group('StickerRepository – Katalog der 5 Prototyp-Sticker', () {
    test('enthält genau 5 Sticker mit aufsteigende Nummern', () {
      final stickers = StickerRepository().all;

      expect(stickers.length, 5);
      expect(
        stickers.length,
        ProgressState.stickerCount,
        reason: 'Slot-Anzahl muss zur Fortschrittslogik (AP2) passen.',
      );
      expect(stickers.map((s) => s.id), <int>[1, 2, 3, 4, 5]);
    });

    test('jeder Sticker hat ein eigenes Asset und einen eigenen Hue-Seed', () {
      final stickers = StickerRepository().all;

      expect(
        stickers.map((s) => s.asset).toSet().length,
        5,
        reason: 'Assets müssen eindeutig sein.',
      );
      expect(
        stickers.map((s) => s.hueSeed).toSet().length,
        5,
        reason: 'Platzhalter-Motive müssen unterscheidbar sein.',
      );
      expect(
        stickers.every((s) => s.asset.startsWith('assets/stickers/')),
        isTrue,
        reason: 'Asset-Pfade folgen dem Entwurf (AP5 liefert die WebPs).',
      );
    });

    test('specForIndex liefert den Sticker zur Slot-Position', () {
      final repository = StickerRepository();

      expect(repository.specForIndex(0).id, 1);
      expect(repository.specForIndex(4).id, 5);
      expect(repository.specForIndex(2), repository.all[2]);
    });

    test('specForIndex weist ungültige Indizes zurück', () {
      final repository = StickerRepository();

      expect(() => repository.specForIndex(-1), throwsRangeError);
      expect(() => repository.specForIndex(5), throwsRangeError);
    });

    test('Gleichheit und hashCode basieren auf der Nummer', () {
      const a = StickerSpec(id: 3, asset: 'x', hueSeed: 1);
      const b = StickerSpec(id: 3, asset: 'y', hueSeed: 2);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.toString(), contains('3'));
    });
  });
}
