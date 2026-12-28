import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/mathe/aufgabe.dart';
import 'package:lernolino/mathe/generator.dart';
import 'package:lernolino/mathe/lernstand.dart';

/// Einstiegsstufe für Vorschulkinder (AP5, Issue 37): Der Generator liefert
/// dort nur Zählen und Plus bis 10 – egal welche Familie ein Spiel anfragt.
void main() {
  const generator = MatheGenerator();

  /// Löst „a + b“ auf; `null`, wenn der Spruch keine Plus-Aufgabe ist.
  (int, int)? plus(String spruch) {
    final m = RegExp(r'^(\d+) \+ (\d+)$').firstMatch(spruch);
    if (m == null) return null;
    return (int.parse(m.group(1)!), int.parse(m.group(2)!));
  }

  /// Prüft die Optionen einer Einstiegsstufen-Aufgabe: drei eindeutige Werte
  /// im Zahlenraum 0..10, die richtige Antwort dabei.
  void pruefeOptionen(MatheAufgabe aufgabe) {
    expect(aufgabe.optionen, hasLength(3));
    expect(aufgabe.optionen.toSet().length, 3, reason: 'eindeutig: $aufgabe');
    expect(aufgabe.optionen, contains(aufgabe.antwort));
    for (final option in aufgabe.optionen) {
      expect(option, inInclusiveRange(0, MatheGenerator.zahlenraumEinstiegsstufe),
          reason: 'im Zahlenraum 0..10: $aufgabe');
    }
    expect(aufgabe.antwort, inInclusiveRange(0, MatheGenerator.zahlenraumEinstiegsstufe));
    expect(aufgabe.klasse, Lernstand.einstiegsStufe);
  }

  test('Die Einstiegsstufe ist dieselbe Stufe wie im Lernstand', () {
    expect(MatheGenerator.einstiegsStufe, Lernstand.einstiegsStufe);
    expect(MatheGenerator.minKlasse, Lernstand.einstiegsStufe);
    expect(MatheGenerator.zahlenraumFuerKlasse(MatheGenerator.einstiegsStufe), 10);
    expect(MatheGenerator.zahlenraumFuerKlasse(1), 20);
    expect(MatheGenerator.zahlenraumFuerKlasse(4), 1000000);
    expect(() => MatheGenerator.zahlenraumFuerKlasse(-1), throwsRangeError);
    expect(MatheGenerator.rechenFamilien(0), {Aufgabenfamilie.add});
    expect(MatheGenerator.anzahlOptionenFuerKlasse(0), 3);
  });

  test('Ohne Familienangabe: 500 Aufgaben nur Plus bis 10', () {
    final summanden = <int>{};
    for (var seed = 0; seed < 500; seed++) {
      final aufgabe = generator.erzeuge(
        klasse: 0,
        rng: math.Random(seed),
      );
      expect(aufgabe.familie, Aufgabenfamilie.add);
      final rechnung = plus(aufgabe.zauberspruch);
      expect(rechnung, isNotNull, reason: 'Plus-Aufgabe: $aufgabe');
      final (a, b) = rechnung!;
      expect(a, greaterThanOrEqualTo(1));
      expect(b, greaterThanOrEqualTo(1));
      expect(a + b, aufgabe.antwort);
      expect(aufgabe.antwort, lessThanOrEqualTo(10));
      pruefeOptionen(aufgabe);
      summanden.addAll(<int>[a, b]);
    }
    expect(summanden, containsAll(<int>[1, 2, 3, 4, 5, 6, 7, 8, 9]),
        reason: 'Verschiedene Summanden kommen vor');
  });

  test('Zählen: 2 bis 10 Äpfel, die Anzahl steht in den Operanden', () {
    final anzahl = <int>{};
    for (var seed = 0; seed < 300; seed++) {
      final aufgabe = generator.erzeuge(
        klasse: 0,
        familien: const {Aufgabenfamilie.zaehlen},
        rng: math.Random(seed),
      );
      expect(aufgabe.familie, Aufgabenfamilie.zaehlen);
      expect(aufgabe.zahlen, <int>[aufgabe.antwort]);
      expect(aufgabe.antwort, inInclusiveRange(2, 10));
      expect(aufgabe.zauberspruch, isNot(contains('${aufgabe.antwort}')),
          reason: 'Die Antwort steht nicht im Text: $aufgabe');
      pruefeOptionen(aufgabe);
      anzahl.add(aufgabe.antwort);
    }
    expect(anzahl, hasLength(9), reason: 'Jede Anzahl 2..10 kommt vor');
  });

  test('Geld-Summe: zwei Preise bis zusammen 10 € mit Operanden', () {
    for (var seed = 0; seed < 200; seed++) {
      final aufgabe = generator.erzeuge(
        klasse: 0,
        familien: const {Aufgabenfamilie.geldSumme},
        rng: math.Random(seed),
      );
      final (a, b) = (aufgabe.zahlen.first, aufgabe.zahlen.last);
      expect(aufgabe.zahlen, hasLength(2));
      expect(a, greaterThanOrEqualTo(1));
      expect(b, greaterThanOrEqualTo(1));
      expect(a + b, lessThanOrEqualTo(10));
      expect(a + b, aufgabe.antwort);
      expect(aufgabe.zauberspruch, '$a € + $b €');
      pruefeOptionen(aufgabe);
    }
  });

  test('Jede andere Familie fällt auf Plus bis 10 zurück (nie Klassen-4-Zahlen)',
      () {
    for (final familie in Aufgabenfamilie.values) {
      if (familie == Aufgabenfamilie.zaehlen) continue;
      for (var seed = 0; seed < 60; seed++) {
        final aufgabe = generator.erzeuge(
          klasse: MatheGenerator.einstiegsStufe,
          familien: {familie},
          rng: math.Random(seed),
        );
        expect(aufgabe.antwort, inInclusiveRange(0, 10),
            reason: '$familie: $aufgabe');
        pruefeOptionen(aufgabe);
        if (familie != Aufgabenfamilie.geldSumme) {
          expect(plus(aufgabe.zauberspruch), isNotNull,
              reason: '$familie: $aufgabe');
        }
      }
    }
  });

  test('Klassen 1 bis 4 fragen unverändert ihre Familien an', () {
    expect(MatheGenerator.rechenFamilien(1), {Aufgabenfamilie.add, Aufgabenfamilie.sub});
    expect(
      MatheGenerator.rechenFamilien(3),
      {
        Aufgabenfamilie.add,
        Aufgabenfamilie.sub,
        Aufgabenfamilie.mul,
        Aufgabenfamilie.div,
        Aufgabenfamilie.sach,
      },
    );
    // Über der Einstiegsstufe fragt kein Spiel das Zählen an; es bleibt
    // eine kleine Zählaufgabe (niemals Klassen-4-Zahlen).
    final aufgabe = generator.erzeuge(
      klasse: 2,
      familien: const {Aufgabenfamilie.zaehlen},
      rng: math.Random(1),
    );
    expect(aufgabe.klasse, 2);
    expect(aufgabe.antwort, inInclusiveRange(2, 10));
  });
}
