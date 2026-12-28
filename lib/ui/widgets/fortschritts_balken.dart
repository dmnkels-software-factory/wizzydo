import 'package:flutter/widgets.dart';

import '../../app_theme.dart';
import 'skala.dart';

/// Fortschritts-Balken (Konvention „Fortschritt“): 22 dp hoch, Pille, Fläche
/// Weiß 55 % (oder Lila-Hell in der Puzzle-Fortschritts-Karte), Füllung als
/// Gelb-Verlauf von links. [wert] 0..1.
class FortschrittsBalken extends StatelessWidget {
  const FortschrittsBalken({
    super.key,
    required this.wert,
    this.hoehe = BilderbuchMasse.balkenHoehe,
    this.flaeche = BilderbuchFarben.balkenHintergrund,
    this.semantics,
  }) : assert(wert >= 0 && wert <= 1, 'wert muss 0..1 sein.');

  /// Füllung 0..1.
  final double wert;

  /// Höhe in Entwurfsgröße (wird skaliert).
  final double hoehe;

  /// Flächenfarbe.
  final Color flaeche;

  /// Semantik-Label (z. B. „Fortschritt 2 von 3“); `null` = keine Semantik.
  final String? semantics;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final h = hoehe * skala;
    final inhalt = Container(
      height: h,
      decoration: BoxDecoration(
        color: flaeche,
        borderRadius: BorderRadius.circular(h / 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: wert,
          // Die Füllung hat kein eigenes Kind – ohne heightFactor bekäme sie
          // von Align lose Höhen-Beschränkungen und fiel auf Höhe 0 (nichts
          // sichtbar). heightFactor 1 zwingt sie auf die volle Balkenhöhe.
          heightFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [BilderbuchFarben.balkenVon, BilderbuchFarben.balkenBis],
              ),
              borderRadius: BorderRadius.circular(h / 2),
            ),
          ),
        ),
      ),
    );
    if (semantics == null) return inhalt;
    return Semantics(label: semantics, child: inhalt);
  }
}
