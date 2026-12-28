import 'package:flutter/widgets.dart';

/// Bild aus `assets/ui/` nach Konvention: nie verzerren ([BoxFit.contain]
/// als Standard), `FilterQuality.medium`, und auflösungsgerecht dekodiert –
/// `cacheWidth`/`cacheHeight` halten die dekodierte Größe an der Anzeige-
/// Größe (Geräte-Pixelratio), damit der Speicher auf Fire HD 10 / Lenovo M10
/// klein bleibt (Design, Abschnitt 6).
class BilderbuchBild extends StatelessWidget {
  const BilderbuchBild(
    this.asset, {
    super.key,
    this.breite,
    this.hoehe,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
  }) : assert(
       breite != null || hoehe != null,
       'breite oder hoehe angeben, damit das Bild auflösungsgerecht dekodiert.',
    );

  /// Pfad unter `assets/ui/` (siehe [BilderbuchAssets]).
  final String asset;

  /// Anzeige-Breite in dp (nullable, wenn [hoehe] gesetzt ist).
  final double? breite;

  /// Anzeige-Höhe in dp (nullable, wenn [breite] gesetzt ist).
  final double? hoehe;

  final BoxFit fit;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final int? cacheWidth = breite == null ? null : (breite! * dpr).round();
    final int? cacheHeight = hoehe == null ? null : (hoehe! * dpr).round();
    return Image.asset(
      asset,
      width: breite,
      height: hoehe,
      fit: fit,
      alignment: alignment,
      filterQuality: FilterQuality.medium,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
      excludeFromSemantics: true,
      gaplessPlayback: true,
    );
  }
}

/// Hintergrund-Widget (Konvention „Grafiken“): Hintergründe 1600 px breit,
/// `BoxFit.cover`, unten ausgerichtet; der Screen-Inhalt liegt darüber.
class BilderbuchHintergrund extends StatelessWidget {
  const BilderbuchHintergrund({
    super.key,
    required this.bild,
    required this.child,
  });

  /// Pfad des Hintergrunds (`BilderbuchAssets.bgWiese` usw.).
  final String bild;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          bild,
          fit: BoxFit.cover,
          alignment: Alignment.bottomCenter,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
        child,
      ],
    );
  }
}
