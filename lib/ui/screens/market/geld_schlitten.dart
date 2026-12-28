import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../../games/markt/kasse.dart';
import '../../widgets/skala.dart';
import 'geld_stueck.dart';

/// Maße einer Reihe des Geld-Schlittens in dp (reine Rechnung): die Münz- und
/// Schein-Breite der Reihe nach dem Schrumpfen auf die verfügbare Breite, die
/// Lücke zwischen den Stücken und die Höhe der Reihe (das höchste Stück,
/// mindestens 72 für die Touch-Flächen).
class GeldReiheMass {
  const GeldReiheMass({
    required this.muenzBasis,
    required this.schein,
    required this.gap,
    required this.hoehe,
    required this.breite,
  });

  /// Basisgröße der Münzen der Reihe: der Durchmesser der größten Münze
  /// (2 €); die übrigen Münzen folgen daraus der zentralen Regel
  /// ([EuroGeld.muenzGroesseFuer], 1 € ≈ 0,91 der Basis).
  final double muenzBasis;

  /// Breite eines Scheins.
  final double schein;

  /// Lücke zwischen den Stücken der Reihe.
  final double gap;

  /// Höhe der Reihe.
  final double hoehe;

  /// Breite der ganzen Reihe (Stücke und Lücken).
  final double breite;

  /// Breite des Bildes von [stueck].
  double bildBreite(GeldStueck stueck) => EuroGeld.istMuenze(stueck.wert)
      ? EuroGeld.muenzGroesseFuer(stueck.wert, muenzBasis)
      : schein;

  /// Höhe des Bildes von [stueck].
  double bildHoehe(GeldStueck stueck) => EuroGeld.istMuenze(stueck.wert)
      ? bildBreite(stueck)
      : bildBreite(stueck) / EuroGeld.scheinVerhaeltnis;
}

/// Geld-Schlitten (Entwurf 06_mathe_markt): die Münzen und Scheine der Kasse
/// zum Antippen in Reihen – 40 über der Tisch-Karte, 18 zwischen den Reihen,
/// 18 zwischen Münzen und 24 zwischen Scheinen, jede Reihe mittig. Bis zu
/// drei Stücke je Reihe (ab Klasse 3 neun Stücke bis 500 €: fünf je Reihe,
/// damit es bei zwei Reihen bleibt); in der
/// Reihe liegt das kleine Geld links, der Nennwert steigt nach rechts (oben
/// 1/2/5 €, unten 10/20 €). Die Stücke haben Entwurfsgröße (Münzen nach der
/// zentralen Regel: 2 € 110, 1 € rund 100; Schein 206 breit) und schrumpfen
/// mit dem Platz; die Touch-Fläche jedes Stücks bleibt mindestens 72 × 72 dp.
class GeldSchlitten extends StatelessWidget {
  const GeldSchlitten({
    super.key,
    required this.stuecke,
    required this.onHinlegen,
  });

  /// Wählbare Stücke der Kasse.
  final List<GeldStueck> stuecke;

  final void Function(GeldStueck stueck) onHinlegen;

  /// Stücke je Reihe: drei (Entwurf), ab mehr als sechs Stücken fünf.
  static int proReihe(int anzahl) => anzahl <= 6 ? 3 : 5;

  /// Zahl der Reihen für [anzahl] Stücke.
  static int reihen(int anzahl) => (anzahl / proReihe(anzahl)).ceil();

  /// Die Stücke je Reihe, Nennwert aufsteigend wie im Entwurf (oben die
  /// Münzen 1/2/5 €, unten die Scheine; in der Reihe von links nach rechts
  /// steigend). Die Stücke sind über ihre Keys erreichbar, die Reihenfolge
  /// ändert daran nichts.
  static List<List<GeldStueck>> aufReihen(List<GeldStueck> stuecke) {
    final sortiert = [...stuecke]..sort((a, b) => a.wert.compareTo(b.wert));
    final je = proReihe(sortiert.length);
    return [
      for (var i = 0; i < sortiert.length; i += je)
        sortiert.sublist(i, math.min(i + je, sortiert.length)),
    ];
  }

