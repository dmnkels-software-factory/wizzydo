import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'puzzle_repository.dart';

/// Malbare Szenen der 15 Puzzle-Motive (AP5) – seit Issue #44 nur noch
/// **Not-Fallback**.
///
/// Die ausgelieferten Assets `assets/motives/motive_XX.png` sind die vom
/// Owner freigegebenen Bilder (bytegleich übernommen, 1024 px); sie werden
/// nicht mehr aus dieser Malerei gerastert, und der Test-Modus lädt die echten
/// PNGs ([MotiveAssets]). Die Malerei bleibt für zwei Fälle:
///
/// * Fallback, wenn ein Motiv-Asset nicht ladbar ist (`PuzzleGame.loadPuzzle`
///   fängt den Fehler und malt die Szene stattdessen – das Spiel bleibt
///   spielbar), und
/// * Platzhalter der Teile, bevor das erste Motiv geladen ist.
///
/// Stil: „Candy“-Flachgrafik (Entwurf Abschnitt 5) – klare Farben, runde
/// Formen, weiche Schatten. Jede Szene hat ein großes, mittiges Hauptmotiv,
/// damit alle 9 Puzzle-Teile unterscheidbar bleiben (Spezifikation, Annahme
/// zu Rasterpuzzles). Alles lizenzneutral aus Grundformen gemalt.
class MotiveArt {
  MotiveArt._();

  /// Kantenlänge der Motiv-Assets in Pixeln (Entwurf Abschnitt 6: Anzeige im
  /// Brett maximal 400 dp – 1024 px deckt das auch auf 3×-Displays ab).
  static const int size = 1024;

