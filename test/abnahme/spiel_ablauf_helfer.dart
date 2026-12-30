import 'dart:io';

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/games/schatzsuche/welt.dart';
import 'package:lernolino/games/markt/stand_screen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/screens/market/waren_regal.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_karte.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatzsuche_screen.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/welten/sticker_katalog.dart' as welten;

import 'abnahme_helfer.dart';

/// Spiel-Abläufe der Abnahmetests: die vier Spiele der App so gespielt, wie
/// ein Kind sie erlebt – alles über den Bildschirm (Tippen, Ziehen), nichts
/// über interne Aufrufe. Dazu das Ablesen des ganzen Fortschritts (Home,
/// Stickerbuch, Duell) und das Speichern von Bildschirmfotos.
///
/// Die Abläufe sind die der AP1-Abnahme (`puzzle_fortschrittserhalt_abnahme_
/// test.dart`), hier als Top-Level-Funktionen für mehrere Testdateien.
///
/// Gelesen wird nur vom Bildschirm: der Zauberspruch auf dem Band, die Zahlen
/// auf den Blasen, Preisschildern und Münzen. Die Rechnung macht der Test wie
/// das Kind – selbst.

/// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
const Size kleinGeraet = Size(600, 960);
const Size grossGeraet = Size(800, 1280);

/// Feste Startwerte der Test-Seams (Aufgaben der drei Mathe-Spiele stehen
/// damit in jedem Lauf gleich; gerechnet wird vom Bildschirm).
const int spielSeed = 42;

Finder key(String id) => find.byKey(ValueKey<String>(id));

/// Der ganze Fortschritt, wie ein Kind ihn auf den Bildschirmen liest.
class FortschrittsAnzeige {
  const FortschrittsAnzeige({
    required this.stufe,
    required this.sterne,
    required this.muenzen,
    required this.puzzle,
    required this.schaetze,
    required this.markt,
    required this.urkunden,
    required this.buchSticker,
    required this.liga,
  });

  /// Klassenstufe der Kopfleisten-Pille („Stufe N“).
  final String stufe;

  /// Sterne (XP) der Kopfleisten-Pille.
  final int sterne;

  /// Münzen der Kopfleisten-Pille.
  final int muenzen;

  /// Zähler der vier Spielkarten auf dem Home (Puzzle, Schatzsuche,
  /// Mathe-Markt, Rechen-Duell): gelöste Puzzles, Schatz-Sticker, Markt-
  /// Sticker, Urkunden.
  final int puzzle;
  final int schaetze;
  final int markt;
  final int urkunden;

  /// Zähler des Reiters „Puzzle-Sticker“ im Stickerbuch: vollständige
  /// Sticker („N / 5“) – drei Teile ergeben einen Sticker.
  final int buchSticker;

  /// Text des Liga-Bands im Duell („Bronze-Liga“).
  final String liga;

  /// Die Anzeige, die der App zu [stand] zeigt – zum Abgleich „gespeichert =
  /// sichtbar“.
  factory FortschrittsAnzeige.vonStand(ProgressState stand) =>
      FortschrittsAnzeige(
        stufe: '${stand.klasse}',
        sterne: stand.xp,
        muenzen: stand.muenzen,
        puzzle: stand.solvedPuzzles,
        schaetze: stand.schatzSticker,
        markt: stand.marktSticker,
        urkunden: stand.duellUrkunden,
        buchSticker: stand.completedStickers,
        liga: stand.duellLigaWert.anzeigeName,
      );

  FortschrittsAnzeige kopie({
    String? stufe,
    int? sterne,
    int? muenzen,
    int? puzzle,
    int? schaetze,
    int? markt,
    int? urkunden,
    String? liga,
  }) => FortschrittsAnzeige(
    stufe: stufe ?? this.stufe,
    sterne: sterne ?? this.sterne,
    muenzen: muenzen ?? this.muenzen,
    puzzle: puzzle ?? this.puzzle,
    schaetze: schaetze ?? this.schaetze,
    markt: markt ?? this.markt,
    urkunden: urkunden ?? this.urkunden,
    buchSticker: buchSticker,
    liga: liga ?? this.liga,
  );

  @override
  String toString() =>
      'Stufe $stufe, $sterne Sterne, $muenzen Münzen; Karten $puzzle/'
      '${ProgressState.totalPuzzles}, $schaetze/${ProgressState.schatzStickerCount}, '
      '$markt/${ProgressState.marktStickerCount}, $urkunden/'
      '${ProgressState.duellUrkundenCount}; Stickerbuch $buchSticker/'
      '${ProgressState.stickerCount}; Liga-Band „$liga“';
}

// ---- App und Bildschirmfotos -----------------------------------------------

void stelleGroesseEin(WidgetTester tester, Size groesse) {
  tester.view.physicalSize = groesse * 2;
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = 1.0;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße mit
/// dem Fortschritt [controller] – leerer Start oder vorbelegt – und festen
/// Seeds; der Home-Screen ist sichtbar.
Future<void> starteAppMitStand(
  WidgetTester tester,
  Size groesse,
  ProgressController controller,
) async {
  stelleGroesseEin(tester, groesse);
  await tester.pumpWidget(
    LernolinoApp(
      progressController: controller,
      schatzSeed: spielSeed,
      marktSeed: spielSeed,
      duellSeed: spielSeed,
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
  erwarteHomeScreen(tester);
}

/// Lässt die Grafiken dekodieren (nur für die Bildschirmfotos).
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

/// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
Future<void> bildschirmfoto(WidgetTester tester, String name) async {
  Directory('build/abnahme-bilder').createSync(recursive: true);
  final vorher = autoUpdateGoldenFiles;
  autoUpdateGoldenFiles = true;
  try {
    await expectLater(
      find.byType(LernolinoApp),
      matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
    );
  } finally {
    autoUpdateGoldenFiles = vorher;
  }
}

/// Wartet, bis [verschwunden] nicht mehr im Baum steht (Routenwechsel).
Future<void> warteBisWeg(WidgetTester tester, Finder verschwunden) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 400));
    if (verschwunden.evaluate().isEmpty) break;
  }
  expect(
    verschwunden,
    findsNothing,
    reason: 'Der Screen muss nach „Fertig“/„Zurück“ geschlossen sein.',
  );
  await tester.pump(const Duration(milliseconds: 400));
}

// ---- Sichtbarer Fortschritt ------------------------------------------------

/// Die sichtbare Kopfleiste (nur der eingeblendete Bereich der App-Shell
/// bzw. der offene Screen) mit ihren Pillen: „Stufe N“, Sterne (XP), Münzen.
void erwarteKopfleiste(
  WidgetTester tester, {
  required String wo,
  String? stufe,
  int? sterne,
  int? muenzen,
  String? titel,
}) {
  final kopf = find.byType(Kopfleiste);
  expect(kopf, findsOneWidget, reason: '$wo: Kopfleiste fehlt');
  if (titel != null) {
    expect(
      find.descendant(of: kopf, matching: find.text(titel)),
      findsOneWidget,
      reason: '$wo: Titel „$titel“ der Kopfleiste',
    );
  }
  if (stufe != null) {
    expect(
      find.descendant(of: kopf, matching: find.text('Stufe $stufe')),
      findsOneWidget,
      reason: '$wo: Die Stufen-Pille zeigt „Stufe $stufe“ (Klasse $stufe)',
    );
  }
  if (sterne != null) {
    expect(
      find.descendant(of: kopf, matching: find.text('$sterne')),
      findsOneWidget,
      reason: '$wo: Die Stern-Pille zeigt $sterne Sterne (XP)',
    );
  }
  if (muenzen != null) {
    expect(
      find.descendant(of: kopf, matching: find.text('$muenzen')),
      findsOneWidget,
      reason: '$wo: Die Münz-Pille zeigt $muenzen Münzen',
    );
  }
}

