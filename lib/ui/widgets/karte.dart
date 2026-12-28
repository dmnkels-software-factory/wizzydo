import 'package:material_ui/material_ui.dart';

import '../../app_theme.dart';
import 'hintergrund.dart';
import 'ink_flaeche.dart';
import 'skala.dart';

/// Weiße Karte (Konvention „Karte“): Radius 32 (groß: 40), Unterrand 6 dp
/// `kartenRand` plus weicher Schatten. Der Unterrand wird als harter Schatten
/// außerhalb der Fläche gemalt – unter der Karte muss deshalb Platz bleiben
/// (die Abstände der Screens rechnen ihn ein).
class BilderbuchKarte extends StatelessWidget {
  const BilderbuchKarte({
    super.key,
    required this.child,
    this.padding,
    this.gross = false,
    this.radius,
    this.farbe = BilderbuchFarben.karte,
  });

  final Widget child;

  /// Innenabstand (wird skaliert); `null` = keiner.
  final EdgeInsets? padding;

  /// Große Karte (Radius 40) statt Standard (32).
  final bool gross;

  /// Eigener Radius in Entwurfsgröße (z. B. 48 für Overlay-Karten); `null` =
  /// 40 bei [gross], sonst 32.
  final double? radius;

  /// Flächenfarbe (Standard: Weiß).
  final Color farbe;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final ecken = BorderRadius.circular(
      (radius ??
              (gross ? BilderbuchRadien.karteGross : BilderbuchRadien.karte)) *
          skala,
    );
    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: farbe,
          borderRadius: ecken,
          boxShadow: BilderbuchSchatten.karte,
        ),
        padding: padding == null ? null : padding! * skala,
        child: child,
      ),
    );
  }
}

/// Zähler-Pille der Kopfleiste (Konvention „Kopfleiste“): weiß, 60 dp hoch,
/// Pille = halbe Höhe, Grafik 44 dp + Zahl in Fredoka 600/28, Unterrand 4 dp.
///
/// Die Buch-Seite des Stickerbuchs nutzt die Pille kleiner (52 dp, Stern 34,
/// Fredoka 600/24) über [hoehe], [iconGroesse] und [stil].
class ZaehlerPille extends StatelessWidget {
  const ZaehlerPille({
    super.key,
    required this.text,
    this.bild,
    this.paddingLinks,
    this.semantics,
    this.hoehe = BilderbuchMasse.zaehlerHoehe,
    this.iconGroesse = BilderbuchMasse.zaehlerIcon,
    this.stil = BilderbuchSchrift.zaehler,
    this.icon,
  });

  final String text;

  /// Grafik links (`BilderbuchAssets.stern`, `.muenze`, `.wizzy` …).
  final String? bild;

  /// Grafik links als Widget (statt [bild]) – in der Kante [iconGroesse],
  /// z. B. die 10 Punkte der Einstiegsstufe (AP5).
  final Widget? icon;

  /// Innenabstand links in dp (Standard 10; die Stufen-Pille nutzt 8).
  final double? paddingLinks;

  /// Semantik-Label (z. B. „24 Sterne“); Standard: der Text.
  final String? semantics;

  /// Höhe in Entwurfsgröße (Standard 60; wird skaliert).
  final double hoehe;

  /// Kante der Grafik in Entwurfsgröße (Standard 44; wird skaliert).
  final double iconGroesse;

  /// Textstil der Zahl (Standard: [BilderbuchSchrift.zaehler]).
  final TextStyle stil;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final textStil = skaliertext(context, stil);
    final h = hoehe * skala;
    final icon = iconGroesse * skala;
    return Semantics(
      label: semantics ?? text,
      child: Container(
        height: h,
        padding: EdgeInsetsDirectional.only(
          start: (paddingLinks ?? BilderbuchMasse.zaehlerPaddingLinks) * skala,
          end: BilderbuchMasse.zaehlerPaddingRechts * skala,
        ),
        decoration: BoxDecoration(
          color: BilderbuchFarben.karte,
          borderRadius: BorderRadius.circular(h / 2),
          boxShadow: BilderbuchSchatten.zaehler,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (bild != null) ...[
              BilderbuchBild(bild!, breite: icon, hoehe: icon),
              SizedBox(width: 8 * skala),
            ] else if (this.icon != null) ...[
              SizedBox(width: icon, height: icon, child: this.icon),
              SizedBox(width: 8 * skala),
            ],
            Text(text, style: textStil),
          ],
        ),
      ),
    );
  }
}

