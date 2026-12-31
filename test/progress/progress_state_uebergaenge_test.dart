import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';

import 'fortschritt_helfer.dart';

/// AP2 – Übrige ProgressState-Übergänge absichern (Audit).
///
/// Geprüft werden alle Übergänge außer `registerSolvedPuzzle` (deckt AP1 ab):
/// `erfasseMatheAntwort` (Klasse), `belohneSchatzRunde` und
/// `belohneMarktRunde` (Sticker erhalten, Münzen), `belohneDuellRunde`
/// (Liga-Aufstieg, Urkunde) sowie `copyWith` selbst. Je Übergang hält ein
/// Test mit dem voll vorbelegten [vollerStand] die Invariante fest: Nur die
/// Felder des eigenen Spiels ändern sich, der übrige Fortschritt bleibt.
/// Dazu kommen die copyWith-Vollständigkeit je Feld, ein Quell-Vertrag, der
/// das Fehler-Muster aus AP1 (direkter Konstruktor im Übergang) verhindert,
/// der Weg über den Controller und das eingebettete [Lernstand].
///
/// Die Feldliste steht einmal in [fortschrittsFelder]; die zweite Liste
/// [_einzelAenderung] ist notwendig, weil `copyWith` benannte Parameter hat
/// und sich nicht dynamisch rufen lässt – ein Test hält beide im Gleichlauf.
void main() {
  group('ProgressState – Klasse wählen: erfasseMatheAntwort', () {
    test('eine richtige Antwort ändert nur den Lernstand', () {
      final nach = vollerStand.erfasseMatheAntwort(true);

      expectErhalten(vollerStand, nach, geaendert: {'lernstand'});
      expect(nach.klasse, 3);
      expect(nach.lernstand.fenster, <bool>[true]);
      expect(nach.xp, 37);
      expect(nach.muenzen, 41);
      expect(nach.duellUrkunden, 2);
      expect(nach.schatzSticker, 2);
      expect(nach.marktSticker, 3);
    });

    test('eine falsche Antwort ändert nur den Lernstand (kein Abstieg)', () {
      final nach = vollerStand.erfasseMatheAntwort(false);

      expectErhalten(vollerStand, nach, geaendert: {'lernstand'});
      expect(nach.klasse, 3);
      expect(nach.lernstand.fenster, <bool>[false]);
    });

    test('Klassen-Aufstieg (16 von 20 richtig) ändert nur den Lernstand', () {
      final vor = vollerStand.copyWith(
        lernstand: const Lernstand(
          klasse: 3,
          fenster: <bool>[
            true, true, true, true, true,
            true, true, true, true, true,
            true, true, true, true, true,
          ],
        ),
      );

      final nach = vor.erfasseMatheAntwort(true);

      expectErhalten(vor, nach, geaendert: {'lernstand'});
      expect(nach.klasse, 4);
      expect(nach.lernstand.fenster, isEmpty);
      expect(nach.solvedPuzzles, 4);
      expect(nach.duellLiga, 2);
    });

    test('in Klasse 4 bleibt es beim Fenster, die Klasse übersteht', () {
      final vor = vollerStand.copyWith(
        lernstand: const Lernstand(klasse: 4, fenster: <bool>[true]),
      );

      final nach = vor.erfasseMatheAntwort(true);

      expectErhalten(vor, nach, geaendert: {'lernstand'});
      expect(nach.klasse, 4);
      expect(nach.lernstand.fenster, <bool>[true, true]);
    });
  });

  group('ProgressState – Sticker erhalten: belohneSchatzRunde', () {
    test('Schatzsuche-Runde ändert nur xp und schatzSticker', () {
      final nach = vollerStand.belohneSchatzRunde(xp: 8);

      expectErhalten(vollerStand, nach, geaendert: {'xp', 'schatzSticker'});
      expect(nach.xp, 45);
      expect(nach.schatzSticker, 3);
      expect(nach.marktSticker, 3);
      expect(nach.muenzen, 41);
      expect(nach.duellLiga, 2);
      expect(nach.klasse, 3);
    });

    test('am Sticker-Maximum klemmt der Sticker, der Rest bleibt', () {
      final vor = vollerStand.copyWith(
        schatzSticker: ProgressState.schatzStickerCount,
      );

      final nach = vor.belohneSchatzRunde(xp: 8);

      expectErhalten(vor, nach, geaendert: {'xp'});
      expect(nach.schatzSticker, ProgressState.schatzStickerCount);
      expect(nach.xp, 45);
      expect(nach.marktSticker, 3);
      expect(nach.muenzen, 41);
    });

    test('0 XP (Runde ohne Sterne) schaltet nur den Sticker frei', () {
      final nach = vollerStand.belohneSchatzRunde(xp: 0);

      expectErhalten(vollerStand, nach, geaendert: {'schatzSticker'});
      expect(nach.schatzSticker, 3);
      expect(nach.xp, 37);
    });
  });

  group('ProgressState – Sticker und Münzen erhalten: belohneMarktRunde', () {
    test('Mathe-Markt-Runde ändert nur xp, muenzen und marktSticker', () {
      final nach = vollerStand.belohneMarktRunde(xp: 5, muenzen: 7);

      expectErhalten(
        vollerStand,
        nach,
        geaendert: {'xp', 'muenzen', 'marktSticker'},
      );
      expect(nach.xp, 42);
      expect(nach.muenzen, 48);
      expect(nach.marktSticker, 4);
      expect(nach.schatzSticker, 2);
      expect(nach.duellSiege, 1);
      expect(nach.solvedPuzzles, 4);
      expect(nach.klasse, 3);
    });

    test(
      'am Sticker-Maximum klemmt der Sticker, XP und Münzen zahlen weiter',
      () {
        final vor = vollerStand.copyWith(
          marktSticker: ProgressState.marktStickerCount,
        );

        final nach = vor.belohneMarktRunde(xp: 5, muenzen: 7);

        expectErhalten(vor, nach, geaendert: {'xp', 'muenzen'});
        expect(nach.marktSticker, ProgressState.marktStickerCount);
        expect(nach.xp, 42);
        expect(nach.muenzen, 48);
        expect(nach.schatzSticker, 2);
        expect(nach.duellUrkunden, 2);
      },
    );
  });

  group('ProgressState – Liga-Aufstieg: belohneDuellRunde', () {
    test('Sieg ohne Aufstieg ändert nur xp und duellSiege', () {
      final nach = vollerStand.belohneDuellRunde(sieg: true);

      expectErhalten(vollerStand, nach, geaendert: {'xp', 'duellSiege'});
      expect(nach.xp, 37 + ProgressState.duellXpFuerSieg);
      expect(nach.duellSiege, 2);
      expect(nach.duellLiga, 2);
      expect(nach.duellUrkunden, 2);
      expect(nach.muenzen, 41);
      expect(nach.schatzSticker, 2);
      expect(nach.marktSticker, 3);
      expect(nach.klasse, 3);
    });

    test('dritter Sieg: Aufstieg ändert nur xp, Siege, Liga und Urkunden', () {
      final vor = vollerStand.copyWith(
        duellSiege: DuellLiga.siegeBisAufstieg - 1,
      );

      final nach = vor.belohneDuellRunde(sieg: true);

      expectErhalten(
        vor,
        nach,
        geaendert: {'xp', 'duellSiege', 'duellLiga', 'duellUrkunden'},
      );
      expect(nach.duellLigaWert, DuellLiga.gold);
      expect(nach.duellSiege, 0);
      expect(nach.duellUrkunden, 3);
      expect(nach.xp, 40);
      expect(nach.muenzen, 41);
      expect(nach.schatzSticker, 2);
      expect(nach.marktSticker, 3);
      expect(nach.solvedPuzzles, 4);
      expect(nach.klasse, 3);
    });

    test('in Gold bleiben Liga und Urkunde geklemmt, der Rest bleibt', () {
      final vor = vollerStand.copyWith(
        duellSiege: DuellLiga.siegeBisAufstieg - 1,
        duellLiga: DuellLiga.anzahl - 1,
        duellUrkunden: ProgressState.duellUrkundenCount,
      );

      final nach = vor.belohneDuellRunde(sieg: true);

      expectErhalten(vor, nach, geaendert: {'xp', 'duellSiege'});
      expect(nach.duellLiga, DuellLiga.anzahl - 1);
      expect(nach.duellUrkunden, ProgressState.duellUrkundenCount);
      expect(nach.duellSiege, 0);
      expect(nach.xp, 40);
      expect(nach.lernstand, equals(vor.lernstand));
    });

    test('Niederlage lässt alles unverändert (keine Bestrafung)', () {
      final nach = vollerStand.belohneDuellRunde(sieg: false);

      expect(nach, same(vollerStand));
      expectErhalten(vollerStand, nach, geaendert: {});
    });
  });

  group('ProgressState – copyWith-Vollständigkeit', () {
    test('copyWith ohne Argumente liefert einen gleichen Zustand', () {
      final kopie = vollerStand.copyWith();

      expect(kopie, equals(vollerStand));
      expect(kopie.hashCode, equals(vollerStand.hashCode));
      expectErhalten(vollerStand, kopie, geaendert: {});
    });

    test('jedes Feld lässt sich einzeln ändern, alle anderen bleiben', () {
      expect(
        _einzelAenderung.keys.toSet(),
        equals(fortschrittsFelder.keys.toSet()),
        reason:
            'Die copyWith-Parameter und die Feldliste des Helfers müssen '
            'dieselben Felder nennen – ein neues Feld gehört in beide.',
      );

      for (final eintrag in _einzelAenderung.entries) {
        final nach = eintrag.value(vollerStand);

        expect(
          nach,
          isNot(equals(vollerStand)),
          reason: '${eintrag.key}: copyWith muss das Feld wirklich ändern.',
        );
        expectErhalten(vollerStand, nach, geaendert: {eintrag.key});
      }
    });

    test('copyWith mit allen Feldern auf Startwerte entspricht reset', () {
      final leer = vollerStand.copyWith(
        solvedPuzzles: 0,
        xp: 0,
        schatzSticker: 0,
        marktSticker: 0,
        muenzen: ProgressState.startMuenzen,
        duellSiege: 0,
        duellLiga: 0,
        duellUrkunden: 0,
        lernstand: const Lernstand(),
      );

      expect(leer, equals(const ProgressState()));
      expect(leer, equals(vollerStand.reset()));
    });
  });

  group('reset – die benannte Ausnahme', () {
    test('reset leert bewusst alles und ist der einzige leere Übergang', () {
      final nach = vollerStand.reset();

      expect(
        verloreneFelder(vollerStand, nach, geaendert: {}),
        equals(fortschrittsFelder.keys.toList()),
      );
      expect(nach, equals(const ProgressState()));
    });
  });

  group('ProgressController – der Weg der UI', () {
    test('jede Schreib-Methode erhält den übrigen Fortschritt', () {
      final controller = ProgressController(initialState: vollerStand);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);

      void schritt(Set<String> geaendert, void Function() schreiben) {
        final vorher = controller.state;
        schreiben();
        expectErhalten(vorher, controller.state, geaendert: geaendert);
      }

      schritt({'lernstand'}, () => controller.erfasseMatheAntwort(true));
      schritt({
        'xp',
        'schatzSticker',
      }, () => controller.onSchatzRundeAbgeschlossen(xp: 6));
      schritt({
        'xp',
        'muenzen',
        'marktSticker',
      }, () => controller.onMarktRundeAbgeschlossen(xp: 4, muenzen: 3));
      schritt({
        'xp',
        'duellSiege',
      }, () => controller.onDuellRundeAbgeschlossen(sieg: true));
      schritt({
        'solvedPuzzles',
        'xp',
      }, () => controller.onPuzzleSolved());

      expect(notifications, 5);
      expect(controller.solvedPuzzles, 5);
      // 37 + 6 + 4 + 3 (Duell) + 1 Stern für das Puzzle (Issue 5).
      expect(controller.xp, 51);
      expect(controller.muenzen, 44);
      expect(controller.schatzSticker, 3);
      expect(controller.marktSticker, 4);
      expect(controller.duellLigaWert, DuellLiga.silber);
      expect(controller.duellSiege, 2);
      expect(controller.duellUrkunden, 2);
      expect(controller.klasse, 3);
      expect(controller.partsOfSticker(1), 2);
    });

    test('resetAll ist die benannte Ausnahme: alles auf Startwerte', () {
      final controller = ProgressController(initialState: vollerStand);
      addTearDown(controller.dispose);

      controller.resetAll();

      expect(controller.state, equals(const ProgressState()));
    });
  });

  group('Lernstand – eingebetteter Zustand folgt derselben Regel', () {
    const vor = Lernstand(klasse: 2, fenster: <bool>[true, false, true]);

    test('copyWith ohne Argumente liefert einen gleichen Stand', () {
      final kopie = vor.copyWith();

      expect(kopie, equals(vor));
      expect(kopie.hashCode, equals(vor.hashCode));
    });

    test('copyWith klasse lässt das Fenster unberührt und umgekehrt', () {
      final nurKlasse = vor.copyWith(klasse: 4);
      expect(nurKlasse.klasse, 4);
      expect(nurKlasse.fenster, <bool>[true, false, true]);

      final nurFenster = vor.copyWith(fenster: const <bool>[false]);
      expect(nurFenster.klasse, 2);
      expect(nurFenster.fenster, <bool>[false]);
    });

    test('erfasse gibt nie die Klasse auf: alle drei Pfade behalten sie', () {
      // Fenster noch kurz: gleitet mit, Klasse bleibt.
      final gleitend = vor.erfasse(true);
      expect(gleitend.klasse, 2);
      expect(gleitend.fenster, <bool>[true, false, true, true]);

      // Neunzehn Antworten (15 richtig), die 20. richtig: 16 von 20 →
      // Aufstieg (Issue 8), Klasse +1, Fenster leer.
      final aufstieg = vor.copyWith(
        fenster: const <bool>[
          true, true, true, true, true, false, false,
          true, true, true, true, true, true, true, false, false,
          true, true, true,
        ],
      );
      final gestiegen = aufstieg.erfasse(true);
      expect(gestiegen.klasse, 3);
      expect(gestiegen.fenster, isEmpty);

      // Neunzehn Antworten (6 richtig), die 20. falsch: 6 von 20 → kein
      // Aufstieg, Fenster voll (20), Klasse bleibt.
      final nichtGestiegen = vor
          .copyWith(
            fenster: const <bool>[
              false, false, true, false, false, true, false, false, true,
              false, false, true, false, false, true, false, false, true,
              false,
            ],
          )
          .erfasse(false);
      expect(nichtGestiegen.klasse, 2);
      expect(nichtGestiegen.fenster, hasLength(20));
    });
  });

  group('Quell-Vertrag: Übergänge bauen den Zustand nur über copyWith', () {
    /// Text des Members `ProgressState <name>(…)` bis zum nächsten Member
    /// (leere Zeile, danach Einrückung der Klasse) – der Rumpf des Übergangs.
    String rumpf(String quelltext, String name) {
      final start = quelltext.indexOf('ProgressState $name(');
      expect(
        start,
        greaterThanOrEqualTo(0),
        reason: '$name fehlt im Quelltext',
      );
      final rest = quelltext.substring(start);
      final ende = rest.indexOf('\n\n  ');
      return ende < 0 ? rest : rest.substring(0, ende);
    }

    test(
      'progress_state.dart: jeder Übergang nutzt copyWith, nie den Konstruktor',
      () {
        final quelltext = File('lib/progress/progress_state.dart')
            .readAsStringSync();

        for (final name in _uebergaenge) {
          final text = rumpf(quelltext, name);
          expect(
            text,
            contains('copyWith('),
            reason: '$name muss copyWith nutzen',
          );
          expect(
            text,
            isNot(contains('ProgressState(')),
            reason:
                '$name darf ProgressState nicht direkt konstruieren – nicht '
                'genannte Felder fielen sonst auf die Startwerte (AP1-Fehler).',
          );
        }

        // Der Konstruktor steht genau dreimal: Deklaration, reset (benannte
        // Ausnahme) und copyWith selbst – nirgends sonst im State.
        final direkteAufrufe = quelltext
            .split('\n')
            .where(
              (zeile) =>
                  RegExp(r'(?<![A-Za-z_])ProgressState\(').hasMatch(zeile) &&
                  !zeile.trimLeft().startsWith('//') &&
                  !zeile.contains("'ProgressState("),
            )
            .toList();
        expect(direkteAufrufe, hasLength(3), reason: '$direkteAufrufe');
        expect(direkteAufrufe[0].contains('const ProgressState({'), isTrue);
        expect(
          direkteAufrufe[1].contains('reset() => const ProgressState()'),
          isTrue,
        );
        expect(direkteAufrufe[2].contains(') => ProgressState('), isTrue);
      },
    );

    test('lernstand.dart: erfasse nutzt copyWith, nie den Konstruktor', () {
      final quelltext = File('lib/mathe/lernstand.dart').readAsStringSync();

      final start = quelltext.indexOf('Lernstand erfasse(');
      expect(start, greaterThanOrEqualTo(0));
      final rest = quelltext.substring(start);
      final ende = rest.indexOf('\n\n  ');
      final text = ende < 0 ? rest : rest.substring(0, ende);

      expect(text, contains('copyWith('));
      expect(text, isNot(contains('Lernstand(')));
    });
  });
}