/// Die Zähler-Pillen der vier Spielkarten auf dem Home-Screen („N / M“).
void erwarteHomeKarten(
  WidgetTester tester, {
  required String wo,
  required int puzzle,
  required int schaetze,
  required int markt,
  required int urkunden,
}) {
  expect(find.byType(HomeScreen), findsOneWidget, reason: '$wo: Home');
  for (final (karte, text) in <(Key, String)>[
    (homePuzzle, '$puzzle / ${ProgressState.totalPuzzles}'),
    (homeSchatzsuche, '$schaetze / ${ProgressState.schatzStickerCount}'),
    (homeMarkt, '$markt / ${ProgressState.marktStickerCount}'),
    (homeDuell, '$urkunden / ${ProgressState.duellUrkundenCount}'),
  ]) {
    expect(
      find.descendant(of: find.byKey(karte), matching: find.text(text)),
      findsOneWidget,
      reason: '$wo: Zähler der Karte $karte muss „$text“ zeigen',
    );
  }
}

/// Öffnet das 15-Slot-Welt-Stickerbuch (Issue #38 AP2/AP3) über die untere
/// Navigation und prüft die freigeschalteten Slots (0..14) sowie den
/// Fortschritts-Zähler (`N von 15 Stickern`). Danach ist das Stickerbuch noch
/// offen.
Future<void> oeffneBuchUndPruefeWeltSlots(
  WidgetTester tester, {
  required String wo,
  required int buchSticker,
  required int schaetze,
  required int markt,
  required int urkunden,
}) async {
  expect(
    find.byKey(navBuch).hitTestable(),
    findsOneWidget,
    reason: '$wo: Reiter „Stickerbuch“ der unteren Navigation',
  );
  await tester.tap(find.byKey(navBuch).hitTestable());
  await tester.pump(const Duration(milliseconds: 400));
  expect(
    find.byType(StickerbuchScreen).hitTestable(),
    findsOneWidget,
    reason: '$wo: Das Stickerbuch ist geöffnet',
  );
  expect(
    find.byKey(StickerbuchKeys.raster),
    findsOneWidget,
    reason: '$wo: 15-Slot-Raster des Welt-Stickerbuchs sichtbar',
  );
  final erwartet = welten.StickerKatalog.abgeleiteteSlots(
    completedPuzzles: buchSticker,
    schatzSticker: schaetze,
    marktSticker: markt,
    duellUrkunden: urkunden,
  ).toSet();
  expect(
    tester
        .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
        .properties
        .label,
    '${erwartet.length} von ${welten.StickerKatalog.anzahlSlots} Stickern',
    reason: '$wo: Fortschritts-Sterne im Stickerbuch',
  );
  for (var i = 0; i < welten.StickerKatalog.anzahlSlots; i++) {
    final slot = find.byKey(StickerbuchKeys.slot(i));
    if (erwartet.contains(i)) {
      expect(
        find.descendant(of: slot, matching: find.byType(Image)),
        findsOneWidget,
        reason: '$wo: Slot $i muss freigeschaltet sein',
      );
    } else {
      expect(
        find.descendant(of: slot, matching: find.byIcon(Icons.lock_rounded)),
        findsOneWidget,
        reason: '$wo: Slot $i muss gesperrt sein',
      );
    }
  }
}

/// Zurück zum Home über den Reiter „Spielen“ der unteren Navigation.
Future<void> zurueckZumHome(WidgetTester tester) async {
  expect(
    find.byKey(navSpielen).hitTestable(),
    findsOneWidget,
    reason: 'Reiter „Spielen“ der unteren Navigation',
  );
  await tester.tap(find.byKey(navSpielen).hitTestable());
  await tester.pump(const Duration(milliseconds: 400));
  erwarteHomeScreen(tester);
}

/// Öffnet das Duell nur, um das Liga-Band zu lesen, und geht zurück.
Future<String> liesLigaBand(WidgetTester tester) async {
  await oeffneDuell(tester);
  expect(duellLigaBand(), findsOneWidget, reason: 'Liga-Band des Duells');
  final text = tester
      .widget<Text>(
        find.descendant(of: duellLigaBand(), matching: find.byType(Text)),
      )
      .data!;
  expect(
    imDuell(key('touch-zurueck')).hitTestable(),
    findsOneWidget,
    reason: 'Zurück-Knopf des Duells',
  );
  await tester.tap(imDuell(key('touch-zurueck')).hitTestable());
  await warteBisWeg(tester, duell());
  erwarteHomeScreen(tester);
  return text;
}

/// Liest den ganzen Fortschritt wie ein Kind nach einem Übergang – Home
/// (Stufe, Sterne, Münzen, vier Karten), Stickerbuch (vier Reiter), Duell
/// (Liga-Band) – und vergleicht mit [erwartet]. Endet auf dem Home-Screen.
Future<void> erwarteGanzenFortschritt(
  WidgetTester tester, {
  required String wo,
  required FortschrittsAnzeige erwartet,
}) async {
  erwarteKopfleiste(
    tester,
    wo: '$wo – Home',
    stufe: erwartet.stufe,
    sterne: erwartet.sterne,
    muenzen: erwartet.muenzen,
  );
  erwarteHomeKarten(
    tester,
    wo: '$wo – Home',
    puzzle: erwartet.puzzle,
    schaetze: erwartet.schaetze,
    markt: erwartet.markt,
    urkunden: erwartet.urkunden,
  );
  await oeffneBuchUndPruefeWeltSlots(
    tester,
    wo: '$wo – Stickerbuch',
    buchSticker: erwartet.buchSticker,
    schaetze: erwartet.schaetze,
    markt: erwartet.markt,
    urkunden: erwartet.urkunden,
  );
  await zurueckZumHome(tester);
  expect(
    await liesLigaBand(tester),
    erwartet.liga,
    reason: '$wo – Liga-Band des Duells',
  );
}

// ---- Rechen-Duell ----------------------------------------------------------

Finder duell() => find.byType(DuellScreen);
Finder imDuell(Finder matching) =>
    find.descendant(of: duell(), matching: matching);
Finder duellSpruch() => imDuell(find.byKey(DuellKeys.spruch));
Finder duellZauberspruch() => imDuell(find.byKey(DuellKeys.zauberspruch));
Finder duellLigaBand() => imDuell(key('duell-liga'));
Finder duellRundenEnde() => imDuell(key('duell-rundenende'));
Finder blaseTouch(int i) => imDuell(key('touch-antwort-duell-$i'));
Finder blase(int i) => imDuell(find.byKey(DuellKeys.antwort(i)));

