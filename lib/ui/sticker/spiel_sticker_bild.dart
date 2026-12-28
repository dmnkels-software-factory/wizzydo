import 'package:flutter/widgets.dart';

import '../../games/duell/duell_sticker.dart';
import '../../games/markt/markt_sticker.dart';
import '../../games/schatzsuche/schatz_sticker.dart';
import '../round_end/round_end_view_data.dart';
import '../widgets/hintergrund.dart';
import 'sticker_katalog.dart';
import 'sticker_welt.dart';

/// Bild eines Spiel-Stickers (Schatz, Markt-Sticker, Urkunde) an Position
/// [index] (0-basiert) mit der Kante [size]: In der App folgt es der
/// gewählten Sticker-Welt ([StickerWeltScope]) und zeigt den Sticker der Welt
/// aus `assets/ui/`; ohne Welt (noch nicht gewählt oder kein Scope, etwa in
/// Widget-Tests ohne App-Wurzel) bleibt das bisherige gemalte Emblem.
///
/// Mit [slot] (0..14) zeigt es in der Welt genau diesen Sticker statt des
/// festen Slots zu [art]/[index] – Duell-Urkunden bringen den Slot mit, den
/// sie wirklich freigeschaltet haben (Issue #89 AP1), damit das Rundenende
/// denselben Sticker zeigt, den das Kind bekommt.
class SpielStickerBild extends StatelessWidget {
  const SpielStickerBild({
    super.key,
    required this.art,
    required this.index,
    required this.size,
    this.slot,
  });

  final RundenEndeStickerArt art;
  final int index;
  final double size;

  /// Tatsächlich freigeschalteter Welt-Slot (0..14); `null` = feste
  /// Katalog-Zuordnung über [art] und [index].
  final int? slot;

  @override
  Widget build(BuildContext context) {
    final welt = StickerWeltScope.weltVon(context);
    if (welt != null) {
      final slot = this.slot;
      return BilderbuchBild(
        slot == null
            ? StickerKatalog.stickerFuer(art, index, welt)
            : StickerKatalog.stickerFuerSlot(slot, welt),
        breite: size,
        hoehe: size,
      );
    }
    return switch (art) {
      RundenEndeStickerArt.schatz => SchatzStickerBild(
        spec: SchatzStickerKatalog.fuerIndex(index),
        size: size,
      ),
      RundenEndeStickerArt.markt => MarktStickerBild(
        spec: MarktStickerKatalog.fuerIndex(index),
        size: size,
      ),
      RundenEndeStickerArt.urkunde => DuellUrkundeBild(
        spec: UrkundenKatalog.fuerIndex(index),
        size: size,
      ),
    };
  }
}
