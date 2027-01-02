import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/widgets.dart' show Alignment, Curves;

import '../../../app_theme.dart';

/// Platz einer Truhe auf der Schatzkarte im Entwurfs-Rahmen 800 × 1280.
typedef TruhePlatz = ({Offset mitte, double breite, double deckkraft});

/// Platzierung der Truhen und Wizzys auf der Karte (Entwurf 05_schatzsuche,
/// `build.py`: offene Truhe 200 breit bei (300, 200), aktuelle 180 bei
/// (220, 440) mit Glühen, nächste 150 bei (290, 650) mit 85 %, Wizzy 120 bei
/// (400, 470)). Reine Rechnung ohne Widgets – die relative Position [r] ist
/// 0 für die aktuelle Truhe, −1 für die vorherige (offen), +1 für die nächste;
/// Zwischenwerte entstehen beim Nachrücken der Karte nach dem Stationswechsel.
class SchatzSlots {
  SchatzSlots._();

  /// Bildverhältnisse der Grafiken aus `assets/ui/`: Truhe 512 × 483 (zu),
  /// Wizzy 512 × 584.
  static const double truheVerhaeltnis = 483 / 512;
  static const double wizzyVerhaeltnis = 584 / 512;

  /// Ebenen der offenen Truhe (Issue #11 AP1; `truhe_deckel_offen`,
  /// `truhe_schatz`, `truhe_koerper` aus `docs/design/quellen/truhe/`, viewBox
  /// −10 −46 160 168 auf eine 140 breite Truhe): Bei Truhenbreite `b` sind
  /// sie 160/140 · b breit und 168/140 · b hoch und liegen gegenüber der
  /// linken oberen Ecke von `truhe.png` um 10/140 · b weiter links und
  /// 34/140 · b weiter oben – so steht der Boden der Kiste genau auf dem
  /// Boden der geschlossenen Truhe. Der Deckel klappt um seine Scharnierlinie
  /// bei 58,3 % der Bildhöhe (`Alignment(0, 0.167)`).
  static const double truheEbeneBreite = 160 / 140;
  static const double truheEbeneHoehe = 168 / 140;
  static const double truheEbeneLinks = -10 / 140;
  static const double truheEbeneOben = -34 / 140;
  static const Alignment truheDeckelDrehpunkt = Alignment(0, 0.167);

