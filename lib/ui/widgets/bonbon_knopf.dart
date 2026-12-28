import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app_theme.dart';
import 'ink_flaeche.dart';
import 'skala.dart';

/// Farbvarianten des Bonbon-Knopfs (Konvention „Knopf“): mint = Hauptaktion,
/// lila, gelb, weiß.
enum BonbonFarbe { mint, lila, gelb, weiss }

/// Bonbon-Knopf: Pille mit farbigem Unterrand statt Material-Schatten
/// (Höhe 96, Fredoka 700/34, Unterrand 8 dp in der dunklen Variante der
/// Farbe). Beim Drücken sinkt der Knopf um den Unterrand – kurze, fedrige
/// Rückmeldung ohne Layout-Animation. Optional Symbol (38 dp) vor dem Text
/// ([icon]) und/oder nach dem Text ([iconHinten], Entwurf 03: „Weiter →“).
///
/// Touch-Ziel mindestens 72 dp, Hauptknöpfe 80 dp (Konvention); der Key ist
/// `touch-<id>` ([touchKey]).
class BonbonKnopf extends StatefulWidget {
  const BonbonKnopf({
    super.key,
    required this.onTap,
    required this.id,
    this.label,
    this.icon,
    this.iconHinten,
    this.farbe = BonbonFarbe.mint,
    this.hoehe,
    this.volleBreite = true,
    this.textStil,
    this.innenabstand,
  }) : assert(
         label != null || icon != null || iconHinten != null,
         'Knopf braucht Text oder Symbol.',
       );

  final VoidCallback? onTap;

  /// Key-Endung (`touch-<id>`).
  final String id;

  final String? label;

  /// Symbol vor dem Text (38 dp).
  final IconData? icon;

  /// Symbol nach dem Text (38 dp) – Entwurf 03_puzzle_geschafft: „Weiter →“.
  final IconData? iconHinten;
  final BonbonFarbe farbe;

  /// Höhe in Entwurfsgröße (Standard: [BilderbuchMasse.knopfHoehe] = 96,
  /// Hauptknöpfe 80).
  final double? hoehe;

  /// `true`: knüpft an die volle Breite (Block wie im Entwurf); `false`: so
  /// breit wie Text und Symbol.
  final bool volleBreite;

  /// Eigener Textstil (Entwurf 08_ligen: „Spielen“ in Fredoka 700/30 statt
  /// 34); `null` = der Stil der [farbe].
  final TextStyle? textStil;

  /// Innenabstand links und rechts in Entwurfsgröße (Standard 24; Entwurf
  /// 08_ligen: 30).
  final double? innenabstand;

  @override
  State<BonbonKnopf> createState() => _BonbonKnopfState();
}

class _BonbonKnopfState extends State<BonbonKnopf> {
  bool _gedrueckt = false;

  Color get _flaeche => switch (widget.farbe) {
    BonbonFarbe.mint => BilderbuchFarben.mint,
    BonbonFarbe.lila => BilderbuchFarben.lila,
    BonbonFarbe.gelb => BilderbuchFarben.gelb,
    BonbonFarbe.weiss => BilderbuchFarben.karte,
  };

  Color get _rand => switch (widget.farbe) {
    BonbonFarbe.mint => BilderbuchFarben.mintDunkel,
    BonbonFarbe.lila => BilderbuchFarben.lilaDunkel,
    BonbonFarbe.gelb => BilderbuchFarben.gelbDunkel,
    BonbonFarbe.weiss => BilderbuchFarben.zaehlerRand,
  };

  TextStyle get _text => switch (widget.farbe) {
    BonbonFarbe.gelb => BilderbuchSchrift.knopfGelb,
    BonbonFarbe.weiss => BilderbuchSchrift.knopfWeiss,
    BonbonFarbe.mint || BonbonFarbe.lila => BilderbuchSchrift.knopf,
  };

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final hoehe = math.max(
      BilderbuchMasse.touchMin,
      (widget.hoehe ?? BilderbuchMasse.knopfHoehe) * skala,
    );
    final rand = BilderbuchMasse.knopfRand * skala;
    final radius = BorderRadius.circular(hoehe / 2);
    final textStil = widget.textStil ?? _text;
    final textColor = textStil.color;
    final inhalt = Row(
      mainAxisSize: widget.volleBreite ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(
            widget.icon,
            size: BilderbuchMasse.knopfIcon * skala,
            color: textColor,
          ),
          if (widget.label != null) SizedBox(width: 12 * skala),
        ],
        if (widget.label != null)
          Flexible(
            child: Text(
              widget.label!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: skaliertext(context, textStil),
            ),
          ),
        if (widget.iconHinten != null) ...[
          if (widget.label != null) SizedBox(width: 12 * skala),
          Icon(
            widget.iconHinten,
            size: BilderbuchMasse.knopfIcon * skala,
            color: textColor,
          ),
        ],
      ],
    );

    return Semantics(
      button: true,
      label: widget.label ?? 'Knopf',
      child: Transform.translate(
        offset: Offset(0, _gedrueckt ? rand : 0),
        child: Container(
          key: touchKey(widget.id),
          height: hoehe,
          decoration: BoxDecoration(
            color: _flaeche,
            borderRadius: radius,
            boxShadow: BilderbuchSchatten.knopf(_flaeche, _rand),
          ),
          child: InkFlaeche(
            onTap: widget.onTap,
            borderRadius: radius,
            splashColor: Colors.white.withValues(alpha: 0.18),
            highlightColor: Colors.transparent,
            onHighlightChanged: (aktiv) {
              if (mounted) setState(() => _gedrueckt = aktiv);
            },
            child: IconTheme(
              data: IconThemeData(color: textColor),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: (widget.innenabstand ?? 24) * skala,
                ),
                child: inhalt,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
