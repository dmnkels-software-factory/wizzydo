import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../../games/duell/runde.dart';
import '../../widgets/skala.dart';
import '../../widgets/spruch_band.dart';
import '../market/antwort_blase.dart';
import '../treasure_hunt/schatz_frage_block.dart';
import 'duell_keys.dart';

/// Fragen-Block des Rechen-Duells unten (Entwurf 07_rechen_duell): 36 über
/// dem Spruch-Band „6 × 4 = ⍰“ (Rechenzeichen in Lila, Lücke als gestricheltes
/// Kästchen), 36 darunter die Antwort-Blasen (weiße Pillen 128 hoch, Lücke 18
/// nur zwischen den Blasen, 40 außen – bündig mit dem Band) und 64 zum Rand.
/// Nach einem Treffer des Kindes steht an
/// Stelle des Bands das Lob-Band (gleiche Höhe, nichts springt), die Blasen
/// bleiben und reagieren nicht mehr; das gilt auch, wenn Funki den Stern
/// holt – nach seinem Treffer (Time-out) und seit AP3 (Issue 37) auch nach
/// einer falschen Antwort des Kindes. Die Blasen wackeln dabei nicht: Die
/// Verlust-Darstellung ist in beiden Fällen dieselbe.
///
/// Holt Funki den Stern ([drachePunkt]), zeigt das Band nicht das Lob,
/// sondern den Trost „Funki war schneller! Gleich klappt’s.“
/// ([DuellTexte.funkiSchneller]) – dieselbe Pille, nur der Text wechselt.
class DuellFrageBlock extends StatelessWidget {
  const DuellFrageBlock({
    super.key,
    required this.duell,
    required this.onAntwort,
    this.drachePunkt = false,
  });

  final DuellRunde duell;

  final void Function(int wahl) onAntwort;

  /// Ob Funki den Punkt geholt hat (`duell.phase == DuellPhase.drache`):
  /// Das Band zeigt dann den Trost statt des Lobs.
  final bool drachePunkt;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final frage = duell.aufgabe;
    final stelltFrage = duell.phase == DuellPhase.frage && frage != null;
    final aussen = BilderbuchMasse.spruchAussen * skala;
    final blasenHoehe = BilderbuchSkala.touchFuer(
      context,
      BilderbuchMasse.antwortBlasenHoehe,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: BilderbuchMasse.duellBandAbstand * skala),
        if (stelltFrage)
          KeyedSubtree(
            key: DuellKeys.spruch,
            child: SpruchBand(
              text: '${frage.zauberspruch} =',
              lueckeText: DuellTexte.frage,
              inhalt: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ZauberSpruchText(
                    text: frage.zauberspruch,
                    spruchKey: DuellKeys.zauberspruch,
                  ),
                  Text(
                    ' =',
                    maxLines: 1,
                    style: skaliertext(context, BilderbuchSchrift.spruch),
                  ),
                ],
              ),
            ),
          )
        else
          // Lob nach einem Treffer des Kindes, Trost wenn Funki den Punkt
          // geholt hat – dieselbe Pille (Key `duell-lob` bleibt stabil), der
          // Trost-Zustand trägt zusätzlich seinen eigenen Key.
          LobBand(
            key: drachePunkt ? DuellKeys.funkiSchneller : null,
            bandKey: DuellKeys.lob,
            text: drachePunkt ? DuellTexte.funkiSchneller : DuellTexte.lob,
          ),
        SizedBox(height: BilderbuchMasse.duellBandAbstand * skala),
        if (frage != null)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: aussen),
            child: SizedBox(
              height: blasenHoehe,
              child: Row(
                children: [
                  for (var i = 0; i < frage.optionen.length; i++) ...[
                    // Wie im Mathe-Markt: Die Lücke 18 liegt nur zwischen den
                    // Blasen (Entwurf `.antworten { padding: 0 40px; gap: 18px }`)
                    // – erste und letzte Blase stehen bündig mit dem Spruch-Band.
                    if (i > 0)
                      SizedBox(width: BilderbuchMasse.antwortGap * skala),
                    Expanded(
                      child: KeyedSubtree(
                        key: DuellKeys.antwort(i),
                        child: AntwortBlase(
                          id: '$i',
                          touchId: 'antwort-duell-$i',
                          zahl: frage.optionen[i],
                          // AP3: Eine falsche Antwort beendet die Aufgabe
                          // (Funki holt den Stern) – kein Wobble, keine
                          // orange Markierung.
                          fehlZaehler: 0,
                          falschGetippt: false,
                          enabled: stelltFrage,
                          onTap: () => onAntwort(frage.optionen[i]),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          )
        else
          SizedBox(height: blasenHoehe),
        SizedBox(height: BilderbuchMasse.duellUnten * skala),
      ],
    );
  }
}
