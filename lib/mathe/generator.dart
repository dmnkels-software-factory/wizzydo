import 'dart:math' as math;

import 'aufgabe.dart';

/// Distanz-Klassen der falschen Antworten in Klasse 4 (AP4), gemessen in
/// Rundungs-Einheiten der richtigen Antwort ([MatheGenerator.rundungsEinheit]).
///
/// Jede Klasse-4-Aufgabe mit runder Antwort (endet auf Nullen) hat mindestens
/// eine nahe und mindestens eine ferne falsche Antwort – so verrät weder die
/// Rundung noch die Größe des Abstands die richtige Antwort.
enum DistanzKlasse {
  /// 1–2 Rundungs-Einheiten daneben: die letzte Stelle vor den Nullen ist
  /// um eins bis zwei verrutscht (168000 → 167000, 169000, 166000).
  nah,

  /// Ab 3 Rundungs-Einheiten daneben: die letzte Stelle ist deutlich oder
  /// eine Stelle weiter vorn ist verrutscht (168000 → 165000, 158000, 69000,
  /// 268000).
  fern,
}

/// **Ein** gemeinsamer Mathe-Aufgabengenerator für alle drei Spiele (N10,
/// Anforderung 2 der Spezifikation: keine dreifache Eigenimplementierung).
///
/// Rezepte entlang der Schwierigkeitsgeraden (Entwurf, Abschnitt 3):
/// - Einstiegsstufe (Vorschule, AP5): Zählen und Plus bis 10 –
///   `[einstiegsStufe]`; Spiele, die keine Zählaufgabe darstellen können,
///   fragen nur Plus bis 10.
/// - Klasse 1: Zahlenraum 20, +/−, keine Unterschreitung der 0.
/// - Klasse 2: Zahlenraum 100, +/− mit Zehnerübergängen.
/// - Klasse 3: Zahlenraum 1.000, kleines 1×1, ganzzahlige ÷, Sachaufgaben.
/// - Klasse 4: Zahlenraum bis 1.000.000 mit glatten Zahlen, 3-stellig ×
///   1-stellig, ÷ ohne Rest, Sachaufgaben.
///
/// Distraktoren sind ±1, ±10, Zifferndrehung und das Ergebnis der
/// Gegenoperation – alle ≥ 0, im Zahlenraum, eindeutig und zufällig
/// angeordnet. In Klasse 4 (AP4) enden falsche Antworten außerdem auf
/// genauso viele Nullen wie die richtige Antwort und liegen teils nah, teils
/// fern (siehe [MatheGenerator.rundungsEinheit] und [DistanzKlasse]), damit
/// die richtige Antwort nicht am Aussehen zu erkennen ist. Der Generator ist
/// deterministisch über einen injizierbaren [math.Random] (Test-Seam; nur
/// `nextInt`) und frei von Flutter-Importen.
class MatheGenerator {
  const MatheGenerator();

  /// Stufenwert der Einstiegsstufe für Vorschulkinder (AP5, Issue 37):
  /// „Zählen und Plus bis 10“, unterhalb der Klassenstufen – derselbe Wert
  /// wie `Lernstand.einstiegsStufe`.
  static const int einstiegsStufe = 0;

  /// Kleinste Stufe der Geraden (die Einstiegsstufe).
  static const int minKlasse = einstiegsStufe;

  /// Zahlenraum der Einstiegsstufe: Zählen und Plus bis 10.
  static const int zahlenraumEinstiegsstufe = 10;

  /// Größte Klassenstufe der Geraden (Zahlenraum 1.000.000).
  static const int maxKlasse = 4;

  /// Obergrenze der Geldbeträge im Mathe-Markt in Klasse 4 (AP9): 2.000 €,
  /// sodass jede Aufgabe mit mehreren 500ern in höchstens sechs Tipps lösbar
  /// ist (1.900 € = 3 × 500 € + 2 × 200 € und „Bezahlen“).
  static const int marktObergrenzeKlasse4 = 2000;

  /// Größter Abstand (in Rundungs-Einheiten), der noch zur Distanz-Klasse
  /// [DistanzKlasse.nah] zählt (AP4).
  static const int nahBisEinheiten = 2;

  /// Abstand (in Rundungs-Einheiten), ab dem eine ferne falsche Antwort als
  /// „deutlich verrutscht“ gilt – bis hierher hat nur die letzte Stelle vor
  /// den Nullen einen anderen Wert als bei der richtigen Antwort.
  static const int letzteStelleBisEinheiten = 9;