  /// Rastert die Szene zu [spec] in ein `ui.Image` (1024 × 1024).
  static Future<ui.Image> paint(PuzzleSpec spec) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
    );
    paintScene(canvas, spec);
    final picture = recorder.endRecording();
    return picture.toImage(size, size);
  }

  /// Malt die komplette Szene zu [spec] auf [canvas] (0/0 bis size/size).
  static void paintScene(Canvas canvas, PuzzleSpec spec) {
    switch (spec.id) {
      case 1:
        _rainbow(canvas);
      case 2:
        _rocket(canvas);
      case 3:
        _submarine(canvas);
      case 4:
        _balloonScene(canvas);
      case 5:
        _castle(canvas);
      case 6:
        _fox(canvas);
      case 7:
        _dino(canvas);
      case 8:
        _sailboat(canvas);
      case 9:
        _butterfly(canvas);
      case 10:
        _bus(canvas);
      case 11:
        _appleTree(canvas);
      case 12:
        _whale(canvas);
      case 13:
        _iceCream(canvas);
      case 14:
        _mushroomHouse(canvas);
      default:
        _moon(canvas);
    }
  }

  // ------------------------------------------------------------------
  // Bausteine (für alle Szenen)
  // ------------------------------------------------------------------

  static double get s => size.toDouble();

  static void _sky(Canvas c, Color top, Color bottom) {
    c.drawRect(
      Rect.fromLTWH(0, 0, s, s),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, 0),
          Offset(0, s),
          <Color>[top, bottom],
        ),
    );
  }

  static void _sun(Canvas c, Offset center, double radius, {Color? color}) {
    final paint = Paint()..color = color ?? const Color(0xFFFFC53D);
    c.drawCircle(center, radius, Paint()..color = const Color(0x33FFC53D));
    c.drawCircle(center, radius, paint);
    // Strahlen als dicke, runde Linien.
    final ray = Paint()
      ..color = color ?? const Color(0xFFFFC53D)
      ..strokeWidth = radius * 0.26
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      final inner = radius * 1.35;
      final outer = radius * (i.isEven ? 1.8 : 1.6);
      c.drawLine(
        Offset(
          center.dx + math.cos(angle) * inner,
          center.dy + math.sin(angle) * inner,
        ),
        Offset(
          center.dx + math.cos(angle) * outer,
          center.dy + math.sin(angle) * outer,
        ),
        ray,
      );
    }
  }

  static void _cloud(Canvas c, Offset center, double radius, {Color? color}) {
    final paint = Paint()..color = color ?? const Color(0xFFFFFFFF);
    c.drawCircle(center.translate(0, radius * 0.28), radius * 0.85, paint);
    c.drawCircle(center.translate(radius * 0.85, radius * 0.42), radius * 0.62,
        paint);
    c.drawCircle(center.translate(-radius * 0.85, radius * 0.42), radius * 0.58,
        paint);
    c.drawCircle(center.translate(0, -radius * 0.32), radius * 0.78, paint);
    c.drawCircle(center.translate(radius * 0.55, -radius * 0.05), radius * 0.6,
        paint);
  }

  static void _ground(Canvas c, Color color, {double top = 0.66}) {
    final path = Path()
      ..moveTo(0, s * top)
      ..quadraticBezierTo(s * 0.5, s * (top - 0.05), s, s * top)
      ..lineTo(s, s)
      ..lineTo(0, s)
      ..close();
    c.drawPath(path, Paint()..color = color);
  }

  static void _hills(Canvas c, List<({double cx, double cy, double r, Color color})> hills) {
    for (final h in hills) {
      final path = Path()
        ..moveTo(s * h.cx - s * h.r, s)
        ..quadraticBezierTo(s * h.cx, s * h.cy - s * h.r, s * h.cx + s * h.r, s)
        ..close();
      c.drawPath(path, Paint()..color = h.color);
    }
  }

  /// Weicher Schatten-Schippe unter einem Hauptmotiv.
  static void _shadow(Canvas c, Offset center, double rx, double ry) {
    c.drawOval(
      Rect.fromCenter(center: center, width: rx * 2, height: ry * 2),
      Paint()
        ..color = const Color(0x24000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
  }

  static void _sparkles(
    Canvas c,
    int seed, {
    int count = 22,
    double minR = 6,
    double maxR = 14,
    Rect? area,
    List<Color>? colors,
    bool starsOnly = false,
  }) {
    final rng = math.Random(seed * 7919 + 13);
    final rect = area ?? Rect.fromLTWH(0, 0, s, s);
    final palette = colors ??
        const <Color>[
          Color(0xFFFFC53D),
          Color(0xFFFF7A5C),
          Color(0xFF2FC4B2),
          Color(0xFF8A6CFF),
          Color(0xFF4CC15B),
        ];
    for (var i = 0; i < count; i++) {
      final center = Offset(
        rect.left + rng.nextDouble() * rect.width,
        rect.top + rng.nextDouble() * rect.height,
      );
      final r = minR + rng.nextDouble() * (maxR - minR);
      final paint = Paint()..color = palette[i % palette.length];
      if (i.isEven || starsOnly) {
        c.drawPath(_starPath(center, r * 1.7, points: 5), paint);
      } else {
        c.drawCircle(center, r * 0.55, paint);
      }
    }
  }

  static Path _starPath(Offset center, double radius, {int points = 5}) {
    final path = Path();
    final step = math.pi / points;
    for (var i = 0; i < points * 2; i++) {
      final angle = -math.pi / 2 + i * step;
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

  static void _star(Canvas c, Offset center, double radius, Color color) {
    c.drawPath(_starPath(center, radius), Paint()..color = color);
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

  /// Runder Bauch/Kopf mit Bauch-Layer – der typische Candy-Look.
  static void _blob(Canvas c, Rect rect, Color color, {Color? bellyColor}) {
    c.drawOval(rect, Paint()..color = color);
    if (bellyColor != null) {
      c.drawOval(
        Rect.fromCenter(
          center: rect.center.translate(0, rect.height * 0.16),
          width: rect.width * 0.55,
          height: rect.height * 0.55,
        ),
        Paint()..color = bellyColor,
      );
    }
  }

  /// Freundliches Auge (weiß, Pupille, Glanz).
  static void _eye(Canvas c, Offset center, double radius, {bool open = true}) {
    if (!open) {
      c.drawLine(
        center.translate(-radius, 0),
        center.translate(radius, 0),
        Paint()
          ..color = const Color(0xFF3A3357)
          ..strokeWidth = radius * 0.5
          ..strokeCap = StrokeCap.round,
      );
      return;
    }
    c.drawCircle(center, radius, Paint()..color = const Color(0xFFFFFFFF));
    c.drawCircle(
      center.translate(radius * 0.12, radius * 0.1),
      radius * 0.52,
      Paint()..color = const Color(0xFF3A3357),
    );
    c.drawCircle(
      center.translate(-radius * 0.18, -radius * 0.2),
      radius * 0.16,
      Paint()..color = const Color(0xFFFFFFFF),
    );
  }

  static void _smile(Canvas c, Offset center, double radius, {Color? color}) {
    c.drawArc(
      Rect.fromCenter(center: center, width: radius * 2, height: radius * 1.5),
      0,
      math.pi,
      false,
      Paint()
        ..color = color ?? const Color(0xFF3A3357)
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.32
        ..strokeCap = StrokeCap.round,
    );
  }

  /// Kleiner Vogel „m“ in der Ferne.
  static void _bird(Canvas c, Offset center, double radius, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.34
      ..strokeCap = StrokeCap.round;
    c.drawArc(
      Rect.fromCenter(center: center.translate(-radius * 0.55, 0),
          width: radius * 1.3, height: radius * 1.1),
      math.pi,
      math.pi * 0.85,
      false,
      paint,
    );
    c.drawArc(
      Rect.fromCenter(center: center.translate(radius * 0.55, 0),
          width: radius * 1.3, height: radius * 1.1),
      math.pi * 0.15,
      math.pi * 0.85,
      false,
      paint,
    );
  }

  // ------------------------------------------------------------------
  // Die 15 Szenen
  // ------------------------------------------------------------------

  /// 1 – Regenbogen mit Sonne und Wolken.
  static void _rainbow(Canvas c) {
    _sky(c, const Color(0xFF79C4F5), const Color(0xFFE9F7FF));
    _sun(c, Offset(s * 0.16, s * 0.16), s * 0.06);
    const colors = <Color>[
      Color(0xFFFF7A5C),
      Color(0xFFFFC53D),
      Color(0xFF4CC15B),
      Color(0xFF2FC4B2),
      Color(0xFF8A6CFF),
    ];
    // Bogen so gewählt, dass er mit Rand (inkl. Strichbreite) ins Bild passt
    // und seine Enden auf den Wolken aufliegen.
    final center = Offset(s * 0.5, s * 0.82);
    for (var i = 0; i < colors.length; i++) {
      final diameter = s * (0.94 - i * 0.09);
      c.drawArc(
        Rect.fromCenter(center: center, width: diameter, height: diameter),
        math.pi,
        math.pi,
        false,
        Paint()
          ..color = colors[i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.05,
      );
    }
    _ground(c, const Color(0xFF7ED67E), top: 0.86);
    // Wolken über den Bogen-Enden (verdecken sie sauber).
    _cloud(c, Offset(s * 0.19, s * 0.8), s * 0.09);
    _cloud(c, Offset(s * 0.81, s * 0.8), s * 0.09);
    _sparkles(
      c,
      1,
      count: 12,
      starsOnly: true,
      area: Rect.fromLTWH(s * 0.08, s * 0.08, s * 0.84, s * 0.36),
    );
  }

  /// 2 – Rakete im Sternenhimmel.
  static void _rocket(Canvas c) {
    _sky(c, const Color(0xFF2B2460), const Color(0xFF6C5CE7));
    _sparkles(
      c,
      2,
      count: 30,
      minR: 4,
      maxR: 9,
      colors: const <Color>[Color(0xFFFFFFFF), Color(0xFFFFC53D), Color(0xFF9AD0FF)],
    );
    // Kleiner Planet mit Ring.
    c.drawCircle(Offset(s * 0.82, s * 0.2), s * 0.075, Paint()..color = const Color(0xFFFF9A6C));
    c.drawOval(
      Rect.fromCenter(center: Offset(s * 0.82, s * 0.2), width: s * 0.26, height: s * 0.07),
      Paint()
        ..color = const Color(0xFFE9F7FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.012,
    );
    // Rakete.
    final cx = s * 0.46;
    // Flammenglut.
    c.drawPath(
      Path()
        ..moveTo(cx - s * 0.05, s * 0.72)
        ..quadraticBezierTo(cx, s * 0.9, cx + s * 0.05, s * 0.72)
        ..close(),
      Paint()..color = const Color(0xFFFFC53D),
    );
    c.drawPath(
      Path()
        ..moveTo(cx - s * 0.026, s * 0.72)
        ..quadraticBezierTo(cx, s * 0.84, cx + s * 0.026, s * 0.72)
        ..close(),
      Paint()..color = const Color(0xFFFF7A5C),
    );
    // Rumpf.
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, s * 0.55), width: s * 0.2, height: s * 0.42),
        Radius.circular(s * 0.1),
      ),
      Paint()..color = const Color(0xFFE9F7FF),
    );
    // Spitze.
    c.drawPath(
      Path()
        ..moveTo(cx - s * 0.095, s * 0.4)
        ..quadraticBezierTo(cx, s * 0.24, cx + s * 0.095, s * 0.4)
        ..close(),
      Paint()..color = const Color(0xFFFF7A5C),
    );
    // Fenster.
    c.drawCircle(
      Offset(cx, s * 0.48),
      s * 0.055,
      Paint()..color = const Color(0xFF2FC4B2),
    );
    c.drawCircle(
      Offset(cx, s * 0.48),
      s * 0.055,
      Paint()
        ..color = const Color(0xFF3A3357)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.012,
    );
    // Seitliche Flossen.
    c.drawPath(
      Path()
        ..moveTo(cx - s * 0.098, s * 0.6)
        ..lineTo(cx - s * 0.2, s * 0.74)
        ..lineTo(cx - s * 0.098, s * 0.7)
        ..close(),
      Paint()..color = const Color(0xFFFF7A5C),
    );
    c.drawPath(
      Path()
        ..moveTo(cx + s * 0.098, s * 0.6)
        ..lineTo(cx + s * 0.2, s * 0.74)
        ..lineTo(cx + s * 0.098, s * 0.7)
        ..close(),
      Paint()..color = const Color(0xFFFF7A5C),
    );
    _star(c, Offset(s * 0.2, s * 0.42), s * 0.045, const Color(0xFFFFC53D));
    _star(c, Offset(s * 0.76, s * 0.46), s * 0.032, const Color(0xFFFFC53D));
  }

  /// 3 – U-Boot mit Fischen und Blasen.
  static void _submarine(Canvas c) {
    _sky(c, const Color(0xFF2FC4B2), const Color(0xFF0E7FA8));
    final rng = math.Random(33);
    for (var i = 0; i < 26; i++) {
      c.drawCircle(
        Offset(rng.nextDouble() * s, rng.nextDouble() * s),
        3 + rng.nextDouble() * 7,
        Paint()..color = const Color(0x2EFFFFFF),
      );
    }
    _ground(c, const Color(0xFFFFD479), top: 0.9);
    _shadow(c, Offset(s * 0.5, s * 0.88), s * 0.3, s * 0.035);
    // Seetang.
    for (final fx in <double>[0.12, 0.88]) {
      final path = Path()
        ..moveTo(s * fx, s * 0.92)
        ..quadraticBezierTo(s * fx - s * 0.04, s * 0.82, s * fx + s * 0.03, s * 0.76);
      c.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF4CC15B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.02
          ..strokeCap = StrokeCap.round,
      );
    }
    // Periskop.
    c.drawLine(
      Offset(s * 0.42, s * 0.5),
      Offset(s * 0.42, s * 0.34),
      Paint()
        ..color = const Color(0xFFFFC53D)
        ..strokeWidth = s * 0.026
        ..strokeCap = StrokeCap.round,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.455, s * 0.33), width: s * 0.07, height: s * 0.04),
        Radius.circular(s * 0.015),
      ),
      Paint()..color = const Color(0xFFFFC53D),
    );
    // Rumpf.
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.5, s * 0.6), width: s * 0.56, height: s * 0.26),
        Radius.circular(s * 0.13),
      ),
      Paint()..color = const Color(0xFFFFC53D),
    );
    // Turm.
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.44, s * 0.46), width: s * 0.16, height: s * 0.12),
        Radius.circular(s * 0.05),
      ),
      Paint()..color = const Color(0xFFFF9A3D),
    );
    // Bullaugen.
    for (final dx in <double>[0.36, 0.5, 0.64]) {
      c.drawCircle(Offset(s * dx, s * 0.6), s * 0.042, Paint()..color = const Color(0xFFE9F7FF));
      c.drawCircle(
        Offset(s * dx, s * 0.6),
        s * 0.042,
        Paint()
          ..color = const Color(0xFF3A3357)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.008,
      );
    }
    // Propeller.
    c.drawCircle(Offset(s * 0.79, s * 0.6), s * 0.05, Paint()..color = const Color(0xFFFF7A5C));
    c.drawOval(
      Rect.fromCenter(center: Offset(s * 0.83, s * 0.555), width: s * 0.05, height: s * 0.09),
      Paint()..color = const Color(0xFFFF9A3D),
    );
    c.drawOval(
      Rect.fromCenter(center: Offset(s * 0.83, s * 0.645), width: s * 0.05, height: s * 0.09),
      Paint()..color = const Color(0xFFFF9A3D),
    );
    // Fisch.
    _fish(c, Offset(s * 0.19, s * 0.28), s * 0.05, const Color(0xFFFF7A5C));
    _fish(c, Offset(s * 0.8, s * 0.22), s * 0.038, const Color(0xFF8A6CFF));
    // Blasen.
    for (final b in <(double, double, double)>[(0.3, 0.36, 0.018), (0.33, 0.28, 0.012), (0.27, 0.2, 0.01)]) {
      c.drawCircle(
        Offset(s * b.$1, s * b.$2),
        s * b.$3,
        Paint()
          ..color = const Color(0x66E9F7FF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
  }

  static void _fish(Canvas c, Offset center, double r, Color color) {
    c.drawOval(
      Rect.fromCenter(center: center, width: r * 2.2, height: r * 1.5),
      Paint()..color = color,
    );
    c.drawPath(
      Path()
        ..moveTo(center.dx - r * 1.05, center.dy)
        ..lineTo(center.dx - r * 1.9, center.dy - r * 0.7)
        ..lineTo(center.dx - r * 1.9, center.dy + r * 0.7)
        ..close(),
      Paint()..color = color,
    );
    _eye(c, center.translate(r * 0.55, -r * 0.15), r * 0.22);
  }

  /// 4 – Heißluftballon über Hügeln.
  static void _balloonScene(Canvas c) => _balloon(c);

  static void _balloon(Canvas c) {
    _sky(c, const Color(0xFF9AD8FF), const Color(0xFFFFF3D6));
    _sun(c, Offset(s * 0.85, s * 0.13), s * 0.05, color: const Color(0xFFFF9A3D));
    _hills(c, [
      (cx: 0.2, cy: 0.95, r: 0.35, color: Color(0xFF7ED67E)),
      (cx: 0.8, cy: 0.98, r: 0.4, color: Color(0xFF5BC85B)),
    ]);
    _cloud(c, Offset(s * 0.14, s * 0.24), s * 0.06);
    _shadow(c, Offset(s * 0.5, s * 0.93), s * 0.12, s * 0.025);
    final cx = s * 0.5;
    // Ballon-Hülle mit vertikalen Streifen.
    const stripes = <Color>[
      Color(0xFFFF7A5C),
      Color(0xFFFFC53D),
      Color(0xFFFF7A5C),
      Color(0xFFFFC53D),
    ];
    c.save();
    c.clipPath(
      Path()
        ..moveTo(cx - s * 0.3, s * 0.44)
        ..quadraticBezierTo(cx - s * 0.3, s * 0.08, cx, s * 0.08)
        ..quadraticBezierTo(cx + s * 0.3, s * 0.08, cx + s * 0.3, s * 0.44)
        ..quadraticBezierTo(cx + s * 0.08, s * 0.5, cx, s * 0.56)
        ..quadraticBezierTo(cx - s * 0.08, s * 0.5, cx - s * 0.3, s * 0.44)
        ..close(),
    );
    for (var i = 0; i < stripes.length; i++) {
      c.drawRect(
        Rect.fromLTWH(cx - s * 0.3 + i * s * 0.15, 0, s * 0.15, s),
        Paint()..color = stripes[i],
      );
    }
    c.restore();
    // Seile + Korb.
    c.drawLine(
      Offset(cx - s * 0.11, s * 0.52),
      Offset(cx - s * 0.07, s * 0.66),
      Paint()
        ..color = const Color(0xFF3A3357)
        ..strokeWidth = s * 0.008,
    );
    c.drawLine(
      Offset(cx + s * 0.11, s * 0.52),
      Offset(cx + s * 0.07, s * 0.66),
      Paint()
        ..color = const Color(0xFF3A3357)
        ..strokeWidth = s * 0.008,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, s * 0.71), width: s * 0.18, height: s * 0.12),
        Radius.circular(s * 0.025),
      ),
      Paint()..color = const Color(0xFFB4713E),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, s * 0.71), width: s * 0.2, height: s * 0.035),
        Radius.circular(s * 0.012),
      ),
      Paint()..color = const Color(0xFF8A5A32),
    );
    _bird(c, Offset(s * 0.22, s * 0.36), s * 0.03, const Color(0xFF3A3357));
    _bird(c, Offset(s * 0.78, s * 0.42), s * 0.024, const Color(0xFF3A3357));
    _sparkles(c, 4, count: 14, minR: 4, maxR: 8);
  }

  /// 5 – Märchenburg mit Fahnen.
  static void _castle(Canvas c) {
    _sky(c, const Color(0xFFC7B6FF), const Color(0xFFFFE7F0));
    _cloud(c, Offset(s * 0.18, s * 0.16), s * 0.07);
    _cloud(c, Offset(s * 0.84, s * 0.24), s * 0.055);
    _sun(c, Offset(s * 0.87, s * 0.13), s * 0.04, color: const Color(0xFFFFD479));
    _hills(c, [
      (cx: 0.5, cy: 1.02, r: 0.55, color: Color(0xFF7ED67E)),
      (cx: 0.05, cy: 0.98, r: 0.3, color: Color(0xFF5BC85B)),
      (cx: 0.95, cy: 1.0, r: 0.32, color: Color(0xFF5BC85B)),
    ]);
    _shadow(c, Offset(s * 0.5, s * 0.9), s * 0.34, s * 0.03);
    const wall = Color(0xFFE9F7FF);
    const roof = Color(0xFFFF7A5C);
    // Seitentürme.
    for (final dx in <double>[0.16, 0.84]) {
      c.drawRect(
        Rect.fromCenter(center: Offset(s * dx, s * 0.66), width: s * 0.2, height: s * 0.46),
        Paint()..color = wall,
      );
      c.drawPath(
        Path()
          ..moveTo(s * dx - s * 0.13, s * 0.44)
          ..lineTo(s * dx, s * 0.26)
          ..lineTo(s * dx + s * 0.13, s * 0.44)
          ..close(),
        Paint()..color = roof,
      );
      _flag(c, Offset(s * dx, s * 0.25), s * 0.07, const Color(0xFFFFC53D));
    }
    // Mittelturm.
    c.drawRect(
      Rect.fromCenter(center: Offset(s * 0.5, s * 0.58), width: s * 0.34, height: s * 0.58),
      Paint()..color = wall,
    );
    c.drawPath(
      Path()
        ..moveTo(s * 0.5 - s * 0.22, s * 0.3)
        ..lineTo(s * 0.5, s * 0.12)
        ..lineTo(s * 0.5 + s * 0.22, s * 0.3)
        ..close(),
      Paint()..color = roof,
    );
    _flag(c, Offset(s * 0.5, s * 0.11), s * 0.055, const Color(0xFF2FC4B2));
    // Tor.
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.5, s * 0.78), width: s * 0.13, height: s * 0.24),
        Radius.circular(s * 0.06),
      ),
      Paint()..color = const Color(0xFF8A5A32),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.5, s * 0.78), width: s * 0.11, height: s * 0.2),
        Radius.circular(s * 0.05),
      ),
      Paint()..color = const Color(0xFF6E4525),
    );
    // Fenster.
    for (final w in <(double, double)>[(0.16, 0.56), (0.84, 0.56), (0.5, 0.42)]) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(s * w.$1, s * w.$2), width: s * 0.05, height: s * 0.08),
          Radius.circular(s * 0.025),
        ),
        Paint()..color = const Color(0xFF2FC4B2),
      );
    }
    _sparkles(c, 5, count: 12, minR: 5, maxR: 9);
  }

  static void _flag(Canvas c, Offset top, double w, Color color) {
    c.drawLine(
      top,
      top.translate(0, -w * 1.6),
      Paint()
        ..color = const Color(0xFF3A3357)
        ..strokeWidth = s * 0.008,
    );
    c.drawPath(
      Path()
        ..moveTo(top.dx, top.dy - w * 1.6)
        ..lineTo(top.dx + w, top.dy - w * 1.3)
        ..lineTo(top.dx, top.dy - w)
        ..close(),
      Paint()..color = color,
    );
  }

  /// 6 – Freundlicher Fuchs auf der Wiese.
  static void _fox(Canvas c) {
    _sky(c, const Color(0xFF9AD8FF), const Color(0xFFFFF3D6));
    _sun(c, Offset(s * 0.86, s * 0.14), s * 0.05);
    _cloud(c, Offset(s * 0.16, s * 0.16), s * 0.06);
    _ground(c, const Color(0xFF7ED67E), top: 0.62);
    _shadow(c, Offset(s * 0.5, s * 0.9), s * 0.3, s * 0.035);
    const orange = Color(0xFFFF7A5C);
    const cream = Color(0xFFFFF3D6);
    // Schwanz.
    c.drawOval(
      Rect.fromCenter(center: Offset(s * 0.73, s * 0.76), width: s * 0.28, height: s * 0.17),
      Paint()..color = orange,
    );
    c.drawCircle(Offset(s * 0.86, s * 0.72), s * 0.075, Paint()..color = cream);
    // Körper.
    c.drawOval(
      Rect.fromCenter(center: Offset(s * 0.44, s * 0.74), width: s * 0.42, height: s * 0.3),
      Paint()..color = orange,
    );
    // Beine.
    for (final lx in <double>[0.34, 0.54]) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(s * lx, s * 0.9), width: s * 0.07, height: s * 0.16),
          Radius.circular(s * 0.03),
        ),
        Paint()..color = orange,
      );
    }
    // Kopf.
    c.drawOval(
      Rect.fromCenter(center: Offset(s * 0.32, s * 0.48), width: s * 0.34, height: s * 0.3),
      Paint()..color = orange,
    );
    // Ohren.
    c.drawPath(
      Path()
        ..moveTo(s * 0.2, s * 0.4)
        ..lineTo(s * 0.15, s * 0.26)
        ..lineTo(s * 0.28, s * 0.35)
        ..close(),
      Paint()..color = orange,
    );
    c.drawPath(
      Path()
        ..moveTo(s * 0.44, s * 0.4)
        ..lineTo(s * 0.49, s * 0.26)
        ..lineTo(s * 0.36, s * 0.35)
        ..close(),
      Paint()..color = orange,
    );
    // Schnauze.
    c.drawOval(
      Rect.fromCenter(center: Offset(s * 0.32, s * 0.55), width: s * 0.2, height: s * 0.14),
      Paint()..color = cream,
    );
    c.drawCircle(Offset(s * 0.32, s * 0.5), s * 0.024, Paint()..color = const Color(0xFF3A3357));
    _eye(c, Offset(s * 0.25, s * 0.45), s * 0.028);
    _eye(c, Offset(s * 0.39, s * 0.45), s * 0.028);
    _smile(c, Offset(s * 0.32, s * 0.57), s * 0.045);
    // Schmetterling.
    c.drawPath(_heartPath(Offset(s * 0.72, s * 0.4), s * 0.03), Paint()..color = const Color(0xFF8A6CFF));
    _sparkles(c, 6, count: 10, minR: 4, maxR: 8, colors: const [Color(0xFFFFC53D), Color(0xFFFFFFFF)]);
    // Blumen.
    for (final fx in <double>[0.1, 0.62, 0.9]) {
      _flower(c, Offset(s * fx, s * 0.85), s * 0.03, const Color(0xFFFFC53D));
    }
  }

  static void _flower(Canvas c, Offset center, double r, Color color) {
    for (var i = 0; i < 5; i++) {
      final angle = i * math.pi * 2 / 5 - math.pi / 2;
      c.drawCircle(
        center.translate(math.cos(angle) * r * 0.75, math.sin(angle) * r * 0.75),
        r * 0.5,
        Paint()..color = color,
      );
    }
    c.drawCircle(center, r * 0.4, Paint()..color = const Color(0xFFFF7A5C));
  }

  /// 7 – Freundlicher Dino mit Palme.
  static void _dino(Canvas c) {
    _sky(c, const Color(0xFFBDEFFF), const Color(0xFFFFF3D6));
    _sun(c, Offset(s * 0.85, s * 0.13), s * 0.055);
    _cloud(c, Offset(s * 0.15, s * 0.15), s * 0.055);
    _ground(c, const Color(0xFF5BC85B), top: 0.7);
    _shadow(c, Offset(s * 0.5, s * 0.9), s * 0.3, s * 0.035);
    // Palme.
    c.drawLine(
      Offset(s * 0.83, s * 0.86),
      Offset(s * 0.86, s * 0.5),
      Paint()
        ..color = const Color(0xFF8A5A32)
        ..strokeWidth = s * 0.035
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i < 5; i++) {
      final angle = math.pi * (0.15 + i * 0.175);
      c.drawOval(
        Rect.fromCenter(
          center: Offset(
            s * 0.86 + math.cos(angle + math.pi) * s * 0.07,
            s * 0.5 + math.sin(angle) * s * 0.02,
          ),
          width: s * 0.14,
          height: s * 0.05,
        ),
        Paint()..color = const Color(0xFF4CC15B),
      );
    }
    const green = Color(0xFF4CC15B);
    const belly = Color(0xFFD8F5C8);
    // Körper.
    _blob(
      c,
      Rect.fromCenter(center: Offset(s * 0.52, s * 0.7), width: s * 0.44, height: s * 0.36),
      green,
      bellyColor: belly,
    );
    // Schwanz.
    c.drawPath(
      Path()
        ..moveTo(s * 0.72, s * 0.74)
        ..quadraticBezierTo(s * 0.95, s * 0.7, s * 0.9, s * 0.5)
        ..quadraticBezierTo(s * 0.85, s * 0.66, s * 0.7, s * 0.8)
        ..close(),
      Paint()..color = green,
    );
    // Beine.
    for (final lx in <double>[0.42, 0.6]) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(s * lx, s * 0.9), width: s * 0.1, height: s * 0.14),
          Radius.circular(s * 0.045),
        ),
        Paint()..color = green,
      );
    }
    // Hals + Kopf.
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.36, s * 0.52), width: s * 0.13, height: s * 0.3),
        Radius.circular(s * 0.06),
      ),
      Paint()..color = green,
    );
    c.drawOval(
      Rect.fromCenter(center: Offset(s * 0.34, s * 0.34), width: s * 0.26, height: s * 0.2),
      Paint()..color = green,
    );
    _eye(c, Offset(s * 0.31, s * 0.345), s * 0.03);
    _smile(c, Offset(s * 0.285, s * 0.395), s * 0.05);
    // Rücken-Stacheln (deutlich im Körper verankert).
    for (var i = 0; i < 4; i++) {
      final x = s * (0.4 + i * 0.1);
      final y = s * (0.66 - (i == 1 || i == 2 ? 0.04 : 0));
      c.drawPath(
        Path()
          ..moveTo(x - s * 0.04, y)
          ..lineTo(x, y - s * 0.1)
          ..lineTo(x + s * 0.04, y)
          ..close(),
        Paint()..color = const Color(0xFFFFC53D),
      );
    }
    _sparkles(c, 7, count: 12, minR: 4, maxR: 8);
  }

  /// 8 – Segelboot auf Wellen.
  static void _sailboat(Canvas c) {
    _sky(c, const Color(0xFF9AD8FF), const Color(0xFFE9F7FF));
    _sun(c, Offset(s * 0.84, s * 0.14), s * 0.055);
    _cloud(c, Offset(s * 0.15, s * 0.15), s * 0.06);
    _bird(c, Offset(s * 0.25, s * 0.22), s * 0.03, const Color(0xFF3A3357));
    _bird(c, Offset(s * 0.66, s * 0.18), s * 0.024, const Color(0xFF3A3357));
    // Meer.
    c.drawRect(
      Rect.fromLTWH(0, s * 0.62, s, s * 0.38),
      Paint()..color = const Color(0xFF2FC4B2),
    );
    for (var i = 0; i < 5; i++) {
      final y = s * (0.72 + i * 0.055);
      final path = Path()
        ..moveTo(0, y)
        ..quadraticBezierTo(s * 0.25, y - s * 0.03, s * 0.5, y)
        ..quadraticBezierTo(s * 0.75, y + s * 0.03, s, y);
      c.drawPath(
        path,
        Paint()
          ..color = const Color(0x66FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.008,
      );
    }
    _shadow(c, Offset(s * 0.5, s * 0.82), s * 0.28, s * 0.03);
    // Mast.
    c.drawLine(
      Offset(s * 0.5, s * 0.3),
      Offset(s * 0.5, s * 0.74),
      Paint()
        ..color = const Color(0xFF8A5A32)
        ..strokeWidth = s * 0.014,
    );
    // Großsegel.
    c.drawPath(
      Path()
        ..moveTo(s * 0.49, s * 0.32)
        ..lineTo(s * 0.49, s * 0.72)
        ..lineTo(s * 0.24, s * 0.72)
        ..close(),
      Paint()..color = const Color(0xFFFF7A5C),
    );
    // Fock.
    c.drawPath(
      Path()
        ..moveTo(s * 0.53, s * 0.38)
        ..lineTo(s * 0.53, s * 0.72)
        ..lineTo(s * 0.72, s * 0.72)
        ..close(),
      Paint()..color = const Color(0xFFFFC53D),
    );
    // Rumpf.
    c.drawPath(
      Path()
        ..moveTo(s * 0.24, s * 0.74)
        ..lineTo(s * 0.76, s * 0.74)
        ..lineTo(s * 0.66, s * 0.85)
        ..lineTo(s * 0.34, s * 0.85)
        ..close(),
      Paint()..color = const Color(0xFF8A6CFF),
    );
    // Wimpel.
    c.drawPath(
      Path()
        ..moveTo(s * 0.5, s * 0.3)
        ..lineTo(s * 0.62, s * 0.35)
        ..lineTo(s * 0.5, s * 0.4)
        ..close(),
      Paint()..color = const Color(0xFF4CC15B),
    );
    _fish(c, Offset(s * 0.14, s * 0.85), s * 0.035, const Color(0xFFFFC53D));
  }

  /// 9 – Schmetterling über Blumenwiese.
  static void _butterfly(Canvas c) {
    _sky(c, const Color(0xFFD6F5FF), const Color(0xFFFFF9E6));
    _sun(c, Offset(s * 0.12, s * 0.12), s * 0.05);
    _ground(c, const Color(0xFF7ED67E), top: 0.7);
    for (final fx in <(double, double, Color)>[
      (0.1, 0.82, Color(0xFFFF7A5C)),
      (0.28, 0.88, Color(0xFFFFC53D)),
      (0.72, 0.86, Color(0xFF8A6CFF)),
      (0.9, 0.8, Color(0xFF2FC4B2)),
    ]) {
      _flower(c, Offset(s * fx.$1, s * fx.$2), s * 0.045, fx.$3);
    }
    _shadow(c, Offset(s * 0.5, s * 0.62), s * 0.22, s * 0.03);
    const wing1 = Color(0xFF8A6CFF);
    const wing2 = Color(0xFFFF7A5C);
    // Obere Flügel.
    c.drawOval(
      Rect.fromCenter(center: Offset(s * 0.31, s * 0.38), width: s * 0.34, height: s * 0.28),
      Paint()..color = wing1,
    );
    c.drawOval(
      Rect.fromCenter(center: Offset(s * 0.69, s * 0.38), width: s * 0.34, height: s * 0.28),
      Paint()..color = wing1,
    );
    // Untere Flügel.
    c.drawOval(
      Rect.fromCenter(center: Offset(s * 0.36, s * 0.56), width: s * 0.24, height: s * 0.22),
      Paint()..color = wing2,
    );
    c.drawOval(
      Rect.fromCenter(center: Offset(s * 0.64, s * 0.56), width: s * 0.24, height: s * 0.22),
      Paint()..color = wing2,
    );
    // Flügel-Punkte.
    for (final w in <(double, double)>[(0.29, 0.36), (0.71, 0.36), (0.37, 0.56), (0.63, 0.56)]) {
      c.drawCircle(Offset(s * w.$1, s * w.$2), s * 0.026, Paint()..color = const Color(0xFFFFC53D));
    }
    // Körper + Fühler.
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.5, s * 0.48), width: s * 0.05, height: s * 0.3),
        Radius.circular(s * 0.025),
      ),
      Paint()..color = const Color(0xFF3A3357),
    );
    c.drawCircle(Offset(s * 0.5, s * 0.31), s * 0.035, Paint()..color = const Color(0xFF3A3357));
    _eye(c, Offset(s * 0.492, s * 0.305), s * 0.009);
    _eye(c, Offset(s * 0.508, s * 0.305), s * 0.009);
    c.drawLine(
      Offset(s * 0.49, s * 0.28),
      Offset(s * 0.42, s * 0.2),
      Paint()
        ..color = const Color(0xFF3A3357)
        ..strokeWidth = s * 0.014
        ..strokeCap = StrokeCap.round,
    );
    c.drawLine(
      Offset(s * 0.51, s * 0.28),
      Offset(s * 0.58, s * 0.2),
      Paint()
        ..color = const Color(0xFF3A3357)
        ..strokeWidth = s * 0.014
        ..strokeCap = StrokeCap.round,
    );
    c.drawCircle(Offset(s * 0.42, s * 0.19), s * 0.014, Paint()..color = const Color(0xFFFFC53D));
    c.drawCircle(Offset(s * 0.58, s * 0.19), s * 0.014, Paint()..color = const Color(0xFFFFC53D));
    _sparkles(c, 9, count: 14, minR: 4, maxR: 9, area: Rect.fromLTWH(0, 0, s, s * 0.55));
  }

  /// 10 – Bus auf der Landstraße.
  static void _bus(Canvas c) {
    _sky(c, const Color(0xFF9AD8FF), const Color(0xFFFFF3D6));
    _sun(c, Offset(s * 0.85, s * 0.12), s * 0.05);
    _cloud(c, Offset(s * 0.16, s * 0.14), s * 0.055);
    _hills(c, [
      (cx: 0.25, cy: 0.72, r: 0.28, color: Color(0xFF7ED67E)),
      (cx: 0.8, cy: 0.75, r: 0.32, color: Color(0xFF5BC85B)),
    ]);
    // Straße.
    c.drawRect(
      Rect.fromLTWH(0, s * 0.78, s, s * 0.22),
      Paint()..color = const Color(0xFF9AA0BF),
    );
    for (var i = 0; i < 4; i++) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(s * (0.1 + i * 0.26), s * 0.89), width: s * 0.12, height: s * 0.02),
          Radius.circular(s * 0.01),
        ),
        Paint()..color = const Color(0xFFFFFFFF),
      );
    }
    _shadow(c, Offset(s * 0.5, s * 0.82), s * 0.34, s * 0.028);
    // Bus.
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.5, s * 0.66), width: s * 0.62, height: s * 0.26),
        Radius.circular(s * 0.05),
      ),
      Paint()..color = const Color(0xFFFFC53D),
    );
    // Fensterband.
    for (var i = 0; i < 4; i++) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(s * (0.28 + i * 0.13), s * 0.63),
            width: s * 0.1,
            height: s * 0.1,
          ),
          Radius.circular(s * 0.02),
        ),
        Paint()..color = const Color(0xFF9AD8FF),
      );
    }
    // Fahrer.
    _eye(c, Offset(s * 0.28, s * 0.63), s * 0.016);
    // Räder.
    for (final wx in <double>[0.3, 0.7]) {
      c.drawCircle(Offset(s * wx, s * 0.79), s * 0.06, Paint()..color = const Color(0xFF3A3357));
      c.drawCircle(Offset(s * wx, s * 0.79), s * 0.028, Paint()..color = const Color(0xFFE9F7FF));
    }
    // Scheinwerfer.
    c.drawCircle(Offset(s * 0.82, s * 0.7), s * 0.02, Paint()..color = const Color(0xFFFFF3D6));
    // Schild.
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.5, s * 0.51), width: s * 0.14, height: s * 0.05),
        Radius.circular(s * 0.015),
      ),
      Paint()..color = const Color(0xFF2FC4B2),
    );
    _bird(c, Offset(s * 0.55, s * 0.2), s * 0.026, const Color(0xFF3A3357));
  }

  /// 11 – Apfelbaum mit Vögeln.
  static void _appleTree(Canvas c) {
    _sky(c, const Color(0xFF9AD8FF), const Color(0xFFE9F7FF));
    _sun(c, Offset(s * 0.86, s * 0.13), s * 0.055);
    _cloud(c, Offset(s * 0.15, s * 0.14), s * 0.06);
    _ground(c, const Color(0xFF7ED67E), top: 0.74);
    _shadow(c, Offset(s * 0.5, s * 0.9), s * 0.34, s * 0.035);
    // Stamm.
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.5, s * 0.68), width: s * 0.13, height: s * 0.38),
        Radius.circular(s * 0.04),
      ),
      Paint()..color = const Color(0xFF8A5A32),
    );
    // Krone.
    const leaf = Color(0xFF4CC15B);
    c.drawCircle(Offset(s * 0.5, s * 0.34), s * 0.24, Paint()..color = leaf);
    c.drawCircle(Offset(s * 0.28, s * 0.46), s * 0.17, Paint()..color = leaf);
    c.drawCircle(Offset(s * 0.72, s * 0.46), s * 0.17, Paint()..color = leaf);
    c.drawCircle(Offset(s * 0.34, s * 0.28), s * 0.14, Paint()..color = const Color(0xFF5BC85B));
    c.drawCircle(Offset(s * 0.68, s * 0.26), s * 0.15, Paint()..color = const Color(0xFF5BC85B));
    // Äpfel.
    for (final a in <(double, double)>[
      (0.36, 0.34),
      (0.5, 0.28),
      (0.64, 0.36),
      (0.32, 0.46),
      (0.68, 0.46),
      (0.5, 0.42),
      (0.42, 0.21),
    ]) {
      c.drawCircle(Offset(s * a.$1, s * a.$2), s * 0.035, Paint()..color = const Color(0xFFFF7A5C));
      c.drawCircle(
        Offset(s * a.$1 - s * 0.01, s * a.$2 - s * 0.012),
        s * 0.01,
        Paint()..color = const Color(0x66FFFFFF),
      );
    }
    // Fliegende Vögel.
    _bird(c, Offset(s * 0.2, s * 0.24), s * 0.03, const Color(0xFF3A3357));
    _bird(c, Offset(s * 0.86, s * 0.11), s * 0.024, const Color(0xFF3A3357));
    // Blumen am Boden.
    for (final fx in <(double, Color)>[(0.14, Color(0xFFFFC53D)), (0.86, Color(0xFF8A6CFF))]) {
      _flower(c, Offset(s * fx.$1, s * 0.86), s * 0.035, fx.$2);
    }
  }

  /// 12 – Wal mit Fontäne.
  static void _whale(Canvas c) {
    _sky(c, const Color(0xFF2FC4B2), const Color(0xFF0E7FA8));
    final rng = math.Random(121);
    for (var i = 0; i < 20; i++) {
      c.drawCircle(
        Offset(rng.nextDouble() * s, rng.nextDouble() * s * 0.7),
        3 + rng.nextDouble() * 6,
        Paint()..color = const Color(0x2EFFFFFF),
      );
    }
    c.drawRect(
      Rect.fromLTWH(0, s * 0.66, s, s * 0.34),
      Paint()..color = const Color(0xFF1478A0),
    );
    _shadow(c, Offset(s * 0.5, s * 0.84), s * 0.36, s * 0.035);
    const body = Color(0xFF8A6CFF);
    const belly = Color(0xFFE9F7FF);
    // Fontäne.
    c.drawCircle(Offset(s * 0.34, s * 0.32), s * 0.05, Paint()..color = const Color(0xCC9AD0FF));
    for (final d in <(double, double, double)>[(0.28, 0.26, 0.035), (0.4, 0.25, 0.03), (0.34, 0.19, 0.045)]) {
      c.drawCircle(
        Offset(s * d.$1, s * d.$2),
        s * d.$3,
        Paint()..color = const Color(0xE6E9F7FF),
      );
    }
    c.drawLine(
      Offset(s * 0.34, s * 0.42),
      Offset(s * 0.34, s * 0.32),
      Paint()
        ..color = const Color(0xCC9AD0FF)
        ..strokeWidth = s * 0.02,
    );
    // Körper.
    c.drawPath(
      Path()
        ..moveTo(s * 0.08, s * 0.72)
        ..quadraticBezierTo(s * 0.2, s * 0.5, s * 0.48, s * 0.52)
        ..quadraticBezierTo(s * 0.82, s * 0.54, s * 0.84, s * 0.74)
        ..quadraticBezierTo(s * 0.5, s * 0.84, s * 0.08, s * 0.72)
        ..close(),
      Paint()..color = body,
    );
    // Bauch.
    c.drawPath(
      Path()
        ..moveTo(s * 0.16, s * 0.74)
        ..quadraticBezierTo(s * 0.5, s * 0.82, s * 0.8, s * 0.73)
        ..quadraticBezierTo(s * 0.5, s * 0.78, s * 0.16, s * 0.74)
        ..close(),
      Paint()..color = belly,
    );
    // Schwanzflosse.
    c.drawPath(
      Path()
        ..moveTo(s * 0.82, s * 0.72)
        ..quadraticBezierTo(s * 0.92, s * 0.6, s * 0.96, s * 0.58)
        ..quadraticBezierTo(s * 0.9, s * 0.7, s * 0.9, s * 0.76)
        ..quadraticBezierTo(s * 0.96, s * 0.74, s * 0.9, s * 0.82)
        ..quadraticBezierTo(s * 0.86, s * 0.8, s * 0.82, s * 0.74)
        ..close(),
      Paint()..color = body,
    );
    // Auge + Lächeln + Flosse.
    _eye(c, Offset(s * 0.24, s * 0.63), s * 0.026);
    _smile(c, Offset(s * 0.26, s * 0.68), s * 0.04);
    c.drawPath(
      Path()
        ..moveTo(s * 0.44, s * 0.72)
        ..quadraticBezierTo(s * 0.5, s * 0.84, s * 0.6, s * 0.74)
        ..close(),
      Paint()..color = const Color(0xFF6C5CE7),
    );
    _fish(c, Offset(s * 0.85, s * 0.3), s * 0.032, const Color(0xFFFFC53D));
    _fish(c, Offset(s * 0.12, s * 0.36), s * 0.026, const Color(0xFFFF7A5C));
  }

  /// 13 – Eis mit Kugeln und Streuseln.
  static void _iceCream(Canvas c) {
    _sky(c, const Color(0xFFFFE7C2), const Color(0xFFFFF9E6));
    _sparkles(c, 13, count: 16, minR: 4, maxR: 9, colors: const [Color(0xFFFFC53D), Color(0xFFFF7A5C), Color(0xFF2FC4B2)]);
    _ground(c, const Color(0xFFFFC53D), top: 0.84);
    _shadow(c, Offset(s * 0.5, s * 0.9), s * 0.22, s * 0.03);
    final cx = s * 0.5;
    // Waffel.
    c.drawPath(
      Path()
        ..moveTo(cx - s * 0.2, s * 0.52)
        ..lineTo(cx + s * 0.2, s * 0.52)
        ..lineTo(cx, s * 0.9)
        ..close(),
      Paint()..color = const Color(0xFFE8A65C),
    );
    // Waffel-Raster.
    final grid = Paint()
      ..color = const Color(0xFFC98A44)
      ..strokeWidth = s * 0.008;
    for (var i = -2; i <= 2; i++) {
      c.drawLine(
        Offset(cx + i * s * 0.07, s * 0.52),
        Offset(cx + i * s * 0.03, s * 0.88),
        grid,
      );
    }
    // Kugeln.
    c.drawCircle(Offset(cx - s * 0.14, s * 0.42), s * 0.13, Paint()..color = const Color(0xFFFF7A5C));
    c.drawCircle(Offset(cx + s * 0.14, s * 0.42), s * 0.13, Paint()..color = const Color(0xFF4CC15B));
    c.drawCircle(Offset(cx, s * 0.28), s * 0.14, Paint()..color = const Color(0xFF9AD0FF));
    // Kirsche.
    c.drawCircle(Offset(cx, s * 0.13), s * 0.045, Paint()..color = const Color(0xFFE23B4E));
    c.drawLine(
      Offset(cx, s * 0.1),
      Offset(cx + s * 0.04, s * 0.05),
      Paint()
        ..color = const Color(0xFF4CC15B)
        ..strokeWidth = s * 0.01
        ..strokeCap = StrokeCap.round,
    );
    // Streusel.
    final rng = math.Random(7);
    for (var i = 0; i < 14; i++) {
      final a = rng.nextDouble() * math.pi * 2;
      final r = rng.nextDouble() * s * 0.24;
      c.drawCircle(
        Offset(cx + math.cos(a) * r, s * 0.36 + math.sin(a) * r * 0.6),
        s * 0.008,
        Paint()..color = const Color(0xFFFFFFFF),
      );
    }
  }

  /// 14 – Pilzhaus mit Blumen.
  static void _mushroomHouse(Canvas c) {
    _sky(c, const Color(0xFFBDEFFF), const Color(0xFFFFF3D6));
    _sun(c, Offset(s * 0.14, s * 0.13), s * 0.05);
    _cloud(c, Offset(s * 0.85, s * 0.16), s * 0.06);
    _ground(c, const Color(0xFF7ED67E), top: 0.72);
    _shadow(c, Offset(s * 0.5, s * 0.9), s * 0.3, s * 0.035);
    // Stiel.
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.5, s * 0.72), width: s * 0.3, height: s * 0.36),
        Radius.circular(s * 0.1),
      ),
      Paint()..color = const Color(0xFFFFF3D6),
    );
    // Tür.
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.5, s * 0.78), width: s * 0.12, height: s * 0.2),
        Radius.circular(s * 0.055),
      ),
      Paint()..color = const Color(0xFFFF7A5C),
    );
    c.drawCircle(Offset(s * 0.55, s * 0.78), s * 0.014, Paint()..color = const Color(0xFFFFC53D));
    // Fenster.
    c.drawCircle(Offset(s * 0.5, s * 0.63), s * 0.045, Paint()..color = const Color(0xFF9AD8FF));
    c.drawCircle(
      Offset(s * 0.5, s * 0.63),
      s * 0.045,
      Paint()
        ..color = const Color(0xFF3A3357)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.008,
    );
    // Hut.
    c.drawPath(
      Path()
        ..moveTo(s * 0.12, s * 0.56)
        ..quadraticBezierTo(s * 0.2, s * 0.2, s * 0.5, s * 0.2)
        ..quadraticBezierTo(s * 0.8, s * 0.2, s * 0.88, s * 0.56)
        ..quadraticBezierTo(s * 0.5, s * 0.64, s * 0.12, s * 0.56)
        ..close(),
      Paint()..color = const Color(0xFFFF5A5C),
    );
    // Hut-Punkte.
    for (final d in <(double, double, double)>[(0.3, 0.36, 0.05), (0.5, 0.26, 0.045), (0.68, 0.38, 0.055), (0.42, 0.46, 0.035), (0.6, 0.5, 0.03)]) {
      c.drawCircle(Offset(s * d.$1, s * d.$2), s * d.$3, Paint()..color = const Color(0xFFFFFFFF));
    }
    // Blumen + Gras.
    for (final fx in <(double, Color)>[(0.12, Color(0xFFFFC53D)), (0.88, Color(0xFF8A6CFF)), (0.24, Color(0xFF2FC4B2))]) {
      _flower(c, Offset(s * fx.$1, s * 0.86), s * 0.035, fx.$2);
    }
    _bird(c, Offset(s * 0.32, s * 0.16), s * 0.026, const Color(0xFF3A3357));
  }

  /// 15 – Schlafender Mond im Sternennacht-Himmel.
  static void _moon(Canvas c) {
    _sky(c, const Color(0xFF1E1A4A), const Color(0xFF4A3F8F));
    _sparkles(
      c,
      15,
      count: 34,
      minR: 3,
      maxR: 9,
      colors: const <Color>[Color(0xFFFFFFFF), Color(0xFFFFC53D), Color(0xFF9AD0FF)],
    );
    // Mond (Sichel) mit sleeping face auf der hellen Fläche.
    final center = Offset(s * 0.5, s * 0.46);
    c.drawCircle(center, s * 0.3, Paint()..color = const Color(0xFFFFE58A));
    c.drawCircle(
      center.translate(s * 0.14, -s * 0.05),
      s * 0.27,
      Paint()..color = const Color(0xFF2B2460),
    );
    // Gesicht auf der Sichel-Seite (links).
    _eye(c, Offset(s * 0.33, s * 0.44), s * 0.028, open: false);
    _smile(c, Offset(s * 0.34, s * 0.51), s * 0.042);
    // Wangen.
    c.drawCircle(Offset(s * 0.3, s * 0.54), s * 0.02, Paint()..color = const Color(0x66FF9A6C));
    // Wolke unterm Mond.
    _cloud(c, Offset(s * 0.5, s * 0.82), s * 0.095, color: const Color(0xFF6C5CE7));
    // Große Sterne.
    _star(c, Offset(s * 0.2, s * 0.2), s * 0.05, const Color(0xFFFFC53D));
    _star(c, Offset(s * 0.82, s * 0.26), s * 0.04, const Color(0xFFFFC53D));
    _star(c, Offset(s * 0.84, s * 0.6), s * 0.032, const Color(0xFF9AD0FF));
    _star(c, Offset(s * 0.14, s * 0.58), s * 0.028, const Color(0xFF9AD0FF));
  }
}
