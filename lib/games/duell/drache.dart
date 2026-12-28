import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'duell_sticker.dart';

/// Stimmungen des KI-Drachen (N12, Entwurf Abschnitt 4: Idle/Rechen/Freude/
/// Murmeln). Der Drache ist freundlich – auch sein Sieg ist ein Laden-Spaß,
/// niemals ein Schreckmoment (keine Bestrafungs-Mechanik).
enum DracheStimmung {
  /// Wartet freundlich auf die nächste Aufgabe.
  idle,

  /// Rechnet nach (Denk-Wolke mit Zahlen-Wirbel).
  rechnen,

  /// Freut sich – über den Erfolg des Kindes oder den eigenen Treffer.
  freude,

  /// Hat selbst danebengetippt und murmelt freundlich vor sich hin.
  murmeln,
}

/// Malerei des freundlichen Drachen zur Laufzeit (kein Asset, kein
/// APK-Zuwachs, deterministisch in Goldens).
class DracheMalerei extends StatelessWidget {
  const DracheMalerei({super.key, required this.stimmung, this.size = 140});

  final DracheStimmung stimmung;

  /// Kantenlänge in dp.
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _DrachePainter(stimmung),
    );
  }
}

class _DrachePainter extends CustomPainter {
  const _DrachePainter(this.stimmung);

  final DracheStimmung stimmung;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.shortestSide;
    if (w <= 0) return;
    final center = Offset(w / 2, w * 0.58);