  /// Höchstabstand einer fernen falschen Antwort in Rundungs-Einheiten: der
  /// kleinere Wert von 99 und der richtigen Antwort selbst (in Einheiten),
  /// mindestens aber [letzteStelleBisEinheiten] – ferne Antworten liegen
  /// höchstens etwa so weit weg wie die Antwort groß ist.
  static const int fernBisEinheiten = 99;

  /// Anzahl der Nullen, mit denen [wert] endet (168000 → 3, 300 → 2, 7 → 0,
  /// 0 → 0).
  static int endendeNullen(int wert) {
    var nullen = 0;
    var rest = wert;
    while (rest != 0 && rest % 10 == 0) {
      nullen++;
      rest ~/= 10;
    }
    return nullen;
  }

  /// Rundungs-Einheit von [wert]: die größte Zehnerpotenz, durch die [wert]
  /// teilbar ist (7 → 1, 10 → 10, 120 → 10, 300 → 100, 168000 → 1000, 0 → 1).
  ///
  /// Das Maß der „Rundheit“: Zwei Zahlen sind genau dann genauso rund
  /// (enden auf genauso viele Nullen), wenn ihre Rundungs-Einheit gleich ist.
  static int rundungsEinheit(int wert) {
    var einheit = 1;
    for (var nullen = endendeNullen(wert); nullen > 0; nullen--) {
      einheit *= 10;
    }
    return einheit;
  }

  /// Distanz-Klasse der falschen Antwort [option] zur richtigen [antwort]
  /// (AP4): [DistanzKlasse.nah] bei höchstens [nahBisEinheiten]
  /// Rundungs-Einheiten Abstand, sonst [DistanzKlasse.fern].
  static DistanzKlasse distanzKlasse({
    required int antwort,
    required int option,
  }) {
    final einheiten = (option - antwort).abs() ~/ rundungsEinheit(antwort);
    return einheiten <= nahBisEinheiten
        ? DistanzKlasse.nah
        : DistanzKlasse.fern;
  }

  /// Zahlenraum je Stufe: Einstiegsstufe 10, danach je Klasse
  /// 20 / 100 / 1.000 / 1.000.000.
  static int zahlenraumFuerKlasse(int klasse) {
    RangeError.checkValueInInterval(klasse, minKlasse, maxKlasse, 'klasse');
    return const <int>[10, 20, 100, 1000, 1000000][klasse - minKlasse];
  }

  /// Antwort-Optionen je Klasse: 3 in Klasse 1–2, 4 in Klasse 3–4 (Entwurf,
  /// offener Punkt „Anzahl der Antwort-Optionen“).
  static int anzahlOptionenFuerKlasse(int klasse) => klasse <= 2 ? 3 : 4;

  /// Standard-Familien je Stufe: In der Einstiegsstufe nur Plus bis 10 (die
  /// Schatzsuche und das Duell zeigen nur Text, keine Zählaufgabe – das
  /// Zählen fragt nur der Mathe-Markt ausdrücklich an, Entwurf AP5); Klasse
  /// 1–2 nur +/−, ab Klasse 3 kommt Malnehmen/Teilen und Sachaufgaben dazu.
  static Set<Aufgabenfamilie> rechenFamilien(int klasse) {
    RangeError.checkValueInInterval(klasse, minKlasse, maxKlasse, 'klasse');
    if (klasse <= einstiegsStufe) return const {Aufgabenfamilie.add};
    if (klasse <= 2) return const {Aufgabenfamilie.add, Aufgabenfamilie.sub};
    return const {
      Aufgabenfamilie.add,
      Aufgabenfamilie.sub,
      Aufgabenfamilie.mul,
      Aufgabenfamilie.div,
      Aufgabenfamilie.sach,
    };
  }

