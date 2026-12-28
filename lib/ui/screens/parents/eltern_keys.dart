import 'package:flutter/widgets.dart';

import '../../../audio/presets.dart';
import '../../../mathe/lernstand.dart';
import '../../../welten/sticker_welt.dart';
import '../../widgets/skala.dart';

/// Keys des Eltern-Bereichs (Entwurf 11_eltern, AP10; Issue #38 AP4). Die
/// interaktiven Bausteine tragen den Key-Präfix `touch-` ([touchKey]), damit
/// die 72-dp-Prüfung der Abnahme sie findet; die Preset-Segmente behalten
/// außerdem ihre bisherigen Keys `sound-preset-<Schlüssel>` (N9, bleibt
/// stabil).
class ElternKeys {
  ElternKeys._();

  /// Das Sheet (Inhalt der Route, füllt die Breite).
  static const Key sheet = ValueKey<String>('eltern-sheet');

  /// Titel „Für Eltern“.
  static const Key titel = ValueKey<String>('eltern-titel');

  /// Griff oben am Sheet.
  static const Key griff = ValueKey<String>('eltern-griff');

  /// Bestehender Key des Preset-Segments (N9): `sound-preset-<Schlüssel>`.
  static Key preset(AudioPreset preset) =>
      ValueKey<String>('sound-preset-${preset.schluessel}');

  /// Touch-Fläche des Preset-Segments: `touch-eltern-preset-<Schlüssel>`.
  static Key presetTouch(AudioPreset preset) =>
      touchKey('eltern-preset-${preset.schluessel}');

  /// Widget des Reglers (liest den Wert): `eltern-regler-<kanal>`.
  static Key regler(String kanal) => ValueKey<String>('eltern-regler-$kanal');

  /// Touch-Fläche des Reglers (72 dp hoch, Breite der Bahn):
  /// `touch-eltern-<kanal>`.
  static Key reglerTouch(String kanal) => touchKey('eltern-$kanal');

  /// Touch-Fläche der Sticker-Welt-Karte (die ganze Karte):
  /// `touch-eltern-welt-<prinzessinnen|fahrzeuge>`.
  static Key weltTouch(StickerWelt welt) =>
      touchKey('eltern-welt-${welt.schluessel}');

  /// Bestätigungszeile unter den Sticker-Welt-Karten („Die Sticker deines
  /// Kindes bleiben erhalten.“, Issue #38 AP4).
  static const Key weltBestaetigung = ValueKey<String>(
    'eltern-welt-bestaetigung',
  );

  /// Touch-Fläche der Rechen-Start-Karte (AP5b, die ganze Karte):
  /// `touch-eltern-start-<vorschule|grundschule>`.
  static Key rechenStartTouch(RechenStart start) =>
      touchKey('eltern-start-${start.name}');
}
