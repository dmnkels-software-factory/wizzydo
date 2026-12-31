import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/games/duell/runde.dart';
import 'package:lernolino/mathe/aufgabe.dart';
import 'package:lernolino/mathe/generator.dart';

/// Deterministischer Zufallsgenerator für Tests: `nextDouble` liefert
/// [doubleWert] (steuert, ob der Drache trifft), `nextInt` immer das
/// Minimum – der gemeinsame Generator erzeugt damit reproducible Aufgaben.
class _KonstanterRng implements math.Random {
  _KonstanterRng(this.doubleWert);

  final double doubleWert;

  @override
  double nextDouble() => doubleWert;

  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => doubleWert < 0.5;
}

/// Generator-Doppel: liefert die Aufgaben der [folge] nacheinander, die
/// letzte immer wieder – macht das Neu-Ziehen der nächsten Aufgabe
/// prüfbar (unabhängig vom Zufall).
class _FolgeGenerator extends MatheGenerator {
  _FolgeGenerator(this.folge);

  final List<MatheAufgabe> folge;
  int abrufe = 0;

  @override
  MatheAufgabe erzeuge({
    int klasse = 1,
    Set<Aufgabenfamilie>? familien,
    math.Random? rng,
  }) {
    final index = math.min(abrufe, folge.length - 1);
    abrufe++;
    return folge[index];
  }
}

final _aufgabeA = MatheAufgabe(
  klasse: 1,
  familie: Aufgabenfamilie.add,
  zauberspruch: '5 + 5',
  antwort: 10,
  optionen: <int>[10, 9, 11],
);
final _aufgabeB = MatheAufgabe(
  klasse: 1,
  familie: Aufgabenfamilie.sub,
  zauberspruch: '12 − 3',
  antwort: 9,
  optionen: <int>[9, 8, 10],
);
final _aufgabeC = MatheAufgabe(
  klasse: 1,
  familie: Aufgabenfamilie.sub,
  zauberspruch: '7 − 2',
  antwort: 5,
  optionen: <int>[5, 4, 6],
);

/// Geseedeter Zufallsgenerator: Die Aufgaben (nur `nextInt`, siehe
/// `MatheGenerator`) hängen allein vom [seed] ab, der Treffer-Wurf des
/// Drachen (`nextDouble`) vom festen [treffer]-Wert. Zwei Duells mit gleichem
/// [seed] stellen also dieselben Aufgaben – unabhängig davon, ob der Drache
/// trifft (`treffer` unter der Trefferquote) oder daneben murmelt.
class _SeedRng implements math.Random {
  _SeedRng(this.seed, {required this.treffer}) : _inner = math.Random(seed);

  final int seed;
  final double treffer;
  final math.Random _inner;

  @override
  double nextDouble() => treffer;

  @override
  int nextInt(int max) => _inner.nextInt(max);

  @override
  bool nextBool() => _inner.nextBool();
}