  /// Erzeugt eine Aufgabe der Stufe [klasse] aus [familien] (Standard:
  /// [rechenFamilien]). In der Einstiegsstufe ([einstiegsStufe], AP5) sind
  /// nur [Aufgabenfamilie.zaehlen] und [Aufgabenfamilie.add] (Plus bis 10)
  /// stellbar – jede andere Familie fällt dort auf Plus bis 10 zurück
  /// (Entwurf AP5: „Spiele, die keine Zählaufgaben darstellen können, nutzen
  /// Plus bis 10 als Fallback“). Der [rng] macht die Erzeugung deterministisch
  /// testbar; ohne Angabe wird ein frischer Zufallsgenerator genutzt.
  MatheAufgabe erzeuge({
    int klasse = 1,
    Set<Aufgabenfamilie>? familien,
    math.Random? rng,
  }) {
    final stufe = klasse.clamp(minKlasse, maxKlasse);
    final random = rng ?? math.Random();
    final auswahl =
        (familien == null || familien.isEmpty)
            ? rechenFamilien(stufe)
            : familien;
    final familie = auswahl.elementAt(random.nextInt(auswahl.length));
    final kern = _kern(stufe, familie, random);
    final raum = zahlenraumFuerKlasse(stufe);
    final optionen = _optionen(
      kern,
      raum: raum,
      anzahl: anzahlOptionenFuerKlasse(stufe),
      rng: random,
      // AP4: In Klasse 4 sehen falsche Antworten genauso „rund“ aus wie die
      // richtige (bei allen Familien, deren Antwort auf Nullen endet).
      rundungBewahren: stufe == maxKlasse,
    );
    return MatheAufgabe(
      klasse: stufe,
      familie: familie,
      zauberspruch: kern.text,
      antwort: kern.antwort,
      optionen: optionen,
      zahlen: kern.zahlen,
    );
  }

  /// Inneres Aufgabenformat: Text, Antwort und optional das Ergebnis der
  /// Gegenoperation (guter Distraktor, Entwurf Abschnitt 3).
  static const int _maxVersuche = 60;

  _Kern _kern(int klasse, Aufgabenfamilie familie, math.Random rng) {
    if (klasse <= einstiegsStufe) {
      // Einstiegsstufe: Zählen, Geld-Summe (Plus bis 10 mit Operanden für
      // die Preisschilder des Mathe-Markts) und sonst Plus bis 10.
      return switch (familie) {
        Aufgabenfamilie.zaehlen => _zaehlen(rng),
        Aufgabenfamilie.geldSumme => _geldSumme(einstiegsStufe, rng),
        _ => _addition(einstiegsStufe, rng),
      };
    }
    switch (familie) {
      case Aufgabenfamilie.add:
        return _addition(klasse, rng);
      case Aufgabenfamilie.sub:
        return _subtraktion(klasse, rng);
      case Aufgabenfamilie.mul:
        return _multiplikation(klasse, rng);
      case Aufgabenfamilie.div:
        return _division(klasse, rng);
      case Aufgabenfamilie.geldSumme:
        return _geldSumme(klasse, rng);
      case Aufgabenfamilie.wechselgeld:
        return _wechselgeld(klasse, rng);
      case Aufgabenfamilie.anzahlVergleich:
        return _anzahlVergleich(klasse, rng);
      case Aufgabenfamilie.vielfache:
        return _vielfache(klasse, rng);
      case Aufgabenfamilie.zaehlen:
        return _zaehlen(rng);
      case Aufgabenfamilie.sach:
        return _sachaufgabe(klasse, rng);
    }
  }

  // ---- Rezepte ---------------------------------------------------------------

  _Kern _addition(int klasse, math.Random rng) {
    switch (klasse) {
      case einstiegsStufe:
        // Einstiegsstufe (AP5): Plus bis 10, beide Summanden ≥ 1.
        final summe = _ganzzahl(rng, 2, zahlenraumEinstiegsstufe);
        final a = _ganzzahl(rng, 1, summe - 1);
        final b = summe - a;
        return _Kern('$a + $b', summe, gegen: (a - b).abs());
      case 1:
        // Summe im Zahlenraum 20, beide Summanden ≥ 1.
        final summe = _ganzzahl(rng, 5, 20);
        final a = _ganzzahl(rng, 1, summe - 1);
        final b = summe - a;
        return _Kern('$a + $b', summe, gegen: (a - b).abs());
      case 2:
        // Zehnerübergang: Einer der Summanden ergeben zusammen ≥ 10.
        var a = 0, b = 0;
        for (var i = 0; i < _maxVersuche; i++) {
          a = _ganzzahl(rng, 13, 79);
          final maxB = math.min(100 - a, 40);
          if (maxB < 11 - a % 10) continue;
          b = _ganzzahl(rng, 11 - a % 10, maxB);
          if (a % 10 + b % 10 >= 10 && a + b <= 100) break;
        }
        return _Kern('$a + $b', a + b, gegen: (a - b).abs());
      case 3:
        final a = _ganzzahl(rng, 110, 880);
        final b = _ganzzahl(rng, 120, math.min(1000 - a, 880));
        return _Kern('$a + $b', a + b, gegen: (a - b).abs());
      default:
        // Glatte Tausender im Zahlenraum bis 1.000.000.
        final a = _glatteZahl(rng, 1000, 800000);
        final b = _glatteZahl(rng, 1000, math.min(990000 - a, 190000));
        return _Kern('$a + $b', a + b, gegen: (a - b).abs());
    }
  }