  /// Abstand zwischen den Stücken einer Reihe: 18 zwischen Münzen, 24 in
  /// einer Reihe mit Scheinen (Entwurf), im Maßstab [skala].
  static double abstand(List<GeldStueck> reihe, double skala) =>
      reihe.any((s) => !EuroGeld.istMuenze(s.wert))
      ? BilderbuchMasse.schlittenScheinGap * skala
      : BilderbuchMasse.schlittenMuenzGap * skala;

  /// Maße der Reihe [reihe] in der Breite [breite] und im Maßstab [skala]:
  /// Stücke in Entwurfsgröße, dann schrumpft die Reihe (Faktor 0,94 je
  /// Schritt) so weit, bis alle Touch-Flächen (mindestens 72 breit) nebenein-
  /// ander passen.
  static GeldReiheMass reiheMass(
    List<GeldStueck> reihe, {
    required double skala,
    required double breite,
  }) {
    final gap = abstand(reihe, skala);
    // Größe der größten Münze (2 €) in Entwurfsgröße; 1 € und die übrigen
    // Münzen folgen über die zentrale Regel (Issue #44 AP3).
    final muenzVoll = BilderbuchMasse.schlittenMuenze * skala;
    final scheinVoll = BilderbuchMasse.schlittenSchein * skala;

    double flaechenBreite(double f) {
      var summe = 0.0;
      for (final s in reihe) {
        final bild = EuroGeld.istMuenze(s.wert)
            ? EuroGeld.muenzGroesseFuer(s.wert, muenzVoll * f)
            : scheinVoll * f;
        summe += math.max(BilderbuchMasse.touchMin, bild);
      }
      return summe + gap * (reihe.length - 1);
    }

    var f = 1.0;
    while (flaechenBreite(f) > breite && f > 0.3) {
      f *= 0.94;
    }
    var hoehe = BilderbuchMasse.touchMin;
    for (final s in reihe) {
      hoehe = math.max(
        hoehe,
        EuroGeld.istMuenze(s.wert)
            ? EuroGeld.muenzGroesseFuer(s.wert, muenzVoll * f)
            : scheinVoll * f / EuroGeld.scheinVerhaeltnis,
      );
    }
    return GeldReiheMass(
      muenzBasis: muenzVoll * f,
      schein: scheinVoll * f,
      gap: gap,
      hoehe: hoehe,
      breite: flaechenBreite(f),
    );
  }

  /// Höhe des ganzen Schlittens für [stuecke] in der Breite [breite]:
  /// 40 über der ersten Reihe, die Reihen, 18 zwischen ihnen.
  static double hoeheFuer(
    List<GeldStueck> stuecke, {
    required double skala,
    required double breite,
  }) {
    if (stuecke.isEmpty) return 0;
    final reihen = aufReihen(stuecke);
    var hoehe = BilderbuchMasse.schlittenOben * skala;
    for (var i = 0; i < reihen.length; i++) {
      hoehe += reiheMass(reihen[i], skala: skala, breite: breite).hoehe;
      if (i > 0) hoehe += BilderbuchMasse.schlittenReihenGap * skala;
    }
    return hoehe;
  }

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    if (stuecke.isEmpty) return const SizedBox.shrink();
    final reihen = aufReihen(stuecke);
    return LayoutBuilder(
      builder: (context, constraints) {
        return Column(
          children: [
            SizedBox(height: BilderbuchMasse.schlittenOben * skala),
            for (var r = 0; r < reihen.length; r++) ...[
              if (r > 0) SizedBox(height: BilderbuchMasse.schlittenReihenGap * skala),
              _reihe(context, reihen[r], constraints.maxWidth),
            ],
          ],
        );
      },
    );
  }

  /// Eine Reihe: die Stücke in [reiheMass] (Münze rund, Schein nach
  /// Bildverhältnis), mittig, mit der Lücke des Entwurfs.
  Widget _reihe(BuildContext context, List<GeldStueck> reihe, double breite) {
    final skala = BilderbuchSkala.of(context);
    final mass = reiheMass(reihe, skala: skala, breite: breite);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < reihe.length; i++) ...[
          if (i > 0) SizedBox(width: mass.gap),
          SizedBox(
            height: mass.hoehe,
            child: Center(
              child: GeldStueckKnopf(
                stueck: reihe[i],
                breite: mass.bildBreite(reihe[i]),
                onTap: () => onHinlegen(reihe[i]),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
