import 'package:audioplayers/audioplayers.dart';

import '../fehlerberichte/fehler_melder.dart';
import 'musik_player.dart';
import 'sound_backend.dart';

/// Produktions-Backend auf Basis des vom Owner freigegebenen Plugins
/// `audioplayers` (Freigabe 21.11., 10:37 – einzige neue Laufzeit-Abhängigkeit
/// von Nachtrag 3).
///
/// Aufbau (Entwurf N6/N7, Abschnitt 1/3):
/// - Hintergrundmusik: **ein** Spieler im Loop-Release-Modus, gestreamt –
///   pro Frame nicht berührt. Seit Issue #88 AP3 greift das Backend über die
///   Schnittstelle [MusikPlayer] auf ihn zu (auf dem Gerät
///   [AudioplayersMusikPlayer], in Tests ein Fake) und bricht einen Start,
///   dessen Quelle noch lädt, über eine Generationsnummer ab: `startLoop`
///   erhöht sie, `pauseLoop`/`stopLoop` ebenfalls – lädt der Start noch, wenn
///   die Pause kommt (App in den Hintergrund), wird nach dem Laden die Nummer
///   geprüft, und es wird nicht losgespielt.
/// - Effekte: kleiner Pool (2 Spieler je Effekt, Round-Robin) im
///   Low-Latency-Modus, vorgeladen – schnelle Wiederholungen schneiden sich
///   nicht gegenseitig ab und der BGM-Spieler bleibt unberührt.
///
/// Jede Methode fängt Fehler ab: Fehlt das Audiogerät oder scheitert
/// die Initialisierung, degradiert das Backend zum No-Op – das Spielverhalten
/// ändert sich dadurch nie (Anforderung 8). Der abgefangene Fehler wird an
/// die Fehlerberichte gemeldet (AP3 „Bewusst abgefangene Fehler“), je Vorgang
/// höchstens einmal: Scheitert das Gerät bei jedem Ton, ist die Ursache nach
/// der ersten Meldung bekannt, und die Berichte werden nicht geflutet.
class AudioplayersBackend implements SoundBackend {
  /// [musikPlayer] ist die Test-Seam der Abbruchlogik (Issue #88 AP3): `null`
  /// → der `AudioPlayer` des Plugins.
  AudioplayersBackend({MusikPlayer? musikPlayer})
    : _bgm = musikPlayer ?? AudioplayersMusikPlayer();

  /// Spieler je Effekt (Entwurf N7: Pool ≥ 2, Risiko 2).
  static const int effectPoolSize = 2;

  /// Zahl der Vorgänge, deren erster Fehlschlag gemeldet wird (je Vorgang
  /// einer): startLoop, setLoopVolume, stopLoop, pauseLoop, resumeLoop, play,
  /// preload.
  static const int hoechstFehlerMeldungen = 7;

  final MusikPlayer _bgm;
  final Map<String, List<AudioPlayer>> _effectPool = <String, List<AudioPlayer>>{};
  final Map<String, int> _nextPick = <String, int>{};

  /// Bremse der Fehlermeldungen (je Vorgang höchstens eine).
  final Fehlermeldebremse _fehlerBremse = Fehlermeldebremse(
    hoechstzahl: hoechstFehlerMeldungen,
  );

  /// Generationsnummer der Musik-Schleife (Issue #88 AP3): Jeder `startLoop`
  /// nimmt sich die nächste Nummer, `pauseLoop` und `stopLoop` erhöhen sie
  /// ebenfalls. Ein Start, der nach dem Laden eine andere Nummer vorfindet,
  /// ist überholt und spielt nicht los.
  int _startGeneration = 0;

  /// Der Hintergrundwechsel hat die Schleife pausiert; der nächste
  /// `startLoop`/`resumeLoop` hebt es auf.
  bool _pausiert = false;

  /// Die Schleife läuft oder ihr Start lädt (siehe [istAktiv]).
  bool _aktiv = false;

