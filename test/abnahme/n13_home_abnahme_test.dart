import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/game_registry.dart';
import 'package:lernolino/games/markt/stand_screen.dart';
import 'package:lernolino/games/schatzsuche/screen.dart';
import 'package:lernolino/home/spiele_auswahl.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/stickerbuch/stickerbuch_screen.dart';
import 'package:lernolino/ui/widgets/sterne_reihe.dart';
import 'package:material_ui/material_ui.dart';

import 'abnahme_helfer.dart';

/// Abnahme N13 – Home-Screen-Spieleauswahl + Querschnitt + Release
/// (Kriterien N13-1 bis N13-3 der Wizzydo-V2-Spezifikation).
///
/// Alle Widget-Tests starten die **echte App-Wurzel** (`LernolinoApp` aus
/// `main.dart`) und spielen die Auswahl so, wie ein Kind sie erlebt: Karte
/// antippen, Spiel spielen sehen, über den Zurück-Pfeil zur Auswahl zurück.
/// Geprüft wird am Sichtbaren (Karten, Titel, Illustration, Sterne,
/// Spiel-Screens); interne Werte dienen nur dem Lenken.
///
/// Seit dem Bilderbuch-Upgrade (AP1, Entwurf 01_home) ist die Auswahl der
/// Home-Screen im Bilderbuch-Stil: 2×2-Karten mit Illustration aus
/// `assets/ui/` und Sternen, Titel „Puzzeln“, „Schatzsuche“, „Mathe-Markt“,
/// „Rechen-Duell“; die bisherigen Piktogramme und die gemalte 4-Frame-Vorschau
/// der alten Auswahl sind damit ersetzt. Der Ablauf „jedes Spiel startet aus
/// der Auswahl“ gilt unverändert.
///
/// - N13-1: „Der Home-Screen bietet die Auswahl der vier Spiele (Puzzle + 3
///   neue) mit Icons/Vorschau; jedes Spiel lässt sich daraus starten.“ –
///   Icons/Vorschau jetzt: Illustration + Sterne je Karte (Entwurf 01_home).
/// - N13-2: „Bestehende Funktionen und die RU-Variante verhalten sich
///   unverändert; alle bestehenden Tests bleiben grün.“ – der erste Halbsatz
///   wird hier als Ablauf geprüft (Puzzle-Erfolgskette über die echte App,
///   das Puzzle über die Karte „Puzzeln“ geöffnet); „alle bestehenden Tests
///   bleiben grün“ sichert der Gesamtlauf `flutter test` (Factory), die
///   RU-Absicherung über den Varianten-Filter der Auswahl (RU zeigt nur das
///   sprachneutrale Puzzle – eine RU-Variante existiert in dieser Codebasis
///   nicht und blieb unangetastet).
/// - N13-3: „Die Version steht auf 1.4.0-1 in `pubspec.yaml`.“ – als
///   Datei-Vertrag (Muster der Registry, Erhöhung gegenüber 1.3.0-1,
///   README nennt Tag/Asset des Releases). Seit AP11 des Bilderbuch-UI
///   (Issue #24, Anforderung 10 „Version in `pubspec.yaml` ist 1.5.0“) ist
///   der lebende Versions-Vertrag auf **1.5.0** fortgeschrieben (Erhöhung
///   gegenüber dem ausgelieferten 1.4.0-1).
void main() {
  /// Logische Portrait-Zielgröße Fire HD 10 (600 × 960 dp).
  const Size zielGroesse = Size(600, 960);

  /// Die vier Karten der Auswahl in Anzeige-Reihenfolge (Keys home-<id>) mit
  /// Titel im Entwurf 01_home.
  const karten = <String, String>{
    'home-puzzle': 'Puzzeln',
    'home-schatzsuche': 'Schatzsuche',
    'home-markt': 'Mathe-Markt',
    'home-duell': 'Rechen-Duell',
  };

  /// Startet die echte App-Wurzel in der logischen Zielgröße [groesse].
  Future<void> starteAppInZielgroesse(WidgetTester tester, Size groesse) async {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const LernolinoApp());
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Der Rückweg eines Kindes: Zurück-Pfeil antippen und die Route wirklich
  /// zumacht abwarten (die Seitenblend braucht im Test einige hundert
  /// Millisekunden, bis der Screen aus dem Baum entfernt ist) – danach ist
  /// die Auswahl wieder die sichtbare Oberfläche.
  Future<void> zurueckZurAuswahl(WidgetTester tester, Key zurueck,
      Type spielfindung) async {
    await tester.tap(find.byKey(zurueck));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 400));
      if (find.byType(spielfindung).evaluate().isEmpty) break;
    }
    expect(
      find.byType(spielfindung),
      findsNothing,
      reason:
          'Der Zurück-Pfeil muss den Spiel-Screen schließen und zurück an '
          'die Auswahl führen.',
    );
  }

  testWidgets(
      'N13-1: Home-Screen bietet die Auswahl der vier Spiele mit Illustration/'
      'Sternen – jedes Spiel lässt sich daraus starten',
      (tester) async {
      await starteAppInZielgroesse(tester, zielGroesse);

      // --- Die Auswahl bietet genau die vier Spiele (Puzzle + 3 neue). ---
      expect(
        tester.takeException(),
        isNull,
        reason: 'Beim Start der App darf nichts überlaufen oder überlappen.',
      );
      for (final eintrag in karten.entries) {
        final karte = find.byKey(ValueKey<String>(eintrag.key));
        expect(
          karte,
          findsOneWidget,
          reason: 'N13-1: Die Auswahl muss die Karte ${eintrag.key} bieten.',
        );
        expect(
          find.descendant(of: karte, matching: find.text(eintrag.value)),
          findsOneWidget,
          reason:
              'N13-1: Die Karte ${eintrag.key} trägt ihren Titel '
              '„${eintrag.value}“ (Entwurf 01_home).',
        );
      }

      // --- Jede Karte zeigt ihre Illustration (assets/ui/) und Sterne. ---
      for (final key in karten.keys) {
        final karte = find.byKey(ValueKey<String>(key));
        final illustration =
            find.descendant(of: karte, matching: find.byType(Image));
        expect(
          illustration,
          findsWidgets,
          reason:
              'N13-1: Die Karte $key muss ihre Illustration zeigen.',
        );
        for (final element in illustration.evaluate()) {
          final provider = (element.widget as Image).image;
          final asset = provider is AssetImage
              ? provider
              : provider is ResizeImage &&
                    provider.imageProvider is AssetImage
              ? provider.imageProvider as AssetImage
              : null;
          expect(
            asset,
            isNotNull,
            reason: 'N13-1: Die Karte $key zeigt eine Grafik aus assets/ui/ '
                '(ist ${provider.runtimeType}).',
          );
          expect(asset!.assetName, startsWith('assets/ui/'));
        }
        expect(
          find.descendant(of: karte, matching: find.byType(SterneReihe)),
          findsOneWidget,
          reason: 'N13-1: Die Karte $key zeigt ihre Sterne.',
        );
      }

      // --- Jedes Spiel lässt sich aus der Auswahl starten (Kindsweg). ---

      // 1) Schatzsuche: Karte antippen → Spiel-Screen mit erstem
      //    „Zauberspruch“ ist offen; Zurück-Pfeil führt zur Auswahl zurück.
      await tester.tap(find.byKey(const ValueKey<String>('home-schatzsuche')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byType(SchatzsucheScreen),
        findsOneWidget,
        reason: 'N13-1: Die Schatzsuche muss aus der Auswahl starten.',
      );
      expect(
        find.byKey(const ValueKey<String>('schatz-zauberspruch')),
        findsOneWidget,
        reason: 'Die Schatzsuche stellt nach dem Start ihren Zauberspruch.',
      );
      await zurueckZurAuswahl(
        tester,
        const ValueKey<String>('schatz-zurueck'),
        SchatzsucheScreen,
      );
      expect(
        find.byKey(const ValueKey<String>('home-schatzsuche')).hitTestable(),
        findsOneWidget,
        reason: 'Zurück-Pfeil führt zurück an die Auswahl.',
      );

      // 2) Mathe-Markt: Karte antippen → Marktstand ist offen.
      await tester.tap(find.byKey(const ValueKey<String>('home-markt')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byType(MarktScreen),
        findsOneWidget,
        reason: 'N13-1: Der Mathe-Markt muss aus der Auswahl starten.',
      );
      await zurueckZurAuswahl(
        tester,
        const ValueKey<String>('markt-zurueck'),
        MarktScreen,
      );
      expect(
        find.byKey(const ValueKey<String>('home-markt')).hitTestable(),
        findsOneWidget,
        reason: 'Zurück-Pfeil führt zurück an die Auswahl.',
      );

      // 3) Rechen-Duell: Karte antippen → Duell mit erstem Spruch.
      await tester.tap(find.byKey(const ValueKey<String>('home-duell')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byType(DuellScreen),
        findsOneWidget,
        reason: 'N13-1: Das Duell muss aus der Auswahl starten.',
      );
      expect(
        find.byKey(const ValueKey<String>('duell-spruch')),
        findsOneWidget,
        reason: 'Das Duell stellt nach dem Start seinen ersten Spruch.',
      );
      await zurueckZurAuswahl(
        tester,
        const ValueKey<String>('duell-zurueck'),
        DuellScreen,
      );
      expect(
        find.byKey(const ValueKey<String>('home-duell')).hitTestable(),
        findsOneWidget,
        reason: 'Zurück-Pfeil führt zurück an die Auswahl.',
      );

      // 4) Puzzeln: Die Karte öffnet das Puzzle-Spiel; der Reiter
      //    „Stickerbuch“ zeigt das Buch (ohne sichtbares Spiel), der Reiter
      //    „Spielen“ führt zurück zur Auswahl, wo die Karte wieder das Puzzle
      //    öffnet.
      await tester.tap(find.byKey(homePuzzle));
      await tester.pump(const Duration(milliseconds: 800));
      expect(
        spielFlaeche().hitTestable(),
        findsOneWidget,
        reason: 'N13-1: Die Karte „Puzzeln“ muss das Puzzle-Spiel öffnen.',
      );
      await tester.tap(find.byKey(navBuch));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(StickerbuchKeys.raster).hitTestable(), findsOneWidget);
      expect(
        spielFlaeche(),
        findsNothing,
        reason: 'Im Stickerbuch ist kein Puzzle-Spiel sichtbar.',
      );
      await tester.tap(find.byKey(navSpielen));
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byKey(homePuzzle).hitTestable(),
        findsOneWidget,
        reason: 'Der Reiter „Spielen“ führt zurück zur Auswahl.',
      );
      await tester.tap(find.byKey(homePuzzle));
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        spielFlaeche().hitTestable(),
        findsOneWidget,
        reason:
            'N13-1: Die Puzzle-Karte muss das Puzzle-Spiel öffnen (auch nach '
            'einem Besuch im Stickerbuch).',
      );
      expect(
        find.byKey(StickerbuchKeys.raster),
        findsNothing,
        reason: 'Die Auswahl ist wieder im Puzzle-Bereich.',
      );
    },
  );

  testWidgets(
    'N13-2: Bestehende Funktionen unverändert – ein Puzzle lösen belohnt '
    'wie bisher und ist im Stickerbuch ablesbar; die RU-Auswahl bleibt beim '
    'sprachneutralen Puzzle',
    (tester) async {
      // --- Bestehende Kernfunktion über die echte App nachspielen: das ---
      // --- Puzzle (aus AP1/N1) funktioniert unter der neuen Auswahl.     ---
      stellePixelDarstellungEin(tester);
      await starteApp(tester);
      // Seit dem Bilderbuch-Upgrade startet die App auf dem Home-Screen; das
      // Puzzle öffnet die Karte „Puzzeln“.
      await oeffnePuzzle(tester);

      final spiel = spielVon(tester);
      await lostPuzzleDurchTouch(tester, spiel);
      // Belohnung nach Entwurf 03_puzzle_geschafft (AP2): „Super gemacht!“
      // mit Teile-Balken statt „Geschafft!“ und „1/3“.
      await erwarteBelohnungsOverlay(
        tester,
        erwartetesTeil: 1,
        erwarteterTitel: 'Super gemacht!',
      );
      await tippeWeiter(tester);
      expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);

      // Fortschritt bleibt beim Wechsel zwischen Puzzle und Stickerbuch
      // erhalten (seit Issue #38 AP3 ist das Stickerbuch das 15-Slot-Welt-Buch).
      await wechsleReiter(tester, 'Stickerbuch');
      expect(find.byKey(StickerbuchKeys.raster).hitTestable(), findsOneWidget);
      expect(
        tester
            .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
            .properties
            .label,
        '0 von 15 Stickern',
      );
      await wechsleReiter(tester, 'Puzzeln');
      expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is GameWidget),
        findsOneWidget,
        reason: 'Zurück im Puzzle-Bereich läuft das nächste Motiv.',
      );

      // --- RU-Variante unangetastet: Die Auswahl filtert nach Variante; ---
      // --- RU bekäme ausschließlich das sprachneutrale Puzzle.           ---
      // (Eine RU-Variante existiert in dieser Codebasis nicht – genau das
      // ist der Zustand „unverändert“; der Filter ist die Absicherung dafür.)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SpieleAuswahl(
              variante: SpielVariante.ru,
              onStart: (_) {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byKey(const ValueKey<String>('home-puzzle')),
        findsOneWidget,
        reason: 'N13-2: RU zeigt weiterhin nur das Puzzle.',
      );
      expect(
        find.byKey(const ValueKey<String>('home-schatzsuche')),
        findsNothing,
        reason: 'N13-2: RU darf die deutschen Mathe-Spiele nicht bieten.',
      );
      expect(find.byKey(const ValueKey<String>('home-markt')), findsNothing);
      expect(find.byKey(const ValueKey<String>('home-duell')), findsNothing);
    },
  );
}
