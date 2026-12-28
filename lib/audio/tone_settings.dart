import 'presets.dart';

/// Ton-Einstellungen des Eltern-Bereichs (UI-Upgrade AP10, Entwurf 11_eltern):
/// Lautstärke von **Musik** und **Effekten** getrennt, je ein Wert zwischen
/// 0 und 1 (Design, Abschnitt 3 „ToneSettings“).
///
/// Die Werte sind die Kanal-Verstärkungen des [AudioBus] – die Presets
/// ([AudioPreset]) sind lediglich fertige Wertepaare: „Standard“ und
/// „Kindergarten“ setzen beide Regler auf einen Schlag. Ein Wertepaar, das
/// keinem Preset entspricht, gilt als eigene Einstellung ([preset] ist dann
/// `null`) und wird genauso dauerhaft gespeichert.
///
/// Persistiert wird in der bereits vorhandenen Ablage der Ton-Einstellungen
/// (`AudioPresetStore`, Datei `audio_einstellungen.json`): `musik`, `effekte`
/// und – abwärtskompatibel für frühere App-Versionen – der Schlüssel des
/// passenden Presets.
class ToneSettings {
  /// Eigene Einstellung; Werte außerhalb von 0 … 1 werden begrenzt, NaN zu 0.
  factory ToneSettings({required double musik, required double effekte}) =>
      ToneSettings._(musik: klemme(musik), effekte: klemme(effekte));

  /// Die beiden Regler auf die Werte des Presets [preset].
  factory ToneSettings.ausPreset(AudioPreset preset) =>
      ToneSettings._(musik: preset.musikGain, effekte: preset.effektGain);

  /// Liest [musik] und [effekte] aus dem gespeicherten JSON (Map) – fehlen
  /// die Regler (Datei einer früheren Version), gelten die Werte des
  /// gespeicherten Presets (`preset`); bei ungültigen Daten `null`.
  static ToneSettings? ausJson(Object? daten) {
    if (daten is! Map<String, Object?>) return null;
    final musik = daten['musik'];
    final effekte = daten['effekte'];
    if (musik is num && effekte is num) {
      return ToneSettings(musik: musik.toDouble(), effekte: effekte.toDouble());
    }
    final preset = AudioPreset.ausSchluessel(daten['preset'] as String?);
    return preset == null ? null : ToneSettings.ausPreset(preset);
  }

  const ToneSettings._({required this.musik, required this.effekte});

  /// Werkseinstellung (Standard-Preset: Musik 0,8, Effekte 1,0).
  static final ToneSettings standard = ToneSettings.ausPreset(
    AudioPreset.standard,
  );

  /// Kindergarten-Preset (Musik 0,8, Effekte 0,45).
  static final ToneSettings kindergarten = ToneSettings.ausPreset(
    AudioPreset.kindergarten,
  );

  /// Toleranz, ab der zwei Werte als gleich gelten (Preset-Erkennung).
  static const double toleranz = 1e-6;

  /// Verstärkung der Musik (0–1).
  final double musik;

  /// Verstärkung der Effekte (0–1).
  final double effekte;

  /// Das Preset, dessen Werte genau dieser Einstellung entsprechen; `null`
  /// bei einer eigenen Einstellung (z. B. nach dem Verschieben eines Reglers).
  AudioPreset? get preset {
    for (final kandidat in AudioPreset.values) {
      if ((musik - kandidat.musikGain).abs() < toleranz &&
          (effekte - kandidat.effektGain).abs() < toleranz) {
        return kandidat;
      }
    }
    return null;
  }

  /// `true`, wenn die Werte dem Preset [kandidat] entsprechen.
  bool ist(AudioPreset kandidat) => preset == kandidat;

  /// Anteil in Prozent (0–100) für die Anzeige „45 %“.
  static int prozent(double wert) => (klemme(wert) * 100).round();

  ToneSettings copyWith({double? musik, double? effekte}) => ToneSettings(
    musik: musik ?? this.musik,
    effekte: effekte ?? this.effekte,
  );

  /// Begrenzt einen Wert auf 0 … 1 (NaN und Nichtzahlen werden 0).
  static double klemme(double wert) =>
      wert.isNaN ? 0 : wert.clamp(0.0, 1.0).toDouble();

  /// Speicherform: Regler plus der Schlüssel des passenden Presets (für
  /// frühere App-Versionen, die nur das Preset lesen).
  Map<String, Object> toJson() => <String, Object>{
    'preset': (preset ?? AudioPreset.standard).schluessel,
    'musik': musik,
    'effekte': effekte,
  };

  @override
  bool operator ==(Object other) =>
      other is ToneSettings &&
      other.musik == musik &&
      other.effekte == effekte;

  @override
  int get hashCode => Object.hash(musik, effekte);

  @override
  String toString() =>
      'ToneSettings(musik: $musik, effekte: $effekte, '
      'preset: ${preset?.schluessel})';
}
