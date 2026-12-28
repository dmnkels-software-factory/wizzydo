import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/mathe/fehlerzaehlung.dart';
import 'package:lernolino/mathe/lernstand.dart';

/// Unit-Tests des [RundenFehlerzaehlers] (Issue „Mehrfach-Tipps zählen nicht
/// als Fehler“, AP1): Jede falsche Antwort zählt pro Runde höchstens einmal
/// als Fehler am Lernstand – wiederholte Tipps auf dieselbe falsche Antwort
/// melden nichts mehr; eine neue Instanz beginnt mit leerer Merkliste.
void main() {
  group('RundenFehlerzaehler', () {
    test('Dieselbe falsche Antwort zweimal: true dann false, Lernstand genau '
        'einmal kontaktiert', () {
      final meldungen = <bool>[];
      final zaehler = RundenFehlerzaehler(antwortMelder: meldungen.add);

      expect(zaehler.melde(7), isTrue, reason: 'Erster Tipp auf 7 zählt');
      expect(zaehler.melde(7), isFalse, reason: 'Wiederholung zählt nicht');
      expect(
        zaehler.melde(7),
        isFalse,
        reason:
            'Auch die dritte Wiederholung '
            'nicht',
      );
      expect(meldungen, <bool>[false], reason: 'Genau eine Fehlmeldung');
      expect(zaehler.anzahl, 1);
    });

    test(
      'Zwei verschiedene falsche Antworten: beide gemeldet, jede einmal',
      () {
        final meldungen = <bool>[];
        final zaehler = RundenFehlerzaehler(antwortMelder: meldungen.add);

        expect(zaehler.melde(7), isTrue);
        expect(
          zaehler.melde(12),
          isTrue,
          reason:
              'Andere falsche Antwort = '
              'neuer Fehler',
        );
        expect(
          zaehler.melde(7),
          isFalse,
          reason:
              'Rückkehr zur ersten zählt '
              'nicht erneut',
        );
        expect(zaehler.melde(12), isFalse);
        expect(meldungen, <bool>[false, false]);
        expect(zaehler.anzahl, 2);
      },
    );

    test('Neue Instanz: Merkliste leer – auch nach einem Abstieg zählt jede '
        'Antwort einer neuen Runde wieder', () {
      final meldungen = <bool>[];
      var zaehler = RundenFehlerzaehler(antwortMelder: meldungen.add);
      zaehler.melde(7);
      zaehler.melde(8);
      zaehler.melde(9);
      // Der Lernstand reagiert auf den dritten Fehler mit dem Abstieg – der
      // Zähler davon unabhängig (die Regeln des Lernstands bleiben).
      var stand = const Lernstand(klasse: 2);
      for (var i = 0; i < 3; i++) {
        stand = stand.erfasse(false, spiel: MatheSpiel.markt);
      }
      expect(
        stand.klasse,
        1,
        reason:
            'Drei echte Fehler senken die Stufe '
            'weiterhin',
      );

      zaehler = RundenFehlerzaehler(antwortMelder: meldungen.add);
      expect(zaehler.bereitsGezaehlt(7), isFalse);
      expect(zaehler.melde(7), isTrue, reason: 'Neue Runde: 7 zählt wieder');
      expect(meldungen, hasLength(4));
    });

    test('Schlüssel sind Werte, nicht Objektidentität – int 7 zweimal ist '
        'dieselbe Antwort', () {
      final zaehler = RundenFehlerzaehler(antwortMelder: (_) {});
      expect(zaehler.melde(7), isTrue);
      expect(zaehler.bereitsGezaehlt(7), isTrue);
      expect(zaehler.melde(7), isFalse);
    });

    test('Ohne Melder zählt der Zähler trotzdem und stürzt nicht', () {
      final zaehler = RundenFehlerzaehler(antwortMelder: null);
      expect(zaehler.melde('option'), isTrue);
      expect(zaehler.melde('option'), isFalse);
    });
  });
}
