import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../mathe/aufgabe.dart';
import '../../mathe/generator.dart';
import '../../mathe/lernstand.dart';
import 'liga.dart';

/// Phase eines Duells (N12).
enum DuellPhase {
  /// Aufgabe gestellt: Das Kind darf tippen, der Drache rechnet nach.
  frage,

  /// Das Kind hat richtig: kurz gefeiert, dann kommt die nächste Aufgabe.
  erfolg,

  /// Der Drache holt den Stern der Aufgabe – nach seinem Treffer (Time-out)
  /// oder nach einer falschen Antwort des Kindes (AP3): kurz gezeigt, dann
  /// geht es weiter.
  drache,

  /// Das Duell ist entschieden, [DuellRunde.ergebnis] steht.
  abgeschlossen,
}

/// Ergebnis einer Antwort des Kindes.
///
/// `falsch` kostet seit AP3 (Issue 37) die laufende Aufgabe: Der Stern geht
/// sofort an den Drachen – in derselben Phase und Darstellung wie sein
/// Treffer nach Time-out ([DuellPhase.drache]). Punkte bleiben, die Serie
/// beginnt von vorn; die Antwort geht wie jede andere an den Lernstand.
enum DuellAntwortErgebnis { richtig, falsch }

/// Ergebnis eines abgeschlossenen Duells (N12, Entwurf Abschnitt 3).
///
/// XP: 3 je Sieg (Entwurf: „Duell 3 je Sieg“) – eine Niederlage against den
/// freundlichen Drachen ändert nichts am Fortschritt (keine Bestrafung).
@immutable
class DuellErgebnis {
  const DuellErgebnis({
    required this.klasse,
    required this.liga,
    required this.sieg,
    required this.kindSterne,
    required this.dracheSterne,
    required this.punkte,
    required this.richtige,
    required this.versuche,
    required this.level,
    required this.besteSerie,
  });

  /// Klassenstufe, für die die Aufgaben gestellt wurden.
  final int klasse;

  /// Liga, in der das Duell ausgetragen wurde.
  final DuellLiga liga;

  /// Ob das Kind gewonnen hat (wer zuerst 5 Sterne hat).
  final bool sieg;

  /// Sterne (Punkte im Duell-Sinne) des Kindes.
  final int kindSterne;

  /// Sterne des Drachen.
  final int dracheSterne;

  /// Gesammelte Punkte des Kindes inkl. Streak-Multiplikator.
  final int punkte;

  /// Richtige Antworten des Kindes.
  final int richtige;

  /// Alle Antworten des Kindes inkl. Wiederholungen.
  final int versuche;

  /// Erreichtes Frage-Level (1-basiert).
  final int level;

  /// Längste Serie richtiger Antworten in Folge.
  final int besteSerie;

  /// XP des Duells (3 bei Sieg, sonst 0).
  int get xp => sieg ? DuellRunde.xpFuerSieg : 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DuellErgebnis &&
          other.klasse == klasse &&
          other.liga == liga &&
          other.sieg == sieg &&
          other.kindSterne == kindSterne &&
          other.dracheSterne == dracheSterne &&
          other.punkte == punkte &&
          other.richtige == richtige &&
          other.versuche == versuche &&
          other.level == level &&
          other.besteSerie == besteSerie;

  @override
  int get hashCode => Object.hash(
    klasse,
    liga,
    sieg,
    kindSterne,
    dracheSterne,
    punkte,
    richtige,
    versuche,
    level,
    besteSerie,
  );

  @override
  String toString() =>
      'DuellErgebnis(${sieg ? "Sieg" : "Niederlage"}, $kindSterne:$dracheSterne '
      'Sterne, $punkte Punkte, Level $level, XP $xp)';
}

/// Reine Duell-Logik (N12): Wer zuerst [punkteZiel] Sterne hat, gewinnt.
///
/// Wie Schatzsuche und Markt ist das Duell **zeitgesteuert über [tick]** –
/// keine echten Timer, deterministisch in Unit-Tests und unter `fakeAsync`
/// (Entwurf, Abschnitt 1). Der Drache ist ein KI-Gegner: Er tippt nach
/// [drachenVerzoegerung] eine Antwort an, die mit [drachenTrefferQuote]
/// (steigend mit der Liga) richtig ist. Eine falsche Antwort des Kindes
/// kostet die laufende Aufgabe (AP3, Issue 37: Raten darf nicht zum Sieg
/// führen): Der Stern geht sofort an den Drachen, dargestellt genau wie sein
/// Treffer nach Time-out. Kein Punktabzug, die Serie beginnt von vorn.
/// Eine Aufgabe kommt nie zweimal unmittelbar hintereinander.
class DuellRunde extends ChangeNotifier {
  DuellRunde({
    required int klasse,
    required int ligaIndex,
    MatheGenerator? generator,
    math.Random? rng,
    this.antwortMelder,
  }) : klasse = klasse.clamp(Lernstand.minStufe, MatheGenerator.maxKlasse),
       liga = DuellLiga.fuerIndex(ligaIndex.clamp(0, DuellLiga.anzahl - 1)),
       _generator = generator ?? const MatheGenerator(),
       _rng = rng ?? math.Random() {
    _neueAufgabe();
  }

