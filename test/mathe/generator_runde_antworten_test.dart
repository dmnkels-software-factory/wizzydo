import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/duell/runde.dart';
import 'package:lernolino/games/markt/runde.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/mathe/aufgabe.dart';
import 'package:lernolino/mathe/generator.dart';

/// AP4 (Issue 37, „Klasse 4: falsche Antworten nicht erkennbar“): In Klasse 4
/// sehen falsche Antworten genauso „rund“ aus wie die richtige (gleiche
/// Anzahl endender Nullen – bei Plus, Minus, Division und damit bei allen
/// Familien mit runder Antwort), und sie stammen aus mehreren
/// Distanz-Klassen (nah und fern). Weder Rundung noch Größe der Abweichung
/// verraten die richtige Antwort. Klasse 1–3 bleibt unverändert.
///
/// Die Rundung wird hier unabhängig vom Generator bestimmt (eigene Zählung
/// der endenden Nullen), damit der Test nicht nur die Helfer des Generators
/// gegen sich selbst prüft.
void main() {
  const generator = MatheGenerator();
  const aufgabenJeOperator = 500;
  const operatoren = [
    Aufgabenfamilie.add,
    Aufgabenfamilie.sub,
    Aufgabenfamilie.div,
  ];

  /// Anzahl der Nullen am Ende von [wert] (168000 → 3, 7 → 0).
  int nullen(int wert) {
    var anzahl = 0;
    var rest = wert;
    while (rest != 0 && rest % 10 == 0) {
      anzahl++;
      rest ~/= 10;
    }
    return anzahl;
  }

  /// Rundungs-Einheit von [wert]: 10^(endende Nullen).
  int einheit(int wert) {
    var potenz = 1;
    for (var i = nullen(wert); i > 0; i--) {
      potenz *= 10;
    }
    return potenz;
  }

  /// Abstand einer falschen Antwort von der richtigen in Rundungs-Einheiten.
  int abstand(MatheAufgabe aufgabe, int option) =>
      (option - aufgabe.antwort).abs() ~/ einheit(aufgabe.antwort);

  List<int> falsche(MatheAufgabe aufgabe) =>
      aufgabe.optionen.where((o) => o != aufgabe.antwort).toList();

  /// Ergebnis der Gegenoperation einer Rechnung „a + b“/„a − b“ aus dem
  /// Spruch (leer, wenn der Spruch keine solche Rechnung ist).
  List<int> gegenoperation(MatheAufgabe aufgabe) {
    final teile = aufgabe.zauberspruch.split(' ');
    if (teile.length != 3 || (teile[1] != '+' && teile[1] != '−')) {
      return const <int>[];
    }
    final a = int.parse(teile[0]);
    final b = int.parse(teile[2]);
    return [teile[1] == '+' ? (a - b).abs() : a + b];
  }

  MatheAufgabe klasse4(Aufgabenfamilie familie, int seed) => generator.erzeuge(
    klasse: 4,
    familien: {familie},
    rng: math.Random(seed * 31 + 4),
  );

  /// Rang der richtigen Antwort unter den vier sortierten Optionen
  /// (0 = kleinste, 3 = größte).
  int rang(MatheAufgabe aufgabe) {
    final sortiert = aufgabe.optionen.toList()..sort();
    return sortiert.indexOf(aufgabe.antwort);
  }

  /// Raten nach Strategie: Welche Option würde ein ratendes Kind tippen?
  int rate(String strategie, MatheAufgabe aufgabe) {
    final optionen = aufgabe.optionen;
    switch (strategie) {
      case 'kleinste':
        return optionen.reduce(math.min);
      case 'größte':
        return optionen.reduce(math.max);
      case 'Mittelwert':
        final mittel = optionen.reduce((a, b) => a + b) / optionen.length;
        return optionen.reduce(
          (a, b) => (a - mittel).abs() <= (b - mittel).abs() ? a : b,
        );
      default: // 'Mitte': kleinste Abstandssumme zu allen anderen Optionen
        return optionen.reduce((a, b) {
          int summe(int x) =>
              optionen.map((o) => (o - x).abs()).reduce((p, q) => p + q);
          return summe(a) <= summe(b) ? a : b;
        });
    }
  }

  /// Grundregeln jeder Klasse-4-Aufgabe: vier eindeutige Optionen, alle ≥ 0
  /// und im Zahlenraum, die richtige dabei – und endet die richtige Antwort
  /// auf Nullen, enden alle Optionen auf genauso viele.
  void pruefeRundung(MatheAufgabe aufgabe, String kontext) {
    expect(aufgabe.optionen, hasLength(4), reason: '$kontext: vier Optionen');
    expect(
      aufgabe.optionen.toSet(),
      hasLength(4),
      reason: '$kontext: Optionen sind eindeutig: ${aufgabe.optionen}',
    );
    expect(aufgabe.optionen, contains(aufgabe.antwort), reason: kontext);
    for (final option in aufgabe.optionen) {
      expect(option, greaterThanOrEqualTo(0), reason: '$kontext: $option');
      expect(option, lessThanOrEqualTo(1000000), reason: '$kontext: $option');
    }
    if (aufgabe.antwort % 10 != 0) return;
    for (final option in aufgabe.optionen) {
      expect(
        nullen(option),
        nullen(aufgabe.antwort),
        reason:
            '$kontext: ${aufgabe.optionen} → $option endet nicht auf '
            'genauso viele Nullen wie ${aufgabe.antwort}',
      );
    }
  }

  group('Helfer: Rundungs-Einheit und Distanz-Klasse', () {
    test('endendeNullen zählt die Nullen am Ende', () {
      expect(MatheGenerator.endendeNullen(168000), 3);
      expect(MatheGenerator.endendeNullen(120000), 4);
      expect(MatheGenerator.endendeNullen(300), 2);
      expect(MatheGenerator.endendeNullen(120), 1);
      expect(MatheGenerator.endendeNullen(1000000), 6);
      expect(MatheGenerator.endendeNullen(7), 0);
      expect(MatheGenerator.endendeNullen(0), 0);
    });

    test('rundungsEinheit ist die größte teilende Zehnerpotenz', () {
      expect(MatheGenerator.rundungsEinheit(7), 1);
      expect(MatheGenerator.rundungsEinheit(10), 10);
      expect(MatheGenerator.rundungsEinheit(120), 10);
      expect(MatheGenerator.rundungsEinheit(300), 100);
      expect(MatheGenerator.rundungsEinheit(168000), 1000);
      expect(MatheGenerator.rundungsEinheit(120000), 10000);
      expect(MatheGenerator.rundungsEinheit(0), 1);
    });

    test('distanzKlasse: 1–2 Einheiten sind nah, ab 3 fern', () {
      DistanzKlasse klasse(int antwort, int option) =>
          MatheGenerator.distanzKlasse(antwort: antwort, option: option);
      expect(klasse(168000, 169000), DistanzKlasse.nah);
      expect(klasse(168000, 166000), DistanzKlasse.nah);
      expect(klasse(168000, 165000), DistanzKlasse.fern);
      expect(klasse(168000, 158000), DistanzKlasse.fern);
      expect(klasse(168000, 268000), DistanzKlasse.fern);
      expect(klasse(120, 130), DistanzKlasse.nah);
      expect(klasse(120, 150), DistanzKlasse.fern);
      expect(klasse(300, 200), DistanzKlasse.nah);
      expect(klasse(300, 600), DistanzKlasse.fern);
    });
  });

  group('AP4-9 (Issue 37): Falsche Antworten sehen in Klasse 4 genauso „rund“ '
      'aus wie die richtige', () {
    for (final familie in operatoren) {
      test(
        '$familie: $aufgabenJeOperator Aufgaben, alle Optionen gleich rund',
        () {
          for (var seed = 0; seed < aufgabenJeOperator; seed++) {
            final aufgabe = klasse4(familie, seed);
            expect(
              aufgabe.antwort % 10,
              0,
              reason: '$familie: Antworten in Klasse 4 sind rund: $aufgabe',
            );
            pruefeRundung(aufgabe, '$familie, Seed $seed');
          }
        },
      );
    }

    test('Die Strategie „die (einzige) runde Zahl“ trifft nur jede vierte '
        'Option: alle vier sind gleich rund', () {
      for (final familie in operatoren) {
        for (var seed = 0; seed < aufgabenJeOperator; seed++) {
          final aufgabe = klasse4(familie, seed);
          final rund = aufgabe.optionen.where(
            (o) => nullen(o) == nullen(aufgabe.antwort),
          );
          expect(rund, hasLength(4), reason: '$familie: ${aufgabe.optionen}');
          // Keine Option ist „runder“ als eine andere.
          expect(
            aufgabe.optionen.map(nullen).toSet(),
            hasLength(1),
            reason: '$familie: ${aufgabe.optionen}',
          );
        }
      }
    });

    test('Alle Familien der Klasse 4: endet die Antwort auf Nullen, sind alle '
        'falschen Antworten genauso rund', () {
      for (final familie in Aufgabenfamilie.values) {
        for (var seed = 0; seed < 600; seed++) {
          pruefeRundung(klasse4(familie, seed), '$familie, Seed $seed');
        }
      }
    });

    test('Die Spiele stellen in Klasse 4 nur solche Aufgaben: Schatzsuche, '
        'Duell und Markt', () {
      for (var seed = 0; seed < 12; seed++) {
        final schatz = SchatzRunde(klasse: 4, rng: math.Random(seed));
        var schutz = 0;
        while (schatz.phase != SchatzRundenPhase.abgeschlossen) {
          if (++schutz > 40) fail('Schatzsuche (Seed $seed) endet nicht');
          if (schatz.phase == SchatzRundenPhase.frage) {
            pruefeRundung(schatz.aufgabe!, 'Schatzsuche, Seed $seed');
            schatz.debugLoeseTruhe();
          }
          schatz.tick(SchatzRunde.wechselDauer + 0.1);
        }

        final duell = DuellRunde(
          klasse: 4,
          ligaIndex: seed % 4,
          rng: math.Random(seed),
        );
        schutz = 0;
        while (duell.phase != DuellPhase.abgeschlossen) {
          if (++schutz > 60) fail('Duell (Seed $seed) endet nicht');
          while (duell.phase != DuellPhase.frage &&
              duell.phase != DuellPhase.abgeschlossen) {
            duell.tick(DuellRunde.erfolgDauer);
          }
          if (duell.phase == DuellPhase.abgeschlossen) break;
          pruefeRundung(duell.aufgabe!, 'Duell, Seed $seed');
          duell.debugAntworteRichtig();
          duell.tick(DuellRunde.erfolgDauer);
        }

        final markt = MarktRunde(klasse: 4, rng: math.Random(seed));
        while (markt.phase != MarktRundenPhase.abgeschlossen) {
          pruefeRundung(markt.auftrag!.aufgabe, 'Markt, Seed $seed');
          markt.debugLoeseAuftrag();
          markt.tick(MarktRunde.lobDauer + 0.1);
        }
      }
    });
  });

  group('AP4-10 (Issue 37): Falsche Antworten stammen aus mehreren '
      'Distanz-Klassen', () {
    test('Jede Aufgabe hat mindestens eine nahe und eine ferne falsche '
        'Antwort', () {
      for (final familie in operatoren) {
        for (var seed = 0; seed < aufgabenJeOperator; seed++) {
          final aufgabe = klasse4(familie, seed);
          final abstaende = falsche(aufgabe)
              .map((o) => abstand(aufgabe, o))
              .toList();
          final nah = abstaende.where((k) => k >= 1 && k <= 2).length;
          final fern = abstaende.where((k) => k >= 3).length;
          expect(nah, greaterThanOrEqualTo(1), reason: '$familie: $aufgabe');
          expect(fern, greaterThanOrEqualTo(1), reason: '$familie: $aufgabe');
          expect(
            nah + fern,
            3,
            reason: '$familie: Abstände $abstaende bei ${aufgabe.optionen}',
          );
        }
      }
    });

    test('distanzKlasse des Generators stimmt mit dem Abstand überein', () {
      for (final familie in operatoren) {
        for (var seed = 0; seed < aufgabenJeOperator; seed++) {
          final aufgabe = klasse4(familie, seed);
          for (final option in falsche(aufgabe)) {
            final erwartet = abstand(aufgabe, option) <= 2
                ? DistanzKlasse.nah
                : DistanzKlasse.fern;
            expect(
              MatheGenerator.distanzKlasse(
                antwort: aufgabe.antwort,
                option: option,
              ),
              erwartet,
              reason: '$familie: $aufgabe, Option $option',
            );
          }
        }
      }
    });

    test('Nahe liegen 1–2 Einheiten daneben, ferne ab 3 und höchstens so weit '
        'weg wie die Antwort Einheiten hat (mindestens bis 9, höchstens 99)',
        () {
      for (final familie in operatoren) {
        for (var seed = 0; seed < aufgabenJeOperator; seed++) {
          final aufgabe = klasse4(familie, seed);
          final stamm = aufgabe.antwort ~/ einheit(aufgabe.antwort);
          final maxFern = math.min(99, math.max(9, stamm));
          for (final option in falsche(aufgabe)) {
            final k = abstand(aufgabe, option);
            expect(k, greaterThanOrEqualTo(1), reason: '$familie: $aufgabe');
            // Das Ergebnis der Gegenoperation darf weiter weg liegen als
            // die Obergrenze (beim Plus liegt es unter, beim Minus über der
            // richtigen Antwort).
            if (k > maxFern) {
              expect(
                option,
                anyOf(gegenoperation(aufgabe)),
                reason: '$familie: $aufgabe – Abstand $k über $maxFern',
              );
            }
          }
        }
      }
    });

    test('Ferne Antworten stammen zur Hälfte aus 3–9 und zur Hälfte aus '
        'ab 10 Einheiten: viele verschiedene Abstände', () {
      for (final familie in operatoren) {
        var letzteStelle = 0;
        var weiterVorn = 0;
        final abstaende = <int>{};
        for (var seed = 0; seed < 2000; seed++) {
          final aufgabe = klasse4(familie, seed);
          for (final option in falsche(aufgabe)) {
            final k = abstand(aufgabe, option);
            abstaende.add(k);
            if (k <= 2) continue;
            if (k <= 9) {
              letzteStelle++;
            } else {
              weiterVorn++;
            }
          }
        }
        // Je Aufgabe 1–2 ferne Antworten → 3000 bis 6000 ferne insgesamt.
        final fernGesamt = letzteStelle + weiterVorn;
        expect(
          letzteStelle / fernGesamt,
          inInclusiveRange(0.35, 0.65),
          reason:
              '$familie: $letzteStelle letzte Stelle, $weiterVorn weiter '
              'vorn',
        );
        expect(
          abstaende.length,
          greaterThan(60),
          reason: '$familie: viele verschiedene Abstände',
        );
      }
    });

    test('Die Größe der Abweichung verrät die richtige Antwort nicht: '
        'Raten nach Wert trifft etwa jede vierte Option', () {
      const strategien = ['kleinste', 'größte', 'Mittelwert', 'Mitte'];
      for (final familie in operatoren) {
        const n = 1500;
        final treffer = {for (final s in strategien) s: 0};
        for (var seed = 0; seed < n; seed++) {
          final aufgabe = klasse4(familie, seed);
          for (final strategie in strategien) {
            if (rate(strategie, aufgabe) == aufgabe.antwort) {
              treffer[strategie] = treffer[strategie]! + 1;
            }
          }
        }
        for (final strategie in strategien) {
          expect(
            treffer[strategie]! / n,
            inInclusiveRange(0.15, 0.35),
            reason:
                '$familie: Strategie „$strategie“ trifft '
                '${treffer[strategie]} von $n – ohne Rechnen sind es 25 % '
                '(eine von vier Optionen)',
          );
        }
      }
    });

    test('Die richtige Antwort steht genauso oft als kleinste, als größte und '
        'dazwischen', () {
      for (final familie in operatoren) {
        const n = 1500;
        final rage = [0, 0, 0, 0];
        for (var seed = 0; seed < n; seed++) {
          rage[rang(klasse4(familie, seed))]++;
        }
        for (var position = 0; position < 4; position++) {
          expect(
            rage[position] / n,
            inInclusiveRange(0.15, 0.35),
            reason:
                '$familie: Rang $position in ${rage[position]} von $n '
                'Aufgaben – gleichverteilt wären es 25 %',
          );
        }
      }
    });

    test('Das Ergebnis der Gegenoperation bleibt falsche Antwort, wenn es '
        'genauso rund ist', () {
      for (final familie in [Aufgabenfamilie.add, Aufgabenfamilie.sub]) {
        var moeglich = 0;
        var dabei = 0;
        for (var seed = 0; seed < 3000; seed++) {
          final aufgabe = klasse4(familie, seed);
          final gegen = gegenoperation(aufgabe).single;
          if (nullen(gegen) != nullen(aufgabe.antwort)) continue;
          moeglich++;
          if (falsche(aufgabe).contains(gegen)) dabei++;
        }
        expect(
          moeglich,
          greaterThan(100),
          reason:
              '$familie: Fälle mit '
              'rundem Gegenoperations-Ergebnis kommen vor',
        );
        expect(
          dabei,
          greaterThan(moeglich * 0.05),
          reason:
              '$familie: '
              '$dabei von $moeglich',
        );
      }
    });
  });

  group('Klassen 1–3 bleiben unverändert', () {
    test('Distraktoren der Klassen 1–3 sind dieselben wie vor AP4 '
        '(Snapshot)', () {
      /// FNV-1a über die Zeichen eines Texts (stabil, unabhängig von Dart).
      int fnv(String text) {
        var hash = 0x811C9DC5;
        for (final zeichen in text.codeUnits) {
          hash ^= zeichen;
          hash = (hash * 0x01000193) & 0xFFFFFFFF;
        }
        return hash;
      }

      /// Prüfsumme der Aufgabenfolge einer Familie in einer Klasse: 200
      /// Aufgaben (Seeds 0..199), Text, Antwort und Optionen.
      int pruefsumme(Aufgabenfamilie familie, int klasse) {
        var digest = 0x811C9DC5;
        for (var seed = 0; seed < 200; seed++) {
          final aufgabe = generator.erzeuge(
            klasse: klasse,
            familien: {familie},
            rng: math.Random(seed * 31 + klasse),
          );
          digest ^= fnv(aufgabe.toString());
          digest = (digest * 0x01000193) & 0xFFFFFFFF;
        }
        return digest;
      }

      // Vielfache werden erst ab Klasse 3 angefragt (N11); die unteren
      // Klassen bleiben hier außen vor.
      const erwartet = <(Aufgabenfamilie, int, int)>[
        (Aufgabenfamilie.add, 1, 2835292002),
        (Aufgabenfamilie.add, 2, 804496576),
        (Aufgabenfamilie.add, 3, 881989077),
        (Aufgabenfamilie.sub, 1, 1808415292),
        (Aufgabenfamilie.sub, 2, 1495424380),
        (Aufgabenfamilie.sub, 3, 224681469),
        (Aufgabenfamilie.mul, 1, 1110486726),
        (Aufgabenfamilie.mul, 2, 2014364282),
        (Aufgabenfamilie.mul, 3, 1322949933),
        (Aufgabenfamilie.div, 1, 3348665463),
        (Aufgabenfamilie.div, 2, 594208306),
        (Aufgabenfamilie.div, 3, 1897119793),
        (Aufgabenfamilie.geldSumme, 1, 61102970),
        (Aufgabenfamilie.geldSumme, 2, 1496327500),
        (Aufgabenfamilie.geldSumme, 3, 3743451896),
        (Aufgabenfamilie.wechselgeld, 1, 750595213),
        (Aufgabenfamilie.wechselgeld, 2, 1936934686),
        (Aufgabenfamilie.wechselgeld, 3, 2871895943),
        (Aufgabenfamilie.anzahlVergleich, 1, 2990202045),
        (Aufgabenfamilie.anzahlVergleich, 2, 374679608),
        (Aufgabenfamilie.anzahlVergleich, 3, 983538771),
        (Aufgabenfamilie.vielfache, 2, 3482126973),
        (Aufgabenfamilie.vielfache, 3, 41709291),
        (Aufgabenfamilie.sach, 1, 462788700),
        (Aufgabenfamilie.sach, 2, 1664288344),
        (Aufgabenfamilie.sach, 3, 2061255733),
      ];
      for (final (familie, klasse, digest) in erwartet) {
        expect(
          pruefsumme(familie, klasse),
          digest,
          reason:
              '$familie Klasse $klasse: Distraktoren haben sich geändert '
              '(neuer Wert in die Tabelle übernehmen, wenn die Änderung '
              'gewollt ist)',
        );
      }
    });

    test('Klasse 1–3: Auch runde Antworten behalten ihre klassischen, nicht '
        'rundungsgleichen Distraktoren (±1, ±10 …)', () {
      // Die Regel „genauso rund“ gilt bewusst nur in Klasse 4 – hier stehen
      // bei runden Antworten weiterhin überwiegend ganz normale Nachbarn
      // wie „91“ oder „105“ daneben (die genaue Auswahl sichert der
      // Snapshot oben).
      var falscheAntworten = 0;
      var nichtRund = 0;
      for (var seed = 0; seed < 400; seed++) {
        for (var klasse = 1; klasse <= 3; klasse++) {
          final aufgabe = generator.erzeuge(
            klasse: klasse,
            familien: const {Aufgabenfamilie.geldSumme},
            rng: math.Random(seed * 7 + klasse),
          );
          if (aufgabe.antwort % 10 != 0) continue;
          for (final option in falsche(aufgabe)) {
            falscheAntworten++;
            if (option % 10 != 0) nichtRund++;
          }
        }
      }
      expect(falscheAntworten, greaterThan(300));
      expect(
        nichtRund / falscheAntworten,
        greaterThan(0.4),
        reason:
            '$nichtRund von $falscheAntworten falschen Antworten enden '
            'nicht auf Null',
      );
    });

    test('Klasse 4 ohne runde Antwort (Anzahlen-Vergleich) behält die '
        'klassischen Distraktoren', () {
      var geprueft = 0;
      for (var seed = 0; seed < 2000; seed++) {
        final aufgabe = klasse4(Aufgabenfamilie.anzahlVergleich, seed);
        if (aufgabe.antwort % 10 == 0) continue;
        final a = aufgabe.antwort;
        final klassisch = <int>{
          a + 1,
          a - 1,
          a + 2,
          a - 2,
          a + 5,
          a + 10,
          a - 10,
          a + 20,
          a + 100,
          a - 100,
          if (a >= 10 && a <= 99) (a % 10) * 10 + a ~/ 10, // Zifferndrehung
          aufgabe.zahlen[0] + aufgabe.zahlen[1], // Gegenoperation a + b
        };
        for (final option in falsche(aufgabe)) {
          expect(klassisch, contains(option), reason: '$aufgabe');
        }
        geprueft++;
      }
      expect(
        geprueft,
        greaterThan(500),
        reason:
            'Die meisten Antworten des Anzahlen-Vergleichs enden nicht '
            'auf Null',
      );
    });
  });

  group('Grundregeln Klasse 4', () {
    test('Gleicher Seed → gleiche Optionen (deterministisch)', () {
      for (final familie in operatoren) {
        for (var seed = 0; seed < 100; seed++) {
          expect(
            klasse4(familie, seed).optionen,
            klasse4(familie, seed).optionen,
            reason: '$familie, Seed $seed',
          );
        }
      }
    });

    test('Auch mit einem Zufallsgenerator, der immer 0 liefert, entstehen '
        'gültige Aufgaben', () {
      final generator0 = _NullRng();
      for (final familie in Aufgabenfamilie.values) {
        for (var seed = 0; seed < 100; seed++) {
          final aufgabe = generator.erzeuge(
            klasse: 4,
            familien: {familie},
            rng: generator0,
          );
          pruefeRundung(aufgabe, '$familie, Durchlauf $seed');
          if (aufgabe.antwort % 10 != 0) continue;
          final abstaende = falsche(aufgabe)
              .map((o) => abstand(aufgabe, o))
              .toList();
          expect(
            abstaende.any((k) => k >= 1 && k <= 2),
            isTrue,
            reason: '$familie: nah fehlt',
          );
          expect(
            abstaende.any((k) => k >= 3),
            isTrue,
            reason: '$familie: fern',
          );
        }
      }
    });
  });
}

/// Zufallsgenerator, der immer 0 liefert (wie `_KonstanterRng` in den
/// Duell-Tests): Der Generator darf davon nicht abhängen, dass Zufall
/// wirklich variiert.
class _NullRng implements math.Random {
  @override
  double nextDouble() => 0;

  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => false;
}
