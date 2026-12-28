import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../../games/duell/liga.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/ink_flaeche.dart';
import '../../widgets/skala.dart';

/// Liga-Badge der Kopfleiste (Entwurf 07_rechen_duell `top(mitte=…)`): weiße
/// Pille 60 hoch wie die Zähler, Unterrand 4 dp, die Medaille der Liga
/// (`liga_holz` … `liga_gold`, 40 breit) und ihr Name in Fredoka 600/26.
///
/// Der Entwurf hat keinen eigenen Knopf für die Liga-Übersicht – das Badge
/// ist seit AP7 der Zugang (Tippen öffnet die Ligen, N12-3 bleibt erhalten).
/// Die Touch-Fläche ist 72 hoch (nie darunter) und wird vom [InkWell] komplett
/// ausgefüllt – auch ober- und unterhalb des Bandes ist tappbar; das Band
/// sitzt darin zentriert.
class LigaBadge extends StatelessWidget {
  const LigaBadge({super.key, required this.liga, this.onTap});

  final DuellLiga liga;

  /// Tippen öffnet die Liga-Übersicht; `null` = nur Anzeige.
  final VoidCallback? onTap;

  /// Bildverhältnis der Medaillen (`liga_*.png`, 512 × 640).
  static const double medailleVerhaeltnis = 640 / 512;

  /// Grafik der Liga aus `assets/ui/`.
  static String medaille(DuellLiga liga) => switch (liga) {
    DuellLiga.holz => BilderbuchAssets.ligaHolz,
    DuellLiga.bronze => BilderbuchAssets.ligaBronze,
    DuellLiga.silber => BilderbuchAssets.ligaSilber,
    DuellLiga.gold => BilderbuchAssets.ligaGold,
  };

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final h = BilderbuchMasse.ligaBadgeHoehe * skala;
    final medailleBreite = BilderbuchMasse.ligaBadgeMedaille * skala;
    final radius = BorderRadius.circular(h / 2);
    final badge = Container(
      key: const ValueKey<String>('duell-liga'),
      height: h,
      padding: EdgeInsets.symmetric(
        horizontal: BilderbuchMasse.badgePadding * skala,
      ),
      decoration: BoxDecoration(
        color: BilderbuchFarben.karte,
        borderRadius: radius,
        boxShadow: BilderbuchSchatten.ligaBadge,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BilderbuchBild(
            medaille(liga),
            breite: medailleBreite,
            hoehe: medailleBreite * medailleVerhaeltnis,
          ),
          SizedBox(width: BilderbuchMasse.badgeGap * skala),
          Text(
            liga.anzeigeName,
            maxLines: 1,
            style: skaliertext(context, BilderbuchSchrift.badge),
          ),
        ],
      ),
    );
    if (onTap == null) {
      return Semantics(label: liga.anzeigeName, child: badge);
    }
    // Touch-Ziel: nie unter 72 dp, auch wenn das Band mit dem Maßstab
    // schrumpft. Die Ink-Fläche liegt direkt im Touch-Ziel und füllt es
    // komplett aus; erst darunter zentriert das Band (60 dp im Entwurf).
    final touch = BilderbuchSkala.touchFuer(context, BilderbuchMasse.rund);
    return Semantics(
      button: true,
      label: '${liga.anzeigeName} – Ligen und Urkunden ansehen',
      child: SizedBox(
        key: touchKey('liga-info'),
        height: touch,
        child: InkFlaeche(
          onTap: onTap,
          borderRadius: radius,
          splashColor: BilderbuchFarben.lila.withValues(alpha: 0.12),
          highlightColor: BilderbuchFarben.durchsichtig,
          child: Center(child: badge),
        ),
      ),
    );
  }
}
