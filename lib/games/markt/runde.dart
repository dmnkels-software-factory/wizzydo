import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../mathe/fehlerzaehlung.dart';
import '../../mathe/generator.dart';
import '../../mathe/lernstand.dart';
import 'kasse.dart';
import 'szenarien.dart';

/// Phase einer Mathe-Markt-Runde.
enum MarktRundenPhase {
  /// Ein Kundenauftrag ist gestellt (Waren, Schein oder Stapel sichtbar).
  einkauf,

  /// Auftrag gelöst: freundliches Lob, danach geht es von selbst weiter.
  lob,

  /// Letzter Auftrag gelöst: Runde vorbei, [MarktRunde.ergebnis] steht.
  abgeschlossen,
}

/// Ergebnis einer Antwort. `falsch` ist ein **neuer** Fehler (kein Punktabzug
/// – nur neuer Versuch; identisch zur Schatzsuche, Kriterium N11-3): Die
/// Tisch-Karte zeigt ihren freundlichen Hinweis, der Lernstand bekommt ihn
/// genau einmal gemeldet.
///
/// Seit „Mehrfach-Tipps zählen nicht als Fehler“ (Issue 86) kommen zwei
/// folgenlose Ergebnisse dazu, die weder als Versuch zählen noch den Lernstand
/// melden: `wiederholt` – dieselbe falsche Antwort (Summe bzw. Option) wurde
/// in dieser Aufgabe schon gezählt; `leererTisch` – „Bezahlen“ ohne Geld auf
/// dem Tisch. Der Screen zeigt dafür nur das Hinweis-Banner.
enum MarktAntwortErgebnis { richtig, falsch, wiederholt, leererTisch }

/// Ergebnis eines Tippes auf einen Stapel im Stapel-Vergleich (Issue #7,
/// Schritt 1 – [MarktRunde.stapelWaehlen]).
enum MarktStapelErgebnis {
  /// Der größere Stapel: Übergang zu Schritt 2 („Wie viele mehr?“). Kein
  /// Versuch, keine Meldung – der Auftrag zählt erst mit der Zahl.
  richtig,

  /// Der kleinere Stapel (oder ein Tipp außerhalb von Schritt 1): Es bleibt
  /// bei Schritt 1, Anzeige unverändert – kein Versuch, keine Meldung an den
  /// Lernstand, beliebig oft wiederholbar. Der Screen spielt nur den
  /// bestehenden Fehlerklang.
  falsch,
}

/// Ergebnis einer abgeschlossenen Mathe-Markt-Runde (N11, Entwurf Abschnitt 3).
///
/// XP: 1 je gelöstem Kundenauftrag (Entwurf Abschnitt 3: „Markt 1 je
/// abgeschlossenem Kundenauftrag“). Münz-Bonus: 1 je Auftrag + 2 Rundenbonus
/// in den Beutel des Belohnungssystems (N11-1) – so steigt der Bestand im
/// Schnitt immer, unabhängig vom Tempo des Kindes (Entwurf, Risiko 5).
/// Sterne nach Erfolgsquote (≥ 50 % → 1, ≥ 80 % → 2, 100 % → 3).
@immutable
class MarktErgebnis {
  const MarktErgebnis({
    required this.klasse,
    required this.auftraegeZahl,
    required this.erledigteAuftraege,
    required this.versuche,
    required this.xp,
    required this.muenzBonus,
    required this.sterne,
  });

  /// Klassenstufe, für die die Runde gestellt wurde.
  final int klasse;

  /// Kundenaufträge der Runde.
  final int auftraegeZahl;

  /// Gelöste Aufträge.
  final int erledigteAuftraege;

  /// Gezählte Versuche: jede richtige Antwort und jede **neue** falsche
  /// Antwort. Wiederholte Tipps auf dieselbe falsche Summe/Option und
  /// „Bezahlen“ bei leerem Tisch zählen nicht (Issue 86).
  final int versuche;

