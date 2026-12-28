import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../app_theme.dart';

/// Vorgaben der Android-Launcher-Icon-Ressourcen (Issue #44).
///
/// Seit Issue #44 sind die Icon-PNGs unter
/// `android/app/src/main/res/mipmap-*/` **vom Owner freigegebene Bilder**
/// (Wizzy auf dunkellilam Grund); sie werden bytegleich übernommen und nicht
/// mehr aus der App heraus gezeichnet oder generiert. Diese Datei hält die
/// Android-Maße und die Einpassung des Adaptive Icons als Konstanten für
/// Tests und Bau-Werkzeuge:
///
/// - Legacy-Icons (`ic_launcher.png`, `ic_launcher_round.png`): 48 dp je
///   Dichte – mdpi 48 px bis xxxhdpi 192 px.
/// - Adaptive-Vordergrund (`ic_launcher_foreground.png`): 108-dp-Layer je
///   Dichte – mdpi 108 px bis xxxhdpi 432 px.
/// - Adaptive Icon (`mipmap-anydpi-v26/*.xml`): Farbfläche `#3A2490` als
///   Hintergrund ([hintergrundFarbeRgb]); der Vordergrund wird per `inset` um
///   [vordergrundInsetDp] je Seite verkleinert, damit Wizzy vollständig in
///   der sicheren Zone ([safeZone]) liegt – das PNG bleibt unverändert.
///
/// Die Candy-Malerei des früheren N2-Icons (Puzzlestück mit Stern, unten im
/// Abschnitt „N2-Malerei“) ist seit Issue #44 **nicht mehr die Quelle der
/// Icon-PNGs** und wird nicht mehr verwendet; sie bleibt nur, bis der alte
/// Abnahmetest `test/abnahme/icon_abnahme_test.dart` auf die Owner-Bilder
/// umgeschrieben ist, und wird danach entfernt.
class IconArt {
  IconArt._();

  /// Kantenlänge eines Adaptive-Icon-Layers in dp (Android-Vorgabe).
  static const int layerSize = 108;

  /// Sichtbare Kante des Adaptive Icons in dp: der Launcher zeigt nur die
  /// mittleren 72 dp des 108-dp-Layers (18 dp Rand je Seite für Parallax).
  static const int sichtbareKante = 72;

  /// Sichere Zone des Adaptive Icons in dp: zentraler Kreis (66/108 ≈ 61 %),
  /// innerhalb dessen Launcher-Masken (rund, Squircle) garantiert nichts
  /// Wesentliches beschneiden.
  static const int safeZone = 66;

  /// Kantenlänge der Legacy-Fallback-Icons in dp (Android-Vorgabe).
  static const int legacySize = 48;

  /// Einpassung des Vordergrund-Bildes im Drawable (inset je Seite, dp).
  ///
  /// Das gelieferte Vordergrund-PNG ist vollflächig; Wizzy reicht darin von
  /// rund 25 dp bis 99 dp, also über die sichtbaren 72 dp hinaus. Mit 18 dp
  /// inset wird das Bild auf 72/108 ≈ 0,67 verkleinert: Wizzy liegt danach
  /// innerhalb des 66-dp-Kreises (äußerster Punkt ≈ 31 dp von der Mitte),
  /// und der Bildrand endet genau an der Maskenkante.
  static const int vordergrundInsetDp = (layerSize - sichtbareKante) ~/ 2;

  /// Hintergrundfarbe des Adaptive Icons (#3A2490) als RGB-Wert, wie ihn
  /// `values/colors.xml` als `ic_launcher_background` hält.
  static const int hintergrundFarbeRgb = 0x3A2490;

  /// Dichten mdpi–xxxhdpi mit ihrem Skalierungsfaktor.
  static const Map<String, double> densities = <String, double>{
    'mdpi': 1.0,
    'hdpi': 1.5,
    'xhdpi': 2.0,
    'xxhdpi': 3.0,
    'xxxhdpi': 4.0,
  };

  /// Pixelkante der Legacy-Icons (48 dp) je Dichte: 48/72/96/144/192.
  static int legacyPx(double density) => (legacySize * density).round();

