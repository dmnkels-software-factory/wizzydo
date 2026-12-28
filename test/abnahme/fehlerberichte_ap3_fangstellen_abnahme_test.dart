import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/fehlerberichte/fehler_melder.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/progress/progress_store.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_repository.dart';
import 'package:material_ui/material_ui.dart' show AlertDialog, SnackBar;
import 'package:sentry_flutter/sentry_flutter.dart' show Sentry;

import '../golden/golden_helfer.dart';
import '../helfer/aufzeichnender_fehlerkanal.dart';
import 'abnahme_helfer.dart';

/// Abnahme AP3 – „Bewusst abgefangene Fehler an Sentry melden“ (Spezifikation
/// „Fehlerberichte an Sentry“, PR #78). Kriterium dieses Pakets:
///
/// 6. „Bestehende try/catch-Stellen, die einen Fehler bewusst abfangen und
///    weiterlaufen, melden ihn per Sentry.captureException: Ein Test löst an
///    mindestens einer solcher Stelle einen Fehler aus und beobachtet die
///    Meldung über einen Fake-Hub; die App läuft weiter.“
///
/// Ablauf wie ihn ein Nutzer erlebt: Die App öffnen und puzzeln – während
/// dessen scheitert auf dem „Tablet“ etwas, das die App bewusst abfängt: ein
/// Puzzlemotiv, dessen Datei nicht lesbar ist (beschädigtes Asset), und ein
/// defekter Fortschrittsspeicher. Beobachtet wird über den gemeinsamen
/// Fake-Kanal (Entwurf: `AufzeichnenderFehlerkanal`, die Stelle des
/// Fake-Hubs – der produktive `SentryFehlerkanal` meldet an genau diese
/// Schnittstelle `Sentry.captureException`). Das Kind merkt nichts: Die Runde
/// läuft weiter, lässt sich lösen, die Belohnung kommt, „Weiter“ lädt die
/// nächste Runde; kein Dialog, kein Absturz.
///
/// Kein Test startet Sentry: `Sentry.isEnabled` bleibt falsch, die Meldungen
/// gehen nur an den Fake.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Lenovo M10 Plus (800×1280 dp) – Tablet-Format der Zielgeräte für die
  /// Bildschirmfotos.
  const tablet = Size(800, 1280);

  void stelleTabletEin(WidgetTester tester) {
    tester.view.physicalSize = tablet * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> bildschirmfoto(
    WidgetTester tester,
    Finder wurzel,
    String name,
  ) async {
    Directory('build/abnahme-bilder').createSync(recursive: true);
    final vorher = autoUpdateGoldenFiles;
    autoUpdateGoldenFiles = true;
    try {
      await expectLater(
        wurzel,
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } finally {
      autoUpdateGoldenFiles = vorher;
    }
  }

  /// Der Stacktrace einer Meldung (Text), zum Prüfen auf echten Inhalt.
  String stacktraceText(Fehlermeldung meldung) => meldung.stackTrace.toString();

  /// Alle Meldungen des Fake-Hubs, deren Fehlertext [text] enthält.
  List<Fehlermeldung> meldungenZu(
    AufzeichnenderFehlerkanal kanal,
    String text,
  ) => kanal.meldungen.where((m) => '${m.fehler}'.contains(text)).toList();

  /// Alle Fehlertexte des Fake-Hubs in einer Zeile – für die Ausgabe in
  /// Expectations.
  String protokoll(AufzeichnenderFehlerkanal kanal) =>
      kanal.meldungen.map((m) => '${m.fehler}').join(' | ');

  /// Fehlerberichte sind unsichtbar (Entwurf Abschnitt 4): kein Dialog, kein
  /// Toast, keine Ladeanzeige – nichts, was das Kind unterbricht.
  void erwarteKeineFehlerOberflaeche(WidgetTester tester) {
    expect(
      find.byType(SnackBar),
      findsNothing,
      reason: 'Die Meldung darf für das Kind nicht sichtbar sein.',
    );
    expect(
      find.byType(AlertDialog),
      findsNothing,
      reason: 'Die Meldung darf keinen Dialog öffnen.',
    );
    expect(
      find.textContaining('Fehler'),
      findsNothing,
      reason: 'Kein Fehlertext in der Oberfläche.',
    );
    expect(
      tester.takeException(),
      isNull,
      reason: 'Der abgefangene Fehler darf nicht durchschlagen.',
    );
  }

  setUpAll(ladeBilderbuchSchriften);

  group('FB-AP3-6', () {
    testWidgets(
      'FB-AP3-6a: Puzzlemotiv auf dem Tablet nicht lesbar → der Fehler wird '
      'mit Asset-Pfad und Stacktrace gemeldet, die Runde läuft über die '
      'Malerei weiter → lösen → „Super gemacht!“ → „Weiter“ → nächste Runde',
      (tester) async {
        stelleTabletEin(tester);
        // Der Fake-Hub an Stelle von Sentry.captureException.
        final kanal = verwendeAufzeichnendenFehlerkanal();

        await starteApp(tester);
        await oeffnePuzzle(tester);
        final game = spielVon(tester);
        expect(game.session, isNotNull, reason: 'Erste Runde ist geladen.');
        expect(kanal.meldungen, isEmpty, reason: 'Bisher ist nichts falsch.');

        // Der Gerätefehler: Das Motiv der laufenden Runde ist auf dem Tablet
        // nicht lesbar (beschädigte/fehlende Datei). Die Runde der echten App
        // lädt ein Motiv, dessen Datei fehlt – derselbe Lade-Aufruf, den auch
        // „Weiter“ auslöst.
        const defekt = PuzzleSpec(
          id: 1,
          asset: 'assets/motives/ap3_auf_dem_tablet_defekt.webp',
          hueSeed: 1,
        );
        await game.loadPuzzle(defekt);
        await tester.pump(const Duration(milliseconds: 100));

        // Die Meldung ist beim Fake-Hub angekommen: der Fehler mit dem
        // technischen Kontext (Asset-Pfad), die Ursache und ein Stacktrace.
        final meldungen = meldungenZu(kanal, defekt.asset);
        expect(
          meldungen,
          hasLength(1),
          reason:
              'Der abgefangene Fehler muss genau einmal gemeldet werden. '
              'Meldungen: ${protokoll(kanal)}',
        );
        final fehler = meldungen.single.fehler;
        expect(fehler, isA<FehlerMitKontext>());
        expect(
          (fehler as FehlerMitKontext).ursache,
          isA<FileSystemException>(),
        );
        expect(
          stacktraceText(meldungen.single),
          isNot(StackTrace.empty.toString()),
          reason: 'Der Stacktrace der Fangstelle liegt bei.',
        );
        expect(stacktraceText(meldungen.single), contains('loadPuzzle'));
        expect(
          Sentry.isEnabled,
          isFalse,
          reason: 'Kein echtes Sentry im Test.',
        );

        // Die App läuft weiter: Die Runde ist mit dem Not-Fallback (Malerei)
        // geladen, alle 9 Teile liegen in der Ablage, nichts hängt.
        expect(
          game.session,
          isNotNull,
          reason: 'Runde läuft weiter (Fallback)',
        );
        expect(game.session!.spec.asset, defekt.asset);
        expect(game.pieces, hasLength(9));
        expect(game.placedCount, 0);
        expect(game.phase.value, RoundPhase.playing);
        erwarteKeineFehlerOberflaeche(tester);
        expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);

        await dekodiereBilder(tester);
        await bildschirmfoto(
          tester,
          find.byType(LernolinoApp),
          'ap3-puzzlemotiv-defekt-runde-laeuft-weiter',
        );

        // Das Kind spielt die Runde ganz normal zu Ende.
        await lostPuzzleDurchTouch(tester, game);
        expect(game.placedCount, 9);
        expect(game.phase.value, RoundPhase.celebrating);
        await erwarteBelohnungsOverlay(
          tester,
          erwartetesTeil: 1,
          erwarteterTitel: 'Super gemacht!',
        );
        erwarteKeineFehlerOberflaeche(tester);

        await dekodiereBilder(tester);
        await bildschirmfoto(
          tester,
          find.byType(LernolinoApp),
          'ap3-puzzlemotiv-defekt-beloehnung',
        );

        // „Weiter“ lädt die nächste Runde – wieder spielbar.
        await tippeWeiter(tester);
        await tester.pump(const Duration(milliseconds: 800));
        expect(game.session, isNotNull);
        expect(game.session!.spec.id, 2, reason: 'Nächstes Motiv.');
        expect(game.placedCount, 0);
        expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);
        final zweites = game.pieces.firstWhere((p) => !p.placed);
        await zieheTeilZuSlot(tester, game, zweites.pieceId, zweites.pieceId);
        expect(game.placedCount, 1, reason: 'Auch die nächste Runde läuft.');

        // Nach wie vor genau eine Meldung für das defekte Motiv.
        expect(meldungenZu(kanal, defekt.asset), hasLength(1));
        erwarteKeineFehlerOberflaeche(tester);
        expect(Sentry.isEnabled, isFalse);
      },
    );

    testWidgets(
      'FB-AP3-6b: Fortschrittsspeicher auf dem Tablet defekt → Fehler beim '
      'Start und beim Speichern gemeldet, die App startet und läuft weiter: '
      'Puzzeln → lösen → Belohnung → „Weiter“; Neustart geht auch',
      (tester) async {
        stelleTabletEin(tester);
        // Der Fake-Hub an Stelle von Sentry.captureException.
        final kanal = verwendeAufzeichnendenFehlerkanal();
        final store = _DefekterStore();
        const leseFehler = 'Datenbank defekt';

        // App öffnen – der Fortschrittsspeicher (SQLite-Datei) ist beschädigt.
        await tester.pumpWidget(LernolinoApp(progressStore: store));
        await tester.pump(const Duration(milliseconds: 400));

        erwarteHomeScreen(tester);
        final startMeldungen = meldungenZu(kanal, leseFehler);
        expect(
          startMeldungen,
          hasLength(1),
          reason:
              'Der Lesefehler beim Start muss genau einmal gemeldet werden. '
              'Meldungen: ${protokoll(kanal)}',
        );
        expect(
          identical(startMeldungen.single.fehler, _DefekterStore.fehler),
          isTrue,
          reason: 'Der abgefangene Fehler selbst wird gemeldet.',
        );
        expect(stacktraceText(startMeldungen.single), isNotEmpty);
        expect(
          stacktraceText(startMeldungen.single),
          contains('laden'),
          reason: 'Stacktrace der Fangstelle (ProgressController.laden).',
        );
        erwarteKeineFehlerOberflaeche(tester);
        expect(Sentry.isEnabled, isFalse);

        // Das Kind puzzelt ganz normal – jedes Speichern scheitert, die App
        // läuft weiter.
        await oeffnePuzzle(tester);
        final game = spielVon(tester);
        expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
        await lostPuzzleDurchTouch(tester, game);
        expect(game.placedCount, 9);
        await erwarteBelohnungsOverlay(
          tester,
          erwartetesTeil: 1,
          erwarteterTitel: 'Super gemacht!',
        );
        await tester.pump(const Duration(milliseconds: 100));
        final speicherMeldungen = meldungenZu(kanal, leseFehler);
        expect(
          speicherMeldungen,
          hasLength(2),
          reason:
              'Lesen beim Start und Speichern nach dem Lösen: beide '
              'abgefangen und gemeldet. Meldungen: ${protokoll(kanal)}',
        );
        expect(
          speicherMeldungen.every((m) => stacktraceText(m).isNotEmpty),
          isTrue,
        );
        erwarteKeineFehlerOberflaeche(tester);

        await tippeWeiter(tester);
        await tester.pump(const Duration(milliseconds: 800));
        expect(game.session!.spec.id, 2);
        expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);
        erwarteKeineFehlerOberflaeche(tester);

        // App neu öffnen (frischer Widget-Baum, derselbe defekte Speicher):
        // Die App startet wieder, der Lesefehler wird erneut gemeldet.
        await tester.pumpWidget(
          LernolinoApp(key: const ValueKey('neustart'), progressStore: store),
        );
        await tester.pump(const Duration(milliseconds: 400));
        erwarteHomeScreen(tester);
        expect(
          meldungenZu(kanal, leseFehler),
          hasLength(3),
          reason:
              'Auch beim Neustart wird der Lesefehler gemeldet. '
              'Meldungen: ${protokoll(kanal)}',
        );
        erwarteKeineFehlerOberflaeche(tester);
        expect(Sentry.isEnabled, isFalse);

        await dekodiereBilder(tester);
        await bildschirmfoto(
          tester,
          find.byType(LernolinoApp),
          'ap3-fortschritt-defekt-neustart-home',
        );
      },
    );
  });
}

/// Fortschritts-Ablage eines Tablets, dessen Speicher beschädigt ist: Lesen
/// und Speichern werfen – die echte Fangstelle (`ProgressController.laden`
/// bzw. `_einreihen`) fängt das ab.
class _DefekterStore extends ProgressStore {
  static const Object fehler = _SpeicherDefekt();

  @override
  Future<ProgressState?> laden() async => throw fehler;

  @override
  Future<void> speichern(ProgressState zustand) async => throw fehler;

  @override
  Future<void> zuruecksetzen() async => throw fehler;
}

class _SpeicherDefekt implements Exception {
  const _SpeicherDefekt();

  @override
  String toString() => 'Datenbank defekt';
}