/// Öffnet das Duell wie ein Kind: Karte „Rechen-Duell“ auf dem Home.
Future<void> oeffneDuell(WidgetTester tester) async {
  final einstieg = find.byKey(homeDuell).hitTestable();
  expect(einstieg, findsOneWidget, reason: 'Home mit Karte „Rechen-Duell“');
  await tester.tap(einstieg);
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  expect(
    duell().hitTestable(),
    findsOneWidget,
    reason: 'Die Karte „Rechen-Duell“ muss das Duell öffnen.',
  );
  expect(duellSpruch(), findsOneWidget, reason: 'Der erste Zauberspruch');
}

/// Löst den Spruch wie ein Kind: lesen und selbst ausrechnen (Klasse 1
/// und 2 stellen „a + b“/„a − b“; die übrigen Formen für Klasse 3/4 –
/// Sachtexte mit angehängter Frage, davor ein Satz).
int rechneDuell(String spruch) {
  final m = RegExp(r'^(\d+)\s*([+−×÷])\s*(\d+)$').firstMatch(spruch);
  if (m != null) {
    final a = int.parse(m.group(1)!);
    final b = int.parse(m.group(3)!);
    return switch (m.group(2)) {
      '+' => a + b,
      '−' => a - b,
      '×' => a * b,
      _ => a ~/ b,
    };
  }
  // Die Sachtexte: ein Satz mit den Zahlen, danach die Frage.
  var t = RegExp(r'^Der Drache findet (\d+) Münzen zu seinen (\d+)\.')
      .firstMatch(spruch);
  if (t != null) return int.parse(t.group(1)!) + int.parse(t.group(2)!);
  t = RegExp(r'^Von (\d+) Sternen am Himmel verschwinden (\d+)\.')
      .firstMatch(spruch);
  if (t != null) return int.parse(t.group(1)!) - int.parse(t.group(2)!);
  t = RegExp(r'^Anna hat (\d+) Tüten mit je (\d+) Äpfeln\.').firstMatch(spruch);
  if (t != null) return int.parse(t.group(1)!) * int.parse(t.group(2)!);
  t = RegExp(r'^Die Burg zählt (\d+) Steine, (\d+) fallen ab\.')
      .firstMatch(spruch);
  if (t != null) return int.parse(t.group(1)!) - int.parse(t.group(2)!);
  t = RegExp(r'^Ein Schiff lädt (\d+) Kisten mit je (\d+) Münzen\.')
      .firstMatch(spruch);
  if (t != null) return int.parse(t.group(1)!) * int.parse(t.group(2)!);
  fail('Unbekannter Spruch auf dem Band: „$spruch“');
}

String duellSpruchVon(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(of: duellZauberspruch(), matching: find.byType(Text)),
    )
    .data!;

/// Funkis Grafik im Duell: der Asset-Pfad seiner Grafik (`drache_denkt`,
/// `drache`, `drache_freut`) – das Bild unter `duell-drache`.
String funkiGrafik(WidgetTester tester) => assetVon(
  tester.widget<Image>(
    find.descendant(
      of: imDuell(find.byKey(DuellKeys.drache)),
      matching: find.byType(Image),
    ),
  ),
);

/// Der Text in Funkis Sprechblase, wie er dasteht („Hmm … 11 minus 5 …“,
/// „Hmm … vielleicht 28?“, „Ich hab’s! 6“). Wirft, wenn Funki schweigt.
String funkiBlase(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(
        of: imDuell(
          find.byWidgetPredicate((w) {
            final k = w.key;
            return k == DuellKeys.dracheDenkt || k == DuellKeys.dracheWahl;
          }),
        ),
        matching: find.byType(Text),
      ),
    )
    .data!;

/// Gefüllte Sterne (Grafik `stern`) einer Spielerkarte des Duells – so liest
/// ein Kind den Punktestand: [karte] ist `DuellKeys.kindSterne` („Du“) oder
/// `DuellKeys.dracheSterne` („Funki“).
int duellSterne(WidgetTester tester, Key karte) => find
    .descendant(
      of: find.byKey(karte),
      matching: find.byWidgetPredicate(
        (w) => w is Image && assetVon(w) == BilderbuchAssets.stern,
      ),
    )
    .evaluate()
    .length;

/// Antwort-Blasen mit ihrer Zahl: (Index, Zahl) in Reihenfolge.
List<(int, int)> blasen(WidgetTester tester) {
  final liste = <(int, int)>[];
  for (var i = 0; i < 6; i++) {
    final b = blase(i);
    if (b.evaluate().isEmpty) break;
    final text = tester
        .widgetList<Text>(find.descendant(of: b, matching: find.byType(Text)))
        .map((t) => t.data ?? '')
        .firstWhere(RegExp(r'^\d+$').hasMatch, orElse: () => '');
    if (text.isEmpty) break;
    liste.add((i, int.parse(text)));
  }
  return liste;
}

/// Löst die Aufgabe wie ein Kind und lässt das kurze Feiern verstreichen.
Future<void> loeseDuellFrage(WidgetTester tester) async {
  final ergebnis = rechneDuell(duellSpruchVon(tester));
  final blaseMit = blasen(tester).where((b) => b.$2 == ergebnis).toList();
  expect(
    blaseMit,
    hasLength(1),
    reason:
        'Die Antwort $ergebnis muss als Blase wählbar sein – Blasen: '
        '${blasen(tester).map((b) => b.$2).toList()}',
  );
  await tester.tap(blaseTouch(blaseMit.single.$1).hitTestable());
  await tester.pump(const Duration(milliseconds: 120));
  await tester.pump(const Duration(milliseconds: 1480));
}

