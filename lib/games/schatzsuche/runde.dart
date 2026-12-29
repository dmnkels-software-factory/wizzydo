import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../mathe/aufgabe.dart';
import '../../mathe/fehlerzaehlung.dart';
import '../../mathe/generator.dart';
import '../../mathe/lernstand.dart';

/// Phase einer Schatzsuche-Runde.
enum SchatzRundenPhase {
  /// Der „Zauberspruch“ der aktuellen Truhe ist gestellt.
  frage,

  /// Truhe offen: automatischer Lauf zur nächsten Station (5 s).
  wechsel,

  /// Letzte Truhe offen: Runde vorbei, [SchatzRunde.ergebnis] steht.
  abgeschlossen,
}

/// Ergebnis einer Antwort (kein Punktabzug bei `falsch` – nur neuer Versuch).
///
/// Seit „Mehrfach-Tipps zählen nicht als Fehler“ (Issue 86) kommt ein
/// folgenloses Ergebnis dazu, das weder als Versuch zählt noch den Lernstand
/// meldet: `wiederholt` – die getippte falsche Option wurde in dieser Aufgabe
/// schon gezählt (gleiche Regel wie im Mathe-Markt). Der Screen zeigt dafür
/// nur das Hinweis-Banner.
enum AntwortErgebnis { richtig, falsch, wiederholt }

/// Ergebnis einer abgeschlossenen Runde (Entwurf, Abschnitt 3).
///
/// XP: 1 je geöffneter Truhe + 2 Rundenbonus. Sterne nach Erfolgsquote
/// (≥ 50 % → 1, ≥ 80 % → 2, 100 % → 3).
@immutable
class RundenErgebnis {
  const RundenErgebnis({
    required this.klasse,
    required this.truhenZahl,
    required this.geoeffneteTruhen,
    required this.versuche,
    required this.xp,
    required this.sterne,
    required this.dauerSekunden,
  });

  /// Klassenstufe, für die die Runde gestellt wurde.
  final int klasse;

  /// Truhen der Runde (6/6/7/8 je Klasse).
  final int truhenZahl;

  /// Geöffnete Truhen (= richtige Antworten).
  final int geoeffneteTruhen;

  /// Gezählte Versuche: jede richtige Antwort und jede **neue** falsche
  /// Antwort. Wiederholte Tipps auf dieselbe falsche Option zählen nicht
  /// (Issue 86), abgelaufene Zeitfenster auch nicht (Issue #2) – beides senkt
  /// die Sterne nicht.
  final int versuche;

  /// XP der Runde (1 je Truhe + 2 Rundenbonus).
  final int xp;

  /// Sterne 0–3.
  final int sterne;

  /// Vergangene Spielzeit der Runde in Sekunden.
  final double dauerSekunden;

  /// Erfolgsquote 0..1 (richtig / Versuche).
  double get quote => versuche == 0 ? 0 : geoeffneteTruhen / versuche;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RundenErgebnis &&
          other.klasse == klasse &&
          other.truhenZahl == truhenZahl &&
          other.geoeffneteTruhen == geoeffneteTruhen &&
          other.versuche == versuche &&
          other.xp == xp &&
          other.sterne == sterne &&
          other.dauerSekunden == dauerSekunden;

  @override
  int get hashCode =>
      Object.hash(klasse, truhenZahl, geoeffneteTruhen, versuche, xp, sterne);

  @override
  String toString() =>
      'RundenErgebnis($geoeffneteTruhen/$truhenZahl Truhen, $sterne Sterne, '
      '$xp XP, Quote ${(quote * 100).round()} %)';
}