  /// Sterne zum Sieg („Runde: wer zuerst 5 Punkte“, Entwurf Abschnitt 4).
  static const int punkteZiel = 5;

  /// Basis-Punkte je richtiger Antwort (× Streak-Multiplikator).
  static const int basisPunkte = 10;

  /// XP je Sieg (Entwurf Abschnitt 3: „Duell 3 je Sieg“).
  static const int xpFuerSieg = 3;

  /// Dauer des kurzen Feierns nach einem Treffer (Kind oder Drache).
  static const double erfolgDauer = 1.4;

  /// Wann der Drache tippt (Issue 9 AP1, „Umsetzung bitte genau so“):
  /// `max(8 s, [12, 12, 14, 18][Stufe − 1] − Liga)` – je Stufe 1–4 der
  /// Grundwert 12/12/14/18 s, minus dem Liga-Index (0–3), nie unter 8 s.
  /// Die Bedenkzeit nimmt mit der Stufe nie ab und liegt selbst für große
  /// Aufgaben wie „340 · 7“ nie unter 8 Sekunden; in der Gold-Liga (Index 3)
  /// bleibt Funki mit 9/9/11/15 s der schnellste Gegner. Bisher (N12) sank
  /// die Bedenkzeit mit Stufe und Liga bis auf 3,5 s (Stufe 4, Gold-Liga).
  /// Die Stufe wird wie bisher auf 1–4 begrenzt (die Einstiegsstufe 0 rechnet
  /// wie Stufe 1); der Liga-Index wird direkt abgezogen.
  static double drachenVerzoegerung({
    required int klasse,
    required int ligaIndex,
  }) {
    final stufe = klasse.clamp(1, MatheGenerator.maxKlasse);
    return math.max(8.0, const [12.0, 12.0, 14.0, 18.0][stufe - 1] - ligaIndex);
  }

  /// Treffer-Wahrscheinlichkeit des Drachen je Liga (0-basiert): In der
  /// Holz-Liga liegt er oft daneben, in der Gold-Liga rechnet er stark –
  /// „eine (mit Liga oft richtige) Antwort“ (Entwurf Abschnitt 4).
  static double drachenTrefferQuote(int ligaIndex) {
    final liga = ligaIndex.clamp(0, DuellLiga.anzahl - 1);
    return 0.35 + 0.15 * liga;
  }

  /// Streak-Multiplikator: ×2 ab 3, ×3 ab 5 richtigen in Folge (Entwurf
  /// Abschnitt 4 nennt ×3 ab 6 – bei „wer zuerst 5 Sterne“ gäbe es aber nie
  /// eine sechste richtige Antwort in Folge, weil jede richtige Antwort den
  /// Stern gibt und das Duell bei 5 endet; die Stufe liegt deshalb bei 5,
  /// damit beide Multiplikatoren im Spiel erlebbar sind).
  static int streakMultiplikator(int serie) {
    if (serie >= 5) return 3;
    if (serie >= 3) return 2;
    return 1;
  }

  /// Klassenstufe des Duells (beim Start eingefroren, Entscheidung A).
  final int klasse;

  /// Liga des Duells (beim Start eingefroren).
  final DuellLiga liga;

  final MatheGenerator _generator;
  final math.Random _rng;

  /// Meldet jede Antwort des Kindes an den gemeinsamen Lernstand
  /// (lib/progress, Entscheidung A).
  final void Function(bool richtig)? antwortMelder;

  /// Aktuelle Aufgabe (aus dem **gemeinsamen** Generator, Kriterium N12-2).
  MatheAufgabe? aufgabe;

  /// Phase des Duells.
  DuellPhase get phase => _phase;
  DuellPhase _phase = DuellPhase.frage;

  /// Sterne des Kindes (0..[punkteZiel]).
  int get kindSterne => _kindSterne;
  int _kindSterne = 0;

  /// Sterne des Drachen (0..[punkteZiel]).
  int get dracheSterne => _dracheSterne;
  int _dracheSterne = 0;

