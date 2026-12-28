import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Material, InkWell;

import '../../../app_theme.dart';
import '../../../games/markt/kasse.dart';
import '../../muenz_groesse.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/skala.dart';
import 'markt_keys.dart';

/// Geld des Mathe-Markts (Konvention „Geld“): eigenes Spielgeld aus
/// `assets/ui/` mit Euro-Nennwerten, kein Zeichnen und keine Abbilder echter
/// Euro-Scheine oder -Münzen (Quelle: `docs/design/quellen/geld.py`). Die
/// Grafik richtet sich nach dem **Nennwert** – 1 € und 2 € sind Münzen, 5 €
/// bis 500 € Scheine; einen 1000-€-Schein gibt es nicht (Issue #111). Die
/// Kasse der Runde (lib/games) führt 5 € und 10 € als „Münze“; der Key des
/// Stücks (`markt-muenze-5`) bleibt deshalb stabil, das Bild ist der Schein.
/// Für einen Nennwert ohne Grafik bleibt [FallbackSchein] als Rückfall.
///
/// Die Anzeigegröße der Münzen folgt der zentralen Regel
/// (`lib/ui/muenz_groesse.dart`): linear in der Pixelbreite der PNGs, die
/// größte Münze (2 €) erhält die Basisgröße – 1 € und 2 € stehen damit im
/// Größenverhältnis der echten Münzen (23,25 zu 25,75 mm).
abstract final class EuroGeld {
  /// Bildverhältnis (Breite / Höhe) der Schein-Grafiken (788 × 428 bis
  /// 1028 × 548) – für Größenrechnungen ohne Bild.
  static const double scheinVerhaeltnis = 1.81;

  /// Grafik für den Nennwert [wert]; `null` ohne Asset.
  static String? assetFuer(int wert) {
    final muenze = muenzwertFuer(wert);
    if (muenze != null) return muenzAsset(muenze);
    return switch (wert) {
      5 => BilderbuchAssets.schein5,
      10 => BilderbuchAssets.schein10,
      20 => BilderbuchAssets.schein20,
      50 => BilderbuchAssets.schein50,
      100 => BilderbuchAssets.schein100,
      200 => BilderbuchAssets.schein200,
      500 => BilderbuchAssets.schein500,
      _ => null,
    };
  }

  /// Die Münze des Nennwerts [wert] (1 €, 2 €); `null` für Scheine.
  static Muenzwert? muenzwertFuer(int wert) => switch (wert) {
    1 => Muenzwert.e1,
    2 => Muenzwert.e2,
    _ => null,
  };

  /// Ob der Nennwert als Münze (1 €, 2 €) oder als Schein gezeigt wird.
  static bool istMuenze(int wert) => muenzwertFuer(wert) != null;

  /// Durchmesser der Münze mit dem Nennwert [wert] für die Basisgröße
  /// [basis] (Größe der größten Münze) – die zentrale Münz-Größenregel
  /// ([muenzGroesse]) für die Stücke der Kasse.
  static double muenzGroesseFuer(int wert, double basis) =>
      muenzGroesse(muenzwertFuer(wert)!, basis);

  /// Grundfarbe des Scheins (Rückfall ohne Grafik).
  static Color fallbackFarbe(int wert) => switch (wert) {
    50 => BilderbuchFarben.euro50,
    100 => BilderbuchFarben.euro100,
    200 => BilderbuchFarben.euro200,
    _ => BilderbuchFarben.euro500,
  };

  /// Semantik des Stücks: „1-Euro-Münze“, „5-Euro-Schein“.
  static String bezeichnung(int wert) =>
      istMuenze(wert) ? '$wert-Euro-Münze' : '$wert-Euro-Schein';
}

/// Eine der fünf Münzen ([Muenzwert]) als Bild: die PNG aus `assets/ui/`
/// (nie verzerrt, `contain`) rund mit weichem Schatten darunter
/// – derselbe Rahmen wie die Geldstücke des Markts. Die Größe kommt
/// ausschließlich aus der zentralen Regel: [EuroMuenze.nachRegel] setzt den
/// Durchmesser über [muenzGroesse] aus der Basisgröße der größten Münze.
class EuroMuenze extends StatelessWidget {
  /// Die Münze [wert] mit dem Durchmesser [durchmesser] dp.
  const EuroMuenze({
    super.key,
    required this.wert,
    required this.durchmesser,
    this.drehung = 0,
  });

  /// Die Münze [wert] in der Größe der zentralen Regel für die Basisgröße
  /// [basis] (Durchmesser der größten Münze, 2 €): `muenzGroesse(wert, basis)`
  /// – so stehen alle fünf Münzen zueinander im Größenverhältnis ihrer PNGs.
  EuroMuenze.nachRegel(
    this.wert, {
    super.key,
    required double basis,
    this.drehung = 0,
  }) : durchmesser = muenzGroesse(wert, basis);

  final Muenzwert wert;

  /// Durchmesser in dp.
  final double durchmesser;

