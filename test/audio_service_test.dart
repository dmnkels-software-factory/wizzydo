import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/audio/presets.dart';

import 'audio_test_doubles.dart';

/// Unit-Tests des zentralen Audio-Dienstes (N6/N7, seit N9 auf dem Audio-Bus
/// mit sanften Übergängen und Lautstärke-Presets).
///
/// Schalter-Logik (Standard an, Stummschalten ohne Neustart), Gating der
/// Effekte, Lautstärke-Verhältnis BGM : Effekt und App-Lifecycle bleiben
/// geprüft; N9 kommt hinzu: Preset-Wechsel sofort + dauerhaft, getrennte
/// Kanäle, Blenden statt harter Schnitte. Alles headless über das
/// Recording-Double ohne Audiogerät (Anforderung 8); Zeitabläufe unter
/// `fakeAsync`.
void main() {
  group('AudioService – Konstanten', () {
    test('Standard ist an; Lautstärke-Verhältnis BGM ≤ 0,4 × Effekt', () {
      final backend = RecordingSoundBackend();
      final audio = AudioService(backend: backend);

      expect(audio.isOn, isTrue, reason: 'Anforderung 5: Standard ist „an“.');
      expect(
        AudioService.bgmVolume,
        lessThanOrEqualTo(AudioService.maxBgmShare * AudioService.effectVolume),
        reason:
            'Die Hintergrundmusik muss deutlich leiser konfiguriert sein als '
            'die Effekte (Anforderung 1, Entwurf: Verhältnis ≤ 0,4).',
      );
      expect(AudioService.effectVolume, 1.0);
    });

    test('N9-2: Beide Presets halten den Musik-Gain gleich und senken nur '
        'den Effekt-Kanal', () {
      // Entwurf N9 (Abschnitt 3): Standard {0,8, 1,0}, Kindergarten {0,8, 0,45}.
      expect(AudioPreset.standard.musikGain, 0.8);
      expect(AudioPreset.standard.effektGain, 1.0);
      expect(AudioPreset.kindergarten.musikGain, 0.8);
      expect(AudioPreset.kindergarten.effektGain, 0.45);
      for (final preset in AudioPreset.values) {
        expect(
          preset.musikGain,
          AudioPreset.standard.musikGain,
          reason:
              '${preset.titel} darf die Musik nicht verändern (N9-2: Musik '
              'bleibt hörbar).',
        );
        expect(preset.effektGain, inInclusiveRange(0, 1));
      }
      expect(
        AudioPreset.kindergarten.effektGain,
        lessThan(AudioPreset.standard.effektGain),
        reason: 'Der Kindergarten-Modus senkt die Effekte (N9-1).',
      );
    });
  });

  group('AudioService – Hintergrundmusik (N6 + N9-3)', () {
    test('startBgm lädt Effekte vor und startet die Schleife leise '
        'einblendend', () {
      fakeAsync((async) {
        final backend = RecordingSoundBackend();
        final audio = AudioService(backend: backend);

        audio.startBgm();
        // Store-Laden und Loop-Start laufen als Mikro-Tasks.
        async.flushMicrotasks();

        final loops = backend.callsOf('startLoop');
        expect(loops, hasLength(1));
        expect(loops.single.asset, AudioService.bgmAsset);
        expect(
          loops.single.volume,
          0,
          reason:
              'N9-3: Der Start ist kein harter Schnitt – die Schleife '
              'beginnt leise und blendet auf.',
        );
        expect(backend.callsOf('preload'), hasLength(1));
        expect(
          backend.callsOf('preload').first.assets,
          AudioService.effectAssets,
        );

        async.elapse(const Duration(milliseconds: 600));
        expect(
          backend.loopVolume,
          closeTo(
            AudioService.bgmVolume * AudioPreset.standard.musikGain,
            1e-9,
          ),
          reason: 'Nach der Blende steht Basis-Pegel × Musik-Gain an.',
        );
        expect(backend.callsOf('stopLoop'), isEmpty);
      });
    });

    test('toggle blendet ab, stoppt und startet ohne Neustart neu (N6-2)', () async {
      fakeAsync((async) async {
        final backend = RecordingSoundBackend();
        final audio = AudioService(backend: backend);

        audio.startBgm();
        async.elapse(const Duration(milliseconds: 600));
        expect(backend.callsOf('startLoop'), hasLength(1));

        await audio.toggle();
        expect(audio.isOn, isFalse);
        // Abblendend: erst wenn der Pegel 0 erreicht hat, wird gestoppt.
        async.elapse(const Duration(milliseconds: 200));
        expect(backend.callsOf('stopLoop'), hasLength(1));
        expect(backend.callsOf('startLoop'), hasLength(1));

        await audio.toggle();
        expect(audio.isOn, isTrue);
        expect(
          backend.callsOf('startLoop'),
          hasLength(2),
          reason:
              'Erneutes Betätigen startet die Musik sofort wieder '
              '(Anforderung 5: ohne App-Neustart) – wieder weich einblendend.',
        );
        expect(backend.calls.last.asset, AudioService.bgmAsset);
        expect(backend.callsOf('startLoop').last.volume, 0);
      });
    });

    test('toggle benachrichtigt Listener nur bei Zustandswechsel', () async {
      final backend = RecordingSoundBackend();
      final audio = AudioService(backend: backend);
      var notifications = 0;
      audio.addListener(() => notifications++);

      await audio.toggle();
      await audio.toggle();

      expect(notifications, 2);
    });
  });

  group('AudioService – Soundeffekte (N7)', () {
    test('bei an: snap/wrong/solved spielen Asset mit Effekt-Lautstärke', () {
      final backend = RecordingSoundBackend();
      final audio = AudioService(backend: backend);

      audio.snap();
      audio.wrong();
      audio.solved();

      final plays = backend.plays;
      expect(plays, hasLength(3));
      expect(plays[0].asset, AudioService.snapAsset);
      expect(plays[1].asset, AudioService.wrongAsset);
      expect(plays[2].asset, AudioService.solvedAsset);
      expect(plays.map((call) => call.volume), everyElement(1.0));
    });

    test('bei aus: kein Effekt erreicht das Backend (N7-4)', () async {
      final backend = RecordingSoundBackend();
      final audio = AudioService(backend: backend);

      await audio.toggle();
      expect(audio.isOn, isFalse);

      audio.snap();
      audio.wrong();
      audio.solved();

      expect(backend.plays, isEmpty);
      expect(backend.callsOf('startLoop'), isEmpty);
      expect(backend.callsOf('resumeLoop'), isEmpty);
    });
  });

  group('AudioService – App-Lifecycle', () {
    test('pausiert bei eingeschaltetem Sound und startet danach neu '
        '(Issue #88 AP3: startLoop statt resumeLoop)', () {
      fakeAsync((async) {
        final backend = RecordingSoundBackend();
        final audio = AudioService(backend: backend);

        audio.startBgm();
        async.flushMicrotasks();
        expect(backend.callsOf('startLoop'), hasLength(1));

        audio.pauseForBackground();
        expect(backend.callsOf('pauseLoop'), hasLength(1));
        expect(audio.musikPausiert, isTrue);

        audio.resumeFromBackground();
        async.flushMicrotasks();
        expect(backend.callsOf('pauseLoop'), hasLength(1));
        expect(
          backend.callsOf('startLoop'),
          hasLength(2),
          reason: 'Die Rückkehr startet die Musik neu (Anforderung 6).',
        );
        expect(backend.callsOf('resumeLoop'), isEmpty);
        expect(audio.musikPausiert, isFalse);
      });
    });

    test('im Aus-Zustand passiert im Hintergrund nichts', () async {
      final backend = RecordingSoundBackend();
      final audio = AudioService(backend: backend);

      await audio.toggle();
      audio.pauseForBackground();
      audio.resumeFromBackground();

      expect(backend.callsOf('pauseLoop'), isEmpty);
      expect(backend.callsOf('resumeLoop'), isEmpty);
      expect(audio.musikPausiert, isFalse);
    });
  });

  group('AudioService – Lautstärke-Presets (N9)', () {
    test('N9-1: setPreset wirkt sofort auf den nächsten Effekt und bleibt '
        'gespeichert', () async {
      final backend = RecordingSoundBackend();
      final store = InMemoryAudioPresetStore();
      final audio = AudioService(backend: backend, presetStore: store);

      expect(audio.preset, AudioPreset.standard);
      audio.snap();
      expect(backend.plays.single.volume, 1.0);

      await audio.setPreset(AudioPreset.kindergarten);

      expect(audio.preset, AudioPreset.kindergarten);
      audio.snap();
      expect(
        backend.plays.last.volume,
        closeTo(0.45, 1e-9),
        reason:
            'Der nächste Klang kommt schon mit dem neuen Preset – ohne '
            'App-Neustart (N9-1).',
      );
      expect(
        await store.read(),
        AudioPreset.kindergarten,
        reason: 'N9-1: Der Wechsel bleibt gespeichert.',
      );
    });

    test(
      'N9-1: setPreset informiert Listener sofort (UI baut mit um)',
      () async {
        final backend = RecordingSoundBackend();
        final audio = AudioService(backend: backend);
        var notifications = 0;
        audio.addListener(() => notifications++);

        await audio.setPreset(AudioPreset.kindergarten);
        expect(notifications, 1);

        // Gleicher Wert: keine Benachrichtigung, kein Schreiben.
        await audio.setPreset(AudioPreset.kindergarten);
        expect(notifications, 1);
      },
    );

    test(
      'N9-2: Kindergarten-Modus lässt die laufende Musik unberührt',
      () async {
        fakeAsync((async) async {
          final backend = RecordingSoundBackend();
          final audio = AudioService(backend: backend);

          audio.startBgm();
          async.elapse(const Duration(milliseconds: 600));
          final pegelVorher = backend.loopVolume;
          expect(backend.callsOf('startLoop'), hasLength(1));

          await audio.setPreset(AudioPreset.kindergarten);
          async.elapse(const Duration(milliseconds: 600));

          expect(
            backend.callsOf('startLoop'),
            hasLength(1),
            reason: 'Die Musik läuft ohne Unterbrechung weiter (N9-2).',
          );
          expect(backend.callsOf('stopLoop'), isEmpty);
          expect(backend.loopVolume, closeTo(pegelVorher, 1e-9));
        });
      },
    );

    test(
      'N9-1: beim Musikstart wird das gespeicherte Preset geladen',
      () async {
        fakeAsync((async) {
          final backend = RecordingSoundBackend();
          final store = InMemoryAudioPresetStore(
            initial: AudioPreset.kindergarten,
          );
          final audio = AudioService(backend: backend, presetStore: store);

          audio.startBgm();
          async.elapse(const Duration(milliseconds: 600));

          expect(audio.preset, AudioPreset.kindergarten);
          expect(audio.presetGeladen, isTrue);
          audio.solved();
          expect(backend.plays.single.volume, closeTo(0.45, 1e-9));
          // Musik-Gain unverändert: Ziel bleibt Basis × 0,8.
          expect(
            backend.loopVolume,
            closeTo(
              AudioService.bgmVolume * AudioPreset.kindergarten.musikGain,
              1e-9,
            ),
          );
        });
      },
    );

    test(
      'N9-1: gespeichertes Preset überlebt einen „App-Neustart“ (Store)',
      () async {
        final store = InMemoryAudioPresetStore();
        final ersteApp = AudioService(
          backend: RecordingSoundBackend(),
          presetStore: store,
        );
        await ersteApp.setPreset(AudioPreset.kindergarten);

        final zweiteApp = AudioService(
          backend: RecordingSoundBackend(),
          presetStore: store,
        );
        expect(
          zweiteApp.preset,
          AudioPreset.standard,
          reason: 'Vor dem Laden gilt der Standard.',
        );
        zweiteApp.startBgm();
        // Mikro-Tasks des Ladevorgangs abwarten (kein fakeAsync nötig).
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(zweiteApp.preset, AudioPreset.kindergarten);
      },
    );
  });
}
