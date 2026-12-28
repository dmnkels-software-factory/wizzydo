import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Farben des Blitz-Rechen-Duells (N12, Entwurf Abschnitt 5: Arena-Blau).
abstract final class DuellFarben {
  /// Arena-Blau – Akzent des Duells.
  static const Color arena = Color(0xFF3D7DE0);

  /// Dunklerer Ton für Flächen im Schatten.
  static const Color arenaDunkel = Color(0xFF2A5FA8);

  /// Heller Sand-Ton der Arena-Fläche.
  static const Color sand = Color(0xFFFFF3D6);

  /// Feedback bei falscher Antwort: sanftes Orange (nie Rot, nie X).
  static const Color feedback = Color(0xFFF2A03D);

  /// Drachen-Grün des KI-Gegners.
  static const Color drache = Color(0xFF6FBF63);

  /// Urkunden-Farben je Liga (Holz → Gold).
  static const List<Color> ligaFarben = <Color>[
    Color(0xFFA9713C),
    Color(0xFFCD7F32),
    Color(0xFF9BA8B8),
    Color(0xFFFFD24A),
  ];

  /// Farbe der Liga an Position [ligaIndex] (0-basiert).
  static Color ligaFarbe(int ligaIndex) =>
      ligaFarben[ligaIndex.clamp(0, ligaFarben.length - 1)];
}

/// Ein Urkunden-Sticker des Blitz-Rechen-Duells (N12-3).
///
/// Vier Urkunden – eine je geschaffter Liga (Holz, Bronze, Silber, Gold) –
/// im „Die-Cut“-Sticker-Look des Stickerbuchs (dicke weiße Kontur, weicher
/// Schatten), zur Laufzeit gemalt wie die Schatz- und Markt-Sticker (kein
/// Asset, kein APK-Zuwachs, deterministisch in Goldens).
class UrkundenSpec {
  const UrkundenSpec({
    required this.id,
    required this.name,
    required this.ligaIndex,
  });

  /// Nummer der Urkunde: 1..4.
  final int id;

  /// Freundlicher Name (Anzeige der Freischaltung).
  final String name;

  /// Liga, für die die Urkunde vergeben wird (0-basiert).
  final int ligaIndex;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is UrkundenSpec && other.id == id;

  @override
  int get hashCode => id;

  @override
  String toString() => 'UrkundenSpec($id: $name)';
}

/// Katalog der vier Urkunden-Sticker (N12-3, Entwurf Abschnitt 5: „Duell 4
/// Urkunden (Holz/Bronze/Silber/Gold)“ – in der Optik der bestehenden
/// Sammelwelten, wie Schatz- und Markt-Sticker neutral für beide Welten).
class UrkundenKatalog {
  UrkundenKatalog._();

  /// Anzahl der Urkunden – identisch zu `ProgressState.duellUrkunden`.
  static const int anzahl = 4;

  static const List<UrkundenSpec> alle = <UrkundenSpec>[
    UrkundenSpec(id: 1, name: 'Holz-Urkunde', ligaIndex: 0),
    UrkundenSpec(id: 2, name: 'Bronze-Urkunde', ligaIndex: 1),
    UrkundenSpec(id: 3, name: 'Silber-Urkunde', ligaIndex: 2),
    UrkundenSpec(id: 4, name: 'Gold-Urkunde', ligaIndex: 3),
  ];

  /// Urkunde an Position [index] (0-basiert, wie der Freischalt-Zähler).
  static UrkundenSpec fuerIndex(int index) {
    RangeError.checkValueInInterval(index, 0, anzahl - 1, 'index');
    return alle[index];
  }
}

/// Malerei einer Urkunde im Stil des Stickerbuchs: gerollte Urkunde mit
/// Siegel in der Liga-Farbe, Banderole und Funkelsterne.
class DuellUrkundeBild extends StatelessWidget {
  const DuellUrkundeBild({
    super.key,
    required this.spec,
    this.size = 140,
    this.muted = false,
  });

  final UrkundenSpec spec;

  /// Kantenlänge in dp.
  final double size;

  /// Graue Silhouette (noch nicht freigeschaltete Urkunden).
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _UrkundePainter(spec, muted),
    );
  }
}

