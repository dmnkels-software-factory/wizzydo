import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/untere_navigation.dart';

import 'audio_test_doubles.dart';

/// Widget-Tests des Lautsprecher-Knopfs (N6, Anforderungen 5–6; seit dem
/// Bilderbuch-Upgrade AP1 der runde Knopf `touch-ton` der Kopfleiste): in
/// jedem Bereich sichtbar und jederzeit erreichbar, Touch-Fläche ≥ 72 dp,
/// oben rechts ohne Verdeckung von Spielfläche oder Navigation.
///
/// Portrait-Fenster wie in den Abnahme-Tests (520 × 915): Unter der
/// Ersatzschrift Ahem (rund doppelt so breite Metriken) läuft die
/// Navigationsleiste bei exakt 412 dp über – die Geometrie des Knopfs
/// selbst ist davon unberührt (Position oben rechts, ≥ 72 dp).
void main() {
  const Key tonKnopf = ValueKey<String>('touch-ton');
  const Key homePuzzle = ValueKey<String>('home-puzzle');
  const Key navBuch = ValueKey<String>('touch-nav-buch');

  Future<void> pumpApp(WidgetTester tester, RecordingSoundBackend backend) async {
    tester.view.physicalSize = const Size(520 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(LernolinoApp(soundBackend: backend));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('Knopf ist in allen Bereichen sichtbar (≥ 72 dp) und liegt oben rechts in der Kopfleiste',
      (tester) async {
    final backend = RecordingSoundBackend();
    await pumpApp(tester, backend);

    Rect knopfRect() => tester.getRect(find.byKey(tonKnopf));

    final first = knopfRect();
    expect(first.width, greaterThanOrEqualTo(72), reason: 'Konvention: Touch-Ziel ≥ 72 dp');
    expect(first.height, greaterThanOrEqualTo(72), reason: 'Konvention: Touch-Ziel ≥ 72 dp');
    expect(first.top, lessThan(120), reason: 'Der Knopf liegt in der Kopfleiste oben');
    expect(
      first.right,
      greaterThan(520 - 40),
      reason: 'Der Knopf liegt rechts in der Kopfleiste.',
    );
    expect(
      find.descendant(of: find.byType(Kopfleiste), matching: find.byKey(tonKnopf)),
      findsOneWidget,
      reason: 'Der Lautsprecher gehört zur Kopfleiste.',
    );

    // Keine Verdeckung: weder Flame-Spielfläche noch Navigation (im
    // Puzzle-Bereich gemessen, dort ist beides sichtbar).
    await tester.tap(find.byKey(homePuzzle));
    await tester.pump(const Duration(milliseconds: 800));
    final gameBox = tester.renderObject(
      find.byWidgetPredicate((w) => w is GameWidget),
    ) as RenderBox;
    final gameRect = gameBox.localToGlobal(Offset.zero) & gameBox.size;
    expect(knopfRect().overlaps(gameRect), isFalse, reason: 'Spielfläche bleibt frei');
    final navRect = tester.getRect(find.byType(UntereNavigation));
    expect(knopfRect().overlaps(navRect), isFalse, reason: 'Navigation bleibt frei');

    // Bereichswechsel: derselbe Knopf bleibt erreichbar (Anforderung 6).
    await tester.tap(find.byKey(navBuch));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(tonKnopf), findsOneWidget);
    expect(knopfRect().left, moreOrLessEquals(first.left, epsilon: 0.5));
    expect(knopfRect().top, moreOrLessEquals(first.top, epsilon: 0.5));
    expect(knopfRect().width, moreOrLessEquals(first.width, epsilon: 0.5));
    expect(knopfRect().height, moreOrLessEquals(first.height, epsilon: 0.5));
  });

  testWidgets('Tippen schaltet Musik und Effekte gemeinsam um – sofortiges Feedback',
      (tester) async {
    final backend = RecordingSoundBackend();
    await pumpApp(tester, backend);
    // Symbol im Knopf (die Sprechblase zeigt ebenfalls einen Lautsprecher).
    Finder knopfIcon(IconData icon) =>
        find.descendant(of: find.byKey(tonKnopf), matching: find.byIcon(icon));

    // Nach dem Start läuft die Schleife (post-frame gestartet).
    expect(backend.callsOf('startLoop'), hasLength(1));
    expect(knopfIcon(Icons.volume_up), findsOneWidget);
    expect(knopfIcon(Icons.volume_off), findsNothing);

    await tester.tap(find.byKey(tonKnopf));
    await tester.pump(const Duration(milliseconds: 200));

    expect(knopfIcon(Icons.volume_off), findsOneWidget);
    expect(knopfIcon(Icons.volume_up), findsNothing);
    expect(backend.callsOf('stopLoop'), hasLength(1), reason: 'Musik stoppt sofort');

    await tester.tap(find.byKey(tonKnopf));
    await tester.pump(const Duration(milliseconds: 200));

    expect(knopfIcon(Icons.volume_up), findsOneWidget);
    expect(
      backend.callsOf('startLoop'),
      hasLength(2),
      reason: 'Musik läuft sofort wieder – ohne App-Neustart (N6-2)',
    );
  });

  testWidgets('BGM startet nach dem ersten Frame – leise einblendend (N6-1 + N9-3)',
      (tester) async {
    final backend = RecordingSoundBackend();
    await pumpApp(tester, backend);

    final loops = backend.callsOf('startLoop');
    expect(loops, hasLength(1));
    expect(loops.single.asset, AudioService.bgmAsset);
    expect(
      loops.single.volume,
      0,
      reason: 'N9-3: Die Schleife beginnt leise und blendet hoch, statt '
          'ihren Zielpegel hart zu setzen.',
    );
    // Nach der Einblendzeit (320 ms) steht der Musik-Pegel an.
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      backend.loopVolume,
      closeTo(AudioService.bgmVolume * 0.8, 1e-9),
      reason: 'Zielpegel = BGM-Basis × Musik-Gain des Standard-Presets.',
    );
    expect(
      backend.callsOf('preload'),
      hasLength(1),
      reason: 'Effekte werden nach dem ersten Frame vorgeladen.',
    );
  });
}
