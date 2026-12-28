import 'dart:async' show TimeoutException;

import 'package:flutter_tts/flutter_tts.dart';

import '../fehlerberichte/fehler_melder.dart';
import 'vorleser.dart';

/// Vorleser über die Sprachausgabe des Geräts (Plugin `flutter_tts`, AP2).
///
/// Offline: Die System-Engine (Android `TextToSpeech`) spricht den Text ohne
/// jede Netzverbindung; das Plugin lädt nichts nach. Eingerichtet wird beim
/// ersten [sprechen] („lazy“, kein Startblocker) oder früher, wenn ein Spiel
/// den Start über [initialisieren] anstößt: Sprache `de-DE`, Sprechrate 0,5,
/// Tonhöhe 1,15 (kindgerecht, Entwurf), eine deutsche **Offline**-Stimme
/// ([deutscheOfflineStimme]: Netzwerk-Stimmen werden nie gewählt, sie
/// sprächen ohne Internet ins Leere), und `awaitSpeakCompletion`, damit
/// [sprechen] endet, wenn der Satz zu Ende ist – daran hängen die
/// Antwort-Timer von Duell und Schatzsuche (siehe [VorleseSteuerung.sprechen]).
///
/// Fehlt eine deutsche Stimme oder scheitert die Einrichtung, steht
/// [status] auf [VorleserStatus.fehlgeschlagen], [verfuegbar] ist `false`
/// und es wird nichts gesprochen; die Steuerung zeigt dann ihren Hinweis.
/// Fehler der Engine werden gemeldet, nie geworfen – Vorlesen ist Komfort,
/// die App läuft ohne weiter.
///
/// **Zeitgrenze** (Issue #88 AP4, [SprachAusgabe]): Das gesamte Einrichten –
/// Sprachprüfung und Bindung an die Engine – hat höchstens
/// [einrichtenZeitgrenze] (3 s) Zeit. Hängt die Engine (Antwortet
/// `isLanguageAvailable` nie), gilt der Versuch als gescheitert: [sprechen]
/// endet, die Antwort-Timer der Spiele laufen weiter, die App läuft ohne
/// Stimme. Eine Spätantwort der Engine nach der Zeitgrenze ändert nichts
/// mehr (jeder Einrichtungsschritt prüft, ob sein Versuch noch aktuell ist).
/// In derselben Sitzung wird nicht erneut versucht; der nächste Spielstart
/// ([sitzungBeginn]) erlaubt den nächsten Versuch.
///
/// Mit [awaitSpeakCompletion] verwirft das Android-Plugin eine neue
/// Wiedergabe, solange eine alte läuft; deshalb stoppt [sprechen] zuerst.
/// Eine Wiedergabe endet spätestens nach [hoehstDauer] (Wachhund), damit ein
/// stummer Engine-Fehler keine Antwort-Timer blockiert; das Timeout wird wie
/// ein Fehler gemeldet. Fehler beim Einrichten (Zeitgrenze, Engine), Sprechen
/// und Stoppen werden höchstens [hoechstFehlerMeldungen] je Vorleser gemeldet
/// – ein Vorleser, dessen Engine bei jedem Text oder jedem Spielstart
/// versagt, flutet die Fehlerberichte nicht.
class GeraeteVorleser implements SprachAusgabe {
  GeraeteVorleser({
    FlutterTts? tts,
    this.fehlerMelder = meldeGefangenenFehler,
    this.einrichtenZeitgrenze = standardZeitgrenze,
  }) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  final VorleseFehlerMelder fehlerMelder;

  /// Sprache der Stimme.
  static const String sprache = 'de-DE';

  /// Sprechrate (0,0 langsam … 1,0 schnell; 0,5 = normal).
  static const double sprechRate = 0.5;

  /// Tonhöhe (1,0 = normal; leicht erhöht).
  static const double tonhoehe = 1.15;

  /// Höchstdauer einer Wiedergabe: 5 s Grundzeit plus 150 ms je Zeichen.
  static Duration hoehstDauer(String text) =>
      Duration(milliseconds: 5000 + 150 * text.length);

  /// Standard der Zeitgrenze fürs Einrichten (Annahme der Spezifikation,
  /// Issue #88: auf den Zielgeräten dauert das Einrichten deutlich unter
  /// einer Sekunde).
  static const Duration standardZeitgrenze = Duration(seconds: 3);

  /// Höchstzahl der Fehlermeldungen je Vorleser (Einrichten, Sprechen,
  /// Stoppen, Wachhund) – siehe [_melde].
  static const int hoechstFehlerMeldungen = 3;

  @override
  final Duration einrichtenZeitgrenze;

  VorleserStatus _status = VorleserStatus.ungeprueft;

  @override
  VorleserStatus get status => _status;

