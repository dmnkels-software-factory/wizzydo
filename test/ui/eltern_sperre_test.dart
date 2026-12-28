import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/audio/audio_scope.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/sperre/sperre_logik.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatzsuche_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';
import '../helfer/sperre_helfer.dart';

/// Eltern-Bereich hinter der Erwachsenen-Sperre (Issue #85 AP2, Entwurf
/// Abschnitt 7–8) über die echte App-Wurzel: Der lange Druck (0,5 s =
/// `kLongPressTimeout`) auf den Lautsprecher-Knopf öffnet den Sperren-Dialog
/// statt des Eltern-Bereichs (Kriterium 4); erst nach bestandener Aufgabe
/// öffnet das Sheet (Kriterium 5); falsche Antwort, Schließen, Zurück-Taste
/// und drei falsche Antworten lassen es geschlossen (Kriterium 6). Der kurze
/// Tipp schaltet weiterhin nur den Ton, der Knopf trägt den Schloss-Hinweis.
void main() {
  late RecordingSoundBackend backend;
  late InMemoryAudioPresetStore store;

  const Key tonKnopf = ValueKey<String>('touch-ton');
  const Key zurueckKnopf = ValueKey<String>('touch-zurueck');
  const Key navBuch = ValueKey<String>('touch-nav-buch');
  const Key homePuzzle = ValueKey<String>('home-puzzle');
  const Key homeSchatzsuche = ValueKey<String>('home-schatzsuche');

  Finder sperre() => find.byKey(SperreKeys.dialog);
  Finder sheet() => find.byType(ElternBereichSheet);

  /// Schloss-Hinweis am Lautsprecher: das Outline-Schloss des Sperren-Dialogs
  /// in der Rund-Variante (`Icons.lock_outline_rounded`). Keines der anderen
  /// Schloss-Symbole der App: `Icons.lock`/`Icons.lock_rounded` sind die
  /// Schlösser gesperrter Slots im Stickerbuch, `Icons.lock_outline` das
  /// gezählte Schloss des Sperren-Dialogs.
  Finder schlossAmLautsprecher() => find.descendant(
    of: find.byKey(tonKnopf),
    matching: find.byIcon(Icons.lock_outline_rounded),
  );
  Finder fremdesSchlossAmLautsprecher(IconData symbol) =>
      find.descendant(of: find.byKey(tonKnopf), matching: find.byIcon(symbol));

  setUpAll(ladeBilderbuchSchriften);

  setUp(() {
    backend = RecordingSoundBackend();
    store = InMemoryAudioPresetStore();
  });

  /// Startet die App in [groesse] (dpr 2).
  Future<void> starteApp(
    WidgetTester tester, {
    Size groesse = const Size(800, 1280),
  }) async {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      LernolinoApp(soundBackend: backend, presetStore: store),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Langer Druck wie ein Elternteil (0,5 s) und Dialog einblenden lassen.
  Future<void> langerDruck(WidgetTester tester) async {
    await tester.longPress(find.byKey(tonKnopf).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  AudioService dienst(WidgetTester tester) =>
      tester.widget<AudioScope>(find.byType(AudioScope)).notifier!;

  testWidgets('AP2-4: Langer Druck (0,5 s) auf den Lautsprecher öffnet den '
      'Eltern-Bereich nicht – stattdessen die Sperre mit dem Hinweis für '
      'Eltern', (tester) async {
    await starteApp(tester);
    expect(kLongPressTimeout, const Duration(milliseconds: 500));
    expect(sperre(), findsNothing);
    expect(sheet(), findsNothing);
    expect(find.text(ElternTexte.titel), findsNothing);

    await langerDruck(tester);

    expect(
      sheet(),
      findsNothing,
      reason: 'Der Eltern-Bereich öffnet sich nicht ohne Sperre.',
    );
    expect(find.text(ElternTexte.titel), findsNothing);
    expect(sperre(), findsOneWidget);
    expect(find.text(SperreTexte.titel), findsOneWidget);
    expect(find.text(SperreTexte.hinweisElternBereich), findsOneWidget);
    expect(
      find.text(SperreTexte.hinweisNochmalVonVorn),
      findsNothing,
      reason: 'Der Hinweis nennt den Eltern-Bereich, nicht das Zurücksetzen.',
    );
    expect(liesSperreAufgabe(tester).produkt, inInclusiveRange(156, 342));
    // Der Home-Screen steht unverändert hinter dem modalen Dialog; ein Tipp
    // daneben öffnet nichts und schließt nichts.
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(sperre(), findsOneWidget);
    expect(sheet(), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AP2-5: Erst nach bestandener Sperre ist der Eltern-Bereich '
      'erreichbar; nach Schließen verlangt der nächste Zugriff eine neue '
      'Aufgabe', (tester) async {
    await starteApp(tester);
    await langerDruck(tester);
    expect(sperre(), findsOneWidget);

    await loeseSperre(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(sperre(), findsNothing);
    expect(sheet(), findsOneWidget);
    expect(find.text(ElternTexte.titel), findsOneWidget);
    expect(find.text(ElternTexte.lautstaerke), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Sheet schließen (Tipp neben das Sheet): alles zu, Home unverändert.
    await tester.tapAt(const Offset(30, 60));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(sheet(), findsNothing);
    expect(sperre(), findsNothing);

    // Die bestandene Sperre wird nicht gespeichert: Erneuter langer Druck
    // bringt wieder die Sperre mit einer neuen Aufgabe, kein Sheet.
    await langerDruck(tester);
    expect(sperre(), findsOneWidget);
    expect(sheet(), findsNothing);
    expect(sperreAntwort(tester), SperreLogik.platzhalter);
    expect(find.text(SperreTexte.feedback(2)), findsNothing);
  });

  testWidgets('AP2-6: Falsche Antwort, Schließen (X) und drei falsche '
      'Antworten lassen den Eltern-Bereich geschlossen', (tester) async {
    await starteApp(tester);

    // (a) Falsche Antwort: Sperre bleibt mit neuer Aufgabe, kein Sheet.
    await langerDruck(tester);
    expect(sperre(), findsOneWidget);
    await tippeFalscheSperreAntwort(tester);
    expect(
      sperre(),
      findsOneWidget,
      reason: 'Nach einer falschen Antwort bleibt die Sperre offen.',
    );
    expect(find.textContaining('noch 2 Versuche'), findsOneWidget);
    expect(
      sheet(),
      findsNothing,
      reason: 'Eine falsche Antwort öffnet den Eltern-Bereich nicht.',
    );

    // (b) Schließen (X): Sperre zu, kein Sheet, Home unverändert.
    await tester.tap(find.byKey(SperreKeys.schliessen));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(sperre(), findsNothing);
    expect(sheet(), findsNothing);
    expect(find.text(ElternTexte.titel), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);

    // (c) Erneut öffnen und drei falsche Antworten: Sperre schließt ohne
    // Aktion, der Eltern-Bereich bleibt zu.
    await langerDruck(tester);
    expect(
      sperre(),
      findsOneWidget,
      reason: 'Nach dem Abbruch ist der Lautsprecher erneut frei.',
    );
    await tippeFalscheSperreAntwort(tester);
    await tippeFalscheSperreAntwort(tester);
    expect(sperre(), findsOneWidget);
    expect(find.textContaining('noch 1 Versuch'), findsOneWidget);
    expect(sheet(), findsNothing);
    await tippeFalscheSperreAntwort(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      sperre(),
      findsNothing,
      reason: 'Nach drei falschen Antworten schließt die Sperre ohne Aktion.',
    );
    expect(sheet(), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AP2-6: Die Zurück-Taste bricht die Sperre ab – der '
      'Eltern-Bereich bleibt geschlossen', (tester) async {
    await starteApp(tester);
    await langerDruck(tester);
    expect(sperre(), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(sperre(), findsNothing);
    expect(sheet(), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Kurzer Tipp auf den Lautsprecher schaltet weiterhin nur den '
      'Ton – keine Sperre, kein Eltern-Bereich', (tester) async {
    await starteApp(tester);
    final vorher = dienst(tester).isOn;

    await tester.tap(find.byKey(tonKnopf).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(dienst(tester).isOn, !vorher, reason: 'Tippen schaltet den Ton.');
    expect(sperre(), findsNothing);
    expect(sheet(), findsNothing);
  });

  testWidgets('Schloss-Hinweis: 16 dp in der Ecke oben rechts des '
      'Lautsprecher-Knopfs, halb durchsichtig; der Zurück-Knopf trägt keins', (
    tester,
  ) async {
    await starteApp(tester);
    expect(schlossAmLautsprecher(), findsOneWidget);
    final knopf = tester.getRect(find.byKey(tonKnopf));
    final schloss = tester.getRect(schlossAmLautsprecher());
    expect(schloss.width, closeTo(BilderbuchMasse.kopfSchloss, 0.5));
    expect(schloss.height, closeTo(BilderbuchMasse.kopfSchloss, 0.5));
    expect(schloss.right, lessThanOrEqualTo(knopf.right));
    expect(schloss.top, greaterThanOrEqualTo(knopf.top));
    // Ecke oben rechts: Mitte des Schlosses im oberen rechten Viertel.
    expect(schloss.center.dx, greaterThan(knopf.center.dx));
    expect(schloss.center.dy, lessThan(knopf.center.dy));
    final farbe = tester.widget<Icon>(schlossAmLautsprecher()).color!;
    expect(farbe.a, closeTo(BilderbuchMasse.kopfSchlossDeckkraft, 1e-9));
    expect(
      farbe,
      BilderbuchFarben.ink2.withValues(
        alpha: BilderbuchMasse.kopfSchlossDeckkraft,
      ),
    );
    // Das Schloss ist Deko: Die Semantik des Knopfes bleibt die des Tons,
    // und ein Tipp genau auf das Schloss trifft weiterhin den Knopf.
    final semantik = tester.widget<Semantics>(
      find
          .ancestor(of: find.byKey(tonKnopf), matching: find.byType(Semantics))
          .first,
    );
    expect(semantik.properties.label, 'Ton ausschalten');
    final vorher = dienst(tester).isOn;
    await tester.tapAt(schloss.center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      dienst(tester).isOn,
      !vorher,
      reason: 'Keine tote Ecke: Der Tipp aufs Schloss schaltet den Ton.',
    );
    expect(sperre(), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Auch im Stickerbuch (WeltBuchKopfzeile) und im Puzzle öffnet '
      'der lange Druck die Sperre; bestanden → Eltern-Bereich', (tester) async {
    await starteApp(tester);

    // Stickerbuch: eigener Lautsprecher (WeltBuchKopfzeile) plus Zurück-Knopf.
    await tester.tap(find.byKey(navBuch).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(zurueckKnopf), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(zurueckKnopf),
        matching: find.byIcon(Icons.lock_outline_rounded),
      ),
      findsNothing,
      reason: 'Nur der Lautsprecher trägt den Schloss-Hinweis.',
    );
    expect(schlossAmLautsprecher(), findsOneWidget);
    // Keines der anderen Schloss-Symbole der App trägt der Knopf: Sonst
    // melde eine Prüfung „kein gesperrter Slot“ im Stickerbuch den Hinweis
    // als Schloss, oder die Zählung des Dialog-Schlosses den Hinweis mit.
    for (final symbol in const <IconData>[
      Icons.lock,
      Icons.lock_rounded,
      Icons.lock_outline,
    ]) {
      expect(
        fremdesSchlossAmLautsprecher(symbol),
        findsNothing,
        reason: 'Hinweis ist nicht $symbol',
      );
    }
    await langerDruck(tester);
    expect(sperre(), findsOneWidget);
    expect(sheet(), findsNothing);
    await loeseSperre(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(sheet(), findsOneWidget);
    await tester.tapAt(const Offset(30, 60));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(sheet(), findsNothing);

    // Puzzle: fester Pump statt pumpAndSettle (Flame-Game tickt im Bereich).
    await tester.tap(find.byKey(const ValueKey<String>('touch-nav-spielen')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(homePuzzle).hitTestable());
    await tester.pump(const Duration(milliseconds: 800));
    expect(schlossAmLautsprecher(), findsOneWidget);
    await langerDruck(tester);
    expect(sperre(), findsOneWidget);
    expect(sheet(), findsNothing);
    await loeseSperre(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(sheet(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mathe-Spiel (Schatzsuche): Der lange Druck auf den '
      'Lautsprecher des Spiels öffnet die Sperre, erst danach das Sheet', (
    tester,
  ) async {
    await starteApp(tester);
    await tester.tap(find.byKey(homeSchatzsuche).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(SchatzsucheScreen), findsOneWidget);

    await langerDruck(tester);
    expect(sperre(), findsOneWidget);
    expect(sheet(), findsNothing);

    await loeseSperre(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(sperre(), findsNothing);
    expect(sheet(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
