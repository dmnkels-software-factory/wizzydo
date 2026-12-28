import 'dart:io';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/home_shell.dart';
import 'package:lernolino/ui/screens/book_complete/buch_voll_feier.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahme AP3 – versteckten Entwickler-Zugang entfernen (Auftrag „Puzzle
/// löscht Fortschritt; versteckten Entwickler-Zugang entfernen“).
/// Kriterien der Spezifikation:
///
/// 4. „Hält ein Kind im Stickerbuch 5 s oder länger auf der Seite, passiert
///    nichts: Das Buch füllt sich nicht, es erscheint keine ‚Buch voll‘-Feier
///    – im neuen Stickerbuch-Screen wie im alten Book-Screen.“
/// 5. „Der Zugang ist ersatzlos gestrichen, kein kDebugMode-Rest: Der
///    Halte-Test aus Kriterium 4 läuft im Debug-Build und belegt damit zugleich
///    die Abwesenheit für Release-Builds.“
/// 6. „Ist das Buch auf regulärem Weg voll (alle Sticker erhalten), löst die
///    ‚Buch voll‘-Feier weiterhin aus.“
///
/// Gespielt wie ein Kind es erlebt: App öffnen (echte App-Wurzel aus
/// `main.dart`), den Reiter „Stickerbuch“ antippen, den Finger auf der Seite
/// liegen lassen (10 s – Kinder lassen die Hand oft liegen), loslassen – und
/// prüfen, was auf dem Bildschirm steht: Zähler „N / 5“, Slots, Wizys Ansage,
/// keine Feier; dazu der gespeicherte Fortschritt (unverändert) und dass die
/// Seite danach weiter bedienbar ist. Der frühere `BookScreen`
/// (`lib/screens/book/book_screen.dart`) ist seit AP11 (Issue 37, Anforderung
/// 19, Kriterium 25) vollständig aus der Codebasis entfernt; die isolierten
/// Tests auf diesen Alt-Screen sind daher entfallen.
///
/// `flutter test` läuft im Debug-Build (`kDebugMode` ist wahr): Ein Rest des
/// Zugangs hinter `kDebugMode` würde hier genau feuern – alle Halte-Tests
/// prüfen das deshalb zu Beginn.
///
/// Beide Zielgeräte (Fire HD 10 600×960 dp, Lenovo M10 Plus 800×1280 dp),
/// Schriften Fredoka und Nunito geladen, damit Text und Ziffern lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const kleinGeraet = Size(600, 960);
  const grossGeraet = Size(800, 1280);
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Dauer des Haltens: deutlich länger als die 5 s des früheren Zugangs.
  const halteDauer = Duration(seconds: 10);

  /// Zweites Halten: knapp über den 5 s des früheren Zugangs.
  const halteDauerKurz = Duration(seconds: 6);

  /// Feier ruht: Konfetti-Einfallen (900 ms) und Aufpoppen der Bühne
  /// (220 ms) sind vorbei.
  const feierRuhezeit = Duration(milliseconds: 1300);

  /// Die Buch-Seite des 15-Slot-Welt-Stickerbuchs.
  Finder buchSeite() => find.byKey(StickerbuchKeys.seite);

  /// Die „Buch voll“-Feier (CelebrationScreen).
  Finder feier() => find.byType(CelebrationScreen);

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Lässt die Grafiken dekodieren (Image.asset dekodiert asynchron – in
  /// Tests nur über runAsync + precacheImage), damit Sticker, Wizzy und
  /// Hintergrund im Bildschirmfoto sichtbar sind.
  Future<void> ladeBilder(WidgetTester tester) async {
    await tester.pump();
    for (final element in find.byType(Image).evaluate().toList()) {
      final provider = (element.widget as Image).image;
      await tester.runAsync(
        () => precacheImage(provider, element, onError: (_, _) {}),
      );
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  ProgressController controllerMit(ProgressState stand) {
    final controller = ProgressController(initialState: stand);
    addTearDown(controller.dispose);
    return controller;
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

  /// Prüft, dass der Halte-Test im Debug-Build läuft (Kriterium 5): Ein
  /// hinter `kDebugMode` versteckter Rest des Zugangs würde hier feuern.
  void erwarteDebugBuild() {
    expect(
      kDebugMode,
      isTrue,
      reason:
          'Der Halte-Test muss im Debug-Build laufen (`flutter test`), damit '
          'er die Abwesenheit des Zugangs auch für Release-Builds belegt '
          '(Kriterium 5): Ein Rest hinter kDebugMode wäre hier aktiv.',
    );
  }

  // ---- Neuer Stickerbuch-Screen (in der echten App) -----------------------

  /// Prüft am sichtbaren 15-Slot-Welt-Stickerbuch (Issue #38 AP3), dass es
  /// genau [stand] zeigt – Fortschritts-Sterne, freie/gesperrte Slots – und
  /// weder eine Feier noch „Buch voll!“ zu sehen ist.
  void erwarteBuchStand(
    WidgetTester tester,
    ProgressState stand, {
    required String wann,
  }) {
    final frei = stand.freigeschalteteSlots;
    expect(
      find.byKey(StickerbuchKeys.raster),
      findsOneWidget,
      reason: '$wann: 15-Slot-Raster sichtbar.',
    );
    expect(
      tester
          .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
          .properties
          .label,
      '${frei.length} von 15 Stickern',
      reason: '$wann: Fortschritts-Sterne zeigen ${frei.length} von 15.',
    );
    for (var i = 0; i < 15; i++) {
      final slotFinder = find.byKey(StickerbuchKeys.slot(i));
      if (frei.contains(i)) {
        expect(
          find.descendant(of: slotFinder, matching: find.byType(Image)),
          findsOneWidget,
          reason: '$wann: Slot $i ist freigeschaltet.',
        );
      } else {
        expect(
          find.descendant(
            of: slotFinder,
            matching: find.byIcon(Icons.lock_rounded),
          ),
          findsOneWidget,
          reason: '$wann: Slot $i ist gesperrt.',
        );
      }
    }
    // Keine Feier, kein Feier-Text – weder als Overlay noch dahinter.
    expect(feier(), findsNothing, reason: '$wann: keine „Buch voll“-Feier');
    expect(
      find.text('Buch voll!'),
      findsNothing,
      reason: '$wann: kein „Buch voll!“ auf dem Bildschirm',
    );
    expect(
      find.text('Du hast alle 15 Sticker gesammelt.'),
      findsNothing,
      reason: '$wann: keine Feier-Zeile auf dem Bildschirm',
    );
    expect(
      tester.takeException(),
      isNull,
      reason: '$wann: kein Fehler, kein Überlauf',
    );
  }

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße –
  /// frisch oder mit vorbelegtem Fortschritt (Test-Seam `progressController`);
  /// der Home-Screen ist sichtbar. Über [schluessel] lässt sich ein
  /// App-Neustart erzwingen (frischer Zustand).
  Future<void> starteApp(
    WidgetTester tester,
    Size groesse, {
    required ProgressController controller,
    required Key schluessel,
  }) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      LernolinoApp(key: schluessel, progressController: controller),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    await ladeBilder(tester);
  }

  /// Öffnet das Stickerbuch wie ein Kind: Reiter „Stickerbuch“ der unteren
  /// Navigation antippen.
  Future<void> oeffneStickerbuch(WidgetTester tester) async {
    expect(
      find.byKey(navBuch).hitTestable(),
      findsOneWidget,
      reason:
          'Der Reiter „Stickerbuch“ muss über die untere Navigation '
          'erreichbar sein.',
    );
    await tester.tap(find.byKey(navBuch).hitTestable());
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      find.byType(StickerbuchScreen).hitTestable(),
      findsOneWidget,
      reason: 'Das Stickerbuch muss sichtbar sein.',
    );
    await ladeBilder(tester);
  }

  /// Finger auf [finder] legen, [dauer] halten, wieder loslassen. Während
  /// des Haltens und nach dem Loslassen prüft [pruefe], dass nichts passiert
  /// ist.
  Future<void> halteUndPruefe(
    WidgetTester tester, {
    required Finder auf,
    required Duration dauer,
    required String was,
    required void Function(String wann) pruefe,
  }) async {
    expect(auf.hitTestable(), findsOneWidget, reason: '$was: Fläche sichtbar');
    final halt = await tester.startGesture(tester.getCenter(auf));
    await tester.pump(dauer);
    pruefe('$was – während des Haltens (${dauer.inSeconds} s)');
    await halt.up();
    await tester.pump(const Duration(milliseconds: 400));
    pruefe('$was – nach dem Loslassen');
  }

  setUpAll(ladeBilderbuchSchriften);

  // ---- Kriterium 4: Halten im neuen Stickerbuch-Screen --------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP3-4a: Im Stickerbuch 10 s auf der Seite halten (Seitenmitte, Kopf, '
      'aktueller Sticker) – frisch und mit 14 gelösten Puzzles: Das Buch füllt '
      'sich nicht, keine „Buch voll“-Feier, Fortschritt und Seite unverändert; '
      'danach bleiben die Reiter bedienbar ($name dp, echte App)',
      (tester) async {
        erwarteDebugBuild();

        // Frische App: 0 von 15 Stickern, alle 15 Slots gesperrt.
        final leer = controllerMit(const ProgressState());
        await starteApp(
          tester,
          groesse,
          controller: leer,
          schluessel: const ValueKey('start-leer'),
        );
        expect(find.byType(StickerbuchScreen).hitTestable(), findsNothing);
        expect(feier(), findsNothing);
        await oeffneStickerbuch(tester);
        erwarteBuchStand(tester, leer.state, wann: 'Ausgangslage (frisch)');
        final vorher = leer.state;
        expect(vorher, const ProgressState());

        // Finger in die Seitenmitte legen und liegen lassen.
        await halteUndPruefe(
          tester,
          auf: buchSeite(),
          dauer: halteDauer,
          was: '10 s auf die Seitenmitte',
          pruefe: (wann) {
            erwarteBuchStand(tester, vorher, wann: wann);
            expect(
              leer.state,
              vorher,
              reason: '$wann: Der gespeicherte Fortschritt ist unverändert.',
            );
          },
        );

        // Noch einmal: Finger auf die Fortschritts-Sterne im Kopf.
        await halteUndPruefe(
          tester,
          auf: find.byKey(StickerbuchKeys.fortschrittSterne),
          dauer: halteDauerKurz,
          was: '6 s auf den Kopf der Seite',
          pruefe: (wann) {
            erwarteBuchStand(tester, vorher, wann: wann);
            expect(
              leer.state,
              vorher,
              reason: '$wann: Der gespeicherte Fortschritt ist unverändert.',
            );
          },
        );

        // Und direkt auf Slot 0: auch hier füllt sich nichts.
        await halteUndPruefe(
          tester,
          auf: find.byKey(StickerbuchKeys.slot(0)),
          dauer: halteDauerKurz,
          was: '6 s auf Slot 0',
          pruefe: (wann) {
            erwarteBuchStand(tester, vorher, wann: wann);
            expect(
              leer.state,
              vorher,
              reason: '$wann: Der gespeicherte Fortschritt ist unverändert.',
            );
          },
        );

        // Die Seite reagiert weiter auf normales Tippen: Navigation funktioniert.
        await tester.tap(find.byKey(navSpielen).hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        erwarteHomeScreen(tester);
        await oeffneStickerbuch(tester);
        erwarteBuchStand(tester, vorher, wann: 'Zurück im Stickerbuch');
        if (groesse == grossGeraet) {
          await ladeBilder(tester);
          await bildschirmfoto(
            tester,
            find.byType(HomeShell),
            'ap3-halte-zugang-buch-leer-nach-halten-$name',
          );
        }

        // App-Neustart mit 14/15 Slots – ein Sticker vor dem vollen Buch.
        // Auch hier: 10 s halten.
        const knappStand = ProgressState(
          solvedPuzzles: 14,
          schatzSticker: 4,
          marktSticker: 4,
          duellUrkunden: 2,
        );
        final knapp = controllerMit(knappStand);
        await starteApp(
          tester,
          groesse,
          controller: knapp,
          schluessel: const ValueKey('start-14'),
        );
        expect(feier(), findsNothing);
        await oeffneStickerbuch(tester);
        erwarteBuchStand(tester, knappStand, wann: 'Ausgangslage (14/15 Slots)');
        final vorher14 = knapp.state;
        await halteUndPruefe(
          tester,
          auf: buchSeite(),
          dauer: halteDauer,
          was: '10 s auf die Seitenmitte (14/15 Slots)',
          pruefe: (wann) {
            erwarteBuchStand(tester, vorher14, wann: wann);
            expect(
              knapp.state,
              vorher14,
              reason: '$wann: Der gespeicherte Fortschritt ist unverändert.',
            );
          },
        );
        // Ein Sticker vor dem vollen Buch direkt auf den letzten gesperrten
        // Slot 4 halten: auch das füllt ihn nicht.
        await halteUndPruefe(
          tester,
          auf: find.byKey(StickerbuchKeys.slot(4)),
          dauer: halteDauerKurz,
          was: '6 s auf den gesperrten Slot 4 (14/15 Slots)',
          pruefe: (wann) {
            erwarteBuchStand(tester, vorher14, wann: wann);
            expect(
              knapp.state,
              vorher14,
              reason: '$wann: Der gespeicherte Fortschritt ist unverändert.',
            );
          },
        );
        await ladeBilder(tester);
        await bildschirmfoto(
          tester,
          find.byType(HomeShell),
          'ap3-halte-zugang-buch-14-nach-halten-$name',
        );
      },
    );
  }

  // ---- Kriterium 5: Debug-Build, auch volles Buch zeigt keine Feier -------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP3-5: Im Debug-Build (kDebugMode) zeigt auch ein vorgelegtes volles '
      'Buch (15/15) beim 10-s-Halten keine „Buch voll“-Feier ($name dp, echte App)',
      (tester) async {
        erwarteDebugBuild();

        final vollStand = ProgressState.mitFreigeschaltetenSlots(
          List<int>.generate(15, (i) => i),
          solvedPuzzles: ProgressState.totalPuzzles,
          schatzSticker: 4,
          marktSticker: 4,
          duellUrkunden: 2,
        );
        final voll = controllerMit(vollStand);
        await starteApp(
          tester,
          groesse,
          controller: voll,
          schluessel: const ValueKey('start-voll'),
        );
        expect(
          feier(),
          findsNothing,
          reason: 'Ein volles Buch allein zeigt keine Feier',
        );
        await oeffneStickerbuch(tester);
        erwarteBuchStand(tester, vollStand, wann: 'Ausgangslage (volles Buch)');
        final vorher = voll.state;
        await halteUndPruefe(
          tester,
          auf: buchSeite(),
          dauer: halteDauer,
          was: '10 s auf die Seitenmitte (volles Buch)',
          pruefe: (wann) {
            erwarteBuchStand(tester, vorher, wann: wann);
            expect(
              voll.state,
              vorher,
              reason: '$wann: Der gespeicherte Fortschritt ist unverändert.',
            );
          },
        );
      },
    );
  }

  // ---- Kriterium 6: Feier auf dem regulären Weg ---------------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP3-6: Mit 14/15 Slots (12 gelöste Puzzles + übrige 10 Slots) den '
      'letzten Sticker per Touch puzzeln – drei Puzzles lösen, Belohnung '
      '„Alle Sticker gesammelt!“, „Weiter“ → „Buch voll“-Feier → „Stickerbuch '
      'ansehen“ zeigt 15 von 15 Stickern ($name dp, echte App)',
      (tester) async {
        erwarteDebugBuild();
        final controller = controllerMit(
          const ProgressState(
            solvedPuzzles: 12,
            schatzSticker: 4,
            marktSticker: 4,
            duellUrkunden: 2,
          ),
        );
        await starteApp(
          tester,
          groesse,
          controller: controller,
          schluessel: const ValueKey('start-12'),
        );
        expect(feier(), findsNothing);

        // Karte „Puzzeln“ auf dem Home-Screen antippen: Sticker 5, Teil 0.
        await oeffnePuzzle(tester);
        expect(find.text('Sticker 5 · Teil 0 von 3'), findsOneWidget);
        final game = spielVon(tester);

        // Drei Puzzles der Reihe nach per Touch lösen: Teil 1, Teil 2, Teil 3.
        for (var teil = 1; teil <= 3; teil++) {
          await lostPuzzleDurchTouch(tester, game);
          await erwarteBelohnungsOverlay(tester, erwartetesTeil: teil);
          if (teil < 3) {
            await tippeWeiter(tester);
            expect(find.text('Sticker 5 · Teil $teil von 3'), findsOneWidget);
            expect(feier(), findsNothing);
          }
        }

        // Nach dem 15. Puzzle (15. Slot): die Belohnung „Alle Sticker
        // gesammelt!“ – die Feier kommt erst mit „Weiter“.
        expect(find.text('Alle Sticker gesammelt!'), findsOneWidget);
        expect(controller.state.weltBuchVoll, isTrue);
        expect(
          feier(),
          findsNothing,
          reason: 'Vor „Weiter“ steht die Belohnung, nicht die Feier',
        );
        if (groesse == grossGeraet) {
          await ladeBilder(tester);
          await bildschirmfoto(
            tester,
            find.byType(HomeShell),
            'ap3-halte-zugang-letztes-sticker-belohnung-$name',
          );
        }

        // „Weiter“ öffnet die Vollbild-Feier der Fahrzeug-Welt.
        await tippeWeiter(tester);
        expect(
          feier().hitTestable(),
          findsOneWidget,
          reason: '„Weiter“ nach dem 15. Sticker öffnet die „Buch voll“-Feier',
        );
        expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsOneWidget);
        await tester.pump(feierRuhezeit);
        await ladeBilder(tester);
        expect(find.text('Buch voll!').hitTestable(), findsOneWidget);
        expect(
          find.text('Du hast alle 15 Sticker gesammelt.').hitTestable(),
          findsOneWidget,
        );
        expect(find.text('Stickerbuch ansehen').hitTestable(), findsOneWidget);
        expect(find.text('Nochmal von vorn').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await bildschirmfoto(
          tester,
          find.byType(HomeShell),
          'ap3-halte-zugang-feier-$name',
        );

        // „Stickerbuch ansehen“: Feier zu, das Buch zeigt alle 15 Sticker.
        await tester.tap(find.text('Stickerbuch ansehen'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          feier(),
          findsNothing,
          reason: '„Stickerbuch ansehen“ schließt die Feier',
        );
        expect(find.byType(StickerbuchScreen).hitTestable(), findsOneWidget);
        erwarteBuchStand(
          tester,
          controller.state,
          wann: 'Stickerbuch nach der Feier',
        );
        expect(find.byIcon(Icons.lock_rounded), findsNothing);
        await ladeBilder(tester);
        if (groesse == grossGeraet) {
          await bildschirmfoto(
            tester,
            find.byType(HomeShell),
            'ap3-halte-zugang-buch-voll-$name',
          );
        }
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}