class _UrkundePainter extends CustomPainter {
  const _UrkundePainter(this.spec, this.muted);

  final UrkundenSpec spec;
  final bool muted;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.shortestSide;
    if (w <= 0) return;
    final center = Offset(w / 2, w / 2);
    final farbe = muted
        ? const Color(0xFFB9BFD9)
        : DuellFarben.ligaFarbe(spec.ligaIndex);

    // Weiche Schatten-Schippe („klebt“ auf der Karte).
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, w * 0.38),
        width: w * 0.62,
        height: w * 0.12,
      ),
      Paint()
        ..color = const Color(0x1F000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.03),
    );

    // Geblätterte Urkunde: zwei Rollen oben/unten, Blatt dazwischen.
    final blatt = Paint()..color = const Color(0xFFFFF8E7);
    final papiere = Paint()..color = const Color(0xFFF4E7C3);
    final rolle = Paint()..color = farbe;
    final kontur = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeJoin = StrokeJoin.round;

    final blattRect = Rect.fromCenter(
      center: center.translate(0, 0),
      width: w * 0.66,
      height: w * 0.56,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        blattRect.shift(Offset(-w * 0.05, 0)),
        Radius.circular(w * 0.05),
      ),
      papiere,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(blattRect, Radius.circular(w * 0.05)),
      blatt,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(blattRect, Radius.circular(w * 0.05)),
      kontur,
    );

    // Rollen oben und unten.
    for (final dy in <double>[-w * 0.3, w * 0.3]) {
      final rolleRect = Rect.fromCenter(
        center: center.translate(0, dy),
        width: w * 0.78,
        height: w * 0.12,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rolleRect, Radius.circular(w * 0.06)),
        rolle,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rolleRect, Radius.circular(w * 0.06)),
        kontur,
      );
      if (!muted) {
        canvas.drawCircle(
          center.translate(w * 0.36, dy),
          w * 0.045,
          Paint()..color = const Color(0xFFFFF8E7),
        );
      }
    }

    if (!muted) {
      // Siegellappen (Band) und Siegel auf dem Blatt.
      final band = Paint()..color = farbe.withValues(alpha: 0.85);
      final bandPfad = Path()
        ..moveTo(center.dx - w * 0.07, center.dy + w * 0.02)
        ..lineTo(center.dx - w * 0.2, center.dy + w * 0.26)
        ..lineTo(center.dx - w * 0.02, center.dy + w * 0.2)
        ..lineTo(center.dx + 0, center.dy + w * 0.04)
        ..lineTo(center.dx + w * 0.02, center.dy + w * 0.2)
        ..lineTo(center.dx + w * 0.2, center.dy + w * 0.26)
        ..lineTo(center.dx + w * 0.07, center.dy + w * 0.02)
        ..close();
      canvas.drawPath(bandPfad, band);
      canvas.drawCircle(
        center.translate(0, -w * 0.02),
        w * 0.11,
        Paint()..color = farbe,
      );
      canvas.drawCircle(
        center.translate(0, -w * 0.02),
        w * 0.11,
        kontur..strokeWidth = w * 0.035,
      );
      canvas.drawCircle(
        center.translate(0, -w * 0.02),
        w * 0.05,
        Paint()..color = const Color(0xFFFFF8E7),
      );

      // Textzeilen der Urkunde.
      final zeilen = Paint()
        ..color = const Color(0xFF9A8A66)
        ..strokeWidth = w * 0.022
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 2; i++) {
        canvas.drawLine(
          center.translate(-w * 0.2, -w * 0.18 + i * w * 0.07),
          center.translate(w * 0.2, -w * 0.18 + i * w * 0.07),
          zeilen,
        );
      }
    }

    // Funkelsterne.
    final funkeln = muted ? const Color(0x59FFFFFF) : const Color(0xE6FFFFFF);
    _stern(canvas, center.translate(-w * 0.38, -w * 0.34), w * 0.06, funkeln);
    _stern(canvas, center.translate(w * 0.38, -w * 0.28), w * 0.045, funkeln);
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
  bool shouldRepaint(_UrkundePainter oldDelegate) =>
      oldDelegate.spec != spec || oldDelegate.muted != muted;
}
