import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../../games/markt/kasse.dart';
import '../../../vorlesen/vorlese_meldung.dart';
import '../../widgets/skala.dart';
import 'geld_stueck.dart';
import 'markt_keys.dart';

/// Breite des achsenparallelen Kastens eines um [grad] Grad gedrehten Bildes
/// der Breite [breite] (Scheine auf dem Tisch: −4°) – das gedrehte Bild ragt
/// seitlich über seinen Platz hinaus, der Kasten hält dafür den Platz frei.
double drehKasten(double breite, double grad) {
  final theta = grad * math.pi / 180;
  final hoehe = breite / EuroGeld.scheinVerhaeltnis;
  return breite * math.cos(theta) + hoehe * math.sin(theta);
}

/// Tisch-Rechnung (rein): Wie das Geld der Kasse in der Geld-Fläche der
/// Tisch-Karte liegt – Breite [flaecheBreite], Höhe [flaecheHoehe], Münzen
/// in [muenzBasis] (Größe der größten Münze, 2 €; 1 € und die übrigen nach
/// der zentralen Münz-Größenregel), Scheine in [scheinBreite] (gedreht, ihr
/// Kasten ist etwas breiter als das Bild), Abstand [gap] zwischen den Stücken
/// und [zeilenGap] zwischen den Reihen. Alles liegt in höchstens zwei Reihen;
/// passt es nicht, schrumpfen alle Stücke mit demselben Faktor (nie unter
/// 24 dp), bis es passt.
class TischGeldLayout {
  TischGeldLayout({
    required List<GeldStueck> stuecke,
    required this.flaecheBreite,
    required this.flaecheHoehe,
    required this.muenzBasis,
    required this.scheinBreite,
    required this.gap,
    required this.zeilenGap,
  }) {
    var f = 1.0;
    var legung = _lege(stuecke, f);
    while (!_passt(legung, f) && muenzBasis * f > 24) {
      f *= 0.92;
      legung = _lege(stuecke, f);
    }
    faktor = f;
    reihen = legung;
  }

  final double flaecheBreite;
  final double flaecheHoehe;

  /// Größe der größten Münze (2 €) in dp bei Faktor 1.
  final double muenzBasis;
  final double scheinBreite;
  final double gap;
  final double zeilenGap;

  /// Schrumpffaktor der Stücke (1 = Entwurfsgröße).
  late final double faktor;

  /// Die Stücke je Reihe (in Legereihenfolge).
  late final List<List<GeldStueck>> reihen;

  /// Breite des Bildes eines Stücks beim Faktor [f].
  double bildBreite(GeldStueck stueck, [double? f]) =>
      EuroGeld.istMuenze(stueck.wert)
      ? EuroGeld.muenzGroesseFuer(stueck.wert, muenzBasis * (f ?? faktor))
      : scheinBreite * (f ?? faktor);

  /// Breite des Layout-Platzes eines Stücks: beim gedrehten Schein der
  /// Kasten des gedrehten Bildes, sonst das Bild.
  double breite(GeldStueck stueck, [double? f]) =>
      EuroGeld.istMuenze(stueck.wert)
      ? bildBreite(stueck, f)
      : drehKasten(bildBreite(stueck, f), BilderbuchMasse.tischScheinDrehung);

  /// Höhe eines Stücks beim Faktor [f].
  double hoeheVon(GeldStueck stueck, [double? f]) =>
      EuroGeld.istMuenze(stueck.wert)
      ? bildBreite(stueck, f)
      : bildBreite(stueck, f) / EuroGeld.scheinVerhaeltnis;

  bool _passt(List<List<GeldStueck>> legung, double f) {
    if (legung.length > 2) return false;
    var reihenHoehe = 0.0;
    for (final reihe in legung) {
      var h = 0.0;
      for (final stueck in reihe) {
        h = math.max(h, hoeheVon(stueck, f));
      }
      reihenHoehe += h;
    }
    reihenHoehe += zeilenGap * (legung.length - 1);
    return reihenHoehe <= flaecheHoehe + 0.01;
  }

