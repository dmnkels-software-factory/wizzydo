import 'package:flutter/widgets.dart';

import '../ui/widgets/skala.dart' show touchKey;

/// Stabile Keys des Welt-Stickerbuchs (Issue #38 AP2).
class StickerbuchKeys {
  StickerbuchKeys._();

  /// Buch-Seite / Rahmen um das Sticker-Raster.
  static const Key seite = ValueKey<String>('buch-seite');

  /// 15-Slot-Sticker-Raster (3×5 Hochformat / 5×3 Querformat).
  static const Key raster = ValueKey<String>('buch-raster');

  /// Deko-Ebene an den Ecken (Kronen, Herzen, Zauberstab).
  static const Key deko = ValueKey<String>('buch-deko');

  /// Fortschrittsanzeige als 15 Sterne/Punkte ohne Ziffern.
  static const Key fortschrittSterne = ValueKey<String>(
    'buch-fortschritt-sterne',
  );

  /// Knopf zum erneuten Öffnen der „Buch voll“-Feier bei 15/15 Stickern.
  static final Key feierKnopf = touchKey('buch-feier');

  /// Einzelner Slot (0..14) im 15-Slot-Raster.
  static Key slot(int index) => ValueKey<String>('sticker-slot-$index');
}