  /// XP der Runde (1 je Auftrag).
  final int xp;

  /// Münz-Bonus in den Belohnungs-Beutel (1 je Auftrag + 2 Bonus).
  final int muenzBonus;

  /// Sterne 0–3.
  final int sterne;

  /// Erfolgsquote 0..1 (gelöste Aufträge / Versuche).
  double get quote => versuche == 0 ? 0 : erledigteAuftraege / versuche;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MarktErgebnis &&
          other.klasse == klasse &&
          other.auftraegeZahl == auftraegeZahl &&
          other.erledigteAuftraege == erledigteAuftraege &&
          other.versuche == versuche &&
          other.xp == xp &&
          other.muenzBonus == muenzBonus &&
          other.sterne == sterne;

  @override
  int get hashCode => Object.hash(
    klasse,
    auftraegeZahl,
    erledigteAuftraege,
    versuche,
    xp,
    muenzBonus,
    sterne,
  );

  @override
  String toString() =>
      'MarktErgebnis($erledigteAuftraege/$auftraegeZahl Aufträge, $sterne '
      'Sterne, $xp XP, +$muenzBonus Münzen, Quote '
      '${(quote * 100).round()} %)';
}

/// Reine Rundenlogik des Mathe-Markts (N11).
///
/// Wie die Schatzsuche ist die Runde **zeitgesteuert über [tick]** – aber der
/// Markt hat bewusst **keinen Zeitdruck**: [tick] treibt ausschließlich das
/// kurze Lob nach einem gelösten Auftrag an (Kriterium N11-3: keine Sanduhr,
/// kein Countdown). Es gibt keine ablaufenden Zeitfenster und damit nichts,
/// was ein Kind unter Druck setzen könnte.
///
/// Die Klassenstufe wird beim Start eingefroren und die Aufträge über die
/// Aufstiegsheuristik des gemeinsamen Lernstands in `lib/progress` gelernt
/// (Entscheid A): Antworten werden über [antwortMelder] gemeldet, die
/// **nächste** Runde wird schwerer, sobald der Stand steigt.
///
/// Issue #7: Der Stapel-Vergleich ist zweistufig ([VergleichsSchritt]). In
/// Schritt 1 wählt das Kind über [stapelWaehlen] den größeren Stapel – ein
/// falscher Stapel ändert weder Schritt noch Zähler und meldet nichts; erst
/// in Schritt 2 gibt es die Zahl-Antwort ([antworten], unverändert). Der
/// Auftrag zählt genau einmal, mit der richtigen Zahl.
class MarktRunde extends ChangeNotifier {
  MarktRunde({
    required int klasse,
    MatheGenerator? generator,
    math.Random? rng,
    this.antwortMelder,
  }) : klasse = klasse.clamp(Lernstand.minStufe, Lernstand.maxKlasse),
       _generator = generator ?? const MatheGenerator(),
       _rng = rng ?? math.Random(),
       kasse = Kasse.fuerKlasse(klasse),
       auftraegeZahl = auftraegeZahlStandard {
    _neuerAuftrag();
  }

  /// Kundenaufträge je Runde (feste, kindgerechte Rundenlänge).
  static const int auftraegeZahlStandard = 5;

  /// Dauer des freundlichen Lobs zwischen zwei Aufträgen in Sekunden –
  /// kein Zeitdruck, nur ein kurzes Feiern des Erfolgs.
  static const double lobDauer = 1.6;

  /// Sterne nach Erfolgsquote: ≥ 50 % → 1, ≥ 80 % → 2, 100 % → 3 (gleiche
  /// Schwellen wie die Schatzsuche, Entwurf Abschnitt 3).
  static int sterneFuerQuote(double quote) {
    if (quote >= 1.0) return 3;
    if (quote >= 0.8) return 2;
    if (quote >= 0.5) return 1;
    return 0;
  }

  /// XP einer Runde: 1 je gelöstem Kundenauftrag (Entwurf Abschnitt 3).
  static int xpFuerRunde(int erledigteAuftraege) => erledigteAuftraege;

