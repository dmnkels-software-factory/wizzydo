import 'package:flutter/widgets.dart';

import '../../app_theme.dart';
import '../../welten/sticker_katalog.dart' as welten;
import '../round_end/round_end_view_data.dart';
import 'sticker_welt.dart';

/// Sticker-Katalog der Sammelwelten: Beide Welten (Prinzessinnen seit AP2,
/// Fahrzeuge seit AP3) nutzen alle 15 Motive in fester Slot-Reihenfolge (0–14)
/// aus `lib/welten/sticker_katalog.dart`.
extension StickerWeltSticker on StickerWelt {
  /// Alle 15 Grafiken der Welt in Slot-Reihenfolge (0–14).
  List<String> get sticker => <String>[
    for (final motiv in welten.StickerKatalog.motiveFuer(this)) motiv.assetPfad,
  ];

  /// Farbverlauf der Welt-Karte (12_sticker_welten): Verlauf 160° wie die
  /// Spielkarten des Home – oben links Anfangsfarbe, unten rechts Endfarbe,
  /// oben rechts schon auf dem Weg zur Endfarbe (nicht senkrecht).
  LinearGradient get verlauf => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: switch (this) {
      StickerWelt.prinzessinnen => const <Color>[
        BilderbuchFarben.weltPrinzessinnenOben,
        BilderbuchFarben.weltPrinzessinnenUnten,
      ],
      StickerWelt.fahrzeuge => const <Color>[
        BilderbuchFarben.weltFahrzeugeOben,
        BilderbuchFarben.weltFahrzeugeUnten,
      ],
    },
  );

  /// Unterrand-Farbe der Welt-Karte (und Pfeil im Knopf).
  Color get rand => switch (this) {
    StickerWelt.prinzessinnen => BilderbuchFarben.weltPrinzessinnenRand,
    StickerWelt.fahrzeuge => BilderbuchFarben.weltFahrzeugeRand,
  };
}

/// Katalog der Spiel-Sticker: bildet jeden nach einem Spiel verdienten Sticker
/// auf seinen Slot (0–14) und damit auf das entsprechende Motiv der gewählten
/// Welt ab (Issue #38 AP2/AP3, Kriterien 6 & 11).
class StickerKatalog {
  StickerKatalog._();

  /// Slot-Index (0..14) eines Mathe-Spiel-Stickers ([art], 0-basierter [index]).
  static int slotFuer(RundenEndeStickerArt art, int index) => switch (art) {
    RundenEndeStickerArt.schatz =>
      welten.StickerKatalog.slotFuerSchatzSticker(index),
    RundenEndeStickerArt.markt =>
      welten.StickerKatalog.slotFuerMarktSticker(index),
    RundenEndeStickerArt.urkunde =>
      welten.StickerKatalog.slotFuerDuellUrkunde(index),
  };

  /// Grafik des Puzzle-Stickers [stickerId] (1-basiert, 1..5) in [welt]
  /// (Slots 0..4).
  static String puzzleStickerFuer(int stickerId, StickerWelt welt) {
    final slot = welten.StickerKatalog.slotFuerPuzzleSticker(stickerId - 1);
    return welten.StickerKatalog.motivFuerSlot(welt, slot).assetPfad;
  }

  /// Grafik des Stickers [index] (0-basiert) der Art [art] in [welt]
  /// (Schatzsuche Slots 5..8, Mathe-Markt 9..12, Rechen-Duell 13..14).
  static String stickerFuer(
    RundenEndeStickerArt art,
    int index,
    StickerWelt welt,
  ) {
    final slot = slotFuer(art, index);
    return welten.StickerKatalog.motivFuerSlot(welt, slot).assetPfad;
  }

  /// Grafik des Welt-Stickers an Slot [slot] (0..14) in [welt] – für Sticker,
  /// die ihren tatsächlich freigeschalteten Slot mitbringen (Duell-Urkunden,
  /// Issue #89 AP1: [RundenEndeSticker.slot]).
  static String stickerFuerSlot(int slot, StickerWelt welt) =>
      welten.StickerKatalog.motivFuerSlot(welt, slot).assetPfad;
}
