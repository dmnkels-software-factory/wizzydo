import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app_theme.dart';
import '../../runtime_env.dart';
import 'sticker_repository.dart';

/// Sticker-Kunst des Prototyps (AP5).
///
/// Die 5 Sticker sind „Die-Cut“-Aufkleber: dick weiße Kontur, weicher
/// Schatten, freundliches Emblem (Stern, Herz, Blume, Krone, Luftballon).
/// Diese Malerei ist die **Quelle der ausgelieferten Assets** (generiert via
/// `test/tool/generate_assets_test.dart` zu `assets/stickers/sticker_XX.png`,
/// 512 px). Im Betrieb zeigt [StickerPicture] das Asset; die Malerei dient
/// zusätzlich als deterministischer Test-Pfad (kein Asset-Decoding unter
/// Fake-Async) und Fallback, falls ein Asset fehlt. Mit [muted] wird dieselbe
/// Form als graue Silhouette gemalt – die Schicht unter den aufgedeckten
/// Streifen (Entwurf, Abschnitt 3).
class StickerArtPainter extends CustomPainter {
  const StickerArtPainter({required this.spec, this.muted = false});

  final StickerSpec spec;

  /// Graue Silhouette-Variante (unaufgedeckte Teile).
  final bool muted;

  /// Kantenlänge der Sticker-Assets in Pixeln (Entwurf Abschnitt 6).
  static const int assetSize = 512;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.shortestSide;
    if (w <= 0) return;
    final center = Offset(w / 2, w / 2);
    final radius = w * 0.4;