  /// Laufende Nummer des aktuellen Versuchs: Jeder Versuch und jeder Abbruch
  /// (Zeitgrenze) erhöht sie; ein Einrichtungsschritt gilt nur, solange die
  /// Nummer seines Versuchs die aktuelle ist ([_istAktuell]).
  int _versuchNr = 0;

  @override
  int get versuchNr => _versuchNr;

  /// Laufender Versuch (sein künftiges Ende); `null` nach [sitzungBeginn].
  Future<void>? _initialisierung;

  /// Zahl der [stoppen]-Aufrufe – merkt [sprechen], ob es während des
  /// Einrichtens gestoppt wurde (Screenwechsel): Dann spricht es nicht.
  int _stopps = 0;

  int _fehlerMeldungen = 0;

  /// Optimistisch, solange kein Versuch gescheitert ist (lazy beim ersten
  /// Vorlesen): Erst ein gescheitertes Einrichten heißt „keine Stimme“.
  @override
  bool get verfuegbar => _status != VorleserStatus.fehlgeschlagen;

  @override
  Future<void> initialisieren() => _initialisierung ??= _versuch();

  @override
  void sitzungBeginn() {
    if (_status != VorleserStatus.fehlgeschlagen) return;
    _status = VorleserStatus.ungeprueft;
    _initialisierung = null;
  }

  /// Ein Versuch: das Einrichten mit Zeitgrenze. Endet nie mit einem Fehler –
  /// ein Fehlschlag steht in [_status] und ist gemeldet.
  Future<void> _versuch() async {
    final versuch = ++_versuchNr;
    try {
      await _einrichten(versuch).timeout(einrichtenZeitgrenze);
    } on TimeoutException catch (fehler, stackTrace) {
      // Zeitgrenze überschritten: Der Versuch gilt als gescheitert, die App
      // läuft ohne Stimme weiter. Die laufende Nummer wandert weiter, damit
      // der hängende Versuch bei einer Spätantwort der Engine nach seinem
      // nächsten Warten abbricht (Issue #88 AP4).
      _versuchNr++;
      _status = VorleserStatus.fehlgeschlagen;
      _melde(fehler, stackTrace);
    }
  }

  /// Ob der Versuch [versuch] noch der aktuelle ist (nicht abgebrochen).
  bool _istAktuell(int versuch) => versuch == _versuchNr;

  /// Führt einen Einrichtungsschritt aus und sagt, ob der Versuch danach noch
  /// aktuell ist – eine Spätantwort nach der Zeitgrenze zählt nicht mehr.
  Future<bool> _schritt(int versuch, Future<dynamic> Function() aufruf) async {
    await aufruf();
    return _istAktuell(versuch);
  }

  Future<void> _einrichten(int versuch) async {
    try {
      final verfuegbar = await _tts.isLanguageAvailable(sprache) == true;
      if (!_istAktuell(versuch)) return;
      if (!verfuegbar) {
        // Keine deutsche Stimme ist kein Fehler – nur kein Vorlesen.
        _status = VorleserStatus.fehlgeschlagen;
        return;
      }
      if (!await _schritt(versuch, () => _tts.setLanguage(sprache))) return;
      if (!await _schritt(versuch, () => _tts.setSpeechRate(sprechRate))) {
        return;
      }
      if (!await _schritt(versuch, () => _tts.setPitch(tonhoehe))) return;
      // QUEUE_FLUSH: eine neue Wiedergabe ersetzt die laufende.
      if (!await _schritt(versuch, () => _tts.setQueueMode(0))) return;
      if (!await _schritt(versuch, () => _tts.awaitSpeakCompletion(true))) {
        return;
      }
      await _bevorzugeDeutscheStimme();
      if (!_istAktuell(versuch)) return;
      _status = VorleserStatus.bereit;
    } catch (fehler, stackTrace) {
      // Ein Fehler eines abgebrochenen Versuchs (Spätantwort): Dessen
      // Zeitgrenze ist bereits gemeldet, der Versuch gilt ohnehin nichts mehr.
      if (!_istAktuell(versuch)) return;
      _status = VorleserStatus.fehlgeschlagen;
      _melde(fehler, stackTrace);
    }
  }

  /// Wählt aus der Stimmliste der Engine eine deutsche Offline-Stimme für das
  /// Vorlesen ohne Internet (Anforderung 4) – oder `null`, wenn es keine gibt.
  ///
  /// Die Liste hat das Format des Android-Plugins (`FlutterTtsPlugin.kt`):
  /// `name`, `locale` (Sprachkürzel wie `de-DE`), `network_required` (`0`
  /// bzw. `1`) und `features` (Merkmale, Tab-getrennt). Eine Stimme kommt nur
  /// in Frage, wenn sie [istOfflineStimme] ist; unter diesen gewinnt genau
  /// `de-DE` gegen andere deutsche Locales (de-AT, de-CH), unter gleichen
  /// die zuerst gelistete. Netzwerk-Stimmen werden auch dann übergangen, wenn
  /// sie in der Liste hinter der lokalen Stimme stehen – sonst spräche die App
  /// offline ins Leere.
  static Map<dynamic, dynamic>? deutscheOfflineStimme(
    Iterable<dynamic> stimmen,
  ) {
    Map<dynamic, dynamic>? beste;
    var besterRang = -1;
    for (final stimme in stimmen) {
      if (stimme is! Map) continue;
      final rang = offlineStimmenRang(stimme);
      if (rang > besterRang) {
        beste = stimme;
        besterRang = rang;
      }
    }
    return beste;
  }

