import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../../games/schatzsuche/runde.dart';
import '../../../games/schatzsuche/welt.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/skala.dart';
import 'schatz_keys.dart';
import 'schatz_slots.dart';

/// Die Schatzkarte als Flutter-Widget (Entwurf 05_schatzsuche): die Truhen
/// auf dem Pfad des Hintergrunds `bg_karte` und Wizzy neben der aktuellen
/// Truhe. Die Grafiken sind die fertigen PNGs aus `assets/ui/`; die Zeit
/// (Öffnen, Lauf, Nachrücken, Glühen) kommt aus dem Spiel-Loop der
/// [SchatzWelt] über [SchatzKarteAnsicht].
///
/// Jede Truhe und Wizzy sind eigene `AnimatedBuilder` mit festem Layout:
/// Position, Größe und Deckkraft laufen über `Transform` und `Opacity`, die
/// Bilder bleiben in Anzeigegröße dekodiert – kein Nachlayout und kein
/// Neu-Dekodieren im Frame (Design, Abschnitt 6). Das Widget liest den
/// Sicht-Zustand nur (die Mitte der aktuellen Truhe für das Konfetti rechnet
/// [SchatzKarteAnsicht] selbst aus dem Karten-Maßstab).
///
/// [ursprung] verschiebt die Entwurfs-Koordinaten (800 × 1280) in die Karte:
/// die Karte beginnt unter der Kopfleiste.
class SchatzKarte extends StatelessWidget {
  const SchatzKarte({
    super.key,
    required this.ansicht,
    this.ursprung = Offset.zero,
  });

  final SchatzKarteAnsicht ansicht;

  /// Versatz in Entwurfs-Koordinaten (0, −Höhe der Kopfleiste).
  final Offset ursprung;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final versatz = ursprung * skala;
    final ansicht = this.ansicht;
    return ClipRect(
      child: AnimatedBuilder(
        // Die Welt füllt die Zahl der Truhen erst nach dem Laden (onLoad):
        // Die Karte reagiert darauf, ohne auf einen Neuaufbau des Screens zu
        // warten – sonst fehlten die Truhen bis zur ersten Antwort.
        animation: ansicht,
        builder: (context, _) => Stack(
          children: [
            for (var i = 0; i < ansicht.offen.length; i++)
              _Truhe(
                index: i,
                ansicht: ansicht,
                versatz: versatz,
                kopfUnten: -ursprung.dy,
              ),
            _WizzyAufDerKarte(ansicht: ansicht, versatz: versatz),
          ],
        ),
      ),
    );
  }
}

/// Weichzeichner des Glühens in dp. Die Truhengrafiken sind auf
/// [BilderbuchMasse.truheOffenGross] dekodiert und werden auf die Breite des
/// Platzes skaliert; der Weichzeichner bekommt den Faktor
/// `truheOffenGross / truheOffen` gegengerechnet, damit das Glühen der
/// aktuellen Truhe auf dem Bildschirm unverändert bleibt (vorher war 200
/// die Dekodierbreite).
double _gluehenSigma(double skala) =>
    BilderbuchMasse.truheGlowSigma *
    skala *
    BilderbuchMasse.truheOffenGross /
    BilderbuchMasse.truheOffen;

/// Rand um die Truhe für das Glühen (Weichzeichner schlägt nach außen aus).
double _gluehenRand(double sigma) => 3 * sigma;

/// Eine Truhe an der relativen Position `index − Station`, in Größe und
/// Deckkraft ihres Platzes ([SchatzSlots.truhe]). Ein einziger
/// `AnimatedBuilder` füllt pro Frame Glühen, Wackeln, Aufklappen und Platz.
///
/// Öffnen (Issue #11 AP1): Bis [BilderbuchMasse.truheWackelnBis] wackelt nur
/// die geschlossene Truhe (`truhe.png`, zwei Schwingungen um die Mitte);
/// danach stapelt sie statt der geschlossenen Grafik vier Ebenen von hinten
/// nach vorne – Lichtstrahlen, aufklappender Deckel (`easeOutBack`, Drehpunkt
/// die Scharnierlinie), von unten kommender Schatz, Kiste vorne – und wächst
/// an Platz 0 nach oben, bis [BilderbuchMasse.truheOffenGross]. Die offene
/// Truhe bleibt offen und voll, wenn die Karte weiterrückt. Das Glühen gibt
/// es nur bei geschlossener Truhe.
///
/// [kopfUnten]: Unterkante der Kopfleiste in Entwurfs-Koordinaten des Screens
/// (aus [SchatzKarte.ursprung]) – die offene Truhe am oberen Platz rückt auf
/// kleinen Bildschirmen so weit nach unten, dass ihr Deckel frei bleibt
/// (`SchatzSlots.platz`).
class _Truhe extends StatelessWidget {
  const _Truhe({
    required this.index,
    required this.ansicht,
    required this.versatz,
    required this.kopfUnten,
  });

