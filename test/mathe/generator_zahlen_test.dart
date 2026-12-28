import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/mathe/aufgabe.dart';
import 'package:lernolino/mathe/generator.dart';

/// N11: Die Geld-/Vergleichsfamilien des **gemeinsamen** Generators tragen
/// ihre Operanden in `MatheAufgabe.zahlen` – der Mathe-Markt malt daraus
/// Preisschilder, Scheine und Stapel, ohne Aufgabentexte zu parsen.
///
/// Diese Tests sichern die Konsistenz: Operanden ↔ Antwort ↔ Spruch, über
/// alle Klassen und viele Seeds.
void main() {
  const generator = MatheGenerator();

  void pruefeFamilie(
    Aufgabenfamilie familie,
    int Function(int a, int b) funktion, {
    int minKlasse = 1,
  }) {
    for (var klasse = minKlasse; klasse <= 4; klasse++) {
      for (var seed = 0; seed < 60; seed++) {
        final aufgabe = generator.erzeuge(
          klasse: klasse,
          familien: {familie},
          rng: math.Random(seed * 31 + klasse),
        );
        expect(
          aufgabe.zahlen,
          hasLength(2),
          reason: '$familie Klasse $klasse trägt zwei Operanden',
        );
        final a = aufgabe.zahlen.first;
        final b = aufgabe.zahlen.last;
        expect(
          aufgabe.antwort,
          funktion(a, b),
          reason: '$familie Klasse $klasse: $a/$b → ${aufgabe.antwort}',
        );
        // Der Spruch nennt beide Operanden in Reihenfolge (b erst nach a).
        final positionA = aufgabe.zauberspruch.indexOf('$a');
        expect(
          positionA,
          greaterThanOrEqualTo(0),
          reason: 'Operand a ($a) fehlt im Spruch „${aufgabe.zauberspruch}“',
        );
        final positionB = aufgabe.zauberspruch.indexOf(
          '$b',
          positionA + '$a'.length,
        );
        expect(
          positionB,
          greaterThan(positionA),
          reason:
              'Operand b ($b) muss im Spruch nach a stehen: '
              '„${aufgabe.zauberspruch}“',
        );
      }
    }
  }

  test('geldSumme: zahlen = (a, b), antwort = a + b', () {
    pruefeFamilie(Aufgabenfamilie.geldSumme, (a, b) => a + b);
  });

  test('wechselgeld: zahlen = (schein, preis), antwort = schein − preis', () {
    pruefeFamilie(Aufgabenfamilie.wechselgeld, (a, b) => a - b);
  });

  test('anzahlVergleich: zahlen = (a, b), antwort = a − b', () {
    pruefeFamilie(Aufgabenfamilie.anzahlVergleich, (a, b) => a - b);
  });

  test('vielfache: zahlen = (n, p), antwort = n · p (ab Klasse 3, wie die '
      'Spezifikation: „Malnehmen/Teilen für Klasse 3–4“)', () {
    pruefeFamilie(Aufgabenfamilie.vielfache, (a, b) => a * b, minKlasse: 3);
  });

  test('div: zahlen = (gesamt, teiler), antwort = gesamt ÷ teiler ohne Rest '
      '(N11-2 Teilen ab Klasse 3)', () {
    pruefeFamilie(Aufgabenfamilie.div, (a, b) => a ~/ b, minKlasse: 3);
    // Zusätzlich zur Konsistenz: Teiler ≥ 2, Ergebnis ≥ 2, Zahlenraum.
    for (var klasse = 3; klasse <= 4; klasse++) {
      for (var seed = 0; seed < 60; seed++) {
        final aufgabe = generator.erzeuge(
          klasse: klasse,
          familien: {Aufgabenfamilie.div},
          rng: math.Random(seed * 17 + klasse),
        );
        final gesamt = aufgabe.zahlen.first;
        final teiler = aufgabe.zahlen.last;
        expect(teiler, greaterThanOrEqualTo(2), reason: 'Teiler ≥ 2');
        expect(aufgabe.antwort, greaterThanOrEqualTo(2));
        expect(
          gesamt,
          lessThanOrEqualTo(MatheGenerator.zahlenraumFuerKlasse(klasse)),
          reason: 'Der Haufen bleibt im Zahlenraum der Klasse',
        );
        expect(
          aufgabe.optionen.toSet(),
          hasLength(aufgabe.optionen.length),
          reason: 'Optionen sind eindeutig',
        );
        expect(aufgabe.optionen, contains(aufgabe.antwort));
      }
    }
  });

  test('Die übrigen Rechenfamilien (±, ×, Sachaufgaben) tragen keine '
      'Operanden (bislang ungenutzt)', () {
    for (final familie in [
      Aufgabenfamilie.add,
      Aufgabenfamilie.sub,
      Aufgabenfamilie.mul,
      Aufgabenfamilie.sach,
    ]) {
      for (var klasse = 1; klasse <= 4; klasse++) {
        final aufgabe = generator.erzeuge(
          klasse: klasse,
          familien: {familie},
          rng: math.Random(1),
        );
        expect(aufgabe.zahlen, isEmpty, reason: '$familie trägt keine Operanden');
      }
    }
  });
}
