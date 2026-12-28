import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../../app_theme.dart';
import '../../ui/widgets/rahmen.dart';

/// Ein Feld im 3×3-Brett (AP3), im Bilderbuch-Stil (Entwurf 02_puzzle).
///
/// Reines Anzeige-Ziel: ob ein Teil hereingehört, entscheidet die Spiellogik
/// im `PuzzleGame` (Teil-Nummer == Feld-Nummer im Prototyp). Ein leeres Feld
/// ist eine Lila-10-%-Fläche mit gestricheltem Lila-Rand (4 dp); ein belegtes
/// Feld liegt unter dem platzierten Teil und zeigt nur noch Lila-Hell als
/// Unterlage. Der Erfolgs-Puls beim Einrasten ist ein gelber Ring; beim
/// Brett-Hüpfer nach dem Lösen wächst das Feld kurz um 5 % um seine Mitte
/// ([huepfMassstab]).
class BoardSlot extends PositionComponent {
  BoardSlot({required this.slotIndex, super.position, super.size});

  /// Feld-Nummer 0..8 (zeilenweise).
  final int slotIndex;

  /// Sitzt das richtige Teil bereits in diesem Feld.
  bool occupied = false;

  /// Maßstab des Bilderbuch-Layouts; gesetzt vom `PuzzleGame` im Layout.
  double skala = 1;

  /// Obere linke Ecke aus dem Layout (Feld in Ruhe). Der Brett-Hüpfer rechnet
  /// von hier, damit das Feld um seine Mitte wächst und danach exakt auf
  /// seinen Platz zurückfällt.
  Vector2 _layoutPosition = Vector2.zero();

  /// Layout durch das `PuzzleGame`: Maßstab, Zellenkante und Platz der
  /// oberen linken Ecke. Beendet einen laufenden Hüpfer (Maßstab 1).
  void setzeLayout({
    required double skala,
    required Vector2 position,
    required Vector2 size,
  }) {
    this.skala = skala;
    this.size = size;
    _layoutPosition = position.clone();
    this.position = position.clone();
    scale = Vector2.all(1);
  }

  /// Brett-Hüpfer (Erfolgsmoment): Das Feld wächst um [wert] um seine Mitte.
  /// Die obere linke Ecke wandert dabei nach links oben, die Feldmitte
  /// ([slotCenter]) bleibt stehen. Die eingerasteten Teile wachsen genauso
  /// (`PuzzleGame`), sodass Felder und Bild gemeinsam hüpfen; 1,0 ist Ruhe.
  set huepfMassstab(double wert) {
    scale = Vector2.all(wert);
    position = _layoutPosition - Vector2.all((wert - 1) * size.x / 2);
  }

  /// Kurzer Erfolgs-Puls, wenn ein Teil einrastet.
  double _flash = 0;

  /// Abstand des Teil-Zentrums zum Feld-Zentrum, ab dem eingerastet wird
  /// (± 24 dp Snap-Toleranz, Entwurf Abschnitt 4 / Risiko 2).
  static const double snapTolerance = 24.0;

  /// Feldmitte in Brett-Koordinaten (auch während des Hüpfers unverändert).
  Vector2 get slotCenter => _layoutPosition + size / 2;

  /// Snap-Prüfung: liegt [pieceCenter] über dem Feld (Toleranz eingerechnet)?
  /// Für Vorschulkinder großzügig: das Feld wird um die Snap-Toleranz
  /// aufgeweitet, das Teil muss das Feld also nur „treffen“.
  bool acceptsPieceAt(Vector2 pieceCenter) {
    final margin = snapTolerance;
    final center = slotCenter;
    return (pieceCenter.x - center.x).abs() <= size.x / 2 + margin &&
        (pieceCenter.y - center.y).abs() <= size.y / 2 + margin;
  }

  /// Erfolgs-Puls starten (gelber Ring).
  void flash() => _flash = 1;

  @override
  void update(double dt) {
    super.update(dt);
    if (_flash > 0) {
      _flash = math.max(0, _flash - dt / 0.45);
    }
  }

  @override
  void render(Canvas canvas) {
    final s = skala;
    final rrect = RRect.fromRectAndRadius(
      size.toRect(),
      Radius.circular(BilderbuchRadien.brettZelle * s),
    );

    canvas.drawRRect(
      rrect,
      Paint()..color = occupied ? BilderbuchFarben.lilaHell : BilderbuchFarben.brettLeer,
    );
    if (!occupied) {
      maleGestricheltenRahmen(
        canvas,
        rrect,
        farbe: BilderbuchFarben.brettLeerRand,
        dicke: BilderbuchMasse.brettRandDicke * s,
        strich: 12 * s,
        pause: 9 * s,
      );
    }
    if (_flash > 0) {
      canvas.drawRRect(
        rrect.inflate(2 * s),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * s
          ..color = BilderbuchFarben.gelb.withValues(alpha: _flash),
      );
    }
  }
}
