import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/mathe/lernstand.dart';

/// Tests der Aufstiegsheuristik (N10-3, Entscheidung A) und der seit AP5
/// (Issue 37) faireren Stufenlogik: Einstiegsstufe für Vorschulkinder,
/// Aufstieg bei ≥ 8 von 10 richtigen Antworten, Abstieg nach drei Fehlern in
/// Folge im selben Spiel, Maximum 4, nie unter die Einstiegsstufe.
void main() {
  group('Start und Einstiegsstufe (AP5)', () {
    test('Frischer Stand beginnt in Klasse 1 (bisherige Startstufe)', () {
      const stand = Lernstand();
      expect(stand.klasse, Lernstand.startStufe);
      expect(stand.klasse, 1);
      expect(stand.istEinstiegsstufe, isFalse);
      expect(stand.fenster, isEmpty);
      expect(stand.fehlerInFolge, 0);
      expect(stand.letztesSpiel, isNull);
      expect(stand.istAmMaximum, isFalse);
    });

    test('Stufenname: „Zählen bis 10“ unten, sonst „Stufe N“', () {
      expect(Lernstand.stufenName(Lernstand.einstiegsStufe), 'Zählen bis 10');
      expect(Lernstand.stufenName(1), 'Stufe 1');
      expect(Lernstand.stufenName(4), 'Stufe 4');
    });

    test('Zwischen Einstiegsstufe und Klasse 1 gibt es keine weitere Stufe',
        () {
      expect(Lernstand.minStufe, Lernstand.einstiegsStufe);
      expect(Lernstand.maxKlasse, 4);
      expect(Lernstand.abstiegsSchwelle, 3);
    });

    test('Auch aus der Einstiegsstufe steigt der Stand bei 8 von 10 auf 1',
        () {
      var stand = const Lernstand(klasse: Lernstand.einstiegsStufe);
      for (var i = 0; i < 9; i++) {
        stand = stand.erfasse(true);
      }
      expect(stand.klasse, Lernstand.einstiegsStufe,
          reason: 'Erst mit der 10. Antwort bewerten');
      stand = stand.erfasse(true);
      expect(stand.klasse, 1, reason: '10/10 → Aufstieg in Klasse 1');
      expect(stand.fenster, isEmpty);
    });
  });

  group('Aufstieg (Entscheid A) – unverändert ab Klasse 1', () {
    test('Weniger als 8 von 10 richtige: kein Aufstieg', () {
      var stand = const Lernstand(klasse: 1);
      // 7 richtige, 3 falsche – unter der Schwelle; höchstens zwei Fehler in
      // Folge, damit auch der Abstieg (AP5) nicht greift.
      final antworten = <bool>[
        true, true, true, true, true, false, false, true, true, false,
      ];
      for (final richtig in antworten) {
        stand = stand.erfasse(richtig);
      }
      expect(stand.klasse, 1, reason: '7/10 ist kein stabiler Erfolg');
      expect(stand.fenster.length, 10, reason: 'Fenster gleitet mit');
    });

    test('≥ 8 von 10 richtige: Aufstieg um 1, Fenster geleert', () {
      var stand = const Lernstand(klasse: 1);
      final antworten = <bool>[
        true, true, true, true, true, true, true, true, false, true,
      ];
      for (final richtig in antworten) {
        stand = stand.erfasse(richtig);
      }
      expect(stand.klasse, 2, reason: '9/10 → Aufstieg auf Klasse 2');
      expect(stand.fenster, isEmpty, reason: 'Fenster wird geleert');
    });

    test('Aufstieg direkt nach der 10. Antwort, nicht früher', () {
      var stand = const Lernstand(klasse: 1);
      for (var i = 0; i < 9; i++) {
        stand = stand.erfasse(true);
      }
      expect(stand.klasse, 1, reason: 'Erst mit der 10. Antwort bewerten');
      stand = stand.erfasse(true);
      expect(stand.klasse, 2, reason: '10/10 → Aufstieg');
    });

    test('Maximum Klasse 4 wird nicht überschritten', () {
      var stand = const Lernstand(klasse: 1);
      // Drei Aufstiege: 1 → 2 → 3 → 4.
      for (var aufstieg = 0; aufstieg < 3; aufstieg++) {
        for (var i = 0; i < 10; i++) {
          stand = stand.erfasse(true);
        }
        expect(stand.klasse, aufstieg + 2);
      }
      expect(stand.klasse, 4);
      expect(stand.istAmMaximum, isTrue);
      // Weitere 10 richtige ändern nichts mehr.
      for (var i = 0; i < 10; i++) {
        stand = stand.erfasse(true);
      }
      expect(stand.klasse, 4);
    });

    test('Fenster gleitet: älteste Antwort fällt heraus', () {
      var stand = const Lernstand(klasse: 1);
      // 6 richtige, dann falsch/richtig/falsch: 9 Antworten, 7 richtige im
      // Fenster – noch keine Bewertung (erst mit der 10. Antwort).
      for (var i = 0; i < 6; i++) {
        stand = stand.erfasse(true);
      }
      for (final richtig in <bool>[false, true, false]) {
        stand = stand.erfasse(richtig);
      }
      expect(stand.richtigeImFenster, 7);
      expect(stand.fenster.length, 9);
      expect(stand.klasse, 1);
      // Die 10. Antwort: [t,t,t,t,t,t,f,t,f,t] → 8 von 10 richtig → Aufstieg.
      stand = stand.erfasse(true);
      expect(stand.klasse, 2, reason: '8/10 → Aufstieg');
      expect(stand.fenster, isEmpty,
          reason: 'Nach dem Aufstieg wird das Fenster geleert');
      // Danach gleitet das Fenster wieder: die alten Antworten zählen nicht
      // mehr (7 richtige vor dem Aufstieg tragen nichts nach).
      stand = stand.erfasse(false);
      stand = stand.erfasse(false);
      expect(stand.richtigeImFenster, 0);
      expect(stand.klasse, 2);
    });

    test('Vier Fehler in Folge steigen nie, sondern steigen ab', () {
      var stand = const Lernstand(klasse: 3, fenster: <bool>[true, true]);
      for (var i = 0; i < 4; i++) {
        stand = stand.erfasse(false);
      }
      expect(stand.klasse, 2, reason: 'Dreimal falsch in Folge → eine Stufe leichter');
      expect(stand.fehlerInFolge, 1,
          reason: 'Der vierte Fehler zählt zum neuen Durchgang');
    });
  });

  group('Abstieg nach drei Fehlern in Folge im selben Spiel (AP5)', () {
    test('Drei Fehler in Folge: eine Stufe leichter, Zähler und Fenster auf 0',
        () {
      var stand = const Lernstand(klasse: 3, fenster: <bool>[true, false]);
      stand = stand.erfasse(false, spiel: MatheSpiel.schatzsuche);
      expect(stand.klasse, 3, reason: 'Der erste Fehler senkt nichts');
      expect(stand.fehlerInFolge, 1);
      stand = stand.erfasse(false, spiel: MatheSpiel.schatzsuche);
      expect(stand.klasse, 3, reason: 'Auch der zweite Fehler senkt nichts');
      expect(stand.fehlerInFolge, 2);
      stand = stand.erfasse(false, spiel: MatheSpiel.schatzsuche);
      expect(stand.klasse, 2, reason: 'Dritte falsche Antwort → Abstieg um 1');
      expect(stand.fehlerInFolge, 0, reason: 'Zähler steht danach wieder auf 0');
      expect(stand.fenster, isEmpty,
          reason: 'Wie nach dem Aufstieg: sauberes Blatt in der neuen Stufe');
      expect(stand.letztesSpiel, MatheSpiel.schatzsuche);
    });

    test('Ein richtiger Versuch dazwischen beginnt den Zähler von vorn', () {
      var stand = const Lernstand(klasse: 3);
      for (final richtig in <bool>[false, false, true, false, false]) {
        stand = stand.erfasse(richtig, spiel: MatheSpiel.markt);
      }
      expect(stand.klasse, 3, reason: 'Nie drei in Folge');
      expect(stand.fehlerInFolge, 2);
      stand = stand.erfasse(false, spiel: MatheSpiel.markt);
      expect(stand.klasse, 2, reason: 'Jetzt drei in Folge → Abstieg');
    });

    test('Ein Wechsel des Spiels setzt den Fehlerzähler zurück', () {
      var stand = const Lernstand(klasse: 2);
      stand = stand.erfasse(false, spiel: MatheSpiel.duell);
      stand = stand.erfasse(false, spiel: MatheSpiel.duell);
      stand = stand.erfasse(false, spiel: MatheSpiel.schatzsuche);
      expect(stand.klasse, 2,
          reason: 'Der Fehler im anderen Spiel zählt nicht für das Duell');
      expect(stand.fehlerInFolge, 1);
      expect(stand.letztesSpiel, MatheSpiel.schatzsuche);
      // „Nochmal“ im selben Spiel: der Zähler läuft weiter.
      stand = stand.erfasse(false, spiel: MatheSpiel.schatzsuche);
      stand = stand.erfasse(false, spiel: MatheSpiel.schatzsuche);
      expect(stand.klasse, 1, reason: 'Drei in Folge in der Schatzsuche');
    });

    test('Ohne Spielangabe zählen die Fehler des letzten Spiels weiter', () {
      var stand = const Lernstand(klasse: 2);
      for (var i = 0; i < 3; i++) {
        stand = stand.erfasse(false);
      }
      expect(stand.klasse, 1);
    });

    test('Nie unter die Einstiegsstufe: dort zählt der Zähler neu von vorn',
        () {
      var stand = const Lernstand();
      for (var i = 0; i < 9; i++) {
        stand = stand.erfasse(false, spiel: MatheSpiel.markt);
      }
      expect(stand.klasse, Lernstand.einstiegsStufe);
      expect(stand.istEinstiegsstufe, isTrue);
      expect(stand.fehlerInFolge, 0);
      expect(() => Lernstand(klasse: -1), throwsAssertionError);
    });

    test('Wiederholte Fehler senken Stufe um Stufe bis zur Einstiegsstufe',
        () {
      var stand = const Lernstand(klasse: 3);
      for (var fehler = 1; fehler <= 9; fehler++) {
        stand = stand.erfasse(false, spiel: MatheSpiel.duell);
      }
      expect(stand.klasse, Lernstand.einstiegsStufe,
          reason: '3 → 2 → 1 → 0 nach je drei Fehlern');
    });

    test('Nach dem Abstieg steigt der Stand aus der leichteren Stufe wieder auf',
        () {
      var stand = const Lernstand(klasse: 2);
      for (var i = 0; i < 3; i++) {
        stand = stand.erfasse(false);
      }
      expect(stand.klasse, 1);
      for (var i = 0; i < 10; i++) {
        stand = stand.erfasse(true);
      }
      expect(stand.klasse, 2, reason: '8 von 10 richtig → zurück in Klasse 2');
    });
  });

  group('Gleichheit, Hashing und Sitzungszustand', () {
    test('Gleichheit und Hashing', () {
      const a = Lernstand();
      const b = Lernstand();
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      final c = a.erfasse(true);
      expect(c, isNot(a));
      expect(c.fenster, <bool>[true]);
    });

    test('Sitzungszustand gehört nicht zur Gleichheit (Neustart gibt ihn auf)',
        () {
      final mitFehler = const Lernstand(klasse: 2).erfasse(false);
      expect(mitFehler.fehlerInFolge, 1);
      expect(mitFehler.fenster, <bool>[false]);
      final imSpiel = const Lernstand(klasse: 2, fenster: <bool>[true]).erfasse(
        false,
        spiel: MatheSpiel.duell,
      );
      expect(imSpiel.fehlerInFolge, 1);
      expect(imSpiel.letztesSpiel, MatheSpiel.duell);
      const neustart = Lernstand(klasse: 2, fenster: <bool>[true, false]);
      expect(imSpiel, neustart,
          reason: 'Gespeichert sind nur Stufe und Fenster');
      expect(imSpiel.hashCode, neustart.hashCode);
    });

    test('copyWith übernimmt alle Felder', () {
      const original = Lernstand(
        klasse: 2,
        fenster: <bool>[true],
        fehlerInFolge: 1,
        letztesSpiel: MatheSpiel.markt,
      );
      final kopie = original.copyWith();
      expect(kopie.fehlerInFolge, 1);
      expect(kopie.letztesSpiel, MatheSpiel.markt);
      expect(() => Lernstand(fehlerInFolge: Lernstand.abstiegsSchwelle),
          throwsAssertionError);
    });

    test('toString nennt Stufe, Fenster und Fehlerzähler', () {
      const stand = Lernstand(
        klasse: 3,
        fenster: <bool>[true, false],
        fehlerInFolge: 1,
      );
      expect(stand.toString(), contains('Stufe 3'));
      expect(stand.toString(), contains('1 Fehler in Folge'));
      expect(
        const Lernstand(klasse: Lernstand.einstiegsStufe).toString(),
        contains('Zählen bis 10'),
      );
      expect(const Lernstand().toString(), contains('Stufe 1'));
    });
  });
}
