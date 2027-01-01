import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../app_theme.dart';
import '../../screens/puzzle/confetti.dart';
import '../../ui/screens/treasure_hunt/schatz_slots.dart';
import 'runde.dart';

/// Sicht-Zustand der Schatzkarte (05_schatzsuche): den füllt der Spiel-Loop
/// der [SchatzWelt] und malt das Flutter-Widget `SchatzKarte`
/// (`lib/ui/screens/treasure_hunt`) – Truhen, Wizzy und das Glühen der
/// aktuellen Truhe. Die Grafiken sind die fertigen PNGs aus `assets/ui/`;
/// die Welt selbst zeichnet nur noch das Konfetti.
class SchatzKarteAnsicht extends ChangeNotifier {
  int _station = 0;
  double _anschluss = 1;
  double _laufFortschritt = 0;
  double _fackelAnteil = 1;
  SchatzRundenPhase _phase = SchatzRundenPhase.frage;

  /// Öffnungs-Fortschritt je Station (0 = zu, 1 = offen); die Welt ändert
  /// die Liste an Ort und Stelle.
  final List<double> offen = <double>[];

  /// Edelsteinflug (Issue #11 AP2): 0 = mit der Antwort gestartet, läuft in
  /// [BilderbuchMasse.edelsteinFlugDauer] nach 1 = angekommen; 1 = kein Flug.
  /// Die Welt setzt ihn beim Öffnen einer Truhe auf 0, er bewegt sich aber
  /// erst, wenn die Truhe offen ist ([fliegtZu]); die Flamme der neuen Truhe
  /// brennt erst bei 1. Bei abgeschalteten Animationen springt er sofort
  /// auf 1.
  double edelstein = 1;

  /// Puls der neu entzündeten Flamme (Issue #11 AP2): 0 = eben entzündet,
  /// läuft in [BilderbuchMasse.fackelPulsDauer] nach 1 = inaktiv.
  double puls = 1;

  /// Truhe, zu deren Flamme der Edelstein fliegt (−1 = keiner); die Welt
  /// setzt ihn mit dem Flugstart.
  int edelsteinTruhe = -1;

  /// Ob der Edelstein gerade zur Flamme der Truhe [truhe] fliegt: der Flug
  /// ist gestartet ([edelstein] < 1, [edelsteinTruhe]) und die Truhe ist
  /// offen – vorher steht er nicht im Baum, nach der Ankunft nicht mehr.
  bool fliegtZu(int truhe) =>
      edelstein < 1 &&
      truhe == edelsteinTruhe &&
      truhe >= 0 &&
      truhe < offen.length &&
      offen[truhe] >= 1;

  /// Ob der Edelstein zur Flamme der Truhe [offen] − 1 noch nicht gestartet
  /// ist oder unterwegs ist ([offen] = Zahl der geöffneten Truhen der Runde,
  /// der Flug geht immer zur zuletzt geöffneten): Dann brennt diese Flamme
  /// noch nicht (`FackelPille.brennend` = offen − 1). false, wenn er
  /// angekommen ist – oder noch keine Truhe offen ist. Der noch nicht
  /// gestartete Flug zählt mit, damit die Flamme auch im Frame der Antwort
  /// grau ist, bevor der Spiel-Loop den Flug gestartet hat.
  bool edelsteinUnterwegs(int offen) =>
      offen > 0 && (edelstein < 1 || edelsteinTruhe != offen - 1);

  /// Maßstab der Karte (Faktor der [BilderbuchSkala]) und Versatz der
  /// Entwurfs-Koordinaten (Karte beginnt unter der Kopfleiste) – meldet der
  /// Screen über [karteEinrichten], daraus rechnet sich die Truhemitte.
  double _kartenSkala = 1;
  Offset _kartenVersatz = Offset.zero;

  /// Maßstab und Versatz der Karte aus dem Layout des Screens: die
  /// Entwurfs-Koordinaten (800 × 1280) treffen damit die Truhen des
  /// Karten-Widgets (das nur liest).
  void karteEinrichten({required double skala, required Offset versatz}) {
    _kartenSkala = skala;
    _kartenVersatz = versatz;
  }

  /// Mitte der aktuellen Truhe in Karten-Koordinaten – Ursprung des
  /// Konfetti beim Öffnen; folgt der Truhe auch beim Nachrücken der Karte.
  Offset get truhenMitte =>
      SchatzSlots.platz(1 - anschluss).mitte * _kartenSkala + _kartenVersatz;

  /// 0-basierter Index der aktuellen Station.
  int get station => _station;

  /// Nachrücken der Karte nach dem Stationswechsel: 0 = gerade gewechselt,
  /// 1 = eingerastet (ausgeglichen, Zeilen-/Spaltenwechsel beendet).
  double get anschluss => _anschluss;

