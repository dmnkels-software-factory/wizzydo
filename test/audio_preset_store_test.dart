import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/audio/presets.dart';
import 'package:lernolino/audio/sound_backend.dart';
import 'package:lernolino/audio/tone_settings.dart';

import 'helfer/aufzeichnender_fehlerkanal.dart';

/// Unit-Tests der Preset-Persistenz (N9-1: „bleibt gespeichert“).
void main() {
  group('InMemoryAudioPresetStore', () {
    test('schreibt und liest ein Preset (Round-trip)', () async {
      final store = InMemoryAudioPresetStore();
      expect(await store.read(), isNull, reason: 'Früher Zustand: Standard.');

      await store.write(AudioPreset.kindergarten);
      expect(await store.read(), AudioPreset.kindergarten);

      await store.write(AudioPreset.standard);
      expect(await store.read(), AudioPreset.standard);
    });

    test('initialer Wert wird gelesen', () async {
      final store = InMemoryAudioPresetStore(initial: AudioPreset.kindergarten);
      expect(await store.read(), AudioPreset.kindergarten);
    });
  });

  group('FileAudioPresetStore', () {
    late Directory tmp;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('wizzydo_n9_preset');
    });

    tearDown(() async {
      try {
        await tmp.delete(recursive: true);
      } on FileSystemException {
        // Aufräumen ist best effort.
      }
    });

    FileAudioPresetStore storeIn(Directory ordner) =>
        FileAudioPresetStore(verzeichnis: () async => ordner);

    test('speichert über Instanzen hinweg („App-Neustart“)', () async {
      await storeIn(tmp).write(AudioPreset.kindergarten);

      final frischeApp = storeIn(tmp);
      expect(
        await frischeApp.read(),
        AudioPreset.kindergarten,
        reason: 'N9-1: Das Preset überlebt einen Neustart der App-Instanz.',
      );
      expect(
        File('${tmp.path}/${FileAudioPresetStore.dateiName}').existsSync(),
        isTrue,
      );
    });

    test(
      'unbekannter oder beschädigter Inhalt fällt auf null (Standard)',
      () async {
        await File('${tmp.path}/${FileAudioPresetStore.dateiName}')
            .writeAsString('{"preset": "disko"}');
        expect(await storeIn(tmp).read(), isNull);

        await File('${tmp.path}/${FileAudioPresetStore.dateiName}')
            .writeAsString('kein json');
        expect(await storeIn(tmp).read(), isNull);

        await File('${tmp.path}/${FileAudioPresetStore.dateiName}')
            .writeAsString('');
        expect(await storeIn(tmp).read(), isNull);
      },
    );

    test('fehlende Datei liefert null', () async {
      expect(await storeIn(tmp).read(), isNull);
    });

    test('Schlüssel der Presets sind stabil (Persistenz-Vertrag)', () {
      expect(AudioPreset.ausSchluessel('standard'), AudioPreset.standard);
      expect(
        AudioPreset.ausSchluessel('kindergarten'),
        AudioPreset.kindergarten,
      );
      expect(AudioPreset.ausSchluessel(null), isNull);
      expect(AudioPreset.ausSchluessel(''), isNull);
    });
  });

  // Issue #89 AP3 „Erster Start ohne Ton-Einstellungsdatei bleibt still“:
  // Beim ersten Start gibt es `audio_einstellungen.json` noch nicht. Vorher
  // warf `readAsString` eine `FileSystemException`, die wie ein Lesefehler
  // an die Fehlerberichte (Sentry) ging – bei jedem Gerät genau einmal, also
  // pures Rauschen. Jetzt gilt: Datei fehlt → Standard, kein Fehler, keine
  // Meldung (Existenz-Check vor dem Lesen).
  group('Regression Issue #89 AP3: Erster Start ohne Ton-Einstellungsdatei', () {
    /// Frischer, leerer Ordner – so sieht das App-Support-Verzeichnis beim
    /// ersten Start aus (keine `audio_einstellungen.json`).
    late Directory tmp;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('wizzydo_ap3_erster_start');
    });

    tearDown(() async {
      try {
        await tmp.delete(recursive: true);
      } on FileSystemException {
        // Aufräumen ist best effort.
      }
    });

    FileAudioPresetStore storeIn(
      Directory ordner, {
      ToneFehlerMelder? melder,
    }) => FileAudioPresetStore(
      verzeichnis: () async => ordner,
      fehlerMelder: melder,
    );

    test(
      'fehlende Datei beim Laden: Standardwerte, kein Fehler, keine Meldung',
      () async {
        final gemeldet = <String>[];
        final store = storeIn(
          tmp,
          melder: (fehler, stackTrace) => gemeldet.add('$fehler'),
        );

        expect(await store.read(), isNull, reason: 'kein Preset → Standard');
        expect(await store.readSettings(), ToneSettings.standard);
        // Auch der wiederholte Ladevorgang (z. B. zweiter Start ohne Speichern)
        // bleibt still.
        expect(await store.readSettings(), ToneSettings.standard);
        expect(await store.read(), isNull);

        expect(
          gemeldet,
          isEmpty,
          reason:
              'A3.2: Eine fehlende Datei ist kein Fehler – wegen ihr darf '
              'kein Bericht an Sentry gehen (vorher: '
              '"Ton-Einstellungen lesen: FileSystemException …" und '
              '"Ton-Einstellungen lesen (Regler): …").',
        );
      },
    );

    test(
      'fehlende Datei über den Standard-Melder (Verdrahtung wie in der App): '
      'keine Meldung, kein Fehler-Breadcrumb',
      () async {
        final kanal = verwendeAufzeichnendenFehlerkanal();
        // Wie lib/main.dart erzeugt: kein injizierter Melder, Meldungen gingen
        // an meldeGefangenenFehler → aktiver Fehlerkanal (produktiv Sentry).
        final store = storeIn(tmp);

        expect(await store.read(), isNull);
        expect(await store.readSettings(), ToneSettings.standard);

        expect(kanal.meldungen, isEmpty);
        expect(kanal.protokoll, isEmpty, reason: 'auch kein Fehler-Breadcrumb');
      },
    );

    test(
      'App-Pfad: AudioService.ladeTon() beim ersten Start lädt den Standard '
      'ohne Meldung; nach dem Speichern liest die nächste App den Wert',
      () async {
        final kanal = verwendeAufzeichnendenFehlerkanal();

        final ersteApp = AudioService(
          backend: NoopSoundBackend.instance,
          presetStore: storeIn(tmp),
        );
        await ersteApp.ladeTon();
        expect(ersteApp.ton, ToneSettings.standard, reason: 'A3.1: Standard');

        await ersteApp.setTon(ToneSettings(musik: 0.25, effekte: 0.5));
        ersteApp.dispose();

        final zweiteApp = AudioService(
          backend: NoopSoundBackend.instance,
          presetStore: storeIn(tmp),
        );
        addTearDown(zweiteApp.dispose);
        await zweiteApp.ladeTon();
        expect(zweiteApp.ton, ToneSettings(musik: 0.25, effekte: 0.5));

        expect(
          kanal.meldungen,
          isEmpty,
          reason:
              'Weder der erste Start noch das Speichern und Lesen danach '
              'melden etwas.',
        );
      },
    );

    test(
      'Gegenprobe: eine vorhandene, beschädigte Datei wird weiterhin gemeldet',
      () async {
        final gemeldet = <String>[];
        final store = storeIn(
          tmp,
          melder: (fehler, stackTrace) => gemeldet.add('$fehler'),
        );
        await File('${tmp.path}/${FileAudioPresetStore.dateiName}')
            .writeAsString('{kein json');

        expect(await store.read(), isNull);
        expect(await store.readSettings(), ToneSettings.standard);
        expect(gemeldet, hasLength(2));
        expect(gemeldet[0], startsWith('Ton-Einstellungen lesen: '));
        expect(gemeldet[1], startsWith('Ton-Einstellungen lesen (Regler): '));
      },
    );

    test('Datei in einem nicht vorhandenen Verzeichnis gilt ebenfalls als '
        'fehlende Datei (kein Wurf, keine Meldung)', () async {
      final gemeldet = <String>[];
      final store = storeIn(
        Directory('${tmp.path}/gibt_es_nicht'),
        melder: (fehler, stackTrace) => gemeldet.add('$fehler'),
      );

      expect(await store.read(), isNull);
      expect(await store.readSettings(), ToneSettings.standard);
      expect(gemeldet, isEmpty);
    });
  });

  group('Regression Issue #89 AP5: Ton-Einstellungen atomar speichern', () {
    late Directory tmp;
    final alt = ToneSettings(musik: 0.25, effekte: 0.5);
    final neu = ToneSettings(musik: 0.75, effekte: 1);

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('wizzydo_ap5_ton');
    });
    tearDown(() async => tmp.delete(recursive: true));

    File ziel() => File('${tmp.path}/${FileAudioPresetStore.dateiName}');
    File zwischen() =>
        File('${ziel().path}${FileAudioPresetStore.tmpEndung}');
    FileAudioPresetStore store(List<Object> gemeldet) => FileAudioPresetStore(
      verzeichnis: () async => tmp,
      fehlerMelder: (fehler, stackTrace) => gemeldet.add(fehler),
    );

    test('Absturz beim Schreiben: Rest der Zwischendatei liegt da, der alte '
        'Stand gilt, der Rest verschwindet still', () async {
      final gemeldet = <Object>[];
      await store(gemeldet).writeSettings(alt);
      await zwischen().writeAsString('{"musik":0.7');

      expect(await store(gemeldet).readSettings(), alt);
      expect(zwischen().existsSync(), isFalse);
      expect(gemeldet, isEmpty);
    });

    test('Speichern ersetzt den Wert und lässt keine Zwischendatei zurück', () async {
      final gemeldet = <Object>[];
      await store(gemeldet).writeSettings(alt);
      await store(gemeldet).writeSettings(neu);

      expect(await store(gemeldet).readSettings(), neu);
      expect(zwischen().existsSync(), isFalse);
      expect(gemeldet, isEmpty);
    });

    test('Scheitert das Schreiben, bleibt der alte Stand und der Fehler wird '
        'gemeldet', () async {
      final gemeldet = <Object>[];
      await store(gemeldet).writeSettings(alt);
      // Ein Ordner am Platz der Zwischendatei lässt das Schreiben scheitern –
      // auch dann, wenn die Tests mit Administratorrechten laufen.
      await Directory(zwischen().path).create();

      await store(gemeldet).writeSettings(neu);

      expect(gemeldet, hasLength(1));
      expect('${gemeldet.single}', startsWith('Ton-Einstellungen schreiben: '));
      expect(await store(gemeldet).readSettings(), alt);
    });

    test('Schnelle Reglerschübe: Der letzte Wert gewinnt, nichts wird '
        'gemeldet', () async {
      final gemeldet = <Object>[];
      final einer = store(gemeldet);
      await Future.wait([
        for (var i = 0; i <= 20; i++)
          einer.writeSettings(ToneSettings(musik: i / 20, effekte: 0.5)),
      ]);

      expect(
        await einer.readSettings(),
        ToneSettings(musik: 1, effekte: 0.5),
      );
      expect(zwischen().existsSync(), isFalse);
      expect(gemeldet, isEmpty);
    });
  });
}
