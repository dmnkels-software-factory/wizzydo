import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/markt/runde.dart';
import 'package:lernolino/games/markt/szenarien.dart';
import 'package:lernolino/mathe/aufgabe.dart';
import 'package:lernolino/mathe/generator.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';

/// Mathe-Markt in der Einstiegsstufe für Vorschulkinder (AP5, Issue 37):
/// Zählen und Plus bis 10 – Kunden-Aufträge mit zwei Preisen bis 10 € und
/// Zähl-Aufträge (ein Apfel-Stapel ohne Zahl auf dem Schild), sonst nichts.
void main() {
  const generator = MatheGenerator();

  test('Auftragsfolge: Kunde, Zählen, Kunde, Zählen, Kunde', () {
    const folge = <MarktAuftragArt>[
      MarktAuftragArt.kunde,
      MarktAuftragArt.zaehlen,
      MarktAuftragArt.kunde,
      MarktAuftragArt.zaehlen,
      MarktAuftragArt.kunde,
    ];
    for (var i = 0; i < folge.length; i++) {
      expect(
        MarktSzenarien.artFuerIndex(i, Lernstand.einstiegsStufe),
        folge[i],
        reason: 'Position $i in der Einstiegsstufe',
      );
    }
    expect(
      MarktSzenarien.familieFuerArt(MarktAuftragArt.zaehlen),
      const {Aufgabenfamilie.zaehlen},
    );
    // Ab Klasse 1 ist das Zählen vorbei.
    for (var klasse = 1; klasse <= 4; klasse++) {
      for (var i = 0; i < 5; i++) {
        expect(
          MarktSzenarien.artFuerIndex(i, klasse),
          isNot(MarktAuftragArt.zaehlen),
        );
      }
    }
  });

  test('Zählen: 2 bis 10 Äpfel auf einem Stapel, bezahlt wird per Blase', () {
    for (var seed = 0; seed < 150; seed++) {
      final auftrag = MarktSzenarien.auftragFuerIndex(
        index: 1,
        klasse: Lernstand.einstiegsStufe,
        generator: generator,
        rng: math.Random(seed),
      );
      expect(auftrag.art, MarktAuftragArt.zaehlen);
      expect(auftrag.aufgabe.familie, Aufgabenfamilie.zaehlen);
      expect(auftrag.aufgabe.antwort, inInclusiveRange(2, 10));
      expect(auftrag.stapelA, auftrag.aufgabe.antwort);
      expect(auftrag.stapelB, 0);
      expect(auftrag.waren, isEmpty);
      expect(auftrag.istKassenAuftrag, isFalse);
      expect(auftrag.aufgabe.optionen, contains(auftrag.aufgabe.antwort));
      // Die Anzahl steht weder im Satz noch in der Anweisung.
      final satz = MarktSatz.fuer(auftrag);
      expect(satz.text, 'Wie viele Äpfel hat der Stapel? Zähl sie!');
      expect(satz.akzente, isEmpty);
      expect(
        auftrag.anweisung,
        isNot(contains('${auftrag.aufgabe.antwort}')),
      );
    }
  });

  test('Kunde: zwei Preise, zusammen höchstens 10 €, im Regal drei Waren', () {
    for (var seed = 0; seed < 150; seed++) {
      final auftrag = MarktSzenarien.auftragFuerIndex(
        index: 0,
        klasse: Lernstand.einstiegsStufe,
        generator: generator,
        rng: math.Random(seed),
      );
      expect(auftrag.art, MarktAuftragArt.kunde);
      expect(auftrag.istKassenAuftrag, isTrue);
      expect(auftrag.waren, hasLength(2));
      final summe = auftrag.waren.fold(0, (summe, ware) => summe + ware.preis);
      expect(summe, auftrag.zielBetrag);
      expect(summe, lessThanOrEqualTo(10));
      expect(auftrag.dekoWare, isNotNull);
      expect(auftrag.dekoWare!.preis, lessThanOrEqualTo(10));
      expect(
        MarktSatz.fuer(auftrag).text,
        startsWith(
          'Ich nehme ${auftrag.waren[0].artikel} ${auftrag.waren[0].name} und '
          '${auftrag.waren[1].artikel} ${auftrag.waren[1].name}.',
        ),
      );
    }
  });

  test('Runde in der Einstiegsstufe ist spielbar: alle Antworten ≤ 10', () {
    final runde = MarktRunde(
      klasse: Lernstand.einstiegsStufe,
      rng: math.Random(3),
    );
    expect(runde.klasse, Lernstand.einstiegsStufe);
    expect(
      runde.kasse.geldStuecke.map((stueck) => stueck.wert),
      <int>[1, 2, 5, 10, 20, 50],
      reason: 'Geldschlitten wie in Klasse 1',
    );
    for (var i = 0; i < runde.auftraegeZahl; i++) {
      final auftrag = runde.auftrag!;
      expect(auftrag.aufgabe.antwort, lessThanOrEqualTo(10));
      expect(auftrag.aufgabe.optionen, hasLength(3));
      runde.debugLoeseAuftrag();
      runde.tick(MarktRunde.lobDauer);
    }
    expect(runde.phase, MarktRundenPhase.abgeschlossen);
    expect(runde.ergebnis!.klasse, Lernstand.einstiegsStufe);
    expect(runde.ergebnis!.erledigteAuftraege, runde.auftraegeZahl);
    expect(runde.ergebnis!.sterne, 3);
  });

  test('Ein falscher Tipp beim Zählen wird dem Lernstand als Fehler gemeldet',
      () {
    final gemeldet = <bool>[];
    final runde = MarktRunde(
      klasse: 0,
      rng: math.Random(5),
      antwortMelder: gemeldet.add,
    );
    runde.debugLoeseAuftrag();
    runde.tick(MarktRunde.lobDauer);
    expect(runde.auftrag!.art, MarktAuftragArt.zaehlen);
    final frage = runde.auftrag!.aufgabe;
    expect(
      runde.antworten(frage.optionen.firstWhere((o) => o != frage.antwort)),
      MarktAntwortErgebnis.falsch,
    );
    expect(gemeldet, <bool>[true, false]);
    expect(runde.phase, MarktRundenPhase.einkauf,
        reason: 'Der Zähl-Auftrag bleibt gestellt');
  });
}