/// Reine Rundenlogik der Zahlen-Schatzsuche (N10).
///
/// Die ganze Runde ist **zeitgesteuert über [tick]** – keine echten Timer.
/// Damit läuft sie deterministisch in Unit-Tests und unter `fakeAsync` in
/// Widget-Tests (Entwurf, Abschnitt 1: injizierbare Zeit). Die Klassenstufe
/// wird beim Start eingefroren (Truhenzahl und Zeitfenster folgen der
/// Formel); Antworten des Kindes werden über den [antwortMelder] an den
/// gemeinsamen Lernstand in `lib/progress` gemeldet, sodass die **nächste**
/// Runde schwerer wird, sobald der Lernstand steigt (Entscheid A) – und
/// leichter, sobald er nach wiederholten Fehlern sinkt (AP5). Ein
/// abgelaufenes Zeitfenster wird nicht gemeldet (AP5).
///
/// Mehrfach-Tipps zählen nicht als Fehler (Issue 86, AP2): Jede falsche Option
/// wird pro Aufgabe (Truhe) höchstens einmal an den Lernstand gemeldet –
/// `RundenFehlerzaehler` in `lib/mathe/`, eine Instanz je Aufgabe, die mit
/// ihr entsteht und verworfen wird. Ein wiederholter Tipp auf dieselbe
/// falsche Option ergibt [AntwortErgebnis.wiederholt]: kein Versuch, keine
/// Meldung; die Regeln des Lernstands bleiben unverändert.
class SchatzRunde extends ChangeNotifier {
  SchatzRunde({
    required int klasse,
    MatheGenerator? generator,
    math.Random? rng,
    this.antwortMelder,
    this.familien,
  }) : klasse = klasse.clamp(Lernstand.minStufe, Lernstand.maxKlasse),
       _generator = generator ?? const MatheGenerator(),
       _rng = rng ?? math.Random(),
       truhenZahl = truhenZahlFuerKlasse(klasse) {
    _neueAufgabe();
  }

  /// Stufe der Runde (beim Start eingefroren): Einstiegsstufe 0 (Vorschule,
  /// Plus bis 10) oder Klassenstufe 1..4.
  final int klasse;

  /// Anzahl der Truhen/Stationen dieser Runde.
  final int truhenZahl;

  /// Truhen je Klassenstufe: 6 / 6 / 7 / 8 (Entwurf, Abschnitt 4).
  static int truhenZahlFuerKlasse(int klasse) =>
      const <int>[6, 6, 7, 8][(klasse - 1).clamp(0, 3)];

  /// Zeitfenster je Truhe (Entwurf, Abschnitt 4):
  /// `max(10 s, 26 s − 2 s · Truhe − 1,5 s · (Klasse − 1))` – der Zeitdruck
  /// steigt also im Rundenverlauf und mit der Klasse.
  static double fensterFuerTruhe({required int index, required int klasse}) {
    final stufe = (klasse - 1).clamp(0, 3);
    return math.max(10.0, 26 - 2.0 * index - 1.5 * stufe);
  }

  /// Dauer des automatischen Laufs zur nächsten Station.
  static const double wechselDauer = 5.0;

  /// Plan-Rundendauer: alle Zeitfenster + alle Übergänge. Liegt für jede
  /// Klasse im Korridor 120–180 s (Kriterium N10-1, Entwurf Abschnitt 4).
  static double rundenDauerSekunden(int klasse) {
    final truhen = truhenZahlFuerKlasse(klasse);
    var summe = truhen * wechselDauer;
    for (var i = 0; i < truhen; i++) {
      summe += fensterFuerTruhe(index: i, klasse: klasse);
    }
    return summe;
  }

  /// Sterne nach Erfolgsquote: ≥ 50 % → 1, ≥ 80 % → 2, 100 % → 3.
  static int sterneFuerQuote(double quote) {
    if (quote >= 1.0) return 3;
    if (quote >= 0.8) return 2;
    if (quote >= 0.5) return 1;
    return 0;
  }

  /// XP einer Runde: 1 je geöffneter Truhe + 2 Rundenbonus.
  static int xpFuerRunde(int geoeffneteTruhen) => geoeffneteTruhen + 2;

