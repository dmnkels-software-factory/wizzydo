import 'dart:async' show Completer;

import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/audio/audio_scope.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/audio/audioplayers_backend.dart';
import 'package:lernolino/audio/musik_player.dart';
import 'package:lernolino/audio/tone_settings.dart';
import 'package:lernolino/main.dart';

import '../abnahme/abnahme_helfer.dart'
    show erwarteHomeScreen, stellePixelDarstellungEin;
import '../audio_test_doubles.dart';
import '../helfer/aufzeichnender_fehlerkanal.dart';

/// Musik im Hintergrund (Issue #88 AP3, Entwurf Abschnitt 3 und 7).
///
/// Drei Schichten teilen sich die Abbruchlogik eines Musikstarts, der noch
/// läuft, wenn die App in den Hintergrund wechselt – jede prüft nach ihrem
/// eigenen await, ob ihr Start überholt ist:
/// - `AudioService` („MusikLeitung“): Laden des gespeicherten Ton-Stands,
///   `warAktiv`, Neustart bei der Rückkehr nur bei eingeschalteter Musik.
/// - `AudioBus`: `startLoop` des Backends, danach kein Hochblenden mehr.
/// - `AudioplayersBackend` („echte Implementierung“) mit Fake-Player:
///   `setSource`, danach kein `resume` mehr; `istAktiv`/`istPausiert`.
/// Dazu die echte App-Wurzel mit dem Lifecycle-Hook der HomeShell.
void main() {
  /// Schickt die App in der Android-Reihenfolge in den Hintergrund.
  void inHintergrund() {
    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  }

  /// Kehrt über die Android-Reihenfolge in den Vordergrund zurück.
  void inVordergrund() {
    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  /// Setzt den Lifecycle nach dem Test zuverlässig zurück auf `resumed`.
  void lifecycleZuruecksetzen() {
    addTearDown(
      () => TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
  }

  group('AudioService – Musik im Hintergrund', () {
    test('Bei laufender Musik ist pauseLoop der letzte Aufruf; beliebig lange '
        'Wartezeit bringt keinen weiteren Aufruf; die Rückkehr startet die '
        'Musik neu (Kriterium 6)', () {
      fakeAsync((async) {
        final backend = RecordingSoundBackend();
        final audio = AudioService(backend: backend);

        audio.startBgm();
        async.elapse(const Duration(milliseconds: 600));
        expect(backend.callsOf('startLoop'), hasLength(1));
        expect(backend.istAktiv, isTrue);

        audio.pauseForBackground();
        expect(
          backend.calls.last.method,
          'pauseLoop',
          reason: 'pauseLoop ist der letzte Aufruf',
        );
        expect(
          backend.istAktiv,
          isFalse,
          reason: 'Die Musik spielt nicht weiter',
        );
        expect(audio.musikPausiert, isTrue);

        async.elapse(const Duration(minutes: 5));
        expect(
          backend.calls.last.method,
          'pauseLoop',
          reason: 'Im Hintergrund kommt kein Aufruf mehr',
        );

        audio.resumeFromBackground();
        async.flushMicrotasks();
        expect(
          backend.callsOf('startLoop'),
          hasLength(2),
          reason: 'Nach resumed startet die Musik erneut (Anforderung 6)',
        );
        expect(backend.callsOf('resumeLoop'), isEmpty);
        expect(audio.musikPausiert, isFalse);
        expect(backend.istAktiv, isTrue);
      });
    });

    test('Android-Kette inactive → hidden → paused pausiert genau einmal; '
        'hidden → inactive → resumed startet genau einmal neu', () {
      fakeAsync((async) {
        final backend = RecordingSoundBackend();
        final audio = AudioService(backend: backend);
        audio.startBgm();
        async.elapse(const Duration(milliseconds: 600));

        audio.pauseForBackground();
        audio.pauseForBackground();
        audio.pauseForBackground();
        expect(backend.callsOf('pauseLoop'), hasLength(1));

        audio.resumeFromBackground();
        audio.resumeFromBackground();
        async.flushMicrotasks();
        expect(
          backend.callsOf('startLoop'),
          hasLength(2),
          reason: 'Ein doppeltes resumed startet nicht doppelt',
        );
      });
    });

    test('resumed ohne vorherigen Hintergrund startet nichts', () {
      final backend = RecordingSoundBackend();
      final audio = AudioService(backend: backend);

      audio.resumeFromBackground();

      expect(backend.calls, isEmpty);
      expect(audio.musikPausiert, isFalse);
    });

    test('Hängt der Musikstart im Backend (startLoop lädt), bricht der '
        'Hintergrundwechsel ihn ab: Protokoll [startLoop, pauseLoop], danach '
        'kein setLoopVolume, Endzustand pausiert; erst resumed startet '
        'wieder (Kriterium 7)', () async {
      final backend = _HaengenderStartBackend();
      final audio = AudioService(backend: backend);
      addTearDown(audio.dispose);

      // Der Start ist beim Backend angekommen und lädt dort …
      audio.startBgm();
      await _mikroTasks();
      expect(backend.loopProtokoll, ['startLoop']);

      // … jetzt geht die App in den Hintergrund.
      audio.pauseForBackground();
      expect(backend.loopProtokoll, [
        'startLoop',
        'pauseLoop',
      ], reason: 'Die Reihenfolge: erst startLoop, dann pauseLoop');
      expect(audio.musikPausiert, isTrue);

      // Das Laden kommt erst jetzt zurück: nichts passiert mehr.
      backend.startFreigeben();
      await _mikroTasks();
      expect(backend.calls.map((call) => call.method).toList(), [
        'preload',
        'startLoop',
        'pauseLoop',
      ], reason: 'Nach der Pause weder Blende noch resumeLoop');
      expect(backend.istAktiv, isFalse);

      // Rückkehr: neuer Start, wieder über startLoop.
      audio.resumeFromBackground();
      await _mikroTasks();
      expect(backend.loopProtokoll, ['startLoop', 'pauseLoop', 'startLoop']);
      expect(audio.musikPausiert, isFalse);
      backend.startFreigeben();
      await _mikroTasks();
    });

    test('Hängt der Musikstart beim Laden des Ton-Stands (Store), kommt im '
        'Hintergrund kein startLoop; nach resumed startet die Musik', () async {
      final backend = RecordingSoundBackend();
      final store = _HaengenderStore();
      final audio = AudioService(backend: backend, presetStore: store);
      addTearDown(audio.dispose);

      audio.startBgm();
      await _mikroTasks();
      expect(
        backend.callsOf('startLoop'),
        isEmpty,
        reason: 'Der Ton-Stand lädt noch',
      );

      audio.pauseForBackground();
      expect(
        backend.callsOf('pauseLoop'),
        hasLength(1),
        reason: 'Der Hintergrund pausiert den Spieler in jedem Fall',
      );

      store.ladenFreigeben();
      await _mikroTasks();
      expect(
        backend.callsOf('startLoop'),
        isEmpty,
        reason: 'Der abgebrochene Start spielt nicht im Hintergrund los',
      );
      expect(audio.musikPausiert, isTrue);

      audio.resumeFromBackground();
      await _mikroTasks();
      expect(
        backend.callsOf('startLoop'),
        hasLength(1),
        reason: 'Die Rückkehr startet die Musik (Ton-Stand ist geladen)',
      );
      expect(audio.musikPausiert, isFalse);
    });

    test('startBgm während die App im Hintergrund ist: kein startLoop vor '
        'der Rückkehr', () async {
      final backend = RecordingSoundBackend();
      final audio = AudioService(backend: backend);
      addTearDown(audio.dispose);

      audio.pauseForBackground();
      audio.startBgm();
      await _mikroTasks();
      expect(backend.callsOf('startLoop'), isEmpty);

      audio.resumeFromBackground();
      await _mikroTasks();
      expect(backend.callsOf('startLoop'), hasLength(1));
    });

    test('„Aus“ während der Start lädt: nach dem Laden kommt kein startLoop '
        'mehr; „An“ startet neu', () async {
      final sound = RecordingSoundBackend();
      final store = _HaengenderStore();
      final audio = AudioService(backend: sound, presetStore: store);
      addTearDown(audio.dispose);

      audio.startBgm();
      await _mikroTasks();
      final aus = audio.toggle();
      store.ladenFreigeben();
      await aus;
      await _mikroTasks();
      expect(sound.callsOf('startLoop'), isEmpty);

      await audio.toggle();
      await _mikroTasks();
      expect(sound.callsOf('startLoop'), hasLength(1));
    });
  });

  group('AudioplayersBackend – Abbruchlogik mit Fake-Player (echte '
      'Implementierung)', () {
    test('startLoop ohne Unterbrechung: Loop-Modus, Pegel, Quelle, resume – '
        'istAktiv', () async {
      final player = _FakeMusikPlayer();
      final backend = AudioplayersBackend(musikPlayer: player);

      await backend.startLoop('assets/audio/bgm_loop.wav', volume: 0);

      expect(player.protokoll, [
        'setReleaseModeLoop',
        'setVolume@0.0',
        'setSource:assets/audio/bgm_loop.wav',
        'resume',
      ]);
      expect(backend.istAktiv, isTrue);
      expect(backend.istPausiert, isFalse);
    });

    test(
      'pauseLoop, während setSource hängt: der Spieler pausiert, nach dem '
      'Laden kein resume, istAktiv false, istPausiert true (Kriterium 7)',
      () async {
        final player = _FakeMusikPlayer()..ladenHaengt = true;
        final backend = AudioplayersBackend(musikPlayer: player);

        final start = backend.startLoop('assets/audio/bgm_loop.wav', volume: 0);
        await _mikroTasks();
        expect(player.protokoll.last, 'setSource:assets/audio/bgm_loop.wav');
        expect(player.haengendeQuellen, 1, reason: 'Die Quelle lädt noch');

        await backend.pauseLoop();
        expect(player.protokoll.last, 'pause');
        expect(backend.istAktiv, isFalse);
        expect(backend.istPausiert, isTrue);

        player.quelleFreigeben();
        await start;
        expect(player.protokoll, [
          'setReleaseModeLoop',
          'setVolume@0.0',
          'setSource:assets/audio/bgm_loop.wav',
          'pause',
        ], reason: 'Nach dem Laden wird nicht losgespielt');
      },
    );

    test(
      'stopLoop, während setSource hängt: nach dem Laden kein resume',
      () async {
        final player = _FakeMusikPlayer()..ladenHaengt = true;
        final backend = AudioplayersBackend(musikPlayer: player);

        final start = backend.startLoop('assets/audio/bgm_loop.wav', volume: 0);
        await _mikroTasks();
        expect(player.haengendeQuellen, 1, reason: 'Die Quelle lädt noch');
        await backend.stopLoop();
        player.quelleFreigeben();
        await start;

        expect(player.protokoll, [
          'setReleaseModeLoop',
          'setVolume@0.0',
          'setSource:assets/audio/bgm_loop.wav',
          'stop',
        ]);
        expect(backend.istAktiv, isFalse);
        expect(backend.istPausiert, isFalse);
      },
    );

    test('pauseLoop nach fertigem Start pausiert den Spieler; resumeLoop '
        'setzt fort und hebt istPausiert auf', () async {
      final player = _FakeMusikPlayer();
      final backend = AudioplayersBackend(musikPlayer: player);
      await backend.startLoop('assets/audio/bgm_loop.wav', volume: 0);

      await backend.pauseLoop();
      expect(player.protokoll.last, 'pause');
      expect(backend.istAktiv, isFalse);
      expect(backend.istPausiert, isTrue);

      await backend.resumeLoop();
      expect(player.protokoll.last, 'resume');
      expect(backend.istAktiv, isTrue);
      expect(backend.istPausiert, isFalse);
    });

    test(
      'Ein neuer startLoop während der alte lädt: nur der neue spielt los',
      () async {
        final player = _FakeMusikPlayer()..ladenHaengt = true;
        final backend = AudioplayersBackend(musikPlayer: player);

        final erster = backend.startLoop('assets/audio/a.wav', volume: 0);
        await _mikroTasks();
        final zweiter = backend.startLoop('assets/audio/b.wav', volume: 0);
        await _mikroTasks();
        expect(player.haengendeQuellen, 2);

        player.quelleFreigeben();
        await erster;
        await zweiter;
        expect(
          player.protokoll.where((eintrag) => eintrag == 'resume'),
          hasLength(1),
          reason: 'Nur der aktuelle Start spielt los',
        );
        expect(player.protokoll.last, 'resume');
        expect(backend.istAktiv, isTrue);
      },
    );

    test('Scheitert der Spieler beim Laden, wird der Fehler gemeldet und der '
        'Start ist nicht aktiv', () async {
      final kanal = verwendeAufzeichnendenFehlerkanal();
      final player = _FakeMusikPlayer()
        ..fehlerBeimNaechstenSetSource = StateError(' kaputt ');
      final backend = AudioplayersBackend(musikPlayer: player);

      await backend.startLoop('assets/audio/bgm_loop.wav', volume: 0);

      expect(kanal.fehler, hasLength(1));
      expect('${kanal.fehler.single}', contains('Audio startLoop'));
      expect(backend.istAktiv, isFalse);
      expect(player.protokoll, isNot(contains('resume')));
    });
  });

  group('App-Wurzel – Hintergrundwechsel über den Lifecycle der HomeShell', () {
    testWidgets('Laufende Musik: inactive → hidden → paused pausiert, 120 s '
        'ohne Frame bringen keinen Aufruf, resumed startet neu (Kriterium 6)', (
      tester,
    ) async {
      lifecycleZuruecksetzen();
      stellePixelDarstellungEin(tester);
      final backend = RecordingSoundBackend();
      await tester.pumpWidget(LernolinoApp(soundBackend: backend));
      await tester.pump(const Duration(milliseconds: 400));
      erwarteHomeScreen(tester);
      expect(
        backend.callsOf('startLoop'),
        hasLength(1),
        reason: 'Vorbedingung: Musik läuft',
      );
      expect(backend.istAktiv, isTrue);

      inHintergrund();
      await tester.pump();
      expect(
        backend.callsOf('pauseLoop'),
        hasLength(1),
        reason: 'Die Kette pausiert genau einmal',
      );
      expect(backend.calls.last.method, 'pauseLoop');
      expect(backend.istAktiv, isFalse);

      await tester.binding.delayed(const Duration(seconds: 120));
      expect(
        backend.calls.last.method,
        'pauseLoop',
        reason: 'Im Hintergrund spielt die Musik nicht weiter',
      );

      inVordergrund();
      await tester.pump();
      expect(
        backend.callsOf('startLoop'),
        hasLength(2),
        reason: 'Nach der Rückkehr startet die Musik erneut',
      );
      expect(backend.callsOf('resumeLoop'), isEmpty);
      expect(backend.istAktiv, isTrue);
    });

    testWidgets('Musikstart hängt im Backend: Protokoll [startLoop, '
        'pauseLoop] in dieser Reihenfolge, danach pausiert; resumed startet '
        'erneut (Kriterium 7)', (tester) async {
      lifecycleZuruecksetzen();
      stellePixelDarstellungEin(tester);
      final backend = _HaengenderStartBackend();
      await tester.pumpWidget(LernolinoApp(soundBackend: backend));
      await tester.pump(const Duration(milliseconds: 400));
      erwarteHomeScreen(tester);
      expect(backend.loopProtokoll, ['startLoop'], reason: 'Der Start lädt');

      inHintergrund();
      await tester.pump();
      expect(backend.loopProtokoll, [
        'startLoop',
        'pauseLoop',
      ], reason: 'Reihenfolge: startLoop dann pauseLoop');
      expect(backend.istAktiv, isFalse);
      expect(
        tester
            .widget<AudioScope>(find.byType(AudioScope))
            .notifier!
            .musikPausiert,
        isTrue,
      );

      // Das Laden kommt erst im Hintergrund zurück: nichts passiert mehr.
      backend.startFreigeben();
      await tester.pump();
      expect(backend.calls.map((call) => call.method).toList(), [
        'preload',
        'startLoop',
        'pauseLoop',
      ], reason: 'Kein setLoopVolume, kein resumeLoop nach der Pause');

      inVordergrund();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        backend.callsOf('startLoop'),
        hasLength(2),
        reason: 'resumed startet die Musik erneut',
      );
      expect(backend.loopProtokoll, ['startLoop', 'pauseLoop', 'startLoop']);
    });
  });
}

/// Spült Mikro-Tasks ohne echte Zeit (Store-Laden → startLoop-Kette).
Future<void> _mikroTasks() => Future<void>.delayed(Duration.zero);

/// Backend, dessen `startLoop` hängt, bis der Test ihn freigibt.
class _HaengenderStartBackend extends RecordingSoundBackend {
  final List<Completer<void>> _haengend = <Completer<void>>[];

  @override
  Future<void> startLoop(String asset, {required double volume}) {
    super.startLoop(asset, volume: volume);
    final completer = Completer<void>();
    _haengend.add(completer);
    return completer.future;
  }

  /// Lässt alle hängenden Starts fertig laden.
  void startFreigeben() {
    for (final completer in _haengend) {
      completer.complete();
    }
    _haengend.clear();
  }
}

/// Store, dessen `readSettings` hängt, bis der Test ihn freigibt.
class _HaengenderStore extends InMemoryAudioPresetStore {
  final Completer<void> _laden = Completer<void>();

  @override
  Future<ToneSettings> readSettings() async {
    await _laden.future;
    return super.readSettings();
  }

  /// Lässt das Laden fertig werden.
  void ladenFreigeben() => _laden.complete();
}

/// Fake des rohen Schleifen-Spielers: zeichnet jeden Aufruf auf. Mit
/// [ladenHaengt] lässt `setSource` hängen, bis [quelleFreigeben] – der
/// Geräte-Fall „die Quelle lädt noch, wenn die App in den Hintergrund geht“.
class _FakeMusikPlayer implements MusikPlayer {
  final List<String> protokoll = <String>[];
  final List<Completer<void>> _quellen = <Completer<void>>[];

  /// `setSource` hängt (bis [quelleFreigeben]).
  bool ladenHaengt = false;

  /// Wirft beim nächsten `setSource` diesen Fehler (statt zu laden).
  Object? fehlerBeimNaechstenSetSource;

  int get haengendeQuellen => _quellen.length;

  @override
  Future<void> setReleaseModeLoop() async =>
      protokoll.add('setReleaseModeLoop');

  @override
  Future<void> setVolume(double volume) async =>
      protokoll.add('setVolume@$volume');

  @override
  Future<void> setSource(String asset) {
    protokoll.add('setSource:$asset');
    final fehler = fehlerBeimNaechstenSetSource;
    if (fehler != null) {
      fehlerBeimNaechstenSetSource = null;
      return Future<void>.error(fehler);
    }
    if (!ladenHaengt) return Future<void>.value();
    final completer = Completer<void>();
    _quellen.add(completer);
    return completer.future;
  }

  @override
  Future<void> resume() async => protokoll.add('resume');

  @override
  Future<void> pause() async => protokoll.add('pause');

  @override
  Future<void> stop() async => protokoll.add('stop');

  /// Lässt alle hängenden Quellen fertig laden.
  void quelleFreigeben() {
    for (final completer in _quellen) {
      completer.complete();
    }
    _quellen.clear();
  }
}
