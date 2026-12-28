import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart';

import 'audio_bus.dart';
import 'audio_preset_store.dart';
import 'presets.dart';
import 'sound_backend.dart';
import 'tone_settings.dart';

/// Zentraler, UI-unabhängiger Audio-Dienst (N6/N7, seit N9 auf dem
/// [AudioBus] mit getrennten Kanalgruppen Musik/Effekte).
///
/// Eine Instanz lebt in der App-Wurzel und wird per `AudioScope`
/// (InheritedNotifier, analog `ProgressScope`) bereitgestellt. Der Dienst
/// steuert die Hintergrundmusik-Schleife und die Spiel-Sounds, hält den
/// gemeinsamen An/Aus-Zustand ([isOn], Standard: an) und seit N9 das
/// Lautstärke-Preset ([preset], dauerhaft über den [AudioPresetStore]).
/// Das Gating übernimmt **nur** dieser Dienst: Das Flame-Game feuert seine
/// Cues immer, unabhängig vom Schalter.
///
/// N9-„generalüberholt“ heißt hier: Alle Übergänge laufen weich über den
/// Bus (Start leise + hochblendend, Stopp abblendend, Preset-Wechsel ohne
/// Neustart), während die öffentliche Schnittstelle für die Szenen gleich
/// bleibt – keine Aufrufstelle musste sich ändern.
///
/// Issue #88 AP3 („MusikLeitung“ des Entwurfs): Im Hintergrund ist die Musik
/// stumm – [pauseForBackground] pausiert sie und bricht einen noch laufenden
/// Start ab (Generationsnummer, siehe [_startGeneration]); [resumeFromBackground]
/// startet sie neu, sofern sie vor dem Hintergrund laufen sollte und der
/// Schalter an ist. Die Musik hängt nur am Hintergrundwechsel, nicht an der
/// Pausensteuerung der Spiele (Eltern-Bereich, Bottom-Sheet).
class AudioService extends ChangeNotifier {
  AudioService({
    required SoundBackend backend,
    AudioPresetStore? presetStore,
    bool startOn = true,
  }) : _bus = AudioBus(backend: backend),
       _store = presetStore ?? InMemoryAudioPresetStore(),
       _isOn = startOn;

  final AudioBus _bus;
  final AudioPresetStore _store;

  bool _isOn;

  /// Bewacht das einmalige Laden des gespeicherten Presets (beim ersten
  /// Musikstart); danach gilt der gespeicherte Stand app-weit.
  Future<void>? _presetLadeVorgang;

  /// Lautstärke der Hintergrundmusik – „deutlich leiser als die Effekte“
  /// (Anforderung 1), quantifiziert als Verhältnis ≤ 0,4 (Entwurf N6).
  static const double bgmVolume = 0.30;

  /// Lautstärke der Soundeffekte (Referenzwert 1,0). Der Effekt-Kanal-Gain
  /// des aktiven Presets multipliziert diesen Wert (N9: Standard 1,0,
  /// Kindergarten-Modus 0,45).
  static const double effectVolume = 1.0;

  /// Oberes Verhältnis BGM : Effekt (Entwurf N6, Abschnitt 7 – per Test
  /// gesichert: `bgmVolume <= maxBgmShare * effectVolume`). Gilt in jedem
  /// Preset, da beide Kanäle denselben Basis-Pegel skaliern.
  static const double maxBgmShare = 0.4;

  /// Asset-Schlüssel der Hintergrundmusik-Schleife (Basis: `assets/audio/`).
  static const String bgmAsset = 'assets/audio/bgm_loop.wav';

  /// Asset-Schlüssel des positiven Einrast-Tons (N7-1).
  static const String snapAsset = 'assets/audio/snap.wav';

  /// Asset-Schlüssel des weichen Klangs bei Fehlablage (N7-2).
  static const String wrongAsset = 'assets/audio/wrong.wav';

  /// Asset-Schlüssel des Erfolgsklangs beim gelösten Puzzle (N7-3).
  static const String solvedAsset = 'assets/audio/solved.wav';

  /// Alle Audio-Assets des Prototyps (Vollständigkeits-/Offline-Check).
  static const List<String> allAssets = <String>[
    bgmAsset,
    snapAsset,
    wrongAsset,
    solvedAsset,
  ];

  /// Nur die kurzen Effekte (fürs Vorladen nach dem ersten Frame).
  static const List<String> effectAssets = <String>[
    snapAsset,
    wrongAsset,
    solvedAsset,
  ];

  /// Schalterzustand: Standard ist an (Anforderung 5); nicht persistiert.
  bool get isOn => _isOn;

