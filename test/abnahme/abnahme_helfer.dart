import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_screen.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/widgets/teile_balken.dart';
import 'package:lernolino/widgets/sound_toggle.dart';

import '../helfer/sperre_helfer.dart';

// Gemeinsame Helfer der Abnahmetests.
//
// Die Tests starten die echte Anwendung (Wurzel aus `main.dart`) und steuern
// sie ausschließlich so, wie ein Nutzer sie erlebt: Tippen, Ziehen,
// Navigation über die untere Leiste – Ergebnis geprüft am Sichtbaren.
//
// Einstieg seit dem Bilderbuch-Upgrade (AP1, Option A des Owners): Die App
// startet auf dem Home-Screen 01_home („Was spielen wir heute?“). Das Puzzle
// öffnet die Karte „Puzzeln“ (`home-puzzle`), das Stickerbuch der Reiter
// „Stickerbuch“ der unteren Navigation (`touch-nav-buch`), zurück führt der
// Reiter „Spielen“ (`touch-nav-spielen`). Der Lautsprecher-Knopf der
// Kopfleiste trägt den Key `touch-ton`.
//
// STAND (Test-Lauf zu PR #25): Alle Abnahmetests sind auf den Home-Start
// umgestellt – die Puzzle-Abläufe (stickerbuch_regression, puzzle_*,
// sound_abnahme N6/N7, n9_sound_politur, n13_home N13-2, icon, rename N4-5,
// apk_display_regression) öffnen das Puzzle über `oeffnePuzzle`, der
// Lautsprecher ist überall `lautstaerkeKnopf()` (`touch-ton`). Die n10-Tests
// scopen Antwort-Ziffern auf den Spiel-Screen, weil der Home-Screen hinter
// der Route dieselben Ziffern als Zähler zeigt („0“ Sterne, „20“ Münzen).
// n13_home_ui (Goldens/Layout der alten Auswahl) ist entfallen – die
// Abnahme AP1 (ap1_home_abnahme_test) prüft denselben Bildschirm strenger.
//
// STAND (Test-Lauf zu PR #27, AP2): Das Puzzle trägt den Bilderbuch-Look
// (Entwurf 02_puzzle/03_puzzle_geschafft). Texte der Fortschritts-Karte:
// „Sticker N · Teil T von 3“ (statt „Sticker N: T/3 Teile“); Belohnung:
// „Super gemacht!“ mit drei Teile-Balken (statt „Geschafft!“/„Sticker
// komplett!“ als Titel und „T/3“) – `erwarteBelohnungsOverlay` prüft die
// sichtbar gefüllten Balken. Vorbelegter Fortschritt läuft über
// `LernolinoApp(progressController:)` (Seam AP1b). Das Stickerbuch (AP3)
// zeigt seit AP3 (PR #28, Entwurf 04_stickerbuch) den Fortschritt als
// Buch-Seite (Key `buch-seite`, Zähler „N / 5“, Slot-Semantik „Sticker N
// komplett“ / „Aktueller Sticker N, Teil T von 3“ / „Noch verborgener Sticker
// N“, Play-Knopf `touch-buch-play`); die frühere Textform „Sticker N: T/3
// Teile“, „?“-Platzhalter und „Stickerbuch voll: 5/5“ sind entfallen.
/// Keys des Bilderbuch-Home-Screens (Vertrag AP1, `factory/KONVENTIONEN.md`).
const Key homePuzzle = ValueKey<String>('home-puzzle');
const Key homeSchatzsuche = ValueKey<String>('home-schatzsuche');
const Key homeMarkt = ValueKey<String>('home-markt');
const Key homeDuell = ValueKey<String>('home-duell');
const Key navSpielen = ValueKey<String>('touch-nav-spielen');
const Key navBuch = ValueKey<String>('touch-nav-buch');
const Key tonKnopf = ValueKey<String>('touch-ton');
const Key zurueckKnopf = ValueKey<String>('touch-zurueck');

Finder spielFlaeche() => find.byWidgetPredicate((w) => w is GameWidget);

