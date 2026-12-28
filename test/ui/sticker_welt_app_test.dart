import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../audio_test_doubles.dart';
import '../helfer/sperre_helfer.dart';

/// AP11 – Sticker-Welt über die echte App-Wurzel: Auswahl beim ersten Start
/// (Entwurf 12_sticker_welten), Änderung im Eltern-Bereich, Dauerhaftigkeit
/// über den Neustart und Wirkung auf die Sticker der Spiele.
void main() {
  const homePuzzle = ValueKey<String>('home-puzzle');
  const tonKnopf = ValueKey<String>('touch-ton');

  String assetVon(Image image) {
    final provider = image.image;
    if (provider is ResizeImage) {
      return (provider.imageProvider as AssetImage).assetName;
    }
    return (provider as AssetImage).assetName;
  }

  Finder bild(String asset) =>
      find.byWidgetPredicate((w) => w is Image && assetVon(w) == asset);

  Future<void> pumpe(
    WidgetTester tester, {
    required StickerWeltStore store,
    ProgressState? stand,
    Size groesse = const Size(800, 1280),
  }) async {
    tester.view.physicalSize = groesse;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final controller = ProgressController(
      initialState: stand ?? const ProgressState(),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      LernolinoApp(
        // Eigener Schlüssel je Start: ein Neustart ersetzt die Wurzel samt
        // Zustand (sonst hielte der wiederverwendete State den alten
        // Fortschritt).
        key: UniqueKey(),
        soundBackend: RecordingSoundBackend(),
        presetStore: InMemoryAudioPresetStore(),
        progressController: controller,
        stickerWeltStore: store,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Stickerbuch über die untere Navigation öffnen.
  Future<void> oeffneBuch(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey<String>('touch-nav-buch')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('Erster Start: Weltwahl erscheint ohne Lesetext vor dem Home, '
      'die Wahl speichert dauerhaft und gibt den Home frei', (tester) async {
    final store = InMemoryStickerWeltStore();
    await pumpe(tester, store: store);
    expect(find.byKey(WeltwahlKeys.screen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(WeltwahlScreen),
        matching: find.byType(Text),
      ),
      findsNothing,
    );
    // Der Home liegt darunter, ist aber verdeckt.
    expect(find.byKey(homePuzzle).hitTestable(), findsNothing);

    await tester.tap(
      find.byKey(WeltwahlKeys.karteTouch(StickerWelt.fahrzeuge)).hitTestable(),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.byKey(WeltwahlKeys.screen), findsNothing);
    expect(find.byKey(homePuzzle).hitTestable(), findsOneWidget);
    await tester.pump();
    expect(await store.read(), StickerWelt.fahrzeuge);

    // Neustart mit derselben Ablage: keine Auswahl, das 15-Slot-Fahrzeugbuch
    // zeigt die freigeschalteten Slots (5 & 6: Hubschrauber und Schiff).
    await pumpe(
      tester,
      store: store,
      stand: const ProgressState(schatzSticker: 2),
    );
    expect(find.byKey(WeltwahlKeys.screen), findsNothing);
    expect(find.byKey(homePuzzle).hitTestable(), findsOneWidget);
    await oeffneBuch(tester);
    expect(
      find.descendant(
        of: find.byKey(StickerbuchKeys.raster),
        matching: bild('assets/ui/sticker_hubschrauber.png'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(StickerbuchKeys.raster),
        matching: bild('assets/ui/sticker_schiff.png'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(StickerbuchKeys.raster),
        matching: bild('assets/ui/sticker_frosch.png'),
      ),
      findsNothing,
    );
  });

  testWidgets('Erster Start bei 600×960: Auswahl ohne Überlauf', (
    tester,
  ) async {
    await pumpe(
      tester,
      store: InMemoryStickerWeltStore(),
      groesse: const Size(600, 960),
    );
    expect(find.byKey(WeltwahlKeys.screen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Im Eltern-Bereich lässt sich die Welt ändern; die Wahl '
      'übersteht den Neustart und bestimmt die Sticker der Spiele', (
    tester,
  ) async {
    final store = InMemoryStickerWeltStore(initial: StickerWelt.prinzessinnen);
    const stand = ProgressState(schatzSticker: 2);
    await pumpe(tester, store: store, stand: stand);
    expect(find.byKey(WeltwahlKeys.screen), findsNothing);

    // Prinzessinnen-Stickerbuch zeigt die freigeschalteten Slots (5 & 6:
    // Frosch und Diadem) direkt im 15-Slot-Raster.
    await oeffneBuch(tester);
    expect(
      find.descendant(
        of: find.byKey(StickerbuchKeys.raster),
        matching: bild('assets/ui/sticker_frosch.png'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(StickerbuchKeys.raster),
        matching: bild('assets/ui/sticker_diadem.png'),
      ),
      findsOneWidget,
    );

    // Eltern-Bereich: langer Druck auf den Lautsprecher öffnet die Sperre
    // (Issue #85 AP2), die gelöste Aufgabe das Sheet; Welt-Karte antippen.
    await tester.longPress(find.byKey(tonKnopf).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(SperreKeys.dialog), findsOneWidget);
    expect(find.byType(ElternBereichSheet), findsNothing);
    await loeseSperre(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ElternBereichSheet), findsOneWidget);
    await tester.tap(
      find
          .byKey(const ValueKey<String>('touch-eltern-welt-fahrzeuge'))
          .hitTestable(),
    );
    await tester.pump();
    expect(await store.read(), StickerWelt.fahrzeuge);
    // Tipp neben das Sheet schließt es.
    await tester.tapAt(const Offset(20, 20));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ElternBereichSheet), findsNothing);

    // Nach dem Wechsel zeigt das 15-Slot-Buch dieselben Slots 5 & 6 als
    // Fahrzeug-Motive (Hubschrauber und Schiff) ohne Verlust.
    expect(
      find.descendant(
        of: find.byKey(StickerbuchKeys.raster),
        matching: bild('assets/ui/sticker_hubschrauber.png'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(StickerbuchKeys.raster),
        matching: bild('assets/ui/sticker_schiff.png'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(StickerbuchKeys.raster),
        matching: bild('assets/ui/sticker_frosch.png'),
      ),
      findsNothing,
    );

    // Neustart: Wahl bleibt, Eltern-Bereich zeigt Fahrzeuge mit Ring.
    await pumpe(tester, store: store, stand: stand);
    expect(find.byKey(WeltwahlKeys.screen), findsNothing);
    await tester.longPress(find.byKey(tonKnopf).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.byKey(SperreKeys.dialog),
      findsOneWidget,
      reason: 'Die Sperre wird nicht gespeichert: neuer Zugriff, neue Aufgabe.',
    );
    await loeseSperre(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final inhalt = tester.widget<ElternBereichInhalt>(
      find.byType(ElternBereichInhalt),
    );
    expect(inhalt.stickerWelt, StickerWelt.fahrzeuge);
  });
}
