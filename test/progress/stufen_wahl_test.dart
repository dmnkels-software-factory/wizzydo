import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/progress/progress_store.dart';

/// Eltern wählen die Stufe 1 bis 4 (Issue #8 AP2): `waehleStufe(int)` setzt
/// die Klasse, leert das Antwortfenster, setzt `fehlerInFolge` auf 0 und
/// speichert über den bestehenden Weg – und die Wahl überlebt den Neustart
/// in der SQLite-Ablage. Die Aufstiegs- und Abstiegsregel (16 von 20, drei
/// Fehler in Folge) bleiben, wie sie sind; nach der Wahl beginnt das Kind in
/// der gewählten Klasse mit einem sauberen Blatt.
void main() {
  group('ProgressState.waehleStufe', () {
    const voll = ProgressState(
      solvedPuzzles: 4,
      xp: 9,
      schatzSticker: 2,
      marktSticker: 1,
      muenzen: 30,
      duellSiege: 1,
      duellLiga: 2,
      duellUrkunden: 2,
      lernstand: Lernstand(
        klasse: 2,
        fenster: <bool>[true, true, false, false],
        fehlerInFolge: 2,
        letztesSpiel: MatheSpiel.duell,
      ),
    );

    test('Setzt die Klasse, leert das Fenster, fehlerInFolge 0 – alles '
        'andere bleibt', () {
      final nach = voll.waehleStufe(3);
      expect(nach.klasse, 3);
      expect(nach.lernstand.fenster, isEmpty);
      expect(nach.lernstand.fehlerInFolge, 0);
      expect(nach.lernstand.letztesSpiel, MatheSpiel.duell);
      expect(nach.lernstand.rechenStart, RechenStart.grundschule);
      expect(nach.solvedPuzzles, 4);
      expect(nach.xp, 9);
      expect(nach.schatzSticker, 2);
      expect(nach.marktSticker, 1);
      expect(nach.muenzen, 30);
      expect(nach.duellSiege, 1);
      expect(nach.duellLiga, 2);
      expect(nach.duellUrkunden, 2);
      expect(voll.klasse, 2, reason: 'Der alte Stand bleibt unverändert');
      expect(voll.lernstand.fehlerInFolge, 2);
    });

    test('Stufe n ist Klasse n, 1 bis 4; aus der Einstiegsstufe heraus geht '
        'es in die gewählte Klasse', () {
      const vorschule = ProgressState(
        lernstand: Lernstand(klasse: Lernstand.einstiegsStufe),
      );
      for (var stufe = Lernstand.startStufe; stufe <= Lernstand.maxKlasse;
          stufe++) {
        expect(vorschule.waehleStufe(stufe).klasse, stufe);
      }
      expect(vorschule.waehleStufe(4).lernstand.istAmMaximum, isTrue);
    });

    test('Dieselbe Klasse mit vollem Fenster: Das Fenster wird geleert, die '
        'Klasse bleibt – ein sauberes Blatt', () {
      const kind = ProgressState(
        lernstand: Lernstand(
          klasse: 2,
          fenster: <bool>[true, true, true, true, true, true, true, true, true,
              true, true, true, true, true, true],
        ),
      );
      final nach = kind.waehleStufe(2);
      expect(nach.klasse, 2);
      expect(nach.lernstand.fenster, isEmpty);
      expect(nach.lernstand.fehlerInFolge, 0);
      expect(nach, isNot(equals(kind)));
    });

    test('Nach der Wahl rechnet der Stand weiter: 16 richtige steigen auf, '
        'drei Fehler in Folge steigen ab', () {
      var stand = voll.waehleStufe(3).lernstand;
      for (var i = 0; i < Lernstand.aufstiegsSchwelle - 1; i++) {
        stand = stand.erfasse(true, spiel: MatheSpiel.schatzsuche);
      }
      expect(stand.klasse, 3, reason: '15 richtige steigen nicht auf');
      stand = stand.erfasse(true, spiel: MatheSpiel.schatzsuche);
      expect(stand.klasse, 4, reason: 'Die 16. richtige steigt auf');
      stand = stand
          .erfasse(false, spiel: MatheSpiel.duell)
          .erfasse(false, spiel: MatheSpiel.duell);
      expect(stand.klasse, 4);
      stand = stand.erfasse(false, spiel: MatheSpiel.duell);
      expect(stand.klasse, 3, reason: 'Abstieg wie bisher nach drei Fehlern');
    });

    test('0, 5 und Negative sind kein Argument', () {
      for (final stufe in <int>[-1, 0, 5, 100]) {
        expect(
          () => voll.waehleStufe(stufe),
          throwsRangeError,
          reason: 'Stufe $stufe',
        );
      }
    });
  });

  group('ProgressController.waehleStufe', () {
    test('Wählt, benachrichtigt genau einmal, speichert – und überlebt den '
        'Neustart', () async {
      final store = InMemoryProgressStore();
      final controller = ProgressController(
        initialState: const ProgressState(
          xp: 12,
          muenzen: 40,
          lernstand: Lernstand(
            klasse: 2,
            fenster: <bool>[true, false],
            fehlerInFolge: 1,
          ),
        ),
        store: store,
      );
      addTearDown(controller.dispose);
      var benachrichtigt = 0;
      controller.addListener(() => benachrichtigt++);

      controller.waehleStufe(3);
      expect(controller.klasse, 3);
      expect(controller.rechenStart, RechenStart.grundschule);
      expect(controller.state.lernstand.fenster, isEmpty);
      expect(controller.state.lernstand.fehlerInFolge, 0);
      expect(benachrichtigt, 1);
      await controller.ausstehendeSpeicherungen;

      final gespeichert = await store.laden();
      expect(gespeichert!.klasse, 3);
      expect(gespeichert.xp, 12, reason: 'Der übrige Fortschritt bleibt');
      expect(gespeichert.muenzen, 40);

      // Erneutes Wählen derselben Stufe bei sauberem Blatt: nichts zu tun.
      controller.waehleStufe(3);
      expect(benachrichtigt, 1);

      // Neustart: Das Kind rechnet in Klasse 3.
      final neu = await ProgressController.ladenAusStore(store);
      addTearDown(neu.dispose);
      expect(neu.klasse, 3);
      expect(neu.state.lernstand.fenster, isEmpty);

      // Ungültige Stufen ändern nichts und benachrichtigen nicht.
      expect(() => neu.waehleStufe(0), throwsRangeError);
      expect(neu.klasse, 3);
    });

    test('Ohne Store wählt der Controller trotzdem (kein Speichern nötig)',
        () {
      final controller = ProgressController(
        initialState: const ProgressState(
          lernstand: Lernstand(klasse: 1, fenster: <bool>[true]),
        ),
      );
      addTearDown(controller.dispose);
      controller.waehleStufe(4);
      expect(controller.klasse, 4);
      expect(controller.state.lernstand.fenster, isEmpty);
    });
  });

  group('SQLite-Ablage (drift)', () {
    test('Die gewählte Stufe überlebt den Roundtrip', () async {
      final store = DriftProgressStore.inMemory();
      addTearDown(store.schliessen);
      final controller = await ProgressController.ladenAusStore(store);
      addTearDown(controller.dispose);
      controller.waehleStufe(3);
      await controller.ausstehendeSpeicherungen;

      final geladen = await store.laden();
      expect(geladen!.klasse, 3);
      expect(geladen.lernstand.fenster, isEmpty);
      final neu = await ProgressController.ladenAusStore(store);
      addTearDown(neu.dispose);
      expect(neu.klasse, 3);
      expect(neu.rechenStart, RechenStart.grundschule);
    });
  });
}
