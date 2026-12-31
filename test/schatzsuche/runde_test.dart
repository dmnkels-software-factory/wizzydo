import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/mathe/aufgabe.dart';
import 'package:lernolino/mathe/generator.dart';
import 'package:lernolino/mathe/lernstand.dart';

/// Tests der reinen Rundenlogik (N10-1/N10-2/N10-3): Zeitfenster-Formel,
/// Korridor 120–180 s, Truhen öffnen nur mit richtiger Antwort, falsche
/// Antwort ohne Abzug, Zeitfenster-Ablauf mit gleicher Aufgabe erneut,
/// XP/Sterne und Meldung an den Lernstand; seit Issue 86 zählt jede falsche
/// Option pro Aufgabe höchstens einmal (Mehrfach-Tipps); seit Issue #2 zählt
/// ein abgelaufenes Zeitfenster gar nicht mehr als Versuch – Nachdenken
/// kostet keine Sterne.
void main() {
  group('Formeln (reine Funktionen)', () {
    test('Truhenzahl je Klasse: 6/6/7/8', () {
      expect(SchatzRunde.truhenZahlFuerKlasse(1), 6);
      expect(SchatzRunde.truhenZahlFuerKlasse(2), 6);
      expect(SchatzRunde.truhenZahlFuerKlasse(3), 7);
      expect(SchatzRunde.truhenZahlFuerKlasse(4), 8);
    });

    test('Zeitfenster sinken im Rundenverlauf (steigender Zeitdruck)', () {
      for (var klasse = 1; klasse <= 4; klasse++) {
        var letztes = double.infinity;
        for (var i = 0; i < SchatzRunde.truhenZahlFuerKlasse(klasse); i++) {
          final fenster = SchatzRunde.fensterFuerTruhe(
            index: i,
            klasse: klasse,
          );
          expect(
            fenster,
            lessThanOrEqualTo(letztes),
            reason: 'Klasse $klasse, Truhe $i: Fenster sinkt',
          );
          expect(
            fenster,
            greaterThanOrEqualTo(10),
            reason: '10 s Minimum bleiben immer',
          );
          letztes = fenster;
        }
        // Der Zeitdruck steigt mit der Klasse: Erstes Fenster wird kleiner.
      }
      expect(
        SchatzRunde.fensterFuerTruhe(index: 0, klasse: 4),
        lessThan(SchatzRunde.fensterFuerTruhe(index: 0, klasse: 1)),
        reason: 'Höhere Klasse → kürzere Fenster',
      );
    });

    test('Plan-Rundendauer liegt für alle Klassen im Korridor 120–180 s', () {
      for (var klasse = 1; klasse <= 4; klasse++) {
        final dauer = SchatzRunde.rundenDauerSekunden(klasse);
        expect(
          dauer,
          greaterThanOrEqualTo(120),
          reason: 'Klasse $klasse: $dauer s < 120 s',
        );
        expect(
          dauer,
          lessThanOrEqualTo(180),
          reason: 'Klasse $klasse: $dauer s > 180 s',
        );
      }
    });

    test('Sterne nach Erfolgsquote', () {
      expect(SchatzRunde.sterneFuerQuote(1.0), 3);
      expect(SchatzRunde.sterneFuerQuote(0.9), 2);
      expect(SchatzRunde.sterneFuerQuote(0.8), 2);
      expect(SchatzRunde.sterneFuerQuote(0.79), 1);
      expect(SchatzRunde.sterneFuerQuote(0.5), 1);
      expect(SchatzRunde.sterneFuerQuote(0.49), 0);
    });

    test('XP: 1 je Truhe + 2 Rundenbonus', () {
      expect(SchatzRunde.xpFuerRunde(6), 8);
      expect(SchatzRunde.xpFuerRunde(8), 10);
    });
  });

  group('Rundenablauf', () {
    test('Richtig geantwortete Truhe öffnet sich, Wechsel folgt', () {
      final runde = SchatzRunde(klasse: 1, rng: math.Random(7));
      expect(runde.phase, SchatzRundenPhase.frage);
      expect(runde.aufgabe, isNotNull);
      final ersteAufgabe = runde.aufgabe!;
      expect(
        ersteAufgabe.optionen,
        contains(ersteAufgabe.antwort),
        reason: 'Die richtige Antwort ist wählbar',
      );

      final ergebnis = runde.antworten(ersteAufgabe.antwort);
      expect(ergebnis, AntwortErgebnis.richtig);
      expect(runde.geoeffneteTruhen, 1);
      expect(runde.phase, SchatzRundenPhase.wechsel);

      // Wechsel läuft exakt wechselDauer, dann kommt die nächste Frage.
      runde.tick(SchatzRunde.wechselDauer - 0.1);
      expect(runde.phase, SchatzRundenPhase.wechsel);
      runde.tick(0.1);
      expect(runde.phase, SchatzRundenPhase.frage);
      expect(runde.station, 1);
    });

    test('Falsche Antwort: freundlicher neuer Versuch, kein Punktabzug', () {
      final runde = SchatzRunde(klasse: 1, rng: math.Random(11));
      final frage = runde.aufgabe!;
      final falscheOption = frage.optionen.firstWhere(
        (option) => option != frage.antwort,
      );

      final ergebnis = runde.antworten(falscheOption);
      expect(ergebnis, AntwortErgebnis.falsch);
      expect(runde.geoeffneteTruhen, 0, reason: 'Truhe bleibt zu');
      expect(
        runde.phase,
        SchatzRundenPhase.frage,
        reason: 'Gleiche Aufgabe bleibt gestellt',
      );
      expect(
        runde.aufgabe!.zauberspruch,
        frage.zauberspruch,
        reason: 'Aufgabe unverändert – neuer Versuch',
      );

      // Nach der falschen Antwort öffnet die richtige immer noch die Truhe
      // und die Quote/Sterne spiegeln nur Erfolge, kein Abziehen von Punkten.
      expect(runde.antworten(frage.antwort), AntwortErgebnis.richtig);
      expect(runde.geoeffneteTruhen, 1);
    });

    test('Zeitfenster abgelaufen: gleiche Aufgabe erneut, kein Abzug', () {
      final runde = SchatzRunde(klasse: 1, rng: math.Random(13));
      final frage = runde.aufgabe!;
      final fenster = runde.fenster;
      expect(fenster, greaterThan(0));

      runde.tick(fenster);
      expect(
        runde.phase,
        SchatzRundenPhase.frage,
        reason: 'Nach Ablauf folgt keine Strafe, sondern ein neuer Versuch',
      );
      expect(
        runde.aufgabe!.zauberspruch,
        frage.zauberspruch,
        reason: 'Aufgabe kommt unverändert erneut',
      );
      expect(
        runde.restZeit,
        closeTo(fenster, 0.001),
        reason: 'Die Fackel brennt wieder voll',
      );
      expect(runde.geoeffneteTruhen, 0);
      expect(
        runde.versuche,
        0,
        reason: 'Der Ablauf zählt nicht als Versuch (Issue #2)',
      );
    });

    test(
      'Abgelaufenes Zeitfenster ist kein Fehler für den Lernstand (AP5)',
      () {
        final gemeldet = <bool>[];
        var stand = const Lernstand(klasse: 3);
        final runde = SchatzRunde(
          klasse: stand.klasse,
          rng: math.Random(13),
          antwortMelder: (richtig) {
            gemeldet.add(richtig);
            stand = stand.erfasse(richtig, spiel: MatheSpiel.schatzsuche);
          },
        );
        final frage = runde.aufgabe!;
        final vorher = stand;

        // Drei abgelaufene Zeitfenster in Folge: so viele, wie sonst (drei
        // falsche Antworten in Folge) zum Abstieg führen.
        for (var i = 0; i < Lernstand.abstiegsSchwelle; i++) {
          runde.tick(runde.fenster);
        }
        expect(
          runde.versuche,
          0,
          reason: 'Das Zeitfenster zählt nicht als Versuch (Issue #2)',
        );
        expect(runde.aufgabe!.zauberspruch, frage.zauberspruch);
        expect(
          gemeldet,
          isEmpty,
          reason: 'An den Lernstand wird gar nichts gemeldet',
        );
        expect(
          stand,
          same(vorher),
          reason: 'Der Lernstand bleibt unangetastet',
        );
        expect(stand.klasse, 3, reason: 'Kein Abstieg durch Zeitdruck');
        expect(stand.fehlerInFolge, 0);

        // Ein falscher Tipp des Kindes zählt dagegen weiterhin.
        runde.antworten(frage.optionen.firstWhere((o) => o != frage.antwort));
        expect(gemeldet, <bool>[false]);
        expect(stand.klasse, 3);
        expect(stand.fehlerInFolge, 1);
      },
    );

    test(
      'Einstiegsstufe: Runde startet in Stufe 0 und fragt nur Plus bis 10',
      () {
        final runde = SchatzRunde(
          klasse: Lernstand.einstiegsStufe,
          rng: math.Random(7),
        );
        expect(runde.klasse, Lernstand.einstiegsStufe);
        expect(runde.truhenZahl, 6, reason: 'So viele Truhen wie in Klasse 1');
        expect(
          runde.fenster,
          SchatzRunde.fensterFuerTruhe(index: 0, klasse: 1),
          reason: 'So viel Zeit wie in Klasse 1',
        );
        for (var i = 0; i < 40; i++) {
          expect(runde.aufgabe!.klasse, Lernstand.einstiegsStufe);
          expect(runde.aufgabe!.familie, Aufgabenfamilie.add);
          expect(runde.aufgabe!.antwort, lessThanOrEqualTo(10));
          final naechste = SchatzRunde(klasse: 0, rng: math.Random(i));
          expect(naechste.aufgabe!.antwort, lessThanOrEqualTo(10));
          runde.debugLoeseTruhe();
          runde.tick(SchatzRunde.wechselDauer);
          if (runde.phase == SchatzRundenPhase.abgeschlossen) break;
        }
      },
    );

    test('Komplette Runde: Ergebnis mit XP und Sternen (N10-1/N10-4)', () {
      final gemeldet = <bool>[];
      final runde = SchatzRunde(
        klasse: 2,
        rng: math.Random(21),
        antwortMelder: gemeldet.add,
      );
      final truhen = runde.truhenZahl;

      // Alles im ersten Versuch → 100 % Quote → 3 Sterne.
      for (var i = 0; i < truhen; i++) {
        expect(runde.phase, SchatzRundenPhase.frage);
        runde.debugLoeseTruhe();
        if (i < truhen - 1) {
          runde.tick(SchatzRunde.wechselDauer);
        }
      }
      // Der letzte Wechsel führt ins Rundenende.
      runde.tick(SchatzRunde.wechselDauer);
      expect(runde.phase, SchatzRundenPhase.abgeschlossen);

      final ergebnis = runde.ergebnis!;
      expect(ergebnis.geoeffneteTruhen, truhen);
      expect(ergebnis.versuche, truhen);
      expect(ergebnis.sterne, 3, reason: '100 % Quote → 3 Sterne');
      expect(ergebnis.xp, truhen + 2, reason: '1 je Truhe + 2 Bonus');
      expect(
        gemeldet,
        everyElement(isTrue),
        reason: 'Jede richtige Antwort geht an den Lernstand',
      );
      expect(gemeldet.length, truhen);

      // Nach Rundenende steht die Zeit still.
      final dauer = runde.dauerSekunden;
      runde.tick(30);
      expect(runde.dauerSekunden, dauer);
    });

    test('Sterne bei Wiederholungen: Quote entscheidet, nie Abzug', () {
      final runde = SchatzRunde(klasse: 1, rng: math.Random(5));
      final truhen = runde.truhenZahl;
      // Jede zweite Truhe erst nach einem Fehlversuch → Quote 6/9? Wir
      // machen es konkret: 1 Fehler insgesamt bei 6 Truhen → 6/7 ≈ 0,857 → 2 Sterne.
      runde.antworten(
        runde.aufgabe!.optionen.where((o) => o != runde.aufgabe!.antwort).first,
      );
      for (var i = 0; i < truhen; i++) {
        runde.debugLoeseTruhe();
        runde.tick(SchatzRunde.wechselDauer);
      }
      expect(runde.phase, SchatzRundenPhase.abgeschlossen);
      expect(runde.ergebnis!.versuche, truhen + 1);
      expect(runde.ergebnis!.sterne, 2, reason: '6/7 ≈ 86 % → 2 Sterne');
    });
  });

  group('Anbindung an die Gerade (N10-3)', () {
    test('Antworten melden an den Lernstand und treiben die Klasse', () {
      var stand = const Lernstand(klasse: 1);
      final runde = SchatzRunde(
        klasse: stand.klasse,
        rng: math.Random(3),
        antwortMelder: (richtig) => stand = stand.erfasse(richtig),
      );
      expect(runde.klasse, 1, reason: 'Runde startet in Klasse 1');

      // Alle 6 Truhen im ersten Versuch (Klasse 1 hat 6 Truhen) – seit
      // Issue 8 steigt die Klasse erst nach 16 richtigen der letzten 20.
      while (runde.phase != SchatzRundenPhase.abgeschlossen) {
        runde.debugLoeseTruhe();
        runde.tick(SchatzRunde.wechselDauer);
      }
      expect(stand.richtigeImFenster, 6);
      expect(stand.klasse, 1);
      // 4 weitere richtige (z. B. aus den nächsten Runden) machen 10 – nach
      // der alten Regel (8 von 10) wäre das der Aufstieg gewesen.
      for (var i = 0; i < 4; i++) {
        stand = stand.erfasse(true);
      }
      expect(
        stand.klasse,
        1,
        reason: '10 richtige reichen seit Issue 8 (16 von 20) nicht mehr',
      );
      // 6 weitere richtige: 16 im 20er-Fenster → Aufstieg auf Klasse 2.
      for (var i = 0; i < Lernstand.aufstiegsSchwelle - 10; i++) {
        stand = stand.erfasse(true);
      }
      expect(
        stand.klasse,
        2,
        reason: 'Stabile Erfolge steigen die Klasse (Entscheid A)',
      );
    });

    test('Aufgaben folgen der Klasse: Klasse 4 fragt größere Räume', () {
      for (var klasse = 1; klasse <= 4; klasse++) {
        final runde = SchatzRunde(klasse: klasse, rng: math.Random(99));
        final raum = MatheGenerator.zahlenraumFuerKlasse(klasse);
        expect(runde.aufgabe!.klasse, klasse);
        expect(
          runde.aufgabe!.antwort,
          lessThanOrEqualTo(raum),
          reason: 'Klasse $klasse: Antwort im Zahlenraum $raum',
        );
        expect(
          runde.aufgabe!.optionen.length,
          MatheGenerator.anzahlOptionenFuerKlasse(klasse),
        );
      }
    });

    test('Familien der Schatzsuche: Klasse 1–2 ohne Malnehmen/Teilen', () {
      expect(MatheGenerator.rechenFamilien(1), {
        Aufgabenfamilie.add,
        Aufgabenfamilie.sub,
      });
      expect(MatheGenerator.rechenFamilien(2), {
        Aufgabenfamilie.add,
        Aufgabenfamilie.sub,
      });
      expect(
        MatheGenerator.rechenFamilien(3),
        containsAll(<Aufgabenfamilie>[
          Aufgabenfamilie.mul,
          Aufgabenfamilie.div,
          Aufgabenfamilie.sach,
        ]),
      );
    });
  });

  group('Mehrfach-Tipps zählen nicht als Fehler (Issue 86, AP2)', () {
    /// Die falschen Optionen der aktuellen Aufgabe in Reihenfolge der
    /// Kristalle.
    List<int> falscheOptionen(SchatzRunde runde) {
      final frage = runde.aufgabe!;
      return frage.optionen.where((o) => o != frage.antwort).toList();
    }

    test('Dieselbe falsche Option dreimal: einmal falsch, dann wiederholt – '
        'ein Versuch, eine Meldung', () {
      final gemeldet = <bool>[];
      final runde = SchatzRunde(
        klasse: 1,
        rng: math.Random(11),
        antwortMelder: gemeldet.add,
      );
      final falsch = falscheOptionen(runde).first;

      expect(runde.antworten(falsch), AntwortErgebnis.falsch);
      expect(runde.antworten(falsch), AntwortErgebnis.wiederholt);
      expect(runde.antworten(falsch), AntwortErgebnis.wiederholt);
      expect(
        runde.versuche,
        1,
        reason:
            'Wiederholungen zählen nicht als '
            'Versuch – die Sterne sinken nicht',
      );
      expect(gemeldet, <bool>[
        false,
      ], reason: 'Genau eine Fehlmeldung an den Lernstand');
      expect(runde.geoeffneteTruhen, 0);
      expect(
        runde.phase,
        SchatzRundenPhase.frage,
        reason: 'Dieselbe Aufgabe bleibt gestellt',
      );
      // Die richtige Antwort öffnet die Truhe weiterhin.
      expect(runde.antworten(runde.aufgabe!.antwort), AntwortErgebnis.richtig);
      expect(gemeldet, <bool>[false, true]);
      expect(runde.versuche, 2);
    });

    test('Andere falsche Option zählt erneut; Rückkehr zur ersten nicht', () {
      final gemeldet = <bool>[];
      final runde = SchatzRunde(
        klasse: 3,
        rng: math.Random(23),
        antwortMelder: gemeldet.add,
      );
      final falsche = falscheOptionen(runde);
      expect(falsche, hasLength(3), reason: 'Klasse 3 hat vier Optionen');

      expect(runde.antworten(falsche[0]), AntwortErgebnis.falsch);
      expect(runde.antworten(falsche[1]), AntwortErgebnis.falsch);
      expect(runde.antworten(falsche[0]), AntwortErgebnis.wiederholt);
      expect(runde.antworten(falsche[1]), AntwortErgebnis.wiederholt);
      expect(runde.versuche, 2);
      expect(gemeldet, <bool>[false, false]);
    });

    test('Drei verschiedene falsche Optionen (Klasse 3) senken die Stufe wie '
        'bisher – ein vierter Tipp ändert nichts mehr', () {
      final gemeldet = <bool>[];
      var stand = const Lernstand(klasse: 3);
      final runde = SchatzRunde(
        klasse: 3,
        rng: math.Random(23),
        antwortMelder: (richtig) {
          gemeldet.add(richtig);
          stand = stand.erfasse(richtig, spiel: MatheSpiel.schatzsuche);
        },
      );
      for (final falsch in falscheOptionen(runde)) {
        expect(runde.antworten(falsch), AntwortErgebnis.falsch);
      }
      expect(gemeldet, <bool>[false, false, false]);
      expect(stand.klasse, 2, reason: 'Drei echte Fehler in Folge → Abstieg');
      expect(
        stand.fehlerInFolge,
        0,
        reason:
            'Der Zähler steht nach dem '
            'Abstieg wieder auf 0',
      );

      expect(
        runde.antworten(falscheOptionen(runde).first),
        AntwortErgebnis.wiederholt,
        reason: 'Auch nach dem Abstieg zählt die gezählte Option nicht erneut',
      );
      expect(stand.klasse, 2);
      expect(runde.versuche, 3);
    });

    test('Merkliste gilt je Aufgabe: An der nächsten Truhe zählt dieselbe '
        'Zahl wieder', () {
      // Ein Generator, der an jeder Station dieselbe Aufgabe stellt.
      final gemeldet = <bool>[];
      final runde = SchatzRunde(
        klasse: 1,
        generator: const _FesteAufgabe(),
        antwortMelder: gemeldet.add,
      );
      final falsch = falscheOptionen(runde).first;

      expect(runde.antworten(falsch), AntwortErgebnis.falsch);
      runde.debugLoeseTruhe();
      runde.tick(SchatzRunde.wechselDauer);
      expect(runde.station, 1);
      expect(
        runde.antworten(falsch),
        AntwortErgebnis.falsch,
        reason: 'Neue Aufgabe → leere Merkliste (Anforderung 7)',
      );
      expect(gemeldet, <bool>[false, true, false]);
    });

    test('Abgelaufenes Zeitfenster bringt dieselbe Aufgabe erneut – die '
        'Merkliste gilt weiter', () {
      final gemeldet = <bool>[];
      final runde = SchatzRunde(
        klasse: 1,
        rng: math.Random(13),
        antwortMelder: gemeldet.add,
      );
      final falsch = falscheOptionen(runde).first;

      expect(runde.antworten(falsch), AntwortErgebnis.falsch);
      runde.tick(runde.fenster);
      expect(runde.phase, SchatzRundenPhase.frage);
      expect(
        runde.antworten(falsch),
        AntwortErgebnis.wiederholt,
        reason: 'Dieselbe Aufgabe, die Option ist schon gezählt',
      );
      expect(
        runde.versuche,
        1,
        reason: 'Nur der Fehlversuch zählt – das Zeitfenster nicht (Issue #2)',
      );
      expect(
        gemeldet,
        <bool>[false],
        reason:
            'Das Fenster meldet nichts '
            '(AP5), die Wiederholung auch nicht',
      );
    });

    test('Sterne: Wiederholte Tipps auf dieselbe Option senken die Sterne '
        'nicht', () {
      final runde = SchatzRunde(klasse: 1, rng: math.Random(5));
      final truhen = runde.truhenZahl;
      final falsch = falscheOptionen(runde).first;
      // Dreimal daneben – seit Issue 86 ein Versuch (vorher drei).
      for (var i = 0; i < 3; i++) {
        runde.antworten(falsch);
      }
      for (var i = 0; i < truhen; i++) {
        runde.debugLoeseTruhe();
        runde.tick(SchatzRunde.wechselDauer);
      }
      expect(runde.phase, SchatzRundenPhase.abgeschlossen);
      expect(runde.ergebnis!.versuche, truhen + 1);
      expect(
        runde.ergebnis!.sterne,
        2,
        reason: '6/7 ≈ 86 % → 2 Sterne (mit drei Versuchen 6/9 → 1 Stern)',
      );
    });
  });

  group('Zeitablauf ohne Antwort kostet keinen Versuch (Issue #2, AP1)', () {
    test('tick mit 100 s ohne Antwort: versuche bleibt 0, das Zeitfenster '
        'startet neu, dieselbe Aufgabe bleibt', () {
      final runde = SchatzRunde(klasse: 1, rng: math.Random(13));
      final frage = runde.aufgabe!;
      final fenster = runde.fenster;

      runde.tick(100);

      expect(runde.versuche, 0, reason: 'AK1: Nachdenken kostet keinen Versuch');
      expect(runde.phase, SchatzRundenPhase.frage);
      expect(runde.station, 0);
      expect(runde.geoeffneteTruhen, 0);
      expect(
        runde.aufgabe!.zauberspruch,
        frage.zauberspruch,
        reason: 'Dieselbe Aufgabe kommt unverändert erneut',
      );
      expect(
        runde.restZeit,
        closeTo(fenster, 0.001),
        reason: 'AK3: Das Zeitfenster ist neu gestartet (volles Fenster)',
      );
      expect(runde.dauerSekunden, closeTo(100, 0.001));
    });

    test('100 einsekündige ticks ohne Antwort: das Fenster brennt mehrfach ab '
        'und neu – versuche bleibt 0', () {
      final runde = SchatzRunde(klasse: 1, rng: math.Random(13));
      final fenster = runde.fenster;
      var erneuerungen = 0;
      var restVorher = runde.restZeit;
      for (var i = 0; i < 100; i++) {
        runde.tick(1);
        if (runde.restZeit > restVorher) erneuerungen++;
        restVorher = runde.restZeit;
        expect(
          runde.versuche,
          0,
          reason: 'Nach ${i + 1} s ohne Antwort: kein Versuch',
        );
      }
      expect(
        erneuerungen,
        inInclusiveRange(3, 4),
        reason: 'AK3: Das 26-s-Fenster startet nach jedem Ablauf neu '
            '($erneuerungen Erneuerungen in 100 s, Fenster $fenster s)',
      );
      expect(runde.restZeit, inExclusiveRange(0, fenster));
      expect(runde.phase, SchatzRundenPhase.frage);
    });

    test('Komplette Runde mit abgelaufenem Zeitfenster vor jeder Antwort: '
        'nur richtige Antworten → 3 Sterne', () {
      final gemeldet = <bool>[];
      final runde = SchatzRunde(
        klasse: 2,
        rng: math.Random(21),
        antwortMelder: gemeldet.add,
      );
      final truhen = runde.truhenZahl;

      for (var i = 0; i < truhen; i++) {
        expect(runde.phase, SchatzRundenPhase.frage);
        // Das Kind denkt zu lange: Das Fenster läuft ab (zählt nicht), ...
        runde.tick(runde.fenster);
        expect(runde.versuche, i, reason: 'Truhe $i: Zeitablauf zählt nicht');
        expect(runde.phase, SchatzRundenPhase.frage);
        // ... dann tippt es richtig.
        runde.debugLoeseTruhe();
        expect(runde.versuche, i + 1, reason: 'Truhe $i: Die richtige Antwort zählt');
        runde.tick(SchatzRunde.wechselDauer);
      }
      expect(runde.phase, SchatzRundenPhase.abgeschlossen);

      final ergebnis = runde.ergebnis!;
      expect(ergebnis.geoeffneteTruhen, truhen);
      expect(ergebnis.versuche, truhen, reason: 'Nur die richtigen Antworten');
      expect(ergebnis.sterne, 3, reason: '100 % Quote → 3 Sterne trotz Nachdenken');
      expect(ergebnis.xp, truhen + 2);
      expect(gemeldet, everyElement(isTrue));
      expect(gemeldet.length, truhen, reason: 'Der Zeitablauf meldet nichts');
    });

    test('Falsche Antworten zählen weiter als Versuch – auch nach einem '
        'abgelaufenen Zeitfenster', () {
      final runde = SchatzRunde(klasse: 1, rng: math.Random(11));
      final frage = runde.aufgabe!;
      final falsch = frage.optionen.firstWhere((o) => o != frage.antwort);

      runde.tick(runde.fenster);
      expect(runde.versuche, 0);
      expect(
        runde.antworten(falsch),
        AntwortErgebnis.falsch,
        reason: 'Eine neue falsche Option zählt nach dem Zeitablauf wie bisher',
      );
      expect(runde.versuche, 1);
      expect(
        runde.antworten(falsch),
        AntwortErgebnis.wiederholt,
        reason: 'Die Merkliste gilt über den Zeitablauf hinaus (Issue 86)',
      );
      expect(runde.versuche, 1);
      expect(runde.antworten(frage.antwort), AntwortErgebnis.richtig);
      expect(runde.versuche, 2);
      expect(runde.geoeffneteTruhen, 1);
    });
  });
}

/// Generator für Tests, der an jeder Station dieselbe Aufgabe stellt
/// („7 + 5“ mit den Optionen 10, 12, 14).
class _FesteAufgabe extends MatheGenerator {
  const _FesteAufgabe();

  @override
  MatheAufgabe erzeuge({
    int klasse = 1,
    Set<Aufgabenfamilie>? familien,
    math.Random? rng,
  }) => MatheAufgabe(
    klasse: 1,
    familie: Aufgabenfamilie.add,
    zauberspruch: '7 + 5',
    antwort: 12,
    optionen: const <int>[10, 12, 14],
  );
}