  /// Rang einer Stimme der Liste für die Wahl (je höher, desto besser):
  /// 1 = Offline-Stimme genau `de-DE`, 0 = Offline-Stimme einer anderen
  /// deutschen Locale, −1 = kommt nicht in Frage (kein Deutsch,
  /// Netzwerk-Stimme oder nicht installiert).
  static int offlineStimmenRang(Map<dynamic, dynamic> stimme) {
    final locale = '${stimme['locale'] ?? ''}'.trim().toLowerCase();
    if (locale != 'de' && !locale.startsWith('de-')) return -1;
    if (!istOfflineStimme(stimme)) return -1;
    return locale == sprache.toLowerCase() ? 1 : 0;
  }

  /// Ob eine Stimme der Liste offline und installiert ist – die Voraussetzung
  /// für das Vorlesen ohne Internet: keine Netzwerk-Stimme
  /// (`network_required` nicht `1`/`true`) und nicht als „notInstalled“
  /// gemeldet (`features`).
  static bool istOfflineStimme(Map<dynamic, dynamic> stimme) {
    final netzwerk = '${stimme['network_required'] ?? ''}'.trim().toLowerCase();
    if (netzwerk == '1' || netzwerk == 'true') return false;
    final merkmale = '${stimme['features'] ?? ''}'.toLowerCase();
    return !merkmale.contains('notinstalled');
  }

  /// Wählt unter den Stimmen der Engine eine deutsche **Offline**-Stimme
  /// (bevorzugt `de-DE`) – siehe [deutscheOfflineStimme]. Gibt es keine
  /// (nur Netzwerk-Stimmen), bleibt die Standardstimme der Sprache.
  /// Die Wahl ist Kür: Ein Fehler hier gilt nicht als Ausfall.
  Future<void> _bevorzugeDeutscheStimme() async {
    try {
      final stimmen = await _tts.getVoices;
      if (stimmen is! List) return;
      final beste = deutscheOfflineStimme(stimmen);
      if (beste == null) return;
      await _tts.setVoice(<String, String>{
        'name': '${beste['name'] ?? ''}',
        'locale': '${beste['locale'] ?? ''}',
      });
    } catch (fehler, stackTrace) {
      fehlerMelder(fehler, stackTrace);
    }
  }

  @override
  Future<void> sprechen(String text) async {
    final stopps = _stopps;
    await initialisieren();
    // Ohne Stimme nichts; und wurde während des Einrichtens gestoppt
    // (Screenwechsel), spricht der alte Text nicht los.
    if (_status != VorleserStatus.bereit || _stopps != stopps) return;
    try {
      await _tts.stop();
      await _tts
          .speak(text)
          .timeout(
            hoehstDauer(text),
            onTimeout: () {
              // Wachhund: die Engine meldet kein Ende – stoppen und
              // weitermachen; gemeldet wird die Störung über [_melde].
              _melde(
                TimeoutException(
                  'Sprachausgabe meldet kein Ende',
                  hoehstDauer(text),
                ),
                StackTrace.current,
              );
              return _tts.stop();
            },
          );
    } catch (fehler, stackTrace) {
      _melde(fehler, stackTrace);
    }
  }

  @override
  Future<void> stoppen() async {
    _stopps++;
    try {
      await _tts.stop();
    } catch (fehler, stackTrace) {
      _melde(fehler, stackTrace);
    }
  }

  /// Meldet einen Fehler beim Einrichten (Zeitgrenze, Engine), Sprechen und
  /// Stoppen – höchstens [hoechstFehlerMeldungen] je Vorleser: Scheitert die
  /// Engine bei jedem Text oder jedem Spielstart mit demselben Fehler, ist er
  /// nach diesen Meldungen bekannt; die Fehlerberichte werden nicht geflutet,
  /// der Vorleser versucht beim nächsten Spielstart weiter (ein
  /// vorübergehender Fehler bleibt dadurch ohne Folge).
  void _melde(Object fehler, StackTrace stackTrace) {
    if (_fehlerMeldungen >= hoechstFehlerMeldungen) return;
    _fehlerMeldungen++;
    fehlerMelder(fehler, stackTrace);
  }
}