  /// Ob die Musik laufen soll (Issue #88 AP3): Der Schalter ist an und die
  /// Schleife wurde mindestens einmal gestartet (`startBgm`, `toggle` an);
  /// „aus“ beendet das. Nur dann pausiert der Hintergrundwechsel (`pauseLoop`)
  /// und startet die Rückkehr die Musik neu (`startLoop`) – im Aus-Zustand
  /// passiert im Hintergrund nichts.
  bool _musikSollLaufen = false;

  /// Die App ist im Hintergrund (Issue #88 AP3): Der Dienst hält die Musik
  /// an und bricht laufende Starts ab, bis [resumeFromBackground] sie neu
  /// startet.
  bool _hintergrund = false;

  /// Zählt jede Start-Anforderung und jeden Abbruch (Hintergrundwechsel).
  /// Ein Start, der nach dem Laden des gespeicherten Ton-Stands mit einer
  /// älteren Nummer weiterläuft, ist überholt und ruft kein `startLoop` mehr
  /// auf – so startet die Musik auch bei langsamem Laden nie im Hintergrund.
  int _startGeneration = 0;

  /// Ob die Musik wegen des Hintergrundwechsels pausiert ist (Issue #88 AP3,
  /// Test-Sicht): nur bei laufender bzw. startender Musik; im Aus-Zustand
  /// bleibt es `false`.
  bool get musikPausiert => _hintergrund && _musikSollLaufen;

  /// Aktives Lautstärke-Preset (N9-1). Bis zum ersten Laden aus dem Store
  /// gilt [AudioPreset.standard]. `null`, wenn die Regler des Eltern-Bereichs
  /// ein eigenes Wertepaar ergeben (AP10).
  AudioPreset? get preset => _bus.preset;

  /// Ton-Einstellungen (AP10): Verstärkung von Musik und Effekten (je 0–1).
  ToneSettings get ton =>
      ToneSettings(musik: _bus.musikGain, effekte: _bus.effektGain);

  /// Hat jemand seit dem Start einen Regler oder ein Preset verändert? Dann
  /// überschreibt der (asynchrone) Ladevorgang aus dem Store nichts mehr.
  bool _tonGeaendert = false;

  /// Wechselt das Lautstärke-Preset (N9-1): wirkt **sofort** – ohne
  /// App-Neustart und ohne Unterbrechung der laufenden Musik – und wird
  /// dauerhaft im [AudioPresetStore] gespeichert.
  ///
  /// Der Kindergarten-Modus senkt nur den Effekt-Kanal (N9-2); der
  /// Musik-Kanal bleibt unverändert. Listener (Einstellungs-Oberfläche)
  /// werden sofort informiert.
  Future<void> setPreset(AudioPreset neuesPreset) =>
      setTon(ToneSettings.ausPreset(neuesPreset));

  /// Übernimmt die Ton-Einstellungen [ton] (AP10, Eltern-Bereich): beide
  /// Kanäle sofort, Listener werden informiert, der Stand wird dauerhaft
  /// gespeichert. Ein unveränderter Stand wird nicht erneut geschrieben.
  Future<void> setTon(ToneSettings ton) async {
    if (ton == this.ton) return;
    _tonGeaendert = true;
    _bus.setGains(musik: ton.musik, effekte: ton.effekte);
    notifyListeners();
    await _store.writeSettings(this.ton);
  }

  /// Verschiebt den Musik-Regler (AP10): wirkt sofort am laufenden Loop,
  /// ohne Listener zu informieren und ohne zu speichern – während einer
  /// Regler-Bewegung ruft die Oberfläche das bei jedem Zwischenwert; mit dem
  /// Loslassen folgt [tonSpeichern].
  void setMusik(double wert) {
    _tonGeaendert = true;
    _bus.setMusikGain(wert);
  }

  /// Verschiebt den Effekt-Regler (AP10), siehe [setMusik]: der nächste
  /// Klang kommt bereits mit dem neuen Pegel.
  void setEffekte(double wert) {
    _tonGeaendert = true;
    _bus.setEffektGain(wert);
  }

  /// Schließt eine Regler-Bewegung ab (AP10): informiert die Oberfläche und
  /// speichert den aktuellen Stand dauerhaft.
  Future<void> tonSpeichern() async {
    notifyListeners();
    await _store.writeSettings(ton);
  }

  /// Stellt sicher, dass der gespeicherte Ton-Stand geladen wird (spätestens
  /// mit dem ersten Musikstart; der Eltern-Bereich ruft es beim Öffnen).
  Future<void> ladeTon() => _presetLadeVorgang ??= _ladeTon();

  /// Ob das gespeicherte Preset bereits eingearbeitet ist (spätestens nach
  /// dem ersten Musikstart).
  bool get presetGeladen => _presetLadeVorgang != null;