/// Runder weißer Knopf (Konvention „Kopfleiste“): 72 dp, Symbol 34 dp in
/// Lila-Dunkel, Unterrand 5 dp. Dient als Zurück- und Lautsprecher-Knopf.
///
/// [onLongPress] (optional): langes Drücken – der Lautsprecher-Knopf öffnet
/// damit den Eltern-Bereich (seit Issue #85 AP2 über die Erwachsenen-Sperre).
/// Mit [schlossHinweis] trägt der Knopf ein kleines Schloss (16 dp, 50 %
/// Deckkraft) in der Ecke oben rechts – der dezente Hinweis auf den
/// Eltern-Einstieg; er ist reine Deko und nicht Teil der Semantik.
class RunderKnopf extends StatefulWidget {
  const RunderKnopf({
    super.key,
    required this.id,
    required this.onTap,
    required this.icon,
    this.semantics,
    this.onLongPress,
    this.schlossHinweis = false,
  });

  /// Key-Endung (`touch-<id>`).
  final String id;
  final VoidCallback? onTap;
  final IconData icon;
  final String? semantics;
  final VoidCallback? onLongPress;

  /// Schloss-Hinweis in der Ecke oben rechts (Lautsprecher-Knopf mit
  /// Langdruck, Issue #85 AP2).
  final bool schlossHinweis;

  @override
  State<RunderKnopf> createState() => _RunderKnopfState();
}

class _RunderKnopfState extends State<RunderKnopf> {
  bool _gedrueckt = false;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    // Touch-Ziel: nie unter 72 dp, auch wenn der Rest skaliert.
    final groesse = BilderbuchSkala.touchFuer(context, BilderbuchMasse.rund);
    final rand = BilderbuchMasse.zaehlerRand * skala;
    return Semantics(
      button: true,
      label: widget.semantics ?? 'Knopf',
      child: Transform.translate(
        offset: Offset(0, _gedrueckt ? rand : 0),
        child: Container(
          key: touchKey(widget.id),
          width: groesse,
          height: groesse,
          decoration: BoxDecoration(
            color: BilderbuchFarben.karte,
            shape: BoxShape.circle,
            boxShadow: BilderbuchSchatten.rund,
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: InkFlaeche(
                  onTap: widget.onTap,
                  onLongPress: widget.onLongPress,
                  customBorder: const CircleBorder(),
                  onHighlightChanged: (aktiv) {
                    if (mounted) setState(() => _gedrueckt = aktiv);
                  },
                  child: Center(
                    child: Icon(
                      widget.icon,
                      size: BilderbuchMasse.rundIcon * skala,
                      color: BilderbuchFarben.lilaDunkel,
                    ),
                  ),
                ),
              ),
              if (widget.schlossHinweis) _schloss(context, skala),
            ],
          ),
        ),
      ),
    );
  }

  /// Schloss in der Ecke oben rechts des Knopfes – reine Deko: Tipps fallen
  /// durch auf den Knopf, die Semantik bleibt die des Knopfes.
  Widget _schloss(BuildContext context, double skala) {
    final abstand = BilderbuchMasse.kopfSchlossRand * skala;
    return Positioned(
      top: abstand,
      right: abstand,
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: Icon(
            // Outline-Schloss wie im Sperren-Dialog (`Icons.lock_outline`),
            // damit Eltern Hinweis und Dialog zusammenbringen – in der
            // Rund-Variante passend zu den runden Formen der Kopfleisten.
            // Bewusst weder `Icons.lock`/`Icons.lock_rounded` (Schloss der
            // gesperrten Slots im Stickerbuch) noch `Icons.lock_outline`
            // (das gezählte Schloss des Sperren-Dialogs): Der Hinweis ist
            // kein Slot-Zustand und kein Dialog.
            Icons.lock_outline_rounded,
            size: BilderbuchMasse.kopfSchloss * skala,
            color: BilderbuchFarben.ink2.withValues(
              alpha: BilderbuchMasse.kopfSchlossDeckkraft,
            ),
          ),
        ),
      ),
    );
  }
}
