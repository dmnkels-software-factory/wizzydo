import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Generiert die Audio-Assets des Prototyps (Nachtrag 3, N6/N7).
///
/// Alle Klänge werden **synthetisch und deterministisch** erzeugt (kein
/// Zufall, keine Encoder-Abhängigkeit, lizenzneutral – Entwurf N6/N7,
/// Abschnitt 5): reines PCM/WAV 16 bit mono, von Flutter/Android direkt
/// abspielbar. Die App benutzt im Betrieb nur die committeten Dateien –
/// dieses Werkzeug ist deren Quelle:
///
/// ```sh
/// dart run tool/generate_audio.dart
/// ```
///
/// Erzeugt in `assets/audio/`:
/// - `bgm_loop.wav`  ruhige Pentatonik-Schleife, 13 s, 22,05 kHz, nahtlos
///                   (Crossfade des Endes in den Anfang), deutlich leiser
///                   konfiguriert als die Effekte (Verhältnis über Lautstärke
///                   im AudioService, nicht in der Datei)
/// - `snap.wav`      marimba-artiger Doppelton E5→A5, 140 ms, 44,1 kHz (N7-1)
/// - `wrong.wav`     weicher tiefer Doppelschlag ~A3, 220 ms (N7-2) – kein
///                   harter Fehlerton
/// - `solved.wav`    Arpeggio-Fanfare C5–E5–G5–C6 mit Funkel-Glissando,
///                   ~1,1 s (N7-3)
///
/// Danach die Dateien committen; Vollständigkeit und Format prüft
/// `test/audio_assets_test.dart` in jedem Lauf.
void main() {
  Directory('assets/audio').createSync(recursive: true);

  _writeWav('assets/audio/bgm_loop.wav', _generateBgm(), sampleRate: 22050);
  _writeWav('assets/audio/snap.wav', _generateSnap(), sampleRate: 44100);
  _writeWav('assets/audio/wrong.wav', _generateWrong(), sampleRate: 44100);
  _writeWav('assets/audio/solved.wav', _generateSolved(), sampleRate: 44100);

  stdout.writeln('Audio-Assets geschrieben nach assets/audio/.');
}

// -- Klangsynthese ------------------------------------------------------------

const double _tau = 2 * math.pi;

double _sin(double freq, double t) => math.sin(_tau * freq * t);

/// Sanfter Attack/Release-Hüllkurve: linear rein, exponentiell raus.
double _attackDecay(double t, double attack, double decay) {
  if (t < 0) return 0;
  if (t < attack) return t / attack;
  return math.exp(-(t - attack) / decay);
}

/// Ruhige Hintergrundmusik (N6): ~72 BPM, C-Dur-Pentatonik, Akkord-Pad
/// C–F–Am–G, weiche Sinus-/Triangel-Anteile, keine Percussion. Die Schleife
/// ist nahtlos: Die letzten 250 ms blenden gleichstark in den Anfang über.
List<double> _generateBgm() {
  const rate = 22050;
  const duration = 13.0;
  const fade = 0.25;

  // Akkord-Pad: je 3,25 s, eine Oktave tief angesetzt (ruhig, weich).
  const chords = <List<double>>[
    <double>[130.81, 164.81, 196.00], // C  (C3 E3 G3)
    <double>[174.61, 220.00, 261.63], // F  (F3 A3 C4)
    <double>[220.00, 261.63, 329.63], // Am (A3 C4 E4)
    <double>[196.00, 246.94, 293.66], // G  (G3 B3 D4)
  ];
  final chordLength = duration / chords.length; // 3,25 s
  const padAttack = 0.7;
  const padRelease = 0.9;

  // Melodie: 8 Pentatonik-Töne über die Schleife (Notenraster 1,625 s).
  const melody = <double>[523.25, 659.26, 880.00, 783.99, 659.26, 523.25, 587.33, 659.26];
  final noteStep = duration / melody.length;
  const noteLength = 1.35;

  final sampleCount = (duration * rate).round();
  final samples = List<double>.filled(sampleCount, 0);

  for (var i = 0; i < sampleCount; i++) {
    final t = i / rate;
    var value = 0.0;

    // Pad: Akkord je Abschnitt, an den Kanten weich ein-/ausgeblendet, damit
    // der Wechsel nicht klackt.
    final chordIndex = (t / chordLength).floor() % chords.length;
    final chordT = t - chordIndex * chordLength;
    double padEnv;
    if (chordT < padAttack) {
      padEnv = chordT / padAttack;
    } else if (chordT > chordLength - padRelease) {
      padEnv = (chordLength - chordT) / padRelease;
    } else {
      padEnv = 1;
    }
    padEnv = padEnv.clamp(0.0, 1.0);
    for (final freq in chords[chordIndex]) {
      value += 0.11 * padEnv * _sin(freq, t);
    }

    // Melodie: eine Note je Rasterfeld, triangel-ähnlich (Grundton + kleine
    // Obertöne), weicher Attack, langer Ausklang.
    final noteIndex = (t / noteStep).floor() % melody.length;
    final noteT = t - noteIndex * noteStep;
    if (noteT < noteLength) {
      final freq = melody[noteIndex];
      final env = _attackDecay(noteT, 0.06, 0.55);
      value +=
          0.16 *
          env *
          (_sin(freq, t) + 0.18 * _sin(2 * freq, t) + 0.05 * _sin(3 * freq, t));
    }

    samples[i] = value;
  }

  // Nahtlose Schleife: Ende blendet gleichstark in den Anfang über.
  final fadeSamples = (fade * rate).round();
  final looped = List<double>.of(samples);
  for (var i = 0; i < fadeSamples; i++) {
    final w = i / fadeSamples;
    looped[i] = samples[i] * w + samples[sampleCount - fadeSamples + i] * (1 - w);
  }

  return _normalize(looped, 0.5);
}