  /// Mitte, Breite und Deckkraft der Truhe an relativer Position [r].
  ///
  /// −1 … 0: von der obersten sichtbaren (offen) zur aktuellen;
  /// 0 … 1: von der aktuellen zur nächsten (schmaler, blasser);
  /// darüber / darunter: je Platz weiter (ausblendend hinter Kopfleiste bzw.
  /// Spruch-Band).
  ///
  /// [kopfUnten] (Entwurfs-Koordinate der Unterkante der Kopfleiste, Screen-
  /// absolut; Standard: keine Vorgabe): Die offene Truhe am oberen Platz
  /// rückt – und mit ihr die Plätze darüber – so weit nach unten, dass ihr
  /// Deckel (Bildfläche [truheEbeneOben] über dem Rahmen) die Kopfleiste
  /// nicht berührt ([BilderbuchMasse.truheKopfAbstand] frei). Auf dem Entwurf
  /// (800 × 1280, Kopfleiste 100 hoch) ändert das nichts; auf kleinen
  /// Bildschirmen ist die Kopfleiste relativ höher (Touch-Ziel 72 dp), dort
  /// ragte der Deckel sonst hinter sie.
  static TruhePlatz platz(double r, {double kopfUnten = double.negativeInfinity}) {
    final oben = _platzOben(kopfUnten);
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

  /// Mitte der offenen Truhe am oberen Platz: Entwurfsposition
  /// ([BilderbuchMasse.truhePlatzOben]), bei Vorgabe [kopfUnten] mindestens
  /// so weit unten, dass ihr Deckel die Kopfleiste nicht berührt (siehe
  /// [platz]).
  static Offset _platzOben(double kopfUnten) {
    final oben = BilderbuchMasse.truhePlatzOben;
    if (!kopfUnten.isFinite) return oben;
    final b = BilderbuchMasse.truheOffen;
    final rahmenOben = oben.dy - b * truheVerhaeltnis / 2;
    final deckelOben = rahmenOben + b * truheEbeneOben;
    final nachUnten = math.max(0.0, kopfUnten + BilderbuchMasse.truheKopfAbstand - deckelOben);
    return Offset(oben.dx, oben.dy + nachUnten);
  }

  /// Anteil des Aufklappens (0 … 1) im Öffnungs-Fortschritt [offen]: Bis
  /// [BilderbuchMasse.truheWackelnBis] wackelt die Truhe nur (0), danach
  /// klappt sie bis 1 linear auf.
  static double oeffnenQ(double offen) =>
      ((offen - BilderbuchMasse.truheWackelnBis) /
              (1 - BilderbuchMasse.truheWackelnBis))
          .clamp(0.0, 1.0);

  /// Mitte, Breite und Deckkraft der Truhe an relativer Position [r] mit
  /// Öffnungs-Fortschritt [offen] (0 = zu, 1 = offen; Issue #11 AP1): Beim
  /// Öffnen wächst sie an Platz 0 mit `Curves.easeOut` von 180 auf
  /// [BilderbuchMasse.truheOffenGross] – die Unterkante bleibt stehen, sie
  /// wächst nach oben. Rückt die Karte weiter (r von 0 nach −1), schrumpft
  /// sie weich auf die Breite der offenen Truhe (200); weiter oben bleibt sie
  /// offen und voll. [kopfUnten] siehe [platz].
  static TruhePlatz truhe(double r, double offen, {double kopfUnten = double.negativeInfinity}) {
    final p = platz(r, kopfUnten: kopfUnten);
    final zuwachs =
        (BilderbuchMasse.truheOffenGross - BilderbuchMasse.truheAktuell) *
        Curves.easeOut.transform(oeffnenQ(offen));
    if (r >= 0) {
      // Aktuelle → nächste: der Zuwachs klingt auf dem Weg zur nächsten ab.
      final breite = p.breite + zuwachs * (1 - r).clamp(0.0, 1.0);
      return (mitte: _mitteMitUnterkante(p, breite), breite: breite, deckkraft: p.deckkraft);
    }
    if (r > -1) {
      // Aktuelle → oben: von der gewachsenen Truhe weich auf die offene
      // Truhe (200) am oberen Platz.
      final gross = _mitteMitUnterkante(platz(0), BilderbuchMasse.truheAktuell + zuwachs);
      final t = r + 1;
      return (
        mitte: _lerpOffset(platz(-1, kopfUnten: kopfUnten).mitte, gross, t),
        breite: _lerp(BilderbuchMasse.truheOffen, BilderbuchMasse.truheAktuell + zuwachs, t),
        deckkraft: 1,
      );
    }
    return p;
  }

  /// Breite der Truhe mit Öffnungs-Fortschritt [offen] (0 = zu, 1 = offen),
  /// siehe [truhe].
  static double breite(double r, double offen) => truhe(r, offen).breite;

  /// Mitte der Truhe, wenn sie [breite] breit ist, mit unveränderter
  /// Unterkante ihres Platzes [p] (beim Öffnen wächst sie nach oben).
  static Offset _mitteMitUnterkante(TruhePlatz p, double breite) =>
      Offset(p.mitte.dx, p.mitte.dy + (p.breite - breite) * truheVerhaeltnis / 2);

  /// Überhang der Bildfläche der offenen Truhe über den Rahmen von
  /// `truhe.png` (an jeder Seite 10/140 · b der gewachsenen Truhe), mit dem
  /// Öffnen anwachsend, 0 bei geschlossener Truhe – Wizzy steht an der
  /// Bildfläche, damit die Ebenen ihn nicht überdecken.
  static double truheBildUeberhang(double offen) =>
      -truheEbeneLinks *
      BilderbuchMasse.truheOffenGross *
      Curves.easeOut.transform(oeffnenQ(offen));

  /// Wizzy an der Truhe mit relativer Position [r] (0 = an der aktuellen,
  /// 1 = an der nächsten): Oberkante 30 unter der Oberkante der Truhe,
  /// linke Kante an ihrer rechten Kante (Entwurf: Truhe 220 … 400, Wizzy ab
  /// 400) plus [ueberhang] ([truheBildUeberhang] der offenen Truhe). Beim
  /// Lauf (0 → 1) gleitet er vom Rand der aktuellen (offen: gewachsenen)
  /// Truhe zum Rand der nächsten (geschlossen, 150 breit) – Mitte und Breite
  /// auf derselben Strecke, kein Sprung; der Überhang bleibt während des
  /// Laufs, damit Wizzy nie über der offenen Truhe steht.
  static ({Offset obenLinks, double breite, double hoehe}) wizzy(
    double r,
    double offen, {
    double ueberhang = 0,
  }) {
    final start = truhe(0, offen);
    final ziel = platz(1);
    final t = r.clamp(0.0, 1.0);
    final mitte = _lerpOffset(start.mitte, ziel.mitte, t);
    final breite = _lerp(start.breite, ziel.breite, t);
    final truheHoehe = breite * truheVerhaeltnis;
    final w = BilderbuchMasse.wizzyKarte;
    return (
      obenLinks: Offset(
        mitte.dx + breite / 2 + ueberhang,
        mitte.dy - truheHoehe / 2 + BilderbuchMasse.wizzyTruheAbstand,
      ),
      breite: w,
      hoehe: w * wizzyVerhaeltnis,
    );
  }

  /// Deckkraft des Glühens: nur die aktuelle, noch geschlossene Truhe glüht
  /// (ab dem ersten Wackeln nicht mehr), und schwächer, je weiter das
  /// Zeitfenster abgelaufen ist ([fackelAnteil] 1 → 0) – die Fackel des
  /// bisherigen Looks (kein Zahlen-Countdown).
  static double gluehen(double r, double offen, double fackelAnteil) {
    final aktuell = (1 - 2 * r).clamp(0.0, 1.0);
    final fenster = _lerp(BilderbuchMasse.truheGlowMinDeckkraft, 1, fackelAnteil);
    return (offen > 0 ? 0 : 1) * aktuell * fenster;
  }

  /// Lauf-Anteil von Wizzy zwischen 40 % und 90 % des Stationswechsels
  /// (0 → 1; Issue #11 AP2: erst, nachdem der Edelstein die Flamme entzündet
  /// hat); davor und danach steht er.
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

  /// Startpunkt des Edelsteins (Issue #11 AP2) in Entwurfs-Koordinaten: die
  /// Mitte der offenen, gewachsenen Truhe an Platz 0 (255 breit),
  /// [BilderbuchMasse.edelsteinStartUeber] × ihrer Breite höher – über dem
  /// Schatz, aus dem er herausfliegt.
  static Offset edelsteinStart() {
    final truheOffen = truhe(0, 1);
    return Offset(
      truheOffen.mitte.dx,
      truheOffen.mitte.dy -
          BilderbuchMasse.edelsteinStartUeber * truheOffen.breite,
    );
  }

  /// Ort und Breite des Edelsteins auf dem Flug von [start] zur [ziel]Mitte
  /// der neuen Flamme (alles Entwurfs-Koordinaten; der Flug [t] läuft 0 → 1
  /// in [BilderbuchMasse.edelsteinFlugDauer]). Bahn mit
  /// `e = Curves.easeInOut.transform(t)`: `x = lerp(startX, zielX, e) +
  /// sin(e · π) · [BilderbuchMasse.edelsteinBogen]` (Bogen nach rechts),
  /// `y = lerp(startY, zielY, e)`; die Breite geht von
  /// [BilderbuchMasse.edelsteinStart] auf [BilderbuchMasse.edelsteinZiel].
  static ({Offset mitte, double breite}) edelstein(
    Offset start,
    Offset zielMitte,
    double t,
  ) {
    final e = Curves.easeInOut.transform(t.clamp(0.0, 1.0));
    return (
      mitte: Offset(
        _lerp(start.dx, zielMitte.dx, e) +
            math.sin(e * math.pi) * BilderbuchMasse.edelsteinBogen,
        _lerp(start.dy, zielMitte.dy, e),
      ),
      breite: _lerp(
        BilderbuchMasse.edelsteinStart,
        BilderbuchMasse.edelsteinZiel,
        e,
      ),
    );
  }

  /// Skalierung der neu entzündeten Flamme (Issue #11 AP2): einmal kurz
  /// größer, 1 → [BilderbuchMasse.fackelPulsSkala] → 1 über den Puls
  /// [puls] (0 → 1); 1 bei [puls] ≥ 1 (inaktiv).
  static double fackelPuls(double puls) {
    final t = puls.clamp(0.0, 1.0);
    return 1 +
        (BilderbuchMasse.fackelPulsSkala - 1) * math.sin(t * math.pi);
  }

  static double _lerp(double a, double b, double t) => lerpDouble(a, b, t)!;

  static Offset _lerpOffset(Offset a, Offset b, double t) =>
      Offset(lerpDouble(a.dx, b.dx, t)!, lerpDouble(a.dy, b.dy, t)!);
}