/// Tippt wie ein Kind daneben: eine Blase mit einer falschen Zahl. Seit AP3
/// (Issue 37) kostet die falsche Antwort die laufende Aufgabe: Funki holt
/// den Stern, dargestellt wie sein Treffer nach Time-out – er freut sich,
/// seine Blase nennt die richtige Antwort („Ich hab’s! N“), statt des
/// Spruch-Bands steht das Lob-Band, die Antwort-Blasen bleiben stehen und
/// sind gesperrt; keinen eigenen Hinweis, kein Wobble. Das Duell läuft
/// weiter wie nach einem Time-out (kein Rundenende): Nach der kurzen
/// Darstellung (1,4 s) kommt die nächste Aufgabe von selbst. Danach ist der
/// Screen noch in dieser Verlust-Darstellung (rund 1,1 s übrig).
///
/// Gibt die richtige Antwort der verlorenen Aufgabe zurück.
Future<int> tippeDuellFalsch(WidgetTester tester) async {
  final spruchVorher = duellSpruchVon(tester);
  final ergebnis = rechneDuell(spruchVorher);
  final falsche = blasen(tester).where((b) => b.$2 != ergebnis).toList();
  expect(falsche, isNotEmpty, reason: 'Es gibt Blasen mit falschen Zahlen');
  final sterneKindVorher = duellSterne(tester, DuellKeys.kindSterne);
  final sterneFunkiVorher = duellSterne(tester, DuellKeys.dracheSterne);
  await tester.tap(blaseTouch(falsche.first.$1).hitTestable());
  await tester.pump(const Duration(milliseconds: 300));
  expect(
    funkiGrafik(tester),
    BilderbuchAssets.dracheFreut,
    reason: 'Funki freut sich über den Stern der verloren gegangenen Aufgabe',
  );
  expect(
    imDuell(find.byKey(DuellKeys.dracheWahl)),
    findsOneWidget,
    reason: 'Funkis Sprechblase steht neben ihm',
  );
  expect(
    funkiBlase(tester),
    'Ich hab’s! $ergebnis',
    reason: 'Funkis Blase nennt die richtige Antwort („$spruchVorher“)',
  );
  expect(
    imDuell(find.byKey(DuellKeys.lob)),
    findsOneWidget,
    reason: 'Das Lob-Band steht statt des Spruch-Bands',
  );
  expect(
    duellSpruch(),
    findsNothing,
    reason: 'Die verlorene Aufgabe „$spruchVorher“ steht nicht mehr auf dem Band',
  );
  expect(
    imDuell(find.byKey(DuellKeys.hinweis)),
    findsNothing,
    reason:
        'Seit AP3 zeigt das Duell nach einer falschen Antwort keinen '
        'eigenen Hinweis mehr (Darstellung wie nach Time-out)',
  );
  expect(
    duellSterne(tester, DuellKeys.dracheSterne),
    sterneFunkiVorher + 1,
    reason: 'Der Stern der Aufgabe liegt bei Funki',
  );
  expect(
    duellSterne(tester, DuellKeys.kindSterne),
    sterneKindVorher,
    reason: 'Für die falsche Antwort bekommt das Kind keinen Stern',
  );
  expect(
    duellRundenEnde(),
    findsNothing,
    reason: 'Eine falsche Antwort beendet das Duell nicht (es geht weiter)',
  );
  return ergebnis;
}

/// Spielt das laufende Duell bis zum Rundenende (fünf Sterne fürs Kind).
Future<void> gewinneDuell(WidgetTester tester) async {
  var schutz = 0;
  while (duellRundenEnde().evaluate().isEmpty) {
    await loeseDuellFrage(tester);
    if (++schutz > 12) fail('Das Duell wird nach 12 Aufgaben nicht beendet.');
  }
  await tester.pump(const Duration(milliseconds: 200));
  expect(
    find.text('Duell gewonnen!'),
    findsOneWidget,
    reason: 'Das Kind gewinnt das Duell (fünf Sterne)',
  );
}

/// „Nochmal“: frisches Duell über den gleichnamigen Knopf des Rundenendes.
Future<void> duellNochmal(WidgetTester tester) async {
  await tester.tap(find.byKey(DuellKeys.nochmal));
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  for (var i = 0; i < 8; i++) {
    if (duell().evaluate().length == 1) break;
    await tester.pump(const Duration(milliseconds: 400));
  }
  expect(
    duell(),
    findsOneWidget,
    reason: 'Nach „Nochmal“ läuft genau ein Duell',
  );
  expect(duellSpruch(), findsOneWidget, reason: 'Die nächste Aufgabe steht');
  expect(duellRundenEnde(), findsNothing);
}

/// „Fertig“: zurück zum Home-Screen.
Future<void> duellFertig(WidgetTester tester) async {
  expect(
    find.byKey(DuellKeys.fertig).hitTestable(),
    findsOneWidget,
    reason: 'Knopf „Fertig“ des Rundenendes',
  );
  await tester.tap(find.byKey(DuellKeys.fertig).hitTestable());
  await warteBisWeg(tester, duell());
  erwarteHomeScreen(tester);
}

/// Verlässt ein laufendes Duell über den Zurück-Knopf der Kopfleiste – die
/// Runde ist nicht zu Ende, es gibt keine Rundenbelohnung.
Future<void> duellZurueckLaufend(WidgetTester tester) async {
  expect(
    duellRundenEnde(),
    findsNothing,
    reason: 'Das Duell läuft noch (kein Rundenende)',
  );
  expect(
    imDuell(key('touch-zurueck')).hitTestable(),
    findsOneWidget,
    reason: 'Zurück-Knopf des laufenden Duells',
  );
  await tester.tap(imDuell(key('touch-zurueck')).hitTestable());
  await warteBisWeg(tester, duell());
  erwarteHomeScreen(tester);
}

// ---- Schatzsuche -----------------------------------------------------------

Finder schatz() => find.byType(SchatzsucheScreen);
Finder imSchatz(Finder matching) =>
    find.descendant(of: schatz(), matching: matching);
Finder zauberspruch() => imSchatz(find.byKey(SchatzKeys.zauberspruch));
Finder kristallTouch(int i) => imSchatz(key('touch-antwort-$i'));
Finder schatzRundenEnde() => imSchatz(key('schatz-rundenende'));

/// Die laufende Runde hinter dem GameWidget (nur zum Lenken: welcher
/// Kristall richtig ist, wenn das Band keinen ±-Spruch zeigt).
SchatzRunde schatzRundeVon(WidgetTester tester) =>
    (tester
                .widget<GameWidget>(
                  imSchatz(find.byWidgetPredicate((w) => w is GameWidget)),
                )
                .game!
            as SchatzWelt)
        .runde;

String zauberspruchVon(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(of: zauberspruch(), matching: find.byType(Text)),
    )
    .data!;

/// Rechnet den Zauberspruch vom Band („7 + 8“, „13 − 5“).
int rechneSchatz(WidgetTester tester) {
  final text = zauberspruchVon(tester);
  final m = RegExp(r'^(\d+)\s*([+−])\s*(\d+)$').firstMatch(text);
  if (m == null) return schatzRundeVon(tester).aufgabe!.antwort;
  final a = int.parse(m.group(1)!);
  final b = int.parse(m.group(3)!);
  return m.group(2) == '+' ? a + b : a - b;
}

Future<void> oeffneSchatzsuche(WidgetTester tester) async {
  final einstieg = find.byKey(homeSchatzsuche).hitTestable();
  expect(einstieg, findsOneWidget, reason: 'Home mit Karte „Schatzsuche“');
  await tester.tap(einstieg);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
  expect(
    schatz().hitTestable(),
    findsOneWidget,
    reason: 'Die Karte „Schatzsuche“ muss die Schatzsuche öffnen.',
  );
  expect(zauberspruch(), findsOneWidget, reason: 'Der erste Zauberspruch');
  // Die Welt füllt die Zahl der Truhen erst nach dem Laden (onLoad): bis
  // der erste Antwort-Kristall greifbar ist.
  for (
    var i = 0;
    i < 30 && kristallTouch(0).hitTestable().evaluate().isEmpty;
    i++
  ) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(
    kristallTouch(0).hitTestable(),
    findsOneWidget,
    reason: 'Der erste Antwort-Kristall ist greifbar.',
  );
}

