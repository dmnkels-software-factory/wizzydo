import 'dart:ui';

/// Farbfilter für Grafiken aus `assets/ui/` (Konvention „Grafiken“: Bilder
/// nie verzerren, nichts neu zeichnen – nur Tonwert filtern).
///
/// [sattigung] 1 = Original, 0 = grau. Die Entwürfe nutzen das für den
/// Sticker der Fortschritts-Karte (`grayscale(.2)`) und den aktuellen Slot
/// im Stickerbuch (`grayscale(1) opacity(.35)`).
ColorFilter sattigungsFilter(double sattigung) {
  final s = sattigung.clamp(0.0, 1.0);
  const lu = 0.213, lv = 0.715, lw = 0.072;
  final a = (1 - s) * lu, b = (1 - s) * lv, c = (1 - s) * lw;
  return ColorFilter.matrix(<double>[
    a + s, b, c, 0, 0, //
    a, b + s, c, 0, 0, //
    a, b, c + s, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);
}

/// Puzzleteil auf der Lila-Karte des Home-Screens heller (×1,6) und
/// entsättigt (0,5) – wie im Entwurf 01_home
/// (`filter: brightness(1.6) saturate(.5)`).
const ColorFilter puzzleteilFilter = ColorFilter.matrix(<double>[
  0.9704, 0.5720, 0.0576, 0, 0, //
  0.1704, 1.3720, 0.0576, 0, 0, //
  0.1704, 0.5720, 0.9144, 0, 0, //
  0, 0, 0, 1, 0, //
]);
