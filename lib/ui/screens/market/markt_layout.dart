import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../../games/markt/kasse.dart';
import '../../widgets/skala.dart';
import 'geld_schlitten.dart';
import 'tisch_karte.dart';

/// Höhen des Mathe-Markts (reine Rechnung, Entwurf 06_mathe_markt im
/// 800×1280-Rahmen, skaliert mit [BilderbuchSkala]; Touch-Ziele nie unter
/// 72 dp). Die Kette von oben nach unten: Kopfleiste, Markise, Waren-Reihe
/// (Bildhöhe flexibel), Holzbalken, Abstand, Wizzy-Sprechblase (Höhe der
/// Zeile), Tisch-Karte, Geld-Schlitten – oder beim Stapel-Vergleich und
/// Teilen die Antwort-Blasen –, Abstand, Knöpfe. Der Platz, der nach den
/// festen Gliedern übrig bleibt, geht zu vier Siebenteln an den Abstand vor
/// der Sprechblase (Entwurf 40, geklemmt) und im Rest an den Abstand vor
/// den Knöpfen; reicht der Platz für die Waren-Grafik nicht, schrumpft sie
/// (höchstens 150, mindestens 72).
class MarktLayout {
  MarktLayout.fuer({
    required Size flaeche,
    required this.blaseHoehe,
    required List<GeldStueck> stuecke,
    required this.mitKasse,
  }) : skala = BilderbuchSkala.fuer(flaeche),
       breite = flaeche.width,
       hoehe = flaeche.height,
       schlittenHoehe = mitKasse
           ? GeldSchlitten.hoeheFuer(stuecke, skala: BilderbuchSkala.fuer(flaeche), breite: flaeche.width)
           : 0;

  /// Bildschirmfläche des Screens (in der Shell, unterhalb Systemleisten).
  final double breite;
  final double hoehe;
  final double skala;

  /// Höhe der Wizzy-Zeile (Wizzy oder Blase mit ihrem unteren Abstand).
  final double blaseHoehe;

  /// Höhe des Geld-Schlittens (0 bei Antwort-Blasen).
  final double schlittenHoehe;

  /// Ob die Kasse im Spiel ist (sonst Antwort-Blasen).
  final bool mitKasse;

  /// Kleinste Waren-Grafik, damit die Ware erkennbar bleibt.
  static const double wareBildMin = 72;

  /// Anteil des freien Platzes vor der Sprechblase (Entwurf 40 vor der
  /// Blase, 30 vor den Knöpfen).
  static const double blaseAnteil = 4 / 7;

  double _dp(double wert) => wert * skala;

  /// Kopfleiste: Außenabstand oben plus runder Knopf (mindestens 72).
  double get kopfHoehe =>
      _dp(BilderbuchMasse.kopfPadding) +
      math.max(BilderbuchMasse.touchMin, _dp(BilderbuchMasse.rund));

  /// Markise: 20 unter der Kopfleiste, volle Breite im Bildverhältnis.
  double get markiseHoehe =>
      _dp(BilderbuchMasse.markiseOben) +
      breite * BilderbuchMasse.markiseHoehe / BilderbuchMasse.markiseBreite;

  /// Preisschild: Zeile (Schriftgröße × Zeilenhöhe) plus Innenabstand.
  double get schildHoehe => _dp(
    BilderbuchSchrift.preisSchild.fontSize! *
            BilderbuchSchrift.preisSchild.height! +
        2 * BilderbuchMasse.preisSchildPaddingVertikal,
  );

  /// Fester Teil der Waren-Reihe ohne die Grafik: 40 oben, 10 zum Schild,
  /// Schild.
  double get warenFest =>
      _dp(BilderbuchMasse.warenOben + BilderbuchMasse.wareGap) + schildHoehe;

  /// Holzbalken: 6 unter der Waren-Reihe, 14 hoch.
  double get balkenHoehe =>
      _dp(BilderbuchMasse.marktBalkenOben + BilderbuchMasse.marktBalkenHoehe);

  /// Tisch-Karte: 24 oben, Innenabstand, Inhalt mindestens 150, 6 für den
  /// Unterrand der Karte.
  double get tischHoehe =>
      _dp(BilderbuchMasse.tischOben) + TischKarte.hoehe(skala);

  /// Antwort-Blasen (Vergleich/Teilen) anstelle von Tisch und Schlitten:
  /// 24 oben, Blasen mindestens 72 (Entwurf 128).
  double get blasenHoehe =>
      _dp(BilderbuchMasse.marktBlasenOben) +
      math.max(BilderbuchMasse.touchMin, _dp(BilderbuchMasse.antwortBlasenHoehe));

  /// Knöpfe „Zurück“/„Bezahlen“: Knopf mindestens 72 (Entwurf 96), 40 unten.
  double get knopfHoehe =>
      _dp(BilderbuchMasse.marktKnopfUnten) +
      math.max(BilderbuchMasse.touchMin, _dp(BilderbuchMasse.knopfHoehe));

  /// Alles außer der Waren-Grafik und den beiden Abständen.
  double get fest =>
      kopfHoehe +
      markiseHoehe +
      warenFest +
      balkenHoehe +
      blaseHoehe +
      (mitKasse ? tischHoehe + schlittenHoehe : blasenHoehe) +
      knopfHoehe;

  /// Höhe der Waren-Grafiken: der Rest, geklemmt zwischen 72 und 150.
  double get wareBildHoehe => (hoehe - fest).clamp(
    math.min(wareBildMin, _dp(BilderbuchMasse.wareBild)),
    _dp(BilderbuchMasse.wareBild),
  );

  /// Freier Platz nach allen festen Gliedern (null, wenn es nicht reicht).
  double get frei => math.max(0, hoehe - fest - wareBildHoehe);

  /// Abstand zwischen Holzbalken und Sprechblase: vier Siebentel des freien
  /// Platzes, höchstens 40 (Entwurf).
  double get blaseOben => math.min(
    frei * blaseAnteil,
    _dp(BilderbuchMasse.marktBlaseAbstand),
  );
}
