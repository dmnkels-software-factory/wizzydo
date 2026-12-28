import '../../app_theme.dart';

/// Sticker des Puzzle-Buchs im Bilderbuch-Stil (Konvention „Grafiken“:
/// `sticker_*` mit weißem Stanzrand – Puzzle-Buch: Stern, Herz, Blume, Krone,
/// Ballon). Die Reihenfolge entspricht den fünf Slots des
/// `StickerRepository` (Sticker 1 … 5); die Auswahl der Sticker-Welt (AP11)
/// betrifft die Sticker der Mathe-Spiele, nicht das Puzzle-Buch.
const List<String> puzzleBuchSticker = <String>[
  BilderbuchAssets.stickerStern,
  BilderbuchAssets.stickerHerz,
  BilderbuchAssets.stickerBlume,
  BilderbuchAssets.stickerKrone,
  BilderbuchAssets.stickerBallon,
];

/// Grafik des Puzzle-Buch-Stickers mit Nummer [stickerId] (1-basiert, wie
/// `StickerSpec.id`).
String puzzleBuchStickerAsset(int stickerId) {
  RangeError.checkValueInInterval(stickerId, 1, puzzleBuchSticker.length, 'stickerId');
  return puzzleBuchSticker[stickerId - 1];
}

/// Grafik des Puzzle-Buch-Stickers an Position [stickerIndex] (0-basiert,
/// wie `ProgressState.currentStickerIndex`).
String puzzleBuchStickerAnIndex(int stickerIndex) {
  RangeError.checkValueInInterval(stickerIndex, 0, puzzleBuchSticker.length - 1, 'stickerIndex');
  return puzzleBuchSticker[stickerIndex];
}

/// Namen der fünf Puzzle-Buch-Sticker (für die Ansage der Sprechblase im
/// Stickerbuch, 04_stickerbuch: „Noch 2 Puzzles bis zur Blume!“) – mit der
/// Zielform „bis …“.
const List<String> puzzleBuchStickerNamen = <String>[
  'Stern',
  'Herzen',
  'Blume',
  'Krone',
  'Ballon',
];

/// Zielform des Stickers mit Nummer [stickerId] (1-basiert) für „bis …“:
/// „zum Stern“, „zum Herzen“, „zur Blume“, „zur Krone“, „zum Ballon“.
String puzzleBuchStickerZiel(int stickerId) {
  RangeError.checkValueInInterval(stickerId, 1, puzzleBuchStickerNamen.length, 'stickerId');
  final name = puzzleBuchStickerNamen[stickerId - 1];
  final weiblich = name == 'Blume' || name == 'Krone';
  return weiblich ? 'zur $name' : 'zum $name';
}
