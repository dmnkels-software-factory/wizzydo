import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Farben des Mathe-Markts (N11, Entwurf Abschnitt 5: warmes Orange).
abstract final class MarktFarben {
  /// Akzent des Markts (Marktdach, Kasse, Erfolg).
  static const Color orange = Color(0xFFF2A03D);

  /// Dunklerer Ton für Flächen im Schatten.
  static const Color orangeDunkel = Color(0xFFD97E1F);

  /// Himmel hinter dem Stand (warmes Hellblau).
  static const Color himmel = Color(0xFF9ED4F2);

  /// Marktdach-Streifen.
  static const Color dachRot = Color(0xFFEF6E62);

  /// Theke des Standes.
  static const Color theke = Color(0xFF8A5A2B);

  /// Feedback bei falschem Betrag: sanftes Orange (nie Rot, nie X).
  static const Color feedback = Color(0xFFF2A03D);
}

/// Ein Markt-Sticker-Motiv (Waren) des Mathe-Markts (N11-4).
///
/// Vier Motive, ein Motiv je abgeschlossener Runde (max. 4). Die Optik folgt
/// dem bestehenden „Die-Cut“-Sticker-Look des Stickerbuchs (dicke weiße
/// Kontur, weicher Schatten, Candy-Farben) – wie die Schatz-Sticker bewusst
/// so gewählt, dass sie zu beiden Sammelwelten der Zielgruppe passen.
class MarktStickerSpec {
  const MarktStickerSpec({required this.id, required this.name, required this.farbe});

  /// Nummer des Motivs: 1..4.
  final int id;

  /// Freundlicher Name (Anzeige der Freischaltung).
  final String name;

  /// Waren-Farbe.
  final Color farbe;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is MarktStickerSpec && other.id == id;

  @override
  int get hashCode => id;

  @override
  String toString() => 'MarktStickerSpec($id: $name)';
}

/// Katalog der vier Markt-Sticker (N11-4, Entwurf Abschnitt 5: „Markt 4
/// (Waren)“ – jeweils in der Optik der bestehenden Sammelwelten).
class MarktStickerKatalog {
  MarktStickerKatalog._();

  /// Anzahl der Motive – identisch zu `ProgressState.marktStickerCount`.
  static const int anzahl = 4;

  static const List<MarktStickerSpec> alle = <MarktStickerSpec>[
    MarktStickerSpec(id: 1, name: 'Glücks-Apfel', farbe: Color(0xFFEF5D5D)),
    MarktStickerSpec(id: 2, name: 'Karotten-Bund', farbe: Color(0xFFF2A03D)),
    MarktStickerSpec(id: 3, name: 'Gold-Käse', farbe: Color(0xFFFFC53D)),
    MarktStickerSpec(id: 4, name: 'Bonbon-Blume', farbe: Color(0xFFEF7FB2)),
  ];

  /// Motiv an Position [index] (0-basiert, wie der Freischalt-Zähler).
  static MarktStickerSpec fuerIndex(int index) {
    RangeError.checkValueInInterval(index, 0, anzahl - 1, 'index');
    return alle[index];
  }
}

/// Malerei eines Markt-Stickers im Stil des Stickerbuchs: weiße Kontur,
/// farbiges Waren-Motiv, Funkelsterne. Wird zur Laufzeit gemalt (kein Asset,
/// kein APK-Zuwachs) und ist damit auch unter Fake-Async deterministisch.
class MarktStickerBild extends StatelessWidget {
  const MarktStickerBild({
    super.key,
    required this.spec,
    this.size = 140,
    this.muted = false,
  });

  final MarktStickerSpec spec;

  /// Kantenlänge in dp.
  final double size;

  /// Graue Silhouette (noch nicht freigeschaltete Motive).
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _MarktStickerPainter(spec, muted),
    );
  }
}

class _MarktStickerPainter extends CustomPainter {
  const _MarktStickerPainter(this.spec, this.muted);

  final MarktStickerSpec spec;
  final bool muted;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.shortestSide;
    if (w <= 0) return;
    final center = Offset(w / 2, w / 2);
    final radius = w * 0.36;