    // 1) Weiche Schatten-Schippe unten („klebt“ auf der Karte).
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, radius * 1.02),
        width: radius * 1.5,
        height: radius * 0.34,
      ),
      Paint()
        ..color = const Color(0x1F000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.03),
    );

    // 2) Weiße „Die-Cut“-Kontur: dieselben Formen etwas größer in Weiß …
    _paintEmblem(canvas, center, radius, spec.id, cut: true);
    // 3) … danach das farbige Emblem (im Test-Fall: Silhouette).
    _paintEmblem(canvas, center, radius, spec.id, cut: false, muted: muted);

    // 4) Funkelsterne obendrauf.
    final sparkle = muted ? const Color(0x59FFFFFF) : const Color(0xE6FFFFFF);
    _star(canvas, center.translate(-radius * 0.72, -radius * 0.62), radius * 0.13, sparkle);
    _star(canvas, center.translate(radius * 0.68, -radius * 0.5), radius * 0.1, sparkle);
  }

  static const _cutWhite = Color(0xFFFFFFFF);

  void _paintEmblem(
    Canvas canvas,
    Offset center,
    double radius,
    int id, {
    required bool cut,
    bool muted = false,
  }) {
    // Weiße Konturbreite relativ zur Emblem-Größe.
    final cutWidth = radius * 0.16;

    Color pick(Color color) => cut
        ? _cutWhite
        : (muted ? const Color(0xFFB9BFD9) : color);

    void shape(Path path, {Color? fill}) {
      final paint = Paint()..color = pick(fill ?? const Color(0xFFFFFFFF));
      if (cut) {
        canvas.drawPath(
          path,
          Paint()
            ..color = _cutWhite
            ..style = PaintingStyle.stroke
            ..strokeWidth = cutWidth * 2
            ..strokeJoin = StrokeJoin.round,
        );
      }
      canvas.drawPath(path, paint);
    }

    void ball(Offset c, double r, Color color) {
      if (cut) {
        canvas.drawCircle(c, r + cutWidth * 0.9, Paint()..color = _cutWhite);
      }
      canvas.drawCircle(c, r, Paint()..color = pick(color));
    }

    switch (id) {
      case 1:
        shape(_starPath(center, radius), fill: const Color(0xFFFFC53D));
        // Glanz.
        if (!cut) {
          canvas.drawOval(
            Rect.fromCenter(
              center: center.translate(-radius * 0.3, -radius * 0.34),
              width: radius * 0.5,
              height: radius * 0.22,
            ),
            Paint()..color = const Color(0x66FFFFFF),
          );
        }
      case 2:
        shape(_heartPath(center, radius * 1.02), fill: const Color(0xFFFF7A5C));
        if (!cut) {
          canvas.drawOval(
            Rect.fromCenter(
              center: center.translate(-radius * 0.36, -radius * 0.3),
              width: radius * 0.44,
              height: radius * 0.2,
            ),
            Paint()..color = const Color(0x59FFFFFF),
          );
        }
      case 3:
        for (var i = 0; i < 6; i++) {
          final angle = i * math.pi / 3;
          ball(
            center.translate(
              math.cos(angle) * radius * 0.52,
              math.sin(angle) * radius * 0.52,
            ),
            radius * 0.36,
            const Color(0xFF8A6CFF),
          );
        }
        ball(center, radius * 0.32, const Color(0xFFFFC53D));
      case 4:
        shape(_crownPath(center, radius * 0.92), fill: const Color(0xFFFFC53D));
        if (!cut && !muted) {
          for (final dx in <double>[-0.5, 0, 0.5]) {
            canvas.drawCircle(
              center.translate(radius * dx, radius * 0.22),
              radius * 0.11,
              Paint()..color = const Color(0xFFFF7A5C),
            );
          }
        }
      default:
        // Luftballon.
        shape(
          Path()
            ..addOval(
              Rect.fromCenter(
                center: center.translate(0, -radius * 0.18),
                width: radius * 1.3,
                height: radius * 1.5,
              ),
            ),
          fill: const Color(0xFF2FC4B2),
        );
        if (!cut) {
          canvas.drawOval(
            Rect.fromCenter(
              center: center.translate(-radius * 0.3, -radius * 0.5),
              width: radius * 0.26,
              height: radius * 0.4,
            ),
            Paint()..color = const Color(0x59FFFFFF),
          );
        }
        // Knoten + Schnur.
        if (cut) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: center.translate(0, radius * 0.62),
                width: radius * 0.28,
                height: radius * 0.2,
              ),
              Radius.circular(radius * 0.06),
            ),
            Paint()..color = _cutWhite,
          );
        } else {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: center.translate(0, radius * 0.62),
                width: radius * 0.22,
                height: radius * 0.14,
              ),
              Radius.circular(radius * 0.05),
            ),
            Paint()..color = const Color(0xFF1FA396),
          );
          canvas.drawPath(
            Path()
              ..moveTo(center.dx, center.dy + radius * 0.7)
              ..quadraticBezierTo(
                center.dx + radius * 0.36,
                center.dy + radius * 0.9,
                center.dx - radius * 0.06,
                center.dy + radius * 1.05,
              ),
            Paint()
              ..color = muted ? const Color(0xFF9AA0BF) : const Color(0xFF3A3357)
              ..style = PaintingStyle.stroke
              ..strokeWidth = radius * 0.06
              ..strokeCap = StrokeCap.round,
          );
        }
    }
  }

  static Path _starPath(Offset center, double radius) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final angle = -math.pi / 2 + i * math.pi / 5;
      final r = i.isEven ? radius : radius * 0.45;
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

  static Path _heartPath(Offset center, double radius) {
    return Path()
      ..moveTo(center.dx, center.dy + radius * 0.9)
      ..cubicTo(
        center.dx - radius * 1.35,
        center.dy - radius * 0.05,
        center.dx - radius * 0.6,
        center.dy - radius * 1.1,
        center.dx,
        center.dy - radius * 0.35,
      )
      ..cubicTo(
        center.dx + radius * 0.6,
        center.dy - radius * 1.1,
        center.dx + radius * 1.35,
        center.dy - radius * 0.05,
        center.dx,
        center.dy + radius * 0.9,
      )
      ..close();
  }

  static Path _crownPath(Offset center, double radius) {
    return Path()
      ..moveTo(center.dx - radius, center.dy + radius * 0.55)
      ..lineTo(center.dx - radius, center.dy - radius * 0.1)
      ..lineTo(center.dx - radius * 0.45, center.dy + radius * 0.15)
      ..lineTo(center.dx, center.dy - radius * 0.7)
      ..lineTo(center.dx + radius * 0.45, center.dy + radius * 0.15)
      ..lineTo(center.dx + radius, center.dy - radius * 0.1)
      ..lineTo(center.dx + radius, center.dy + radius * 0.55)
      ..close();
  }

  static void _star(Canvas canvas, Offset center, double radius, Color color) {
    canvas.drawPath(_starPath(center, radius), Paint()..color = color);
  }

  @override
  bool shouldRepaint(StickerArtPainter oldDelegate) =>
      oldDelegate.spec != spec || oldDelegate.muted != muted;
}

