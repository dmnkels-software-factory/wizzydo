import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Material, InkWell;

import '../../../app_theme.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/skala.dart';

/// Farbvarianten der Antwort-Kristalle (Entwurf: lila, mint, gelb, pink).
enum KristallFarbe { lila, mint, gelb, pink }

/// Ein Antwort-Kristall (Entwurf 05_schatzsuche, `.antwort`): die Grafik aus
/// `assets/ui/` füllt die Fläche (`contain`), die Zahl in Fredoka 700/52 Weiß
/// mit Schatten darüber (6 nach unten versetzt). Touch-Ziel mindestens 72 dp
/// (Entwurf 150 hoch), Key `touch-antwort-<id>`; beim Drücken schrumpft er
/// kurz. Eine falsche Antwort lässt den getippten Kristall freundlich orange
/// wackeln – kein Rot, kein X, kein Abzug.
///
/// Mehrfach-Tipps zählen nicht als Fehler (Issue 86): Ein wiederholter Tipp
/// auf eine bereits gezählte falsche Option bleibt bedienbar und reagiert
/// sichtbar – der Kristall wackelt kurz **sanft** ([hinweisZaehler],
/// [hinweisGetippt]: 300 ms, ohne Orange), während das Hinweis-Banner des
/// Screens den Satz zeigt; das orangene Fehler-Wackeln ([fehlZaehler],
/// [falschGetippt]) bleibt dem ersten Tipp auf eine neue falsche Option
/// vorbehalten.
///
/// Die Zahl steht immer einzeilig und innerhalb der Kristallfläche: Passt
/// die breiteste Zahl einer Aufgabe nicht, verkleinert der Aufrufer alle
/// Kristalle der Aufgabe um denselben Faktor ([zahlSkala],
/// [gemeinsameZahlSkala]) – so bricht keine Zahl um und keine hebt sich
/// durch ihre Größe ab (AP4, Klasse 4: sechsstellige Antworten). Den Rest
/// deckt eine `FittedBox` ab; kurze Zahlen bleiben unverändert.
class AntwortKristall extends StatefulWidget {
  const AntwortKristall({
    super.key,
    required this.id,
    required this.zahl,
    required this.farbe,
    required this.fehlZaehler,
    required this.falschGetippt,
    required this.onTap,
    this.zahlSkala = 1.0,
    this.hinweisZaehler = 0,
    this.hinweisGetippt = false,
  }) : assert(zahlSkala > 0 && zahlSkala <= 1, 'zahlSkala liegt in (0, 1].');

  /// Key-Endung (`touch-antwort-<id>`), zugleich Reihenfolge im Entwurf.
  final String id;

  final int zahl;
  final KristallFarbe farbe;

  /// Gemeinsame Größe der Zahl (1,0 = Entwurfsgröße Fredoka 700/52): Der
  /// Aufrufer gibt allen Kristallen einer Aufgabe den Faktor von
  /// [gemeinsameZahlSkala], damit ihre Zahlen gleich groß aussehen, wenn die
  /// breiteste nicht auf den Kristall passt. Passt sie, bleibt 1,0 und der
  /// Kristall sieht aus wie im Entwurf.
  final double zahlSkala;

  /// Zähler der Fehlversuche der laufenden Aufgabe – jede Erhöhung startet
  /// das Wackeln des zuletzt getippten Kristalls neu.
  final int fehlZaehler;

  /// Ob dieser Kristall der zuletzt falsch Getippte war.
  final bool falschGetippt;

  /// Zähler der Hinweise bei wiederholtem Tipp (Issue 86) – jede Erhöhung
  /// startet das sanfte Wackeln des wiederholt getippten Kristalls.
  final int hinweisZaehler;

  /// Ob dieser Kristall der wiederholt getippte war.
  final bool hinweisGetippt;

  final VoidCallback onTap;

  /// Grafik je Farbe (Reihenfolge des Entwurfs: lila, mint, gelb, pink).
  static String assetFuer(KristallFarbe farbe) => switch (farbe) {
    KristallFarbe.lila => BilderbuchAssets.kristallLila,
    KristallFarbe.mint => BilderbuchAssets.kristallMint,
    KristallFarbe.gelb => BilderbuchAssets.kristallGelb,
    KristallFarbe.pink => BilderbuchAssets.kristallPink,
  };

  /// Effektiver Stil der Zahl in [context] – derselbe zum Malen und Messen.
  static TextStyle zahlStil(BuildContext context) =>
      DefaultTextStyle.of(context).style
          .merge(skaliertext(context, BilderbuchSchrift.antwort));

  /// Breite, die die Zahl in einer Kristall-Zelle der Breite [zellBreite]
  /// nutzen darf: Zelle abzüglich des seitlichen Randes (skaliert).
  static double zahlBreite(double zellBreite, double skala) =>
      zellBreite - 2 * BilderbuchMasse.antwortZahlRand * skala;

  /// Der gemeinsame Faktor für die Zahlen [zahlen] in Kristall-Zellen der
  /// Breite [zellBreite]: 1,0, wenn die breiteste neben dem seitlichen Rand
  /// Platz hat; sonst so klein, dass sie gerade passt. Gemessen wird genau
  /// so, wie die Zahl gezeichnet wird (gleicher Stil, Skalierung,
  /// Schriftrichtung).
  static double gemeinsameZahlSkala(
    BuildContext context,
    List<int> zahlen, {
    required double zellBreite,
  }) {
    final skala = BilderbuchSkala.of(context);
    final verfuegbar = zahlBreite(zellBreite, skala);
    if (zahlen.isEmpty || !verfuegbar.isFinite || verfuegbar <= 0) {
      return 1.0;
    }
    final messer = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    );
    var breiteste = 0.0;
    for (final zahl in zahlen) {
      messer.text = TextSpan(text: '$zahl', style: zahlStil(context));
      messer.layout();
      if (messer.width > breiteste) breiteste = messer.width;
    }
    messer.dispose();
    if (breiteste <= verfuegbar) return 1.0;
    return verfuegbar / breiteste;
  }

  @override
  State<AntwortKristall> createState() => _AntwortKristallState();
}