  final int index;
  final SchatzKarteAnsicht ansicht;
  final Offset versatz;
  final double kopfUnten;

  /// Relative Position: 0 = aktuelle Truhe, −1 = vorherige (offen), +1 = nächste.
  double get _r => index - ansicht.station + (1 - ansicht.anschluss);

  double get _offen =>
      index >= 0 && index < ansicht.offen.length ? ansicht.offen[index] : 0;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    // Dekodiermaß aller Truhengrafiken: die größte Breite, die eine Truhe
    // annimmt (direkt nach dem Öffnen); alles Kleinere ist Skalierung.
    final maxBreite = BilderbuchMasse.truheOffenGross * skala;
    final maxHoehe = maxBreite * SchatzSlots.truheVerhaeltnis;
    final sigma = _gluehenSigma(skala);
    final rand = _gluehenRand(sigma);
    // Lage der Ebenen (Deckel, Schatz, Kiste) gegenüber der linken oberen
    // Ecke von `truhe.png` – im Stapel mit Glühen-Rand.
    final ebeneBreite = maxBreite * SchatzSlots.truheEbeneBreite;
    final ebeneHoehe = maxBreite * SchatzSlots.truheEbeneHoehe;
    final ebeneLinks = rand + maxBreite * SchatzSlots.truheEbeneLinks;
    final ebeneOben = rand + maxBreite * SchatzSlots.truheEbeneOben;
    final strahlen = maxBreite * BilderbuchMasse.truheStrahlenFaktor;
    return AnimatedBuilder(
      animation: ansicht,
      builder: (context, _) {
        final r = _r;
        final offen = _offen;
        final gluehen = SchatzSlots.gluehen(r, offen, ansicht.fackelAnteil);
        final platz = SchatzSlots.truhe(r, offen, kopfUnten: kopfUnten);
        final breite = platz.breite * skala;
        final mitte = platz.mitte * skala + versatz;
        final q = SchatzSlots.oeffnenQ(offen);
        return Positioned(
          left: 0,
          top: 0,
          child: Transform.translate(
            offset: mitte -
                Offset((maxBreite + 2 * rand) / 2, (maxHoehe + 2 * rand) / 2),
            child: Transform.scale(
              scale: breite / maxBreite,
              child: Opacity(
                opacity: platz.deckkraft,
                child: SizedBox(
                  width: maxBreite + 2 * rand,
                  height: maxHoehe + 2 * rand,
                  child: Stack(
                    alignment: Alignment.center,
                    // Deckel (Nachfedern) und Strahlen ragen über die Truhe hinaus.
                    clipBehavior: Clip.none,
                    children: [
                      // Glühen: warme Silhouette der Truhe, weichgezeichnet. Der
                      // Rand sitzt innen im Filter, damit der Weichzeichner über
                      // die Truhe hinaus sichtbar bleibt. Auf dem Sand der Karte
                      // ist es so leise wie im Entwurf (Farbe ≈ Sand).
                      Opacity(
                        key: SchatzKeys.truheGluehen(index),
                        opacity: gluehen,
                        child: RepaintBoundary(
                          child: ImageFiltered(
                            imageFilter: ImageFilter.blur(
                              sigmaX: sigma,
                              sigmaY: sigma,
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(rand),
                              child: ColorFiltered(
                                colorFilter: const ColorFilter.mode(
                                  BilderbuchFarben.truheGlow,
                                  BlendMode.srcIn,
                                ),
                                child: BilderbuchBild(
                                  BilderbuchAssets.truhe,
                                  breite: maxBreite,
                                  hoehe: maxHoehe,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (offen < BilderbuchMasse.truheWackelnBis)
                        // Wackeln: nur die geschlossene Truhe, zwei Schwingungen
                        // um ihre Mitte, am Ende gerade stehend.
                        Transform.rotate(
                          key: SchatzKeys.truheGeschlossen(index),
                          angle: math.sin(offen / BilderbuchMasse.truheWackelnBis * 4 * math.pi) *
                              BilderbuchMasse.truheWackelnGrad *
                              math.pi /
                              180,
                          child: BilderbuchBild(
                            BilderbuchAssets.truhe,
                            breite: maxBreite,
                            hoehe: maxHoehe,
                          ),
                        )
                      else
                        ...[
                          // 1. Lichtstrahlen hinter der Truhe: Mitte auf der
                          // Truhe, 1,7 × Truhenbreite, Deckkraft mit dem Aufklappen.
                          Positioned(
                            left: rand + (maxBreite - strahlen) / 2,
                            top: rand + (maxHoehe - strahlen) / 2,
                            width: strahlen,
                            height: strahlen,
                            child: Opacity(
                              key: SchatzKeys.truheStrahlen(index),
                              opacity: BilderbuchMasse.truheStrahlenDeckkraft * q,
                              child: BilderbuchBild(
                                BilderbuchAssets.truheStrahlen,
                                breite: strahlen,
                                hoehe: strahlen,
                              ),
                            ),
                          ),
                          // 2. Deckel: klappt um die Scharnierlinie nach oben auf
                          // und federt nach (easeOutBack).
                          Positioned(
                            left: ebeneLinks,
                            top: ebeneOben,
                            width: ebeneBreite,
                            height: ebeneHoehe,
                            child: Transform.scale(
                              key: SchatzKeys.truheDeckel(index),
                              scaleY: math.max(
                                BilderbuchMasse.truheDeckelMinScale,
                                Curves.easeOutBack.transform(q),
                              ),
                              alignment: SchatzSlots.truheDeckelDrehpunkt,
                              child: BilderbuchBild(
                                BilderbuchAssets.truheDeckelOffen,
                                breite: ebeneBreite,
                                hoehe: ebeneHoehe,
                              ),
                            ),
                          ),
                          // 3. Schatz: blendet ein und kommt aus der Kiste von
                          // unten hoch.
                          Positioned(
                            left: ebeneLinks,
                            top: ebeneOben,
                            width: ebeneBreite,
                            height: ebeneHoehe,
                            child: Transform.translate(
                              key: SchatzKeys.truheSchatz(index),
                              offset: Offset(
                                0,
                                BilderbuchMasse.truheSchatzVersatz *
                                    maxBreite *
                                    (1 - Curves.easeOut.transform(q)),
                              ),
                              child: Opacity(
                                opacity: math.min(1, q * 2),
                                child: BilderbuchBild(
                                  BilderbuchAssets.truheSchatz,
                                  breite: ebeneBreite,
                                  hoehe: ebeneHoehe,
                                ),
                              ),
                            ),
                          ),
                          // 4. Kiste vorne (deckt den unteren Teil des Schatzes).
                          Positioned(
                            left: ebeneLinks,
                            top: ebeneOben,
                            width: ebeneBreite,
                            height: ebeneHoehe,
                            child: BilderbuchBild(
                              BilderbuchAssets.truheKoerper,
                              key: SchatzKeys.truheKoerper(index),
                              breite: ebeneBreite,
                              hoehe: ebeneHoehe,
                            ),
                          ),
                        ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Wizzy neben der aktuellen Truhe; während des Stationswechsels läuft er
/// zur nächsten (mit drei Hüpfern), beim Nachrücken der Karte gleitet er an
/// seinen Platz zurück.
class _WizzyAufDerKarte extends StatelessWidget {
  const _WizzyAufDerKarte({required this.ansicht, required this.versatz});

  final SchatzKarteAnsicht ansicht;
  final Offset versatz;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final breite = BilderbuchMasse.wizzyKarte * skala;
    final hoehe = breite * SchatzSlots.wizzyVerhaeltnis;
    return AnimatedBuilder(
      animation: ansicht,
      builder: (context, _) {
        final laufend = ansicht.phase == SchatzRundenPhase.wechsel;
        final lauf = SchatzSlots.lauf(ansicht.laufFortschritt);
        final rw = laufend ? lauf : 1 - ansicht.anschluss;
        final station = ansicht.station;
        // Wizzy steht am Rand der aktuellen Truhe (offen: an ihrer
        // Bildfläche) und läuft von dort zum Rand der nächsten. Beim
        // Nachrücken der Karte gleitet der Überhang der soeben geöffneten
        // Truhe (jetzt eine Station zurück) mit ihm zurück.
        final offen = _offen(station);
        final ueberhang =
            SchatzSlots.truheBildUeberhang(offen) +
            (laufend
                ? 0
                : rw * SchatzSlots.truheBildUeberhang(_offen(station - 1)));
        final ort = SchatzSlots.wizzy(rw, offen, ueberhang: ueberhang);
        final obenLinks =
            ort.obenLinks * skala + versatz + Offset(0, SchatzSlots.huepf(lauf) * skala);
        return Positioned(
          left: 0,
          top: 0,
          child: Transform.translate(
            offset: obenLinks,
            child: RepaintBoundary(
              child: BilderbuchBild(
                BilderbuchAssets.wizzy,
                breite: breite,
                hoehe: hoehe,
              ),
            ),
          ),
        );
      },
    );
  }

  double _offen(int index) =>
      index >= 0 && index < ansicht.offen.length ? ansicht.offen[index] : 0;
}
