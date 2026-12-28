import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../../vorlesen/vorlese_meldung.dart';
import '../../../vorlesen/vorlese_steuerung.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/skala.dart';

/// Arena des Rechen-Duells (Entwurf 07_rechen_duell, der `flex:1`-Block
/// zwischen den Badges und dem Spruch-Band): Funki als Grafik aus `assets/ui/`
/// (`drache_denkt`, `drache`, `drache_freut`) bei 230/120 im Entwurfs-Rahmen,
/// 340 breit, und rechts daneben seine Sprechblase („Hmm … 6 mal 4 …“) –
/// weiß, Radius 26, Unterrand 5, Nunito 800/24 – bei 520/80, höchstens 8 vom
/// rechten Rand. Der Sand-Platz liegt im Hintergrund `bg_arena`; die Position
/// ist so gewählt, dass Funki in beiden Zielgrößen darauf steht.
///
/// [blase] ist `null`, solange Funki nichts sagt (z. B. während des Lob-Bands).
///
/// AP2 „Vorlesen“: Der Text der Blase wird der Vorlese-Steuerung gemeldet, wenn
/// er erscheint oder sich ändert (als Sprechblase; ohne [VorleseScope], etwa in
/// isolierten Tests, passiert nichts).
class DracheArena extends StatelessWidget {
  const DracheArena({
    super.key,
    required this.bild,
    required this.dracheKey,
    this.blase,
    this.blaseKey,
  });

  /// Grafik Funkis (`BilderbuchAssets.dracheDenkt` …).
  final String bild;

  /// Key um Funki (bestehender Key `duell-drache`).
  final Key dracheKey;

  /// Text der Sprechblase; `null` = keine Blase.
  final String? blase;

  /// Key um die Sprechblase.
  final Key? blaseKey;

  /// Bildverhältnis der Drachen-Grafiken (`drache*.png`, 512 × 498).
  static const double dracheVerhaeltnis = 498 / 512;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final drache = BilderbuchMasse.duellDracheBreite * skala;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Die Blase nimmt sich ihre Breite vom Text, höchstens aber bis
        // 8 dp vor dem rechten Rand (im Entwurf 272 bei 800).
        final blaseMax = math.max(
          120.0,
          constraints.maxWidth -
              (BilderbuchMasse.duellBlaseLinks +
                      BilderbuchMasse.duellBlaseRechts) *
                  skala,
        );
        return Stack(
          children: [
            Positioned(
              left: BilderbuchMasse.duellDracheLinks * skala,
              top: BilderbuchMasse.duellDracheOben * skala,
              width: drache,
              child: BilderbuchBild(
                bild,
                key: dracheKey,
                breite: drache,
                hoehe: drache * dracheVerhaeltnis,
              ),
            ),
            if (blase != null)
              Positioned(
                left: BilderbuchMasse.duellBlaseLinks * skala,
                top: BilderbuchMasse.duellBlaseOben * skala,
                // AP2: Funkis Blase („Hmm … vielleicht 28?“, „Ich hab’s! 24“)
                // wird beim Erscheinen und bei Textwechsel vorgelesen – beim
                // Start einer Aufgabe gewinnt deren Spruch-Band den Vorrang.
                child: VorleseMeldung(
                  text: blase!,
                  art: VorleseArt.sprechblase,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: blaseMax),
                    child: Container(
                      key: blaseKey,
                      padding: EdgeInsets.symmetric(
                        vertical:
                            BilderbuchMasse.duellBlasePaddingVertikal * skala,
                        horizontal:
                            BilderbuchMasse.duellBlasePaddingHorizontal * skala,
                      ),
                      decoration: BoxDecoration(
                        color: BilderbuchFarben.karte,
                        borderRadius: BorderRadius.circular(
                          BilderbuchMasse.duellBlaseRadius * skala,
                        ),
                        boxShadow: BilderbuchSchatten.dracheBlase(skala),
                      ),
                      child: Text(
                        blase!,
                        style: skaliertext(
                          context,
                          BilderbuchSchrift.dracheBlase,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
