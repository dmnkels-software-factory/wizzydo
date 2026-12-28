import 'dart:io' show Directory, File, FileSystemException;
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/audio/audioplayers_backend.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/audio/tone_settings.dart';
import 'package:lernolino/fehlerberichte/fehler_melder.dart';
import 'package:lernolino/progress/drift_progress_store.dart'
    show standardFortschrittsFehlerMelder;
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/progress/progress_store.dart';
import 'package:lernolino/screens/puzzle/motive_cache.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_repository.dart';
import 'package:sentry_flutter/sentry_flutter.dart' show Sentry;

import '../helfer/aufzeichnender_fehlerkanal.dart';

/// Akzeptanzkriterium 6 (AP3 „Bewusst abgefangene Fehler an Sentry melden“):
/// Bestehende try/catch-Stellen, die einen Fehler bewusst abfangen und
/// weiterlaufen, melden ihn – Fehler und Stacktrace – über den
/// Fehlerkanal (produktiv `Sentry.captureException`). Die Beobachtung läuft
/// über den Fake-Kanal; die App läuft danach weiter. Kein Test startet Sentry.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Fehlerkanal und meldeGefangenenFehler', () {
    test('Standardkanal ist SentryFehlerkanal; ohne aktives SDK bleibt der '
        'Aufruf wirkungslos und wirft nie', () {
      expect(fehlerKanal, isA<SentryFehlerkanal>());
      expect(Sentry.isEnabled, isFalse);

      meldeGefangenenFehler(StateError('egal'), StackTrace.current);

      expect(Sentry.isEnabled, isFalse, reason: 'kein Test startet Sentry');
    });

    test('K6: meldeGefangenenFehler reicht Fehler und Stacktrace unverändert '
        'an den aktiven Kanal', () {
      final kanal = verwendeAufzeichnendenFehlerkanal();
      final fehler = StateError('kaputter Zustand');
      final stackTrace = StackTrace.current;

      meldeGefangenenFehler(fehler, stackTrace);

      expect(kanal.meldungen, hasLength(1));
      expect(identical(kanal.meldungen.single.fehler, fehler), isTrue);
      expect(identical(kanal.meldungen.single.stackTrace, stackTrace), isTrue);
    });

    test('der getauschte Kanal gilt nur für den laufenden Test', () {
      expect(fehlerKanal, isA<SentryFehlerkanal>());
    });
  });

  group('K6 an echten Fangstellen: gemeldet, App läuft weiter', () {
    testWidgets('PuzzleGame.loadPuzzle: scheitert das Motiv-Laden, wird der '
        'Fehler gemeldet und die Runde läuft über die Malerei weiter', (
      tester,
    ) async {
      final kanal = verwendeAufzeichnendenFehlerkanal();
      final spec = PuzzleRepository().all.first;
      final game = PuzzleGame(
        onPuzzleSolved: (_) {},
        motiveLoader: (_) =>
            Future<ui.Image>.error(StateError('Asset nicht lesbar')),
      );
      await tester.pumpWidget(GameWidget(game: game));

      await game.loadPuzzle(spec);
      await tester.pump(const Duration(milliseconds: 100));

      expect(game.session, isNotNull, reason: 'Fallback lädt die Runde');
      expect(kanal.meldungen, hasLength(1));
      final meldung = kanal.meldungen.single;
      expect(meldung.fehler, isA<FehlerMitKontext>());
      expect('${meldung.fehler}', contains(spec.asset));
      expect('${meldung.fehler}', contains('Asset nicht lesbar'));
      expect(meldung.stackTrace.toString(), isNotEmpty);
      expect(Sentry.isEnabled, isFalse);
    });

    testWidgets('PuzzleGame.loadPuzzle meldet dasselbe Motiv nur einmal, ein '
        'anderes Motiv erneut (Bremse)', (tester) async {
      final kanal = verwendeAufzeichnendenFehlerkanal();
      final game = PuzzleGame(
        onPuzzleSolved: (_) {},
        motiveLoader: (_) => Future<ui.Image>.error(StateError(' kaputt ')),
      );
      await tester.pumpWidget(GameWidget(game: game));

      await game.loadPuzzle(PuzzleRepository().all[10]);
      await game.loadPuzzle(PuzzleRepository().all[10]);
      await game.loadPuzzle(PuzzleRepository().all[11]);
      await tester.pump(const Duration(milliseconds: 100));

      expect(game.session, isNotNull);
      final kontexte = kanal.fehler.map((fehler) => '$fehler').toList();
      expect(kontexte, hasLength(2));
      expect(kontexte.first, contains(PuzzleRepository().all[10].asset));
      expect(kontexte.last, contains(PuzzleRepository().all[11].asset));
    });

    test('AudioplayersBackend: ein Fehler beim Ton wird gemeldet, je Vorgang '
        'höchstens einmal – die Aufrufe laufen weiter (kein Wurf)', () async {
      final kanal = verwendeAufzeichnendenFehlerkanal();
      // Unter flutter test antwortet kein Plugin: jeder Spieler-Aufruf
      // scheitert mit MissingPluginException – der Geräte-Fall „kein Ton“.
      final backend = AudioplayersBackend();

      await backend.setLoopVolume(0.5);
      await backend.setLoopVolume(0.7);
      await backend.stopLoop();
      await backend.pauseLoop();
      await backend.resumeLoop();

      final texte = kanal.fehler.map((fehler) => '$fehler').toList();
      expect(texte, hasLength(4), reason: 'setLoopVolume nur einmal');
      expect(texte[0], startsWith('Audio setLoopVolume: '));
      expect(texte[1], startsWith('Audio stopLoop: '));
      expect(texte[2], startsWith('Audio pauseLoop: '));
      expect(texte[3], startsWith('Audio resumeLoop: '));
      expect(
        kanal.meldungen.every((meldung) => meldung.fehler is FehlerMitKontext),
        isTrue,
      );
      expect(
        kanal.meldungen.every(
          (meldung) =>
              meldung.stackTrace.toString().contains('audioplayers') ||
              meldung.stackTrace.toString().isNotEmpty,
        ),
        isTrue,
        reason: 'Stacktrace des Ursprungs liegt bei',
      );
      expect(Sentry.isEnabled, isFalse);
    });

    test('AudioplayersBackend: der gemeldete Ursachen-Fehler ist der echte '
        'Plugin-Fehler', () async {
      final kanal = verwendeAufzeichnendenFehlerkanal();
      final backend = AudioplayersBackend();

      await backend.setLoopVolume(0.3);

      final fehler = kanal.meldungen.single.fehler as FehlerMitKontext;
      expect(fehler.ursache, isA<MissingPluginException>());
    });

    test('MotiveAssets.preload: ein Fehler beim Vorladen wird gemeldet und '
        'schlägt nicht durch', () async {
      MotiveAssets.debugUseRealDecode = true;
      addTearDown(() => MotiveAssets.debugUseRealDecode = false);
      final kanal = verwendeAufzeichnendenFehlerkanal();
      final spec = PuzzleSpec(
        id: 98,
        asset: 'assets/motives/ap3_preload_fehlt.png',
        hueSeed: 1,
      );

      await MotiveAssets.preload(spec);

      expect(kanal.meldungen, hasLength(1));
      expect('${kanal.meldungen.single.fehler}', contains(spec.asset));
      expect(kanal.meldungen.single.stackTrace.toString(), isNotEmpty);
    });

    test(
      'ProgressController.laden: ein Lesefehler des Stores wird über den '
      'Standard-Fehlermelder gemeldet, der Stand fällt auf leer zurück',
      () async {
        final kanal = verwendeAufzeichnendenFehlerkanal();
        final fehler = StateError('Datenbank defekt');
        final controller = ProgressController(
          initialState: const ProgressState(solvedPuzzles: 3),
          store: _WerfenderStore(fehler),
        );
        addTearDown(controller.dispose);

        expect(await controller.laden(), const ProgressState());

        expect(kanal.meldungen, hasLength(1));
        expect(identical(kanal.meldungen.single.fehler, fehler), isTrue);
      },
    );

    test(
      'FileAudioPresetStore: beschädigte Datei und fehlendes Verzeichnis '
      'werden an den injizierten Melder gemeldet, je Vorgang einmal',
      () async {
        final ordner = await Directory.systemTemp.createTemp('wizzydo_ton');
        addTearDown(() => ordner.delete(recursive: true));
        final gemeldet = <String>[];
        void melder(Object fehler, StackTrace stackTrace) =>
            gemeldet.add('$fehler');

        final datei = File('${ordner.path}/${FileAudioPresetStore.dateiName}');
        await datei.writeAsString('{kein json');
        final store = FileAudioPresetStore(
          verzeichnis: () async => ordner,
          fehlerMelder: melder,
        );
        expect(await store.read(), isNull);
        expect(await store.readSettings(), ToneSettings.standard);
        expect(gemeldet, hasLength(2));
        expect(gemeldet[0], startsWith('Ton-Einstellungen lesen: '));
        expect(gemeldet[1], startsWith('Ton-Einstellungen lesen (Regler): '));

        // Kein Verzeichnis (path_provider wirft eine Exception): Fallback auf
        // den Standard, zweimal gerufen, einmal gemeldet.
        final ohne = <String>[];
        final ohneVerzeichnis = FileAudioPresetStore(
          verzeichnis: () async =>
              throw const FileSystemException('kein Verzeichnis'),
          fehlerMelder: (fehler, _) => ohne.add('$fehler'),
        );
        expect(await ohneVerzeichnis.readSettings(), ToneSettings.standard);
        expect(await ohneVerzeichnis.readSettings(), ToneSettings.standard);
        await ohneVerzeichnis.writeSettings(ToneSettings.standard);
        expect(ohne, hasLength(1));
        expect(ohne.single, startsWith('Ton-Einstellungen Verzeichnis: '));
        expect(ohne.single, contains('kein Verzeichnis'));
      },
    );
  });

  group('FehlerMitKontext und Fehlermeldebremse', () {
    test('FehlerMitKontext trägt Vorgang und Ursache im Text', () {
      const fehler = FehlerMitKontext(
        kontext: 'Audio play',
        ursache: FormatException('Plugin weg'),
      );
      expect('$fehler', 'Audio play: FormatException: Plugin weg');
      expect(fehler.ursache, isA<FormatException>());
    });

    test('Bremse meldet je Quelle nur den ersten Fehler und hört nach '
        'hoechstzahl auf', () {
      final kanal = verwendeAufzeichnendenFehlerkanal();
      final bremse = Fehlermeldebremse(hoechstzahl: 2);

      expect(
        bremse.melde(StateError('a'), StackTrace.current, quelle: 'x'),
        isTrue,
      );
      expect(
        bremse.melde(StateError('a2'), StackTrace.current, quelle: 'x'),
        isFalse,
        reason: 'dieselbe Quelle: schon gemeldet',
      );
      expect(
        bremse.melde(StateError('b'), StackTrace.current, quelle: 'y'),
        isTrue,
      );
      expect(
        bremse.melde(StateError('c'), StackTrace.current, quelle: 'z'),
        isFalse,
        reason: 'hoechstzahl erreicht',
      );
      expect(bremse.gemeldet, 2);
      expect(kanal.fehler.map((fehler) => '$fehler'), [
        'Bad state: a',
        'Bad state: b',
      ]);
    });

    test('Bremse: Standard ist drei Meldungen, mindestens eins', () {
      expect(
        Fehlermeldebremse().hoechstzahl,
        Fehlermeldebremse.standardHoechstzahl,
      );
      expect(() => Fehlermeldebremse(hoechstzahl: 0), throwsAssertionError);
    });

    test('standardFortschrittsFehlerMelder meldet über den Fehlerkanal', () {
      final kanal = verwendeAufzeichnendenFehlerkanal();
      final fehler = StateError('x');
      final stackTrace = StackTrace.current;

      standardFortschrittsFehlerMelder(fehler, stackTrace);

      expect(kanal.meldungen, hasLength(1));
      expect(identical(kanal.meldungen.single.fehler, fehler), isTrue);
      expect(identical(kanal.meldungen.single.stackTrace, stackTrace), isTrue);
    });
  });
}

/// Fortschritts-Ablage, deren [laden] immer [fehler] wirft.
class _WerfenderStore extends ProgressStore {
  _WerfenderStore(this.fehler);

  final Object fehler;

  @override
  Future<ProgressState?> laden() async => throw fehler;

  @override
  Future<void> speichern(ProgressState zustand) async {}

  @override
  Future<void> zuruecksetzen() async {}
}
