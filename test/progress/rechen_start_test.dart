import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/progress/progress_store.dart';

/// Rechen-Start für Vorschulkinder (AP5b, Issue 37, Anforderung 10): Eltern
/// wählen im Eltern-Bereich „Vorschule“ oder „Grundschule“. „Vorschule“
/// lässt das Kind in der Einstiegsstufe beginnen („Zählen und Plus bis 10“),
/// „Grundschule“ in der bisherigen Startstufe Klasse 1 – und die Wahl
/// überlebt den Neustart in der SQLite-Ablage.
void main() {
  group('Lernstand', () {
    test('rechenStart zeigt den Stand: Einstiegsstufe = Vorschule, '
        'Klasse 1–4 = Grundschule', () {
      expect(
        const Lernstand(klasse: Lernstand.einstiegsStufe).rechenStart,
        RechenStart.vorschule,
      );
      for (var klasse = 1; klasse <= 4; klasse++) {
        expect(
          Lernstand(klasse: klasse).rechenStart,
          RechenStart.grundschule,
          reason: 'Klasse $klasse',
        );
      }
      // Der Standard ist die bisherige Startstufe (Grundschüler).
      expect(const Lernstand().rechenStart, RechenStart.grundschule);
    });

    test('Vorschule: Aus jeder Klasse in die Einstiegsstufe, mit leerem '
        'Fenster und Zähler', () {
      var stand = const Lernstand(klasse: 3, fenster: <bool>[true, false]);
      stand = stand.erfasse(false, spiel: MatheSpiel.markt);
      expect(stand.fehlerInFolge, 1);

      final nach = stand.fuerRechenStart(RechenStart.vorschule);
      expect(nach.klasse, Lernstand.einstiegsStufe);
      expect(nach.istEinstiegsstufe, isTrue);
      expect(nach.fenster, isEmpty);
      expect(nach.fehlerInFolge, 0);
      expect(nach.rechenStart, RechenStart.vorschule);
      expect(
        stand.klasse,
        3,
        reason: 'Der reine Übergang verändert den alten Stand nicht',
      );
    });

    test('Vorschule: In der Einstiegsstufe ändert sich nichts', () {
      const stand = Lernstand(klasse: Lernstand.einstiegsStufe);
      expect(stand.fuerRechenStart(RechenStart.vorschule), same(stand));
    });

    test('Grundschule: Aus der Einstiegsstufe in Klasse 1, mit leerem '
        'Fenster; in einer Klasse bleibt der Fortschritt', () {
      const vorschule = Lernstand(
        klasse: Lernstand.einstiegsStufe,
        fenster: <bool>[true, true],
      );
      final nach = vorschule.fuerRechenStart(RechenStart.grundschule);
      expect(nach.klasse, Lernstand.startStufe);
      expect(nach.fenster, isEmpty);
      expect(nach.fehlerInFolge, 0);
      expect(nach.rechenStart, RechenStart.grundschule);

      // Ein Kind ab Klasse 1 behält Klasse und Fenster.
      const dritte = Lernstand(klasse: 3, fenster: <bool>[true, true, true]);
      expect(dritte.fuerRechenStart(RechenStart.grundschule), same(dritte));
      const erste = Lernstand(klasse: 1, fenster: <bool>[false]);
      expect(erste.fuerRechenStart(RechenStart.grundschule), same(erste));
    });

    test('Nach dem Vorschul-Start rechnet der Stand weiter: Aufstieg aus '
        'der Einstiegsstufe zeigt wieder „Grundschule“', () {
      var stand = const Lernstand(klasse: 2)
          .fuerRechenStart(RechenStart.vorschule);
      for (var i = 0; i < Lernstand.aufstiegsSchwelle; i++) {
        stand = stand.erfasse(true, spiel: MatheSpiel.schatzsuche);
      }
      expect(stand.klasse, Lernstand.startStufe);
      expect(stand.rechenStart, RechenStart.grundschule);
    });
  });

  group('ProgressState und ProgressController', () {
    test('State: Die Wahl ändert nur den Lernstand', () {
      const voll = ProgressState(
        solvedPuzzles: 4,
        xp: 9,
        schatzSticker: 2,
        marktSticker: 1,
        muenzen: 30,
        duellSiege: 1,
        duellLiga: 2,
        duellUrkunden: 2,
        lernstand: Lernstand(klasse: 3),
      );
      final nach = voll.waehleRechenStart(RechenStart.vorschule);
      expect(nach.klasse, Lernstand.einstiegsStufe);
      expect(nach.solvedPuzzles, 4);
      expect(nach.xp, 9);
      expect(nach.schatzSticker, 2);
      expect(nach.marktSticker, 1);
      expect(nach.muenzen, 30);
      expect(nach.duellSiege, 1);
      expect(nach.duellLiga, 2);
      expect(nach.duellUrkunden, 2);
    });

    test('Controller: Vorschule wählt, benachrichtigt einmal, speichert – '
        'und überlebt den Neustart', () async {
      final store = InMemoryProgressStore();
      final controller = ProgressController(
        initialState: const ProgressState(
          xp: 12,
          muenzen: 40,
          lernstand: Lernstand(klasse: 2, fenster: <bool>[true]),
        ),
        store: store,
      );
      addTearDown(controller.dispose);
      expect(controller.rechenStart, RechenStart.grundschule);
      var benachrichtigt = 0;
      controller.addListener(() => benachrichtigt++);

      controller.waehleRechenStart(RechenStart.vorschule);
      expect(controller.klasse, Lernstand.einstiegsStufe);
      expect(controller.rechenStart, RechenStart.vorschule);
      expect(benachrichtigt, 1);
      await controller.ausstehendeSpeicherungen;

      final gespeichert = await store.laden();
      expect(gespeichert!.klasse, Lernstand.einstiegsStufe);
      expect(gespeichert.xp, 12, reason: 'Der übrige Fortschritt bleibt');
      expect(gespeichert.muenzen, 40);

      // Erneutes Wählen desselben Starts: nichts zu tun.
      controller.waehleRechenStart(RechenStart.vorschule);
      expect(benachrichtigt, 1);

      // Neustart: Das Kind beginnt in der Einstiegsstufe.
      final neu = await ProgressController.ladenAusStore(store);
      addTearDown(neu.dispose);
      expect(neu.klasse, Lernstand.einstiegsStufe);
      expect(neu.rechenStart, RechenStart.vorschule);
      expect(neu.xp, 12);

      // Zurück in die Grundschule: bisherige Startstufe Klasse 1.
      neu.waehleRechenStart(RechenStart.grundschule);
      expect(neu.klasse, Lernstand.startStufe);
      expect(neu.rechenStart, RechenStart.grundschule);
      await neu.ausstehendeSpeicherungen;
      expect((await store.laden())!.klasse, Lernstand.startStufe);
    });

    test(
      'Controller: „Grundschule“ lässt ein Kind ab Klasse 1 unverändert',
      () {
        final controller = ProgressController(
          initialState: const ProgressState(
            lernstand: Lernstand(klasse: 4, fenster: <bool>[true, true]),
          ),
        );
        addTearDown(controller.dispose);
        var benachrichtigt = 0;
        controller.addListener(() => benachrichtigt++);
        controller.waehleRechenStart(RechenStart.grundschule);
        expect(controller.klasse, 4);
        expect(controller.state.lernstand.fenster, <bool>[true, true]);
        expect(benachrichtigt, 0);
      },
    );

    test('„Nochmal von vorn“ setzt auch den Rechen-Start zurück: wieder '
        'Klasse 1 (Grundschule)', () {
      final store = InMemoryProgressStore();
      final controller = ProgressController(store: store);
      addTearDown(controller.dispose);
      controller.waehleRechenStart(RechenStart.vorschule);
      expect(controller.rechenStart, RechenStart.vorschule);

      controller.resetAll();
      expect(controller.state, equals(const ProgressState()));
      expect(controller.rechenStart, RechenStart.grundschule);
    });
  });

  group('SQLite-Ablage (drift)', () {
    test('Der gewählte Vorschul-Start überlebt den Roundtrip', () async {
      final store = DriftProgressStore.inMemory();
      addTearDown(store.schliessen);
      final controller = await ProgressController.ladenAusStore(store);
      addTearDown(controller.dispose);
      controller.waehleRechenStart(RechenStart.vorschule);
      await controller.ausstehendeSpeicherungen;

      final geladen = await store.laden();
      expect(geladen!.klasse, Lernstand.einstiegsStufe);
      final neu = await ProgressController.ladenAusStore(store);
      addTearDown(neu.dispose);
      expect(neu.rechenStart, RechenStart.vorschule);
    });
  });
}