  /// Startet die Hintergrundmusik (App-Start, nach dem ersten Frame) und
  /// lädt die Effekte vor. Vor dem Musikstart wird einmalig das gespeicherte
  /// Preset geladen, damit der erste Ton schon richtig balanciert ist. Bei
  /// ausgeschaltetem Sound bleibt es still. Ist die App gerade im
  /// Hintergrund (Issue #88 AP3), startet die Musik erst mit der Rückkehr.
  void startBgm() {
    unawaited(_bus.preload(effectAssets));
    // Der gespeicherte Ton-Stand gilt ab dem ersten Frame – auch bei
    // ausgeschaltetem Ton (der Eltern-Bereich zeigt ihn sonst erst später).
    unawaited(ladeTon());
    if (!_isOn) return;
    _musikSollLaufen = true;
    unawaited(_starteMusikMitGespeichertemPreset());
  }

  /// Schaltet Musik **und** Effekte gemeinsam um (Anforderung 5): Aus
  /// blendet die Musik sanft ab und stoppt sie erst danach (N9-3); An
  /// startet die Schleife ohne App-Neustart neu – weich einblendend.
  Future<void> toggle() async {
    if (_isOn) {
      _isOn = false;
      _musikSollLaufen = false;
      notifyListeners();
      await _bus.stopMusic();
    } else {
      _isOn = true;
      _musikSollLaufen = true;
      notifyListeners();
      await _starteMusikMitGespeichertemPreset();
    }
  }

  /// Pausiert die Musik, wenn die App in den Hintergrund geht (Issue #88
  /// AP3) – hängt am App-Lifecycle, nicht an der Pausensteuerung der Spiele
  /// (bei offenem Eltern-Bereich spielt die Musik weiter). Ein noch laufender
  /// Musikstart – das Laden des Ton-Stands oder der Quelle – wird
  /// abgebrochen: Nach dem Laden kommt kein `startLoop` mehr, nach dem
  /// `pauseLoop` kein `setLoopVolume`. Idempotent: Die Android-Kette
  /// inactive → hidden → paused pausiert genau einmal.
  void pauseForBackground() {
    if (_hintergrund) return;
    _hintergrund = true;
    _startGeneration++;
    if (!_musikSollLaufen) return;
    _bus.pauseMusic();
  }

  /// Kehrt die App zurück (Issue #88 AP3), startet die Musik neu, wenn sie
  /// vor dem Hintergrund laufen sollte und der Schalter noch an ist
  /// (`startLoop`, weich einblendend – auch ein abgebrochener Start kommt so
  /// sicher in Gang); sonst bleibt es still. Ohne vorherigen Hintergrund
  /// passiert nichts.
  void resumeFromBackground() {
    if (!_hintergrund) return;
    _hintergrund = false;
    if (!_musikSollLaufen || !_isOn) return;
    unawaited(_starteMusikMitGespeichertemPreset());
  }

  /// Kurzer positiver Ton beim Einrasten eines Teils (N7-1).
  void snap() => _playEffect(snapAsset);

  /// Weicher Klang bei Fehlablage (N7-2) – bewusst kein harter Fehlerton.
  void wrong() => _playEffect(wrongAsset);

  /// Erfolgsklang beim gelösten Puzzle (N7-3), synchron zum Erfolgsmoment.
  void solved() => _playEffect(solvedAsset);

  void _playEffect(String asset) {
    if (!_isOn) return;
    _bus.playEffect(asset, basis: effectVolume);
  }

  /// Lädt einmalig das gespeicherte Preset und startet dann die Musik –
  /// auch beim Wiedereinschalten über [toggle] wird das Laden nur einmal
  /// gefahren und danach der app-weite Stand verwendet.
  ///
  /// Issue #88 AP3: Kam während des Ladens der Hintergrundwechsel (oder
  /// wurde der Ton aus- und wieder eingeschaltet), ist dieser Start überholt
  /// und ruft kein `startLoop` mehr – die Musik würde sonst im Hintergrund
  /// losspielen. Die Rückkehr ([resumeFromBackground]) startet sie neu.
  Future<void> _starteMusikMitGespeichertemPreset() async {
    final generation = ++_startGeneration;
    final laden = _presetLadeVorgang ??= _ladeTon();
    await laden;
    if (generation != _startGeneration || !_isOn || _hintergrund) return;
    await _bus.startMusic(bgmAsset, basis: bgmVolume);
  }

  Future<void> _ladeTon() async {
    final gespeichert = await _store.readSettings();
    // Hat die Familie inzwischen selbst gestellt, gewinnt ihre Wahl.
    if (_tonGeaendert) return;
    if (gespeichert != ton) {
      _bus.setGains(musik: gespeichert.musik, effekte: gespeichert.effekte);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _bus.dispose();
    super.dispose();
  }
}