  /// Legt die Stücke gierig in Reihen, die je [flaecheBreite] nicht
  /// überschreiten.
  List<List<GeldStueck>> _lege(List<GeldStueck> stuecke, double f) {
    final legung = <List<GeldStueck>>[[]];
    var rest = flaecheBreite;
    for (final stueck in stuecke) {
      final b = breite(stueck, f);
      final luecke = legung.last.isEmpty ? 0.0 : gap;
      if (legung.last.isNotEmpty && luecke + b > rest) {
        legung.add([]);
        rest = flaecheBreite;
      } else if (legung.last.isNotEmpty) {
        rest -= gap;
      }
      rest -= b;
      legung.last.add(stueck);
    }
    return legung;
  }
}

/// Tisch-Karte (Entwurf 06_mathe_markt): „Auf dem Tisch“ – links das
/// gelegte Spielgeld (Münzen und Scheine, Scheine leicht gedreht),
/// rechts die Zeile („Auf dem Tisch“, im Verkäufer-Szenario „Wechselgeld“,
/// nach einem falschen Betrag der Hinweis in Orange) und darunter die Summe
/// in Fredoka 700/76 Mint-Dunkel. Nach einem falschen Betrag wackelt die
/// Karte freundlich und die Summe erscheint in Orange – kein Rot, kein X,
/// kein Abzug. Solange die Kasse klingelt, glüht die Karte mint.
///
/// AP2 „Vorlesen“: Der Hinweis nach einem falschen Betrag wird beim Erscheinen
/// vorgelesen – und erneut, wenn er nach dem nächsten falschen Betrag
/// wiederkommt. Die Zeile „Auf dem Tisch“/„Wechselgeld“ ist nur eine
/// Beschriftung und wird nie vorgelesen: Sie kehrt zurück, sobald das Kind
/// nach dem Hinweis ein Stück hinlegt, und dürfte den Hinweis dann weder
/// abschneiden noch nach sich ziehen. Ohne VorleseScope (isolierte Tests)
/// passiert nichts.
class TischKarte extends StatelessWidget {
  const TischKarte({
    super.key,
    required this.gelegt,
    required this.summe,
    required this.zeile,
    required this.falsch,
    required this.lob,
    this.wobble,
  });

  /// Gelegte Stücke (in Legereihenfolge).
  final List<GeldStueck> gelegt;

  /// Sichtbare Summe in €.
  final int summe;

  /// Zeile über der Summe („Auf dem Tisch“ oder „Wechselgeld“).
  final String zeile;

  /// Letzter Betrag war falsch: Hinweis statt Zeile, Summe in Orange.
  final bool falsch;

  /// Die Kasse klingelt (Lob): mintfarbener Schein.
  final bool lob;

  /// Wackeln nach einem falschen Betrag (0…1, 0 = Ruhe).
  final Animation<double>? wobble;

