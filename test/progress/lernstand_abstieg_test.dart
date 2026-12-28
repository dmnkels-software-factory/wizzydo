import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/progress/progress_store.dart';

/// Abstieg des Lernstands über die Wege der UI (AP5, Issue 37): State und
/// Controller nehmen Antworten mit Spiel-Kennung entgegen, drei Fehler in
/// Folge im selben Spiel senken den Stand, und der gesunkene Stand wie die
/// Einstiegsstufe überleben den Neustart in der SQLite-Ablage.
void main() {
  group('ProgressState und ProgressController', () {
    test('State: drei Fehler in Folge im selben Spiel senken den Stand', () {
      var stand = const ProgressState(lernstand: Lernstand(klasse: 3));
      for (var i = 0; i < 2; i++) {
        stand = stand.erfasseMatheAntwort(false, spiel: MatheSpiel.markt);
        expect(stand.klasse, 3);
      }
      stand = stand.erfasseMatheAntwort(false, spiel: MatheSpiel.markt);
      expect(stand.klasse, 2);
      expect(stand.lernstand.fehlerInFolge, 0);
      // Alles andere bleibt.
      expect(stand.xp, 0);
      expect(stand.muenzen, ProgressState.startMuenzen);
    });

    test('Controller: Abstieg benachrichtigt genau je Antwort und speichert',
        () async {
      final store = InMemoryProgressStore();
      final controller = ProgressController(
        initialState: const ProgressState(
          xp: 7,
          lernstand: Lernstand(klasse: 2),
        ),
        store: store,
      );
      addTearDown(controller.dispose);
      var benachrichtigt = 0;
      controller.addListener(() => benachrichtigt++);

      controller.erfasseMatheAntwort(false, spiel: MatheSpiel.duell);
      controller.erfasseMatheAntwort(false, spiel: MatheSpiel.duell);
      expect(controller.klasse, 2);
      controller.erfasseMatheAntwort(false, spiel: MatheSpiel.duell);
      expect(controller.klasse, 1);
      expect(benachrichtigt, 3);
      await controller.ausstehendeSpeicherungen;

      final gespeichert = await store.laden();
      expect(gespeichert!.klasse, 1);
      expect(gespeichert.xp, 7);
      expect(gespeichert, controller.state,
          reason: 'Gespeichert = sichtbar (Sitzungszähler ausgenommen)');

      // Neustart: Klasse 1, Fehlerzähler wieder 0.
      final neu = await ProgressController.ladenAusStore(store);
      addTearDown(neu.dispose);
      expect(neu.klasse, 1);
      expect(neu.state.lernstand.fehlerInFolge, 0);
    });

    test('Controller: Spielwechsel setzt den Fehlerzähler zurück', () {
      final controller = ProgressController(
        initialState: const ProgressState(lernstand: Lernstand(klasse: 2)),
      );
      addTearDown(controller.dispose);
      controller
        ..erfasseMatheAntwort(false, spiel: MatheSpiel.schatzsuche)
        ..erfasseMatheAntwort(false, spiel: MatheSpiel.schatzsuche)
        ..erfasseMatheAntwort(false, spiel: MatheSpiel.markt);
      expect(controller.klasse, 2,
          reason: 'Der dritte Fehler kam aus einem anderen Spiel');
      controller
        ..erfasseMatheAntwort(false, spiel: MatheSpiel.markt)
        ..erfasseMatheAntwort(false, spiel: MatheSpiel.markt);
      expect(controller.klasse, 1);
    });

    test('In der Einstiegsstufe sinkt nichts; „Nochmal von vorn“ beginnt '
        'wieder in Klasse 1', () {
      final controller = ProgressController(
        initialState: const ProgressState(
          lernstand: Lernstand(klasse: Lernstand.einstiegsStufe),
        ),
      );
      addTearDown(controller.dispose);
      expect(controller.klasse, Lernstand.einstiegsStufe);
      for (var i = 0; i < 9; i++) {
        controller.erfasseMatheAntwort(false, spiel: MatheSpiel.duell);
      }
      expect(controller.klasse, Lernstand.einstiegsStufe);
      controller
        ..onPuzzleSolved()
        ..erfasseMatheAntwort(true, spiel: MatheSpiel.duell);
      controller.resetAll();
      expect(controller.state, equals(const ProgressState()));
      expect(controller.klasse, Lernstand.startStufe);
    });
  });

  group('SQLite-Ablage (drift)', () {
    test('Einstiegsstufe und gesunkene Klasse überleben den Roundtrip', () async {
      final store = DriftProgressStore.inMemory();
      addTearDown(store.schliessen);
      const stand = ProgressState(
        xp: 5,
        lernstand: Lernstand(klasse: Lernstand.einstiegsStufe, fenster: <bool>[true]),
      );
      await store.speichern(stand);
      expect(await store.laden(), stand);

      const gesunken = ProgressState(lernstand: Lernstand(klasse: 2));
      await store.speichern(gesunken);
      expect(await store.laden(), gesunken);
    });

    test('Ohne Lernstand-Zeile gilt weiter die bisherige Startstufe Klasse 1',
        () async {
      final store = DriftProgressStore.inMemory();
      addTearDown(store.schliessen);
      await store.speichern(const ProgressState());
      // Stand wie aus einer App vor AP5: keine Lernstand-Zeile.
      final db = await store.oeffneDatenbank();
      await db.delete(db.lernstandEintraege).go();
      final geladen = await store.laden();
      expect(geladen, isNotNull);
      expect(geladen!.klasse, 1);
    });
  });
}
