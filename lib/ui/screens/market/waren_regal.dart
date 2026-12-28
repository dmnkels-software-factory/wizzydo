import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../../games/markt/szenarien.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/karte.dart';
import '../../widgets/skala.dart';
import 'markt_keys.dart';

/// Grafik einer Ware in `assets/ui/` (Konvention „Grafiken“): der Katalog
/// der Runde nennt die Ware beim Namen der Grafik – Apfel, Ball, Buch.
String wareAsset(String motiv) => switch (motiv) {
  'apfel' => BilderbuchAssets.apfel,
  'ball' => BilderbuchAssets.ball,
  _ => BilderbuchAssets.buch,
};

/// Bildverhältnis (Breite / Höhe) der schmalsten Ware (Buch 320 × 420) –
/// für die Breitenrechnung der Waren-Reihe.
const double wareVerhaeltnisMin = 320 / 420;

/// Anteil des Ball-Bilds an der Höhe seines 150-hohen Platzes: Apfel und
/// Buch füllen den Platz ganz, das Bild des Balls (360 × 420 mit Schatten
/// unter dem Ball) zeigt sein blaues Band erst unterhalb der Bildmitte –
/// es bleibt etwas kleiner und oben bündig, damit die Platzmitte auf dem
/// Band liegt und die Ware dort farbig ist (Sichtbarkeits-Prüfung der
/// Abnahme: Farbe in der Mitte des Bildes).
const double ballBildAnteil = 0.86;

/// Preisschild unter einer Ware (Entwurf 06_mathe_markt): weiße Pille,
/// Radius 16, Innenabstand 4/16, Fredoka 700/30 Tinte, Unterrand 4 in Sand.
class PreisSchild extends StatelessWidget {
  const PreisSchild({super.key, required this.text});

  /// Text des Schilds („2 €“ oder eine Anzahl „9“).
  final String text;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    return Semantics(
      label: text,
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: BilderbuchMasse.preisSchildPaddingVertikal * skala,
          horizontal: BilderbuchMasse.preisSchildPaddingHorizontal * skala,
        ),
        decoration: BoxDecoration(
          color: BilderbuchFarben.karte,
          borderRadius: BorderRadius.circular(
            BilderbuchMasse.preisSchildRadius * skala,
          ),
          boxShadow: [
            BoxShadow(
              color: BilderbuchFarben.buchSeiteRand,
              offset: Offset(0, BilderbuchMasse.preisSchildRand * skala),
            ),
          ],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            maxLines: 1,
            style: skaliertext(context, BilderbuchSchrift.preisSchild),
          ),
        ),
      ),
    );
  }
}

/// Eine Ware der Waren-Reihe: Grafik ([bildHoehe] hoch, [breite] breit,
/// `contain`) und 10 darunter das Preisschild („5 €“).
class Ware extends StatelessWidget {
  const Ware({
    super.key,
    required this.asset,
    required this.schild,
    required this.breite,
    required this.bildHoehe,
  });

  final String asset;

  /// Text des Preisschilds.
  final String schild;

  final double breite;
  final double bildHoehe;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: breite,
          height: bildHoehe,
          // Bilder, die den Platz nicht ganz füllen (Ball), stehen oben
          // bündig; volle Bilder füllen den Platz ohnehin.
          child: BilderbuchBild(
            asset,
            breite: breite,
            hoehe: bildHoehe,
            alignment: Alignment.topCenter,
          ),
        ),
        SizedBox(height: BilderbuchMasse.wareGap * skala),
        PreisSchild(text: schild),
      ],
    );
  }
}

/// Raster der Äpfel einer Stapel-Karte: [zeilen] Reihen zu [spalten] Plätzen
/// mit der Kante [kante] je Apfel; [planen] legt es so, dass alle Äpfel mit
/// Zwischenraum in die Bildfläche der Karte passen.
class StapelRaster {
  const StapelRaster({
    required this.spalten,
    required this.zeilen,
    required this.kante,
  }) : assert(spalten > 0 && zeilen > 0 && kante >= 0);

  /// Äpfel je Reihe.
  final int spalten;

  /// Reihen.
  final int zeilen;

  /// Kante eines Apfels in dp.
  final double kante;

