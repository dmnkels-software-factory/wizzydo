import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app_theme.dart';
import '../../vorlesen/vorlese_scope.dart';
import '../../vorlesen/vorlese_steuerung.dart';
import '../../vorlesen/vorlese_texte.dart';
import 'rahmen.dart';
import 'skala.dart';

/// Spruch-Band (Konvention „Spruch-Band“): weiße Pille 132 dp hoch, Verlauf
/// Weiß → F6F3FF, Radius 36, Unterrand 7 dp; die Aufgabe in Fredoka 700/76.
/// Die Lücke ist ein gestricheltes Lila-Kästchen (108 × 96, Radius 24), das
/// optional eine Zahl ([lueckeText]) trägt. Nicht interaktiv – die Antworten
/// liegen darunter.
///
/// Über [inhalt] setzt der Aufrufer den Text-Teil selbst (z. B. die
/// Schatzsuche ihren Zauberspruch mit gefärbtem Rechenzeichen und dem
/// Gleichheitszeichen); [text] bleibt die Grundlage der Semantik.
///
/// AP2 „Vorlesen“: Das Band meldet seine Aufgabe beim Erscheinen, bei
/// Textwechsel und beim Wieder-Sichtbar-Werden der [VorleseSteuerung] –
/// gesprochen als Frage („Wie viel ist 7 plus 5?“, [aufgabeGesprochen]).
/// Ein Tipp auf das Band ist der Vorlese-Knopf der Aufgabe: Er stoppt die
/// laufende Wiedergabe und spielt sie erneut ab (ohne [VorleseScope], etwa
/// in isolierten Tests, bleibt das Band ohne Aktion).
class SpruchBand extends StatefulWidget {
  const SpruchBand({
    super.key,
    required this.text,
    this.lueckeText,
    this.ohneLuecke = false,
    this.inhalt,
  });

  /// Aufgabentext vor der Lücke (z. B. „3 + 4 =“).
  final String text;

  /// Zahl in der Lücke (Auflösung); `null` = leere Lücke.
  final String? lueckeText;

  /// `true`: nur Text, keine Lücke.
  final bool ohneLuecke;

  /// Eigener Text-Teil statt `Text(text)` (im selben FittedBox, skaliert bei
  /// langen Aufgaben mit herunter).
  final Widget? inhalt;

  /// Der Band-Text als gesprochene Aufgabe.
  String get vorleseText => aufgabeGesprochen(text);

  @override
  State<SpruchBand> createState() => _SpruchBandState();
}

class _SpruchBandState extends State<SpruchBand> {
  VorleseSteuerung? _steuerung;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _steuerung = VorleseScope.maybeOf(context);
    _melden();
  }

  @override
  void didUpdateWidget(SpruchBand alt) {
    super.didUpdateWidget(alt);
    if (alt.text != widget.text) _melden();
  }

  void _melden() {
    if (widget.text.isEmpty || !vorleseSichtbar(context)) return;
    _steuerung?.melden(widget.vorleseText, art: VorleseArt.aufgabe);
  }

  @override
  void dispose() {
    // Das Band verschwindet: Seine Aufgabe ist nicht mehr der aktuelle Text
    // (erscheint sie später wieder, liest die Steuerung sie erneut).
    _steuerung?.vergessen(widget.vorleseText);
    super.dispose();
  }

  void _wiederholen() {
    if (widget.text.isEmpty) return;
    _steuerung?.melden(widget.vorleseText, art: VorleseArt.aufgabe, erzwingen: true);
  }

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final radius = BorderRadius.circular(BilderbuchRadien.spruch * skala);
    final steuerung = _steuerung;
    final band = Semantics(
      label: widget.ohneLuecke ? widget.text : '${widget.text} ?',
      onTap: steuerung == null ? null : _wiederholen,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: BilderbuchMasse.spruchAussen * skala),
        height: BilderbuchMasse.spruchHoehe * skala,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [BilderbuchFarben.spruchVon, BilderbuchFarben.spruchBis],
          ),
          borderRadius: radius,
          boxShadow: BilderbuchSchatten.spruch,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: BilderbuchMasse.spruchInnen * skala,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: widget.inhalt ??
                    Text(
                      widget.text,
                      maxLines: 1,
                      style: skaliertext(context, BilderbuchSchrift.spruch),
                    ),
              ),
            ),
            if (!widget.ohneLuecke) ...[
              SizedBox(width: BilderbuchMasse.spruchGap * skala),
              CustomPaint(
                painter: _GestrichelterRahmen(
                  farbe: BilderbuchFarben.lila,
                  dicke: BilderbuchMasse.frageDicke * skala,
                  radius: BilderbuchRadien.frage * skala,
                ),
                child: SizedBox(
                  width: BilderbuchMasse.frageBreite * skala,
                  height: BilderbuchMasse.frageHoehe * skala,
                  child: widget.lueckeText == null
                      ? null
                      : Center(
                          child: Text(
                            widget.lueckeText!,
                            style: skaliertext(
                              context,
                              BilderbuchSchrift.frage,
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    if (steuerung == null) return band;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _wiederholen,
      child: band,
    );
  }
}

/// Gestrichelter, abgerundeter Rahmen (CSS `border: 5px dashed`) – die
/// einzige gezeichnete Form des Bilderbuch-Stils, da kein Asset existiert
/// (`rahmen.dart`, geteilt mit dem Puzzle-Brett).
class _GestrichelterRahmen extends CustomPainter {
  const _GestrichelterRahmen({
    required this.farbe,
    required this.dicke,
    required this.radius,
  });

  final Color farbe;
  final double dicke;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rechteck = Rect.fromLTWH(
      dicke / 2,
      dicke / 2,
      math.max(0, size.width - dicke),
      math.max(0, size.height - dicke),
    );
    maleGestricheltenRahmen(
      canvas,
      RRect.fromRectAndRadius(rechteck, Radius.circular(radius)),
      farbe: farbe,
      dicke: dicke,
      strich: 14,
      pause: 10,
    );
  }

  @override
  bool shouldRepaint(_GestrichelterRahmen alt) =>
      alt.farbe != farbe || alt.dicke != dicke || alt.radius != radius;
}
