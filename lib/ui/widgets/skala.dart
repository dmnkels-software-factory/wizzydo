import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app_theme.dart';

/// Maßstab des Bilderbuch-Layouts (Design, Abschnitt 4: „Abstände skalieren,
/// Touch-Ziele nicht unter 72 dp“).
///
/// Die Entwürfe sind 800 × 1280 dp; dort gilt der Faktor 1,0. Jeder Screen
/// bestimmt den Faktor aus seinem verfügbaren Platz ([fuer]) und legt ihn
/// mit diesem InheritedWidget an seine Bausteine. [dp] skaliert Abstände,
/// Größen und Schriften, [touch] skaliert Touch-Ziele, unterschreitet aber
/// nie [BilderbuchMasse.touchMin].
class BilderbuchSkala extends InheritedWidget {
  const BilderbuchSkala({
    super.key,
    required this.faktor,
    required super.child,
  }) : assert(faktor > 0, 'faktor muss positiv sein.');

  /// 1,0 = Entwurfsgröße 800 × 1280.
  final double faktor;

  /// Entwurfsgröße in dp.
  static const Size entwurf = Size(800, 1280);

  /// Faktor für eine Bildschirmfläche: die engere der beiden Seitenößen
  /// bestimmt ihn, damit nichts überläuft; geklemmt auf 0,5 … 1,25, damit
  /// Karten auf sehr kleinen bzw. großen Displays nicht extrem werden.
  static double fuer(Size flaeche) {
    final roh = math.min(
      flaeche.width / entwurf.width,
      flaeche.height / entwurf.height,
    );
    if (roh.isNaN || roh.isInfinite) return 1;
    return roh.clamp(0.5, 1.25);
  }

  /// Faktor des nächsten [BilderbuchSkala] über [context] (ohne: 1,0).
  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BilderbuchSkala>()?.faktor ??
      1.0;

  /// Touch-Ziel im Maßstab [faktor], nie unter [BilderbuchMasse.touchMin].
  static double touchMit(double faktor, double wert) =>
      math.max(BilderbuchMasse.touchMin, wert * faktor);

  /// Touch-Ziel im Maßstab des Kontexts, nie unter 72 dp.
  static double touchFuer(BuildContext context, double wert) =>
      touchMit(of(context), wert);

  /// Skaliert ein Maß (Abstand, Größe, Schriftgröße).
  double dp(double wert) => wert * faktor;

  /// Skaliert ein Touch-Ziel, nie unter [BilderbuchMasse.touchMin].
  double touch(double wert) =>
      math.max(BilderbuchMasse.touchMin, wert * faktor);

  @override
  bool updateShouldNotify(BilderbuchSkala oldWidget) =>
      oldWidget.faktor != faktor;
}

/// Key-Präfix aller interaktiven Bausteine (Design, Abschnitt 2): `touch-<id>`.
/// Die 72-dp-Prüfung der Abnahme findet die Ziele damit einheitlich.
Key touchKey(String id) => ValueKey<String>('touch-$id');

/// Textstil in Entwurfsgröße auf den Maßstab des Kontexts skaliert.
TextStyle skaliertext(BuildContext context, TextStyle stil) {
  final s = BilderbuchSkala.of(context);
  final groesse = stil.fontSize;
  if (groesse == null || s == 1.0) return stil;
  return stil.copyWith(fontSize: groesse * s);
}
