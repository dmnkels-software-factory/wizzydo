import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../../games/duell/liga.dart';
import '../../widgets/bild_filter.dart';
import '../../widgets/bonbon_knopf.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/skala.dart';
import 'liga_badge.dart';
import 'liga_keys.dart';
import 'sieg_kreise.dart';

/// Zustand einer Liga-Karte (Entwurf 08_ligen): gesperrt (noch nicht
/// erreicht, grau und halb durchsichtig), aktuell (Gelb-Ring, Sieg-Kreise
/// und Knopf „Spielen“) oder geschafft („Urkunde geschafft!“).
enum LigaKarteZustand { gesperrt, aktuell, geschafft }

/// Liga-Karte der Liga-Übersicht (Entwurf 08_ligen): weiße Karte (Radius 32,
/// Unterrand 6 plus weicher Schatten), Innenabstand 22/30, darin die Medaille
/// der Liga (`liga_holz` … `liga_gold` aus `assets/ui/`; 110 breit in der
/// aktuellen Liga, sonst 90), 24 daneben der Name (Fredoka 700/38 bzw. 32)
/// mit Status darunter – Sieg-Kreise in der aktuellen Liga, sonst
/// „Urkunde geschafft!“ (Mint-Dunkel) oder „Noch gesperrt“ (Tinte 2) – und in
/// der aktuellen Liga rechts der Bonbon-Knopf „Spielen“ (84 hoch, Mint).
///
/// Die aktuelle Karte trägt den Gelb-Ring des Entwurfs (6 dp Gelb, 6 dp
/// Gelb-Dunkel-Unterrand, weicher Schatten); die gesperrte Karte liegt mit
/// 60 % Deckkraft über der Arena, ihre Medaille in Graustufen.
class LigaKarte extends StatelessWidget {
  const LigaKarte({
    super.key,
    required this.liga,
    required this.zustand,
    this.siege = 0,
    this.medailleKey,
    this.statusKey,
    this.onSpielen,
    this.spielenKey,
  });

  final DuellLiga liga;
  final LigaKarteZustand zustand;

  /// Errungene Siege in der aktuellen Liga (0 … 3).
  final int siege;

  /// Zusätzlicher Key um die Medaille (bestehender Key `liga-urkunde-<i>`).
  final Key? medailleKey;

  /// Zusätzlicher Key um den Status (bestehender Key `liga-status`).
  final Key? statusKey;

  /// Aktion des Knopfs „Spielen“ (nur in der aktuellen Liga).
  final VoidCallback? onSpielen;

  /// Zusätzlicher Key um den Knopf (`liga-spielen`).
  final Key? spielenKey;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final aktuell = zustand == LigaKarteZustand.aktuell;
    final gesperrt = zustand == LigaKarteZustand.gesperrt;
    final medailleBreite =
        (aktuell
                ? BilderbuchMasse.ligenMedailleAktuell
                : BilderbuchMasse.ligenMedaille) *
        skala;
    Widget medaille = BilderbuchBild(
      LigaBadge.medaille(liga),
      key: medailleKey,
      breite: medailleBreite,
      hoehe: medailleBreite * LigaBadge.medailleVerhaeltnis,
    );
    if (gesperrt) {
      medaille = ColorFiltered(
        colorFilter: sattigungsFilter(0),
        child: medaille,
      );
    }

    final Widget status = switch (zustand) {
      LigaKarteZustand.aktuell => Padding(
        key: statusKey,
        padding: EdgeInsets.only(
          top: BilderbuchMasse.ligenSiegeOben * skala,
        ),
        child: SiegKreise(
          siege: siege,
          von: DuellLiga.siegeBisAufstieg,
        ),
      ),
      LigaKarteZustand.geschafft => Padding(
        key: statusKey,
        padding: EdgeInsets.only(
          top: BilderbuchMasse.ligenStatusOben * skala,
        ),
        child: Text(
          LigaTexte.geschafft,
          style: skaliertext(context, BilderbuchSchrift.ligaStatusGeschafft),
        ),
      ),
      LigaKarteZustand.gesperrt => Padding(
        key: statusKey,
        padding: EdgeInsets.only(
          top: BilderbuchMasse.ligenStatusOben * skala,
        ),
        child: Text(
          LigaTexte.gesperrt,
          style: skaliertext(context, BilderbuchSchrift.ligaStatus),
        ),
      ),
    };

    final karte = Container(
      padding: EdgeInsets.symmetric(
        vertical: BilderbuchMasse.ligenKartePaddingVertikal * skala,
        horizontal: BilderbuchMasse.ligenKartePaddingHorizontal * skala,
      ),
      decoration: BoxDecoration(
        color: BilderbuchFarben.karte,
        borderRadius: BorderRadius.circular(BilderbuchRadien.karte * skala),
        boxShadow: aktuell
            ? BilderbuchSchatten.ligenAktuell(skala)
            : BilderbuchSchatten.karte,
      ),
      child: Row(
        children: [
          medaille,
          SizedBox(width: BilderbuchMasse.ligenKarteInhaltGap * skala),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  liga.anzeigeName,
                  maxLines: 1,
                  style: skaliertext(
                    context,
                    aktuell
                        ? BilderbuchSchrift.ligaNameAktuell
                        : BilderbuchSchrift.ligaName,
                  ),
                ),
                status,
              ],
            ),
          ),
          if (aktuell) ...[
            SizedBox(width: BilderbuchMasse.ligenKarteInhaltGap * skala),
            BonbonKnopf(
              key: spielenKey,
              id: 'liga-spielen',
              label: LigaTexte.spielen,
              farbe: BonbonFarbe.mint,
              hoehe: BilderbuchMasse.ligenKnopfHoehe,
              textStil: BilderbuchSchrift.ligaKnopf,
              innenabstand: BilderbuchMasse.ligenKnopfInnen,
              volleBreite: false,
              onTap: onSpielen,
            ),
          ],
        ],
      ),
    );
    if (!gesperrt) return karte;
    return Opacity(
      opacity: BilderbuchMasse.ligenGesperrtDeckkraft,
      child: karte,
    );
  }
}
