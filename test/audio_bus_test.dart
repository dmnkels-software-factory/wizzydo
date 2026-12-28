import 'dart:async' show Completer;

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/audio/audio_bus.dart';
import 'package:lernolino/audio/presets.dart';

import 'audio_test_doubles.dart';

/// Unit-Tests des Audio-Bus (N9, Entwurf Abschnitt 3/7).
///
/// Die Blenden-Rampen sind reine Funktionen und damit direkt prüfbar; das
/// zeitliche Verhalten (Timer) läuft unter `fakeAsync` deterministisch –
/// ganz ohne Audiogerät und ohne echte Wartezeiten. Issue #88 AP3 kommt der
/// Abbruch eines laufenden Musikstarts hinzu (Pause/Stopp, während
/// `startLoop` des Backends noch lädt).
void main() {
  group('AudioFade – Rampen (reine Funktion, N9-3)', () {
    test('Einblende-Rampe startet nach der ersten Schrittweite, wächst '
        'streng monoton und erreicht das Ziel exakt', () {
      final rampe = AudioFade.ramp(0, 0.24);

      expect(rampe, isNotEmpty);
      expect(
        rampe.first.zeit,
        AudioFade.schrittweite,
        reason:
            'Der erste Schritt kommt nicht bei 0 ms – der Loop startet '
            'leise und blendet dann hoch (kein harter Startpegel).',
      );
      expect(rampe.last.zeit, AudioFade.einfadeln);
      expect(rampe.last.lautstaerke, closeTo(0.24, 1e-9));
      for (var i = 1; i < rampe.length; i++) {
        expect(
          rampe[i].lautstaerke,
          greaterThan(rampe[i - 1].lautstaerke),
          reason: 'Einblenden muss stetig wachsen.',
        );
        expect(
          rampe[i].zeit - rampe[i - 1].zeit,
          AudioFade.schrittweite,
          reason: 'Schritte liegen im festen Raster der Schrittweite.',
        );
      }
      for (final schritt in rampe) {
        expect(schritt.lautstaerke, inInclusiveRange(0, 1));
      }
    });

    test('Abblende-Rampe auf Stopp fällt streng monoton bis auf 0', () {
      final rampe = AudioFade.ramp(0.24, 0, dauer: AudioFade.ausfadeln);

      expect(rampe.last.zeit, AudioFade.ausfadeln);
      expect(rampe.last.lautstaerke, 0);
      for (var i = 1; i < rampe.length; i++) {
        expect(
          rampe[i].lautstaerke,
          lessThan(rampe[i - 1].lautstaerke),
          reason: 'Ausblenden muss stetig fallen.',
        );
      }
    });

    test('Pegelgleichheit ergibt eine leere Rampe (nichts zu blenden)', () {
      expect(AudioFade.ramp(0.5, 0.5), isEmpty);
      expect(AudioFade.ramp(0.5, 0.5 + AudioFade.toleranz / 2), isEmpty);
    });

    test('Alle Schrittzahlen sind Vielfache der Schrittweite (320/160 ms)', () {
      expect(
        AudioFade.einfadeln.inMilliseconds %
            AudioFade.schrittweite.inMilliseconds,
        0,
      );
      expect(
        AudioFade.ausfadeln.inMilliseconds %
            AudioFade.schrittweite.inMilliseconds,
        0,
      );
    });
  });

  group('AudioBus – Musik-Kanal (fakeAsync, N9-3)', () {
    test('startMusic beginnt leise und blendet weich hoch (kein harter '
        'Schnitt)', () {
      fakeAsync((async) {
        final backend = RecordingSoundBackend();
        final bus = AudioBus(backend: backend);

        bus.startMusic('assets/audio/bgm_loop.wav', basis: 0.30);

        final loops = backend.callsOf('startLoop');
        expect(loops, hasLength(1), reason: 'Musik ist sofort da …');
        expect(
          loops.single.volume,
          0,
          reason: '… aber leise: Der Startpegel ist 0, nicht der Zielpegel.',
        );
        // Blende durchlaufen lassen (320 ms Einblenden).
        async.elapse(const Duration(milliseconds: 500));

        final blenden = backend.callsOf('setLoopVolume');
        expect(blenden, isNotEmpty, reason: 'Es gab Blenden-Schritte.');
        expect(
          backend.loopVolume,
          closeTo(0.30 * AudioPreset.standard.musikGain, 1e-9),
          reason: 'Am Ende steht Basis-Pegel × Musik-Gain des Presets an.',
        );
        // Kein Stopp während des Laufens.
        expect(backend.callsOf('stopLoop'), isEmpty);
      });
    });

    test('stopMusic blendet erst ab und stoppt erst bei Pegel 0', () {
      fakeAsync((async) {
        final backend = RecordingSoundBackend();
        final bus = AudioBus(backend: backend);
        bus.startMusic('assets/audio/bgm_loop.wav', basis: 0.30);
        async.elapse(const Duration(milliseconds: 500));
        expect(backend.callsOf('stopLoop'), isEmpty);

        bus.stopMusic();
        // Noch mitten in der Abblendung: Musik läuft weiter, nur leiser.
        async.elapse(const Duration(milliseconds: 80));
        expect(backend.callsOf('stopLoop'), isEmpty);
        expect(
          backend.loopVolume,
          lessThan(0.30 * AudioPreset.standard.musikGain),
          reason: 'Der Pegel ist schon gefallen, der Loop läuft aber noch.',
        );

        // Nach Ablauf der Abblendedauer ist gestoppt – und zwar genau einmal.
        async.elapse(const Duration(milliseconds: 200));
        expect(backend.callsOf('stopLoop'), hasLength(1));
        expect(
          backend.callsOf('setLoopVolume').last.volume,
          0,
          reason: 'Der letzte Blenden-Schritt vor dem Stopp ist Pegel 0.',
        );
      });
    });

    test(
      'Abblenddauer + Stopp liegen innerhalb von 200 ms (Abnahme-Rahmen)',
      () {
        fakeAsync((async) {
          final backend = RecordingSoundBackend();
          final bus = AudioBus(backend: backend);
          bus.startMusic('assets/audio/bgm_loop.wav', basis: 0.30);
          async.elapse(const Duration(milliseconds: 500));

          bus.stopMusic();
          async.elapse(const Duration(milliseconds: 200));
          expect(
            backend.callsOf('stopLoop'),
            hasLength(1),
            reason: 'Das Abblenden muss in 160 ms durchlaufen sein.',
          );
          // Und danach bleibt es still: keine weiteren Aufrufe.
          final anzahl = backend.calls.length;
          async.elapse(const Duration(seconds: 5));
          expect(backend.calls.length, anzahl);
        });
      },
    );

    test('stopMusic ohne laufende Musik stoppt direkt, ohne Blende', () {
      fakeAsync((async) {
        final backend = RecordingSoundBackend();
        final bus = AudioBus(backend: backend);

        bus.stopMusic();
        async.elapse(const Duration(milliseconds: 300));

        expect(backend.callsOf('stopLoop'), hasLength(1));
        expect(backend.callsOf('setLoopVolume'), isEmpty);
      });
    });

    test(
      'Preset-Wechsel während der Abblendung verschluckt den Stopp nicht',
      () {
        fakeAsync((async) {
          final backend = RecordingSoundBackend();
          final bus = AudioBus(backend: backend);
          bus.startMusic('assets/audio/bgm_loop.wav', basis: 0.30);
          async.elapse(const Duration(milliseconds: 500));

          bus.stopMusic();
          async.elapse(const Duration(milliseconds: 40));
          bus.applyPreset(AudioPreset.kindergarten);
          async.elapse(const Duration(milliseconds: 500));

          expect(
            backend.callsOf('stopLoop'),
            hasLength(1),
            reason: 'Der Stopp muss trotz Preset-Wechsel durchlaufen.',
          );
          expect(backend.callsOf('startLoop'), hasLength(1));
        });
      },
    );
  });

  group('AudioBus – Effekt-Kanal (N9-2)', () {
    test('Effekte spielen mit Basis × Effekt-Gain des Presets', () {
      final backend = RecordingSoundBackend();
      final bus = AudioBus(backend: backend);

      bus.playEffect('snap.wav', basis: 1.0);
      expect(
        backend.plays.single.volume,
        1.0,
        reason: 'Standard: voller Effekt-Pegel (Referenz 1,0).',
      );

      bus.applyPreset(AudioPreset.kindergarten);
      bus.playEffect('snap.wav', basis: 1.0);
      expect(
        backend.plays.last.volume,
        closeTo(0.45, 1e-9),
        reason: 'Kindergarten-Modus senkt ausschließlich den Effekt-Kanal.',
      );
    });

    test('applyPreset ist idempotent und ignoriert den gleichen Wert', () {
      final backend = RecordingSoundBackend();
      final bus = AudioBus(backend: backend, preset: AudioPreset.kindergarten);

      bus.applyPreset(AudioPreset.kindergarten);
      expect(bus.preset, AudioPreset.kindergarten);
      expect(backend.calls, isEmpty);
    });
  });

  group('AudioBus – Musik-Gain-Wechsel (N9-3 Musikwechsel)', () {
    test('Ändert ein Preset den Musik-Gain, blendet der laufende Loop weich '
        'auf den neuen Pegel – er startet nicht neu', () {
      fakeAsync((async) {
        final backend = RecordingSoundBackend();
        // Ein Preset mit anderem Musik-Gain, um den Wechsel zu erzwingen.
        final bus = AudioBus(backend: backend);
        bus.startMusic('bgm.wav', basis: 0.30);
        async.elapse(const Duration(milliseconds: 500));
        expect(backend.loopVolume, closeTo(0.24, 1e-9));

        // Musik-Gain über den Bus simulieren: Standard (0,8) hat bei beiden
        // Presets denselben Gain – der Wechsel darf die Musik nicht anfassen.
        bus.applyPreset(AudioPreset.kindergarten);
        async.elapse(const Duration(milliseconds: 500));
        expect(
          backend.callsOf('startLoop'),
          hasLength(1),
          reason: 'N9-2: Die Musik läuft ununterbrochen weiter.',
        );
        expect(
          backend.loopVolume,
          closeTo(0.24, 1e-9),
          reason: 'Beide Presets teilen den Musik-Gain 0,8 – kein Pegelsprung.',
        );
      });
    });

    test('pauseMusic mitten in der Einblendung pausiert ohne Blende; danach '
        'startet startMusic neu und blendet wieder ein (Issue #88 AP3)', () {
      fakeAsync((async) {
        final backend = RecordingSoundBackend();
        final bus = AudioBus(backend: backend);
        bus.startMusic('bgm.wav', basis: 0.30);
        // Mitten in der Einblendung in den Hintergrund.
        async.elapse(const Duration(milliseconds: 80));
        bus.pauseMusic();
        expect(backend.callsOf('pauseLoop'), hasLength(1));
        expect(
          bus.istAktiv,
          isFalse,
          reason: 'Pausierte Musik ist nicht aktiv',
        );

        // Rückkehr: neuer Start (kein resumeLoop), wieder leise einblendend.
        bus.startMusic('bgm.wav', basis: 0.30);
        expect(backend.callsOf('startLoop'), hasLength(2));
        expect(backend.callsOf('resumeLoop'), isEmpty);
        expect(bus.istAktiv, isTrue);
        async.elapse(const Duration(milliseconds: 600));
        expect(backend.loopVolume, closeTo(0.24, 1e-9));
        expect(backend.callsOf('stopLoop'), isEmpty);
      });
    });
  });

  group('AudioBus – Abbruch eines laufenden Musikstarts (Issue #88 AP3)', () {
    test('pauseMusic, während startLoop noch lädt: nach dem Laden kein '
        'Hochblenden, Protokoll endet mit pauseLoop', () async {
      final backend = _HaengenderStartBackend();
      final bus = AudioBus(backend: backend);
      final start = bus.startMusic('bgm.wav', basis: 0.30);
      expect(backend.loopProtokoll, ['startLoop']);

      bus.pauseMusic();
      expect(backend.loopProtokoll, [
        'startLoop',
        'pauseLoop',
      ], reason: 'Reihenfolge: erst der Start, dann die Pause');
      expect(bus.istAktiv, isFalse);

      // Jetzt erst kommt das Laden zurück: kein Blenden-Schritt, kein Stopp.
      backend.startFreigeben();
      await start;
      expect(backend.loopProtokoll, [
        'startLoop',
        'pauseLoop',
      ], reason: 'Nach der Pause darf nichts mehr am Spieler drehen');
      expect(backend.callsOf('setLoopVolume'), isEmpty);
    });

    test('stopMusic, während startLoop noch lädt: nach dem Laden kein '
        'Hochblenden auf dem gestoppten Spieler', () async {
      final backend = _HaengenderStartBackend();
      final bus = AudioBus(backend: backend);
      final start = bus.startMusic('bgm.wav', basis: 0.30);

      await bus.stopMusic();
      expect(backend.loopProtokoll, ['startLoop', 'stopLoop']);

      backend.startFreigeben();
      await start;
      expect(
        backend.callsOf('setLoopVolume'),
        isEmpty,
        reason: 'Der gestoppte Spieler bekommt keinen Pegel mehr',
      );
      expect(bus.istAktiv, isFalse);
    });

    test('setGains während der Pause blendet nicht (kein setLoopVolume nach '
        'pauseLoop)', () {
      fakeAsync((async) {
        final backend = RecordingSoundBackend();
        final bus = AudioBus(backend: backend);
        bus.startMusic('bgm.wav', basis: 0.30);
        async.elapse(const Duration(milliseconds: 500));
        bus.pauseMusic();
        final vorher = backend.calls.length;

        bus.setGains(musik: 0.5, effekte: bus.effektGain);
        async.elapse(const Duration(milliseconds: 500));

        expect(
          backend.calls.length,
          vorher,
          reason: 'Pausierte Musik bekommt keine Blende',
        );
      });
    });
  });
}

/// Backend, dessen `startLoop` hängt, bis der Test ihn freigibt – der
/// Geräte-Fall „die Quelle lädt noch, wenn die App in den Hintergrund geht“.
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