  /// Punkte des Kindes (10 Basis × Streak-Multiplikator, N12-2).
  int get punkte => _punkte;
  int _punkte = 0;

  /// Aktuelle Serie richtiger Antworten des Kindes in Folge.
  int get serie => _serie;
  int _serie = 0;

  /// Längste Serie richtiger Antworten des Duells.
  int get besteSerie => _besteSerie;
  int _besteSerie = 0;

  /// Frage-Level (1-basiert) – steigt mit jeder Aufgabe im Verlauf.
  int get level => _level;
  int _level = 0;

  /// Alle Antworten des Kindes (inkl. Wiederholungen).
  int get versuche => _versuche;
  int _versuche = 0;

  /// Richtige Antworten des Kindes.
  int get richtige => _richtige;
  int _richtige = 0;

  /// Restzeit, bis der Drache tippt (in Sekunden).
  double get dracheRest => _dracheRest;
  double _dracheRest = 0;

  /// Der Wert, den der Drache angekippt hat (`null`, solange er rechnet).
  int? get dracheWahl => _dracheWahl;
  int? _dracheWahl;

  /// Ob der Drache diese Aufgabe bereits angekippt hat (ein Versuch je
  /// Aufgabe).
  bool get dracheHatGetippt => _dracheHatGetippt;
  bool _dracheHatGetippt = false;

  /// Restzeit des laufenden Feierns (Kind oder Drache).
  double get erfolgsRest => _erfolgsRest;
  double _erfolgsRest = 0;

  bool _abschliessenNachErfolg = false;

  /// Ergebnis des Duells – gesetzt, sobald [phase] `abgeschlossen` ist.
  DuellErgebnis? ergebnis;

  // ---- Spielablauf ----------------------------------------------------------

  /// Beantwortet die aktuelle Aufgabe mit dem Optionswert [wahl].
  ///
  /// Richtig: Stern fürs Kind, Punkte mit Streak-Multiplikator, kurz feiern.
  /// Falsch: Die Aufgabe ist verloren – der Stern geht sofort an den Drachen,
  /// und die Serie beginnt von vorn (AP3). Die Antwort wird an den Lernstand
  /// gemeldet; die Punkte des Kindes bleiben.
  ///
  /// Außerhalb der Fragemphase (Feiern, Verlust-Animation, Rundenende) zählt
  /// die Antwort nicht: Sie wird ignoriert und nicht als Versuch gewertet –
  /// die Antwort-Knöpfe sind in dieser Zeit gesperrt.
  DuellAntwortErgebnis antworten(int wahl) {
    final frage = aufgabe;
    if (frage == null || _phase != DuellPhase.frage) {
      return DuellAntwortErgebnis.falsch;
    }
    _versuche++;
    if (wahl != frage.antwort) {
      _serie = 0;
      antwortMelder?.call(false);
      _dracheHoltStern(frage.antwort);
      notifyListeners();
      return DuellAntwortErgebnis.falsch;
    }
    _richtige++;
    _kindSterne++;
    _serie++;
    _besteSerie = math.max(_besteSerie, _serie);
    _punkte += basisPunkte * streakMultiplikator(_serie);
    antwortMelder?.call(true);
    _erfolgsRest = erfolgDauer;
    _abschliessenNachErfolg = _kindSterne >= punkteZiel;
    _phase = DuellPhase.erfolg;
    notifyListeners();
    return DuellAntwortErgebnis.richtig;
  }

  /// Treibt das Duell zeitlich an (injizierbare Zeit, Entwurf Abschnitt 1):
  /// den Drachen-Timer in der Fragemphase und das kurze Feiern danach.
  void tick(double dt) {
    if (_phase == DuellPhase.abgeschlossen || dt <= 0) return;
    switch (_phase) {
      case DuellPhase.frage:
        _dracheRest -= dt;
        if (_dracheRest <= 0 && !_dracheHatGetippt) {
          _dracheTippt();
        }
      case DuellPhase.erfolg:
      case DuellPhase.drache:
        _erfolgsRest -= dt;
        if (_erfolgsRest <= 0) {
          if (_abschliessenNachErfolg) {
            _abschliessen();
          } else {
            _neueAufgabe();
          }
        }
      case DuellPhase.abgeschlossen:
        break;
    }
  }