  /// Pixelkante der Adaptive-Icon-Layer (108 dp) je Dichte: 108–432.
  static int layerPx(double density) => (layerSize * density).round();

  // ---------------------------------------------------------------------
  // N2-Malerei (Puzzlestück mit Stern) – seit Issue #44 ohne Verwendung
  // außer im alten Abnahmetest; nicht mehr Quelle der Icon-PNGs.
  // ---------------------------------------------------------------------

  /// Füllgrad des Puzzlestücks auf dem Adaptive-Icon-Vordergrund (108 dp):
  /// Seitenlänge = [layerSize] × fill (N2-Malerei, ohne Verwendung).
  static const double adaptiveFill = 0.375;

  /// Füllgrad des Puzzlestücks auf den Legacy-Icons (48 dp, ohne Maske;
  /// N2-Malerei, ohne Verwendung).
  static const double legacyFill = 0.58;

  /// Diagonaler Hintergrund-Verlauf Türkis → Himmelblau (Token-Farben) des
  /// früheren N2-Icons (N2-Malerei, ohne Verwendung).
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.teal, AppColors.puzzleGradientTop],
  );

  /// Malt den N2-Vordergrund (Puzzlestück mit Stern) auf ein quadratisches
  /// [CustomPainter]-Raster (N2-Malerei, ohne Verwendung).
  static void paintForeground(Canvas canvas, Size size, {required double fill}) {
    final edge = size.shortestSide;
    if (edge <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final side = edge * fill;
    final piece = puzzlePiecePath(center, side);

    // 1) Weicher Schatten (Schwarz 12 %, weiches Blur wie AppShadow-Tokens).
    canvas.drawPath(
      piece.shift(Offset(0, side * 0.075)),
      Paint()
        ..color = const Color(0x1F000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, side * 0.13),
    );

    // 2) Sonnengelbes Puzzlestück mit dunkler Kontur (Candy-Stil der App).
    canvas.drawPath(piece, Paint()..color = AppColors.primary);
    canvas.drawPath(
      piece,
      Paint()
        ..color = AppColors.onPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.075
        ..strokeJoin = StrokeJoin.round,
    );

    // 3) Glanz oben links.
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(-side * 0.2, -side * 0.24),
        width: side * 0.34,
        height: side * 0.15,
      ),
      Paint()..color = const Color(0x59FFFFFF),
    );

    // 4) Koralle-Stern mit weißer Kontur in der Stückmitte.
    // Stern minimal nach rechts versetzt: gleicht die Delle rechts optisch aus.
    final star = starPath(center.translate(side * 0.04, side * 0.02), side * 0.27);
    canvas.drawPath(
      star,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.16
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(star, Paint()..color = AppColors.coral);

    // 5) Zwei kleine weiße Funkel (einer oben rechts, einer unten links).
    canvas.drawPath(
      sparklePath(center.translate(side * 0.42, -side * 0.4), side * 0.1),
      Paint()..color = const Color(0xFFF2FEFF),
    );
    canvas.drawPath(
      sparklePath(center.translate(-side * 0.46, side * 0.36), side * 0.075),
      Paint()..color = const Color(0xCCF2FEFF),
    );
  }

  /// Umriss eines rundlich-kantigen Puzzlestücks (N2-Malerei, ohne Verwendung).
  static Path puzzlePiecePath(Offset center, double side) {
    final half = side / 2;
    final left = center.dx - half;
    final top = center.dy - half;
    final right = center.dx + half;
    final bottom = center.dy + half;
    final corner = side * 0.24;
    final knob = side * 0.135;
    final socket = side * 0.135;
    final socketCy = center.dy + side * 0.14;

    final path = Path()
      // Oberkante bis zum Knopfansatz …
      ..moveTo(left + corner, top)
      // … Knopf: Halbkreis über die Oberkante …
      ..arcTo(
        Rect.fromCircle(center: Offset(center.dx, top), radius: knob),
        math.pi,
        math.pi,
        false,
      )
      ..lineTo(right - corner, top)
      // … rechte obere Ecke.
      ..arcTo(
        Rect.fromCircle(center: Offset(right - corner, top + corner), radius: corner),
        -math.pi / 2,
        math.pi / 2,
        false,
      )
      // Rechte Kante bis zur Delle …
      ..lineTo(right, socketCy - socket)
      // … Delle: Halbkreis ins Stück hinein …
      ..arcTo(
        Rect.fromCircle(center: Offset(right, socketCy), radius: socket),
        -math.pi / 2,
        -math.pi,
        false,
      )
      ..lineTo(right, bottom - corner)
      // … rechte untere, linke untere, linke obere Ecke.
      ..arcTo(
        Rect.fromCircle(center: Offset(right - corner, bottom - corner), radius: corner),
        0,
        math.pi / 2,
        false,
      )
      ..lineTo(left + corner, bottom)
      ..arcTo(
        Rect.fromCircle(center: Offset(left + corner, bottom - corner), radius: corner),
        math.pi / 2,
        math.pi / 2,
        false,
      )
      ..lineTo(left, top + corner)
      ..arcTo(
        Rect.fromCircle(center: Offset(left + corner, top + corner), radius: corner),
        math.pi,
        math.pi / 2,
        false,
      )
      ..close();
    return path;
  }

  /// Fünfzackiger Stern (Außenradius [radius], Innenradius 45 %; N2-Malerei).
  static Path starPath(Offset center, double radius) {
    return _starPath(center, radius, points: 5, inner: 0.45);
  }

  /// Vierzackiger Funkel (Außenradius [radius], Innenradius 34 %; N2-Malerei).
  static Path sparklePath(Offset center, double radius) {
    return _starPath(center, radius, points: 4, inner: 0.34);
  }

  static Path _starPath(Offset center, double radius, {required int points, required double inner}) {
    final path = Path();
    final step = math.pi / points;
    for (var i = 0; i < points * 2; i++) {
      final angle = -math.pi / 2 + i * step;
      final r = i.isEven ? radius : radius * inner;
      final point = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    return path;
  }
}

