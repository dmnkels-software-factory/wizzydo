import 'dart:math' as math;
import 'dart:ui';

/// Gestrichelter, abgerundeter Rahmen (CSS `border: Npx dashed`) – die einzige
/// gezeichnete Form des Bilderbuch-Stils, da kein Asset existiert (Konvention
/// „Grafiken“: nichts neu zeichnen, außer dieser Rahmen).
///
/// Geteilt zwischen dem Flutter-Spruch-Band ([SpruchBand]) und den leeren
/// Feldern des Flame-Puzzle-Bretts, damit Strich und Pause überall gleich
/// aussehen.
Path gestrichelterPfad(
  RRect rrect, {
  required double strich,
  required double pause,
}) {
  final pfad = Path()..addRRect(rrect);
  final ziel = Path();
  for (final metric in pfad.computeMetrics()) {
    var start = 0.0;
    while (start < metric.length) {
      ziel.addPath(
        metric.extractPath(start, math.min(start + strich, metric.length)),
        Offset.zero,
      );
      start += strich + pause;
    }
  }
  return ziel;
}

/// Malt den gestrichelten Rahmen mit [farbe] und [dicke] auf [canvas].
void maleGestricheltenRahmen(
  Canvas canvas,
  RRect rrect, {
  required Color farbe,
  required double dicke,
  required double strich,
  required double pause,
}) {
  canvas.drawPath(
    gestrichelterPfad(rrect.deflate(dicke / 2), strich: strich, pause: pause),
    Paint()
      ..color = farbe
      ..style = PaintingStyle.stroke
      ..strokeWidth = dicke,
  );
}
