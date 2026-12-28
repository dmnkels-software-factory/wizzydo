import 'package:flutter/widgets.dart';

import '../../app_theme.dart';
import 'hintergrund.dart';
import 'skala.dart';

/// Sternen-Reihe (`stern` / `stern_leer` aus `assets/ui/`): [anzahl] von
/// [von] Sternen sind gefüllt. Standard 3 Sterne à 40 dp, Abstand 4 dp; die
/// Home-Karten nutzen 34 dp.
class SterneReihe extends StatelessWidget {
  const SterneReihe({
    super.key,
    required this.anzahl,
    this.von = 3,
    this.groesse = BilderbuchMasse.stern,
  }) : assert(anzahl >= 0 && anzahl <= von, 'anzahl muss 0..von sein.');

  final int anzahl;
  final int von;

  /// Sterngröße in dp (wird skaliert).
  final double groesse;

  /// Sterne je Fortschrittsdrittel (Konvention Zähler-Bindung Home): null
  /// Fortschritt → null Sterne, sonst 0–3 – schon der kleinste Fortschritt
  /// leuchtet den ersten Stern (aufgerundete Drittel).
  static int fuerFortschritt(int wert, int maximum) {
    if (maximum <= 0 || wert <= 0) return 0;
    return (wert * 3 / maximum).ceil().clamp(0, 3);
  }

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final seite = groesse * skala;
    return Semantics(
      label: '$anzahl von $von Sternen',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < von; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            BilderbuchBild(
              i < anzahl ? BilderbuchAssets.stern : BilderbuchAssets.sternLeer,
              breite: seite,
              hoehe: seite,
            ),
          ],
        ],
      ),
    );
  }
}