  _Kern _subtraktion(int klasse, math.Random rng) {
    switch (klasse) {
      case 1:
        // Keine Unterschreitung der 0: b ≤ a, beide im Zahlenraum 20.
        final a = _ganzzahl(rng, 4, 20);
        final b = _ganzzahl(rng, 1, a - 1);
        return _Kern('$a − $b', a - b, gegen: a + b);
      case 2:
        // Zehnerübergang: die Einer von b sind größer als die von a.
        var a = 42, b = 17;
        for (var i = 0; i < _maxVersuche; i++) {
          a = _ganzzahl(rng, 31, 99);
          b = _ganzzahl(rng, 2, math.min(a - 1, 48));
          if (b % 10 > a % 10) break;
        }
        return _Kern('$a − $b', a - b, gegen: a + b);
      case 3:
        final a = _ganzzahl(rng, 300, 1000);
        final b = _ganzzahl(rng, 110, a - 100);
        return _Kern('$a − $b', a - b, gegen: a + b);
      default:
        final a = _glatteZahl(rng, 20000, 990000);
        final b = _glatteZahl(rng, 1000, a - 1000);
        return _Kern('$a − $b', a - b, gegen: a + b);
    }
  }

  _Kern _multiplikation(int klasse, math.Random rng) {
    if (klasse <= 2) {
      // Unterhalb Klasse 3 (falls ausdrücklich angefragt): kleines 1×1 –
      // innerhalb des Zahlenraums der Klasse (Klasse 1: 4 × 4 = 16 ≤ 20).
      final a = _ganzzahl(rng, 2, klasse == 1 ? 4 : 10);
      final b = _ganzzahl(rng, 2, klasse == 1 ? 4 : 10);
      return _Kern('$a × $b', a * b);
    }
    if (klasse == 3) {
      final a = _ganzzahl(rng, 2, 10);
      final b = _ganzzahl(rng, 2, 10);
      return _Kern('$a × $b', a * b);
    }
    // Klasse 4: 3-stellig (glatt) × 1-stellig.
    final a = _ganzzahl(rng, 11, 99) * 10;
    final b = _ganzzahl(rng, 3, 9);
    return _Kern('$a × $b', a * b);
  }

  _Kern _division(int klasse, math.Random rng) {
    // Immer ohne Rest: aus a · b wird „a · b ÷ b“ mit Antwort a. Die Operanden
    // (Gesamtmenge, Teiler) trägt die Aufgabe in `zahlen` – der Mathe-Markt
    // malt daraus den Äpfel-Haufen und die Tüten (N11-2: Teilen ab Klasse 3).
    if (klasse <= 3) {
      final b = _ganzzahl(rng, 2, klasse == 4 ? 9 : 10);
      final a = _ganzzahl(rng, 2, 10);
      return _Kern('${a * b} ÷ $b', a, zahlen: [a * b, b]);
    }
    final b = _ganzzahl(rng, 3, 9);
    final a = _ganzzahl(rng, 12, 98) * 10;
    return _Kern('${a * b} ÷ $b', a, zahlen: [a * b, b]);
  }

  /// Zählen (Einstiegsstufe, AP5): „Wie viele?“ – die Anzahl steht in
  /// `zahlen`; der Mathe-Markt malt daraus den Apfel-Stapel, den das Kind
  /// zählt (ohne Zahl auf dem Schild).
  _Kern _zaehlen(math.Random rng) {
    final anzahl = _ganzzahl(rng, 2, zahlenraumEinstiegsstufe);
    return _Kern('Wie viele Äpfel?', anzahl, zahlen: [anzahl]);
  }