/// Spielt eine Station wie ein Kind: Aufgabe ausrechnen, den richtigen
/// Kristall antippen, den Lauf zur nächsten Truhe verstreichen lassen.
Future<void> loeseStation(WidgetTester tester) async {
  final antwort = rechneSchatz(tester);
  final optionen = schatzRundeVon(tester).aufgabe!.optionen;
  final index = optionen.indexOf(antwort);
  expect(
    index,
    greaterThanOrEqualTo(0),
    reason: 'Das Ergebnis $antwort muss auf einem Kristall stehen.',
  );
  expect(
    kristallTouch(index).hitTestable(),
    findsOneWidget,
    reason: 'Antwort-Kristall $index muss sichtbar sein.',
  );
  await tester.tap(kristallTouch(index));
  await tester.pump(const Duration(milliseconds: 150));
  await tester.pump(const Duration(milliseconds: 50));
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

/// Spielt die Runde zu Ende (alle Truhen) – das gemeinsame Rundenende
/// (Entwurf 09) mit „Runde geschafft!“ und der XP-Zeile steht; die Belohnung
/// ist damit geschrieben. Gibt die auf dem Rundenende gezeigten Werte
/// zurück: (XP, Truhe-Zahl).
Future<(int, int)> spieleSchatzrundeBisEnde(WidgetTester tester) async {
  var truhen = 0;
  for (var i = 0; i < 14 && schatzRundenEnde().evaluate().isEmpty; i++) {
    // Das Band trägt den Key am Aufgabentext, über dem das gefärbte
    // Rechenzeichen liegt – daher ohne `hitTestable` geprüft.
    expect(
      zauberspruch(),
      findsOneWidget,
      reason:
          'Die nächste Aufgabe steht als Zauberspruch auf dem Band '
          '(Truhe ${truhen + 1}).',
    );
    expect(
      kristallTouch(0).hitTestable(),
      findsOneWidget,
      reason: 'Die Antwort-Kristalle sind greifbar.',
    );
    await loeseStation(tester);
    truhen++;
    await tester.pump(const Duration(milliseconds: 1600));
  }
  expect(truhen, greaterThanOrEqualTo(4), reason: 'Eine Runde mit Truhen');
  expect(
    schatzRundenEnde().hitTestable(),
    findsOneWidget,
    reason: 'Rundenende nach der letzten Truhe',
  );
  // Titel des gemeinsamen Rundenendes (Entwurf 09_rundenende, AP9); der
  // frühere Titel „Schatz gehoben!“ des alten Designs ist entfallen.
  expect(find.text('Runde geschafft!'), findsOneWidget);
  expect(find.text('Schatz gehoben!'), findsNothing);
  final xp = int.parse(
    RegExp(r'^\+(\d+) XP$')
        .firstMatch(
          tester
              .widget<Text>(
                imSchatz(find.byKey(const ValueKey<String>('schatz-xp'))),
              )
              .data!,
        )!
        .group(1)!,
  );
  return (xp, truhen);
}

/// Kehrt über „Fertig“ des Schatzsuche-Rundenendes zum Home zurück.
Future<void> schatzFertig(WidgetTester tester) async {
  await tester.tap(key('schatz-fertig').hitTestable());
  await warteBisWeg(tester, schatz());
  erwarteHomeScreen(tester);
}

/// Spielt die Runde zu Ende und kehrt über „Fertig“ zum Home zurück –
/// die Rundenbelohnung (XP, Schatz-Sticker) ist kassiert. Gibt die XP der
/// Runde zurück, wie sie das Rundenende zeigt.
Future<int> spieleSchatzrunde(WidgetTester tester) async {
  final (xp, _) = await spieleSchatzrundeBisEnde(tester);
  await schatzFertig(tester);
  return xp;
}

/// Das Glühen der aktuellen Truhe auf der Schatzkarte: die Deckkraft ihrer
/// warmen Silhouette (der Weichzeichner unter `SchatzKarte`) – das, was das
/// Kind als „die Fackel brennt ab“ sieht. Sie sinkt mit dem Zeitfenster der
/// Truhe (voll → `truheGlowMinDeckkraft`) und springt beim Ablauf zurück auf
/// voll, weil das Fenster neu startet. Die anderen Truhen glühen nicht,
/// deshalb das Maximum über alle Truhen. Ist die Karte noch nicht geladen,
/// ist es 0.
///
/// Seit Issue #2 ist das Glühen das einzige sichtbare Zeichen für den Ablauf
/// eines Zeitfensters: Der Hinweis „Fast! Probier es nochmal.“ steht nur noch
/// nach einer falschen Antwort – Nachdenken kostet keinen Versuch.
double schatzGluehen(WidgetTester tester) {
  var max = 0.0;
  for (final element in find
      .descendant(
        of: find.byType(SchatzKarte),
        matching: find.byType(ImageFiltered),
      )
      .evaluate()) {
    Opacity? gluehen;
    element.visitAncestorElements((vorfahre) {
      if (vorfahre.widget is Opacity) {
        gluehen = vorfahre.widget as Opacity;
        return false;
      }
      return true;
    });
    if (gluehen != null && gluehen!.opacity > max) max = gluehen!.opacity;
  }
  return max;
}

/// Wartet, bis das Zeitfenster der aktuellen Truhe abläuft und neu startet –
/// wie ein Kind es erlebt: Das Glühen der Truhe brennt weiter ab und springt
/// beim Ablauf zurück auf voll. Seit Issue #2 erscheint dabei kein Hinweis
/// „Fast! Probier es nochmal.“ (mit [erwarteKeinenHinweis] geprüft – falsch,
/// wenn schon falsch getippt wurde und der Hinweis deshalb noch steht).
/// Gibt die verstrichene Dauer zurück; gepumpt wird in Schritten von
/// [schritt] (fein für Messungen, eine Sekunde fürs bloße Warten). Nach
/// [hoechstens] ohne Neustart scheitert der Test.
Future<Duration> warteBisZeitfensterNeu(
  WidgetTester tester, {
  Duration schritt = const Duration(seconds: 1),
  Duration hoechstens = const Duration(seconds: 40),
  bool erwarteKeinenHinweis = true,
}) async {
  var verstrichen = Duration.zero;
  // Die Truhe steht erst, nachdem die Welt geladen hat (onLoad): bis das
  // Glühen sichtbar ist.
  for (var i = 0; i < 30 && schatzGluehen(tester) == 0; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    verstrichen += const Duration(milliseconds: 100);
  }
  expect(
    schatzGluehen(tester),
    greaterThan(0),
    reason: 'Die aktuelle Truhe glüht – ihr Zeitfenster läuft.',
  );
  var gluehenVorher = schatzGluehen(tester);
  // Innerhalb eines Fensters brennt das Glühen nur ab: ein Anstieg ist der
  // Neustart. Beim Neustart steht das Fenster voll (Glühen genau 1) – nur
  // dieser Sprung zählt sofort; ein kleinerer Anstieg erst, nachdem das
  // Glühen mindestens einmal gesunken ist (direkt nach dem Nachrücken der
  // Karte wächst das Glühen der neuen Truhe erst heran, das ist kein
  // Neustart – es erreicht die 1 nie).
  var gesunken = false;
  while (true) {
    if (verstrichen >= hoechstens) {
      fail(
        'Das Zeitfenster der Truhe ist auch nach ${hoechstens.inSeconds} s '
        'nicht abgelaufen (Glühen weiterhin $gluehenVorher).',
      );
    }
    await tester.pump(schritt);
    verstrichen += schritt;
    final gluehenJetzt = schatzGluehen(tester);
    final neuGestartet =
        gluehenJetzt > gluehenVorher && (gesunken || gluehenJetzt >= 0.999);
    if (neuGestartet) break;
    if (gluehenJetzt < gluehenVorher) gesunken = true;
    gluehenVorher = gluehenJetzt;
  }
  if (erwarteKeinenHinweis) {
    expect(
      imSchatz(find.byKey(SchatzKeys.hinweis)),
      findsNothing,
      reason: 'Issue #2: Nach dem Zeitablauf steht kein Hinweis „Fast! Probier '
          'es nochmal.“ – das Fenster startet nur für das Glühen neu.',
    );
  }
  return verstrichen;
}

// ---- Mathe-Markt -----------------------------------------------------------

Finder markt() => find.byType(MarktScreen);
Finder imMarkt(Finder matching) =>
    find.descendant(of: markt(), matching: matching);
Finder marktSpruch() => imMarkt(find.byKey(MarktKeys.spruch));
Finder marktAntwort(int i) => imMarkt(find.byKey(MarktKeys.antwort(i)));
Finder marktRundenEnde() => imMarkt(key('markt-rundenende'));

final RegExp preisMuster = RegExp(r'^(\d+) €$');
final RegExp zahlMuster = RegExp(r'^(\d+)$');
final RegExp stueckMuster = RegExp(r'^markt-(muenze|schein)-(\d+)$');
final RegExp wareKeyMuster = RegExp(r'^markt-ware-(\d+)-(.+)$');
final RegExp kundenSatz = RegExp(
  r'^Ich nehme (\S+) (.+?) und (\S+) (.+?)\. Wie viel kostet das\?$',
);
final RegExp wechselSatz = RegExp(
  r'^Ich nehme (\S+) (.+?) und zahle mit (\d+) €\. Wie viel Wechselgeld bekomme ich\?$',
);
final RegExp vergleichSatz = RegExp(
  r'^Welcher Stapel hat mehr Äpfel\? Wie viele mehr\?$',
);
final RegExp vielfachSatz = RegExp(
  r'^Ich nehme (\d+) (.+?) für je (\d+) €\. Wie viel kostet das\?$',
);
final RegExp teilSatz = RegExp(
  r'^(\d+) Äpfel gerecht auf (\d+) Tüten\. Wie viele in jede Tüte\?$',
);

/// Waren des Entwurfs: Grafik aus assets/ui/ ↔ Name in Wizzys Satz.
const Map<String, String> warenNamen = <String, String>{
  BilderbuchAssets.apfel: 'Apfel',
  BilderbuchAssets.ball: 'Ball',
  BilderbuchAssets.buch: 'Buch',
};

Future<void> oeffneMarkt(WidgetTester tester) async {
  final einstieg = find.byKey(homeMarkt).hitTestable();
  expect(einstieg, findsOneWidget, reason: 'Home mit Karte „Mathe-Markt“');
  await tester.tap(einstieg);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
  expect(
    markt().hitTestable(),
    findsOneWidget,
    reason: 'Die Karte „Mathe-Markt“ muss den Mathe-Markt öffnen.',
  );
  expect(
    marktSpruch(),
    findsOneWidget,
    reason: 'Wizzys Satz zum ersten Auftrag',
  );
}

/// Wizzys Satz, wie er dasteht.
String marktSatzVon(WidgetTester tester) {
  final text = tester.widget<Text>(
    find.descendant(of: marktSpruch(), matching: find.byType(Text)),
  );
  return text.data ?? text.textSpan!.toPlainText();
}

/// Asset-Pfad eines Bild-Widgets (Image.asset ggf. mit ResizeImage).
String assetVon(Image image) {
  final provider = image.image;
  if (provider is AssetImage) return provider.assetName;
  if (provider is ResizeImage && provider.imageProvider is AssetImage) {
    return (provider.imageProvider as AssetImage).assetName;
  }
  fail('Kein Asset-Bild: $image');
}

/// Ware [index] der Waren-Reihe (Key `markt-ware-<index>-<motiv>`).
Finder ware(int index) => imMarkt(
  find.byWidgetPredicate((w) {
    final k = w.key;
    if (k is! ValueKey<String>) return false;
    final m = wareKeyMuster.firstMatch(k.value);
    return m != null && int.parse(m.group(1)!) == index;
  }),
);

/// Die Waren der Waren-Reihe in Reihenfolge: (Index, Grafik-Pfad,
/// Preisschild-Text) – gelesen wie ein Kind: Bild und Schild.
List<(int, String, String)> waren(WidgetTester tester) {
  final liste = <(int, String, String)>[];
  for (final element in imMarkt(
    find.byWidgetPredicate((w) {
      final k = w.key;
      return k is ValueKey<String> && wareKeyMuster.hasMatch(k.value);
    }),
  ).evaluate()) {
    final k = (element.widget.key as ValueKey<String>).value;
    final index = int.parse(wareKeyMuster.firstMatch(k)!.group(1)!);
    final grafik = find.descendant(
      of: ware(index),
      matching: find.byType(Image),
    );
    final schild = find.descendant(
      of: ware(index),
      matching: find.byType(PreisSchild),
    );
    liste.add((
      index,
      assetVon(tester.widget<Image>(grafik)),
      tester
          .widget<Text>(
            find.descendant(of: schild, matching: find.byType(Text)),
          )
          .data!,
    ));
  }
  liste.sort((a, b) => a.$1.compareTo(b.$1));
  return liste;
}

/// Summe der Preisschilder aller Regal-Waren mit Namen [name].
int preisDerWare(WidgetTester tester, String name) {
  final schilder = waren(tester)
      .where((w) => warenNamen[w.$2] == name)
      .map((w) => int.parse(preisMuster.firstMatch(w.$3)!.group(1)!))
      .toList();
  expect(
    schilder,
    isNotEmpty,
    reason:
        'Die Ware „$name“ aus Wizzys Satz steht mit Preisschild im '
        'Regal – gefunden: ${waren(tester).map((w) => '${warenNamen[w.$2]} ${w.$3}').toList()}',
  );
  return schilder.fold(0, (summe, p) => summe + p);
}

/// Zahl auf dem Preisschild einer Stapel-Karte (Vergleich/Teilen).
String schildZahl(WidgetTester tester, Key id) {
  final schild = find.descendant(
    of: find.byKey(id),
    matching: find.byType(PreisSchild),
  );
  expect(schild, findsOneWidget, reason: 'Preisschild mit der Zahl ($id)');
  return tester
      .widget<Text>(find.descendant(of: schild, matching: find.byType(Text)))
      .data!;
}

/// Alle Geldstücke des Geld-Schlittens mit ihrem Key, Wert absteigend.
List<(int, Key)> geldStuecke(WidgetTester tester) {
  final stuecke = <(int, Key)>[];
  for (final widget in tester.widgetList<InkWell>(
    imMarkt(find.byType(InkWell)),
  )) {
    final k = widget.key;
    if (k is! ValueKey<String>) continue;
    final m = stueckMuster.firstMatch(k.value);
    if (m != null) stuecke.add((int.parse(m.group(2)!), k));
  }
  stuecke.sort((a, b) => b.$1.compareTo(a.$1));
  return stuecke;
}

/// Geldstück [wert] wie ein Kind antippen: es wandert auf den Tisch.
Future<void> tippeStueck(WidgetTester tester, int wert) async {
  final stueck = find.byWidgetPredicate((w) {
    final k = w.key;
    if (k is! ValueKey<String>) return false;
    final m = stueckMuster.firstMatch(k.value);
    return m != null && int.parse(m.group(2)!) == wert;
  }).hitTestable();
  expect(
    stueck,
    findsOneWidget,
    reason: 'Geldstück $wert € muss im Geld-Schlitten sichtbar sein.',
  );
  await tester.tap(stueck);
  await tester.pump(const Duration(milliseconds: 80));
}

Future<void> tippeBezahlen(WidgetTester tester) async {
  expect(
    find.byKey(MarktKeys.bezahlen).hitTestable(),
    findsOneWidget,
    reason: 'Knopf „Bezahlen“ muss sichtbar sein.',
  );
  await tester.tap(find.byKey(MarktKeys.bezahlen).hitTestable());
  await tester.pump(const Duration(milliseconds: 120));
}

/// Legt den Betrag [ziel] hin: gierig mit dem größten Stück beginnen.
Future<void> legeBetragHin(WidgetTester tester, int ziel) async {
  var rest = ziel;
  var schutz = 0;
  while (rest > 0) {
    final stuecke = geldStuecke(tester);
    final passt = stuecke.where((s) => s.$1 <= rest).toList();
    expect(
      passt,
      isNotEmpty,
      reason:
          'Der Betrag $ziel lässt sich nicht zusammenlegen (Rest $rest; '
          'Schlitten: ${stuecke.map((s) => s.$1).toList()}).',
    );
    await tippeStueck(tester, passt.first.$1);
    rest -= passt.first.$1;
    if (++schutz > 60) {
      fail('Betrag $ziel nicht zusammenlegbar (Rest $rest).');
    }
  }
}

/// Die Summe auf dem Tisch, wie das Kind sie liest („13 €“ → 13).
int marktTischSumme(WidgetTester tester) {
  final text = tester.widget<Text>(find.byKey(MarktKeys.summe)).data!;
  final m = RegExp(r'^(\d+) €$').firstMatch(text);
  expect(m, isNotNull, reason: 'Die Tisch-Summe steht als „N €“ da: „$text“');
  return int.parse(m!.group(1)!);
}

/// Der Zielbetrag des stehenden Auftrags – selbst gerechnet wie ein Kind:
/// Satz lesen, die Zahlen von den Preisschildern nehmen (+ − × ÷). Für
/// Kassen-Aufträge der Betrag, den das Kind hinlegt; für Blasen-Aufträge
/// (Vergleich, Teilen) die Zahl auf der richtigen Blase.
int marktZiel(WidgetTester tester) {
  final satz = marktSatzVon(tester);
  final kunde = kundenSatz.firstMatch(satz);
  if (kunde != null) {
    return preisDerWare(tester, kunde.group(2)!) +
        preisDerWare(tester, kunde.group(4)!);
  }
  final wechsel = wechselSatz.firstMatch(satz);
  if (wechsel != null) {
    return int.parse(wechsel.group(3)!) -
        preisDerWare(tester, wechsel.group(2)!);
  }
  final vielfach = vielfachSatz.firstMatch(satz);
  if (vielfach != null) {
    return int.parse(vielfach.group(1)!) * int.parse(vielfach.group(3)!);
  }
  final vergleich = vergleichSatz.firstMatch(satz);
  if (vergleich != null) {
    return int.parse(schildZahl(tester, MarktKeys.stapelA)) -
        int.parse(schildZahl(tester, MarktKeys.stapelB));
  }
  final teilen = teilSatz.firstMatch(satz);
  if (teilen != null) {
    return int.parse(schildZahl(tester, MarktKeys.teilenAepfel)) ~/
        int.parse(schildZahl(tester, MarktKeys.teilenTueten));
  }
  fail('Unbekannter Auftragstext in der Sprechblase: „$satz“');
}

/// Seit Issue 6 gibt es im Mathe-Markt keinen „Zurück“-Knopf mehr (er nahm
/// dem Kind das Geld weg, ohne dass es das verstand): Kein Widget trägt den
/// Key des früheren Knopfs, nirgends im Markt steht „Zurück“ – das Geld, das
/// auf dem Tisch liegt, bleibt liegen.
void erwarteKeinZurueckKnopf(WidgetTester tester, String wo) {
  expect(
    imMarkt(find.byKey(MarktKeys.zuruecklegen)),
    findsNothing,
    reason:
        '$wo: Kein Knopf mit dem Key des früheren „Zurück“ '
        '(markt-zuruecklegen) – Issue 6',
  );
  expect(
    imMarkt(find.text('Zurück')),
    findsNothing,
    reason: '$wo: Im Mathe-Markt steht nirgends „Zurück“ – Issue 6',
  );
  expect(
    imMarkt(find.text('Zurücklegen')),
    findsNothing,
    reason: '$wo: Im Mathe-Markt steht nirgends „Zurücklegen“ – Issue 6',
  );
}

/// Das Kind legt das fehlende Geld dazu, bis [ziel] auf dem Tisch liegt: Das
/// liegende Geld bleibt liegen (seit Issue 6 gibt es keinen „Zurück“-Knopf
/// mehr – eine zu hohe Summe ließe sich sonst nicht mehr verringern), gelegt
/// wird nur die Differenz.
Future<void> legeRestHin(WidgetTester tester, int ziel) async {
  final liegt = marktTischSumme(tester);
  expect(
    liegt,
    lessThanOrEqualTo(ziel),
    reason:
        'Das liegende Geld ($liegt €) darf den Zielbetrag ($ziel €) nicht '
        'übersteigen – ohne „Zurück“-Knopf (Issue 6) ließe sich der Auftrag '
        'sonst nicht mehr lösen',
  );
  await legeBetragHin(tester, ziel - liegt);
  expect(
    marktTischSumme(tester),
    ziel,
    reason: 'Mit dem dazugelegten Rest liegt der Zielbetrag ($ziel €) auf dem '
        'Tisch',
  );
}

/// Löst den stehenden Kassen-Auftrag vom liegenden Geld aus, wie es seit
/// Issue 6 der einzige Weg ist: Das Kind legt den Rest bis zum Zielbetrag
/// [ziel] hin und bezahlt → Lob, das verstreicht. Danach steht der nächste
/// Auftrag (oder die Runde ist zu Ende).
Future<void> loeseMarktAuftragVonTisch(WidgetTester tester, int ziel) async {
  await legeRestHin(tester, ziel);
  await tippeBezahlen(tester);
  await tester.pump(const Duration(milliseconds: 120));
  expect(
    find.text('Super! Die Kasse klingelt!').hitTestable(),
    findsOneWidget,
    reason: 'Der gelöste Auftrag wird gefeiert (Lob-Zeile)',
  );
  await tester.pump(const Duration(milliseconds: 1900));
}

/// Die Antwort-Blasen (Vergleich/Teilen) mit ihrer Zahl: (Index, Zahl).
List<(int, int)> marktAntworten(WidgetTester tester) {
  final liste = <(int, int)>[];
  for (var i = 0; i < 6; i++) {
    final blase = marktAntwort(i);
    if (blase.evaluate().isEmpty) break;
    final text = tester
        .widgetList<Text>(
          find.descendant(of: blase, matching: find.byType(Text)),
        )
        .map((t) => t.data ?? '')
        .firstWhere(zahlMuster.hasMatch, orElse: () => '');
    if (text.isEmpty) break;
    liste.add((i, int.parse(text)));
  }
  return liste;
}

/// Löst den aktuellen Auftrag wie ein Kind und lässt das kurze Lob
/// verstreichen: Danach steht der nächste Auftrag (oder die Runde endet).
Future<void> loeseMarktAuftrag(WidgetTester tester) async {
  await loeseMarktAuftragBisLob(tester);
  await tester.pump(const Duration(milliseconds: 1900));
}

/// Löst den aktuellen Auftrag wie ein Kind und stoppt, sobald das kurze Lob
/// steht (Issue #88 AP5: Der Markt tickt während des Lobs – Tests können es
/// einfrieren lassen). Das Lob ist danach noch nicht verstrichen.
Future<void> loeseMarktAuftragBisLob(WidgetTester tester) async {
  final satz = marktSatzVon(tester);
  if (marktAntwort(0).evaluate().isNotEmpty) {
    // Stapel-Vergleich / Teilen: Zahlen auf den Preisschildern lesen.
    final vergleich = vergleichSatz.hasMatch(satz);
    expect(
      vergleich || teilSatz.hasMatch(satz),
      isTrue,
      reason:
          'Antwort-Blasen gibt es nur beim Stapel-Vergleich oder '
          'Teilen – gelesen: „$satz“',
    );
    final a = int.parse(
      schildZahl(
        tester,
        vergleich ? MarktKeys.stapelA : MarktKeys.teilenAepfel,
      ),
    );
    final b = int.parse(
      schildZahl(
        tester,
        vergleich ? MarktKeys.stapelB : MarktKeys.teilenTueten,
      ),
    );
    final ergebnis = vergleich ? a - b : a ~/ b;
    final blase = marktAntworten(tester).where((x) => x.$2 == ergebnis);
    expect(
      blase,
      hasLength(1),
      reason: 'Das Ergebnis $ergebnis steht auf einer Blase.',
    );
    await tester.tap(marktAntwort(blase.single.$1).hitTestable());
  } else if (wechselSatz.hasMatch(satz)) {
    // Verkäufer: Ware und Schein aus dem Satz, Wechselgeld herausgeben.
    final m = wechselSatz.firstMatch(satz)!;
    await legeBetragHin(
      tester,
      int.parse(m.group(3)!) - preisDerWare(tester, m.group(2)!),
    );
    await tippeBezahlen(tester);
  } else {
    // Kunde / Vielfach-Kauf: Preise der genannten Waren zusammenzählen.
    var ziel = 0;
    if (vielfachSatz.hasMatch(satz)) {
      final m = vielfachSatz.firstMatch(satz)!;
      ziel = int.parse(m.group(1)!) * int.parse(m.group(3)!);
    } else {
      final m = kundenSatz.firstMatch(satz);
      expect(
        m,
        isNotNull,
        reason: 'Wizzys Satz ist ein Kunden-Auftrag – gelesen: „$satz“',
      );
      ziel =
          preisDerWare(tester, m!.group(2)!) +
          preisDerWare(tester, m.group(4)!);
    }
    await legeBetragHin(tester, ziel);
    await tippeBezahlen(tester);
  }
  await tester.pump(const Duration(milliseconds: 120));
  expect(
    find.text('Super! Die Kasse klingelt!').hitTestable(),
    findsOneWidget,
    reason: 'Der gelöste Auftrag wird gefeiert (Lob-Zeile)',
  );
}

/// Spielt die Markt-Runde zu Ende – das Rundenende mit den Zeilen „+N XP“
/// und „+M Münzen für den Geldbeutel“ steht; die Belohnung ist damit
/// geschrieben. Gibt die gezeigten Werte zurück: (XP, Münzen).
Future<(int, int)> spieleMarktrundeBisEnde(WidgetTester tester) async {
  var auftraege = 0;
  for (var i = 0; i < 12 && marktRundenEnde().evaluate().isEmpty; i++) {
    expect(marktSpruch(), findsOneWidget, reason: 'Der nächste Auftrag');
    await loeseMarktAuftrag(tester);
    auftraege++;
  }
  await tester.pump(const Duration(milliseconds: 300));
  expect(
    auftraege,
    greaterThanOrEqualTo(3),
    reason: 'Eine Runde mit Aufträgen',
  );
  expect(
    marktRundenEnde().hitTestable(),
    findsOneWidget,
    reason: 'Rundenende nach den Aufträgen',
  );
  int zahl(Key k) => int.parse(
    RegExp(r'^\+(\d+)')
        .firstMatch(tester.widget<Text>(find.byKey(k)).data!)!
        .group(1)!,
  );
  return (
    zahl(const ValueKey<String>('markt-xp')),
    zahl(const ValueKey<String>('markt-muenzen')),
  );
}

/// Kehrt über „Fertig“ des Markt-Rundenendes zum Home zurück.
Future<void> marktFertig(WidgetTester tester) async {
  await tester.tap(key('markt-fertig').hitTestable());
  await warteBisWeg(tester, markt());
  erwarteHomeScreen(tester);
}

/// Spielt die Markt-Runde zu Ende und kehrt über „Fertig“ zum Home –
/// die Rundenbelohnung (XP, Münzen, Markt-Sticker) ist kassiert. Gibt die
/// Belohnung zurück, wie das Rundenende sie zeigt: (XP, Münzen).
Future<(int, int)> spieleMarktrunde(WidgetTester tester) async {
  final belohnung = await spieleMarktrundeBisEnde(tester);
  await marktFertig(tester);
  return belohnung;
}

// ---- Puzzle ----------------------------------------------------------------

/// Löst das laufende Puzzle per Touch (alle neun Teile) und wartet die
/// Belohnung ab ([erwartetesTeil]: die gefüllten Teile-Balken); „Weiter“
/// lädt das nächste Motiv. Danach ist das Puzzle noch offen.
Future<void> loesePuzzleUndWeiter(
  WidgetTester tester, {
  required int erwartetesTeil,
}) async {
  final game = spielVon(tester);
  expect(game.session, isNotNull, reason: 'Runde ist geladen');
  await lostPuzzleDurchTouch(tester, game);
  expect(game.placedCount, 9, reason: 'Alle neun Teile sind eingelegt');
  await erwarteBelohnungsOverlay(tester, erwartetesTeil: erwartetesTeil);
  await tippeWeiter(tester);
  expect(
    find.text('Super gemacht!'),
    findsNothing,
    reason: 'Belohnung ist nach „Weiter“ weg',
  );
}
