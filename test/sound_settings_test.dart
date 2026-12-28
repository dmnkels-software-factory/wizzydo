import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/audio/presets.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';

import 'audio_test_doubles.dart';
import 'helfer/sperre_helfer.dart';

/// Widget-Tests der Ton-Einstellungen (N9-1/N9-2).
///
/// Gepumpt wird die echte App-Wurzel mit Recording-Backend und In-Memory-
/// Store. Der Ablauf entspricht der Bedienung: langes Drücken auf den
/// Lautsprecher-Knopf (`touch-ton` der Kopfleiste, seit dem Bilderbuch-
/// Upgrade AP1) öffnet seit Issue #85 AP2 zuerst die Erwachsenen-Sperre und
/// hinter ihr das Panel, das Antippen des Segments
/// „Kindergarten-Modus“ wirkt sofort – nachweisbar am nächsten Effekt –
/// und bleibt über einen App-Neustart (gleicher Store) gespeichert.
void main() {
  late RecordingSoundBackend backend;
  late InMemoryAudioPresetStore store;

  const Key tonKnopf = ValueKey<String>('touch-ton');
  const Key homePuzzle = ValueKey<String>('home-puzzle');

  /// Öffnet den Eltern-Bereich wie ein Elternteil (Issue #85 AP2): Langer
  /// Druck auf den Lautsprecher öffnet die Sperre, die gelöste Aufgabe das
  /// Sheet.
  Future<void> oeffneElternbereich(WidgetTester tester) async {
    await tester.longPress(find.byKey(tonKnopf));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(SperreKeys.dialog), findsOneWidget);
    await loeseSperre(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  /// Startet die App und öffnet das Puzzle (Karte „Puzzeln“). Über
  /// [schluessel] lässt sich ein echter „Neustart“ erzwingen (frischer
  /// Zustand, gleicher Store).
  Future<void> pumpApp(WidgetTester tester, {Key? schluessel}) async {
    tester.view.physicalSize = const Size(520 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      LernolinoApp(key: schluessel, soundBackend: backend, presetStore: store),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(homePuzzle));
    await tester.pump(const Duration(milliseconds: 800));
  }

  PuzzleGame gameOf(WidgetTester tester) {
    final widget = tester.widget<GameWidget>(
      find.byWidgetPredicate((w) => w is GameWidget),
    );
    return widget.game! as PuzzleGame;
  }

  Future<void> zieheTeilZuSlot(
    WidgetTester tester,
    PuzzleGame game,
    int pieceId,
    int slotIndex,
  ) async {
    final piece = game.pieces[pieceId];
    final slot = game.slots[slotIndex];
    final renderBox = tester.renderObject(
      find.byWidgetPredicate((w) => w is GameWidget),
    ) as RenderBox;
    final origin = renderBox.localToGlobal(Offset.zero);
    final from = origin + piece.absoluteCenter.toOffset();
    final to = origin + slot.slotCenter.toOffset();
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveBy(to - from);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 80));
  }

  setUp(() {
    backend = RecordingSoundBackend();
    store = InMemoryAudioPresetStore();
  });

  testWidgets(
    'N9-1: Langes Drücken auf den Lautsprecher öffnet die Presets; der '
    'Wechsel zu „Kindergarten-Modus“ wirkt sofort (nächster Effekt leiser) '
    'und bleibt gespeichert',
    (tester) async {
      await pumpApp(tester);
      final game = gameOf(tester);

      // Vorbedingung: Standard-Preset, Effekt in voller Lautstärke.
      await zieheTeilZuSlot(tester, game, 0, 0);
      expect(backend.plays.single.volume, AudioService.effectVolume);

      // Einstellungen öffnen (Eltern-Weg: langes Drücken, Sperre, Sheet).
      await oeffneElternbereich(tester);
      expect(find.text('Lautstärke'), findsOneWidget);
      expect(find.text(AudioPreset.standard.titel), findsOneWidget);
      expect(find.text(AudioPreset.kindergarten.titel), findsOneWidget);

      // Segment antippen: sofort wirksam, ohne die Musik zu unterbrechen.
      await tester.tap(find.text(AudioPreset.kindergarten.titel));
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        backend.callsOf('startLoop'),
        hasLength(1),
        reason: 'N9-2: Die Musik läuft ununterbrochen weiter.',
      );
      expect(backend.callsOf('stopLoop'), isEmpty);
      expect(
        await store.read(),
        AudioPreset.kindergarten,
        reason: 'N9-1: Auswahl bleibt gespeichert.',
      );

      // Panel schließen und den nächsten Effekt am Spiel prüfen.
      await tester.tapAt(const Offset(10, 100));
      await tester.pump(const Duration(milliseconds: 300));
      await zieheTeilZuSlot(tester, game, 1, 1);
      expect(
        backend.plays.last.volume,
        closeTo(0.45, 1e-9),
        reason: 'Der nächste Einrast-Ton ist im Kindergarten-Modus leiser.',
      );
    },
  );

  testWidgets(
    'N9-1: Das gespeicherte Preset gilt nach einem „App-Neustart“ weiter',
    (tester) async {
      await pumpApp(tester);
      await oeffneElternbereich(tester);
      await tester.tap(find.text(AudioPreset.kindergarten.titel));
      await tester.pump(const Duration(milliseconds: 200));
      expect(await store.read(), AudioPreset.kindergarten);
      // Sheet schließen, damit die Spielfläche wieder frei ist.
      await tester.tapAt(const Offset(10, 100));
      await tester.pump(const Duration(milliseconds: 300));

      // „Neustart“: neue App-Instanz mit demselben Store (Schlüssel-Mechanik
      // wie starteApp(schluessel:) der Abnahme-Helfer).
      await pumpApp(tester, schluessel: const ValueKey<String>('app-neustart'));
      final game = gameOf(tester);
      await zieheTeilZuSlot(tester, game, 0, 0);
      expect(
        backend.plays.single.volume,
        closeTo(0.45, 1e-9),
        reason: 'Nach dem Neustart ist der Kindergarten-Modus noch aktiv.',
      );
    },
  );

  testWidgets(
    'N9-2: Die Segmente sind große Touch-Flächen (≥ 48 dp) und überlappen '
    'nicht',
    (tester) async {
      await pumpApp(tester);
      await oeffneElternbereich(tester);

      final standard = tester.getRect(
        find.byKey(const ValueKey<String>('sound-preset-standard')),
      );
      expect(standard.height, greaterThanOrEqualTo(48));
      expect(standard.width, greaterThanOrEqualTo(48));

      final kindergarten = tester.getRect(
        find.byKey(const ValueKey<String>('sound-preset-kindergarten')),
      );
      expect(kindergarten.height, greaterThanOrEqualTo(48));
      expect(kindergarten.width, greaterThanOrEqualTo(48));
      expect(
        standard.overlaps(kindergarten),
        isFalse,
        reason: 'Segmente überlappen nicht.',
      );

      // Zurückwechseln auf Standard ist jederzeit möglich und wirkt sofort.
      await tester.tap(
        find.byKey(const ValueKey<String>('sound-preset-kindergarten')),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(
        find.byKey(const ValueKey<String>('sound-preset-standard')),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(await store.read(), AudioPreset.standard);

      final game = gameOf(tester);
      await tester.tapAt(const Offset(10, 100));
      await tester.pump(const Duration(milliseconds: 300));
      await zieheTeilZuSlot(tester, game, 0, 0);
      expect(backend.plays.last.volume, AudioService.effectVolume);
    },
  );
}
