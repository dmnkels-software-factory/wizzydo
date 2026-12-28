/// Ein Sammel-Sticker des Stickerbuchs (AP4, Assets in AP5).
///
/// [asset] zeigt auf das PNG-Asset (512 px, gerendert aus `StickerArtPainter`,
/// Entwurf Abschnitt 6). Die Teile-Anzeige erfolgt über 3 vertikale Streifen
/// desselben Quadrat-Assets (Entwurf, Abschnitt 3).
class StickerSpec {
  const StickerSpec({
    required this.id,
    required this.asset,
    required this.hueSeed,
  });

  /// Nummer des Stickers: 1..5.
  final int id;

  /// Pfad des Sticker-Assets.
  final String asset;

  /// Seed der Kunst-Malerei (Determinismus in Tests/Fallback).
  final int hueSeed;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is StickerSpec && other.id == id;

  @override
  int get hashCode => id;

  @override
  String toString() => 'StickerSpec(id: $id, asset: $asset)';
}

/// Die 5 Prototyp-Sticker (AP4).
///
/// Reiner Dart-Katalog ohne Flutter-Importe – damit direkt unit-testbar.
/// Das Thema der Sticker ist noch offener Punkt (Spezifikation, Abschnitt 6);
/// bis zur Entscheidung gelten neutrale Platzhalter-Motive.
class StickerRepository {
  /// Anzahl der Sticker-Slots – identisch zu `ProgressState.stickerCount`.
  static const int stickerCount = 5;

  static final List<StickerSpec>
  _stickers = List<StickerSpec>.unmodifiable(<StickerSpec>[
    StickerSpec(id: 1, asset: 'assets/stickers/sticker_01.png', hueSeed: 45),
    StickerSpec(id: 2, asset: 'assets/stickers/sticker_02.png', hueSeed: 350),
    StickerSpec(id: 3, asset: 'assets/stickers/sticker_03.png', hueSeed: 315),
    StickerSpec(id: 4, asset: 'assets/stickers/sticker_04.png', hueSeed: 262),
    StickerSpec(id: 5, asset: 'assets/stickers/sticker_05.png', hueSeed: 190),
  ]);

  /// Alle 5 Sticker (unveränderlich).
  List<StickerSpec> get all => _stickers;

  /// Sticker an Position [stickerIndex] (0-basiert, wie
  /// `ProgressState.currentStickerIndex`).
  StickerSpec specForIndex(int stickerIndex) {
    RangeError.checkValueInInterval(
      stickerIndex,
      0,
      stickerCount - 1,
      'stickerIndex',
    );
    return _stickers[stickerIndex];
  }
}