    // Weiche Schatten-Schippe („klebt“ auf der Karte“).
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, radius * 1.04),
        width: radius * 1.5,
        height: radius * 0.32,
      ),
      Paint()
        ..color = const Color(0x1F000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.03),
    );

    _motiv(canvas, center, radius, cut: true);
    _motiv(canvas, center, radius, cut: false);

    final funkeln = muted ? const Color(0x59FFFFFF) : const Color(0xE6FFFFFF);
    _stern(canvas, center.translate(-radius * 0.7, -radius * 0.66), radius * 0.14, funkeln);
    _stern(canvas, center.translate(radius * 0.66, -radius * 0.5), radius * 0.1, funkeln);
  }

  void _motiv(Canvas canvas, Offset center, double radius, {required bool cut}) {
    final farbe =
        cut ? const Color(0xFFFFFFFF) : muted ? const Color(0xFFB9BFD9) : spec.farbe;
    final paint =
        Paint()
          ..color = farbe
          ..style = PaintingStyle.fill;
    final kontur =
        Paint()
          ..color = farbe
          ..style = PaintingStyle.stroke
          ..strokeWidth = radius * 0.12
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
    final w = radius * (cut ? 1.18 : 1);

    switch (spec.id) {
      case 1: // Apfel mit Blatt.
        final korpus = Rect.fromCenter(center: center.translate(0, w * 0.08), width: w * 1.5, height: w * 1.4);
        canvas.drawOval(korpus, paint);
        if (!cut) {
          kontur.color = const Color(0xFF4E7B3A);
          canvas.drawLine(
            center.translate(0, -w * 0.55),
            center.translate(0, -w * 0.9),
            kontur,
          );
          final blatt =
              Paint()
                ..color = const Color(0xFF69A84F)
                ..style = PaintingStyle.fill;
          final blattPath =
              Path()
                ..moveTo(center.dx, center.dy - w * 0.8)
                ..quadraticBezierTo(
                  center.dx + w * 0.55,
                  center.dy - w * 1.1,
                  center.dx + w * 0.6,
                  center.dy - w * 0.65,
                )
                ..quadraticBezierTo(
                  center.dx + w * 0.3,
                  center.dy - w * 0.5,
                  center.dx,
                  center.dy - w * 0.8,
                )
                ..close();
          canvas.drawPath(blattPath, blatt);
          final glanz = Paint()..color = const Color(0x66FFFFFF);
          canvas.drawOval(
            Rect.fromCenter(center: center.translate(-w * 0.35, -w * 0.2), width: w * 0.35, height: w * 0.5),
            glanz,
          );
        }
      case 2: // Karotten-Bund: drei Rüben mit Grün.
        for (var i = -1; i <= 1; i++) {
          final x = center.dx + i * w * 0.42;
          final path =
              Path()
                ..moveTo(x, center.dy - w * 0.5)
                ..quadraticBezierTo(
                  x + w * 0.22,
                  center.dy + w * 0.4,
                  x,
                  center.dy + w * 0.85,
                )
                ..quadraticBezierTo(
                  x - w * 0.22,
                  center.dy + w * 0.4,
                  x,
                  center.dy - w * 0.5,
                )
                ..close();
          canvas.drawPath(path, paint);
        }
        if (!cut) {
          final gruen =
              Paint()
                ..color = const Color(0xFF69A84F)
                ..style = PaintingStyle.stroke
                ..strokeWidth = w * 0.16
                ..strokeCap = StrokeCap.round;
          for (var i = -1; i <= 1; i++) {
            final x = center.dx + i * w * 0.42;
            canvas.drawLine(
              Offset(x, center.dy - w * 0.5),
              Offset(x, center.dy - w * 0.95),
              gruen,
            );
          }
        }
      case 3: // Käse: Keil mit Löchern.
        final path =
            Path()
              ..moveTo(center.dx - w, center.dy + w * 0.6)
              ..lineTo(center.dx + w, center.dy + w * 0.1)
              ..lineTo(center.dx + w * 0.75, center.dy - w * 0.65)
              ..lineTo(center.dx - w, center.dy - w * 0.1)
              ..close();
        canvas.drawPath(path, paint);
        if (!cut) {
          final loch = Paint()..color = const Color(0x42000000);
          canvas.drawCircle(center.translate(-w * 0.3, w * 0.15), w * 0.16, loch);
          canvas.drawCircle(center.translate(w * 0.35, w * 0.05), w * 0.12, loch);
          canvas.drawCircle(center.translate(w * 0.1, -w * 0.3), w * 0.1, loch);
        }
      default: // Bonbon-Blume.
        for (var i = 0; i < 6; i++) {
          final angle = -math.pi / 2 + i * math.pi / 3;
          final blueten =
              Path()
                ..addOval(
                  Rect.fromCenter(
                    center: center.translate(math.cos(angle) * w * 0.52, math.sin(angle) * w * 0.52),
                    width: w * 0.62,
                    height: w * 0.62,
                  ),
                );
          canvas.drawPath(blueten, paint);
        }
        if (!cut) {
          final zentrum = Paint()..color = const Color(0xFFFFF1B8);
          canvas.drawCircle(center, w * 0.34, zentrum);
        }
    }
  }

  static void _stern(Canvas canvas, Offset center, double radius, Color farbe) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final angle = -math.pi / 2 + i * math.pi / 5;
      final r = i.isEven ? radius : radius * 0.45;
      final punkt = Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(punkt.dx, punkt.dy);
      } else {
        path.lineTo(punkt.dx, punkt.dy);
      }
    }
    path.close();
    canvas.drawPath(path.shift(center), Paint()..color = farbe);
  }

  @override
  bool shouldRepaint(_MarktStickerPainter oldDelegate) =>
      oldDelegate.spec != spec || oldDelegate.muted != muted;
}
