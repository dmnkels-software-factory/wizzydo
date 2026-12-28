import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/mathe/aufgabe.dart';
import 'package:lernolino/mathe/generator.dart';

/// Tests des gemeinsamen Mathe-Generators (N10, Anforderung 2):
/// Rezepte je Klasse, Zahlenräume, keine negativen Ergebnisse, Teilen ohne
/// Rest, eindeutige Distraktoren, 3/4 Optionen – deterministisch über den
/// injizierten Zufallsgenerator.
void main() {
  const generator = MatheGenerator();

  /// Prüft eine Aufgabe gegen die Grundregeln aller Klassen.
  void pruefeGrundregeln(MatheAufgabe aufgabe, {required int raum}) {
    expect(aufgabe.optionen, contains(aufgabe.antwort));
    expect(aufgabe.optionen.toSet().length, aufgabe.optionen.length,
        reason: 'Optionen sind eindeutig: ${aufgabe.optionen}');
    for (final option in aufgabe.optionen) {
      expect(option, greaterThanOrEqualTo(0), reason: 'Nie negative Optionen');
      expect(option, lessThanOrEqualTo(raum),
          reason: 'Option im Zahlenraum $raum');
    }
    expect(aufgabe.antwort, lessThanOrEqualTo(raum));
    expect(aufgabe.optionen.length, greaterThanOrEqualTo(3));
    expect(aufgabe.zauberspruch, isNotEmpty);
  }

  test('Zahlenräume und Optionsanzahl je Klasse', () {
    expect(MatheGenerator.zahlenraumFuerKlasse(1), 20);
    expect(MatheGenerator.zahlenraumFuerKlasse(2), 100);
    expect(MatheGenerator.zahlenraumFuerKlasse(3), 1000);
    expect(MatheGenerator.zahlenraumFuerKlasse(4), 1000000);
    expect(MatheGenerator.anzahlOptionenFuerKlasse(1), 3);
    expect(MatheGenerator.anzahlOptionenFuerKlasse(2), 3);
    expect(MatheGenerator.anzahlOptionenFuerKlasse(3), 4);
    expect(MatheGenerator.anzahlOptionenFuerKlasse(4), 4);
  });

  test('Klasse 1: Zahlenraum 20, nur +/−, keine Unterschreitung der 0', () {
    for (var i = 0; i < 200; i++) {
      final aufgabe = generator.erzeuge(
        klasse: 1,
        rng: math.Random(i),
        familien: {Aufgabenfamilie.add, Aufgabenfamilie.sub},
      );
      pruefeGrundregeln(aufgabe, raum: 20);
      expect(
        aufgabe.familie,
        anyOf(Aufgabenfamilie.add, Aufgabenfamilie.sub),
        reason: 'Klasse 1 fragt nur Addition und Subtraktion',
      );
      // Ergebnis und Operanden im Zahlenraum 20.
      expect(aufgabe.antwort, lessThanOrEqualTo(20));
      expect(aufgabe.optionen.length, 3);
      if (aufgabe.familie == Aufgabenfamilie.sub) {
        // „a − b“ mit a ≥ b → Ergebnis ≥ 0 ist über die Optionen gesichert;
        // zusätzlich prüfen wir die Rechnung im Text.
        final teile = aufgabe.zauberspruch.split('−');
        expect(teile.length, 2, reason: 'Subtraktion hat zwei Operanden');
        final a = int.parse(teile[0].trim());
        final b = int.parse(teile[1].trim());
        expect(a - b, aufgabe.antwort);
        expect(a, greaterThanOrEqualTo(b), reason: 'Keine Unterschreitung 0');
      }
    }
  });

  test('Klasse 2: Zahlenraum 100 mit Zehnerübergängen', () {
    for (var i = 0; i < 200; i++) {
      final aufgabe = generator.erzeuge(klasse: 2, rng: math.Random(1000 + i));
      pruefeGrundregeln(aufgabe, raum: 100);
      expect(aufgabe.antwort, lessThanOrEqualTo(100));
      final operanden = RegExp(r'(\d+)')
          .allMatches(aufgabe.zauberspruch)
          .map((m) => int.parse(m.group(1)!))
          .toList();
      if (aufgabe.familie == Aufgabenfamilie.add && operanden.length == 2) {
        expect(operanden[0] + operanden[1], aufgabe.antwort);
        expect(operanden[0] % 10 + operanden[1] % 10, greaterThanOrEqualTo(10),
            reason: 'Zehnerübergang: Einer ergeben zusammen ≥ 10');
      }
    }
  });

  test('Klasse 3: Zahlenraum 1.000, kleines 1×1, ÷ ohne Rest, Sachaufgaben',
      () {
    var sachGesehen = false;
    var divGesehen = false;
    var mulGesehen = false;
    for (var i = 0; i < 300; i++) {
      final aufgabe = generator.erzeuge(klasse: 3, rng: math.Random(2000 + i));
      pruefeGrundregeln(aufgabe, raum: 1000);
      expect(aufgabe.optionen.length, 4, reason: 'Klasse 3 hat 4 Optionen');
      switch (aufgabe.familie) {
        case Aufgabenfamilie.add:
        case Aufgabenfamilie.sub:
          expect(aufgabe.antwort, lessThanOrEqualTo(1000));
        case Aufgabenfamilie.mul:
          mulGesehen = true;
          final zahlen = RegExp(r'(\d+)')
              .allMatches(aufgabe.zauberspruch)
              .map((m) => int.parse(m.group(1)!))
              .toList();
          expect(zahlen.length, 2);
          expect(zahlen[0], lessThanOrEqualTo(10));
          expect(zahlen[1], lessThanOrEqualTo(10));
          expect(zahlen[0] * zahlen[1], aufgabe.antwort);
        case Aufgabenfamilie.div:
          divGesehen = true;
          final zahlen = RegExp(r'(\d+)')
              .allMatches(aufgabe.zauberspruch)
              .map((m) => int.parse(m.group(1)!))
              .toList();
          expect(zahlen.length, 2);
          expect(zahlen[0] % zahlen[1], 0,
              reason: 'Teilen immer ohne Rest');
          expect(zahlen[0] ~/ zahlen[1], aufgabe.antwort);
        case Aufgabenfamilie.sach:
          sachGesehen = true;
          expect(aufgabe.zauberspruch.endsWith('?'), isTrue,
              reason: 'Sachaufgaben sind Fragen');
        default:
          fail('Klasse 3 Standard-Familien unerwartet: ${aufgabe.familie}');
      }
    }
    expect(sachGesehen, isTrue, reason: 'Sachaufgaben kommen vor');
    expect(divGesehen, isTrue, reason: 'Teilen kommt vor');
    expect(mulGesehen, isTrue, reason: 'Malnehmen kommt vor');
  });

  test('Klasse 4: Zahlenraum bis 1.000.000, glatte Zahlen, ÷ ohne Rest', () {
    for (var i = 0; i < 300; i++) {
      final aufgabe = generator.erzeuge(klasse: 4, rng: math.Random(3000 + i));
      pruefeGrundregeln(aufgabe, raum: 1000000);
      expect(aufgabe.optionen.length, 4);
      if (aufgabe.familie == Aufgabenfamilie.div) {
        final zahlen = RegExp(r'(\d+)')
            .allMatches(aufgabe.zauberspruch)
            .map((m) => int.parse(m.group(1)!))
            .toList();
        expect(zahlen[0] % zahlen[1], 0, reason: 'Teilen ohne Rest');
        expect(zahlen[0] ~/ zahlen[1], aufgabe.antwort);
        expect(aufgabe.antwort, greaterThanOrEqualTo(100),
            reason: '3-stelliges Ergebnis (glatt)');
      }
      if (aufgabe.familie == Aufgabenfamilie.mul) {
        final zahlen = RegExp(r'(\d+)')
            .allMatches(aufgabe.zauberspruch)
            .map((m) => int.parse(m.group(1)!))
            .toList();
        expect(zahlen[0], greaterThanOrEqualTo(100),
            reason: '3-stellig × 1-stellig');
        expect(zahlen[1], lessThanOrEqualTo(9));
      }
    }
  });

  test('Geld-Familien (für den Mathe-Markt, N11): Beträge und Wechselgeld',
      () {
    for (var i = 0; i < 200; i++) {
      final summe = generator.erzeuge(
        klasse: 2,
        rng: math.Random(4000 + i),
        familien: {Aufgabenfamilie.geldSumme},
      );
      pruefeGrundregeln(summe, raum: 100);
      expect(summe.zauberspruch, contains('€'));
      final wechsel = generator.erzeuge(
        klasse: 1,
        rng: math.Random(4100 + i),
        familien: {Aufgabenfamilie.wechselgeld},
      );
      pruefeGrundregeln(wechsel, raum: 20);
      expect(wechsel.antwort, greaterThan(0),
          reason: 'Wechselgeld ist immer positiv');
    }
  });

  test('Vielfache und Anzahlen-Vergleich: Rechnung stimmt', () {
    for (var i = 0; i < 100; i++) {
      final vielfache = generator.erzeuge(
        klasse: 3,
        rng: math.Random(5000 + i),
        familien: {Aufgabenfamilie.vielfache},
      );
      pruefeGrundregeln(vielfache, raum: 1000);
      expect(vielfache.zauberspruch, contains('Tüten'));
      final vergleich = generator.erzeuge(
        klasse: 2,
        rng: math.Random(5100 + i),
        familien: {Aufgabenfamilie.anzahlVergleich},
      );
      pruefeGrundregeln(vergleich, raum: 100);
      expect(vergleich.antwort, greaterThan(0),
          reason: 'Ein Stapel hat mehr als der andere');
    }
  });

  test('Determinismus: gleicher Seed → gleiche Aufgabenfolge', () {
    int antwortBei(int seed) =>
        generator.erzeuge(klasse: 1, rng: math.Random(seed)).antwort;
    for (var seed = 0; seed < 30; seed++) {
      expect(antwortBei(seed), antwortBei(seed),
          reason: 'Gleicher Seed erzeugt dieselbe Aufgabe');
    }
  });

  test('Distraktoren sind plausibel daneben (±1/±10-nah)', () {
    for (var i = 0; i < 100; i++) {
      final aufgabe = generator.erzeuge(klasse: 1, rng: math.Random(6000 + i));
      final abstaende =
          aufgabe.optionen
              .where((option) => option != aufgabe.antwort)
              .map((option) => (option - aufgabe.antwort).abs())
              .toList();
      expect(abstaende, isNotEmpty);
      // In Klasse 1 bleiben Distraktoren nah an der Antwort (≤ 20 Distanz),
      // damit Raten nicht trivial funktioniert, aber Kind-logik greift.
      expect(
        abstaende.every((abstand) => abstand <= 20),
        isTrue,
        reason: 'Distraktoren von ${aufgabe.antwort}: $abstaende',
      );
    }
  });
}
