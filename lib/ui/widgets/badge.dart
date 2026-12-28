import 'package:flutter/widgets.dart';

import '../../app_theme.dart';
import 'hintergrund.dart';
import 'skala.dart';

/// Farbvarianten der Badge-Pille: Gelb („+1“), Lila-Hell („Teil n von 3“),
/// Weiß, Lila (aktive Reiter im Stickerbuch).
enum BadgeFarbe { gelb, lilaHell, weiss, lila }

/// Badge-Pille (Konvention „Overlay“ `.badge`): 52 dp hoch, Radius 26,
/// Fredoka 600/26, optional eine Grafik aus `assets/ui/` vor dem Text.
/// Nicht interaktiv – Reiter als Touch-Ziele baut [UntereNavigation].
class BilderbuchBadge extends StatelessWidget {
  const BilderbuchBadge({
    super.key,
    required this.text,
    this.bild,
    this.farbe = BadgeFarbe.lilaHell,
    this.hoehe = BilderbuchMasse.badgeHoehe,
    this.iconGroesse = BilderbuchMasse.badgeIcon,
    this.schatten = false,
    this.semantics,
    this.stil,
    this.hintergrund,
    this.textKey,
    this.symbol,
  });

  final String text;

  /// Key des Text-Widgets (z. B. `schatz-xp` im Rundenende, damit Tests den
  /// Badge-Text lesen können); `null` = kein Key.
  final Key? textKey;

  /// Grafik links (`BilderbuchAssets.stern` …); `null` = kein Bild.
  final String? bild;

  /// Symbol links (z. B. der Lautsprecher der Badge „langer Druck auf 🔊“ im
  /// Eltern-Bereich, das der Entwurf als Emoji zeigt); in der Textfarbe der
  /// Variante; `null` = kein Symbol.
  final IconData? symbol;

  final BadgeFarbe farbe;

  /// Eigene Flächenfarbe statt der der Variante (z. B. Weiß mit 90 %
  /// Deckkraft über der Arena des Rechen-Duells); `null` = Variante.
  final Color? hintergrund;

  /// Höhe in Entwurfsgröße (wird skaliert).
  final double hoehe;

  /// Kante der Grafik in Entwurfsgröße (wird skaliert).
  final double iconGroesse;

  /// Unterrand 5 dp in der dunklen Variante (aktive Reiter).
  final bool schatten;

  /// Semantik-Label; Standard: der Text.
  final String? semantics;

  /// Eigener Schriftstil (z. B. der Orange-Hinweis der Schatzsuche); `null` =
  /// Badge-Schrift in der Textfarbe der Variante.
  final TextStyle? stil;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final h = hoehe * skala;
    final (flaeche, textFarbe, rand) = switch (farbe) {
      BadgeFarbe.gelb => (
        BilderbuchFarben.badgeGelb,
        BilderbuchFarben.badgeGelbText,
        BilderbuchFarben.gelbDunkel,
      ),
      BadgeFarbe.lilaHell => (
        BilderbuchFarben.lilaHell,
        BilderbuchFarben.lilaDunkel,
        BilderbuchFarben.lilaDunkel,
      ),
      BadgeFarbe.weiss => (
        BilderbuchFarben.karte,
        BilderbuchFarben.ink2,
        BilderbuchFarben.kartenRand,
      ),
      BadgeFarbe.lila => (
        BilderbuchFarben.lila,
        BilderbuchFarben.karte,
        BilderbuchFarben.lilaDunkel,
      ),
    };
    final textStil = skaliertext(
      context,
      stil ?? BilderbuchSchrift.badge.copyWith(color: textFarbe),
    );
    final icon = iconGroesse * skala;
    return Semantics(
      label: semantics ?? text,
      child: Container(
        height: h,
        padding: EdgeInsets.symmetric(
          horizontal: BilderbuchMasse.badgePadding * skala,
        ),
        decoration: BoxDecoration(
          color: hintergrund ?? flaeche,
          borderRadius: BorderRadius.circular(h / 2),
          boxShadow: schatten
              ? [BoxShadow(color: rand, offset: Offset(0, 5 * skala))]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (bild != null) ...[
              BilderbuchBild(bild!, breite: icon, hoehe: icon),
              SizedBox(width: BilderbuchMasse.badgeGap * skala),
            ],
            if (symbol != null) ...[
              Icon(
                symbol,
                size: iconGroesse * skala,
                color: (stil ?? textStil).color ?? textFarbe,
              ),
              SizedBox(width: BilderbuchMasse.badgeGap * skala),
            ],
            // Biegt in engen Zeilen mit Auslassung ein, statt zu überlaufen
            // (Eltern-Bereich: Badge neben dem Titel).
            Flexible(
              child: Text(
                text,
                key: textKey,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStil,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
