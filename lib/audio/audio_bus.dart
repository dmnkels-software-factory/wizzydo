import 'dart:async';

import 'presets.dart';
import 'sound_backend.dart';
import 'tone_settings.dart';

/// Ein Punkt einer Lautstärke-Rampe (N9-3): nach [zeit] soll die Musik den
/// Pegel [lautstaerke] haben.
class AudioFadeStep {
  const AudioFadeStep(this.zeit, this.lautstaerke);

  /// Vergangene Zeit seit Rampen-Beginn.
  final Duration zeit;

  /// Ziel-Pegel dieses Schritts (0–1).
  final double lautstaerke;

  @override
  String toString() => 'AudioFadeStep(${zeit.inMilliseconds} ms, '
      '$lautstaerke)';
}

/// Sanfte Übergänge statt harter Schnitte (N9-3, Entwurf Abschnitt 3/6).
///
/// Die Rampen sind **reine Funktionen** (nur Interpolation, kein Timer, kein
/// Backend), damit Tests die Übergänge exakt prüfen können – analog zu den
/// Timer-Formeln der Spiele. Angewendet werden sie vom [AudioBus] über
/// `Timer.periodic`, also ohne Spieler neu zu instanziieren: Die Lautstärke
/// wird am laufenden Spieler interpoliert („rechnerisch“, Entwurf Abschnitt 6).
///
/// Zeiten (Entwurfs-Entscheidung im Rahmen der Risiko-Abwägung „kurzes
/// Crossfade-Fenster“):
/// - Einblenden 320 ms – wahrnehmbar weich, deutlich unter der 400-ms-Pumpen-
///   Toleranz der Abnahme beim App-Start.
/// - Ausblenden 160 ms – weich, aber kurz genug, dass der hörbare Stopp
///   zusammen mit dem abblendenden Ton kommt (kein „Nachklingen im Stillen“).
class AudioFade {
  AudioFade._();

  /// Dauer des Einblendens (Start der Musik, Pegelwechsel).
  static const Duration einfadeln = Duration(milliseconds: 320);

  /// Dauer des Ausblendens vor dem Stopp.
  static const Duration ausfadeln = Duration(milliseconds: 160);

  /// Abstand der Interpolationsschritte.
  static const Duration schrittweite = Duration(milliseconds: 40);

  /// Toleranz, ab der zwei Pegel als gleich gelten (keine Rampe nötig).
  static const double toleranz = 0.001;

  /// Rampe von [von] nach [nach] über [dauer] in Schritten von
  /// [schrittweite]. Erster Schritt liegt bei `schrittweite`, der letzte
  /// erreicht [nach] **exakt** und fällt auf ein Vielfaches der Schrittweite
  /// (die Dauer wird auf ganze Schritte gerundet). Bei Pegelgleichheit
  /// innerhalb der [toleranz] ist die Rampe leer – es gibt nichts zu blenden.
  static List<AudioFadeStep> ramp(
    double von,
    double nach, {
    Duration dauer = einfadeln,
  }) {
    if ((von - nach).abs() < toleranz) return const <AudioFadeStep>[];
    final schritte = dauer.inMilliseconds <= 0
        ? 1
        : (dauer.inMilliseconds / schrittweite.inMilliseconds).round();
    assert(
      schritte > 0,
      'Die Rampendauer muss mindestens eine Schrittweite '
      'umfassen.',
    );
    return List<AudioFadeStep>.generate(schritte, (index) {
      final nr = index + 1;
      final pegel = von + (nach - von) * nr / schritte;
      return AudioFadeStep(schrittweite * nr, pegel.clamp(0.0, 1.0).toDouble());
    });
  }
}

/// Zentraler Audio-Bus mit getrennten Kanalgruppen für Musik und Effekte
/// (N9, Entwurf Abschnitt 1/3).
///
/// Der Bus ist die einzige Schicht, die das [SoundBackend] berührt: Er
/// verstärkt die Basis-Pegel der Aufrufer mit den Kanal-Gains des aktuellen
/// [AudioPreset] und blendet Musik-Übergänge sanft (N9-3). Das An/Aus-Gating
/// übernimmt weiterhin der `AudioService` – der Bus spielt immer, wenn er
/// aufgerufen wird.
///
/// Kanäle:
/// - **Musik**: ein laufender Loop, dessen Pegel über `setLoopVolume`
///   interpoliert wird. Start = sofort da, aber leise (0) und hochblendend;
///   Stopp = runterblendend, erst dann `stopLoop`.
/// - **Effekte**: kurze One-Shots mit dem Preset-Gain des Effekt-Kanals –
///   der Kindergarten-Modus ändert ausschließlich diesen Pegel (N9-2).
class AudioBus {
  AudioBus({required this._backend, AudioPreset? preset})
    : _musikGain = (preset ?? AudioPreset.standard).musikGain,
      _effektGain = (preset ?? AudioPreset.standard).effektGain;

