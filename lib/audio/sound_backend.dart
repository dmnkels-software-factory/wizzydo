/// Anbindung an ein konkretes Audiogerät (N6, Entwurf Abschnitt 3).
///
/// Die Schnittstelle ist bewusst schmal und ohne Flutter-/UI-Bezug, damit der
/// `AudioService` in `flutter test` ohne Audiogerät geprüft werden kann
/// (Anforderung 8 der Nachtrag-3-Spezifikation): Tests injizieren ein
/// aufzeichnendes Double ([SoundBackend] implementierend), die App auf dem
/// Gerät das Produktiv-Backend (`AudioplayersBackend`).
abstract class SoundBackend {
  /// Startet eine Endlosschleife ([asset]) mit fester Lautstärke [volume].
  ///
  /// Ein erneuter Aufruf ersetzt die laufende Schleife (gleicher Spieler).
  Future<void> startLoop(String asset, {required double volume});

  /// Ändert die Lautstärke der **laufenden** Schleife (N9-3: sanfte
  /// Übergänge). Der `AudioBus` interpoliert darüber seine Blenden-Rampen –
  /// ohne den Spieler neu zu instanziieren.
  Future<void> setLoopVolume(double volume);

  /// Stoppt die Schleife dauerhaft (Schalter „aus“).
  Future<void> stopLoop();

  /// Pausiert die Schleife (App in den Hintergrund, Issue #88 AP3). Ein
  /// Start, dessen Quelle bei diesem Aufruf noch lädt, gilt als abgebrochen:
  /// Nach dem Laden wird nicht losgespielt, der Zustand bleibt pausiert.
  Future<void> pauseLoop();

  /// Läuft nach [pauseLoop] an der pausierten Stelle weiter. Seit Issue #88
  /// AP3 startet der Audio-Dienst die Musik nach dem Hintergrund über einen
  /// neuen [startLoop] (auch ein abgebrochener Start kommt so sicher wieder
  /// in Gang); die Methode bleibt Teil der Schnittstelle.
  Future<void> resumeLoop();

  /// Ob die Schleife läuft oder ihr Start gerade lädt – seit [startLoop]
  /// ohne [pauseLoop]/[stopLoop] danach und ohne gescheiterten Start
  /// (Issue #88 AP3). Ein abgebrochener Start ist nicht aktiv.
  bool get istAktiv;

  /// Spielt einen kurzen Effekt ([asset]) einmalig mit Lautstärke [volume].
  Future<void> play(String asset, {required double volume});

  /// Lädt Effekte vor, damit der erste Ton ohne spürbare Latenz kommt.
  Future<void> preload(List<String> assets);
}

/// Backend ohne Wirkung (N6, Entwurf Abschnitt 1).
///
/// Dient als stiller Fallback: unter `flutter test` (kein Audiogerät) und für
/// isolierte Widget-Tests, die keinen Sound prüfen. Backend-Fehler dürfen das
/// Spielverhalten nie ändern (Nachtrag-3-Spezifikation, Anforderung 8).
class NoopSoundBackend implements SoundBackend {
  const NoopSoundBackend();

  static const NoopSoundBackend instance = NoopSoundBackend();

  @override
  Future<void> startLoop(String asset, {required double volume}) async {}

  @override
  Future<void> setLoopVolume(double volume) async {}

  @override
  Future<void> stopLoop() async {}

  @override
  Future<void> pauseLoop() async {}

  @override
  Future<void> resumeLoop() async {}

  @override
  bool get istAktiv => false;

  @override
  Future<void> play(String asset, {required double volume}) async {}

  @override
  Future<void> preload(List<String> assets) async {}
}
