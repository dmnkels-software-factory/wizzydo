import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/markt/kasse.dart';
import 'package:lernolino/games/markt/runde.dart';
import 'package:lernolino/games/markt/szenarien.dart';
import 'package:lernolino/mathe/aufgabe.dart';
import 'package:lernolino/mathe/generator.dart';
import 'package:lernolino/mathe/lernstand.dart';

/// Unit-Tests der Mathe-Markt-Runde (N11): Auftragsfolge je Klasse, Bezahlen
/// über die Kasse, falscher Betrag ohne Abzug, Lob-Phase ohne Zeitdruck und
/// Rundenende mit XP/Münzen/Sternen. Die Aufgaben kommen aus dem
/// **gemeinsamen** Generator (Kriterium N11-2).
void main() {
  group('Auftragsfolge (Szenarien-Rotation)', () {
    test('Klasse 1: Kunde, Verkäufer, Vergleich – keine Vielfach-Käufe', () {
      const folge = [
        MarktAuftragArt.kunde,
        MarktAuftragArt.verkaeufer,
        MarktAuftragArt.vergleich,
        MarktAuftragArt.kunde,
        MarktAuftragArt.verkaeufer,
      ];
      for (var i = 0; i < 5; i++) {
        expect(
          MarktSzenarien.artFuerIndex(i, 1),
          folge[i],
          reason: 'Position $i in Klasse 1',
        );
      }
      // Auch längere Runden rotieren ohne Vielfach-Kauf/Teilen unter Klasse 3.
      for (var i = 0; i < 12; i++) {
        expect(
          MarktSzenarien.artFuerIndex(i, 2),
          isNot(MarktAuftragArt.vielfach),
          reason: 'Unter Klasse 3 gibt es keine Vielfach-Käufe',
        );
        expect(
          MarktSzenarien.artFuerIndex(i, 2),
          isNot(MarktAuftragArt.teilen),
          reason: 'Unter Klasse 3 gibt es kein Teilen',
        );
      }
    });

    test(
      'Ab Klasse 3 kommen Position 4 Vielfach-Kauf und Position 5 Teilen',
      () {
        expect(MarktSzenarien.artFuerIndex(3, 3), MarktAuftragArt.vielfach);
        expect(MarktSzenarien.artFuerIndex(3, 4), MarktAuftragArt.vielfach);
        expect(MarktSzenarien.artFuerIndex(4, 3), MarktAuftragArt.teilen);
        expect(MarktSzenarien.artFuerIndex(4, 4), MarktAuftragArt.teilen);
        expect(MarktSzenarien.artFuerIndex(8, 3), MarktAuftragArt.vielfach);
        expect(MarktSzenarien.artFuerIndex(9, 3), MarktAuftragArt.teilen);
        // Die anderen Positionen bleiben unverändert.
        expect(MarktSzenarien.artFuerIndex(0, 3), MarktAuftragArt.kunde);
        expect(MarktSzenarien.artFuerIndex(1, 3), MarktAuftragArt.verkaeufer);
        expect(MarktSzenarien.artFuerIndex(2, 3), MarktAuftragArt.vergleich);
        // Unter Klasse 3 bleibt Position 5 der Verkäufer (Klasse 1–2 unverändert).
        expect(MarktSzenarien.artFuerIndex(4, 2), MarktAuftragArt.verkaeufer);
      },
    );

    test('Jede Art fragt ihre Familie beim gemeinsamen Generator an', () {
      expect(
        MarktSzenarien.familieFuerArt(MarktAuftragArt.kunde),
        containsAll({Aufgabenfamilie.geldSumme}),
      );
      expect(
        MarktSzenarien.familieFuerArt(MarktAuftragArt.verkaeufer),
        containsAll({Aufgabenfamilie.wechselgeld}),
      );
      expect(
        MarktSzenarien.familieFuerArt(MarktAuftragArt.vergleich),
        containsAll({Aufgabenfamilie.anzahlVergleich}),
      );
      expect(
        MarktSzenarien.familieFuerArt(MarktAuftragArt.vielfach),
        containsAll({Aufgabenfamilie.vielfache}),
      );
      expect(
        MarktSzenarien.familieFuerArt(MarktAuftragArt.teilen),
        containsAll({Aufgabenfamilie.div}),
        reason: 'N11-2: Teilen kommt vom gemeinsamen Generator (Familie div)',
      );
    });
  });

  group('Aufträge aus dem gemeinsamen Generator', () {
    test('Kunde: zwei Waren mit Preisen = Operanden, Ziel = Summe', () {
      final runde = MarktRunde(klasse: 1, rng: math.Random(7));
      final auftrag = runde.auftrag!;
      expect(auftrag.art, MarktAuftragArt.kunde);
      expect(auftrag.aufgabe.familie, Aufgabenfamilie.geldSumme);
      expect(auftrag.waren, hasLength(2));
      expect(auftrag.waren[0].preis, auftrag.aufgabe.zahlen[0]);
      expect(auftrag.waren[1].preis, auftrag.aufgabe.zahlen[1]);
      expect(auftrag.zielBetrag, auftrag.aufgabe.antwort);
      expect(auftrag.aufgabe.zauberspruch, contains('€'));
    });

    test('Kunde: Regal mit drei verschiedenen Waren (Entwurf 06) – die dritte '
        'gehört nicht zum Auftrag', () {
      // Über mehrere Seeds und Klassenstufen: Apfel, Ball und Buch stehen
      // je einmal im Regal, die beiden ersten sind die Waren des Auftrags
      // (Preise = Operanden, Ziel = Summe), die dritte hat ihren eigenen
      // Preis im Zahlenraum der Klasse und wird nicht mitgerechnet.
      for (final klasse in const [1, 2, 3, 4]) {
        for (var seed = 0; seed < 12; seed++) {
          final auftrag = MarktSzenarien.auftragFuerIndex(
            index: 0,
            klasse: klasse,
            generator: const MatheGenerator(),
            rng: math.Random(seed),
          );
          final lage = 'Klasse $klasse, Seed $seed: ${auftrag.regal}';
          expect(auftrag.art, MarktAuftragArt.kunde);
          expect(auftrag.waren, hasLength(2), reason: lage);
          final deko = auftrag.dekoWare!;
          expect(auftrag.regal, hasLength(3), reason: lage);
          expect(auftrag.regal.map((w) => w.motiv).toSet(), {
            'apfel',
            'ball',
            'buch',
          }, reason: 'Drei verschiedene Waren im Regal – $lage');
          expect(auftrag.regal[0].preis, auftrag.aufgabe.zahlen[0]);
          expect(auftrag.regal[1].preis, auftrag.aufgabe.zahlen[1]);
          expect(auftrag.regal[2], same(deko));
          expect(
            deko.preis,
            inInclusiveRange(
              1,
              math.max(auftrag.regal[0].preis, auftrag.regal[1].preis),
            ),
            reason:
                'Preis der dritten Ware zwischen 1 € und dem teureren '
                'Auftragspreis – $lage',
          );
          expect(
            auftrag.zielBetrag,
            auftrag.regal[0].preis + auftrag.regal[1].preis,
            reason: 'Die dritte Ware wird nicht mitgerechnet – $lage',
          );
          expect(
            deko.name,
            isNot(auftrag.waren[0].name),
            reason: 'Wizzys Satz nennt zwei verschiedene Waren – $lage',
          );
        }
      }
    });

    test('Nur der Kunde hat eine dritte Ware im Regal', () {
      final runde = MarktRunde(klasse: 1, rng: math.Random(2));
      expect(runde.auftrag!.dekoWare, isNotNull);
      for (var i = 0; i < 4; i++) {
        runde.debugLoeseAuftrag();
        runde.tick(MarktRunde.lobDauer);
        if (runde.auftrag!.art == MarktAuftragArt.kunde) {
          expect(runde.auftrag!.dekoWare, isNotNull);
          expect(runde.auftrag!.regal, hasLength(3));
        } else {
          expect(
            runde.auftrag!.dekoWare,
            isNull,
            reason:
                'Position ${i + 1} (${runde.auftrag!.art.name}) hat keine '
                'dritte Ware',
          );
          expect(runde.auftrag!.regal, runde.auftrag!.waren);
        }
      }
    });

    test('Verkäufer: Schein und Ware, Ziel = Wechselgeld', () {
      final runde = MarktRunde(klasse: 1, rng: math.Random(1));
      runde.debugLoeseAuftrag();
      runde.tick(MarktRunde.lobDauer);
      final auftrag = runde.auftrag!;
      expect(auftrag.art, MarktAuftragArt.verkaeufer);
      expect(auftrag.schein, auftrag.aufgabe.zahlen[0]);
      expect(auftrag.waren.single.preis, auftrag.aufgabe.zahlen[1]);
      expect(auftrag.zielBetrag, auftrag.schein! - auftrag.waren.single.preis);
      expect(auftrag.schein!, greaterThan(auftrag.waren.single.preis));
    });

    test('Vergleich: zwei Stapel mit den Anzahlen der Aufgabe', () {
      final runde = MarktRunde(klasse: 1, rng: math.Random(3));
      runde.debugLoeseAuftrag();
      runde.tick(MarktRunde.lobDauer);
      runde.debugLoeseAuftrag();
      runde.tick(MarktRunde.lobDauer);
      final auftrag = runde.auftrag!;
      expect(auftrag.art, MarktAuftragArt.vergleich);
      expect(auftrag.stapelA, auftrag.aufgabe.zahlen[0]);
      expect(auftrag.stapelB, auftrag.aufgabe.zahlen[1]);
      expect(auftrag.stapelA, greaterThan(auftrag.stapelB));
      expect(auftrag.istKassenAuftrag, isFalse);
    });

    test('Vielfach-Kauf ab Klasse 3: n Tüten à p, Ziel = n · p', () {
      final runde = MarktRunde(klasse: 3, rng: math.Random(5));
      // Drei Aufgaben lösen, dann steht Position 3 (Vielfach-Kauf).
      for (var i = 0; i < 3; i++) {
        runde.debugLoeseAuftrag();
        runde.tick(MarktRunde.lobDauer);
      }
      final auftrag = runde.auftrag!;
      expect(auftrag.art, MarktAuftragArt.vielfach);
      expect(auftrag.aufgabe.zauberspruch, contains('Tüten'));
      final n = auftrag.aufgabe.zahlen[0];
      final p = auftrag.aufgabe.zahlen[1];
      expect(auftrag.zielBetrag, n * p);
      expect(auftrag.waren.length, n.clamp(1, 6));
      expect(auftrag.waren.every((ware) => ware.preis == p), isTrue);
    });

    test('Teilen ab Klasse 3: Äpfel-Haufen und Tüten aus den Operanden, '
        'Antwort = gesamt ÷ Tüten (N11-2)', () {
      final runde = MarktRunde(klasse: 3, rng: math.Random(5));
      // Vier Aufgaben lösen, dann steht Position 4 (Teilen).
      for (var i = 0; i < 4; i++) {
        runde.debugLoeseAuftrag();
        runde.tick(MarktRunde.lobDauer);
      }
      final auftrag = runde.auftrag!;
      expect(auftrag.art, MarktAuftragArt.teilen);
      expect(auftrag.aufgabe.familie, Aufgabenfamilie.div);
      expect(auftrag.aufgabe.zauberspruch, contains('÷'));
      final aepfel = auftrag.teilenAepfel;
      final tueten = auftrag.teilenTueten;
      expect(aepfel, auftrag.aufgabe.zahlen[0]);
      expect(tueten, auftrag.aufgabe.zahlen[1]);
      expect(tueten, greaterThanOrEqualTo(2));
      expect(aepfel % tueten, 0, reason: 'Gerecht teilen: ohne Rest');
      expect(auftrag.aufgabe.antwort, aepfel ~/ tueten);
      expect(auftrag.aufgabe.optionen, contains(aepfel ~/ tueten));
      expect(auftrag.anweisung, contains('Äpfel gerecht auf $tueten Tüten'));
      // Teilen wird getippt, nicht bezahlt (Antwort-Blase wie beim Vergleich).
      expect(auftrag.istKassenAuftrag, isFalse);

      // Falsche Blase bleibt freundlich ohne Abzug, richtige löst den Auftrag.
      final falsch = auftrag.aufgabe.optionen.firstWhere(
        (o) => o != auftrag.aufgabe.antwort,
      );
      expect(runde.antworten(falsch), MarktAntwortErgebnis.falsch);
      expect(runde.erledigteAuftraege, 4);
      expect(runde.antworten(aepfel ~/ tueten), MarktAntwortErgebnis.richtig);
      expect(runde.erledigteAuftraege, 5);
    });

    test('Teilen in Klasse 4 bleibt im Zahlenraum und ist ohne Rest', () {
      for (var seed = 0; seed < 25; seed++) {
        final runde = MarktRunde(klasse: 4, rng: math.Random(seed));
        for (var i = 0; i < 4; i++) {
          runde.debugLoeseAuftrag();
          runde.tick(MarktRunde.lobDauer);
        }
        final auftrag = runde.auftrag!;
        expect(auftrag.art, MarktAuftragArt.teilen);
        expect(auftrag.teilenAepfel % auftrag.teilenTueten, 0);
        expect(auftrag.teilenAepfel, lessThanOrEqualTo(1000000));
        expect(auftrag.aufgabe.antwort, greaterThanOrEqualTo(2));
        runde.debugLoeseAuftrag();
        runde.tick(MarktRunde.lobDauer);
      }
    });
  });

  group('Bezahlen und freundliche Versuche', () {
    test('Richtiger Betrag löst den Auftrag, falscher bleibt ohne Abzug', () {
      final antworten = <bool>[];
      final runde = MarktRunde(
        klasse: 1,
        rng: math.Random(11),
        antwortMelder: antworten.add,
      );
      final ziel = runde.auftrag!.zielBetrag;

      // Falsch: 1 € zu wenig (Ziel ≥ 2 in Klasse 1 nach Konstruktion der
      // geldSumme; sonst legen wir solange nach, bis die Summe daneben liegt).
      runde.hinlegen(runde.kasse.geldStuecke.first);
      if (runde.kasse.summe == ziel) {
        runde.hinlegen(runde.kasse.geldStuecke.first);
      }
      expect(runde.bezahlen(), MarktAntwortErgebnis.falsch);
      expect(runde.erledigteAuftraege, 0);
      expect(runde.versuche, 1);
      expect(runde.phase, MarktRundenPhase.einkauf);
      expect(
        antworten.last,
        isFalse,
        reason: 'Falsch an den Lernstand gemeldet',
      );

      // Die gelegten Stücke bleiben liegen – neuer Versuch auf gleicher Basis.
      final falscheSumme = runde.kasse.summe;

      // Richtig: passend nachlegen (bzw. zurücklegen und gierig legen).
      runde.zuruecklegen();
      expect(runde.kasse.summe, 0);
      final stuecke = runde.kasse.geldStuecke.toList()
        ..sort((a, b) => b.wert.compareTo(a.wert));
      var rest = ziel;
      while (rest > 0) {
        final passt = stuecke.firstWhere((s) => s.wert <= rest);
        runde.hinlegen(passt);
        rest -= passt.wert;
      }
      expect(falscheSumme, isNot(equals(ziel)));
      expect(runde.bezahlen(), MarktAntwortErgebnis.richtig);
      expect(runde.erledigteAuftraege, 1);
      expect(runde.phase, MarktRundenPhase.lob);
      expect(antworten.last, isTrue);
    });

    test(
      'Stapel-Vergleich: richtige Blase löst, falsche bleibt freundlich',
      () {
        final runde = MarktRunde(klasse: 1, rng: math.Random(3));
        runde.debugLoeseAuftrag();
        runde.tick(MarktRunde.lobDauer);
        runde.debugLoeseAuftrag();
        runde.tick(MarktRunde.lobDauer);
        expect(runde.auftrag!.art, MarktAuftragArt.vergleich);

        // Issue #7: erst den größeren Stapel wählen (Schritt 1), dann die
        // Zahl (Schritt 2) – die Blasen zählen erst ab Schritt 2.
        expect(runde.stapelwahlOffen, isTrue);
        expect(
          runde.stapelWaehlen(0),
          MarktStapelErgebnis.richtig,
          reason: 'Der erste Stapel ist der größere (a − b)',
        );
        expect(runde.stapelwahlOffen, isFalse);

        final frage = runde.auftrag!.aufgabe;
        final falsch = frage.optionen.firstWhere((o) => o != frage.antwort);
        expect(runde.antworten(falsch), MarktAntwortErgebnis.falsch);
        expect(runde.erledigteAuftraege, 2);
        expect(runde.phase, MarktRundenPhase.einkauf);

        expect(runde.antworten(frage.antwort), MarktAntwortErgebnis.richtig);
        expect(runde.erledigteAuftraege, 3);
      },
    );
  });

  group('Mehrfach-Tipps zählen nicht als Fehler (Issue 86, AP1)', () {
    /// Legt [summe] in 1-€-Münzen auf den Tisch.
    void lege(MarktRunde runde, int summe) {
      runde.zuruecklegen();
      final muenze = runde.kasse.geldStuecke.first;
      for (var i = 0; i < summe; i++) {
        runde.hinlegen(muenze);
      }
      expect(runde.kasse.summe, summe);
    }

    test('Bezahlen mit leerem Tisch: kein Versuch, keine Meldung, '
        'leererTisch – danach zählt ein falscher Betrag normal', () {
      final antworten = <bool>[];
      final runde = MarktRunde(
        klasse: 1,
        rng: math.Random(42),
        antwortMelder: antworten.add,
      );
      for (var i = 0; i < 3; i++) {
        expect(runde.bezahlen(), MarktAntwortErgebnis.leererTisch);
      }
      expect(runde.versuche, 0, reason: 'Leerer Tisch zählt nicht als Versuch');
      expect(antworten, isEmpty, reason: 'Nichts an den Lernstand gemeldet');

      // Ein danach gelegter falscher Betrag zählt normal.
      final ziel = runde.auftrag!.zielBetrag;
      lege(runde, ziel == 1 ? 2 : 1);
      expect(runde.bezahlen(), MarktAntwortErgebnis.falsch);
      expect(runde.versuche, 1);
      expect(antworten, <bool>[false]);
    });

    test('Dieselbe falsche Summe dreimal: ein Versuch, eine Meldung', () {
      final antworten = <bool>[];
      final runde = MarktRunde(
        klasse: 1,
        rng: math.Random(42),
        antwortMelder: antworten.add,
      );
      final ziel = runde.auftrag!.zielBetrag;
      lege(runde, ziel == 1 ? 2 : 1);
      expect(
        runde.bezahlen(),
        MarktAntwortErgebnis.falsch,
        reason:
            'Erster '
            'Tipp: neuer Fehler',
      );
      expect(runde.bezahlen(), MarktAntwortErgebnis.wiederholt);
      expect(runde.bezahlen(), MarktAntwortErgebnis.wiederholt);
      expect(
        runde.versuche,
        1,
        reason:
            'Wiederholungen zählen nicht als '
            'Versuch',
      );
      expect(antworten, <bool>[false], reason: 'Genau ein Fehler');
      expect(runde.erledigteAuftraege, 0);
      expect(
        runde.phase,
        MarktRundenPhase.einkauf,
        reason:
            'Der Auftrag '
            'bleibt gestellt',
      );

      // Danach richtig bezahlen: klappt wie bisher.
      runde.debugLoeseAuftrag();
      expect(runde.versuche, 2);
      expect(antworten, <bool>[false, true]);
    });

    test('Zwei verschiedene falsche Summen: zwei Fehler; Rückkehr zur ersten '
        'zählt nicht erneut', () {
      final antworten = <bool>[];
      final runde = MarktRunde(
        klasse: 1,
        rng: math.Random(42),
        antwortMelder: antworten.add,
      );
      final ziel = runde.auftrag!.zielBetrag;
      final falsch1 = ziel == 1 ? 2 : 1;
      final falsch2 = [3, 4, 5].firstWhere((s) => s != ziel);

      lege(runde, falsch1);
      expect(runde.bezahlen(), MarktAntwortErgebnis.falsch);
      lege(runde, falsch2);
      expect(
        runde.bezahlen(),
        MarktAntwortErgebnis.falsch,
        reason:
            'Geänderte '
            'falsche Summe = neuer Fehler',
      );
      lege(runde, falsch1);
      expect(
        runde.bezahlen(),
        MarktAntwortErgebnis.wiederholt,
        reason: 'Rückkehr zur gezählten Summe zählt nicht erneut',
      );
      expect(runde.versuche, 2);
      expect(antworten, <bool>[false, false]);
    });

    test('Die Summe zählt, nicht die Stücke: 1 € + 2 € und 2 € + 1 € sind '
        'dieselbe falsche Summe', () {
      final antworten = <bool>[];
      final runde = MarktRunde(
        klasse: 1,
        rng: math.Random(42),
        antwortMelder: antworten.add,
      );
      final ziel = runde.auftrag!.zielBetrag;
      // Ein Paar verschiedener Stücke, dessen Summe daneben liegt.
      final stuecke = runde.kasse.geldStuecke;
      final paar = <List<GeldStueck>>[
        [stuecke[0], stuecke[1]],
        [stuecke[0], stuecke[2]],
        [stuecke[1], stuecke[2]],
      ].firstWhere((p) => p[0].wert + p[1].wert != ziel);
      runde.zuruecklegen();
      runde.hinlegen(paar[0]);
      runde.hinlegen(paar[1]);
      expect(runde.bezahlen(), MarktAntwortErgebnis.falsch);
      runde.zuruecklegen();
      runde.hinlegen(paar[1]);
      runde.hinlegen(paar[0]);
      expect(runde.kasse.summe, paar[0].wert + paar[1].wert);
      expect(
        runde.bezahlen(),
        MarktAntwortErgebnis.wiederholt,
        reason: 'Gleicher Betrag, andere Stücke: bereits gezählt',
      );
      expect(antworten, hasLength(1));
    });

    test('Merkliste gilt je Auftrag: Mit dem neuen Auftrag zählt jede falsche '
        'Summe wieder – auch nach dem Abstieg', () {
      final antworten = <bool>[];
      final runde = MarktRunde(
        klasse: 1,
        rng: math.Random(42),
        antwortMelder: antworten.add,
      );
      final ziel1 = runde.auftrag!.zielBetrag;
      lege(runde, ziel1 == 1 ? 2 : 1);
      runde.bezahlen();
      runde.debugLoeseAuftrag();
      runde.tick(MarktRunde.lobDauer);
      expect(runde.auftragIndex, 1);

      // Drei verschiedene falsche Summen im zweiten Auftrag → drei Meldungen
      // → der Lernstand steigt ab (Regeln des Lernstands unverändert).
      final ziel2 = runde.auftrag!.zielBetrag;
      var stand = const Lernstand(klasse: 2)
          .erfasse(false, spiel: MatheSpiel.markt);
      final falsche = [1, 2, 3, 4, 5].where((s) => s != ziel2).take(3);
      for (final summe in falsche) {
        lege(runde, summe);
        expect(
          runde.bezahlen(),
          MarktAntwortErgebnis.falsch,
          reason:
              'Summe '
              '$summe ist im neuen Auftrag noch nicht gezählt',
        );
        stand = stand.erfasse(false, spiel: MatheSpiel.markt);
      }
      expect(
        antworten.where((r) => !r).length,
        4,
        reason:
            'Ein Fehler im '
            'ersten, drei im zweiten Auftrag',
      );
      expect(
        stand.klasse,
        1,
        reason:
            'Drei echte Fehler in Folge senken die '
            'Stufe wie bisher',
      );
      // Nach dem Abstieg bleibt die Merkliste des laufenden Auftrags: Die
      // schon gezählten Summen zählen nicht erneut.
      lege(runde, falsche.first);
      expect(
        runde.bezahlen(),
        MarktAntwortErgebnis.wiederholt,
        reason: 'Nach dem Abstieg bleibt die Merkliste des Auftrags',
      );
    });

    test('Antwort-Blase: dieselbe falsche Option zählt einmal, eine andere '
        'erneut, wiederholter Tipp bleibt möglich', () {
      final antworten = <bool>[];
      final runde = MarktRunde(
        klasse: 1,
        rng: math.Random(3),
        antwortMelder: antworten.add,
      );
      runde.debugLoeseAuftrag();
      runde.tick(MarktRunde.lobDauer);
      runde.debugLoeseAuftrag();
      runde.tick(MarktRunde.lobDauer);
      expect(runde.auftrag!.art, MarktAuftragArt.vergleich);
      // Issue #7: erst den größeren Stapel wählen (Schritt 1), dann zählen
      // die Blasen (Schritt 2) – die Stapelwahl selbst meldet nichts.
      expect(runde.stapelWaehlen(0), MarktStapelErgebnis.richtig);
      expect(antworten, <bool>[true, true]);

      final frage = runde.auftrag!.aufgabe;
      final falsch = frage.optionen.where((o) => o != frage.antwort).toList();
      expect(runde.antworten(falsch[0]), MarktAntwortErgebnis.falsch);
      expect(runde.antworten(falsch[0]), MarktAntwortErgebnis.wiederholt);
      expect(runde.antworten(falsch[0]), MarktAntwortErgebnis.wiederholt);
      expect(
        runde.versuche,
        3,
        reason:
            'Zwei gelöste Aufträge + ein '
            'gezählter Fehler; die Wiederholungen zählen nicht',
      );
      expect(antworten, <bool>[true, true, false]);
      if (falsch.length > 1) {
        expect(
          runde.antworten(falsch[1]),
          MarktAntwortErgebnis.falsch,
          reason: 'Andere falsche Option = neuer Fehler',
        );
        expect(antworten, <bool>[true, true, false, false]);
      }
      // Die Optionen bleiben bedienbar: Die richtige löst den Auftrag.
      expect(runde.antworten(frage.antwort), MarktAntwortErgebnis.richtig);
    });
  });

  group('Rundenverlauf ohne Zeitdruck', () {
    test('tick treibt nur das Lob an – ohne tick bleibt alles stehen', () {
      final runde = MarktRunde(klasse: 1, rng: math.Random(42));
      runde.debugLoeseAuftrag();
      expect(runde.phase, MarktRundenPhase.lob);
      expect(runde.lobRest, MarktRunde.lobDauer);

      // Ohne tick passiert nichts: keine Sanduhr, kein Countdown, kein
      // automatischer Weiterlauf (N11-3).
      expect(runde.auftragIndex, 0);
      runde.tick(MarktRunde.lobDauer / 2);
      expect(runde.phase, MarktRundenPhase.lob);
      runde.tick(MarktRunde.lobDauer);
      expect(runde.phase, MarktRundenPhase.einkauf);
      expect(runde.auftragIndex, 1);
    });

    test('Fünf Aufträge, dann Rundenende mit XP, Münzen und Sternen', () {
      final runde = MarktRunde(klasse: 2, rng: math.Random(9));
      for (var i = 0; i < 5; i++) {
        runde.debugLoeseAuftrag();
        runde.tick(MarktRunde.lobDauer);
      }
      expect(runde.phase, MarktRundenPhase.abgeschlossen);
      final ergebnis = runde.ergebnis!;
      expect(ergebnis.erledigteAuftraege, 5);
      expect(ergebnis.versuche, 5);
      expect(ergebnis.xp, 5, reason: '1 XP je Kundenauftrag');
      expect(ergebnis.muenzBonus, 7, reason: '1 Münze je Auftrag + 2 Bonus');
      expect(ergebnis.sterne, 3, reason: '100 % Erfolgsquote → 3 Sterne');
    });

    test('Sterne nach Erfolgsquote: ≥ 50 % / ≥ 80 % / 100 %', () {
      expect(MarktRunde.sterneFuerQuote(1.0), 3);
      expect(MarktRunde.sterneFuerQuote(0.8), 2);
      expect(MarktRunde.sterneFuerQuote(0.5), 1);
      expect(MarktRunde.sterneFuerQuote(0.49), 0);
    });

    test(
      'Falsche Versuche kosten keine XP und keine Sterne-Quote unter 50 %',
      () {
        final runde = MarktRunde(klasse: 1, rng: math.Random(13));
        // Ersten Auftrag einmal falsch, dann richtig lösen (Quote 1/2 = 50 %).
        runde.hinlegen(runde.kasse.geldStuecke.first);
        runde.bezahlen();
        runde.debugLoeseAuftrag();
        runde.tick(MarktRunde.lobDauer);
        for (var i = 1; i < 5; i++) {
          runde.debugLoeseAuftrag();
          runde.tick(MarktRunde.lobDauer);
        }
        final ergebnis = runde.ergebnis!;
        expect(ergebnis.erledigteAuftraege, 5);
        expect(ergebnis.versuche, 6);
        expect(ergebnis.xp, 5, reason: 'Fehlversuche ziehen keine XP ab');
        expect(ergebnis.sterne, 2, reason: '5/6 ≈ 83 % → 2 Sterne');
      },
    );
  });

  group('Geldschlitten entlang der Geraden', () {
    test('Klasse 1–2: Münzen 1/2/5/10 und Scheine 20/50', () {
      final runde = MarktRunde(klasse: 1, rng: math.Random(1));
      final werte = runde.kasse.geldStuecke.map((s) => s.wert).toList()..sort();
      expect(werte, [1, 2, 5, 10, 20, 50]);
    });

    test('Ab Klasse 3: große Scheine 100/200/500 dazu', () {
      final runde = MarktRunde(klasse: 3, rng: math.Random(1));
      final werte = runde.kasse.geldStuecke.map((s) => s.wert).toList()..sort();
      expect(werte, [1, 2, 5, 10, 20, 50, 100, 200, 500]);
    });

    test('Jede Zielsumme aller Klassen ist gierig legbar (N11-1)', () {
      for (var klasse = 1; klasse <= 4; klasse++) {
        for (var seed = 0; seed < 40; seed++) {
          final runde = MarktRunde(klasse: klasse, rng: math.Random(seed));
          for (var auftrag = 0; auftrag < 5; auftrag++) {
            final aktueller = runde.auftrag!;
            if (!aktueller.istKassenAuftrag) {
              // Stapel-Vergleich/Teilen: Antwort-Blase statt Kasse – beim
              // Vergleich erst den größeren Stapel (Issue #7, Schritt 1).
              if (runde.stapelwahlOffen) {
                expect(
                  runde.stapelWaehlen(aktueller.istGroessererStapel(0) ? 0 : 1),
                  MarktStapelErgebnis.richtig,
                );
              }
              expect(
                runde.antworten(aktueller.aufgabe.antwort),
                MarktAntwortErgebnis.richtig,
              );
            } else {
              final ziel = aktueller.zielBetrag;
              final stuecke = runde.kasse.geldStuecke.toList()
                ..sort((a, b) => b.wert.compareTo(a.wert));
              var rest = ziel;
              var gelegt = 0;
              while (rest > 0) {
                final passt = stuecke.firstWhere((s) => s.wert <= rest);
                runde.kasse.legeDrauf(passt);
                rest -= passt.wert;
                gelegt++;
                expect(
                  gelegt,
                  lessThan(60),
                  reason: 'Klasse $klasse, Seed $seed: zu viele Tipps',
                );
              }
              expect(
                runde.bezahlen(),
                MarktAntwortErgebnis.richtig,
                reason: 'Klasse $klasse, Seed $seed, Ziel $ziel',
              );
            }
            runde.tick(MarktRunde.lobDauer);
          }
        }
      }
    });
  });

  test('Klassenstufe wird beim Start eingefroren (Entscheid A)', () {
    final runde = MarktRunde(klasse: 4, rng: math.Random(1));
    expect(runde.klasse, 4);
    // Alle Aufgaben der Runde bleiben in Klasse 4 – unabhängig vom Lernstand.
    for (var i = 0; i < 5; i++) {
      expect(runde.auftrag!.aufgabe.klasse, 4);
      runde.debugLoeseAuftrag();
      runde.tick(MarktRunde.lobDauer);
    }
  });

  test('MarktErgebnis Gleichheit und Text', () {
    const a = MarktErgebnis(
      klasse: 1,
      auftraegeZahl: 5,
      erledigteAuftraege: 5,
      versuche: 5,
      xp: 5,
      muenzBonus: 7,
      sterne: 3,
    );
    const b = MarktErgebnis(
      klasse: 1,
      auftraegeZahl: 5,
      erledigteAuftraege: 5,
      versuche: 5,
      xp: 5,
      muenzBonus: 7,
      sterne: 3,
    );
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a.quote, 1.0);
    expect(a.toString(), contains('5/5'));
  });
}
