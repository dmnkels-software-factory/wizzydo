import 'package:audioplayers/audioplayers.dart';

/// Roh-Spieler der Musik-Schleife hinter dem [AudioplayersBackend]
/// (Issue #88 AP3, Entwurf Abschnitt 3 „Abbruchlogik Musik“).
///
/// Die Abbruchlogik des Backends (Generationsnummer: Ein Start, dessen
/// Quelle noch lädt, wenn die Pause in den Hintergrund kommt, spielt nicht
/// los) muss ohne Audiogerät prüfbar sein. Dazu greift das Backend nur noch
/// über diese schmale Schnittstelle auf den Spieler zu: Auf dem Gerät ist es
/// der `AudioPlayer` des Plugins (`AudioplayersMusikPlayer`), in Tests ein
/// Fake, dessen `setSource` so lange hängt, bis der Test ihn freigibt.
abstract class MusikPlayer {
  /// Stellt den Spieler auf Endlosschleife.
  Future<void> setReleaseModeLoop();

  /// Lautstärke des Spielers (0–1).
  Future<void> setVolume(double volume);

  /// Lädt die Quelle [asset] (Asset-Schlüssel der App, Basis `assets/`).
  Future<void> setSource(String asset);

  /// Spielt los bzw. setzt an der pausierten Stelle fort.
  Future<void> resume();

  /// Pausiert; der Pegel bleibt am Spieler gespeichert.
  Future<void> pause();

  /// Stoppt und verwirft die Wiedergabe.
  Future<void> stop();
}

/// [MusikPlayer] auf Basis des `AudioPlayer` des Plugins `audioplayers`
/// (einzige Laufzeit-Abhängigkeit der Tonausgabe, Owner-Freigabe 21.11.).
class AudioplayersMusikPlayer implements MusikPlayer {
  AudioplayersMusikPlayer([AudioPlayer? player])
    : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  /// `AssetSource` erwartet Pfade relativ zum `assets/`-Präfix des Plugins.
  @override
  Future<void> setSource(String asset) => _player.setSource(
    AssetSource(asset.replaceFirst(RegExp('^assets/'), '')),
  );

  @override
  Future<void> setReleaseModeLoop() => _player.setReleaseMode(ReleaseMode.loop);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> resume() => _player.resume();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() => _player.stop();
}
