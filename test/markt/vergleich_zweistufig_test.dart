import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/markt/runde.dart';
import 'package:lernolino/games/markt/szenarien.dart';
import 'package:lernolino/mathe/aufgabe.dart';

/// Issue #7 – „Mathe-Markt Vergleich: zwei Fragen, aber nur Antworten für
/// eine“: Der Stapel-Vergleich läuft zweistufig. Erst wählt das Kind den
/// größeren Stapel („Welcher Stapel hat mehr Äpfel?“), dann die Zahl („Wie
/// viele mehr?“). Ein falscher Stapel bleibt folgenlos (kein Versuch, keine
/// Meldung an den Lernstand, beliebig oft), der Auftrag zählt genau einmal –
/// mit der richtigen Zahl in Schritt 2, wie bisher.
void main() {
  /// Aufgabe „11 − 3“ mit den Optionen 9, 10, 8 – wie im Bildschirmfoto des
  /// Issues (zwei Apfelstapel 11 und 3, darunter 9, 10, 8).
  final aufgabe = MatheAufgabe(
    klasse: 1,
    familie: Aufgabenfamilie.anzahlVergleich,
    zauberspruch: '11 − 3',
    antwort: 8,
    optionen: <int>[9, 10, 8],
    zahlen: <int>[11, 3],
  );

  MarktAuftrag vergleich({int a = 11, int b = 3}) => MarktAuftrag(
    art: MarktAuftragArt.vergleich,
    aufgabe: aufgabe,
    stapelA: a,
    stapelB: b,
  );

  /// Runde, deren aktueller Auftrag der Stapel-Vergleich ist (direkt
  /// gesetzt – die beiden ersten Aufträge müssen nicht gespielt werden).
  MarktRunde rundeMitVergleich({
    int a = 11,
    int b = 3,
    List<bool>? meldungen,
  }) {
    final runde = MarktRunde(
      klasse: 1,
      rng: math.Random(1),
      antwortMelder: meldungen?.add,
    );
    runde.auftrag = vergleich(a: a, b: b);
    return runde;
  }

  group('Fragetexte (szenarien.dart)', () {
    test('Schritt 1 fragt nach dem Stapel, Schritt 2 nach der Zahl – '
        'nie beides in einem Satz', () {
      final auftrag = vergleich();
      expect(auftrag.frageStapelwahl, 'Welcher Stapel hat mehr Äpfel?');
      expect(auftrag.frageZahlenwahl, 'Wie viele mehr?');
      expect(auftrag.frageStapelwahl, isNot(contains('Wie viele')));
      expect(auftrag.frageZahlenwahl, isNot(contains('Welcher')));
    });

    test('Der größere Stapel wird verglichen, nicht angenommen – auch rechts', () {
      expect(vergleich(a: 11, b: 3).istGroessererStapel(0), isTrue);
      expect(vergleich(a: 11, b: 3).istGroessererStapel(1), isFalse);
      expect(vergleich(a: 3, b: 11).istGroessererStapel(1), isTrue);
      expect(vergleich(a: 3, b: 11).istGroessererStapel(0), isFalse);
    });
  });

  group('Rundenlogik (runde.dart): erst Stapel, dann Zahl', () {
    test('Ein neuer Vergleichs-Auftrag startet in Schritt 1: Stapelwahl '
        'offen, eine Zahl-Antwort zählt hier nicht', () {
      final meldungen = <bool>[];
      final runde = rundeMitVergleich(meldungen: meldungen);

      expect(runde.phase, MarktRundenPhase.einkauf);
      expect(runde.vergleichsSchritt, VergleichsSchritt.stapelwahl);
      expect(runde.stapelwahlOffen, isTrue);

      // Ohne Stapelwahl gibt es keine Zahl-Antwort: nichts geschieht.
      expect(runde.antworten(8), MarktAntwortErgebnis.falsch);
      expect(runde.stapelwahlOffen, isTrue);
      expect(runde.versuche, 0);
      expect(runde.erledigteAuftraege, 0);
      expect(meldungen, isEmpty);
    });

    test('Falscher Stapel: bleibt in Schritt 1, kein Versuch, keine Meldung – '
        'beliebig oft', () {
      final meldungen = <bool>[];
      final runde = rundeMitVergleich(meldungen: meldungen);

      for (var i = 0; i < 3; i++) {
        expect(runde.stapelWaehlen(1), MarktStapelErgebnis.falsch);
        expect(runde.stapelwahlOffen, isTrue, reason: 'Tipp ${i + 1}');
        expect(runde.phase, MarktRundenPhase.einkauf);
      }
      expect(runde.versuche, 0, reason: 'Ein Stapel-Tipp ist kein Versuch');
      expect(runde.erledigteAuftraege, 0);
      expect(meldungen, isEmpty, reason: 'Nichts an den Lernstand gemeldet');
    });

    test('Richtiger Stapel: Übergang zu Schritt 2 – ohne Versuch, ohne '
        'Meldung, der Auftrag ist noch nicht gelöst', () {
      final meldungen = <bool>[];
      final runde = rundeMitVergleich(meldungen: meldungen);

      expect(runde.stapelWaehlen(0), MarktStapelErgebnis.richtig);
      expect(runde.vergleichsSchritt, VergleichsSchritt.zahlenwahl);
      expect(runde.stapelwahlOffen, isFalse);
      expect(runde.phase, MarktRundenPhase.einkauf);
      expect(runde.versuche, 0);
      expect(runde.erledigteAuftraege, 0);
      expect(meldungen, isEmpty);
    });

    test('In Schritt 2 ändern weitere Stapel-Tipps nichts (keine Rückkehr, '
        'kein Klang-Anlass)', () {
      final runde = rundeMitVergleich();
      runde.stapelWaehlen(0);

      expect(runde.stapelWaehlen(1), MarktStapelErgebnis.falsch);
      expect(runde.stapelWaehlen(0), MarktStapelErgebnis.falsch);
      expect(runde.vergleichsSchritt, VergleichsSchritt.zahlenwahl);
      expect(runde.versuche, 0);
    });

    test('Ab Schritt 2 gilt das bisherige Verhalten: falsche Zahl ist ein '
        'Versuch mit Meldung, richtige Zahl löst den Auftrag genau einmal', () {
      final meldungen = <bool>[];
      final runde = rundeMitVergleich(meldungen: meldungen);
      runde.stapelWaehlen(0);

      expect(runde.antworten(9), MarktAntwortErgebnis.falsch);
      expect(runde.versuche, 1);
      expect(runde.erledigteAuftraege, 0);
      expect(meldungen, <bool>[false]);

      expect(runde.antworten(8), MarktAntwortErgebnis.richtig);
      expect(runde.versuche, 2);
      expect(runde.erledigteAuftraege, 1);
      expect(meldungen, <bool>[false, true]);
      expect(runde.phase, MarktRundenPhase.lob);
    });

    test('Wiederholter Tipp auf dieselbe falsche Zahl zählt weiterhin nur '
        'einmal (Issue 86 bleibt)', () {
      final meldungen = <bool>[];
      final runde = rundeMitVergleich(meldungen: meldungen);
      runde.stapelWaehlen(0);

      expect(runde.antworten(9), MarktAntwortErgebnis.falsch);
      expect(runde.antworten(9), MarktAntwortErgebnis.wiederholt);
      expect(runde.versuche, 1);
      expect(meldungen, <bool>[false]);
    });

    test('Auch mit dem größeren Stapel rechts: Stapel B ist richtig, A falsch', () {
      final runde = rundeMitVergleich(a: 3, b: 11);
      expect(runde.stapelWaehlen(0), MarktStapelErgebnis.falsch);
      expect(runde.stapelwahlOffen, isTrue);
      expect(runde.stapelWaehlen(1), MarktStapelErgebnis.richtig);
      expect(runde.stapelwahlOffen, isFalse);
    });

    test('Während des Lobs reagiert kein Stapel mehr', () {
      final runde = rundeMitVergleich();
      runde.stapelWaehlen(0);
      runde.antworten(8);
      expect(runde.phase, MarktRundenPhase.lob);

      expect(runde.stapelWaehlen(0), MarktStapelErgebnis.falsch);
      expect(runde.stapelWaehlen(1), MarktStapelErgebnis.falsch);
      expect(runde.erledigteAuftraege, 1);
    });

    test('Andere Auftragstypen haben keine Stapelwahl', () {
      final runde = MarktRunde(klasse: 1, rng: math.Random(1));
      expect(runde.auftrag!.art, MarktAuftragArt.kunde);
      expect(runde.stapelwahlOffen, isFalse);

      expect(runde.stapelWaehlen(0), MarktStapelErgebnis.falsch);
      expect(runde.versuche, 0);
      expect(runde.phase, MarktRundenPhase.einkauf);
    });

    test('debugLoeseAuftrag geht beide Schritte und zählt den Auftrag einmal', () {
      final meldungen = <bool>[];
      final runde = rundeMitVergleich(meldungen: meldungen);

      runde.debugLoeseAuftrag();

      expect(runde.phase, MarktRundenPhase.lob);
      expect(runde.erledigteAuftraege, 1);
      expect(runde.versuche, 1);
      expect(meldungen, <bool>[true]);
    });
  });

  group('Die Runde zählt den Auftrag genau einmal (AK4)', () {
    test('Nach einem falschen Stapel: Stapel → Zahl → +1 erledigt, +1 Versuch, '
        'nur die Zahl-Antworten in der Meldung', () {
      final meldungen = <bool>[];
      final runde = rundeMitVergleich(meldungen: meldungen);

      runde.stapelWaehlen(1);
      runde.stapelWaehlen(0);
      runde.antworten(8);

      expect(runde.erledigteAuftraege, 1);
      expect(runde.versuche, 1);
      expect(meldungen, <bool>[true]);
    });

    test('Nach mehreren falschen Stapeln und einer falschen Zahl: der Auftrag '
        'zählt einmal, die Quote entspricht der Zahl-Antworten', () {
      final meldungen = <bool>[];
      final runde = rundeMitVergleich(meldungen: meldungen);

      runde.stapelWaehlen(1);
      runde.stapelWaehlen(1);
      runde.stapelWaehlen(1);
      runde.stapelWaehlen(0);
      runde.antworten(9);
      runde.antworten(8);

      expect(runde.erledigteAuftraege, 1);
      expect(runde.versuche, 2, reason: 'falsche Zahl + richtige Zahl');
      expect(meldungen, <bool>[false, true]);
    });

    test('Ganze Runde (Klasse 1): der Vergleichs-Auftrag mit drei falschen '
        'Stapeln steht im Ergebnis wie jeder andere – 5 erledigt, 5 Versuche, '
        'drei Sterne', () {
      final meldungen = <bool>[];
      final runde = MarktRunde(
        klasse: 1,
        rng: math.Random(3),
        antwortMelder: meldungen.add,
      );
      // Position 3 (Index 2) ist der Stapel-Vergleich.
      runde.debugLoeseAuftrag();
      runde.tick(MarktRunde.lobDauer);
      runde.debugLoeseAuftrag();
      runde.tick(MarktRunde.lobDauer);
      expect(runde.auftrag!.art, MarktAuftragArt.vergleich);
      expect(runde.stapelwahlOffen, isTrue);

      final groesser = runde.auftrag!.istGroessererStapel(0) ? 0 : 1;
      for (var i = 0; i < 3; i++) {
        expect(runde.stapelWaehlen(1 - groesser), MarktStapelErgebnis.falsch);
      }
      expect(runde.versuche, 2, reason: 'Die zwei gelösten Aufträge davor');
      runde.stapelWaehlen(groesser);
      runde.antworten(runde.auftrag!.aufgabe.antwort);
      runde.tick(MarktRunde.lobDauer);
      expect(
        runde.stapelwahlOffen,
        isFalse,
        reason: 'Der neue (Kunden-)Auftrag steht nicht in Schritt 1',
      );

      runde.debugLoeseAuftrag();
      runde.tick(MarktRunde.lobDauer);
      runde.debugLoeseAuftrag();
      runde.tick(MarktRunde.lobDauer);

      expect(runde.phase, MarktRundenPhase.abgeschlossen);
      expect(runde.ergebnis!.erledigteAuftraege, 5);
      expect(runde.ergebnis!.versuche, 5);
      expect(runde.ergebnis!.xp, 5);
      expect(runde.ergebnis!.sterne, 3);
      expect(meldungen, <bool>[true, true, true, true, true]);
    });

    test('Der Schritt-Zustand gehört zum Auftrag: ein neuer Auftrag startet '
        'in Schritt 1, eine neue Runde ebenso', () {
      final runde = MarktRunde(klasse: 1, rng: math.Random(3));
      for (var i = 0; i < 2; i++) {
        runde.debugLoeseAuftrag();
        runde.tick(MarktRunde.lobDauer);
      }
      expect(runde.auftrag!.art, MarktAuftragArt.vergleich);
      runde.stapelWaehlen(0);
      expect(runde.vergleichsSchritt, VergleichsSchritt.zahlenwahl);
      runde.antworten(runde.auftrag!.aufgabe.antwort);
      runde.tick(MarktRunde.lobDauer);
      expect(runde.auftragIndex, 3);
      expect(runde.vergleichsSchritt, VergleichsSchritt.stapelwahl);

      // „Nochmal“: eine frische Runde kommt im Vergleich wieder in Schritt 1
      // an – ein bereits gewählter Stapel lebt nicht fort.
      final zweite = MarktRunde(klasse: 1, rng: math.Random(3));
      for (var i = 0; i < 2; i++) {
        zweite.debugLoeseAuftrag();
        zweite.tick(MarktRunde.lobDauer);
      }
      expect(zweite.auftrag!.art, MarktAuftragArt.vergleich);
      expect(zweite.stapelwahlOffen, isTrue);
    });
  });
}