  /// Münz-Bonus einer Runde in den Belohnungs-Beutel: 1 je Auftrag + 2
  /// Rundenbonus – der Bestand steigt im Schnitt immer (N11-1, Entwurf
  /// Risiko „Münz-Ökonomie“: kalibriert, dass der Beutel nie leergeht).
  static int muenzBonusFuerRunde(int erledigteAuftraege) =>
      erledigteAuftraege + 2;

  /// Klassenstufe der Runde (beim Start eingefroren).
  final int klasse;

  /// Anzahl der Kundenaufträge dieser Runde.
  final int auftraegeZahl;

  /// Geldschlitten der Runde (Münzen/Scheine, Tisch-Summe).
  final Kasse kasse;

  final MatheGenerator _generator;
  final math.Random _rng;

  /// Meldet jede Antwort an den gemeinsamen Lernstand (lib/progress).
  final void Function(bool richtig)? antwortMelder;

  /// Merkliste der gezählten falschen Antworten des aktuellen Auftrags
  /// (Issue 86): Jede falsche Summe/Option zählt pro Auftrag höchstens einmal.
  /// Mit jedem neuen Auftrag entsteht eine frische Instanz.
  late RundenFehlerzaehler _fehlerzaehler;

  /// 0-basierter Index des aktuellen Auftrags.
  int get auftragIndex => _auftragIndex;
  int _auftragIndex = 0;

  /// Aktueller Kundenauftrag (Waren, Schein, Stapel oder Tüten + Aufgabe).
  MarktAuftrag? auftrag;

  /// Aktuelle Phase der Runde.
  MarktRundenPhase get phase => _phase;
  MarktRundenPhase _phase = MarktRundenPhase.einkauf;

  /// Schritt des Stapel-Vergleichs (Issue #7): `stapelwahl`, bis das Kind
  /// den größeren Stapel antippt, danach `zahlenwahl`. Mit jedem neuen
  /// Auftrag zurück auf `stapelwahl`; für alle anderen Auftragsarten ohne
  /// Bedeutung (siehe [stapelwahlOffen]).
  VergleichsSchritt get vergleichsSchritt => _vergleichsSchritt;
  VergleichsSchritt _vergleichsSchritt = VergleichsSchritt.stapelwahl;

  /// Ob der Stapel-Vergleich noch in Schritt 1 steht: Der Screen zeigt dann
  /// nur die beiden antippbaren Stapel und keine Antwort-Blasen, und eine
  /// Zahl-Antwort ([antworten]) zählt nicht.
  bool get stapelwahlOffen =>
      auftrag?.art == MarktAuftragArt.vergleich &&
      _vergleichsSchritt == VergleichsSchritt.stapelwahl;

  /// Restzeit des laufenden Lobs (kein Zeitdruck – reines Feiern).
  double get lobRest => _lobRest;
  double _lobRest = 0;

  /// Gesamtzahl aller Bezahl-Versuche (inkl. Wiederholungen).
  int get versuche => _versuche;
  int _versuche = 0;

  /// Gelöste Aufträge.
  int get erledigteAuftraege => _erledigt;
  int _erledigt = 0;

  /// Ergebnis der Runde – gesetzt, sobald [phase] `abgeschlossen` ist.
  MarktErgebnis? ergebnis;

  // ---- Spielablauf ----------------------------------------------------------

  /// Legt ein Geldstück auf den Tisch (jeder Tipp, Entwurf Abschnitt 4).
  void hinlegen(GeldStueck stueck) {
    if (_phase != MarktRundenPhase.einkauf) return;
    if (!(auftrag?.istKassenAuftrag ?? false)) return;
    kasse.legeDrauf(stueck);
    notifyListeners();
  }

  /// Räumt den Tisch ab („Zurücklegen“-Knopf, ≥ 48 dp) – ohne Abzug.
  void zuruecklegen() {
    if (_phase != MarktRundenPhase.einkauf) return;
    kasse.raeumeAb();
    notifyListeners();
  }

