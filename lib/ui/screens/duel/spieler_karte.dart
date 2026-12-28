import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../../games/duell/runde.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/karte.dart';
import '../../widgets/skala.dart';
import '../../widgets/sterne_reihe.dart';

/// Spielerkarte des Rechen-Duells (Entwurf 07_rechen_duell `spieler()`):
/// weiße Karte (Radius 32, Unterrand 6) mit Innenabstand 14/18, dem Avatar-
/// Kreis (66; „Du“ in Lila-Hell mit Wizzy, „Funki“ in Mint-Hell mit dem
/// Drachen), 12 Abstand, dem Namen in Fredoka 700/26 und fünf Sternen à 28
/// (4 Abstand). Die rechte Karte spiegelt die Reihe (Avatar rechts, Text
/// rechtsbündig, Sterne rechtsbündig).
///
/// Die Karte zeigt den Punktestand als Sterne (wer zuerst
/// [DuellRunde.punkteZiel] hat, gewinnt); [sterne] ist 0..5. Nicht interaktiv.
class SpielerKarte extends StatelessWidget {
  const SpielerKarte({
    super.key,
    required this.name,
    required this.bild,
    required this.sterne,
    this.rechts = false,
    this.avatarFarbe = BilderbuchFarben.lilaHell,
    this.bildBreite = BilderbuchMasse.duellAvatarDrache,
    this.bildOben = BilderbuchMasse.duellAvatarDracheOben,
  }) : assert(
         sterne >= 0 && sterne <= DuellRunde.punkteZiel,
         'sterne muss 0..${DuellRunde.punkteZiel} sein.',
       );

  /// Name („Du“, „Funki“).
  final String name;

  /// Grafik im Avatar-Kreis (`BilderbuchAssets.wizzy`, `.drache`).
  final String bild;

  /// Gefüllte Sterne (0..5).
  final int sterne;

  /// Rechte Karte: Reihe gespiegelt, Text rechtsbündig.
  final bool rechts;

  /// Flächenfarbe des Avatar-Kreises.
  final Color avatarFarbe;

  /// Breite der Grafik im Kreis und ihr Außenabstand oben (im Entwurf
  /// `margin-top`; die Grafik bleibt mittig und rückt um die Hälfte nach
  /// unten, wie im CSS-Raster).
  final double bildBreite;
  final double bildOben;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final avatar = BilderbuchMasse.duellAvatar * skala;
    final text = Column(
      crossAxisAlignment: rechts
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          maxLines: 1,
          style: skaliertext(context, BilderbuchSchrift.duellName),
        ),
        SizedBox(height: BilderbuchMasse.duellNameSterneGap * skala),
        SterneReihe(
          anzahl: sterne,
          von: DuellRunde.punkteZiel,
          groesse: BilderbuchMasse.duellSterne,
        ),
      ],
    );
    final inhalt = Row(
      children: [
        if (rechts) ...[
          Expanded(child: text),
          SizedBox(width: BilderbuchMasse.duellKarteGap * skala),
        ],
        Container(
          width: avatar,
          height: avatar,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: avatarFarbe, shape: BoxShape.circle),
          alignment: Alignment.center,
          padding: EdgeInsets.only(top: bildOben * skala),
          child: BilderbuchBild(bild, breite: bildBreite * skala),
        ),
        if (!rechts) ...[
          SizedBox(width: BilderbuchMasse.duellKarteGap * skala),
          Expanded(child: text),
        ],
      ],
    );
    return Semantics(
      label: '$name: $sterne von ${DuellRunde.punkteZiel} Sternen',
      child: BilderbuchKarte(
        padding: const EdgeInsets.symmetric(
          vertical: BilderbuchMasse.duellKartePaddingVertikal,
          horizontal: BilderbuchMasse.duellKartePaddingHorizontal,
        ),
        child: inhalt,
      ),
    );
  }
}