  _Kern _geldSumme(int klasse, math.Random rng) {
    switch (klasse) {
      case einstiegsStufe:
        // Einstiegsstufe (AP5): zwei Preise bis zusammen 10 €.
        final a = _ganzzahl(rng, 1, zahlenraumEinstiegsstufe - 1);
        final b = _ganzzahl(rng, 1, zahlenraumEinstiegsstufe - a);
        return _Kern(
          '$a € + $b €',
          a + b,
          gegen: (a - b).abs(),
          zahlen: [a, b],
        );
      case 1:
        final a = _ganzzahl(rng, 1, 9);
        final b = _ganzzahl(rng, 1, math.min(9, 20 - a));
        return _Kern('$a € + $b €', a + b, gegen: (a - b).abs(), zahlen: [a, b]);
      case 2:
        final a = _ganzzahl(rng, 12, 55);
        final b = _ganzzahl(rng, 11, math.min(45, 100 - a));
        return _Kern('$a € + $b €', a + b, gegen: (a - b).abs(), zahlen: [a, b]);
      case 3:
        final a = _ganzzahl(rng, 5, 45) * 10;
        final b = _ganzzahl(rng, 4, 40) * 10;
        return _Kern('$a € + $b €', a + b, gegen: (a - b).abs(), zahlen: [a, b]);
      default:
        // AP9: Obergrenze 2.000 € in Klasse 4 (glatte Hunderter, Summe
        // 400–2.000 €) – mit Scheinen bis 500 € gierig in höchstens 5
        // Scheinen (und samt Bezahlen-Tipp in höchstens 6 Tipps) legbar.
        final summeHunderter = _ganzzahl(rng, 4, marktObergrenzeKlasse4 ~/ 100);
        final aHunderter = _ganzzahl(rng, 2, summeHunderter - 2);
        final a = aHunderter * 100;
        final b = (summeHunderter - aHunderter) * 100;
        return _Kern('$a € + $b €', a + b, gegen: (a - b).abs(), zahlen: [a, b]);
    }
  }

  _Kern _wechselgeld(int klasse, math.Random rng) {
    // Schein − Preis = Wechselgeld; der Preis bleibt immer unter dem Schein
    // und das Wechselgeld im Zahlenraum der Klasse (Klasse 1: ≤ 20 €).
    final scheine =
        klasse == 1
            ? const <int>[10, 20]
            : klasse == 2
            ? const <int>[10, 20, 50]
            : klasse == 3
            ? const <int>[50, 100, 200, 500]
            : const <int>[200, 500];
    final schein = scheine[rng.nextInt(scheine.length)];
    final preis =
        klasse <= 2
            ? _ganzzahl(rng, 2, schein - 2)
            : klasse == 3
            ? _ganzzahl(rng, 3, (schein ~/ 10) - 1) * 10
            : _ganzzahl(rng, 1, (schein ~/ 100) - 1) * 100;
    return _Kern(
      '$schein € − $preis €',
      schein - preis,
      gegen: schein + preis,
      zahlen: [schein, preis],
    );
  }

  _Kern _anzahlVergleich(int klasse, math.Random rng) {
    // „Wie viele mehr?“ – Differenz zweier Anzahlen (Stapel-Vergleich).
    final raum = klasse == 1 ? 12 : klasse == 2 ? 40 : klasse == 3 ? 300 : 3000;
    final a = _ganzzahl(rng, (raum ~/ 3).clamp(4, raum), raum);
    final b = _ganzzahl(rng, 1, a - 2);
    return _Kern('$a − $b', a - b, gegen: a + b, zahlen: [a, b]);
  }

  _Kern _vielfache(int klasse, math.Random rng) {
    // „3 Tüten à 5 Äpfel“ – Vielfach-Kauf (Klasse 3–4, Anforderung N11).
    if (klasse <= 3) {
      final n = _ganzzahl(rng, 2, 6);
      final p = _ganzzahl(rng, 2, 9);
      return _Kern('$n Tüten à $p', n * p, zahlen: [n, p]);
    }
    // AP9: höchstens 6 Waren (das Regal zeigt bis zu 6 Waren, damit Regal,
    // Satz und Zielbetrag immer übereinstimmen); n × p liegt zwischen 60 € und
    // 540 € (≤ 2.000 €) und ist gierig in höchstens 5 Scheinen legbar.
    final n = _ganzzahl(rng, 3, 6);
    final p = _ganzzahl(rng, 2, 9) * 10;
    return _Kern('$n Tüten à $p', n * p, zahlen: [n, p]);
  }