  /// Plant das Raster für [anzahl] Äpfel in einer Bildfläche von
  /// [breite] × [hoehe] (Innenraum ohne Rand) mit [abstand] zwischen den
  /// Äpfeln: Von allen Rastern (1 … [anzahl] Spalten, so viele Reihen wie nötig)
  /// das mit der größten Kante, höchstens [kanteMax]; bei gleicher Kante das
  /// mit den wenigsten Reihen, dann das mit den wenigsten Spalten. Jedes
  /// geplante Raster passt in beide Maße – die Äpfel bleiben in der Karte
  /// (Konvention „Nichts darf überlaufen“), statt hinter dem Preisschild zu
  /// verschwinden: Zwölf Äpfel in 172 × 142 (800-Rahmen) brauchen mit 44
  /// vier Reihen, das Raster legt sie als 4 × 3 mit Kante 40.
  static StapelRaster planen({
    required int anzahl,
    required double breite,
    required double hoehe,
    required double abstand,
    required double kanteMax,
  }) {
    assert(anzahl > 0, 'mindestens ein Apfel.');
    assert(breite >= 0 && hoehe >= 0 && abstand >= 0 && kanteMax >= 0);
    var besten = StapelRaster(
      spalten: anzahl,
      zeilen: 1,
      kante: _kanteFuer(anzahl, 1, breite, hoehe, abstand, kanteMax),
    );
    for (var spalten = 1; spalten < anzahl; spalten++) {
      final zeilen = (anzahl / spalten).ceil();
      final kante = _kanteFuer(spalten, zeilen, breite, hoehe, abstand, kanteMax);
      // Gleiche Kante (Fließkomma-Toleranz): weniger Reihen ist besser.
      final besser =
          kante > besten.kante + _eps ||
          ((kante - besten.kante).abs() <= _eps && zeilen < besten.zeilen);
      if (besser) {
        besten = StapelRaster(spalten: spalten, zeilen: zeilen, kante: kante);
      }
    }
    return besten;
  }

  /// Größte Kante, mit die [spalten] × [zeilen] Äpfel in die Fläche passen.
  static double _kanteFuer(
    int spalten,
    int zeilen,
    double breite,
    double hoehe,
    double abstand,
    double kanteMax,
  ) {
    final inDerBreite = (breite - (spalten - 1) * abstand) / spalten;
    final inDerHoehe = (hoehe - (zeilen - 1) * abstand) / zeilen;
    return math.min(inDerBreite, inDerHoehe).clamp(0.0, kanteMax);
  }

  /// Toleranz beim Vergleich zweier Kanten (Fließkomma).
  static const double _eps = 1e-6;
}

/// Stapel-Karte des Stapel-Vergleichs und des Teilen-Szenarios anstelle einer
/// Ware: in der Bildfläche liegen bis zu zwölf kleine Äpfel (`apfel.png`,
/// höchstens 44 breit, das Raster [StapelRaster.planen] passt sie in die
/// Fläche) – steht [wort] statt [aepfel], zeigt die Fläche das Wort auf
/// einer weißen Karte („Tüten“, es gibt keine Tüten-Grafik und nichts wird
/// gemalt); darunter das Preisschild mit der Anzahl.
class StapelKarte extends StatelessWidget {
  const StapelKarte({
    super.key,
    required this.zahl,
    required this.breite,
    required this.bildHoehe,
    this.aepfel = 0,
    this.wort,
    this.zahlZeigen = true,
  }) : assert(aepfel > 0 || wort != null, 'Äpfel oder Wort angeben.');

  /// Anzahl auf dem Preisschild.
  final int zahl;

  /// Zahl der (höchstens [BilderbuchMasse.stapelAepfelMax]) gezeigten Äpfel.
  final int aepfel;

  final String? wort;

  /// Ob das Preisschild die [zahl] zeigt. Beim Zählen (Einstiegsstufe, AP5)
  /// steht stattdessen „?“ – das Kind soll die Äpfel ja zählen.
  final bool zahlZeigen;

