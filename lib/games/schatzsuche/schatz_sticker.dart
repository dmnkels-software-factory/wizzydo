import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app_theme.dart';

/// Ein Schatz-Sticker-Motiv der Zahlen-Schatzsuche (N10-4).
///
/// Vier Motive, ein Motiv je abgeschlossener Runde (max. 4). Die Optik
/// folgt dem bestehenden „Die-Cut“-Sticker-Look des Stickerbuchs (dicke
/// weiße Kontur, weicher Schatten, Candy-Farben); die Motive sind bewusst
/// so gewählt, dass sie zu beiden Sammelwelten der Zielgruppe passen
/// (Juwelen/Krone wie Abenteuer-Relikte – die konkreten Welten-Motive der
/// Sammelwelten bleiben dem bestehenden Buch erhalten).
class SchatzStickerSpec {
  const SchatzStickerSpec({
    required this.id,
    required this.name,
    required this.farbe,
  });

  /// Nummer des Motivs: 1..4.
  final int id;

  /// Freundlicher Name (Anzeige der Freischaltung).
  final String name;

  /// Emblem-Farbe.
  final Color farbe;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is SchatzStickerSpec && other.id == id;

  @override
  int get hashCode => id;

  @override
  String toString() => 'SchatzStickerSpec($id: $name)';
}

/// Katalog der vier Schatz-Sticker (N10-4).
class SchatzStickerKatalog {
  SchatzStickerKatalog._();

  /// Anzahl der Motive – identisch zu `ProgressState.schatzStickerCount`.
  static const int anzahl = 4;

  static const List<SchatzStickerSpec> alle = <SchatzStickerSpec>[
    SchatzStickerSpec(id: 1, name: 'Funkel-Juwel', farbe: Color(0xFF8A6CFF)),
    SchatzStickerSpec(id: 2, name: 'Sternen-Krone', farbe: Color(0xFFFFC53D)),
    SchatzStickerSpec(id: 3, name: 'Schatzkarte', farbe: Color(0xFF2FC4B2)),
    SchatzStickerSpec(id: 4, name: 'Zauberschlüssel', farbe: Color(0xFFFF7A5C)),
  ];

  /// Motiv an Position [index] (0-basiert, wie der Freischalt-Zähler).
  static SchatzStickerSpec fuerIndex(int index) {
    RangeError.checkValueInInterval(index, 0, anzahl - 1, 'index');
    return alle[index];
  }
}

/// Malerei eines Schatz-Stickers im Stil des Stickerbuchs: weiße Kontur,
/// farbiges Emblem, Funkelsterne. Wird zur Laufzeit gemalt (kein Asset,
/// kein APK-Zuwachs) und ist damit auch unter Fake-Async deterministisch.
class SchatzStickerBild extends StatelessWidget {
  const SchatzStickerBild({
    super.key,
    required this.spec,
    this.size = 140,
    this.muted = false,
  });

  final SchatzStickerSpec spec;

  /// Kantenlänge in dp.
  final double size;

  /// Graue Silhouette (noch nicht freigeschaltete Motive).
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _SchatzStickerPainter(spec, muted));
  }
}

class _SchatzStickerPainter extends CustomPainter {
  const _SchatzStickerPainter(this.spec, this.muted);

  final SchatzStickerSpec spec;
  final bool muted;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.shortestSide;
    if (w <= 0) return;
    final center = Offset(w / 2, w / 2);
    final radius = w * 0.38;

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

    // Weiße „Die-Cut“-Kontur, dann das farbige Emblem.
    _emblem(canvas, center, radius, cut: true);
    _emblem(canvas, center, radius, cut: false);