  /// Fortschritt des Laufs von Wizzy zur nächsten Truhe während `wechsel`.
  double get laufFortschritt => _laufFortschritt;

  /// Anteil des verbleibenden Zeitfensters der aktuellen Truhe (0..1).
  double get fackelAnteil => _fackelAnteil;

  SchatzRundenPhase get phase => _phase;

  /// Zuletzt gemeldeter Stand von [offen], [edelstein] und [puls] (Vergleich
  /// in [aktualisieren]).
  List<double> _offenStand = const <double>[];
  double _edelsteinStand = 1;
  double _pulsStand = 1;

  /// Übernimmt den Zustand und benachrichtigt nur, wenn sich etwas geändert
  /// hat (ruht, wenn nichts animiert wird) – auch der Öffnungs-Fortschritt
  /// [offen] der Truhen, der Edelsteinflug [edelstein] und der Flammen-Puls
  /// [puls] zählen als Änderung (Issue #11 AP1/AP2: die Welt ändert die
  /// Werte an Ort und Stelle; das Karten-Widget und der Edelstein zeichnen
  /// deshalb jeden Schritt neu, auch wenn die übrigen Werte stillstehen).
  void aktualisieren({
    required int station,
    required double anschluss,
    required double laufFortschritt,
    required double fackelAnteil,
    required SchatzRundenPhase phase,
  }) {
    final offenGeaendert = !listEquals(offen, _offenStand);
    final edelsteinGeaendert = edelstein != _edelsteinStand;
    final pulsGeaendert = puls != _pulsStand;
    if (!offenGeaendert &&
        !edelsteinGeaendert &&
        !pulsGeaendert &&
        station == _station &&
        anschluss == _anschluss &&
        laufFortschritt == _laufFortschritt &&
        fackelAnteil == _fackelAnteil &&
        phase == _phase) {
      return;
    }
    if (offenGeaendert) _offenStand = List.of(offen);
    if (edelsteinGeaendert) _edelsteinStand = edelstein;
    if (pulsGeaendert) _pulsStand = puls;
    _station = station;
    _anschluss = anschluss;
    _laufFortschritt = laufFortschritt;
    _fackelAnteil = fackelAnteil;
    _phase = phase;
    notifyListeners();
  }
}

/// Die Schatzsuche-Welt als Flame-Spiel (N10, Entwurf Abschnitt 1/4; Look
/// seit AP5 nach Entwurf 05_schatzsuche).
///
/// Flame bleibt **nur** hier im Einsatz (Entwurfsentscheidung): Der Spiel-Loop
/// treibt die reine Rundenlogik [SchatzRunde.tick] an (eine Zeitquelle,
/// fakeAsync-fähig), führt die Öffnungs-Animation der Truhen, den Edelsteinflug
/// zur Flamme der neuen Truhe (Issue #11 AP2 – nur als Zeitwert
/// [SchatzKarteAnsicht.edelstein], den der Screen malt), den Lauf von
/// Wizzy und das Nachrücken der Karte (Zeitwerte in [SchatzKarteAnsicht]) und
/// malt das Konfetti. Die Karte selbst – Hintergrund, Truhen, Wizzy – malt
/// das Flutter-Widget `SchatzKarte` aus den PNGs in `assets/ui/`; die Welt
/// zeichnet nichts außer dem Konfetti (durchsichtiger Hintergrund).
///
/// Die Zeit kommt ausschließlich aus dem Spiel-Loop ([update]) – echte Timer
/// gibt es keine; `tester.pump(Dauer)` treibt damit alles deterministisch,
/// auch den Edelsteinflug (Pause im Eltern-Bereich: kein eigener Timer oder
/// AnimationController).
///
/// AP2 „Vorlesen“: Über [sprichtVorlesen] meldet der Screen, ob gerade
/// vorgelesen wird. Das Zeitfenster einer Frage beginnt erst, wenn das
/// Vorlesen zu Ende ist (die Uhr steht in der Phase `frage` still, solange
/// gesprochen wird) – die Fackel läuft dem Kind nicht davon, während es
/// zuhört. Der Lauf zur nächsten Truhe (5 s) läuft während des Lobes weiter,
/// er ist länger als jede Ansage. Ohne Callback (isolierte Tests) oder ohne
/// deutsche Stimme läuft die Zeit sofort wie bisher.
class SchatzWelt extends FlameGame {
  SchatzWelt({required this.runde, this.sprichtVorlesen});

  /// Logik der laufenden Runde (reine Zeitsteuerung über [update]).
  final SchatzRunde runde;

  /// Ob gerade vorgelesen wird (`null` = nie).
  final ValueGetter<bool>? sprichtVorlesen;

  /// Ob das Zeitfenster der aktuellen Frage gerade stillsteht, weil
  /// vorgelesen wird.
  bool get frageWirdVorgelesen =>
      runde.phase == SchatzRundenPhase.frage &&
      (sprichtVorlesen?.call() ?? false);

