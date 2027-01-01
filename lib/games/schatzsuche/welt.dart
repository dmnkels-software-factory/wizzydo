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

  /// Zuletzt gemeldeter Stand von [offen] (Vergleich in [aktualisieren]).
  List<double> _offenStand = const <double>[];

  /// Übernimmt den Zustand und benachrichtigt nur, wenn sich etwas geändert
  /// hat (ruht, wenn nichts animiert wird) – auch der Öffnungs-Fortschritt
  /// [offen] der Truhen zählt als Änderung (Issue #11 AP1: die Welt ändert die
  /// Liste an Ort und Stelle; das Karten-Widget zeichnet deshalb jeden
  /// Schritt des Wackelns und Aufklappens neu, auch wenn die übrigen Werte
  /// stillstehen).
  void aktualisieren({
    required int station,
    required double anschluss,
    required double laufFortschritt,
    required double fackelAnteil,
    required SchatzRundenPhase phase,
  }) {
    final offenGeaendert = !listEquals(offen, _offenStand);
    if (!offenGeaendert &&
        station == _station &&
        anschluss == _anschluss &&
        laufFortschritt == _laufFortschritt &&
        fackelAnteil == _fackelAnteil &&
        phase == _phase) {
      return;
    }
    if (offenGeaendert) _offenStand = List.of(offen);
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
/// fakeAsync-fähig), führt die Öffnungs-Animation der Truhen, den Lauf von
/// Wizzy und das Nachrücken der Karte (Zeitwerte in [SchatzKarteAnsicht]) und
/// malt das Konfetti. Die Karte selbst – Hintergrund, Truhen, Wizzy – malt
/// das Flutter-Widget `SchatzKarte` aus den PNGs in `assets/ui/`; die Welt
/// zeichnet nichts außer dem Konfetti (durchsichtiger Hintergrund).
///
/// Die Zeit kommt ausschließlich aus dem Spiel-Loop ([update]) – echte Timer
/// gibt es keine; `tester.pump(Dauer)` treibt damit alles deterministisch.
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
  /// AP1; meldet der Screen): Die Truhe springt beim Öffnen sofort in den
  /// offenen Zustand – kein Wackeln, kein Aufklappen, kein Konfetti. Alle
  /// übrigen Zeitabläufe (Zeitfenster, Lauf zur nächsten Truhe) bleiben.
  bool animationenAus = false;

  /// Dauer der Öffnungs-Animation je Truhe in Sekunden.
  static double get oeffneDauer =>
      BilderbuchMasse.truheOeffnenDauer.inMilliseconds / 1000;

  /// Dauer des Nachrückens der Karte nach dem Stationswechsel in Sekunden.
  static double get anschlussDauer =>
      BilderbuchMasse.karteAnschlussDauer.inMilliseconds / 1000;

  /// Nachrücken der Karte: 0 = gerade gewechselt, 1 = eingerastet (roh, vor
  /// der Ausgleichskurve).
  double _anschluss = 1;

  int _letzteStation = 0;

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
    for (var i = 0; i < offen.length; i++) {
      final soll = i < runde.geoeffneteTruhen ? 1.0 : 0.0;
      if (offen[i] >= soll) continue;
      final vorher = offen[i];
      offen[i] = animationenAus
          ? soll
          : math.min(soll, offen[i] + dt / oeffneDauer);
      if (vorher < BilderbuchMasse.truheWackelnBis &&
          offen[i] >= BilderbuchMasse.truheWackelnBis) {
        _konfettiBeimOeffnen();
      }
    }
    _publizieren();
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