  /// Drehung in Grad.
  final double drehung;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    return Transform.rotate(
      angle: drehung * math.pi / 180,
      child: Container(
        width: durchmesser,
        height: durchmesser,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: BilderbuchFarben.geldSchatten,
              offset: Offset(0, 6 * skala),
              blurRadius: 6 * skala,
            ),
          ],
        ),
        child: BilderbuchBild(
          muenzAsset(wert),
          breite: durchmesser,
          hoehe: durchmesser,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

/// Ein Geldstück als Bild in [breite] dp: die Grafik aus `assets/ui/` (nie
/// verzerrt, `contain`) mit weichem Schatten darunter (Entwurf:
/// `drop-shadow(0 6px 6px rgba(0,0,0,.25))`), Scheine auf dem Tisch um
/// [drehung] Grad gedreht. Die Höhe folgt dem Bildverhältnis.
class GeldStueckBild extends StatelessWidget {
  const GeldStueckBild({
    super.key,
    required this.wert,
    required this.breite,
    this.drehung = 0,
  });

  /// Nennwert in €.
  final int wert;

  /// Breite in dp (Höhe nach Bildverhältnis; beim Fallback-Schein 1,81).
  final double breite;

  /// Drehung in Grad (Scheine auf dem Tisch: −4°).
  final double drehung;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final muenze = EuroGeld.muenzwertFuer(wert);
    if (muenze != null) {
      // Münze: dieselbe Grafik und Größe wie [EuroMuenze] – die Breite hat
      // der Aufrufer bereits über die zentrale Münz-Größenregel bestimmt.
      return EuroMuenze(wert: muenze, durchmesser: breite, drehung: drehung);
    }
    final hoehe = breite / EuroGeld.scheinVerhaeltnis;
    final asset = EuroGeld.assetFuer(wert);
    final schatten = BoxShadow(
      color: BilderbuchFarben.geldSchatten,
      offset: Offset(0, 6 * skala),
      blurRadius: 6 * skala,
    );
    final Widget bild = asset == null
        ? FallbackSchein(wert: wert, breite: breite, hoehe: hoehe)
        : BilderbuchBild(
            asset,
            breite: breite,
            hoehe: hoehe,
            fit: BoxFit.contain,
          );
    return Transform.rotate(
      angle: drehung * math.pi / 180,
      child: Container(
        width: breite,
        height: hoehe,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8 * skala),
          boxShadow: [schatten],
        ),
        child: bild,
      ),
    );
  }
}

/// Schein ohne Grafik (Rückfall): Fläche in der Grundfarbe des Scheins mit
/// weißem Innenrand und dem Nennwert in Fredoka 700/40 –
/// kein Malen, nur eine Fläche mit Schrift; die Form folgt dem
/// Bildverhältnis der Schein-Grafiken.
class FallbackSchein extends StatelessWidget {
  const FallbackSchein({
    super.key,
    required this.wert,
    required this.breite,
    required this.hoehe,
  });

  final int wert;
  final double breite;
  final double hoehe;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    // Weiß nur auf dem dunklen 500er, sonst Tinte.
    final dunkel = EuroGeld.fallbackFarbe(wert) == BilderbuchFarben.euro500;
    return Semantics(
      label: '$wert Euro',
      child: Container(
        width: breite,
        height: hoehe,
        padding: EdgeInsets.all(6 * skala),
        decoration: BoxDecoration(
          color: BilderbuchFarben.karte,
          borderRadius: BorderRadius.circular(10 * skala),
        ),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: EuroGeld.fallbackFarbe(wert),
            borderRadius: BorderRadius.circular(6 * skala),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10 * skala),
              child: Text(
                '$wert €',
                maxLines: 1,
                style: skaliertext(
                  context,
                  dunkel
                      ? BilderbuchSchrift.euroSchein
                      : BilderbuchSchrift.euroScheinText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Geldstück im Geld-Schlitten (Entwurf: Münzen und Scheine zum Antippen):
/// das Bild in [breite] dp auf einer Touch-Fläche von mindestens 72 × 72 dp,
/// Key [MarktKeys.stueck] auf dem InkWell (die Fläche selbst), beim Drücken
/// schrumpft das Bild kurz.
class GeldStueckKnopf extends StatefulWidget {
  const GeldStueckKnopf({
    super.key,
    required this.stueck,
    required this.breite,
    required this.onTap,
  });

  final GeldStueck stueck;

  /// Breite des Bildes in dp.
  final double breite;

  final VoidCallback onTap;

  /// Höhe des Bildes in dp: Münzen rund, Scheine nach dem Bildverhältnis.
  double get bildHoehe => EuroGeld.istMuenze(stueck.wert)
      ? breite
      : breite / EuroGeld.scheinVerhaeltnis;

  /// Höhe der Touch-Fläche: nie unter 72 dp, sonst das Bild.
  static double flaeche(double bildHoehe) =>
      math.max(BilderbuchMasse.touchMin, bildHoehe);

  @override
  State<GeldStueckKnopf> createState() => _GeldStueckKnopfState();
}

class _GeldStueckKnopfState extends State<GeldStueckKnopf> {
  static const double _druckSkala = 0.92;

  bool _gedrueckt = false;

  @override
  Widget build(BuildContext context) {
    final wert = widget.stueck.wert;
    final bildHoehe = widget.bildHoehe;
    return Semantics(
      button: true,
      label: '${EuroGeld.bezeichnung(wert)} hinlegen',
      child: Material(
        color: BilderbuchFarben.durchsichtig,
        child: InkWell(
          key: MarktKeys.stueck(widget.stueck),
          onTap: widget.onTap,
          splashColor: BilderbuchFarben.karte.withValues(alpha: 0.18),
          highlightColor: BilderbuchFarben.durchsichtig,
          onHighlightChanged: (an) {
            if (mounted) setState(() => _gedrueckt = an);
          },
          child: SizedBox(
            width: math.max(BilderbuchMasse.touchMin, widget.breite),
            height: GeldStueckKnopf.flaeche(bildHoehe),
            child: Center(
              child: Transform.scale(
                scale: _gedrueckt ? _druckSkala : 1,
                child: GeldStueckBild(wert: wert, breite: widget.breite),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
