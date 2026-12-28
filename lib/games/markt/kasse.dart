/// Kassen-Logik des Mathe-Markts (N11, Entwurf Abschnitt 2: `kasse.dart`).
///
/// Reine Dart-Klasse ohne Flutter-Importe: Münzen und Scheine des
/// Geldschittens, die sichtbare Summe der gelegten Stücke und die Prüfung,
/// ob ein gelegter Betrag „passt“. Damit ist die Kasse direkt unit-testbar
/// (Entwurf Abschnitt 7: „Marktkasse (Summen, Wechselgeld)“).
library;

/// Ein wählbares Geldstück des Geldschittens: Münze oder Schein.
///
/// Münzen sind gold, Scheine sind bunt – beides große Touch-Flächen
/// (≥ 56 dp, Entwurf Abschnitt 4).
class GeldStueck {
  const GeldStueck({required this.wert, required this.istSchein})
    : assert(wert > 0, 'Nennwerte sind positiv.');

  /// Nennwert in €: Münzen 1/2/5/10, Scheine 20–500.
  final int wert;

  /// `true` für Scheine, `false` für Münzen.
  final bool istSchein;

  @override
  String toString() => '$wert €${istSchein ? ' (Schein)' : ' (Münze)'}';
}

/// Die Kasse: verwaltet die Münzen und Scheine auf dem Tisch.
///
/// Bezahlen funktioniert durch Antippen: Jeder Tipp legt ein Stück auf den
/// Tisch, die Summe wächst sichtbar; „Zurücklegen“ räumt den Tisch ab
/// (Entwurf, Abschnitt 4). Falsche Beträge werden **nie** bestraft – die
/// Kasse meldet nur, ob der Betrag schon stimmt.
class Kasse {
  /// Baut den Geldschlitten einer Klassenstufe.
  ///
  /// Klasse 1–2: Münzen 1/2/5/10 und Scheine 20/50 – jede Zielsumme der
  /// Geraden (≤ 100 €) ist damit legbar. Ab Klasse 3 kommen 100/200/500 dazu;
  /// einen 1000-€-Schein gibt es nicht (Issue #111). Beträge bis 2.000 € legt
  /// das Kind in Klasse 4 mit mehreren 500ern, höchstens fünf Scheine je
  /// Aufgabe.
  factory Kasse.fuerKlasse(int klasse) {
    final scheine = <int>[
      20,
      50,
      if (klasse >= 3) ..._grosseScheine,
    ];
    return Kasse(
      geldStuecke: [
        for (final wert in const <int>[1, 2, 5, 10])
          GeldStueck(wert: wert, istSchein: false),
        for (final wert in scheine) GeldStueck(wert: wert, istSchein: true),
      ],
    );
  }

  Kasse({required this.geldStuecke});

  /// Scheine ab Klasse 3 (reale Euro-Werte, der größte ist 500 €).
  static const List<int> _grosseScheine = <int>[100, 200, 500];

  /// Wählbare Münzen und Scheine des Schittens.
  final List<GeldStueck> geldStuecke;

  /// Die aktuell auf dem Tisch liegenden Stücke (in Legereihenfolge).
  final List<GeldStueck> _gelegt = <GeldStueck>[];

  /// Unveränderliche Sicht auf die liegenden Stücke.
  List<GeldStueck> get gelegt => List.unmodifiable(_gelegt);

  /// Sichtbare Summe der liegenden Stücke in €.
  int get summe => _gelegt.fold(0, (summe, stueck) => summe + stueck.wert);

  /// Legt ein Stück auf den Tisch (jeder Tipp, Entwurf Abschnitt 4).
  void legeDrauf(GeldStueck stueck) {
    if (stueck.wert <= 0) return;
    _gelegt.add(stueck);
  }

  /// Räumt den Tisch ab („Zurücklegen“-Knopf) – ein freundlicher Neustart
  /// ohne jeden Abzug.
  void raeumeAb() => _gelegt.clear();

  /// Ob die liegende Summe den Zielbetrag [ziel] trifft.
  ///
  /// Ein zu hoher Betrag ist **nicht** falsch im Sinne einer Strafe: Das
  /// Kind darf jederzeit zurücklegen; erst das Drücken der Kasse mit nicht
  /// passendem Betrag zählt als Versuch (freundlicher Anreiz, N11-3).
  bool trifftZiel(int ziel) => summe == ziel;

  /// Wie viele Stücke des Wertes [wert] bereits liegen (Anzeige der Chips).
  int anzahlGelegt(int wert) => _gelegt.where((s) => s.wert == wert).length;

  /// Anzahl der Tipps bei gieriger Scheinauswahl (immer das größte passende
  /// Stück zuerst), um [betrag] mit diesem Geldschlitten zu legen.
  int gierigeTipps(int betrag) {
    if (betrag <= 0) return 0;
    final absteigend = geldStuecke.toList()
      ..sort((a, b) => b.wert.compareTo(a.wert));
    var rest = betrag;
    var tipps = 0;
    while (rest > 0) {
      final passt = absteigend.firstWhere((s) => s.wert <= rest);
      rest -= passt.wert;
      tipps++;
    }
    return tipps;
  }
}