  _Kern _sachaufgabe(int klasse, math.Random rng) {
    // Kurze Sachtexte (ab Klasse 3); darunter Addition mit kleiner Zahl.
    if (klasse <= 2) return _addition(klasse, rng);
    if (klasse == 3) {
      final variante = rng.nextInt(3);
      switch (variante) {
        case 0:
          final a = _ganzzahl(rng, 120, 780);
          final b = _ganzzahl(rng, 110, math.min(210, 1000 - a));
          return _Kern(
            'Der Drache findet $b Münzen zu seinen $a. Wie viele hat er?',
            a + b,
            gegen: (a - b).abs(),
          );
        case 1:
          final a = _ganzzahl(rng, 250, 990);
          final b = _ganzzahl(rng, 110, a - 100);
          return _Kern(
            'Von $a Sternen am Himmel verschwinden $b. Wie viele bleiben?',
            a - b,
            gegen: a + b,
          );
        default:
          final n = _ganzzahl(rng, 2, 9);
          final p = _ganzzahl(rng, 2, 9);
          return _Kern(
            'Anna hat $n Tüten mit je $p Äpfeln. Wie viele Äpfel sind das?',
            n * p,
          );
      }
    }
    final variante = rng.nextInt(2);
    if (variante == 0) {
      final a = _glatteZahl(rng, 20000, 800000);
      final b = _glatteZahl(rng, 1000, a - 1000);
      return _Kern(
        'Die Burg zählt $a Steine, $b fallen ab. Wie viele bleiben?',
        a - b,
        gegen: a + b,
      );
    }
    final kisten = _ganzzahl(rng, 11, 99) * 10;
    final pro = _ganzzahl(rng, 3, 9);
    return _Kern(
      'Ein Schiff lädt $kisten Kisten mit je $pro Münzen. Wie viele Münzen?',
      kisten * pro,
    );
  }

  // ---- Distraktoren & Optionen ----------------------------------------------

  /// Baut die gemischten Optionen: richtige Antwort + Distraktoren.
  static List<int> _optionen(
    _Kern kern, {
    required int raum,
    required int anzahl,
    required math.Random rng,
    required bool rundungBewahren,
  }) {
    final distractoren = _distraktoren(
      kern.antwort,
      raum: raum,
      anzahl: anzahl - 1,
      gegen: kern.gegen,
      rng: rng,
      rundungBewahren: rundungBewahren,
    );
    final optionen = <int>[kern.antwort, ...distractoren]..shuffle(rng);
    return optionen;
  }

  /// Falsche Antworten: In Klasse 4 (AP4) genauso rund wie die richtige
  /// Antwort, sobald diese auf Nullen endet – sonst und in Klasse 1–3 die
  /// klassischen Distraktoren. Alle ≥ 0, im Zahlenraum, eindeutig, nie die
  /// richtige Antwort.
  static List<int> _distraktoren(
    int antwort, {
    required int raum,
    required int anzahl,
    required int? gegen,
    required math.Random rng,
    required bool rundungBewahren,
  }) {
    if (rundungBewahren && antwort % 10 == 0) {
      final runde = _rundeDistraktoren(
        antwort,
        raum: raum,
        anzahl: anzahl,
        gegen: gegen,
        rng: rng,
      );
      if (runde.length >= anzahl) return runde;
      // Reichen die rundungsgleichen Kandidaten nicht aus (kaum möglich:
      // nur bei Antworten ganz am Rand des Zahlenraums), füllen die
      // klassischen Kandidaten den Rest auf.
      return <int>[
        ...runde,
        ..._klassischeDistraktoren(
          antwort,
          raum: raum,
          anzahl: anzahl,
          gegen: gegen,
          rng: rng,
          ausgeschlossen: runde.toSet(),
        ),
      ].take(anzahl).toList();
    }
    return _klassischeDistraktoren(
      antwort,
      raum: raum,
      anzahl: anzahl,
      gegen: gegen,
      rng: rng,
      ausgeschlossen: const <int>{},
    );
  }

  /// Klassische Distraktoren (Klasse 1–3): ±1, ±2, +5, ±10, +20, ±100,
  /// Zifferndrehung, Gegenoperation – alle ≥ 0, im Zahlenraum, eindeutig,
  /// nie die richtige Antwort und nichts aus [ausgeschlossen].
  static List<int> _klassischeDistraktoren(
    int antwort, {
    required int raum,
    required int anzahl,
    required int? gegen,
    required math.Random rng,
    required Set<int> ausgeschlossen,
  }) {
    final kandidaten = <int>{
      if (gegen != null && gegen != antwort && gegen >= 0 && gegen <= raum)
        gegen,
      antwort + 1,
      antwort - 1,
      antwort + 10,
      antwort - 10,
      antwort + 2,
      antwort - 2,
      if (antwort >= 10 && antwort <= 99) _zifferndrehung(antwort),
      antwort + 100,
      antwort - 100,
      antwort + 5,
      antwort + 20,
    };
    // Puffer auffüllen, falls die nahen Kandidaten nicht reichen (z. B.
    // Antwort 0 oder 1 in Klasse 1).
    var schritt = 3;
    while (kandidaten.length < anzahl + 2) {
      var wert = antwort + schritt * 7;
      if (wert > raum) wert = antwort + schritt;
      if (wert > raum) wert = antwort - schritt;
      if (wert >= 0 && wert <= raum) kandidaten.add(wert);
      schritt++;
      if (schritt > 40) break;
    }
    final gueltig =
        kandidaten
            .where(
              (wert) =>
                  wert >= 0 &&
                  wert <= raum &&
                  wert != antwort &&
                  !ausgeschlossen.contains(wert),
            )
            .toList()
          ..shuffle(rng);
    return gueltig.take(anzahl).toList();
  }

