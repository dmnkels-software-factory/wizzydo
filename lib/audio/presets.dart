import 'tone_settings.dart';

/// Lautstärke-Presets der Sound-Kulisse (N9, Entwurf Abschnitt 3).
///
/// Ein Preset beschreibt die Verstärkung **je Kanalgruppe** – Musik und
/// Effekte sind getrennt balanciert (N9-2): Der Kindergarten-Modus senkt
/// nur die Effektlautstärke, die Musik bleibt unverändert hörbar.
///
/// Seit dem UI-Upgrade (AP10, Entwurf 11_eltern) sind die Presets Kurzweg
/// für die beiden Regler des Eltern-Bereichs: Sie setzen das Wertepaar der
/// [ToneSettings]; ein verschobener Regler ergibt eine eigene Einstellung
/// ohne Preset.
///
/// Die Werte sind Faktoren auf die Basis-Pegel des `AudioService`
/// (`bgmVolume` bzw. `effectVolume`), nicht absolute Lautstärken – so
/// bleibt die Abstimmung „Musik deutlich leiser als Effekte“ (N6)
/// unabhängig vom Preset erhalten.
enum AudioPreset {
  /// Normalbetrieb: volle Effekte, Musik wie gehabt.
  standard(musikGain: 0.8, effektGain: 1.0),

  /// Kindergarten-Modus: deutlich reduzierte Effektlautstärke für
  /// kleinere Kinder; Musik-Kanal unverändert (N9-1/N9-2).
  kindergarten(musikGain: 0.8, effektGain: 0.45);

  const AudioPreset({required this.musikGain, required this.effektGain});

  /// Verstärkung des Musik-Kanals (0–1).
  final double musikGain;

  /// Verstärkung des Effekt-Kanals (0–1).
  final double effektGain;

  /// Sprechender Name für Einstellungs-Oberfläche und Semantics (seit AP10
  /// die Texte des Entwurfs 11_eltern).
  String get titel => switch (this) {
    AudioPreset.standard => 'Standard',
    AudioPreset.kindergarten => 'Kindergarten',
  };

  /// Ein-Zeilen-Erklärung des Presets (Eltern-Text, kindgerecht kurz; Texte
  /// des Entwurfs 11_eltern).
  String get hinweis => switch (this) {
    AudioPreset.standard => 'Musik und Effekte normal',
    AudioPreset.kindergarten => 'Effekte leiser',
  };

  /// Stabiler Schlüssel für die Persistenz ([AudioPresetStore]).
  String get schluessel => switch (this) {
    AudioPreset.standard => 'standard',
    AudioPreset.kindergarten => 'kindergarten',
  };

  /// Liest ein Preset aus dem Persistenz-Schlüssel; `null` bei unbekanntem
  /// oder beschädigtem Eintrag (Aufrufer bleibt dann beim Standard).
  static AudioPreset? ausSchluessel(String? schluessel) {
    for (final preset in AudioPreset.values) {
      if (preset.schluessel == schluessel) return preset;
    }
    return null;
  }

  /// Das Preset, dessen Kanal-Verstärkungen genau [musikGain] und
  /// [effektGain] entsprechen (Toleranz [ToneSettings.toleranz]); `null`, wenn
  /// das Wertepaar keinem Preset entspricht (eigene Einstellung, AP10).
  static AudioPreset? ausGains(double musikGain, double effektGain) {
    for (final preset in AudioPreset.values) {
      if ((preset.musikGain - musikGain).abs() < ToneSettings.toleranz &&
          (preset.effektGain - effektGain).abs() < ToneSettings.toleranz) {
        return preset;
      }
    }
    return null;
  }
}