class _AntwortKristallState extends State<AntwortKristall>
    with TickerProviderStateMixin {
  late final AnimationController _wobble = AnimationController(
    vsync: this,
    duration: BilderbuchMasse.antwortWobbleDauer,
  );

  /// Sanftes Wackeln bei wiederholtem Tipp (Issue 86): kürzer, ohne Orange –
  /// ein eigener Controller, damit das Fehler-Wackeln unverändert bleibt.
  late final AnimationController _hinweisWobble = AnimationController(
    vsync: this,
    duration: BilderbuchMasse.hinweisOptionWobbleDauer,
  );

  bool _gedrueckt = false;

  @override
  void didUpdateWidget(AntwortKristall oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Neuer Fehlversuch an diesem Kristall (auch mehrmals hintereinander):
    // Wobble neu starten.
    if (widget.fehlZaehler > oldWidget.fehlZaehler && widget.falschGetippt) {
      _wobble.forward(from: 0);
    }
    // Wiederholter Tipp auf dieselbe falsche Option (Issue 86): sanftes
    // Wackeln als sichtbare Reaktion, keine Fehlerreaktion.
    if (widget.hinweisZaehler > oldWidget.hinweisZaehler &&
        widget.hinweisGetippt) {
      _hinweisWobble.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _wobble.dispose();
    _hinweisWobble.dispose();
    super.dispose();
  }

  /// Stil der Zahl: Entwurfsgröße Fredoka 700/52, gemeinsam mit den anderen
  /// Kristallen der Aufgabe verkleinert ([AntwortKristall.zahlSkala]).
  TextStyle _zahlStil(BuildContext context) {
    final stil = AntwortKristall.zahlStil(context);
    final groesse = stil.fontSize;
    if (widget.zahlSkala == 1.0 || groesse == null) return stil;
    return stil.copyWith(fontSize: groesse * widget.zahlSkala);
  }

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    // Touch-Ziel: nie unter 72 dp, auch wenn der Rest skaliert.
    final hoehe = BilderbuchSkala.touchFuer(
      context,
      BilderbuchMasse.antwortHoehe,
    );
    final schrumpf = _gedrueckt ? BilderbuchMasse.antwortDruckSkala : 1.0;
    return Semantics(
      button: true,
      label: 'Antwort ${widget.zahl}',
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[_wobble, _hinweisWobble]),
        builder: (context, _) {
          // Fehler-Wackeln (erstes Tippen einer neuen falschen Option): mit
          // Orange-Filter; das sanfte Hinweis-Wackeln (wiederholter Tipp,
          // Issue 86) verschiebt nur – beide laufen nie gleichzeitig, da der
          // Screen bei einem neuen Fehler den Hinweis beendet.
          final t = _wobble.value;
          final aktiv = t > 0 && t < 1;
          final th = _hinweisWobble.value;
          final hinweisAktiv = th > 0 && th < 1;
          final versatz = aktiv
              ? math.sin(
                      t *
                          BilderbuchMasse.antwortWobbleSchwingungen *
                          2 *
                          math.pi,
                    ) *
                    BilderbuchMasse.antwortWobbleAmplitude *
                    (1 - t) *
                    skala
              : hinweisAktiv
              ? math.sin(
                      th *
                          BilderbuchMasse.antwortWobbleSchwingungen *
                          2 *
                          math.pi,
                    ) *
                    BilderbuchMasse.hinweisOptionWobbleAmplitude *
                    (1 - th) *
                    skala
              : 0.0;
          final bild = BilderbuchBild(
            AntwortKristall.assetFuer(widget.farbe),
            hoehe: hoehe,
          );
          return Transform.translate(
            offset: Offset(versatz, 0),
            child: Transform.scale(
              scale: schrumpf,
              child: SizedBox(
                key: touchKey('antwort-${widget.id}'),
                height: hoehe,
                child: Material(
                  color: BilderbuchFarben.durchsichtig,
                  child: InkWell(
                    onTap: widget.onTap,
                    splashColor: BilderbuchFarben.karte.withValues(alpha: 0.18),
                    highlightColor: BilderbuchFarben.durchsichtig,
                    onHighlightChanged: (an) {
                      if (mounted) setState(() => _gedrueckt = an);
                    },
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (aktiv)
                          ColorFiltered(
                            // Feedback-Farbe Orange (nie Rot, nie X).
                            colorFilter: ColorFilter.mode(
                              BilderbuchFarben.orange.withValues(
                                alpha: 0.6 * (1 - t),
                              ),
                              BlendMode.srcATop,
                            ),
                            child: bild,
                          )
                        else
                          bild,
                        Center(
                          child: Padding(
                            padding: EdgeInsets.only(
                              top: BilderbuchMasse.antwortZahlVersatz * skala,
                              left: BilderbuchMasse.antwortZahlRand * skala,
                              right: BilderbuchMasse.antwortZahlRand * skala,
                            ),
                            // Einzeilig, auch wenn die Zahl breiter ist als
                            // der Kristall: gemeinsam mit den anderen
                            // verkleinert (zahlSkala), den Rest deckt die
                            // FittedBox ab – nie umbrechen.
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.center,
                              child: Text(
                                '${widget.zahl}',
                                maxLines: 1,
                                style: _zahlStil(context),
                              ),
                            ),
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
      ),
    );
  }
}