  /// Rundungsgleiche falsche Antworten für Klasse 4 (AP4).
  ///
  /// Alle Kandidaten sind Vielfache der Rundungs-Einheit der [antwort], ohne
  /// weitere Nullen am Ende – sie sehen damit genauso rund aus wie die
  /// richtige Antwort. Je Aufgabe gibt es mindestens eine nahe und eine ferne
  /// falsche Antwort ([DistanzKlasse]); ferne stammen zur Hälfte aus 3–9 und
  /// zur Hälfte aus 10–99 Einheiten Abstand (höchstens [fernBisEinheiten]
  /// Einheiten bzw. so viel Einheiten wie die Antwort hat, mindestens aber
  /// [letzteStelleBisEinheiten]). Wie viele falsche
  /// Antworten unterhalb und wie viele oberhalb liegen, ist gleichverteilt –
  /// die richtige Antwort steht genauso oft als kleinste, als größte und
  /// dazwischen. Das Ergebnis der Gegenoperation ([gegen]) zählt mit, wenn es
  /// genauso rund ist.
  ///
  /// Liefert höchstens [anzahl] Kandidaten (weniger, wenn der Zahlenraum am
  /// Rand nicht hergibt – der Aufrufer füllt dann auf).
  static List<int> _rundeDistraktoren(
    int antwort, {
    required int raum,
    required int anzahl,
    required int? gegen,
    required math.Random rng,
  }) {
    final einheit = rundungsEinheit(antwort);
    final stamm = antwort ~/ einheit;

    /// Gleich rund: Vielfaches der Einheit ohne weitere Nullen, im Raum.
    bool rundGleich(int wert) =>
        wert > 0 && wert <= raum && rundungsEinheit(wert) == einheit;

    // Kandidaten je Richtung (unten/oben) und Abstand: nah (1–2 Einheiten),
    // fern an der letzten Stelle (3–9), fern weiter vorn (ab 10).
    final unten = List.generate(3, (_) => <int>[]);
    final oben = List.generate(3, (_) => <int>[]);
    final bis = math.min(
      fernBisEinheiten,
      math.max(letzteStelleBisEinheiten, stamm),
    );
    for (var k = 1; k <= bis; k++) {
      final slot = _fernSlot(k);
      final runter = (stamm - k) * einheit;
      final hoch = (stamm + k) * einheit;
      if (rundGleich(runter)) unten[slot].add(runter);
      if (rundGleich(hoch)) oben[slot].add(hoch);
    }
    // Gegenoperation: nur Kandidat, wenn genauso rund; gleiche Richtung und
    // Abstands-Slot wie jeder andere Kandidat.
    final rundGegen = gegen != null && rundGleich(gegen) ? gegen : null;
    if (rundGegen != null) {
      final seite = rundGegen < antwort ? unten : oben;
      final slot = _fernSlot((rundGegen - antwort).abs() ~/ einheit);
      if (!seite[slot].contains(rundGegen)) seite[slot].add(rundGegen);
    }

    final nahUnten = unten[0].length;
    final nahOben = oben[0].length;
    final fernUnten = unten[1].length + unten[2].length;
    final fernOben = oben[1].length + oben[2].length;
    final nahCap = nahUnten + nahOben;
    final fernCap = fernUnten + fernOben;
    if (nahCap + fernCap == 0) return const <int>[];

    // Wie viele nahe, wie viele ferne? Beide Klassen kommen vor.
    final gesamt = math.min(anzahl, nahCap + fernCap);
    final int nNah;
    if (nahCap == 0) {
      nNah = 0;
    } else if (fernCap == 0) {
      nNah = gesamt;
    } else {
      final lo = math.max(1, gesamt - fernCap);
      final hi = math.min(gesamt - 1, nahCap);
      nNah = _ausIntervall(rng, lo, hi);
    }
    final nFern = gesamt - nNah;

    // Wie viele davon unterhalb der richtigen Antwort? Über alles Machbare
    // gleichverteilt.
    final nUnten = _ausIntervall(
      rng,
      math.max(0, nNah - nahOben) + math.max(0, nFern - fernOben),
      math.min(nNah, nahUnten) + math.min(nFern, fernUnten),
    );
    final nNahUnten = _ausIntervall(
      rng,
      math.max(
        math.max(0, nNah - nahOben),
        nUnten - math.min(nFern, fernUnten),
      ),
      math.min(
        math.min(nNah, nahUnten),
        nUnten - math.max(0, nFern - fernOben),
      ),
    );

    final gewaehlt = <int>[];
    for (var i = 0; i < nNahUnten; i++) {
      _zieheIn(unten[0], rng, rundGegen, gewaehlt);
    }
    for (var i = nNahUnten; i < nNah; i++) {
      _zieheIn(oben[0], rng, rundGegen, gewaehlt);
    }
    final nFernUnten = nUnten - nNahUnten;
    _zieheFern(unten, nFernUnten, rng, rundGegen, gewaehlt);
    _zieheFern(oben, nFern - nFernUnten, rng, rundGegen, gewaehlt);
    return gewaehlt;
  }

