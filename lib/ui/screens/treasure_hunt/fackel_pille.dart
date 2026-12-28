import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../widgets/bild_filter.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/skala.dart';

/// Fackel-Pille der Kopfleiste (Entwurf 05_schatzsuche): weiße Pille wie die
/// Zähler (60 hoch) mit einer Flamme je Truhe der Runde – 34 breit, Abstand 4,
/// Innenabstand 18; geöffnete Truhen brennen (Farbe), die restlichen sind grau
/// mit 40 % Deckkraft. Sie zeigt den Truhen-Fortschritt („Truhe 5 von 6“),
/// keine Uhr.
class FackelPille extends StatelessWidget {
  const FackelPille({
    super.key,
    required this.anzahl,
    required this.offen,
  }) : assert(offen >= 0, 'offen ist nie negativ.');

  /// Zahl der Truhen der Runde.
  final int anzahl;

  /// Bereits geöffnete Truhen.
  final int offen;

  /// Bildverhältnis der Flamme (`flamme.png`, 512 × 683).
  static const double fackelVerhaeltnis = 683 / 512;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final h = BilderbuchMasse.zaehlerHoehe * skala;
    final breite = BilderbuchMasse.fackelBreite * skala;
    return Semantics(
      label: 'Truhe ${offen < anzahl ? offen + 1 : anzahl} von $anzahl',
      child: Container(
        key: const ValueKey<String>('schatz-fackeln'),
        height: h,
        padding: EdgeInsets.symmetric(
          horizontal: BilderbuchMasse.fackelPillePadding * skala,
        ),
        decoration: BoxDecoration(
          color: BilderbuchFarben.karte,
          borderRadius: BorderRadius.circular(h / 2),
          boxShadow: BilderbuchSchatten.zaehler,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < anzahl; i++) ...[
              if (i > 0) SizedBox(width: BilderbuchMasse.fackelGap * skala),
              if (i < offen)
                BilderbuchBild(
                  BilderbuchAssets.flamme,
                  breite: breite,
                  hoehe: breite * fackelVerhaeltnis,
                )
              else
                Opacity(
                  opacity: BilderbuchMasse.fackelAusDeckkraft,
                  child: ColorFiltered(
                    colorFilter: sattigungsFilter(0),
                    child: BilderbuchBild(
                      BilderbuchAssets.flamme,
                      breite: breite,
                      hoehe: breite * fackelVerhaeltnis,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
