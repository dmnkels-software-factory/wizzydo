import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:io' show Directory, File, FileSystemException;

import 'package:path_provider/path_provider.dart'
    show getApplicationSupportDirectory;

import '../fehlerberichte/fehler_melder.dart';
import 'presets.dart';
import 'tone_settings.dart';

/// Meldet abgefangene Fehler der Ton-Einstellungs-Ablage (AP3) – im
/// Produktivbetrieb an Sentry (falls aktiv), in Tests frei injizierbar.
typedef ToneFehlerMelder = void Function(Object fehler, StackTrace stackTrace);

/// Persistiert die Ton-Einstellungen (N9-1: „bleibt gespeichert“): seit AP10
/// die Reglerwerte [ToneSettings] (Musik und Effekte getrennt), davor nur das
/// [AudioPreset] – beide in derselben Ablage (`audio_einstellungen.json`).
///
/// Der Store ist absichtlich minimal und injizierbar: Abnahme- und
/// Widget-Tests stecken ein [InMemoryAudioPresetStore] hinein (kein
/// Dateisystem, deterministisch), die App erzeugt einen
/// [FileAudioPresetStore]. Fehler dürfen das Verhalten nie ändern
/// (Projektkonvention seit N6, Anforderung 8): Gelesenes Ungültiges fällt
/// auf den Standard zurück, Schreibfehler ändern nichts – gemeldet werden
/// sie trotzdem ([FileAudioPresetStore.fehlerMelder]), damit sie nicht
/// unbemerkt bleiben.
abstract class AudioPresetStore {
  /// Zuletzt gespeichertes Preset; `null` = noch keins (Standard gilt) oder
  /// eine eigene Einstellung, die keinem Preset entspricht.
  Future<AudioPreset?> read();

  /// Legt [preset] dauerhaft ab (seine beiden Reglerwerte).
  Future<void> write(AudioPreset preset);

  /// Zuletzt gespeicherte Ton-Einstellungen; ohne Eintrag der Standard.
  /// Die Vorgabe leitet sich aus [read] ab (Store, die nur Presets kennen).
  Future<ToneSettings> readSettings() async =>
      ToneSettings.ausPreset(await read() ?? AudioPreset.standard);

  /// Legt die Ton-Einstellungen [ton] dauerhaft ab. Die Vorgabe schreibt nur
  /// das passende Preset (Store, die nur Presets kennen).
  Future<void> writeSettings(ToneSettings ton) =>
      write(ton.preset ?? AudioPreset.standard);
}

/// In-Memory-Implementierung (Tests, Testumgebung unter `flutter test`).
class InMemoryAudioPresetStore implements AudioPresetStore {
  InMemoryAudioPresetStore({AudioPreset? initial})
    : _ton = initial == null ? null : ToneSettings.ausPreset(initial);

  ToneSettings? _ton;

  @override
  Future<AudioPreset?> read() async => _ton?.preset;

  @override
  Future<void> write(AudioPreset preset) =>
      writeSettings(ToneSettings.ausPreset(preset));

  @override
  Future<ToneSettings> readSettings() async => _ton ?? ToneSettings.standard;

  @override
  Future<void> writeSettings(ToneSettings ton) async => _ton = ton;
}

/// Datei-basierte Persistenz: eine kleine JSON-Datei
/// (`audio_einstellungen.json`) im App-Support-Verzeichnis mit den Feldern
/// `musik`, `effekte` (Regler, AP10) und `preset` (Schlüssel des passenden
/// Presets – frühere App-Versionen lesen nur dieses Feld; Dateien ohne
/// Reglerwerte gelten mit den Werten ihres Presets).
///
/// Fehlt die Datei (erster Start, noch nie gespeichert), gilt der Standard –
/// ohne Fehler und ohne Meldung an die Fehlerberichte (Issue #89 AP3): Vor
/// dem Lesen wird die Existenz geprüft, sonst würde das Lesen eine
/// `FileSystemException` werfen, die wie ein echter Lesefehler bei Sentry
/// landete – auf jedem Gerät genau einmal, also nur Rauschen. Alle anderen
/// Fehler (kein Verzeichnis, beschädigter Inhalt, Schreiben) werden wie
/// bisher gemeldet.
///
/// `path_provider` ist als transitiver Bestandteil des freigegebenen
/// `audioplayers`-Plugins bereits im App-Bundle – die direkte Nutzung fügt
/// der APK nichts hinzu.
class FileAudioPresetStore implements AudioPresetStore {
  FileAudioPresetStore({
    Future<Directory> Function()? verzeichnis,
    ToneFehlerMelder? fehlerMelder,
  }) : _verzeichnis = verzeichnis ?? getApplicationSupportDirectory,
       _fehlerBremse = Fehlermeldebremse(
         hoechstzahl: 4,
         melden: fehlerMelder ?? meldeGefangenenFehler,
       );

  static const String dateiName = 'audio_einstellungen.json';

