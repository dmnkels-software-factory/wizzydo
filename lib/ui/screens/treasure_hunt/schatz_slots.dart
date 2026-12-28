import 'dart:math' as math;
import 'dart:ui';

import '../../../app_theme.dart';

/// Platz einer Truhe auf der Schatzkarte im Entwurfs-Rahmen 800 × 1280.
typedef TruhePlatz = ({Offset mitte, double breite, double deckkraft});

/// Platzierung der Truhen und von Wizzy auf der Karte (Entwurf 05_schatzsuche,
/// `build.py`: offene Truhe 200 breit bei (300, 200), aktuelle 180 bei
/// (220, 440) mit Glühen, nächste 150 bei (290, 650) mit 85 %, Wizzy 120 bei
/// (400, 470)). Reine Rechnung ohne Widgets – die relative Position [r] ist
/// 0 für die aktuelle Truhe, −1 für die vorherige (offen), +1 für die nächste;
/// Zwischenwerte entstehen beim Nachrücken der Karte nach dem Stationswechsel.
class SchatzSlots {
  SchatzSlots._();

  /// Bildverhältnisse der Grafiken aus `assets/ui/`: Truhe 512 × 483 (zu und
  /// offen), Wizzy 512 × 584.
  static const double truheVerhaeltnis = 483 / 512;
  static const double wizzyVerhaeltnis = 584 / 512;

  /// Mitte, Breite und Deckkraft der Truhe an relativer Position [r].
  ///
  /// −1 … 0: von der obersten sichtbaren (offen) zur aktuellen;
  /// 0 … 1: von der aktuellen zur nächsten (schmaler, blasser);
  /// darüber / darunter: je Platz weiter (ausblendend hinter Kopfleiste bzw.
  /// Spruch-Band).
  static TruhePlatz platz(double r) {
    final oben = BilderbuchMasse.truhePlatzOben;
    final aktuell = BilderbuchMasse.truhePlatzAktuell;
    final naechste = BilderbuchMasse.truhePlatzNaechste;
    if (r <= -1) {
      final d = -r - 1;
      return (
        mitte: oben + BilderbuchMasse.truheSchrittOben * d,
        breite: BilderbuchMasse.truheOffen,
        deckkraft: (1 - 2 * d).clamp(0.0, 1.0),
      );
    }
    if (r < 0) {
      final t = r + 1;
      return (
        mitte: _lerpOffset(oben, aktuell, t),
        breite: _lerp(BilderbuchMasse.truheOffen, BilderbuchMasse.truheAktuell, t),
        deckkraft: 1,
      );
    }
    if (r <= 1) {
      return (
        mitte: _lerpOffset(aktuell, naechste, r),
        breite: _lerp(BilderbuchMasse.truheAktuell, BilderbuchMasse.truheEntfernt, r),
        deckkraft: _lerp(1, BilderbuchMasse.truheEntferntDeckkraft, r),
      );
    }
    final d = r - 1;
    return (
      mitte: naechste + BilderbuchMasse.truheSchrittUnten * d,
      breite: BilderbuchMasse.truheEntfernt,
      deckkraft: _lerp(BilderbuchMasse.truheEntferntDeckkraft, 0, d).clamp(0.0, 1.0),
    );
  }

  /// Breite der Truhe mit Öffnungs-Fortschritt [offen] (0 = zu, 1 = offen):
  /// beim Öffnen wächst sie an ihrem Platz auf die Breite der offenen Truhe.
  static double breite(double r, double offen) =>
      _lerp(platz(r).breite, BilderbuchMasse.truheOffen, offen);

  /// Deckkraft des Glühens: nur die aktuelle bzw. gerade ankommende,
  /// noch geschlossene Truhe glüht, und schwächer, je weiter das Zeitfenster
  /// abgelaufen ist ([fackelAnteil] 1 → 0) – die Fackel des bisherigen Looks
  /// (kein Zahlen-Countdown).
  static double gluehen(double r, double offen, double fackelAnteil) {
    final aktuell = (1 - 2 * r).clamp(0.0, 1.0);
    final fenster = _lerp(BilderbuchMasse.truheGlowMinDeckkraft, 1, fackelAnteil);
    return (1 - offen) * aktuell * fenster;
  }

  /// Wizzy an der Truhe mit relativer Position [r]: Oberkante 30 unter der
  /// Oberkante der Truhe, linke Kante an ihrer rechten Kante (Entwurf: Truhe
  /// 220 … 400, Wizzy ab 400).
  static ({Offset obenLinks, double breite, double hoehe}) wizzy(
    double r,
    double offen,
  ) {
    final p = platz(r);
    final truheBreite = breite(r, offen);
    final truheHoehe = truheBreite * truheVerhaeltnis;
    final w = BilderbuchMasse.wizzyKarte;
    return (
      obenLinks: Offset(
        p.mitte.dx + truheBreite / 2,
        p.mitte.dy - truheHoehe / 2 + BilderbuchMasse.wizzyTruheAbstand,
      ),
      breite: w,
      hoehe: w * wizzyVerhaeltnis,
    );
  }

  /// Lauf-Anteil von Wizzy zwischen 10 % und 70 % des Stationswechsels
  /// (0 → 1); davor und danach steht er.
  static double lauf(double laufFortschritt) => ((laufFortschritt -
          BilderbuchMasse.wizzyLaufVon) /
      (BilderbuchMasse.wizzyLaufBis - BilderbuchMasse.wizzyLaufVon))
      .clamp(0.0, 1.0);

  /// Hüpf-Versatz (nach oben, negativ) während des Laufs: drei Hüpfer, am
  /// Anfang und Ende 0.
  static double huepf(double lauf) {
    final t = lauf.clamp(0.0, 1.0);
    if (t <= 0 || t >= 1) return 0;
    return -BilderbuchMasse.wizzyHuepfHoehe *
        math.sin(t * math.pi * 3).abs() *
        math.sin(t * math.pi);
  }

  static double _lerp(double a, double b, double t) => lerpDouble(a, b, t)!;

  static Offset _lerpOffset(Offset a, Offset b, double t) =>
      Offset(lerpDouble(a.dx, b.dx, t)!, lerpDouble(a.dy, b.dy, t)!);
}
