import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../app_theme.dart';

/// Konfetti-/Sternchen-Erfolgsmoment (AP3, Entwurf Abschnitt 4/5).
///
/// Alle Partikel werden einmalig vorabgelegt (Pool, max. 120 – Entwurf
/// Abschnitt 6) und beim Burst nur noch aktiviert: keine Allokationen pro
/// Frame. Nach ~1,2 s ist alles verblasst und die Komponente ruht.
class ConfettiBurst extends Component {
  ConfettiBurst();

  /// Obergrenze laut Leistungsbudget (Entwurf Abschnitt 6).
  static const int maxParticles = 120;

  final List<_ConfettiParticle> _particles = List.generate(
    maxParticles,
    (_) => _ConfettiParticle(),
    growable: false,
  );

  final math.Random _random = math.Random();

  /// Farbpalette der Bilderbuch-Konfetti (Entwurf 03: Gelb, Pink, Mint,
  /// Lila, Himmel, Koralle).
  static const List<Color> _palette = <Color>[
    BilderbuchFarben.gelb,
    BilderbuchFarben.pink,
    BilderbuchFarben.mint,
    BilderbuchFarben.lila,
    BilderbuchFarben.himmel,
    BilderbuchFarben.koralle,
  ];

  /// Anzahl gerade aktiver Partikel (N1-Test: Der Erfolgsmoment startet mit
  /// dem Einrasten des letzten Teils im selben Tick – Konfetti sofort).
  @visibleForTesting
  int get activeParticleCount =>
      _particles.where((particle) => particle.active).length;

  /// Löst einen Burst aus. [count] wird auf [maxParticles] geklemmt; mit
  /// [sparkle] entstehen stattdessen wenige große Sternchen (Snap-Feedback).
  void burst(Vector2 center, {int count = maxParticles, bool sparkle = false}) {
    final n = sparkle ? math.min(count, 18) : math.min(count, maxParticles);
    var launched = 0;
    for (final particle in _particles) {
      if (launched >= n) break;
      if (particle.active) continue;
      _launch(particle, center, sparkle: sparkle);
      launched++;
    }
  }

  void _launch(_ConfettiParticle particle, Vector2 center, {required bool sparkle}) {
    final angle = _random.nextDouble() * 2 * math.pi;
    final speed = sparkle
        ? 60 + _random.nextDouble() * 90
        : 180 + _random.nextDouble() * 320;
    particle
      ..active = true
      ..life = 0
      ..maxLife = sparkle ? 0.6 : 1.2
      ..x = center.x
      ..y = center.y
      ..vx = math.cos(angle) * speed
      ..vy = math.sin(angle) * speed - (sparkle ? 60 : 190)
      ..rotation = _random.nextDouble() * 2 * math.pi
      ..rotationSpeed = (_random.nextDouble() - 0.5) * 9
      ..size = sparkle ? 9.0 + _random.nextDouble() * 6 : 10.0 + _random.nextDouble() * 6
      ..color = _palette[_random.nextInt(_palette.length)]
      ..star = sparkle;
  }

  @override
  void update(double dt) {
    super.update(dt);
    for (final particle in _particles) {
      if (!particle.active) continue;
      particle
        ..life += dt
        ..vy += 480 * dt // Schwerkraft
        ..vx *= math.pow(0.9, dt * 60).toDouble() // sanfter Luftwiderstand
        ..x += particle.vx * dt
        ..y += particle.vy * dt
        ..rotation += particle.rotationSpeed * dt;
      if (particle.life >= particle.maxLife) {
        particle.active = false;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    for (final particle in _particles) {
      if (!particle.active) continue;
      final fade = (1 - particle.life / particle.maxLife).clamp(0.0, 1.0);
      final paint = Paint()..color = particle.color.withValues(alpha: fade);
      canvas.save();
      canvas.translate(particle.x, particle.y);
      canvas.rotate(particle.rotation);
      if (particle.star) {
        _drawStar(canvas, particle.size, paint);
      } else {
        // Konfetti-Stückel des Entwurfs: hochkant, Ecken 4 dp.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: particle.size,
              height: particle.size * 1.7,
            ),
            const Radius.circular(BilderbuchRadien.konfetti),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  static void _drawStar(Canvas canvas, double radius, Paint paint) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final angle = -math.pi / 2 + i * math.pi / 5;
      final r = i.isEven ? radius : radius * 0.45;
      final point = Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }
}

class _ConfettiParticle {
  bool active = false;
  bool star = false;
  double life = 0;
  double maxLife = 1.2;
  double x = 0;
  double y = 0;
  double vx = 0;
  double vy = 0;
  double rotation = 0;
  double rotationSpeed = 0;
  double size = 6;
  Color color = AppColors.primary;
}