  /// Endung der Zwischendatei beim Schreiben (Issue #89 AP5): Erst wenn sie
  /// vollständig auf dem Speicher liegt, ersetzt sie die Zieldatei.
  static const String tmpEndung = '.tmp';

  final Future<Directory> Function() _verzeichnis;

  /// Je Vorgang (Verzeichnis, lesen, Regler lesen, schreiben) höchstens eine
  /// Meldung – eine volle Platte meldet sonst bei jedem Reglerschub. Der
  /// Empfänger ist der injizierte [ToneFehlerMelder] (Standard: die
  /// Fehlerberichte der App).
  final Fehlermeldebremse _fehlerBremse;

  /// Meldet [fehler] des [vorgang] mit dem Vorgang als technischem Kontext.
  void _melde(String vorgang, Object fehler, StackTrace stackTrace) {
    _fehlerBremse.melde(
      FehlerMitKontext(kontext: 'Ton-Einstellungen $vorgang', ursache: fehler),
      stackTrace,
      quelle: vorgang,
    );
  }

  Future<File?> _datei() async {
    try {
      final ordner = await _verzeichnis();
      return File('${ordner.path}/$dateiName');
    } on Exception catch (fehler, stackTrace) {
      // Kein Zugriff auf ein App-Verzeichnis (z. B. ungewöhnliche
      // Plattform): dauerhaft stiller Fallback auf den Standard.
      _melde('Verzeichnis', fehler, stackTrace);
      return null;
    }
  }

  /// Löscht eine Zwischendatei, die ein Absturz mitten im Speichern
  /// zurückgelassen hat – best effort. Die Zieldatei daneben ist unberührt
  /// und trägt den letzten vollständig gespeicherten Stand.
  Future<void> _raeumeTmpAuf(File datei) async {
    final tmp = File('${datei.path}$tmpEndung');
    try {
      if (await tmp.exists()) await tmp.delete();
    } on FileSystemException {
      // kein-fehlerbericht: Ein Rest stört nicht – das nächste Speichern
      // überschreibt ihn.
    }
  }

  @override
  Future<AudioPreset?> read() async {
    final datei = await _datei();
    if (datei == null) return null;
    try {
      // Erster Start: keine Datei → Standard, kein Fehler, keine Meldung
      // (Issue #89 AP3). Der Check steht im try: Scheitert er selbst
      // (z. B. keine Rechte), ist das ein echter Fehler und wird gemeldet.
      if (!await datei.exists()) return null;
      final ton = ToneSettings.ausJson(jsonDecode(await datei.readAsString()));
      // Unbekannter oder beschädigter Inhalt: `null` (der Aufrufer bleibt
      // beim Standard), eine eigene Einstellung ohne Preset ebenso.
      return ton?.preset;
    } on Exception catch (fehler, stackTrace) {
      _melde('lesen', fehler, stackTrace);
      return null;
    }
  }

  @override
  Future<void> write(AudioPreset preset) =>
      writeSettings(ToneSettings.ausPreset(preset));

  @override
  Future<ToneSettings> readSettings() async {
    final datei = await _datei();
    if (datei == null) return ToneSettings.standard;
    await _schreibvorgang;
    await _raeumeTmpAuf(datei);
    try {
      // Erster Start: keine Datei → Standard, still (siehe `read`).
      if (!await datei.exists()) return ToneSettings.standard;
      final roh = await datei.readAsString();
      return ToneSettings.ausJson(jsonDecode(roh)) ?? ToneSettings.standard;
    } on Exception catch (fehler, stackTrace) {
      // Beschädigte oder leere Datei: Standard, kein Crash.
      _melde('lesen (Regler)', fehler, stackTrace);
      return ToneSettings.standard;
    }
  }

  /// Der laufende Schreibvorgang: Schnelle Reglerschübe speichern strikt
  /// nacheinander, sonst griffen zwei auf dieselbe Zwischendatei zu.
  Future<void> _schreibvorgang = Future<void>.value();

  /// Speichert atomar (Issue #89 AP5): vollständig in eine Zwischendatei im
  /// selben Ordner schreiben, dann umbenennen. Ein Absturz mittendrin lässt
  /// den alten Stand stehen, statt die Datei halb geschrieben (und damit die
  /// Einstellung auf dem Standard) zurückzulassen.
  @override
  Future<void> writeSettings(ToneSettings ton) =>
      _schreibvorgang = _schreibvorgang.then((_) => _schreibe(ton));

  Future<void> _schreibe(ToneSettings ton) async {
    final datei = await _datei();
    if (datei == null) return;
    try {
      final tmp = File('${datei.path}$tmpEndung');
      await tmp.writeAsString(jsonEncode(ton.toJson()), flush: true);
      await tmp.rename(datei.path);
    } on FileSystemException catch (fehler, stackTrace) {
      // Schreibfehler (voll/berechtigungslos): Einstellung gilt weiter für
      // diese Sitzung, wird nur nicht überlebt.
      _melde('schreiben', fehler, stackTrace);
    }
  }
}