/// Zeigt einen Sticker mit Teil-Fortschritt (AP4/AP5, Anforderung 7):
/// Aufgedeckte vertikale Streifen in Farbe, der Rest als graue Silhouette,
/// dazwischen gestrichelte Trennlinien, damit die 3 Teile sichtbar bleiben
/// (Entwurf, Abschnitt 3: „3 vertikale Streifen desselben Quadrat-Assets“).
///
/// [parts] ist die Anzahl aufgedeckter Teile (0..3) – als `double` erlaubt,
/// damit das Belohnungs-Overlay das neue Teil einfliegen lassen kann.
class StickerReveal extends StatelessWidget {
  const StickerReveal({
    super.key,
    required this.sticker,
    required this.parts,
    this.size = 120,
    this.showDividers = true,
  }) : assert(parts >= 0 && parts <= 3, 'parts muss zwischen 0 und 3 liegen');

  final StickerSpec sticker;

  /// Aufgedeckte Teile: 0..3 (fließend für die Einflug-Animation).
  final double parts;

  /// Kantenlänge in dp.
  final double size;

  /// Ob die gestrichelten Teile-Trennlinien gemalt werden.
  final bool showDividers;

  @override
  Widget build(BuildContext context) {
    final fraction = (parts / 3).clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          StickerPicture(sticker: sticker, muted: true, size: size),
          ClipRect(
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: fraction,
              child: StickerPicture(sticker: sticker, size: size),
            ),
          ),
          if (showDividers)
            CustomPaint(
              size: Size.square(size),
              painter: const _StripeDividersPainter(),
            ),
        ],
      ),
    );
  }
}

/// Das Sticker-Asset (AP5). Im Betrieb wird das PNG geladen; in Tests und als
/// Fallback bei fehlendem Asset malt [StickerArtPainter] deterministisch
/// (Asset-Decoding läuft unter der Fake-Async-Umgebung von Widget-Tests nicht
/// an – die echten Assets prüft `test/assets_test.dart`).
class StickerPicture extends StatelessWidget {
  const StickerPicture({
    super.key,
    required this.sticker,
    this.size = 120,
    this.muted = false,
  });

  final StickerSpec sticker;

  /// Kantenlänge in dp.
  final double size;

  /// Graue Silhouette (unaufgedeckte Teile).
  final bool muted;

  /// Silhouette aus dem Farb-Asset rechnen: Helligkeit auf die „gesperrt“-
  /// Grautöne des Entwurfs heben (Farbe raus, leicht kühl-getönt).
  static const ColorFilter _silhouette = ColorFilter.matrix(<double>[
    0.55, 0.55, 0.55, 0, 0.36, //
    0.55, 0.55, 0.55, 0, 0.38, //
    0.55, 0.55, 0.55, 0, 0.46, //
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    if (isRunningInTest) {
      return CustomPaint(
        size: Size.square(size),
        painter: StickerArtPainter(spec: sticker, muted: muted),
      );
    }
    Widget image = Image.asset(
      sticker.asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      // Fallback, falls das Asset fehlt: weitergehend deterministisch malen.
      errorBuilder: (_, _, _) => CustomPaint(
        size: Size.square(size),
        painter: StickerArtPainter(spec: sticker, muted: muted),
      ),
    );
    if (muted) {
      image = ColorFiltered(colorFilter: _silhouette, child: image);
    }
    return image;
  }
}

/// Gestrichelte vertikale Trennlinien bei 1/3 und 2/3 der Breite.
class _StripeDividersPainter extends CustomPainter {
  const _StripeDividersPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xB3FFFFFF)
      ..strokeWidth = size.width * 0.02
      ..strokeCap = StrokeCap.round;
    const dash = 6.0;
    const gap = 5.0;
    for (final fraction in <double>[1 / 3, 2 / 3]) {
      final x = size.width * fraction;
      var y = size.height * 0.08;
      final max = size.height * 0.92;
      while (y < max) {
        canvas.drawLine(Offset(x, y), Offset(x, y + dash), paint);
        y += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_StripeDividersPainter oldDelegate) => false;
}

/// Kleiner Funkel-Stern (Deko für komplette Sticker und Feier-Ring).
class SparkleStar extends StatelessWidget {
  const SparkleStar({
    super.key,
    this.size = 14,
    this.color = AppColors.primary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SparkleStarPainter(color: color),
    );
  }
}

class _SparkleStarPainter extends CustomPainter {
  const _SparkleStarPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final r = i.isEven ? size.width / 2 : size.width * 0.18;
      final point = Offset(
        size.width / 2 + math.cos(angle) * r,
        size.width / 2 + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SparkleStarPainter oldDelegate) => color != oldDelegate.color;
}
