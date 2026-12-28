import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/audio/presets.dart';
import 'package:lernolino/audio/tone_settings.dart';

/// Unit-Tests der Ton-Einstellungen (AP10, Design „ToneSettings“): Werte
/// zwischen 0 und 1, Presets als Wertepaare, Speicherform abwärtskompatibel
/// zur bisherigen Preset-Datei (keine Änderung an der Ablage-Struktur).
void main() {
  group('ToneSettings', () {
    test('Werte werden auf 0 … 1 begrenzt, NaN wird 0', () {
      expect(ToneSettings(musik: 1.5, effekte: -0.2).musik, 1.0);
      expect(ToneSettings(musik: 1.5, effekte: -0.2).effekte, 0.0);
      expect(ToneSettings(musik: double.nan, effekte: 0.5).musik, 0.0);
      expect(ToneSettings.prozent(0.456), 46);
    });

    test('Standard und Kindergarten sind die Wertepaare der Presets', () {
      expect(ToneSettings.standard.musik, AudioPreset.standard.musikGain);
      expect(ToneSettings.standard.effekte, AudioPreset.standard.effektGain);
      expect(
        ToneSettings.kindergarten.effekte,
        AudioPreset.kindergarten.effektGain,
      );
      expect(ToneSettings.standard.preset, AudioPreset.standard);
      expect(ToneSettings.kindergarten.preset, AudioPreset.kindergarten);
      expect(ToneSettings.standard.ist(AudioPreset.standard), isTrue);
      expect(ToneSettings.standard.ist(AudioPreset.kindergarten), isFalse);
    });

    test('Ein verschobener Regler ergibt eine eigene Einstellung ohne Preset',
        () {
      final eigene = ToneSettings.standard.copyWith(effekte: 0.6);
      expect(eigene.musik, ToneSettings.standard.musik);
      expect(eigene.effekte, 0.6);
      expect(eigene.preset, isNull);
      expect(AudioPreset.ausGains(0.8, 1.0), AudioPreset.standard);
      expect(AudioPreset.ausGains(0.8, 0.45 + 1e-9), AudioPreset.kindergarten);
      expect(AudioPreset.ausGains(0.3, 1.0), isNull);
      expect(eigene == ToneSettings(musik: 0.8, effekte: 0.6), isTrue);
      expect(
        eigene.hashCode,
        ToneSettings(musik: 0.8, effekte: 0.6).hashCode,
      );
    });

    test('Speicherform: Regler plus Preset-Schlüssel, alte Dateien gelten',
        () {
      final json = ToneSettings.standard.copyWith(musik: 0.5).toJson();
      expect(json['musik'], 0.5);
      expect(json['effekte'], 1.0);
      expect(json['preset'], 'standard');

      final gelesen = ToneSettings.ausJson(json)!;
      expect(gelesen.musik, 0.5);
      expect(gelesen.preset, isNull);

      // Datei einer früheren Version (nur Preset): Werte des Presets.
      final alt = ToneSettings.ausJson({'preset': 'kindergarten'})!;
      expect(alt, ToneSettings.kindergarten);
      expect(ToneSettings.ausJson({'preset': 'disko'}), isNull);
      expect(ToneSettings.ausJson('kein json'), isNull);
      expect(ToneSettings.ausJson({'musik': 'x', 'effekte': 1}), isNull);
    });
  });

  group('AudioPresetStore (Ton-Einstellungen)', () {
    test('InMemory: Reglerwerte überleben das Lesen, read() meldet das Preset',
        () async {
      final store = InMemoryAudioPresetStore();
      expect(await store.readSettings(), ToneSettings.standard);
      final eigene = ToneSettings(musik: 0.3, effekte: 0.6);
      await store.writeSettings(eigene);
      expect(await store.readSettings(), eigene);
      expect(await store.read(), isNull, reason: 'Eigenes Wertepaar');
      await store.writeSettings(ToneSettings.kindergarten);
      expect(await store.read(), AudioPreset.kindergarten);
    });

    test('File: Reglerwerte überleben den Neustart, alte Dateien werden '
        'gelesen, Uraltes fällt auf den Standard', () async {
      final tmp = await Directory.systemTemp.createTemp('wizzydo_ap10');
      addTearDown(() => tmp.delete(recursive: true));
      FileAudioPresetStore storeIn() =>
          FileAudioPresetStore(verzeichnis: () async => tmp);

      await storeIn().writeSettings(ToneSettings(musik: 0.25, effekte: 0.5));
      expect(
        await storeIn().readSettings(),
        ToneSettings(musik: 0.25, effekte: 0.5),
      );
      expect(
        File('${tmp.path}/${FileAudioPresetStore.dateiName}').existsSync(),
        isTrue,
      );

      await File('${tmp.path}/${FileAudioPresetStore.dateiName}')
          .writeAsString('{"preset": "kindergarten"}');
      expect(await storeIn().readSettings(), ToneSettings.kindergarten);

      await File('${tmp.path}/${FileAudioPresetStore.dateiName}')
          .writeAsString('{"preset": "disko"}');
      expect(await storeIn().readSettings(), ToneSettings.standard);
      expect(await storeIn().read(), isNull);

      await File('${tmp.path}/${FileAudioPresetStore.dateiName}')
          .writeAsString('kaputt');
      expect(await storeIn().readSettings(), ToneSettings.standard);
    });
  });
}
