import 'package:lernolino/audio/sound_backend.dart';

/// Test-Double für den [SoundBackend] (N6/N7, Entwurf Abschnitt 7): zeichnet
/// jeden Aufruf strukturiert auf, statt Sound auszugeben. So lassen sich
/// Sound-Kriterien headless prüfen (Anforderung 8 der Nachtrag-3-
/// Spezifikation) – inklusive Asset und Lautstärke. Seit N9 auch die
/// Blenden-Schritte (`setLoopVolume`) des Audio-Bus; seit Issue #88 AP3 das
/// Aufrufprotokoll der Musik-Schleife ([loopProtokoll]) und [istAktiv].
class RecordingSoundBackend implements SoundBackend {
  final List<BackendCall> calls = <BackendCall>[];

  /// Methoden der Musik-Schleife (für [loopProtokoll]).
  static const Set<String> loopMethoden = <String>{
    'startLoop',
    'setLoopVolume',
    'stopLoop',
    'pauseLoop',
    'resumeLoop',
  };

  /// Ob die Schleife läuft oder ihr Start lädt (seit `startLoop` ohne
  /// `pauseLoop`/`stopLoop` danach).
  bool _istAktiv = false;

  @override
  bool get istAktiv => _istAktiv;

  /// Aufrufprotokoll der Musik-Schleife in Reihenfolge (nur die Methoden
  /// aus [loopMethoden]) – Issue #88 AP3 prüft daran die Reihenfolge von
  /// `startLoop` und `pauseLoop`, nicht nur deren Anzahl.
  List<String> get loopProtokoll => calls
      .where((call) => loopMethoden.contains(call.method))
      .map((call) => call.method)
      .toList();

  /// Alle Effekt-Aufrufe (`play`) in Reihenfolge.
  List<BackendCall> get plays =>
      calls.where((call) => call.method == 'play').toList();

  /// Aufrufe einer bestimmten Methode in Reihenfolge.
  List<BackendCall> callsOf(String method) =>
      calls.where((call) => call.method == method).toList();

  /// Die zuletzt am laufenden Loop gesetzte Musik-Lautstärke.
  double get loopVolume {
    final blenden = callsOf('setLoopVolume');
    if (blenden.isNotEmpty) return blenden.last.volume!;
    final loops = callsOf('startLoop');
    return loops.isEmpty ? 0 : loops.last.volume!;
  }

  @override
  Future<void> startLoop(String asset, {required double volume}) async {
    calls.add(BackendCall('startLoop', asset: asset, volume: volume));
    _istAktiv = true;
  }

  @override
  Future<void> setLoopVolume(double volume) async {
    calls.add(BackendCall('setLoopVolume', volume: volume));
  }

  @override
  Future<void> stopLoop() async {
    calls.add(const BackendCall('stopLoop'));
    _istAktiv = false;
  }

  @override
  Future<void> pauseLoop() async {
    calls.add(const BackendCall('pauseLoop'));
    _istAktiv = false;
  }

  @override
  Future<void> resumeLoop() async {
    calls.add(const BackendCall('resumeLoop'));
    _istAktiv = true;
  }

  @override
  Future<void> play(String asset, {required double volume}) async {
    calls.add(BackendCall('play', asset: asset, volume: volume));
  }

  @override
  Future<void> preload(List<String> assets) async {
    calls.add(BackendCall('preload', assets: List<String>.of(assets)));
  }
}

/// Ein aufgezeichneter Backend-Aufruf.
class BackendCall {
  const BackendCall(this.method, {this.asset, this.volume, this.assets});

  final String method;

  /// Asset-Schlüssel (für `startLoop`/`play`).
  final String? asset;

  /// Lautstärke (für `startLoop`/`play`).
  final double? volume;

  /// Asset-Liste (für `preload`).
  final List<String>? assets;

  @override
  String toString() =>
      '$method(${asset ?? ''}${volume != null ? '@$volume' : ''}'
      '${assets != null ? '@$assets' : ''})';
}