/// Alle bewahrenden Übergänge von `ProgressState` – `reset` ist die benannte
/// Ausnahme und steht bewusst nicht dabei.
const List<String> _uebergaenge = <String>[
  'registerSolvedPuzzle',
  'erfasseMatheAntwort',
  'belohneSchatzRunde',
  'belohneMarktRunde',
  'belohneDuellRunde',
];

/// Setzt genau ein Feld von [vollerStand] auf einen anderen Wert – je Feld
/// der Aufruf von `copyWith` mit nur diesem Parameter. Wird ein Feld zu
/// `ProgressState` hinzugefügt, gehört hier ein Eintrag dazu (ein Test
/// vergleicht die Namen mit [fortschrittsFelder]).
final Map<String, ProgressState Function(ProgressState)> _einzelAenderung =
    <String, ProgressState Function(ProgressState)>{
      'solvedPuzzles': (s) => s.copyWith(solvedPuzzles: 7),
      'xp': (s) => s.copyWith(xp: 99),
      'schatzSticker': (s) => s.copyWith(schatzSticker: 4),
      'marktSticker': (s) => s.copyWith(marktSticker: 1),
      'muenzen': (s) => s.copyWith(muenzen: 5),
      'duellSiege': (s) => s.copyWith(duellSiege: 0),
      'duellLiga': (s) => s.copyWith(duellLiga: 3),
      'duellUrkunden': (s) => s.copyWith(duellUrkunden: 0),
      'lernstand': (s) => s.copyWith(
        lernstand: const Lernstand(klasse: 1, fenster: <bool>[true, false]),
      ),
    };