/// Positiver Einrast-Ton (N7-1): marimba-artiger Doppelton E5 → A5, 140 ms.
List<double> _generateSnap() {
  const rate = 44100;
  const duration = 0.14;
  final sampleCount = (duration * rate).round();
  final samples = List<double>.filled(sampleCount, 0.0);

  void marimba(double freq, double start) {
    for (var i = (start * rate).round(); i < sampleCount; i++) {
      final t = i / rate - start;
      final env = _attackDecay(t, 0.004, 0.045);
      samples[i] +=
          env *
          (_sin(freq, t) +
              0.28 * _sin(2 * freq, t) * math.exp(-t / 0.02) +
              0.1 * _sin(4 * freq, t) * math.exp(-t / 0.012));
    }
  }

  marimba(659.26, 0); // E5
  marimba(880.00, 0.055); // A5 – ein kurzer „Doppeltipp“
  return _normalize(samples, 0.8);
}

/// Weicher Klang bei Fehlablage (N7-2): tiefer Sinus-Doppelschlag ~A3
/// (220 Hz), 220 ms – sanftes Attack/Release, keine harten Obertöne.
List<double> _generateWrong() {
  const rate = 44100;
  const duration = 0.22;
  final sampleCount = (duration * rate).round();
  final samples = List<double>.filled(sampleCount, 0.0);

  void softHit(double freq, double start) {
    for (var i = (start * rate).round(); i < sampleCount; i++) {
      final t = i / rate - start;
      final env = _attackDecay(t, 0.015, 0.07);
      samples[i] += env * (_sin(freq, t) + 0.07 * _sin(2 * freq, t));
    }
  }

  softHit(220, 0); // A3
  softHit(220, 0.105);
  return _normalize(samples, 0.55);
}

/// Erfolgsklang (N7-3): fröhliche Arpeggio-Fanfare C5–E5–G5–C6 mit
/// Funkel-Glissando, ~1,1 s – passend zur Feier.
List<double> _generateSolved() {
  const rate = 44100;
  const duration = 1.1;
  final sampleCount = (duration * rate).round();
  final samples = List<double>.filled(sampleCount, 0.0);

  void bell(double freq, double start, double amp) {
    for (var i = (start * rate).round(); i < sampleCount; i++) {
      final t = i / rate - start;
      final env = _attackDecay(t, 0.005, 0.18);
      samples[i] +=
          amp *
          env *
          (_sin(freq, t) + 0.3 * _sin(2 * freq, t) + 0.12 * _sin(3 * freq, t));
    }
  }

  // Arpeggio aufwärts.
  bell(523.25, 0.00, 0.55); // C5
  bell(659.26, 0.12, 0.55); // E5
  bell(783.99, 0.24, 0.55); // G5
  bell(1046.50, 0.36, 0.6); // C6 – Zielton, etwas länger/lauter

  // Funkel-Glissando: schnelle Pentatonik-Blips nach oben.
  const sparkle = <double>[1046.50, 1174.66, 1318.51, 1567.98, 1760.00, 2093.00];
  for (var i = 0; i < sparkle.length; i++) {
    final start = 0.55 + i * 0.055;
    for (var j = (start * rate).round(); j < sampleCount; j++) {
      final t = j / rate - start;
      final env = _attackDecay(t, 0.003, 0.05);
      samples[j] += 0.22 * env * _sin(sparkle[i], t);
    }
  }

  return _normalize(samples, 0.85);
}

// -- Hilfen -------------------------------------------------------------------

/// Hebt die Spur auf Zielpegel [peak] (gleichmäßige Aussteuerung, kein Clip).
List<double> _normalize(List<double> samples, double peak) {
  var max = 0.0;
  for (final value in samples) {
    max = math.max(max, value.abs());
  }
  if (max == 0) return samples;
  final gain = peak / max;
  return [for (final value in samples) value * gain];
}

/// Schreibt PCM-16-Mono-WAV (RIFF, 44-Byte-Header).
void _writeWav(String path, List<double> samples, {required int sampleRate}) {
  final dataLength = samples.length * 2;
  final bytes = ByteData(44 + dataLength);

  void ascii(int offset, String text) {
    for (var i = 0; i < text.length; i++) {
      bytes.setUint8(offset + i, text.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  bytes.setUint32(4, 36 + dataLength, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little); // PCM-Blockgröße
  bytes.setUint16(20, 1, Endian.little); // PCM
  bytes.setUint16(22, 1, Endian.little); // mono
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(28, sampleRate * 2, Endian.little); // byte rate
  bytes.setUint16(32, 2, Endian.little); // block align
  bytes.setUint16(34, 16, Endian.little); // bits per sample
  ascii(36, 'data');
  bytes.setUint32(40, dataLength, Endian.little);

  for (var i = 0; i < samples.length; i++) {
    final clipped = samples[i].clamp(-1.0, 1.0);
    bytes.setInt16(44 + i * 2, (clipped * 32767).round(), Endian.little);
  }

  File(path).writeAsBytesSync(bytes.buffer.asUint8List());
}
