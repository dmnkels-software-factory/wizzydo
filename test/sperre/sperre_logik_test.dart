import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/sperre/sperre_aufgabe.dart';
import 'package:lernolino/sperre/sperre_logik.dart';

/// Eingabe- und Versuchslogik der Erwachsenen-Sperre (Issue #85, Entwurf
/// Abschnitt 3 und 7) – reines Dart, kein Flutter.
void main() {
  /// Logik mit fester Aufgabe 13 × 17 = 221; Folgende Aufgaben kommen aus
  /// dem Seed.
  SperreLogik logik() => SperreLogik(
    rng: Random(7),
    aufgabe: const SperreAufgabe(13, 17),
  );

  test('Start: Aufgabe gesetzt, Anzeige „—“, keine Eingabe, 0 Fehler, '
      '3 Versuche', () {
    final l = logik();
    expect(l.aufgabe.text, '13 \u00D7 17');
    expect(l.anzeige, '—');
    expect(l.hatEingabe, isFalse);
    expect(l.fehlerVersuche, 0);
    expect(l.restlicheVersuche, 3);
  });

  group('Eingabe', () {
    test('Ziffern werden angehängt, Anzeige ist die Zahl', () {
      final l = logik();
      l.tippeZiffer(2);
      expect(l.anzeige, '2');
      l.tippeZiffer(2);
      l.tippeZiffer(1);
      expect(l.anzeige, '221');
      expect(l.hatEingabe, isTrue);
    });

    test('höchstens drei Ziffern – weitere Tipps werden ignoriert', () {
      final l = logik();
      for (final z in <int>[1, 2, 3, 4, 5]) {
        l.tippeZiffer(z);
      }
      expect(l.anzeige, '123');
    });

    test('eine führende Null wird nicht angenommen (kein Produkt beginnt '
        'mit 0)', () {
      final l = logik();
      l.tippeZiffer(0);
      expect(l.anzeige, '—');
      l.tippeZiffer(2);
      l.tippeZiffer(1);
      l.tippeZiffer(0);
      expect(l.anzeige, '210');
    });

    test('Löschen entfernt die letzte Ziffer; ohne Eingabe wirkungslos', () {
      final l = logik();
      l.loescheZiffer();
      expect(l.anzeige, '—');
      l
        ..tippeZiffer(2)
        ..tippeZiffer(2)
        ..tippeZiffer(1)
        ..loescheZiffer();
      expect(l.anzeige, '22');
      l
        ..loescheZiffer()
        ..loescheZiffer();
      expect(l.anzeige, '—');
      expect(l.hatEingabe, isFalse);
    });

    test('Ziffern außerhalb 0–9 sind ausgeschlossen', () {
      final l = logik();
      expect(() => l.tippeZiffer(10), throwsAssertionError);
      expect(() => l.tippeZiffer(-1), throwsAssertionError);
    });
  });

  group('Bestätigen', () {
    test('richtige Antwort → richtig; Aufgabe und Zähler unverändert', () {
      final l = logik();
      l
        ..tippeZiffer(2)
        ..tippeZiffer(2)
        ..tippeZiffer(1);
      expect(l.bestatigen(), SperrePruefung.richtig);
      expect(l.fehlerVersuche, 0);
      expect(l.aufgabe.text, '13 \u00D7 17');
    });

    test('falsche Antwort → falsch, neuer Fehlversuch, neue Aufgabe, leere '
        'Eingabe', () {
      final l = logik();
      final vorher = l.aufgabe;
      l
        ..tippeZiffer(2)
        ..tippeZiffer(2)
        ..tippeZiffer(2);
      expect(l.bestatigen(), SperrePruefung.falsch);
      expect(l.fehlerVersuche, 1);
      expect(l.restlicheVersuche, 2);
      expect(l.anzeige, '—');
      expect(l.hatEingabe, isFalse);
      expect(l.aufgabe, isNot(same(vorher)));
      // Die neue Aufgabe erfüllt dieselben Regeln.
      expect(l.aufgabe.a, inInclusiveRange(12, 19));
      expect(l.aufgabe.b, inInclusiveRange(12, 19));
      expect(l.aufgabe.a, isNot(l.aufgabe.b));
    });

    test('zweiter Fehler → noch 1 Versuch; dritter Fehler → abgebrochen '
        '(keine neue Aufgabe mehr nötig)', () {
      final l = logik();
      for (var i = 0; i < 2; i++) {
        l.tippeZiffer(1);
        expect(l.bestatigen(), SperrePruefung.falsch, reason: 'Versuch $i');
      }
      expect(l.fehlerVersuche, 2);
      expect(l.restlicheVersuche, 1);
      l.tippeZiffer(1);
      expect(l.bestatigen(), SperrePruefung.abgebrochen);
      expect(l.fehlerVersuche, 3);
      expect(l.restlicheVersuche, 0);
    });

    test('eine leere Eingabe zählt als falsche Antwort (Missbrauchsschutz; '
        'der Dialog gibt „Bestätigen“ ohne Eingabe nicht frei)', () {
      final l = logik();
      expect(l.bestatigen(), SperrePruefung.falsch);
      expect(l.fehlerVersuche, 1);
    });

    test('nach einem Fehler kann die neue Aufgabe noch richtig gelöst '
        'werden', () {
      final l = logik();
      l.tippeZiffer(9);
      expect(l.bestatigen(), SperrePruefung.falsch);
      for (final z in l.aufgabe.produkt.toString().split('')) {
        l.tippeZiffer(int.parse(z));
      }
      expect(l.anzeige, l.aufgabe.produkt.toString());
      expect(l.bestatigen(), SperrePruefung.richtig);
    });
  });

  test('ohne Seed und ohne Aufgabe: echt zufällig, aber regelkonform', () {
    for (var i = 0; i < 50; i++) {
      final l = SperreLogik();
      expect(l.aufgabe.a, inInclusiveRange(12, 19));
      expect(l.aufgabe.a, isNot(l.aufgabe.b));
    }
  });
}
