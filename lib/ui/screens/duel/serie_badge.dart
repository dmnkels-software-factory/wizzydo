import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/skala.dart';
import '../treasure_hunt/fackel_pille.dart';

/// Serie-Badge des Rechen-Duells (Entwurf 07_rechen_duell: „3 richtig · ×2“):
/// Pille 52 hoch mit dem Orange-Verlauf, 5 dp Unterrand in Serie-Dunkel, die
/// Flamme 28 breit und der Text in Fredoka 600/26 Weiß. Zeigt die Serie
/// richtiger Antworten und ihren Multiplikator (×2 ab 3, ×3 ab 5). Nicht
/// interaktiv.
class SerieBadge extends StatelessWidget {
  const SerieBadge({
    super.key,
    required this.richtige,
    required this.multiplikator,
  }) : assert(richtige >= 0, 'richtige ist nie negativ.');

  /// Richtige Antworten in Folge.
  final int richtige;

  /// Streak-Multiplikator (1, 2 oder 3).
  final int multiplikator;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final h = BilderbuchMasse.badgeHoehe * skala;
    final flamme = BilderbuchMasse.duellSerieFlamme * skala;
    return Semantics(
      label: '$richtige richtig in Folge, $multiplikator-fache Punkte',
      child: Container(
        height: h,
        padding: EdgeInsets.symmetric(
          horizontal: BilderbuchMasse.badgePadding * skala,
        ),
        decoration: BoxDecoration(
          gradient: BilderbuchFarben.serie,
          borderRadius: BorderRadius.circular(h / 2),
          boxShadow: BilderbuchSchatten.serieBadge(skala),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BilderbuchBild(
              BilderbuchAssets.flamme,
              breite: flamme,
              hoehe: flamme * FackelPille.fackelVerhaeltnis,
            ),
            SizedBox(width: BilderbuchMasse.badgeGap * skala),
            Text(
              '$richtige richtig · ×$multiplikator',
              maxLines: 1,
              style: skaliertext(
                context,
                BilderbuchSchrift.badge.copyWith(color: BilderbuchFarben.karte),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