  final SoundBackend _backend;

  /// Kanal-Verstärkungen (0–1): Musik und Effekte getrennt (AP10: die beiden
  /// Regler des Eltern-Bereichs); bis dahin kamen sie nur aus dem Preset.
  double _musikGain;
  double _effektGain;

  /// Aktueller Musik-Pegel (letzter angewendeter Wert, 0 nach dem Start).
  double _musikPegel = 0;

  /// Basis-Pegel des laufenden Musik-Loops (vor dem Preset-Gain); 0 = keine
  /// Musik aktiv. Nur darüber lässt sich das Ziel nach einem Preset-Wechsel
  /// neu ausrechnen.
  double _musikBasis = 0;

  Timer? _musikBlende;

  /// Läuft gerade eine Abblendung auf Stopp? Dann darf kein neuer Pegel
  /// (z. B. Preset-Wechsel) die Blende abbrechen und den Stopp verschlucken.
  bool _musikStoppt = false;

  /// Generationsnummer der Musik-Starts (Issue #88 AP3): Jeder [startMusic]
  /// nimmt sich die nächste Nummer, [pauseMusic] und [stopMusic] erhöhen sie
  /// ebenfalls. Kommt der `startLoop` des Backends erst nach der Pause
  /// zurück (die Quelle lud noch), blendet der Bus nicht mehr hoch.
  int _startGeneration = 0;

  /// Die Musik ist für den Hintergrund pausiert ([pauseMusic]): kein
  /// Hochblenden, bis ein neuer [startMusic] sie wieder aufdreht.
  bool _pausiert = false;

  /// Verstärkung des Musik-Kanals (0–1).
  double get musikGain => _musikGain;

  /// Verstärkung des Effekt-Kanals (0–1).
  double get effektGain => _effektGain;

  /// Das Preset, dessen Werte genau den aktuellen Verstärkungen entsprechen;
  /// `null` bei einer eigenen Einstellung (Regler verschoben). Ein Wechsel
  /// läuft über [applyPreset] bzw. [setGains].
  AudioPreset? get preset => AudioPreset.ausGains(_musikGain, _effektGain);

  /// Ob die Musik läuft oder ihr Start lädt: seit [startMusic] ohne
  /// [pauseMusic]/[stopMusic] danach (Issue #88 AP3).
  bool get istAktiv => _musikBasis > 0 && !_musikStoppt && !_pausiert;

  /// Effekt-Pegel für eine Basis-Lautstärke unter der aktuellen
  /// Effekt-Verstärkung.
  double effektPegel(double basis) =>
      (basis * _effektGain).clamp(0.0, 1.0).toDouble();

  /// Startet die Musik [asset] zu Basis-Pegel [basis]: Der Loop ist sofort
  /// da, beginnt aber leise (0) und blendet auf den Ziel-Pegel hoch (N9-3).
  /// Lädt das Backend die Quelle noch, wenn [pauseMusic] oder [stopMusic]
  /// kommt (Issue #88 AP3), entfällt das Hochblenden – der Start gilt als
  /// abgebrochen.
  Future<void> startMusic(String asset, {required double basis}) async {
    _cancelFade();
    _musikStoppt = false;
    _pausiert = false;
    _musikPegel = 0;
    _musikBasis = basis;
    final generation = ++_startGeneration;
    await _backend.startLoop(asset, volume: 0);
    if (generation != _startGeneration || _pausiert) return;
    _rampeln(_zielPegel(basis));
  }

  /// Blendet die Musik auf Pegel 0 ab und stoppt sie erst danach (N9-3 –
  /// kein harter Schnitt). Läuft keine Musik (Pegel 0), wird sofort gestoppt.
  /// Ein noch ladender Start gilt ab hier als abgebrochen.
  Future<void> stopMusic() async {
    _startGeneration++;
    _pausiert = false;
    final rampe = AudioFade.ramp(_musikPegel, 0, dauer: AudioFade.ausfadeln);
    if (rampe.isEmpty) {
      _musikPegel = 0;
      _musikBasis = 0;
      _musikStoppt = false;
      await _backend.stopLoop();
      return;
    }
    _cancelFade();
    _musikStoppt = true;
    var nr = 0;
    _musikBlende = Timer.periodic(AudioFade.schrittweite, (timer) {
      final schritt = rampe[nr++];
      _musikPegel = schritt.lautstaerke;
      unawaited(_backend.setLoopVolume(schritt.lautstaerke));
      if (nr >= rampe.length) {
        _cancelFade();
        _musikPegel = 0;
        _musikBasis = 0;
        _musikStoppt = false;
        unawaited(_backend.stopLoop());
      }
    });
  }

