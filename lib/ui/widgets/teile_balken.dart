import 'package:flutter/widgets.dart';

import '../../app_theme.dart';
import 'skala.dart';

/// Teile-Anzeige: [von] Pille-Balken, [teile] davon gefüllt (Koralle), der
/// Rest blass. Im Entwurf 03_puzzle_geschafft drei Balken 86 × 26 unter dem
/// Sticker; das Stickerbuch (04) nutzt dieselben Balken kleiner.
class TeileBalken extends StatelessWidget {
  const TeileBalken({
    super.key,
    required this.teile,
    this.von = 3,
    this.breite = BilderbuchMasse.teilBreite,
    this.hoehe = BilderbuchMasse.teilHoehe,
    this.gap = BilderbuchMasse.teilGap,
    this.semantics = true,
  }) : assert(teile >= 0 && teile <= von, 'teile muss 0..von sein.');

  /// Gefüllte Teile 0..[von].
  final int teile;

  /// Anzahl Balken.
  final int von;

  /// Balkenbreite und -höhe in Entwurfsgröße (werden skaliert).
  final double breite;
  final double hoehe;

  /// Abstand zwischen Balken (wird skaliert).
  final double gap;

  /// Ob die Reihe ein Semantik-Label trägt („Teil 2 von 3“).
  final bool semantics;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final b = breite * skala, h = hoehe * skala;
    final reihe = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < von; i++) ...[
          if (i > 0) SizedBox(width: gap * skala),
          Container(
            width: b,
            height: h,
            decoration: BoxDecoration(
              color: i < teile ? BilderbuchFarben.koralle : BilderbuchFarben.teilLeer,
              borderRadius: BorderRadius.circular(h / 2),
            ),
          ),
        ],
      ],
    );
    if (!semantics) return reihe;
    return Semantics(label: 'Teil $teile von $von', child: reihe);
  }
}