/// Prüft, dass der Home-Screen 01_home mit seinen vier Karten sichtbar ist.
void erwarteHomeScreen(WidgetTester tester) {
  expect(
    find.byType(HomeScreen),
    findsOneWidget,
    reason:
        'Die App muss auf dem Home-Screen (01_home) starten – seit AP1 ist '
        'der Home-Screen der Einstieg, nicht mehr das laufende Puzzle.',
  );
  expect(find.text('Was spielen wir heute?'), findsOneWidget);
  for (final key in const <Key>[
    homePuzzle,
    homeSchatzsuche,
    homeMarkt,
    homeDuell,
  ]) {
    expect(find.byKey(key), findsOneWidget, reason: 'Karte $key fehlt');
  }
}

/// Hochkant-„Phone“-Darstellung (Portrait) für die Abnahmetests.
///
/// Die App ist laut Spezifikation aufs Pixel 7 Pro (412 × 915 dp, Portrait)
/// abgestimmt. Im Test läuft jedoch die Ersatzschrift Ahem mit quadratischen,
/// rund doppelt so breiten Metriken wie jede echte Schrift – bei exakt
/// 412 dp liefe allein dadurch die Navigationsleiste über (auf dem Gerät mit
/// der echten Standardschrift passt sie locker). Die Abnahme prüft Abläufe,
/// nicht Lettering: Daher ein Portrait-Format, das mit den Test-Schriftmetriken
/// ohne Überlauf auskommt. Das echte Display-Mapping bleibt Gerätests
/// vorbehalten (Umgebung „keine“).
void stellePixelDarstellungEin(WidgetTester tester) {
  tester.view.physicalSize = const Size(520 * 3, 915 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Startet die echte App-Wurzel (entspricht `runApp(LernolinoApp())`) und
/// prüft, dass der Home-Screen 01_home erscheint.
///
/// Über [schluessel] lässt sich ein App-„Neustart“ erzwingen (frischer
/// Zustand, wie nach dem Schließen und erneuten Öffnen der App).
Future<void> starteApp(WidgetTester tester, {Key? schluessel}) async {
  await tester.pumpWidget(LernolinoApp(key: schluessel));
  // Erste Bilder dekodieren und den Home-Screen einschwingen lassen.
  await tester.pump(const Duration(milliseconds: 400));
  erwarteHomeScreen(tester);
}

/// Startet die echte App-Wurzel mit vorbelegtem Fortschritt; der Home-Screen
/// ist sichtbar.
///
/// Die N1-Spezifikation erlaubt ausdrücklich: „Nach dem 15. gelösten Puzzle
/// (im Testablauf darf der Fortschritt dafür vorbelegt werden) …“. Seit AP1b
/// bietet `LernolinoApp` dafür die Seam `progressController` – dieselbe
/// Wurzel wie `runApp` (Bilderbuch-Theme, AudioScope, ProgressScope), kein
/// nachgebildeter Aufbau mehr.
///
/// Über [schluessel] lässt sich ein App-„Neustart“ mit anderem Vorbelegungs-
/// Stand erzwingen (frischer Widget-Baum; die Wurzel liest den Controller nur
/// einmal beim Start).
Future<void> starteAppMitFortschritt(
  WidgetTester tester,
  ProgressController controller, {
  Key? schluessel,
}) async {
  await tester.pumpWidget(
    LernolinoApp(key: schluessel, progressController: controller),
  );
  await tester.pump(const Duration(milliseconds: 400));
  erwarteHomeScreen(tester);
}

/// Öffnet das Puzzle wie ein Kind: Karte „Puzzeln“ auf dem Home-Screen
/// antippen. Das Spiel startet pausiert und braucht einen Moment, bis die
/// erste Runde geladen ist. Ist das Puzzle schon offen, passiert nichts.
Future<void> oeffnePuzzle(WidgetTester tester) async {
  if (spielFlaeche().evaluate().isNotEmpty) return;
  expect(
    find.byKey(homePuzzle),
    findsOneWidget,
    reason:
        'Zum Puzzeln muss der Home-Screen mit der Karte „Puzzeln“ sichtbar '
        'sein.',
  );
  await tester.tap(find.byKey(homePuzzle));
  // Das pausierte Spiel muss laufen: Runde laden lassen.
  await tester.pump(const Duration(milliseconds: 800));
  expect(
    spielFlaeche(),
    findsOneWidget,
    reason: 'Die Karte „Puzzeln“ muss das Puzzle öffnen.',
  );
}

/// Der Zurück-Knopf der Kopfleiste („Zurück“, Key `touch-zurueck`); führt
/// von einem Spiel-Screen zurück zum Home-Screen.
Future<void> zurueck(WidgetTester tester) async {
  expect(
    find.byKey(zurueckKnopf).hitTestable(),
    findsOneWidget,
    reason:
        'Der offene Screen braucht einen Zurück-Knopf (Kopfleiste) zurück '
        'zum Home-Screen.',
  );
  await tester.tap(find.byKey(zurueckKnopf).hitTestable());
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 400));
    if (find.byKey(navBuch).hitTestable().evaluate().isNotEmpty) break;
  }
}

