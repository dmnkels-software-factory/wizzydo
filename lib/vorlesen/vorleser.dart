/// Schnittstelle der Sprachausgabe (AP2 „Aufgaben automatisch vorlesen“).
///
/// Die Vorlese-Steuerung ([VorleseSteuerung]) spricht ausschließlich über
/// dieses Interface; die Geräte-Umsetzung ([GeraeteVorleser], Plugin
/// `flutter_tts`) und die stumme Test-Umsetzung ([StummVorleser]) sind
/// austauschbar. Damit laufen Unit- und Widget-Tests ohne Plattformkanal und
/// ohne Netz – die Offline-Eigenschaft ist strukturell: Der Vorleser öffnet
/// selbst keine Verbindung, er nutzt nur die Sprachausgabe des Geräts.
library;

/// Meldet einen bewusst abgefangenen Fehler der Sprachausgabe, ohne zu
/// werfen (Sentry, falls aktiv – siehe `meldeGefangenenFehler`).
typedef VorleseFehlerMelder = void Function(Object fehler, StackTrace stackTrace);

/// Sprachausgabe eines Textes.
abstract interface class Vorleser {
  /// Ob auf diesem Gerät eine deutsche Stimme zur Verfügung steht.
  ///
  /// Die Geräte-Umsetzung prüft das lazy beim ersten Vorlesen; `false` heißt,
  /// dass nichts gesprochen wird – die Steuerung zeigt dann einmal pro
  /// Sitzung einen Hinweis.
  bool get verfuegbar;

  /// Spricht [text] und endet, wenn die Wiedergabe fertig ist (oder vorher
  /// abgebrochen wurde). Eine laufende Wiedergabe wird ersetzt.
  Future<void> sprechen(String text);

  /// Bricht die laufende Wiedergabe ab; ohne laufende Wiedergabe kein Effekt.
  Future<void> stoppen();
}

/// Status des Einrichtens einer [SprachAusgabe] (Issue #88 AP4).
enum VorleserStatus {
  /// Noch kein Versuch abgeschlossen – auch während ein Versuch läuft.
  ungeprueft,

  /// Eingerichtet: Die Stimme steht, es wird gesprochen.
  bereit,

  /// Einrichten gescheitert – keine deutsche Stimme, ein Fehler der Engine
  /// oder die Zeitgrenze überschritten. Es wird nichts gesprochen, die App
  /// läuft ohne Stimme weiter; nächster Versuch erst mit dem nächsten
  /// Spielstart ([SprachAusgabe.sitzungBeginn]).
  fehlgeschlagen,
}

/// Sprachausgabe mit Zeitgrenze beim Einrichten (Issue #88 AP4; der Entwurf
/// nennt die Klasse „SprachAusgabe“): Ein [Vorleser], dessen Einrichten von
/// außen startbar ist und nach [einrichtenZeitgrenze] als gescheitert gilt.
///
/// Hängt das Einrichten (Sprachprüfung, Bindung an die Engine), darf die
/// Stimme keine Antwort-Timer der Spiele dauerhaft anhalten: Die
/// [VorleseSteuerung] zeigt `spricht`, solange [Vorleser.sprechen] läuft, und
/// Duell wie Schatzsuche lassen ihre Uhr in der Zeit stillstehen. Deshalb
/// endet ein gescheitertes Einrichten spätestens mit der Zeitgrenze, jeder
/// weitere [Vorleser.sprechen]-Aufruf ist ein No-op – die Timer laufen.
/// In derselben Sitzung wird nicht erneut versucht; der nächste Spielstart
/// ([sitzungBeginn]) erlaubt den nächsten Versuch.
abstract interface class SprachAusgabe implements Vorleser {
  /// Zeitgrenze für das gesamte Einrichten.
  Duration get einrichtenZeitgrenze;

  /// Status des Einrichtens.
  VorleserStatus get status;

  /// Laufende Nummer des aktuellen Versuchs: Jeder Versuch beginnt mit der
  /// nächsten Nummer (der erste mit 1), und auch ein Abbruch an der
  /// Zeitgrenze zählt weiter – ein Versuch, dessen Nummer nicht mehr
  /// aktuell ist, wird nach jedem Warten abgebrochen, eine Spätantwort der
  /// Engine ändert nichts mehr.
  int get versuchNr;

  /// Startet das Einrichten, falls noch kein Versuch läuft oder
  /// abgeschlossen ist, und endet spätestens mit [einrichtenZeitgrenze] –
  /// auch dann ohne zu werfen (der Fehlschlag steht in [status] und ist
  /// gemeldet). Entkoppelt vom Spiel aufrufbar (`unawaited`).
  Future<void> initialisieren();

  /// Neuer Spielstart: Nach einem Fehlschlag erlaubt er den nächsten Versuch
  /// ([initialisieren] richtet dann erneut ein); nach einem Erfolg oder
  /// während ein Versuch läuft geschieht nichts.
  void sitzungBeginn();
}

/// Stummer Vorleser für Tests: tut nichts, beendet jede Wiedergabe sofort und
/// meldet sich als verfügbar, damit unter `flutter test` (kein Plattformkanal,
/// keine Stimme) kein Hinweis erscheint und nichts hängen bleibt. Die
/// Kontrolle über Aufrufe übernimmt in Tests ein aufzeichnender Doppel.
class StummVorleser implements Vorleser {
  const StummVorleser();

  static const StummVorleser instance = StummVorleser();

  @override
  bool get verfuegbar => true;

  @override
  Future<void> sprechen(String text) async {}

  @override
  Future<void> stoppen() async {}
}