  /// Sicht-Zustand für das Karten-Widget.
  final SchatzKarteAnsicht ansicht = SchatzKarteAnsicht();

  /// Abgeschaltete Animationen (`MediaQuery.disableAnimations`, Issue #11
  /// AP1/AP2; meldet der Screen): Die Truhe springt beim Öffnen sofort in den
  /// offenen Zustand – kein Wackeln, kein Aufklappen, kein Konfetti –, der
  /// Edelstein fliegt nicht und die Flamme brennt sofort ohne Puls. Alle
  /// übrigen Zeitabläufe (Zeitfenster, Lauf zur nächsten Truhe) bleiben.
  bool animationenAus = false;

  /// Zahl der brennenden Flammen der Fackel-Pille bei [offen] geöffneten
  /// Truhen (Issue #11 AP2; der Screen übergibt sie an
  /// `FackelPille.brennend`): Solange der Edelstein zur Flamme der neuesten
  /// Truhe noch nicht gestartet ist oder unterwegs ist
  /// ([SchatzKarteAnsicht.edelsteinUnterwegs]), eine weniger – die Flamme
  /// brennt erst, wenn er ankommt. Bei abgeschalteten Animationen brennt sie
  /// sofort, auch im Frame der Antwort, bevor der Spiel-Loop gerechnet hat.
  int brennendeFlammen(int offen) {
    if (animationenAus) return offen;
    return ansicht.edelsteinUnterwegs(offen) ? math.max(0, offen - 1) : offen;
  }

  /// Dauer der Öffnungs-Animation je Truhe in Sekunden.
  static double get oeffneDauer =>
      BilderbuchMasse.truheOeffnenDauer.inMilliseconds / 1000;

  /// Dauer des Nachrückens der Karte nach dem Stationswechsel in Sekunden.
  static double get anschlussDauer =>
      BilderbuchMasse.karteAnschlussDauer.inMilliseconds / 1000;

  /// Dauer des Edelsteinflugs in Sekunden.
  static double get edelsteinDauer =>
      BilderbuchMasse.edelsteinFlugDauer.inMilliseconds / 1000;

  /// Dauer des Puls der neu entzündeten Flamme in Sekunden.
  static double get pulsDauer =>
      BilderbuchMasse.fackelPulsDauer.inMilliseconds / 1000;

  /// Nachrücken der Karte: 0 = gerade gewechselt, 1 = eingerastet (roh, vor
  /// der Ausgleichskurve).
  double _anschluss = 1;

  int _letzteStation = 0;

  /// Zahl der geöffneten Truhen, für die der Edelsteinflug schon gestartet
  /// ist (Issue #11 AP2) – wächst `runde.geoeffneteTruhen` darüber, beginnt
  /// der Flug zur Flamme der neuen Truhe.
  int _edelsteinTruhen = 0;

  late final ConfettiBurst _konfetti = ConfettiBurst();

  /// Das GameWidget malt `backgroundColor()` über seine Fläche – durchsichtig,
  /// damit die Karte (Hintergrund, Truhen, Wizzy) darunter sichtbar bleibt.
  @override
  Color backgroundColor() => BilderbuchFarben.durchsichtig;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    for (var i = 0; i < runde.truhenZahl; i++) {
      ansicht.offen.add(0);
    }
    _letzteStation = runde.station;
    _edelsteinTruhen = runde.geoeffneteTruhen;
    // Bereits geöffnete Truhen (injizierte Runde): Deren Flammen brennen,
    // es läuft kein Edelstein mehr zu ihnen.
    ansicht.edelsteinTruhe = _edelsteinTruhen - 1;
    _konfetti.priority = 50;
    await add(_konfetti);
    _publizieren();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (dt <= 0) return;
    // Rundenlogik: eine gemeinsame Zeitquelle. Nach Rundenende steht die
    // Uhr still; während eine Frage vorgelesen wird, steht das Zeitfenster
    // noch nicht (AP2, siehe [frageWirdVorgelesen]).
    if (runde.phase != SchatzRundenPhase.abgeschlossen &&
        !frageWirdVorgelesen) {
      runde.tick(dt);
    }
    // Stationswechsel → Karte rückt nach (weich, 300 ms).
    if (runde.station != _letzteStation) {
      _letzteStation = runde.station;
      _anschluss = 0;
    }
    _anschluss = math.min(1, _anschluss + dt / anschlussDauer);