  /// Drückt die Kasse: Prüft die liegende Summe gegen den Zielbetrag.
  ///
  /// Richtiger Betrag: Auftrag gelöst, kurzes Lob, dann geht es von selbst
  /// weiter. Falscher Betrag: freundlicher Anreiz („Kasse leuchtet sanft“,
  /// NPC nickt), derselbe Auftrag bleibt gestellt, kein Punktabzug –
  /// Kriterium N11-3.
  ///
  /// Zählregel (Issue 86, Entwurf Abschnitt 3), in dieser Reihenfolge:
  /// 1. Tisch leer → [MarktAntwortErgebnis.leererTisch]: kein Versuch, keine
  ///    Meldung, die Summe wird nie vermerkt.
  /// 2. Summe richtig → [MarktAntwortErgebnis.richtig] (unverändert).
  /// 3. Summe falsch und in diesem Auftrag noch nicht gezählt →
  ///    [MarktAntwortErgebnis.falsch]: ein Versuch, eine Meldung.
  /// 4. Summe falsch, aber schon gezählt → [MarktAntwortErgebnis.wiederholt]:
  ///    kein Versuch, keine Meldung.
  MarktAntwortErgebnis bezahlen() {
    final aktueller = auftrag;
    if (_phase != MarktRundenPhase.einkauf ||
        aktueller == null ||
        !aktueller.istKassenAuftrag) {
      return MarktAntwortErgebnis.falsch;
    }
    if (kasse.gelegt.isEmpty) return MarktAntwortErgebnis.leererTisch;
    final trifft = kasse.trifftZiel(aktueller.zielBetrag);
    if (!trifft && !_fehlerzaehler.melde(kasse.summe)) {
      return MarktAntwortErgebnis.wiederholt;
    }
    _versuche++;
    if (trifft) {
      return _auftragGeloest();
    }
    notifyListeners();
    return MarktAntwortErgebnis.falsch;
  }

  /// Wählt im Stapel-Vergleich (Issue #7, Schritt 1) den Stapel [stapel]
  /// (0 = A, 1 = B): Der größere Stapel wechselt in Schritt 2
  /// ([MarktStapelErgebnis.richtig]); der kleinere lässt alles, wie es ist
  /// ([MarktStapelErgebnis.falsch]) – kein Versuch, keine Meldung an den
  /// Lernstand, kein Zähler, beliebig oft. Außerhalb von Schritt 1 (Schritt 2,
  /// Lob, andere Auftragsarten) passiert ebenfalls nichts.
  MarktStapelErgebnis stapelWaehlen(int stapel) {
    final aktueller = auftrag;
    if (_phase != MarktRundenPhase.einkauf ||
        aktueller == null ||
        !stapelwahlOffen) {
      return MarktStapelErgebnis.falsch;
    }
    if (!aktueller.istGroessererStapel(stapel)) {
      return MarktStapelErgebnis.falsch;
    }
    _vergleichsSchritt = VergleichsSchritt.zahlenwahl;
    notifyListeners();
    return MarktStapelErgebnis.richtig;
  }

  /// Beantwortet einen getippten Auftrag (Stapel-Vergleich, Teilen oder
  /// Zählen) mit einer Antwort-Blase – dieselbe Zählregel wie [bezahlen],
  /// Schlüssel der Merkliste ist die getippte Option.
  ///
  /// Issue #7: Im Schritt 1 des Stapel-Vergleichs gibt es keine Antwort-
  /// Blasen; eine Zahl-Antwort zählt dort nicht (der Screen baut sie in
  /// diesem Schritt nicht).
  MarktAntwortErgebnis antworten(int wahl) {
    final aktueller = auftrag;
    if (_phase != MarktRundenPhase.einkauf ||
        aktueller == null ||
        aktueller.istKassenAuftrag ||
        stapelwahlOffen) {
      return MarktAntwortErgebnis.falsch;
    }
    if (wahl == aktueller.aufgabe.antwort) {
      _versuche++;
      return _auftragGeloest();
    }
    if (!_fehlerzaehler.melde(wahl)) {
      return MarktAntwortErgebnis.wiederholt;
    }
    _versuche++;
    notifyListeners();
    return MarktAntwortErgebnis.falsch;
  }