  /// Pausiert die Musik (App in den Hintergrund, Issue #88 AP3) – ohne
  /// Blende, der Pegel bleibt am Spieler gespeichert. Ein Start, dessen
  /// `startLoop` noch aussteht, gilt als abgebrochen (Generationsnummer).
  /// Eine laufende Blende wird **nicht** abgebrochen: Schritte auf dem
  /// pausierten Spieler sind wirkungslos, aber ein pending Stopp bleibt
  /// garantiert (sonst würde die Musik nach dem Fortsetzen trotz „aus“
  /// wieder laufen).
  void pauseMusic() {
    _pausiert = true;
    _startGeneration++;
    unawaited(_backend.pauseLoop());
  }

  /// Spielt einen Effekt [asset] einmalig mit Preset-Gain des Effekt-Kanals.
  void playEffect(String asset, {required double basis}) {
    unawaited(_backend.play(asset, volume: effektPegel(basis)));
  }

  /// Lädt Effekte vor (Durchreiche an das Backend), damit der erste Ton
  /// ohne spürbare Latenz kommt.
  Future<void> preload(List<String> assets) => _backend.preload(assets);

  /// Wechselt das Preset **sofort** (N9-1, ohne App-Neustart):
  /// - Effekte spielen ab dem nächsten Aufruf mit dem neuen Gain.
  /// - Ändert sich der Musik-Gain, blendet der laufende Loop weich auf den
  ///    neuen Pegel (N9-3 „Musikwechsel“); die Musik bleibt dabei hörbar.
  void applyPreset(AudioPreset preset) =>
      setGains(musik: preset.musikGain, effekte: preset.effektGain);

  /// Setzt die Verstärkung beider Kanäle (AP10, Regler des Eltern-Bereichs):
  /// Effekte spielen ab dem nächsten Aufruf mit dem neuen Wert; ändert sich
  /// die Musik-Verstärkung, blendet der laufende Loop weich auf den neuen
  /// Pegel (ohne Neustart). Gleiche Werte ändern nichts (idempotent).
  void setGains({required double musik, required double effekte}) {
    final neueMusik = ToneSettings.klemme(musik);
    final neueEffekte = ToneSettings.klemme(effekte);
    if (neueMusik == _musikGain && neueEffekte == _effektGain) return;
    _effektGain = neueEffekte;
    if (neueMusik == _musikGain) return;
    _musikGain = neueMusik;
    if (_musikBasis > 0 && !_musikStoppt) {
      // Nur bei tatsächlich laufender Musik neu ausrichten (Ziel neu aus
      // Basis × neuem Gain rechnen) – und nie eine laufende Abblendung
      // auf den Stopp umbiegen.
      _rampeln(_zielPegel(_musikBasis));
    }
  }

  /// Ändert nur die Musik-Verstärkung (0–1).
  void setMusikGain(double gain) => setGains(musik: gain, effekte: _effektGain);

  /// Ändert nur die Effekt-Verstärkung (0–1).
  void setEffektGain(double gain) => setGains(musik: _musikGain, effekte: gain);

  /// Blended den Musik-Loop vom aktuellen Pegel auf [ziel] (Einblenden bzw.
  /// weicher Pegelwechsel). Für den Hintergrund pausierte Musik (Issue #88
  /// AP3) bekommt keine neue Blende – der nächste [startMusic] dreht sie
  /// wieder auf.
  void _rampeln(double ziel) {
    if (_pausiert) return;
    final rampe = AudioFade.ramp(_musikPegel, ziel);
    if (rampe.isEmpty) return;
    _cancelFade();
    var nr = 0;
    _musikBlende = Timer.periodic(AudioFade.schrittweite, (timer) {
      final schritt = rampe[nr++];
      _musikPegel = schritt.lautstaerke;
      unawaited(_backend.setLoopVolume(schritt.lautstaerke));
      if (nr >= rampe.length) _cancelFade();
    });
  }

  double _zielPegel(double basis) =>
      (basis * _musikGain).clamp(0.0, 1.0).toDouble();

  void _cancelFade() {
    _musikBlende?.cancel();
    _musikBlende = null;
  }

  /// Belegt laufende Blenden frei (Aufräumen beim Dispose des Dienstes).
  void dispose() => _cancelFade();
}