  /// Sichert dem Kind in der Fragemphase mindestens [mindestSekunden]
  /// Bedenkzeit, bevor der Drache tippt (AP7: nach Rückkehr aus Hintergrund
  /// oder Pause wartet der Drache mindestens 2 Sekunden).
  ///
  /// Hat der Drache ohnehin noch mehr Zeit übrig, bleibt sie unverändert;
  /// außerhalb der Fragemphase oder nachdem der Drache für diese Aufgabe schon
  /// getippt hat, geschieht nichts.
  void sichereMindestWartezeit(double mindestSekunden) {
    if (mindestSekunden <= 0) return;
    if (_phase != DuellPhase.frage || _dracheHatGetippt) return;
    if (_dracheRest < mindestSekunden) {
      _dracheRest = mindestSekunden;
    }
  }

  /// Der Drache tippt an: Mit [drachenTrefferQuote] liegt er richtig und
  /// bekommt den Stern, sonst murmelt er freundlich eine falsche Zahl und
  /// das Kind darf in Ruhe weiter rechnen.
  void _dracheTippt() {
    final frage = aufgabe;
    if (frage == null) return;
    _dracheHatGetippt = true;
    final treffer = _rng.nextDouble() < drachenTrefferQuote(liga.index);
    if (treffer) {
      _dracheHoltStern(frage.antwort);
    } else {
      final falsche = frage.optionen.where((o) => o != frage.antwort).toList();
      _dracheWahl = falsche.isEmpty
          ? frage.antwort
          : falsche[_rng.nextInt(falsche.length)];
      // Frage bleibt gestellt: das Kind kann in Ruhe richtig tippen.
    }
    notifyListeners();
  }

  /// Funki holt den Stern der laufenden Aufgabe: Seine Blase nennt die richtige
  /// Antwort, er freut sich kurz, dann kommt die nächste Aufgabe oder das
  /// Duell endet. Derselbe Ablauf für seinen Treffer nach Time-out
  /// ([_dracheTippt]) und für eine falsche Antwort des Kindes ([antworten])
  /// – die Darstellung ist damit in beiden Fällen identisch (AP3).
  void _dracheHoltStern(int antwort) {
    _dracheWahl = antwort;
    _dracheHatGetippt = true;
    _dracheSterne++;
    _erfolgsRest = erfolgDauer;
    _abschliessenNachErfolg = _dracheSterne >= punkteZiel;
    _phase = DuellPhase.drache;
  }

  /// Wie oft eine Aufgabe höchstens gezogen wird, damit sie sich von der
  /// vorigen unterscheidet (siehe [_neueAufgabe]).
  static const int ziehungenJeAufgabe = 8;

  /// Stellt die nächste Aufgabe: eine andere als die vorige.
  ///
  /// Der gemeinsame Generator zieht jede Aufgabe unabhängig – in Klasse 1
  /// („5 + 5“, „12 − 3“ …) wäre dieselbe Aufgabe zweimal hintereinander
  /// reiner Zufall. Das Duell vermeidet das: Eine verlorene oder gelöste
  /// Aufgabe kommt nicht sofort wieder, das Kind sieht etwas Neues. Liefert
  /// der Generator auch nach [ziehungenJeAufgabe] Ziehungen nur die vorige
  /// (kaum möglich; ein Test-Doppel mit fester Aufgabe), wird sie
  /// übernommen – das Neu-Ziehen bleibt immer begrenzt.
  void _neueAufgabe() {
    _level++;
    final voriger = aufgabe?.zauberspruch;
    var neu = _generator.erzeuge(klasse: klasse, rng: _rng);
    for (
      var versuch = 1;
      versuch < ziehungenJeAufgabe && neu.zauberspruch == voriger;
      versuch++
    ) {
      neu = _generator.erzeuge(klasse: klasse, rng: _rng);
    }
    aufgabe = neu;
    _dracheRest = drachenVerzoegerung(klasse: klasse, ligaIndex: liga.index);
    _dracheWahl = null;
    _dracheHatGetippt = false;
    _phase = DuellPhase.frage;
    notifyListeners();
  }

  void _abschliessen() {
    _phase = DuellPhase.abgeschlossen;
    ergebnis = DuellErgebnis(
      klasse: klasse,
      liga: liga,
      sieg: _kindSterne >= punkteZiel,
      kindSterne: _kindSterne,
      dracheSterne: _dracheSterne,
      punkte: _punkte,
      richtige: _richtige,
      versuche: _versuche,
      level: _level,
      besteSerie: _besteSerie,
    );
    notifyListeners();
  }

  /// Nur für Tests: beantwortet die aktuelle Aufgabe über den echten Pfad
  /// (`antworten`, gleiches Muster wie `debugLoeseTruhe`/`debugLoeseAuftrag`).
  @visibleForTesting
  void debugAntworteRichtig() {
    final frage = aufgabe;
    if (frage != null) antworten(frage.antwort);
  }
}