  final double breite;
  final double bildHoehe;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final abstand = BilderbuchMasse.stapelApfelGap * skala;
    final gezeigt = aepfel.clamp(0, BilderbuchMasse.stapelAepfelMax);
    final Widget flaeche;
    if (wort != null) {
      flaeche = BilderbuchKarte(
        child: SizedBox(
          width: breite,
          height: bildHoehe,
          child: Center(
            child: Text(
              wort!,
              maxLines: 1,
              style: skaliertext(context, BilderbuchSchrift.stapelWort),
            ),
          ),
        ),
      );
    } else {
      // Raster in den Innenraum der Bildfläche (ohne den Rand): passt
      // immer, die Kante schrumpft nur, wenn die gewünschte 44 nicht
      // hineinpasst.
      final raster = StapelRaster.planen(
        anzahl: gezeigt,
        breite: breite - 2 * abstand,
        hoehe: bildHoehe - 2 * abstand,
        abstand: abstand,
        kanteMax: BilderbuchMasse.stapelApfel * skala,
      );
      flaeche = SizedBox(
        width: breite,
        height: bildHoehe,
        child: Padding(
          padding: EdgeInsets.all(abstand),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var zeile = 0; zeile < raster.zeilen; zeile++) ...[
                  if (zeile > 0) SizedBox(height: abstand),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (
                        var i = zeile * raster.spalten;
                        i < math.min((zeile + 1) * raster.spalten, gezeigt);
                        i++
                      ) ...[
                        if (i % raster.spalten > 0) SizedBox(width: abstand),
                        BilderbuchBild(
                          BilderbuchAssets.apfel,
                          breite: raster.kante,
                          hoehe: raster.kante,
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }
    return Semantics(
      label: !zahlZeigen
          ? 'Stapel mit Äpfeln'
          : (wort != null ? '$zahl $wort' : 'Stapel mit $zahl Äpfeln'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          flaeche,
          SizedBox(height: BilderbuchMasse.wareGap * skala),
          PreisSchild(text: zahlZeigen ? '$zahl' : MarktTexte.frage),
        ],
      ),
    );
  }
}

/// Waren-Reihe über dem Holzbalken (Entwurf: 40 oben, 60 außen, gleichmäßig
/// verteilt): das Regal des Auftrags mit Preisschildern – Kunde: die beiden
/// gekauften Waren und eine dritte zur Auswahl (Entwurf 06: Apfel, Ball und
/// Buch, der Satz nennt zwei davon), Verkäufer: die eine verkaufte Ware,
/// Vielfach-Kauf: die n gleichen Waren à p €; beim Stapel-Vergleich die
/// beiden Apfel-Stapel, beim Teilen der Äpfel-Haufen und die Tüten. Die
/// Grafiken sind [bildHoehe] hoch und höchstens so breit, dass alle
/// nebeneinander passen.
class WarenRegal extends StatelessWidget {
  const WarenRegal({super.key, required this.auftrag, required this.bildHoehe});

  final MarktAuftrag auftrag;
  final double bildHoehe;

  /// Was im Regal steht – [MarktAuftrag.regal] bei Waren, zwei Stellen bei
  /// Stapel-Karten.
  List<MarktWare> get _regal => switch (auftrag.art) {
    MarktAuftragArt.vergleich ||
    MarktAuftragArt.teilen ||
    MarktAuftragArt.zaehlen => const [],
    _ => auftrag.regal,
  };

  /// Anzahl der Stellen der Reihe (beim Zählen der eine zu zählende Stapel).
  int get _stellen => switch (auftrag.art) {
    MarktAuftragArt.vergleich || MarktAuftragArt.teilen => 2,
    MarktAuftragArt.zaehlen => 1,
    _ => _regal.length,
  };

  /// Bildverhältnis (Breite / Höhe) der Stelle [i] – der Ball mit seinem
  /// kleineren Bild ([ballBildAnteil]).
  double _verhaeltnis(int i) => switch (auftrag.art) {
    MarktAuftragArt.vergleich ||
    MarktAuftragArt.teilen ||
    MarktAuftragArt.zaehlen => 1.2,
    _ => switch (_regal[i].motiv) {
      'apfel' => 400 / 420,
      'ball' => 360 / 420 * ballBildAnteil,
      _ => 320 / 420,
    },
  };

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final stellen = _stellen;
    if (stellen == 0) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(
        top: BilderbuchMasse.warenOben * skala,
        left: BilderbuchMasse.warenAussen * skala,
        right: BilderbuchMasse.warenAussen * skala,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Jede Stelle gleich breit (Platz der Reihe geteilt durch die
          // Stellen), höchstens so breit wie das Bild bei voller Höhe.
          final platz = constraints.maxWidth / stellen;
          final breiten = List<double>.generate(stellen, (i) {
            final voll = bildHoehe * _verhaeltnis(i);
            return voll < platz ? voll : platz;
          });
          final Widget Function(int) stelle;
          switch (auftrag.art) {
            case MarktAuftragArt.vergleich:
              stelle = (i) => StapelKarte(
                key: i == 0 ? MarktKeys.stapelA : MarktKeys.stapelB,
                zahl: i == 0 ? auftrag.stapelA : auftrag.stapelB,
                aepfel: i == 0 ? auftrag.stapelA : auftrag.stapelB,
                breite: breiten[i],
                bildHoehe: bildHoehe,
              );
            case MarktAuftragArt.teilen:
              stelle = (i) => StapelKarte(
                key: i == 0 ? MarktKeys.teilenAepfel : MarktKeys.teilenTueten,
                zahl: i == 0 ? auftrag.teilenAepfel : auftrag.teilenTueten,
                aepfel: i == 0 ? auftrag.teilenAepfel : 0,
                wort: i == 0 ? null : 'Tüten',
                breite: breiten[i],
                bildHoehe: bildHoehe,
              );
            case MarktAuftragArt.zaehlen:
              // Einstiegsstufe (AP5): ein Stapel Äpfel, keine Zahl auf dem
              // Schild – das Kind zählt und tippt die Antwort-Blase an.
              stelle = (i) => StapelKarte(
                key: MarktKeys.stapelA,
                zahl: auftrag.stapelA,
                aepfel: auftrag.stapelA,
                zahlZeigen: false,
                breite: breiten[i],
                bildHoehe: bildHoehe,
              );
            case MarktAuftragArt.kunde ||
                MarktAuftragArt.verkaeufer ||
                MarktAuftragArt.vielfach:
              stelle = (i) {
                final ware = _regal[i];
                return Ware(
                  key: MarktKeys.ware(i, ware.motiv),
                  asset: wareAsset(ware.motiv),
                  schild: '${ware.preis} €',
                  breite: breiten[i],
                  bildHoehe: bildHoehe,
                );
              };
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < stellen; i++)
                Expanded(
                  child: Center(
                    child: stelle(i),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