  final MatheGenerator _generator;
  final math.Random _rng;

  /// Meldet jede Antwort des Kindes an den gemeinsamen Lernstand
  /// (lib/progress). Ein abgelaufenes Zeitfenster wird **nicht** gemeldet
  /// (AP5, Issue 37): Wer zu langsam ist, hat nicht falsch gerechnet –
  /// das Zeitfenster zählt weder auf- noch abwärts.
  final void Function(bool richtig)? antwortMelder;

  /// Angefragte Aufgabenfamilien; Standard: [MatheGenerator.rechenFamilien].
  final Set<Aufgabenfamilie>? familien;

  /// Merkliste der gezählten falschen Antworten der aktuellen Aufgabe (Issue
  /// 86): Jede falsche Option zählt pro Truhe höchstens einmal. Mit jeder
  /// neuen Aufgabe entsteht eine frische Instanz (auch nach einem Abstieg ist
  /// die Merkliste leer); ein abgelaufenes Zeitfenster bringt **dieselbe**
  /// Aufgabe erneut – die Merkliste gilt dann weiter.
  late RundenFehlerzaehler _fehlerzaehler;

  /// 0-basierter Index der aktuellen Truhe.
  int get station => _station;
  int _station = 0;

  /// Aktuelle Phase der Runde.
  SchatzRundenPhase get phase => _phase;
  SchatzRundenPhase _phase = SchatzRundenPhase.frage;

  /// Aufgabe der aktuellen Truhe (der „Zauberspruch“).
  MatheAufgabe? aufgabe;

  /// Restzeit des aktuellen Zeitfensters in Sekunden.
  double get restZeit => _restZeit;
  double _restZeit = 0;

  /// Volles Zeitfenster der aktuellen Truhe (für die Fackel-Anzeige).
  double get fenster => _fenster;
  double _fenster = 0;

  /// Restzeit des laufenden Stationswechsels.
  double get wechselRest => _wechselRest;
  double _wechselRest = 0;

  /// Gezählte Versuche: richtige Antworten und neue falsche Antworten –
  /// wiederholte Tipps auf dieselbe falsche Option zählen nicht (Issue 86),
  /// abgelaufene Zeitfenster auch nicht (Issue #2).
  int get versuche => _versuche;
  int _versuche = 0;

  /// Geöffnete Truhen (= richtige Antworten).
  int get geoeffneteTruhen => _geoeffnet;
  int _geoeffnet = 0;

  /// Vergangene Rundenzeit in Sekunden.
  double get dauerSekunden => _dauer;
  double _dauer = 0;

  /// Ergebnis der Runde – gesetzt, sobald [phase] `abgeschlossen` ist.
  RundenErgebnis? ergebnis;

  // ---- Spielablauf ----------------------------------------------------------

  /// Beantwortet die aktuelle Aufgabe mit dem Optionswert [wahl].
  ///
  /// Richtig: Truhe springt auf, Runde wechselt nach [wechselDauer] zur
  /// nächsten Station (oder schließt ab). Falsch: freundlicher Anreiz, kein
  /// Punktabzug, dieselbe Aufgabe bleibt gestellt (Kriterium N10-2).
  ///
  /// Zählregel (Issue 86, Entwurf Abschnitt 3): Option richtig →
  /// [AntwortErgebnis.richtig] (unverändert). Option falsch und in dieser
  /// Aufgabe noch nicht gezählt → [AntwortErgebnis.falsch]: ein Versuch, eine
  /// Meldung an den Lernstand. Option falsch, aber schon gezählt →
  /// [AntwortErgebnis.wiederholt]: kein Versuch, keine Meldung.
  AntwortErgebnis antworten(int wahl) {
    final frage = aufgabe;
    if (frage == null || _phase != SchatzRundenPhase.frage) {
      return AntwortErgebnis.falsch;
    }
    if (wahl == frage.antwort) {
      _versuche++;
      _geoeffnet++;
      antwortMelder?.call(true);
      _wechselRest = wechselDauer;
      _phase = SchatzRundenPhase.wechsel;
      _abschliessenNachWechsel = _station >= truhenZahl - 1;
      notifyListeners();
      return AntwortErgebnis.richtig;
    }
    // Meldet die falsche Option und ruft dabei – nur bei einer neuen – den
    // Lernstand auf; die Welt braucht von einer Wiederholung nichts zu wissen
    // (kein notifyListeners), der Screen reagiert auf das Ergebnis.
    if (!_fehlerzaehler.melde(wahl)) {
      return AntwortErgebnis.wiederholt;
    }
    _versuche++;
    notifyListeners();
    return AntwortErgebnis.falsch;
  }

