import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../../games/schatzsuche/runde.dart';
import '../../../games/schatzsuche/welt.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/skala.dart';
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
              _Truhe(index: i, ansicht: ansicht, versatz: versatz),
            _WizzyAufDerKarte(ansicht: ansicht, versatz: versatz),
          ],
        ),
      ),
    );
  }
}

/// Rand um die Truhe für das Glühen (Weichzeichner schlägt nach außen aus).
double _gluehenRand(double skala) => 3 * BilderbuchMasse.truheGlowSigma * skala;

/// Eine Truhe an der relativen Position `index − Station`: zu (mit Glühen
/// als aktuelle) oder offen (Überblendung), in Größe und Deckkraft ihres
/// Platzes. Ein einziger `AnimatedBuilder` füllt pro Frame Glühen, Blende
/// und Platz.
class _Truhe extends StatelessWidget {
  const _Truhe({
    required this.index,
    required this.ansicht,
    required this.versatz,
  });

  final int index;
  final SchatzKarteAnsicht ansicht;
  final Offset versatz;

  /// Relative Position: 0 = aktuelle Truhe, −1 = vorherige (offen), +1 = nächste.
  double get _r => index - ansicht.station + (1 - ansicht.anschluss);

  double get _offen => index < ansicht.offen.length ? ansicht.offen[index] : 0;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final maxBreite = BilderbuchMasse.truheOffen * skala;
    final maxHoehe = maxBreite * SchatzSlots.truheVerhaeltnis;
    final rand = _gluehenRand(skala);
    final sigma = BilderbuchMasse.truheGlowSigma * skala;
    return AnimatedBuilder(
      animation: ansicht,
      builder: (context, _) {
        final r = _r;
        final offen = _offen;
        final gluehen = SchatzSlots.gluehen(r, offen, ansicht.fackelAnteil);
        final platz = SchatzSlots.platz(r);
        final breite = SchatzSlots.breite(r, offen) * skala;
        final mitte = platz.mitte * skala + versatz;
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
                    children: [
                      // Glühen: warme Silhouette der Truhe, weichgezeichnet. Der
                      // Rand sitzt innen im Filter, damit der Weichzeichner über
                      // die Truhe hinaus sichtbar bleibt. Auf dem Sand der Karte
                      // ist es so leise wie im Entwurf (Farbe ≈ Sand).
                      Opacity(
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
                      // Geschlossene Truhe, blendet beim Öffnen aus.
                      Opacity(
                        opacity: 1 - offen,
                        child: BilderbuchBild(
                          BilderbuchAssets.truhe,
                          breite: maxBreite,
                          hoehe: maxHoehe,
                        ),
                      ),
                      // Offene Truhe mit Gold, blendet beim Öffnen ein.
                      Opacity(
                        opacity: offen,
                        child: BilderbuchBild(
                          BilderbuchAssets.truheOffen,
                          breite: maxBreite,
                          hoehe: maxHoehe,
                        ),
                      ),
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
        final offen = rw < 0.5 ? _offen(station) : _offen(station + 1);
        final ort = SchatzSlots.wizzy(rw, offen);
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

  double _offen(int index) => index < ansicht.offen.length ? ansicht.offen[index] : 0;
}