    // Schatten-Schippe unter dem Drachen.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, w * 0.93),
        width: w * 0.62,
        height: w * 0.1,
      ),
      Paint()
        ..color = const Color(0x1F000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.02),
    );

    // Schwanz (Wurzel tief im Rumpf, der Körper deckt die Naht ab).
    final schwanz = Path()
      ..moveTo(center.dx - w * 0.24, center.dy + w * 0.02)
      ..quadraticBezierTo(
        center.dx - w * 0.52,
        center.dy + w * 0.1,
        center.dx - w * 0.46,
        center.dy - w * 0.2,
      )
      ..quadraticBezierTo(
        center.dx - w * 0.38,
        center.dy - w * 0.04,
        center.dx - w * 0.24,
        center.dy - w * 0.04,
      )
      ..close();
    canvas.drawPath(
      schwanz,
      Paint()..color = DuellFarben.drache.withValues(alpha: 0.9),
    );

    // Flügel (hinter dem Körper, Wurzel unter dem Rumpf verankert).
    final fluegel = Paint()..color = const Color(0xFF4E9E45);
    for (final seite in <double>[-1, 1]) {
      final pfad = Path()
        ..moveTo(center.dx + seite * w * 0.12, center.dy - w * 0.14)
        ..quadraticBezierTo(
          center.dx + seite * w * 0.54,
          center.dy - w * 0.54,
          center.dx + seite * w * 0.44,
          center.dy - w * 0.04,
        )
        ..quadraticBezierTo(
          center.dx + seite * w * 0.28,
          center.dy - w * 0.12,
          center.dx + seite * w * 0.1,
          center.dy + w * 0.04,
        )
        ..close();
      canvas.drawPath(pfad, fluegel);
    }

    // Körper.
    final koerper = Paint()..color = DuellFarben.drache;
    canvas.drawOval(
      Rect.fromCenter(center: center, width: w * 0.56, height: w * 0.5),
      koerper,
    );

    // Bauch.
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, w * 0.06),
        width: w * 0.34,
        height: w * 0.28,
      ),
      Paint()..color = const Color(0xFFDCF0C8),
    );

    // Rückenstacheln.
    final stacheln = Paint()..color = const Color(0xFF4E9E45);
    for (var i = 0; i < 3; i++) {
      final x = center.dx - w * 0.14 + i * w * 0.14;
      final pfad = Path()
        ..moveTo(x, center.dy - w * 0.22 + i * w * 0.02)
        ..lineTo(x + w * 0.05, center.dy - w * 0.34 + i * w * 0.02)
        ..lineTo(x + w * 0.1, center.dy - w * 0.21 + i * w * 0.02)
        ..close();
      canvas.drawPath(pfad, stacheln);
    }

    // Kopf.
    final kopfCenter = center.translate(0, -w * 0.26);
    canvas.drawCircle(kopfCenter, w * 0.2, koerper);
    // Schnauze.
    canvas.drawOval(
      Rect.fromCenter(
        center: kopfCenter.translate(0, w * 0.08),
        width: w * 0.2,
        height: w * 0.14,
      ),
      Paint()..color = const Color(0xFF8FD07F),
    );
    // Hörner.
    final hoerner = Paint()..color = const Color(0xFFFFF3D6);
    for (final seite in <double>[-1, 1]) {
      final pfad = Path()
        ..moveTo(kopfCenter.dx + seite * w * 0.08, kopfCenter.dy - w * 0.16)
        ..lineTo(kopfCenter.dx + seite * w * 0.14, kopfCenter.dy - w * 0.3)
        ..lineTo(kopfCenter.dx + seite * w * 0.17, kopfCenter.dy - w * 0.14)
        ..close();
      canvas.drawPath(pfad, hoerner);
    }

    // Augen – je nach Stimmung.
    final augenWeiss = Paint()..color = const Color(0xFFFFFFFF);
    final pupille = Paint()..color = const Color(0xFF3A3357);
    for (final seite in <double>[-1, 1]) {
      final auge = kopfCenter.translate(seite * w * 0.09, -w * 0.06);
      switch (stimmung) {
        case DracheStimmung.freude:
          // Geschlossene Freude-Augen (Bögen).
          final bogen = Paint()
            ..color = const Color(0xFF3A3357)
            ..strokeWidth = w * 0.025
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round;
          canvas.drawArc(
            Rect.fromCenter(center: auge, width: w * 0.09, height: w * 0.09),
            math.pi,
            math.pi,
            false,
            bogen,
          );
        case DracheStimmung.murmeln:
          canvas.drawCircle(auge, w * 0.045, augenWeiss);
          canvas.drawCircle(
            auge.translate(w * 0.02, w * 0.012),
            w * 0.022,
            pupille,
          );
        default:
          canvas.drawCircle(auge, w * 0.05, augenWeiss);
          canvas.drawCircle(auge.translate(0, -w * 0.008), w * 0.024, pupille);
      }
    }

    // Mund – je nach Stimmung.
    final mund = Paint()
      ..color = const Color(0xFF3A3357)
      ..strokeWidth = w * 0.022
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final mundCenter = kopfCenter.translate(0, w * 0.09);
    switch (stimmung) {
      case DracheStimmung.freude:
        canvas.drawArc(
          Rect.fromCenter(
            center: mundCenter,
            width: w * 0.16,
            height: w * 0.14,
          ),
          0,
          math.pi,
          false,
          mund,
        );
      case DracheStimmung.murmeln:
        // Kleines „o“: freundliches Murmeln.
        canvas.drawCircle(mundCenter, w * 0.03, mund);
      case DracheStimmung.rechnen:
        canvas.drawLine(
          mundCenter.translate(-w * 0.05, 0),
          mundCenter.translate(w * 0.05, 0),
          mund,
        );
      case DracheStimmung.idle:
        canvas.drawArc(
          Rect.fromCenter(center: mundCenter, width: w * 0.14, height: w * 0.1),
          0.2,
          math.pi - 0.4,
          false,
          mund,
        );
    }

    // Denk-/Sprechwolke über dem Kopf bei rechnen/murmeln.
    if (stimmung == DracheStimmung.rechnen ||
        stimmung == DracheStimmung.murmeln) {
      final wolkeCenter = Offset(w * 0.8, w * 0.11);
      final wolke = Paint()..color = const Color(0xFFFFFFFF);
      canvas.drawCircle(wolkeCenter, w * 0.11, wolke);
      canvas.drawCircle(
        wolkeCenter.translate(-w * 0.11, w * 0.05),
        w * 0.055,
        wolke,
      );
      canvas.drawCircle(
        wolkeCenter.translate(w * 0.11, w * 0.05),
        w * 0.055,
        wolke,
      );
      final symbol = Paint()
        ..color = DuellFarben.arenaDunkel
        ..strokeWidth = w * 0.028
        ..strokeCap = StrokeCap.round;
      if (stimmung == DracheStimmung.rechnen) {
        // Rechen-Wirbel: Plus mit Kreis.
        canvas.drawLine(
          wolkeCenter.translate(-w * 0.05, 0),
          wolkeCenter.translate(w * 0.05, 0),
          symbol,
        );
        canvas.drawLine(
          wolkeCenter.translate(0, -w * 0.05),
          wolkeCenter.translate(0, w * 0.05),
          symbol,
        );
        canvas.drawCircle(
          wolkeCenter.translate(w * 0.2, -w * 0.1),
          w * 0.02,
          symbol,
        );
      } else {
        // Murmel-Punkte.
        canvas.drawCircle(
          wolkeCenter.translate(-w * 0.04, 0),
          w * 0.018,
          symbol,
        );
        canvas.drawCircle(
          wolkeCenter.translate(w * 0.03, -w * 0.03),
          w * 0.018,
          symbol,
        );
        canvas.drawCircle(
          wolkeCenter.translate(w * 0.06, w * 0.04),
          w * 0.014,
          symbol,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DrachePainter oldDelegate) =>
      oldDelegate.stimmung != stimmung;
}
