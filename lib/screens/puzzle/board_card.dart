import 'dart:ui';

import 'package:flame/components.dart';

import '../../app_theme.dart';

/// Weiße Karte hinter dem 3×3-Brett (Entwurf 02_puzzle: `.karte` mit
/// Innenabstand 20, Radius 32, Unterrand 6 dp `kartenRand` plus weicher
/// Schatten). Eine Flame-Komponente unterhalb der Felder – die Teile werden
/// beim Ziehen über den Rand der Karte hinaus bewegt, deshalb kann die Karte
/// kein Flutter-Widget um die Spielfläche sein.
class BoardCard extends PositionComponent {
  BoardCard({super.position, super.size});

  /// Maßstab des Bilderbuch-Layouts (BilderbuchSkala des Screens); gesetzt
  /// vom `PuzzleGame` im Layout.
  double skala = 1;

  @override
  void render(Canvas canvas) {
    final s = skala;
    final rrect = RRect.fromRectAndRadius(
      size.toRect(),
      Radius.circular(BilderbuchRadien.karte * s),
    );
    canvas.drawRRect(
      rrect.shift(Offset(0, 14 * s)),
      Paint()
        ..color = BilderbuchFarben.schattenWeich
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 15 * s),
    );
    canvas.drawRRect(
      rrect.shift(Offset(0, BilderbuchMasse.kartenRand * s)),
      Paint()..color = BilderbuchFarben.kartenRand,
    );
    canvas.drawRRect(rrect, Paint()..color = BilderbuchFarben.karte);
  }
}
