import 'package:flutter/widgets.dart';

import '../../sticker/sticker_welt.dart';
import '../../widgets/skala.dart';

/// Keys der Sticker-Welt-Auswahl (Entwurf 12_sticker_welten, AP11).
class StickerWeltenKeys {
  StickerWeltenKeys._();

  /// Der Screen (füllt die Fläche über dem Home).
  static const Key screen = ValueKey<String>('sticker-welten');

  /// Satz in Wizzys Sprechblase: „Welche Sticker möchtest du sammeln?“.
  static const Key frage = ValueKey<String>('sticker-welten-frage');

  /// Hinweis unter den Karten: „Später änderbar unter „Für Eltern““.
  static const Key hinweis = ValueKey<String>('sticker-welten-hinweis');

  /// Welt-Karte: `sticker-welt-<Schlüssel>`.
  static Key karte(StickerWelt welt) =>
      ValueKey<String>('sticker-welt-${welt.schluessel}');

  /// Touch-Fläche der Welt-Karte (die ganze Karte):
  /// `touch-sticker-welt-<Schlüssel>`.
  static Key karteTouch(StickerWelt welt) =>
      touchKey('sticker-welt-${welt.schluessel}');
}