/// Hintergrund-Layer des früheren N2-Adaptive-Icons: diagonaler Verlauf über
/// die ganze Fläche (N2-Malerei, ohne Verwendung – seit Issue #44 ist der
/// Hintergrund die Farbressource `@color/ic_launcher_background`).
class IconBackgroundPainter extends CustomPainter {
  const IconBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()..shader = IconArt.backgroundGradient.createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant IconBackgroundPainter oldDelegate) => false;
}

/// Vordergrund-Layer des früheren N2-Adaptive-Icons (108 dp, transparenter
/// Rand): Puzzlestück-Kunst innerhalb der sicheren Zone (N2-Malerei, ohne
/// Verwendung – seit Issue #44 ist der Vordergrund das Owner-Bild
/// `ic_launcher_foreground.png`).
class IconForegroundPainter extends CustomPainter {
  const IconForegroundPainter({this.fill = IconArt.adaptiveFill});

  /// Füllgrad des Stücks (siehe [IconArt.adaptiveFill]).
  final double fill;

  @override
  void paint(Canvas canvas, Size size) {
    IconArt.paintForeground(canvas, size, fill: fill);
  }

  @override
  bool shouldRepaint(covariant IconForegroundPainter oldDelegate) =>
      oldDelegate.fill != fill;
}

/// Komponiertes Legacy-Icon (48 dp) des früheren N2-Icons: Hintergrund-Verlauf
/// vollflächig plus Vordergrund-Kunst; mit [round] auf den Kreis beschnitten
/// (N2-Malerei, ohne Verwendung).
class IconLegacyPainter extends CustomPainter {
  const IconLegacyPainter({this.round = false});

  /// Legacy-Rund-Icon: Fläche außerhalb des Kreises bleibt transparent.
  final bool round;

  @override
  void paint(Canvas canvas, Size size) {
    if (round) {
      canvas.clipPath(
        Path()..addOval(Rect.fromCircle(center: size.center(Offset.zero), radius: size.shortestSide / 2)),
      );
    }
    const IconBackgroundPainter().paint(canvas, size);
    IconArt.paintForeground(canvas, size, fill: IconArt.legacyFill);
  }

  @override
  bool shouldRepaint(covariant IconLegacyPainter oldDelegate) =>
      oldDelegate.round != round;
}