  /// Höhe der Tisch-Karte (Innenabstand, Inhalt mindestens 150, 6 für den
  /// Unterrand der Karte) im Maßstab [skala].
  static double hoehe(double skala) =>
      BilderbuchMasse.tischPaddingVertikal * 2 * skala +
      BilderbuchMasse.tischInhaltMin * skala +
      BilderbuchMasse.kartenRand * skala;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final gap = BilderbuchMasse.tischGap * skala;
    final schatten = <BoxShadow>[...BilderbuchSchatten.karte];
    if (lob) {
      schatten.add(
        BoxShadow(
          color: BilderbuchFarben.marktLobSchein,
          spreadRadius: 10 * skala,
          blurRadius: 24 * skala,
        ),
      );
    }
    final t = wobble?.value ?? 0;
    final aktiv = t > 0 && t < 1;
    final versatz = aktiv
        ? math.sin(
                t * BilderbuchMasse.antwortWobbleSchwingungen * 2 * math.pi,
              ) *
              BilderbuchMasse.antwortWobbleAmplitude *
              2 *
              (1 - t) *
              skala
        : 0.0;
    final summenStil = skaliertext(
      context,
      falsch
          ? BilderbuchSchrift.tischSumme.copyWith(
              color: BilderbuchFarben.orange,
            )
          : BilderbuchSchrift.tischSumme,
    );
    // AP2: Nur der Hinweis nach einem falschen Betrag wird vorgelesen. Die
    // Zeile „Auf dem Tisch“/„Wechselgeld“ ist eine stille Beschriftung –
    // sie weicht dem Hinweis und kehrt zurück, ohne dass etwas gelesen wird.
    final Widget zeile = falsch
        ? VorleseMeldung(
            text: MarktTexte.hinweis,
            child: Text(
              MarktTexte.hinweis,
              key: MarktKeys.hinweis,
              maxLines: 2,
              textAlign: TextAlign.end,
              style: skaliertext(context, BilderbuchSchrift.tischHinweis),
            ),
          )
        : Text(
            this.zeile,
            key: const ValueKey<String>('markt-tisch-zeile'),
            maxLines: 1,
            style: skaliertext(context, BilderbuchSchrift.tischZeile),
          );
    return Transform.translate(
      offset: Offset(versatz, 0),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          BilderbuchMasse.tischAussen * skala,
          BilderbuchMasse.tischOben * skala,
          BilderbuchMasse.tischAussen * skala,
          BilderbuchMasse.kartenRand * skala,
        ),
        child: Container(
          key: MarktKeys.tisch,
          padding: EdgeInsets.symmetric(
            vertical: BilderbuchMasse.tischPaddingVertikal * skala,
            horizontal: BilderbuchMasse.tischPaddingHorizontal * skala,
          ),
          decoration: BoxDecoration(
            color: BilderbuchFarben.marktTisch,
            borderRadius: BorderRadius.circular(BilderbuchRadien.karte * skala),
            boxShadow: schatten,
          ),
          // Inhalt mindestens 150 hoch (Entwurf `min-height: 150px`): das
          // Geld schrumpft bei vielen Stücken in diese Höhe, die Karte wächst
          // nicht – der Geld-Schlitten darunter behält seinen Platz.
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: BilderbuchMasse.tischInhaltMin * skala,
            ),
            child: Row(
              children: [
                Expanded(child: LayoutBuilder(builder: _geld)),
                SizedBox(width: gap),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    zeile,
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$summe €',
                        key: MarktKeys.summe,
                        maxLines: 1,
                        style: summenStil,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _geld(BuildContext context, BoxConstraints constraints) {
    final skala = BilderbuchSkala.of(context);
    if (gelegt.isEmpty) return const SizedBox.shrink();
    final layout = TischGeldLayout(
      stuecke: gelegt,
      flaecheBreite: constraints.maxWidth,
      flaecheHoehe: BilderbuchMasse.tischInhaltMin * skala,
      muenzBasis: BilderbuchMasse.tischMuenze * skala,
      scheinBreite: BilderbuchMasse.tischSchein * skala,
      gap: BilderbuchMasse.tischGeldGap * skala,
      zeilenGap: BilderbuchMasse.tischGeldZeilenGap * skala,
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var r = 0; r < layout.reihen.length; r++) ...[
            if (r > 0) SizedBox(height: layout.zeilenGap),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < layout.reihen[r].length; i++) ...[
                  if (i > 0) SizedBox(width: layout.gap),
                  _stueck(
                    layout.reihen[r][i],
                    layout.bildBreite(layout.reihen[r][i]),
                    layout.breite(layout.reihen[r][i]),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Ein Stück: das Bild in [bildBreite] mittig auf seinem Layout-Platz
  /// [platzBreite] (beim gedrehten Schein der Kasten des gedrehten Bildes,
  /// damit es weder in den Kartenrand noch zum Nachbarn ragt).
  Widget _stueck(GeldStueck stueck, double bildBreite, double platzBreite) {
    final muenze = EuroGeld.istMuenze(stueck.wert);
    return SizedBox(
      width: platzBreite,
      height: muenze ? bildBreite : bildBreite / EuroGeld.scheinVerhaeltnis,
      child: Center(
        child: GeldStueckBild(
          wert: stueck.wert,
          breite: bildBreite,
          drehung: muenze ? 0 : BilderbuchMasse.tischScheinDrehung,
        ),
      ),
    );
  }
}