void main() {
  /// Funkis Bedenkzeit in Klasse 1, Holz-Liga – über die Formel abgelesen
  /// statt fest eingeschrieben (Issue 9 AP1: `max(8 s, [12, 12, 14, 18]
  /// [Stufe − 1] − Liga)`, hier 12 s; vorher 8 s). Die Ablauf-Tests ticken
  /// bis „kurz vor“ bzw. „genau“ diesen Zeitpunkt.
  final funkiZeit = DuellRunde.drachenVerzoegerung(klasse: 1, ligaIndex: 0);

  group('Formeln (Entwurf Abschnitt 4)', () {
    test(
        'Drachen-Verzögerung: max(8 s, [12, 12, 14, 18] je Stufe − LigaIndex)',
        () {
      expect(
        DuellRunde.drachenVerzoegerung(klasse: 1, ligaIndex: 0),
        12.0,
        reason: 'Klasse 1 in der Holz-Liga',
      );
      expect(DuellRunde.drachenVerzoegerung(klasse: 2, ligaIndex: 1), 11.0);
      expect(DuellRunde.drachenVerzoegerung(klasse: 3, ligaIndex: 2), 12.0);
      expect(
        DuellRunde.drachenVerzoegerung(klasse: 4, ligaIndex: 3),
        15.0,
        reason: 'Klasse 4 in der Gold-Liga denkt am längsten',
      );
      // Nie unter 8 s; mit der Klasse nie kürzer, mit der Liga nie länger.
      for (var klasse = 1; klasse <= 4; klasse++) {
        for (var liga = 0; liga < 4; liga++) {
          final wert = DuellRunde.drachenVerzoegerung(
            klasse: klasse,
            ligaIndex: liga,
          );
          expect(wert, greaterThanOrEqualTo(8.0));
          if (klasse > 1) {
            expect(
              wert,
              greaterThanOrEqualTo(
                DuellRunde.drachenVerzoegerung(
                  klasse: klasse - 1,
                  ligaIndex: liga,
                ),
              ),
              reason: 'Mit der Klasse nie kürzer (Klasse $klasse, Liga $liga)',
            );
          }
          if (liga > 0) {
            expect(
              wert,
              lessThanOrEqualTo(
                DuellRunde.drachenVerzoegerung(
                  klasse: klasse,
                  ligaIndex: liga - 1,
                ),
              ),
            );
          }
        }
      }
    });

    test('Drachen-Trefferquote steigt mit der Liga', () {
      expect(DuellRunde.drachenTrefferQuote(0), moreOrLessEquals(0.35));
      expect(DuellRunde.drachenTrefferQuote(1), moreOrLessEquals(0.5));
      expect(DuellRunde.drachenTrefferQuote(2), moreOrLessEquals(0.65));
      expect(DuellRunde.drachenTrefferQuote(3), moreOrLessEquals(0.8));
      for (var liga = 1; liga < 4; liga++) {
        expect(
          DuellRunde.drachenTrefferQuote(liga),
          greaterThan(DuellRunde.drachenTrefferQuote(liga - 1)),
        );
      }
    });

    test('Streak-Multiplikator: ×1, ×2 ab 3, ×3 ab 5 (in Folge)', () {
      expect(DuellRunde.streakMultiplikator(0), 1);
      expect(DuellRunde.streakMultiplikator(2), 1);
      expect(DuellRunde.streakMultiplikator(3), 2);
      expect(DuellRunde.streakMultiplikator(4), 2);
      expect(DuellRunde.streakMultiplikator(5), 3);
      expect(DuellRunde.streakMultiplikator(9), 3);
    });

    test('Punkte: 10 Basis × Multiplikator der aktuellen Serie', () {
      final duell = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.99),
      );
      // Fünf richtige in Folge (Sieg): 10 + 10 + 20 + 20 + 30 = 90 – die
      // Serie zählt Multiplikatoren ×1/×2/×3 (Stufen 3 und 5).
      final erwartet = <int>[10, 20, 40, 60, 90];
      for (var i = 0; i < 5; i++) {
        duell.debugAntworteRichtig();
        expect(duell.punkte, erwartet[i], reason: 'nach Treffer ${i + 1}');
        expect(duell.serie, i + 1);
        duell.tick(DuellRunde.erfolgDauer);
      }
      expect(duell.phase, DuellPhase.abgeschlossen, reason: '5 Sterne = Sieg');
      expect(duell.ergebnis!.punkte, 90);
    });
  });

  group('Duell-Ablauf', () {
    test('Start: Frage aus dem gemeinsamen Generator, Level 1, Klasse 1', () {
      final duell = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.99),
      );
      expect(duell.phase, DuellPhase.frage);
      expect(duell.level, 1);
      expect(duell.aufgabe, isNotNull);
      expect(
        duell.aufgabe!.klasse,
        1,
        reason: 'Start bei Klasse 1 (Entscheid A)',
      );
      expect(
        duell.aufgabe!.optionen,
        hasLength(3),
        reason: 'Klasse 1–2 zeigt 3 Antwort-Optionen',
      );
      expect(duell.aufgabe!.optionen, contains(duell.aufgabe!.antwort));
      expect(duell.kindSterne, 0);
      expect(duell.dracheSterne, 0);
      expect(duell.liga, DuellLiga.holz);
    });

    test('Richtig: Stern fürs Kind, Level steigt, Aufgabe wechselt', () {
      final duell = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.99),
      );
      duell.debugAntworteRichtig();
      expect(duell.kindSterne, 1);
      expect(duell.phase, DuellPhase.erfolg);
      duell.tick(DuellRunde.erfolgDauer);
      expect(duell.phase, DuellPhase.frage);
      expect(duell.level, 2, reason: 'Das Level steigt im Verlauf');
      expect(duell.richtige, 1);
      expect(duell.versuche, 1);
    });

    test('Nächste Aufgabe: eine sofort wiederholte Ziehung wird verworfen', () {
      // Der Generator zieht zuerst noch einmal die vorige Aufgabe („5 + 5“)
      // – erst der dritte Abruf liefert eine andere.
      final generator = _FolgeGenerator([
        _aufgabeA,
        _aufgabeA,
        _aufgabeB,
        _aufgabeC,
      ]);
      final duell = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        generator: generator,
        rng: _KonstanterRng(0.99),
      );
      expect(duell.aufgabe!.zauberspruch, '5 + 5');
      expect(generator.abrufe, 1);

      // Nach einer falschen Antwort (Funki holt den Stern) steht eine neue
      // Aufgabe – nie dieselbe noch einmal.
      final falsch = duell.aufgabe!.optionen.firstWhere(
        (o) => o != duell.aufgabe!.antwort,
      );
      duell.antworten(falsch);
      duell.tick(DuellRunde.erfolgDauer);
      expect(duell.phase, DuellPhase.frage);
      expect(
        duell.aufgabe!.zauberspruch,
        '12 − 3',
        reason: 'Die wiederholte Ziehung wird durch eine andere ersetzt',
      );
      expect(generator.abrufe, 3, reason: 'Zwei gleiche, dann die andere');
      expect(
        duell.level,
        2,
        reason: 'Das Level zählt Aufgaben, nicht Ziehungen',
      );

      // Auch nach einer richtigen Antwort kommt eine andere Aufgabe.
      duell.debugAntworteRichtig();
      duell.tick(DuellRunde.erfolgDauer);
      expect(
        duell.aufgabe!.zauberspruch,
        '7 − 2',
        reason: 'Nach dem Treffer steht die nächste (vierte) Ziehung',
      );
      expect(generator.abrufe, 4);
      expect(duell.level, 3);
    });

    test('Nächste Aufgabe: liefert der Generator nur die vorige, endet das '
        'Neu-Ziehen trotzdem', () {
      final generator = _FolgeGenerator([_aufgabeA]);
      final duell = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        generator: generator,
        rng: _KonstanterRng(0.99),
      );
      duell.debugAntworteRichtig();
      duell.tick(DuellRunde.erfolgDauer);
      expect(duell.phase, DuellPhase.frage, reason: 'Das Duell läuft weiter');
      expect(duell.level, 2);
      expect(
        generator.abrufe,
        1 + DuellRunde.ziehungenJeAufgabe,
        reason: 'Begrenzt: die vorige Aufgabe wird übernommen',
      );
      expect(duell.aufgabe!.zauberspruch, '5 + 5');
      expect(
        duell.dracheRest,
        DuellRunde.drachenVerzoegerung(klasse: 1, ligaIndex: 0),
      );
    });

    test('AP3: Falsche Antwort kostet die Aufgabe – Funki holt den Stern', () {
      final gemeldet = <bool>[];
      final duell = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.99), // Funki murmelt immer daneben
        antwortMelder: gemeldet.add,
      );
      duell.debugAntworteRichtig();
      duell.tick(DuellRunde.erfolgDauer);
      // Serie aufbauen …
      duell.debugAntworteRichtig();
      duell.tick(DuellRunde.erfolgDauer);
      expect(duell.serie, 2);

      final frage = duell.aufgabe!;
      final falsch = frage.optionen.firstWhere((o) => o != frage.antwort);
      final ergebnis = duell.antworten(falsch);
      expect(ergebnis, DuellAntwortErgebnis.falsch);
      expect(
        duell.phase,
        DuellPhase.drache,
        reason: 'Die Aufgabe ist sofort an Funki gegangen',
      );
      expect(duell.dracheSterne, 1, reason: 'Der Stern geht an den Drachen');
      expect(duell.kindSterne, 2, reason: 'Kein Stern fürs Kind');
      expect(duell.punkte, 20, reason: 'Kein Punktabzug');
      expect(duell.serie, 0, reason: 'Nur die Serie beginnt von vorn');
      expect(
        duell.dracheWahl,
        frage.antwort,
        reason: 'Funki zeigt die richtige Antwort („Ich hab’s! N“)',
      );
      expect(duell.dracheHatGetippt, isTrue);
      expect(
        duell.erfolgsRest,
        DuellRunde.erfolgDauer,
        reason: 'Die Verlust-Animation läuft (wie nach Funkis Treffer)',
      );
      expect(gemeldet, <bool>[
        true,
        true,
        false,
      ], reason: 'Die falsche Antwort geht an den Lernstand');

      // Kein neuer Versuch an derselben Aufgabe: Tipps während der
      // Verlust-Animation zählen nicht.
      expect(duell.antworten(frage.antwort), DuellAntwortErgebnis.falsch);
      expect(duell.kindSterne, 2, reason: 'Der richtige Tipp wirkt nicht');
      expect(duell.versuche, 3, reason: 'Gesperrte Tipps sind kein Versuch');
      expect(duell.phase, DuellPhase.drache);

      duell.tick(DuellRunde.erfolgDauer);
      expect(
        duell.phase,
        DuellPhase.frage,
        reason: 'Danach die nächste Aufgabe',
      );
      expect(
        duell.level,
        4,
        reason: 'Drei gelöste Aufgaben, die vierte ist neu',
      );
      expect(duell.dracheWahl, isNull);
    });

    test('AP3: Falsche Antwort führt in denselben Zustand wie der Time-out', () {
      // Zwei Duells mit denselben Aufgaben (gleicher Seed): Das eine verliert
      // die erste Aufgabe durch Funkis Treffer nach Time-out, das andere durch
      // eine falsche Antwort des Kindes.
      final perZeit = DuellRunde(
        klasse: 2,
        ligaIndex: 1,
        rng: _SeedRng(7, treffer: 0.0), // Funki trifft immer
      );
      final perFehler = DuellRunde(
        klasse: 2,
        ligaIndex: 1,
        rng: _SeedRng(7, treffer: 0.99), // Funki murmelt immer daneben
      );
      expect(
        perFehler.aufgabe!.zauberspruch,
        perZeit.aufgabe!.zauberspruch,
        reason: 'Voraussetzung: dieselbe Aufgabe in beiden Duells',
      );

      perZeit.tick(DuellRunde.drachenVerzoegerung(klasse: 2, ligaIndex: 1));
      expect(
        perZeit.phase,
        DuellPhase.drache,
        reason: 'Time-out: Funki trifft',
      );

      final frage = perFehler.aufgabe!;
      perFehler.antworten(frage.optionen.firstWhere((o) => o != frage.antwort));

      void erwarteGleichenStand(String wo) {
        expect(perFehler.phase, perZeit.phase, reason: '$wo: Phase');
        expect(
          perFehler.kindSterne,
          perZeit.kindSterne,
          reason: '$wo: Sterne Kind',
        );
        expect(
          perFehler.dracheSterne,
          perZeit.dracheSterne,
          reason: '$wo: Sterne Funki',
        );
        expect(
          perFehler.dracheWahl,
          perZeit.dracheWahl,
          reason: '$wo: Funkis Antwort',
        );
        expect(
          perFehler.dracheHatGetippt,
          perZeit.dracheHatGetippt,
          reason: '$wo: Funki hat getippt',
        );
        expect(
          perFehler.erfolgsRest,
          perZeit.erfolgsRest,
          reason: '$wo: Dauer der Verlust-Animation',
        );
        expect(perFehler.punkte, perZeit.punkte, reason: '$wo: Punkte');
        expect(perFehler.serie, perZeit.serie, reason: '$wo: Serie');
        expect(perFehler.level, perZeit.level, reason: '$wo: Level');
        expect(
          perFehler.aufgabe!.zauberspruch,
          perZeit.aufgabe!.zauberspruch,
          reason: '$wo: Aufgabe',
        );
      }

      erwarteGleichenStand('Verlust');
      perZeit.tick(0.7);
      perFehler.tick(0.7);
      erwarteGleichenStand('Mitte der Verlust-Animation');

      // Und der weitere Verlauf: nächste Aufgabe, Duell läuft weiter.
      perZeit.tick(DuellRunde.erfolgDauer);
      perFehler.tick(DuellRunde.erfolgDauer);
      expect(perZeit.phase, DuellPhase.frage);
      expect(perFehler.phase, DuellPhase.frage);
      expect(perFehler.level, perZeit.level);
      expect(
        perFehler.aufgabe!.zauberspruch,
        perZeit.aufgabe!.zauberspruch,
        reason: 'Dieselbe nächste Aufgabe',
      );
    });

    test(
      'AP3: Falsche Antwort nach Funkis Murmeln kostet ebenfalls die Aufgabe',
      () {
        final duell = DuellRunde(
          klasse: 1,
          ligaIndex: 0,
          rng: _KonstanterRng(0.99), // Funki murmelt immer daneben
        );
        final frage = duell.aufgabe!;
        duell.tick(8.0);
        expect(
          duell.phase,
          DuellPhase.frage,
          reason: 'Funki hat daneben getippt',
        );

        final ergebnis = duell.antworten(
          frage.optionen.firstWhere((o) => o != frage.antwort),
        );
        expect(ergebnis, DuellAntwortErgebnis.falsch);
        expect(duell.phase, DuellPhase.drache);
        expect(
          duell.dracheSterne,
          1,
          reason: 'Auch jetzt holt Funki den Stern',
        );
        expect(
          duell.dracheWahl,
          frage.antwort,
          reason: 'Funki korrigiert sich: „Ich hab’s! N“',
        );
        expect(duell.kindSterne, 0);
      },
    );

    test('AP3: Alle Knöpfe durchtippen (richtiger zuletzt) gewinnt nie', () {
      for (var seed = 0; seed < 40; seed++) {
        final duell = DuellRunde(
          klasse: 1 + seed % 4,
          ligaIndex: seed % 4,
          rng: _SeedRng(seed, treffer: 0.99),
        );
        var aufgaben = 0;
        while (duell.phase != DuellPhase.abgeschlossen) {
          while (duell.phase != DuellPhase.frage &&
              duell.phase != DuellPhase.abgeschlossen) {
            duell.tick(DuellRunde.erfolgDauer);
          }
          if (duell.phase == DuellPhase.abgeschlossen) break;
          final frage = duell.aufgabe!;
          // Reihenfolge wie ein ratendes Kind: die richtige Antwort ganz zum
          // Schluss – davor sind alle Knöpfe falsch.
          final reihenfolge = frage.optionen.toList()
            ..sort((a, b) {
              if (a == frage.antwort) return 1;
              if (b == frage.antwort) return -1;
              return a.compareTo(b);
            });
          expect(reihenfolge.last, frage.antwort);
          for (final wahl in reihenfolge) {
            duell.antworten(wahl);
          }
          aufgaben++;
          if (aufgaben > 12) fail('Das Duell endet nicht (Seed $seed)');
        }
        expect(
          duell.ergebnis!.sieg,
          isFalse,
          reason: 'Seed $seed: Durchtippen gewinnt das Duell nicht',
        );
        expect(duell.ergebnis!.kindSterne, 0, reason: 'Seed $seed: kein Stern');
        expect(duell.ergebnis!.dracheSterne, DuellRunde.punkteZiel);
        expect(
          duell.richtige,
          0,
          reason: 'Seed $seed: kein Treffer durch Raten',
        );
      }
    });

    test(
      'AP3: Raten gewinnt nicht sicher – geratene Duelle gehen meist verloren',
      () {
        final rng = math.Random(20261209);
        const duelle = 300;
        var siege = 0;
        var aufgabenGesamt = 0;
        for (var i = 0; i < duelle; i++) {
          final duell = DuellRunde(
            klasse: 1 + i % 4,
            ligaIndex: i % 4,
            rng: rng,
          );
          var schutz = 0;
          while (duell.phase != DuellPhase.abgeschlossen) {
            while (duell.phase != DuellPhase.frage &&
                duell.phase != DuellPhase.abgeschlossen) {
              duell.tick(DuellRunde.erfolgDauer);
            }
            if (duell.phase == DuellPhase.abgeschlossen) break;
            // Ein ratendes Kind tippt alle Knöpfe in zufälliger Reihenfolge:
            // Der erste Tipp entscheidet die Aufgabe.
            final reihenfolge = duell.aufgabe!.optionen.toList()..shuffle(rng);
            for (final wahl in reihenfolge) {
              duell.antworten(wahl);
            }
            aufgabenGesamt++;
            if (++schutz > 12) fail('Das Duell $i endet nicht');
          }
          if (duell.ergebnis!.sieg) siege++;
        }
        // Ohne Rechnen entscheidet der Zufall: In Klasse 1–2 (drei Antworten)
        // gewinnt Raten rechnerisch etwa 15 % der Duelle, in Klasse 3–4 (vier
        // Antworten) etwa 5 % – vorher waren es 100 %.
        expect(
          siege / duelle,
          lessThan(0.25),
          reason:
              '$siege von $duelle geratenen Duellen gewonnen '
              '($aufgabenGesamt Aufgaben)',
        );
      },
    );

    test('Sieg: wer zuerst 5 Sterne hat – Ergebnis mit XP 3', () {
      final gemeldet = <bool>[];
      final duell = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.99),
        antwortMelder: gemeldet.add,
      );
      for (var i = 0; i < 4; i++) {
        duell.debugAntworteRichtig();
        duell.tick(DuellRunde.erfolgDauer);
      }
      expect(duell.kindSterne, 4);
      expect(duell.phase, DuellPhase.frage, reason: 'Noch nicht vorbei');

      duell.debugAntworteRichtig();
      expect(duell.phase, DuellPhase.erfolg, reason: 'Kurz feiern');
      duell.tick(DuellRunde.erfolgDauer);
      expect(duell.phase, DuellPhase.abgeschlossen);
      final ergebnis = duell.ergebnis!;
      expect(ergebnis.sieg, isTrue);
      expect(ergebnis.kindSterne, 5);
      expect(ergebnis.dracheSterne, 0);
      expect(ergebnis.xp, 3, reason: 'Duell 3 je Sieg (Entwurf Abschnitt 3)');
      expect(ergebnis.level, 5);
      expect(ergebnis.besteSerie, 5);
      expect(ergebnis.versuche, 5);
      // Antworten wurden an den gemeinsamen Lernstand gemeldet.
      expect(gemeldet, everyElement(isTrue));
      expect(gemeldet, hasLength(5));
    });

    test('Drache trifft nach der Verzögerung und holt den Stern', () {
      final duell = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.1), // immer unter der Trefferquote
      );
      final frage = duell.aufgabe!;
      expect(
        duell.dracheRest,
        DuellRunde.drachenVerzoegerung(klasse: 1, ligaIndex: 0),
      );

      // Eine Sekunde vor dem Tippen des Drachen: noch nichts passiert.
      duell.tick(funkiZeit - 1.0);
      expect(duell.dracheWahl, isNull);
      expect(duell.phase, DuellPhase.frage);

      duell.tick(1.0);
      expect(duell.dracheWahl, frage.antwort, reason: 'Der Drache trifft');
      expect(duell.dracheSterne, 1);
      expect(duell.kindSterne, 0, reason: 'Der Stern geht an den Drachen');
      expect(duell.phase, DuellPhase.drache);

      duell.tick(DuellRunde.erfolgDauer);
      expect(duell.phase, DuellPhase.frage);
      expect(duell.level, 2, reason: 'Nächste Aufgabe');
      expect(duell.dracheWahl, isNull);
    });

    test('Drage murmelt falsch: Frage bleibt offen, Kind darf tippen', () {
      final duell = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.99), // immer über der Trefferquote
      );
      final frage = duell.aufgabe!;
      duell.tick(funkiZeit);
      expect(duell.dracheWahl, isNotNull);
      expect(
        duell.dracheWahl,
        isNot(frage.antwort),
        reason: 'Der Drache liegt daneben',
      );
      expect(duell.dracheSterne, 0);
      expect(duell.phase, DuellPhase.frage, reason: 'Das Kind rechnet weiter');

      // Das Kind kann danach in Ruhe richtig antworten.
      duell.debugAntworteRichtig();
      expect(duell.kindSterne, 1);
    });

    test('Der Drache tippt je Aufgabe nur einmal', () {
      final duell = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.99),
      );
      duell.tick(funkiZeit);
      final wahl = duell.dracheWahl;
      duell.tick(5.0);
      expect(
        duell.dracheWahl,
        wahl,
        reason: 'Kein zweiter Versuch des Drachen',
      );
    });

    test('Niederlage gegen den Drachen: freundliches Ergebnis ohne XP', () {
      final duell = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.1), // Drache trifft immer
      );
      for (var i = 0; i < 4; i++) {
        duell.tick(funkiZeit);
        duell.tick(DuellRunde.erfolgDauer);
      }
      expect(duell.dracheSterne, 4);
      duell.tick(funkiZeit);
      expect(duell.phase, DuellPhase.drache);
      duell.tick(DuellRunde.erfolgDauer);
      expect(duell.phase, DuellPhase.abgeschlossen);
      final ergebnis = duell.ergebnis!;
      expect(ergebnis.sieg, isFalse);
      expect(ergebnis.dracheSterne, 5);
      expect(ergebnis.xp, 0, reason: 'Keine Strafe, aber auch kein Sieg-XP');
      expect(ergebnis.kindSterne, 0);
    });

    test('Klasse 4: vier Optionen und Aufgaben der Geraden', () {
      final duell = DuellRunde(klasse: 4, ligaIndex: 3, rng: math.Random(7));
      expect(duell.aufgabe!.klasse, 4);
      expect(
        duell.aufgabe!.optionen,
        hasLength(4),
        reason: 'Klasse 3–4 zeigt 4 Antwort-Optionen',
      );
      expect(
        MatheGenerator.zahlenraumFuerKlasse(4),
        1000000,
        reason: 'Zahlenraum 1.000.000 laut Gerade',
      );
      expect(
        duell.dracheRest,
        DuellRunde.drachenVerzoegerung(klasse: 4, ligaIndex: 3),
      );
    });

    test('Aufgaben kommen aus den Rechen-Familien der Klasse', () {
      final duell = DuellRunde(klasse: 3, ligaIndex: 0, rng: math.Random(3));
      final erlaubt = MatheGenerator.rechenFamilien(3);
      final familien = <Aufgabenfamilie>{};
      for (var i = 0; i < 40; i++) {
        expect(
          erlaubt,
          contains(duell.aufgabe!.familie),
          reason: 'Familie ${duell.aufgabe!.familie} gehört zur Geraden',
        );
        familien.add(duell.aufgabe!.familie);
        duell.debugAntworteRichtig();
        duell.tick(DuellRunde.erfolgDauer);
      }
      expect(
        familien.length,
        greaterThanOrEqualTo(2),
        reason: 'Der gemeinsame Generator beliefert das Duell (N12-2)',
      );
    });
  });

  group('AP7: Mindestwartezeit nach Rückkehr', () {
    test('hebt eine kurze Restzeit auf mindestens die geforderte Dauer an', () {
      final duell = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.1),
      );
      // Halbsekunde vor Funkis Tippen.
      duell.tick(funkiZeit - 0.5);
      expect(duell.dracheRest, moreOrLessEquals(0.5));

      duell.sichereMindestWartezeit(2.0);
      expect(duell.dracheRest, moreOrLessEquals(2.0));

      // Vor 2 s tippt der Drache nicht …
      duell.tick(1.9);
      expect(duell.dracheWahl, isNull);
      expect(duell.phase, DuellPhase.frage);

      // … erst ab 2 s.
      duell.tick(0.2);
      expect(duell.dracheWahl, duell.aufgabe!.antwort);
      expect(duell.phase, DuellPhase.drache);
    });

    test('verkürzt eine längere Restzeit nicht', () {
      final duell = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.1),
      );
      duell.tick(1.0);
      expect(duell.dracheRest, moreOrLessEquals(funkiZeit - 1.0));

      duell.sichereMindestWartezeit(2.0);
      expect(
        duell.dracheRest,
        moreOrLessEquals(funkiZeit - 1.0),
        reason: '${funkiZeit - 1.0} s Restzeit bleibt erhalten '
            '(wird nicht auf 2 s gekürzt)',
      );
    });

    test('wirkt nicht nach Funkis Murmeln, beim Feiern oder am Rundenende', () {
      // 1) Funki hat bereits daneben gemurmelt.
      final gemurmelt = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.99),
      );
      gemurmelt.tick(funkiZeit);
      expect(gemurmelt.dracheHatGetippt, isTrue);
      final restGemurmelt = gemurmelt.dracheRest;
      gemurmelt.sichereMindestWartezeit(2.0);
      expect(gemurmelt.dracheRest, restGemurmelt);

      // 2) Phase erfolg (Feiern).
      final erfolg = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.1),
      );
      erfolg.tick(funkiZeit - 0.5);
      erfolg.debugAntworteRichtig();
      expect(erfolg.phase, DuellPhase.erfolg);
      final restErfolg = erfolg.dracheRest;
      erfolg.sichereMindestWartezeit(2.0);
      expect(erfolg.dracheRest, restErfolg);

      // 3) Phase drache (Verlust-Darstellung).
      final drache = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.1),
      );
      drache.tick(funkiZeit);
      expect(drache.phase, DuellPhase.drache);
      final restDrache = drache.dracheRest;
      drache.sichereMindestWartezeit(2.0);
      expect(drache.dracheRest, restDrache);

      // 4) Phase abgeschlossen + nicht-positive Eingaben.
      final ende = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.99),
      );
      for (var i = 0; i < 5; i++) {
        ende.debugAntworteRichtig();
        ende.tick(DuellRunde.erfolgDauer);
      }
      expect(ende.phase, DuellPhase.abgeschlossen);
      final restEnde = ende.dracheRest;
      ende.sichereMindestWartezeit(2.0);
      expect(ende.dracheRest, restEnde);

      final neutral = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _KonstanterRng(0.1),
      );
      // Zwei Zehntel vor Funkis Tippen.
      neutral.tick(funkiZeit - 0.2);
      neutral.sichereMindestWartezeit(0);
      neutral.sichereMindestWartezeit(-1);
      expect(neutral.dracheRest, moreOrLessEquals(0.2));
    });
  });

  group('Liga (N12-3)', () {
    test('Namen und Reihenfolge Holz → Gold', () {
      expect(DuellLiga.values.map((l) => l.anzeigeName).toList(), <String>[
        'Holz-Liga',
        'Bronze-Liga',
        'Silber-Liga',
        'Gold-Liga',
      ]);
      expect(DuellLiga.holz.index, 0);
      expect(DuellLiga.gold.index, 3);
      expect(DuellLiga.fuerIndex(2), DuellLiga.silber);
      expect(DuellLiga.anzahl, 4);
      expect(DuellLiga.siegeBisAufstieg, 3);
    });
  });
}