    // Funkelsterne.
    final funkeln = muted ? const Color(0x59FFFFFF) : const Color(0xE6FFFFFF);
    _stern(canvas, center.translate(-radius * 0.7, -radius * 0.66), radius * 0.14, funkeln);
    _stern(canvas, center.translate(radius * 0.66, -radius * 0.5), radius * 0.1, funkeln);
  }

  void _emblem(Canvas canvas, Offset center, double radius, {required bool cut}) {
    final farbe =
        cut
            ? const Color(0xFFFFFFFF)
            : muted
            ? const Color(0xFFB9BFD9)
            : spec.farbe;
    final paint =
        Paint()
          ..color = farbe
          ..style = PaintingStyle.fill;
    final kontur =
        Paint()
          ..color = farbe
          ..style = PaintingStyle.stroke
          ..strokeWidth = radius * 0.1
          ..strokeJoin = StrokeJoin.round;
    final w = radius * (cut ? 1.16 : 1);

    switch (spec.id) {
      case 1: // Juwel: Facetten-Raute.
        final path = Path()
          ..moveTo(center.dx, center.dy - w)
          ..lineTo(center.dx + w * 0.85, center.dy - w * 0.25)
          ..lineTo(center.dx, center.dy + w)
          ..lineTo(center.dx - w * 0.85, center.dy - w * 0.25)
          ..close();
        canvas.drawPath(path, paint);
        if (!cut) {
          final glanz = Paint()..color = const Color(0x66FFFFFF);
          canvas.drawPath(
            Path()
              ..moveTo(center.dx, center.dy - w * 0.9)
              ..lineTo(center.dx + w * 0.5, center.dy - w * 0.2)
              ..lineTo(center.dx, center.dy + w * 0.2)
              ..close(),
            glanz,
          );
        }
      case 2: // Krone.
        final path = Path()
          ..moveTo(center.dx - w, center.dy + w * 0.7)
          ..lineTo(center.dx - w, center.dy - w * 0.4)
          ..lineTo(center.dx - w * 0.45, center.dy + w * 0.05)
          ..lineTo(center.dx, center.dy - w * 0.85)
          ..lineTo(center.dx + w * 0.45, center.dy + w * 0.05)
          ..lineTo(center.dx + w, center.dy - w * 0.4)
          ..lineTo(center.dx + w, center.dy + w * 0.7)
          ..close();
        canvas.drawPath(path, paint);
      case 3: // Schatzkarte: Rolle mit X.
        final rect = Rect.fromCenter(center: center, width: w * 1.6, height: w * 1.25);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(w * 0.18)),
          paint,
        );
        if (!cut) {
          final kreuz =
              Paint()
                ..color = const Color(0xFF3F2A10)
                ..style = PaintingStyle.stroke
                ..strokeWidth = w * 0.14
                ..strokeCap = StrokeCap.round;
          canvas.drawLine(
            center.translate(-w * 0.3, -w * 0.3),
            center.translate(w * 0.3, w * 0.3),
            kreuz,
          );
          canvas.drawLine(
            center.translate(w * 0.3, -w * 0.3),
            center.translate(-w * 0.3, w * 0.3),
            kreuz,
          );
        }
      default: // Zauberschlüssel.
        final ring =
            Rect.fromCenter(center: center.translate(0, -w * 0.45), width: w * 0.9, height: w * 0.9);
        canvas.drawOval(ring, kontur);
        final schaft =
            Paint()
              ..color = farbe
              ..style = PaintingStyle.stroke
              ..strokeWidth = w * 0.26
              ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          center.translate(0, 0),
          center.translate(0, w * 0.85),
          schaft,
        );
        canvas.drawLine(
          center.translate(0, w * 0.55),
          center.translate(w * 0.4, w * 0.55),
          schaft,
        );
        canvas.drawLine(
          center.translate(0, w * 0.85),
          center.translate(w * 0.35, w * 0.85),
          schaft,
        );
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
  bool shouldRepaint(_SchatzStickerPainter oldDelegate) =>
      oldDelegate.spec != spec || oldDelegate.muted != muted;
}

/// Hintergrundfarbe der Schatzsuche (Nacht-Violett, Entwurf Abschnitt 5).
abstract final class SchatzFarben {
  static const Color nacht = Color(0xFF5B3FA8);
  static const Color nachtDunkel = Color(0xFF3A2A73);
  static const Color pfad = Color(0xFFE9D8A6);
  static const Color holz = Color(0xFF8A5A2B);
  static const Color holzDunkel = Color(0xFF6B4420);
  static const Color gold = AppColors.primary;
  static const Color fackel = Color(0xFFFFB03A);
}