  /// Abstands-Slot (0 = nah, 1 = fern an der letzten Stelle, 2 = fern weiter
  /// vorn verrutscht) für einen Abstand von [einheiten] Rundungs-Einheiten.
  static int _fernSlot(int einheiten) {
    if (einheiten <= nahBisEinheiten) return 0;
    if (einheiten <= letzteStelleBisEinheiten) return 1;
    return 2;
  }

  /// Gleichverteilt gezogene ganze Zahl aus [lo] .. [hi] (ist `hi < lo`,
  /// gibt es nur eine Möglichkeit und [lo] wird geliefert).
  static int _ausIntervall(math.Random rng, int lo, int hi) =>
      hi <= lo ? lo : lo + rng.nextInt(hi - lo + 1);

  /// Entnimmt [pool] ein zufälliges Element und legt es zu [ziel]; liegt
  /// [bevorzugt] darin, kommt es mit der Hälfte der Wahrscheinlichkeit.
  /// Ein leerer [pool] wird übergangen (der Aufrufer füllt dann auf).
  static void _zieheIn(
    List<int> pool,
    math.Random rng,
    int? bevorzugt,
    List<int> ziel,
  ) {
    if (pool.isEmpty) return;
    pool.shuffle(rng);
    if (bevorzugt != null && pool.contains(bevorzugt) && rng.nextInt(2) == 0) {
      pool.remove(bevorzugt);
      ziel.add(bevorzugt);
      return;
    }
    ziel.add(pool.removeLast());
  }

  /// Entnimmt einer Richtung [anzahl] ferne Kandidaten, abwechselnd aus
  /// „letzte Stelle verrutscht“ (Slot 1) und „weiter vorn verrutscht“
  /// (Slot 2); ist ein Slot leer, kommt alles aus dem anderen.
  static void _zieheFern(
    List<List<int>> seite,
    int anzahl,
    math.Random rng,
    int? bevorzugt,
    List<int> ziel,
  ) {
    var erstWeit = anzahl > 0 && rng.nextInt(2) == 0;
    for (var i = 0; i < anzahl; i++) {
      final erst = erstWeit ? 2 : 1;
      final zweit = erstWeit ? 1 : 2;
      _zieheIn(
        seite[erst].isNotEmpty ? seite[erst] : seite[zweit],
        rng,
        bevorzugt,
        ziel,
      );
      erstWeit = !erstWeit;
    }
  }

  /// Dreht die Ziffern einer zweistelligen Zahl (23 → 32).
  static int _zifferndrehung(int wert) {
    final gedreht = (wert % 10) * 10 + wert ~/ 10;
    return gedreht == wert ? -1 : gedreht;
  }

  // ---- Helfer ----------------------------------------------------------------

  static int _ganzzahl(math.Random rng, int min, int max) {
    if (max <= min) return min;
    return min + rng.nextInt(max - min + 1);
  }

  /// Glatte Zahl (Vielfaches von 1000) zwischen [min] und [max].
  static int _glatteZahl(math.Random rng, int min, int max) {
    final unten = (min / 1000).ceil();
    final oben = (max / 1000).floor();
    if (oben <= unten) return unten * 1000;
    return _ganzzahl(rng, unten, oben) * 1000;
  }
}

/// Innere Aufgabenrepräsentation (Text + Antwort + Gegenoperation).
class _Kern {
  const _Kern(this.text, this.antwort, {this.gegen, this.zahlen = const <int>[]});

  final String text;
  final int antwort;

  /// Ergebnis der Gegenoperation (Distraktor) oder `null`.
  final int? gegen;

  /// Operanden in Text-Reihenfolge (siehe `MatheAufgabe.zahlen`, N11).
  final List<int> zahlen;
}