  MarktAntwortErgebnis _auftragGeloest() {
    _erledigt++;
    antwortMelder?.call(true);
    kasse.raeumeAb();
    _lobRest = lobDauer;
    _phase = MarktRundenPhase.lob;
    notifyListeners();
    return MarktAntwortErgebnis.richtig;
  }

  /// Treibt das Lob zwischen zwei Aufträgen an (injizierbare Zeit, Entwurf
  /// Abschnitt 1). Es gibt **keine** anderen Zeitmechanik in der Runde –
  /// kein Zeitfenster, keine Sanduhr, kein Countdown (N11-3).
  void tick(double dt) {
    if (_phase != MarktRundenPhase.lob || dt <= 0) return;
    _lobRest -= dt;
    if (_lobRest <= 0) {
      if (_auftragIndex >= auftraegeZahl - 1) {
        _abschliessen();
      } else {
        _auftragIndex++;
        _neuerAuftrag();
      }
    }
  }

  void _abschliessen() {
    _phase = MarktRundenPhase.abgeschlossen;
    ergebnis = MarktErgebnis(
      klasse: klasse,
      auftraegeZahl: auftraegeZahl,
      erledigteAuftraege: _erledigt,
      versuche: _versuche,
      xp: xpFuerRunde(_erledigt),
      muenzBonus: muenzBonusFuerRunde(_erledigt),
      sterne: sterneFuerQuote(_versuche == 0 ? 0 : _erledigt / _versuche),
    );
    notifyListeners();
  }

  void _neuerAuftrag() {
    auftrag = MarktSzenarien.auftragFuerIndex(
      index: _auftragIndex,
      klasse: klasse,
      generator: _generator,
      rng: _rng,
    );
    // Neue Aufgabe → leere Merkliste: Jede falsche Antwort zählt pro Auftrag
    // höchstens einmal (Issue 86, Anforderung 7).
    _fehlerzaehler = RundenFehlerzaehler(antwortMelder: antwortMelder);
    // Issue #7: Ein neuer Auftrag startet im Schritt 1 des Stapel-Vergleichs
    // (für alle anderen Auftragsarten ohne Bedeutung).
    _vergleichsSchritt = VergleichsSchritt.stapelwahl;
    kasse.raeumeAb();
    _phase = MarktRundenPhase.einkauf;
    notifyListeners();
  }

  /// Nur für Tests: löst den aktuellen Auftrag über den echten Pfad
  /// (`bezahlen`/`antworten`, gleiches Muster wie `debugLoeseTruhe`); beim
  /// Stapel-Vergleich über beide Schritte (Issue #7: erst der größere Stapel,
  /// dann die Zahl).
  @visibleForTesting
  void debugLoeseAuftrag() {
    final aktueller = auftrag;
    if (aktueller == null) return;
    if (aktueller.istKassenAuftrag) {
      // Tisch freimachen und gierig mit dem größten Stück beginnen, bis die
      // Summe stimmt.
      kasse.raeumeAb();
      final stuecke = kasse.geldStuecke.toList()
        ..sort((a, b) => b.wert.compareTo(a.wert));
      var rest = aktueller.zielBetrag;
      while (rest > 0) {
        final passt = stuecke.firstWhere((s) => s.wert <= rest);
        kasse.legeDrauf(passt);
        rest -= passt.wert;
      }
      bezahlen();
    } else {
      if (stapelwahlOffen) {
        stapelWaehlen(aktueller.istGroessererStapel(0) ? 0 : 1);
      }
      antworten(aktueller.aufgabe.antwort);
    }
  }
}
