import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../../../app_theme.dart';
import '../../widgets/skala.dart';
import 'liga_keys.dart';

/// Sieg-Kreise der aktuellen Liga (Entwurf 08_ligen): drei Kreise à 44 dp
/// mit 8 dp Lücke – errungene Siege in Mint mit weißem Haken (24), fehlende
/// in Lila-Hell; 8 daneben „Siege“ in Nunito 800/22 Tinte 2.
///
/// Reine Anzeige (kein Touch-Ziel); die Zeile trägt den Key `liga-status`,
/// den die alte Karte für ihren Statustext hatte.
class SiegKreise extends StatelessWidget {
  const SiegKreise({super.key, required this.siege, required this.von});

  /// Errungene Siege (0 … [von]).
  final int siege;

  /// Siege bis zum Aufstieg (3).
  final int von;

  /// Semantik der Zeile („2 von 3 Siegen“).
  static String semantik(int siege, int von) => '$siege von $von Siegen';

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final kante = BilderbuchMasse.ligenSiegKreis * skala;
    return Semantics(
      label: semantik(siege, von),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < von; i++) ...[
            if (i > 0)
              SizedBox(width: BilderbuchMasse.ligenSiegKreisGap * skala),
            Container(
              width: kante,
              height: kante,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < siege
                    ? BilderbuchFarben.mint
                    : BilderbuchFarben.lilaHell,
              ),
              child: i < siege
                  ? Center(
                      child: Icon(
                        Icons.check,
                        size: BilderbuchMasse.ligenSiegHaken * skala,
                        color: BilderbuchFarben.karte,
                      ),
                    )
                  : null,
            ),
          ],
          SizedBox(width: BilderbuchMasse.ligenSiegeTextGap * skala),
          // Schmale Spalte (kleine Fläche, breite Ersatzschrift): das Wort
          // kürzt mit Auslassung statt die Zeile überlaufen zu lassen.
          Flexible(
            child: Text(
              LigaTexte.siege,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: skaliertext(context, BilderbuchSchrift.ligaStatus),
            ),
          ),
        ],
      ),
    );
  }
}