  @override
  bool get istAktiv => _aktiv;

  /// Ob die Schleife durch [pauseLoop] pausiert ist (Test-Sicht auf den
  /// Endzustand der Abbruchlogik).
  bool get istPausiert => _pausiert;

  /// `AssetSource` erwartet Pfade relativ zum `assets/`-Präfix des Plugins.
  AssetSource _sourceFor(String assetKey) =>
      AssetSource(assetKey.replaceFirst(RegExp('^assets/'), ''));

  /// Meldet einen abgefangen Fehler des [vorgang] an die Fehlerberichte –
  /// mit dem Vorgang als technischem Kontext, ohne Wartezeit.
  void _melde(String vorgang, Object fehler, StackTrace stackTrace) {
    _fehlerBremse.melde(
      FehlerMitKontext(kontext: 'Audio $vorgang', ursache: fehler),
      stackTrace,
      quelle: vorgang,
    );
  }

  @override
  Future<void> startLoop(String asset, {required double volume}) async {
    final generation = ++_startGeneration;
    _pausiert = false;
    _aktiv = true;
    try {
      await _bgm.setReleaseModeLoop();
      await _bgm.setVolume(volume);
      await _bgm.setSource(asset);
      if (generation != _startGeneration || _pausiert) {
        // Pause (Hintergrund), Stopp oder neuer Start während des Ladens:
        // stumm bleiben – der Zustand gehört dem neueren Aufruf.
        return;
      }
      await _bgm.resume();
    } on Object catch (fehler, stackTrace) {
      // Still zum No-Op degradieren (siehe Klassendokumentation).
      if (generation == _startGeneration) _aktiv = false;
      _melde('startLoop', fehler, stackTrace);
    }
  }

  @override
  Future<void> setLoopVolume(double volume) async {
    try {
      await _bgm.setVolume(volume);
    } on Object catch (fehler, stackTrace) {
      _melde('setLoopVolume', fehler, stackTrace);
    }
  }

  @override
  Future<void> stopLoop() async {
    _startGeneration++;
    _pausiert = false;
    _aktiv = false;
    try {
      await _bgm.stop();
    } on Object catch (fehler, stackTrace) {
      _melde('stopLoop', fehler, stackTrace);
    }
  }

  @override
  Future<void> pauseLoop() async {
    _startGeneration++;
    _pausiert = true;
    _aktiv = false;
    try {
      await _bgm.pause();
    } on Object catch (fehler, stackTrace) {
      _melde('pauseLoop', fehler, stackTrace);
    }
  }

  @override
  Future<void> resumeLoop() async {
    _pausiert = false;
    _aktiv = true;
    try {
      await _bgm.resume();
    } on Object catch (fehler, stackTrace) {
      _melde('resumeLoop', fehler, stackTrace);
    }
  }

  @override
  Future<void> play(String asset, {required double volume}) async {
    try {
      final player = _pooledPlayer(asset);
      await player.stop();
      await player.setVolume(volume);
      await player.play(_sourceFor(asset));
    } on Object catch (fehler, stackTrace) {
      _melde('play', fehler, stackTrace);
    }
  }

  @override
  Future<void> preload(List<String> assets) async {
    for (final asset in assets) {
      try {
        for (final player in _poolFor(asset)) {
          await player.setSource(_sourceFor(asset));
        }
      } on Object catch (fehler, stackTrace) {
        _melde('preload', fehler, stackTrace);
      }
    }
  }

  List<AudioPlayer> _poolFor(String asset) => _effectPool.putIfAbsent(asset, () {
    return List<AudioPlayer>.generate(
      effectPoolSize,
      (_) => AudioPlayer()..setPlayerMode(PlayerMode.lowLatency),
    );
  });

  AudioPlayer _pooledPlayer(String asset) {
    final pool = _poolFor(asset);
    final index = (_nextPick[asset] ?? 0) % pool.length;
    _nextPick[asset] = index + 1;
    return pool[index];
  }
}