    // Öffnungs-Animationen vorantreiben: linear über oeffneDauer, bei
    // abgeschalteten Animationen sofort offen. Das Konfetti bricht mit dem
    // Aufklappen heraus (Issue #11 AP1: der Deckel beginnt bei
    // [BilderbuchMasse.truheWackelnBis], nicht schon beim Tippen) – als
    // einmaliges Ereignis beim Überschreiten der Schwelle erkannt; mit
    // abgeschalteten Animationen gibt es keins.
    final offen = ansicht.offen;
    // Wird die neueste Truhe in diesem Frame vollständig offen, bleibt für
    // den Start des Edelsteinflugs nur der Rest des Frames (Issue #11 AP2).
    final neueste = runde.geoeffneteTruhen - 1;
    double? neuOffen;
    for (var i = 0; i < offen.length; i++) {
      final soll = i < runde.geoeffneteTruhen ? 1.0 : 0.0;
      if (offen[i] >= soll) continue;
      final vorher = offen[i];
      final rest = (soll - vorher) * oeffneDauer;
      offen[i] = animationenAus
          ? soll
          : math.min(soll, offen[i] + dt / oeffneDauer);
      if (i == neueste && offen[i] >= soll) {
        neuOffen = math.max(0, dt - (animationenAus ? 0 : rest));
      }
      if (vorher < BilderbuchMasse.truheWackelnBis &&
          offen[i] >= BilderbuchMasse.truheWackelnBis) {
        _konfettiBeimOeffnen();
      }
    }
    _edelsteinUndPuls(dt, neuOffen);
    _publizieren();
  }

  /// Edelsteinflug und Flammen-Puls (Issue #11 AP2): Mit jeder neu geöffneten
  /// Truhe startet der Flug ([SchatzKarteAnsicht.edelstein] auf 0), er bewegt
  /// sich aber erst, wenn diese Truhe vollständig offen ist. Wird sie in
  /// diesem Frame offen, zählt für den Flug nur die übrig gebliebene Zeit
  /// [neuOffen] (so endet er auch bei groben Zeitsprüngen 1,5 s nach der
  /// Antwort), sonst der ganze Frame. Bei der Ankunft pulsiert die neu
  /// entzündete Flamme einmal ([SchatzKarteAnsicht.puls] 0 → 1). Bei
  /// abgeschalteten Animationen kommt der Edelstein sofort an, ohne Puls.
  void _edelsteinUndPuls(double dt, double? neuOffen) {
    if (runde.geoeffneteTruhen != _edelsteinTruhen) {
      _edelsteinTruhen = runde.geoeffneteTruhen;
      ansicht.edelstein = 0;
      ansicht.edelsteinTruhe = _edelsteinTruhen - 1;
    }
    if (animationenAus) {
      ansicht.edelstein = 1;
      ansicht.puls = 1;
      return;
    }
    final truhe = _edelsteinTruhen - 1;
    final offen = truhe >= 0 && truhe < ansicht.offen.length
        ? ansicht.offen[truhe]
        : 1.0;
    final flugZeit = neuOffen ?? dt;
    var pulsZeit = dt;
    if (ansicht.edelstein < 1 && offen >= 1) {
      final rest = (1 - ansicht.edelstein) * edelsteinDauer;
      ansicht.edelstein = math.min(1, ansicht.edelstein + flugZeit / edelsteinDauer);
      if (ansicht.edelstein >= 1) {
        // Ankunft: Die Flamme brennt jetzt – und pulsiert einmal, mit der
        // Zeit, die nach der Ankunft übrig bleibt.
        ansicht.puls = 0;
        pulsZeit = math.max(0, flugZeit - rest);
      }
    }
    if (ansicht.puls < 1) {
      ansicht.puls = math.min(1, ansicht.puls + pulsZeit / pulsDauer);
    }
  }

  /// Die Truhe klappt auf: Münz-Regen (Sternchen) von der aktuellen Truhe
  /// aus (Partikeldeckel 12, Entwurf 5/6) – die Mitte steht aus dem
  /// Karten-Maßstab ([SchatzKarteAnsicht.truhenMitte]) schon fest, bevor die
  /// Aufgabe beantwortet werden kann.
  void _konfettiBeimOeffnen() {
    if (animationenAus) return;
    _konfetti.burst(
      Vector2(ansicht.truhenMitte.dx, ansicht.truhenMitte.dy),
      count: 24,
      sparkle: true,
    );
  }

  /// Überträgt den Sicht-Zustand an das Karten-Widget.
  void _publizieren() {
    final wechsel = runde.phase == SchatzRundenPhase.wechsel;
    ansicht.aktualisieren(
      station: runde.station,
      anschluss: Curves.easeInOutCubic.transform(_anschluss),
      laufFortschritt: wechsel
          ? (1 - runde.wechselRest / SchatzRunde.wechselDauer).clamp(0.0, 1.0)
          : 0,
      fackelAnteil: runde.fenster <= 0
          ? 0
          : (runde.restZeit / runde.fenster).clamp(0.0, 1.0),
      phase: runde.phase,
    );
  }
}