  bool _abschliessenNachWechsel = false;

  /// Treibt die Runde zeitlich an (injektierbare Zeit, Entwurf Abschnitt 1).
  ///
  /// Läuft das Zeitfenster der aktuellen Truhe ab, kommt **dieselbe Aufgabe
  /// unverändert erneut** (Entwurf, Abschnitt 4) – kein Straf-Mechanismus,
  /// nur ein freundlich neu entzündetes Zeitfenster. Der Ablauf zählt weder
  /// als Versuch noch als Fehler (Issue #2): Nachdenken kostet keine Sterne
  /// und zeigt keinen Hinweis; nur falsche Antworten zählen (AP5: kein Abstieg
  /// durch Zeitdruck).
  void tick(double dt) {
    if (_phase == SchatzRundenPhase.abgeschlossen || dt <= 0) return;
    _dauer += dt;
    switch (_phase) {
      case SchatzRundenPhase.frage:
        _restZeit -= dt;
        if (_restZeit <= 0) {
          // Zeitfenster abgelaufen: gleiche Aufgabe, neues Fenster – nur für
          // das Glühen der Truhe. Kein Versuch (Issue #2), keine Meldung an
          // den Lernstand (AP5).
          _restZeit = _fenster;
          notifyListeners();
        }
      case SchatzRundenPhase.wechsel:
        _wechselRest -= dt;
        if (_wechselRest <= 0) {
          if (_abschliessenNachWechsel) {
            _abschliessen();
          } else {
            _station++;
            _phase = SchatzRundenPhase.frage;
            _neueAufgabe();
          }
        }
      case SchatzRundenPhase.abgeschlossen:
        break;
    }
  }

  void _abschliessen() {
    _phase = SchatzRundenPhase.abgeschlossen;
    ergebnis = RundenErgebnis(
      klasse: klasse,
      truhenZahl: truhenZahl,
      geoeffneteTruhen: _geoeffnet,
      versuche: _versuche,
      xp: xpFuerRunde(_geoeffnet),
      sterne: sterneFuerQuote(_versuche == 0 ? 0 : _geoeffnet / _versuche),
      dauerSekunden: _dauer,
    );
    notifyListeners();
  }

  void _neueAufgabe() {
    aufgabe = _generator.erzeuge(klasse: klasse, familien: familien, rng: _rng);
    // Neue Aufgabe → leere Merkliste: Jede falsche Option zählt pro Truhe
    // höchstens einmal (Issue 86, Anforderung 7).
    _fehlerzaehler = RundenFehlerzaehler(antwortMelder: antwortMelder);
    _fenster = fensterFuerTruhe(index: _station, klasse: klasse);
    _restZeit = _fenster;
    notifyListeners();
  }

  /// Nur für Tests: beantwortet die aktuelle Aufgabe richtig (echter Pfad
  /// über [antworten], gleiches Muster wie `PuzzleGame.debugCompletePuzzle`).
  @visibleForTesting
  void debugLoeseTruhe() {
    final frage = aufgabe;
    if (frage != null) antworten(frage.antwort);
  }
}