/// Wechselt über die untere Navigation: `'Stickerbuch'` zeigt das
/// Stickerbuch (Reiter „Stickerbuch“), `'Puzzeln'` führt zurück zum Puzzle
/// (Reiter „Spielen“, dort Karte „Puzzeln“). Verdeckt der offene Screen die
/// Navigation, führt der Zurück-Knopf vorher zurück.
Future<void> wechsleReiter(WidgetTester tester, String name) async {
  final ziel = name == 'Stickerbuch' ? navBuch : navSpielen;
  if (find.byKey(ziel).hitTestable().evaluate().isEmpty) {
    await zurueck(tester);
  }
  expect(
    find.byKey(ziel).hitTestable(),
    findsOneWidget,
    reason: 'Reiter „$name“ muss über die untere Navigation erreichbar sein.',
  );
  await tester.tap(find.byKey(ziel).hitTestable());
  await tester.pump(const Duration(milliseconds: 400));
  if (name == 'Puzzeln') await oeffnePuzzle(tester);
}

/// Die laufende Puzzle-Instanz hinter dem GameWidget der App.
PuzzleGame spielVon(WidgetTester tester) {
  final widget = tester.widget<GameWidget>(spielFlaeche());
  return widget.game! as PuzzleGame;
}

/// Zieht das Teil [pieceId] mit echtem Touch an die Mitte von Slot
/// [slotIndex] und lässt es dort los (80 ms für Snap/Einrasten).
Future<void> zieheTeilZuSlot(
  WidgetTester tester,
  PuzzleGame game,
  int pieceId,
  int slotIndex,
) async {
  final piece = game.pieces[pieceId];
  final slot = game.slots[slotIndex];
  final renderBox =
      tester.renderObject(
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

/// Löst die laufende Runde komplett per Touch: alle 9 Teile der Reihe nach
/// vom Ablagefach in ihr richtiges Feld ziehen.
Future<void> lostPuzzleDurchTouch(WidgetTester tester, PuzzleGame game) async {
  for (var i = 0; i < game.pieces.length; i++) {
    final piece = game.pieces.firstWhere((p) => !p.placed);
    await zieheTeilZuSlot(tester, game, piece.pieceId, piece.pieceId);
  }
}

/// Wartet das Ende des 600-ms-Erfolgsmoments ab und prüft das sichtbare
/// Belohnungs-Overlay: Titel und die sichtbare Teile-Anzeige. Seit dem
/// Bilderbuch-Upgrade (AP2, Entwurf 03_puzzle_geschafft) zeigt die Belohnung
/// statt des Texts „X/3“ drei Teile-Balken, [erwartetesTeil] davon gefüllt
/// (Koralle), die übrigen blass.
Future<void> erwarteBelohnungsOverlay(
  WidgetTester tester, {
  required int erwartetesTeil,
  String? erwarteterTitel,
}) async {
  await tester.pump(const Duration(milliseconds: 700));
  final overlay = find.byType(StickerRewardOverlay);
  expect(
    overlay,
    findsOneWidget,
    reason: 'Belohnungs-Overlay muss nach dem Erfolgsmoment erscheinen',
  );
  if (erwarteterTitel != null) {
    expect(find.text(erwarteterTitel), findsOneWidget);
  }
  expect(
    find.text('Super gemacht!'),
    findsOneWidget,
    reason: 'Titel der Belohnung (Entwurf 03_puzzle_geschafft)',
  );
  final balken = find.descendant(
    of: overlay,
    matching: find.byType(TeileBalken),
  );
  expect(balken, findsOneWidget, reason: 'Teile-Balken der Belohnung fehlt');
  expect(tester.widget<TeileBalken>(balken).von, 3,
      reason: 'Drei Teile-Balken wie im Entwurf');
  // Sichtbar gefüllt: die Balken in Koralle.
  final gefuellt = find.descendant(
    of: balken,
    matching: find.byWidgetPredicate((w) {
      if (w is! Container) return false;
      final d = w.decoration;
      return d is BoxDecoration && d.color == BilderbuchFarben.koralle;
    }),
  );
  expect(
    gefuellt,
    findsNWidgets(erwartetesTeil),
    reason:
        'Belohnung zeigt $erwartetesTeil von 3 Teile-Balken gefüllt (Kontrakt '
        'ap2_puzzle_abnahme_test, Entwurf 03)',
  );
}

/// Drückt den großen „Weiter“-Pfeil des Belohnungs-Overlays und wartet, bis
/// das nächste Motiv geladen ist.
Future<void> tippeWeiter(WidgetTester tester) async {
  await tester.tap(find.text('Weiter'));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Der sichtbare Lautsprecher-Knopf: die Kopfleiste des Bilderbuch-Stils
/// (`touch-ton`); solange ein Screen noch den bisherigen Lautsprecher-Schalter
/// trägt, ist es dieser.
Finder lautstaerkeKnopf() {
  final bilderbuch = find.byKey(tonKnopf).hitTestable();
  if (bilderbuch.evaluate().isNotEmpty) return bilderbuch;
  final bisher = find.byType(SoundToggle).hitTestable();
  expect(
    bisher,
    findsOneWidget,
    reason: 'Der Lautsprecher-Knopf muss auf dem Bildschirm sichtbar sein.',
  );
  return bisher;
}

/// Tippt den Lautsprecher-Knopf (Ton an/aus).
Future<void> tippeTonSchalter(WidgetTester tester) async {
  await tester.tap(lautstaerkeKnopf());
  await tester.pump(const Duration(milliseconds: 250));
}

/// Der Sperren-Dialog der Erwachsenen-Sperre (Issue #85, Key `sperre_dialog`).
Finder sperreDialog() => find.byKey(SperreKeys.dialog);

/// Besteht die Erwachsenen-Sperre wie ein Erwachsener (Issue #85 AP2): Nach
/// dem langen Druck auf den Lautsprecher steht der Sperren-Dialog mit dem
/// Hinweis für den Eltern-Bereich über dem Bildschirm – der Erwachsene liest
/// die Aufgabe „a × b“ vom Bildschirm, tippt das Produkt über den
/// Ziffernblock und bestätigt; erst danach öffnet das Eltern-Sheet (der
/// Aufrufer prüft es). Wartet, bis der Dialog geschlossen ist.
Future<void> bestaetigeErwachsenenSperre(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  expect(
    sperreDialog().hitTestable(),
    findsOneWidget,
    reason:
        'Langer Druck auf den Lautsprecher öffnet zuerst die '
        'Erwachsenen-Sperre (Issue #85 AP2), nicht den Eltern-Bereich.',
  );
  expect(
    find.text(SperreTexte.hinweisElternBereich),
    findsOneWidget,
    reason: 'Der Sperren-Dialog kündigt den Eltern-Bereich an.',
  );
  await loeseSperre(tester);
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  expect(
    sperreDialog(),
    findsNothing,
    reason: 'Nach bestandener Sperre schließt der Sperren-Dialog.',
  );
}

/// Öffnet die Ton-Einstellungen wie ein Erwachsener: langes Drücken auf den
/// Lautsprecher-Knopf, dann die Erwachsenen-Sperre bestehen (Issue #85 AP2).
Future<void> oeffneTonEinstellungen(WidgetTester tester) async {
  await tester.longPress(lautstaerkeKnopf());
  await bestaetigeErwachsenenSperre(tester);
  expect(
    find.text('Lautstärke'),
    findsOneWidget,
    reason: 'Das Einstellungs-Panel muss geöffnet sein',
  );
}
