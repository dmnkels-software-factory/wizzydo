import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/mathe/lernstand.dart';

/// Tests der Aufstiegsheuristik (N10-3, Entscheidung A) und der seit AP5
/// (Issue 37) faireren Stufenlogik: Einstiegsstufe für Vorschulkinder,
/// Aufstieg bei ≥ 16 von 20 richtigen Antworten (Issue 8, AP1 – vorher
/// 8 von 10), Abstieg nach drei Fehlern in Folge im selben Spiel, Maximum 4,
/// nie unter die Einstiegsstufe.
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

    test('Auch aus der Einstiegsstufe steigt der Stand bei 16 von 20 auf 1',
        () {
      var stand = const Lernstand(klasse: Lernstand.einstiegsStufe);
      for (var i = 0; i < 15; i++) {
        stand = stand.erfasse(true);
      }
      expect(stand.klasse, Lernstand.einstiegsStufe,
          reason: 'Erst mit der 16. richtigen Antwort wird aufgestiegen');
      stand = stand.erfasse(true);
      expect(stand.klasse, 1, reason: '16 richtige → Aufstieg in Klasse 1');
      expect(stand.fenster, isEmpty);
    });
  });

  group('Aufstieg erst nach 16 von 20 (Issue 8, AP1)', () {
    test('Konstanten: Fenster 20, Aufstieg 16, Abstieg 3 (unverändert)', () {
      expect(Lernstand.fensterLaenge, 20);
      expect(Lernstand.aufstiegsSchwelle, 16);
      expect(Lernstand.abstiegsSchwelle, 3,
          reason: 'Die Abstiegsregel ist von Issue 8 nicht berührt');
    });

    test('15 richtige in Folge steigen nicht auf – 8 von 10 nach alter Regel '
        'ebenfalls nicht', () {
      var stand = const Lernstand(klasse: 1);
      for (var i = 0; i < 10; i++) {
        stand = stand.erfasse(true);
      }
      expect(stand.klasse, 1,
          reason: '10 von 10 richtige: nach der alten Regel (8 von 10) wäre '
              'schon aufgestiegen worden');
      expect(stand.fenster.length, 10, reason: 'Das Fenster gleitet mit');
      for (var i = 0; i < 5; i++) {
        stand = stand.erfasse(true);
      }
      expect(stand.klasse, 1, reason: '15 richtige in Folge: kein Aufstieg');
      expect(stand.richtigeImFenster, 15);
      expect(stand.fenster.length, 15);
    });

    test('Die 16. richtige in Folge löst den Aufstieg aus', () {
      var stand = const Lernstand(klasse: 1);
      for (var i = 0; i < 16; i++) {
        stand = stand.erfasse(true);
      }
      expect(stand.klasse, 2, reason: '16 richtige der letzten 20 → Aufstieg');
      expect(stand.fenster, isEmpty, reason: 'Nach dem Aufstieg ist das '
          'Fenster leer');
      expect(stand.fehlerInFolge, 0);
    });

    test('Volles Fenster mit 16 richtigen und 4 falschen steigt auf', () {
      var stand = const Lernstand(klasse: 1);
      // Falsch und richtig im Wechsel (nie drei Fehler in Folge – der
      // Abstieg bleibt unberührt), dann 12 richtige: Die 20. Antwort ist
      // die 16. richtige → 16 von 20 im vollen Fenster.
      final antworten = <bool>[
        false, true, false, true, false, true, false, true,
        true, true, true, true, true, true, true, true, true, true, true, true,
      ];
      for (var i = 0; i < antworten.length - 1; i++) {
        stand = stand.erfasse(antworten[i]);
        expect(stand.klasse, 1, reason: 'Nach ${i + 1} Antworten noch nicht');
      }
      expect(stand.fenster.length, 19);
      expect(stand.richtigeImFenster, 15);
      stand = stand.erfasse(antworten.last);
      expect(stand.klasse, 2, reason: '16 von 20 richtig → Aufstieg');
      expect(stand.fenster, isEmpty);
    });

    test('Weniger als 16 von 20 richtige: kein Aufstieg', () {
      var stand = const Lernstand(klasse: 1);
      // 15 richtige, 5 falsche – unter der Schwelle; höchstens zwei Fehler in
      // Folge, damit auch der Abstieg (AP5) nicht greift.
      final antworten = <bool>[
        true, true, false, false, true, true, false, false,
        true, true, true, true, true, true, true, true, true, true, true, false,
      ];
      for (final richtig in antworten) {
        stand = stand.erfasse(richtig);
      }
      expect(stand.klasse, 1, reason: '15/20 ist kein stabiler Erfolg');
      expect(stand.fenster.length, 20, reason: 'Fenster gleitet mit');
      expect(stand.richtigeImFenster, 15);
    });

    test('Fenster gleitet nach 20 Antworten: älteste Antwort fällt heraus, '
        'die Länge bleibt 20', () {
      var stand = const Lernstand(klasse: 1);
      // Sechs richtige, dann falsch/richtig im Wechsel: In keinem 20er-Fenster
      // stehen 16 richtige – die Klasse bleibt.
      for (var i = 0; i < 6; i++) {
        stand = stand.erfasse(true);
      }
      for (var i = 0; i < 20; i++) {
        stand = stand.erfasse(i.isOdd);
      }
      expect(stand.fenster.length, 20);
      expect(stand.fenster.first, isFalse,
          reason: 'Die sechs richtigen Antworten vom Anfang sind '
              'herausgefallen');
      expect(stand.richtigeImFenster, 10);
      expect(stand.klasse, 1);
    });

    test('Fenster gleitet: älteste Antwort fällt heraus und macht den '
        'Aufstieg frei', () {
      var stand = const Lernstand(klasse: 1);
      // 20 Antworten, 15 richtige, 5 falsche; älteste Antwort falsch,
      // nie drei Fehler in Folge.
      final antworten = <bool>[
        false, true, true, false, true, true, false, true, true, false,
        true, true, true, true, true, true, true, true, true, false,
      ];
      for (final richtig in antworten) {
        stand = stand.erfasse(richtig);
      }
      expect(stand.richtigeImFenster, 15);
      expect(stand.fenster.length, 20);
      expect(stand.klasse, 1);
      // Die 21. Antwort ist richtig: Die älteste (falsch) fällt heraus, das
      // Fenster hält 20 Einträge mit 16 richtigen → Aufstieg.
      stand = stand.erfasse(true);
      expect(stand.klasse, 2, reason: '16 von 20 → Aufstieg');
      expect(stand.fenster, isEmpty,
          reason: 'Nach dem Aufstieg wird das Fenster geleert');
      // Danach gleitet das Fenster wieder: die alten Antworten zählen nicht
      // mehr (15 richtige vor dem Aufstieg tragen nichts nach).
      stand = stand.erfasse(false);
      stand = stand.erfasse(false);
      expect(stand.richtigeImFenster, 0);
      expect(stand.klasse, 2);
    });

    test('Nach einem Aufstieg braucht der nächste wieder 16 richtige', () {
      var stand = const Lernstand(klasse: 1);
      for (var i = 0; i < 16; i++) {
        stand = stand.erfasse(true);
      }
      expect(stand.klasse, 2);
      for (var i = 0; i < 15; i++) {
        stand = stand.erfasse(true);
      }
      expect(stand.klasse, 2, reason: 'Das Fenster wurde geleert: 15 richtige '
          'nach dem Aufstieg steigen nicht erneut');
      stand = stand.erfasse(true);
      expect(stand.klasse, 3, reason: 'Die 16. richtige → nächster Aufstieg');
    });

    test('Abstieg unverändert: im vollen 20er-Fenster senken drei Fehler in '
        'Folge die Klasse um genau eine Stufe', () {
      // Ein volles Fenster mit 12 richtigen und 8 falschen (nie drei in
      // Folge) – unter der Aufstiegsschwelle.
      var stand = const Lernstand(
        klasse: 3,
        fenster: <bool>[
          true, false, false, true, true, false, true, false, true, true,
          false, true, true, false, true, false, true, true, false, false,
        ],
      );
      expect(stand.fenster.length, 20);
      stand = stand.erfasse(false, spiel: MatheSpiel.duell);
      stand = stand.erfasse(false, spiel: MatheSpiel.duell);
      expect(stand.klasse, 3, reason: 'Zwei Fehler in Folge senken nichts');
      expect(stand.fehlerInFolge, 2);
      expect(stand.fenster.length, 20, reason: 'Das Fenster bleibt bei 20');
      stand = stand.erfasse(false, spiel: MatheSpiel.duell);
      expect(stand.klasse, 2, reason: 'Dritte falsche Antwort in Folge → '
          'Abstieg um 1 (bisherige Schwelle)');
      expect(stand.fehlerInFolge, 0);
      expect(stand.fenster, isEmpty);
    });

    test('Maximum Klasse 4 wird nicht überschritten', () {
      var stand = const Lernstand(klasse: 1);
      // Drei Aufstiege: 1 → 2 → 3 → 4.
      for (var aufstieg = 0; aufstieg < 3; aufstieg++) {
        for (var i = 0; i < Lernstand.aufstiegsSchwelle; i++) {
          stand = stand.erfasse(true);
        }
        expect(stand.klasse, aufstieg + 2);
      }
      expect(stand.klasse, 4);
      expect(stand.istAmMaximum, isTrue);
      // Weitere 20 richtige ändern nichts mehr.
      for (var i = 0; i < Lernstand.fensterLaenge; i++) {
        stand = stand.erfasse(true);
      }
      expect(stand.klasse, 4);
      expect(stand.fenster.length, 20);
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
      expect(stand.klasse, 1, reason: '10 richtige reichen seit Issue 8 nicht '
          'mehr (früher 8 von 10)');
      for (var i = 0; i < Lernstand.aufstiegsSchwelle - 10; i++) {
        stand = stand.erfasse(true);
      }
      expect(stand.klasse, 2,
          reason: '16 von 20 richtig → zurück in Klasse 2');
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
