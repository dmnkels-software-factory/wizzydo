import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/screens/book_complete/buch_voll_feier.dart'
    show KonfettiMalerei;
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/widgets/badge.dart';
import 'package:lernolino/ui/widgets/bonbon_knopf.dart';
import 'package:lernolino/ui/widgets/karte.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';

/// Helfer der Abnahme AP9 (gemeinsames Rundenende, Entwurf 09_rundenende):
/// die App starten, das sichtbare Rundenende gegen den Entwurf prüfen und
/// Bildschirmfotos ablegen. Die Spiel-Abläufe (Schatzsuche, Mathe-Markt,
/// Rechen-Duell) stehen in `ap9_rundenende_abnahme_test.dart`.

/// Startwerte der Test-Seams: Seed 42 stellt die Aufgaben der Runden fest;
/// Seed 154 lässt Funki im Duell (Holz-Liga, Klasse 1) fünfmal hintereinander
/// richtig tippen, während das Kind nicht tippt – „Knapp!“.
const ap9Seed = 42;
const ap9SeedFunkiGewinnt = 154;

Finder ap9Key(String id) => find.byKey(ValueKey<String>(id));
Finder ap9RundenEnde() => find.byType(RundenEndeScreen);
Finder imRundenEnde(Finder matching) =>
    find.descendant(of: ap9RundenEnde(), matching: matching);

Finder ap9Bild(String asset) => bildMitAsset(asset);
Finder bilderImRundenEnde(String asset) =>
    imRundenEnde(bildMitAsset(asset));

void stelleGroesseEin(WidgetTester tester, Size groesse) {
  tester.view.physicalSize = groesse * 2;
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = 1.0;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße mit
/// den Seeds der drei Spiele; der Home-Screen ist sichtbar. Über
/// [fortschritt] lässt sich der Fortschritt vorbelegen (Seam AP1b).
Future<void> ap9StarteApp(
  WidgetTester tester,
  Size groesse, {
  ProgressState? fortschritt,
  int duellSeed = ap9Seed,
}) async {
  stelleGroesseEin(tester, groesse);
  if (fortschritt != null) {
    final controller = ProgressController(initialState: fortschritt);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      LernolinoApp(
        progressController: controller,
        schatzSeed: ap9Seed,
        marktSeed: ap9Seed,
        duellSeed: duellSeed,
      ),
    );
  } else {
    await tester.pumpWidget(
      LernolinoApp(schatzSeed: ap9Seed, marktSeed: ap9Seed, duellSeed: duellSeed),
    );
  }
  await tester.pump(const Duration(milliseconds: 400));
  erwarteHomeScreen(tester);
  await dekodiereBilder(tester);
}

/// Wartet, bis der Spiel-Screen [screen] aus dem Baum ist und der Home
/// sichtbar ist (Routenwechsel abschließen lassen).
Future<void> warteBisHome(WidgetTester tester, Finder screen) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 400));
    if (find.byType(HomeScreen).hitTestable().evaluate().isNotEmpty) break;
  }
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 400));
  erwarteHomeScreen(tester);
  expect(screen, findsNothing, reason: 'Der Spiel-Screen ist geschlossen');
  expect(ap9RundenEnde(), findsNothing);
}

/// Der Münz-Bestand, wie ihn das Kind auf dem Home-Screen sieht (Münz-Pille
/// der Kopfleiste, Entwurf 01_home).
String muenzBestandAufHome(WidgetTester tester) {
  final pille = find.descendant(
    of: find.byType(HomeScreen),
    matching: find.byWidgetPredicate(
      (w) => w is ZaehlerPille && w.bild == BilderbuchAssets.muenze,
    ),
  );
  expect(pille, findsOneWidget, reason: 'Münz-Pille auf dem Home');
  return tester
      .widget<Text>(find.descendant(of: pille, matching: find.byType(Text)))
      .data!;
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

/// Farben des Bildschirms an [punkte] (logische Koordinaten) – das, was ein
/// Nutzer dort sieht (Muster `captureImage` aus flutter_test).
Future<List<Color>> farbenAnPunkten(
  WidgetTester tester,
  List<Offset> punkte,
) async {
  final wurzel = tester.binding.renderViews.first;
  final ebene = wurzel.debugLayer! as OffsetLayer;
  final farben = await tester.runAsync(() async {
    final image = await ebene.toImage(wurzel.paintBounds);
    try {
      final bytes = await image.toByteData();
      final massstab =
          image.width /
          (tester.view.physicalSize.width / tester.view.devicePixelRatio);
      Color pixel(Offset punkt) {
        final x = (punkt.dx * massstab).floor().clamp(0, image.width - 1);
        final y = (punkt.dy * massstab).floor().clamp(0, image.height - 1);
        final i = (y * image.width + x) * 4;
        return Color.fromARGB(
          bytes!.getUint8(i + 3),
          bytes.getUint8(i),
          bytes.getUint8(i + 1),
          bytes.getUint8(i + 2),
        );
      }

      return [for (final p in punkte) pixel(p)];
    } finally {
      image.dispose();
    }
  });
  return farben!;
}

Future<Color> farbeAmPunkt(WidgetTester tester, Offset punkt) async =>
    (await farbenAnPunkten(tester, [punkt])).single;

(int, int, int, int) kanaele(Color c) {
  final argb = c.toARGB32();
  return (
    (argb >> 16) & 0xFF,
    (argb >> 8) & 0xFF,
    argb & 0xFF,
    (argb >> 24) & 0xFF,
  );
}

int farbAbstand(Color a, Color b) {
  final (r, g, b_, _) = kanaele(a);
  final (r2, g2, b2, _) = kanaele(b);
  return math.max(
    math.max((r - r2).abs(), (g - g2).abs()),
    (b_ - b2).abs(),
  );
}

bool istFarbe(Color c, Color ziel, {int toleranz = 10}) {
  final (_, _, _, a) = kanaele(c);
  return a == 255 && farbAbstand(c, ziel) <= toleranz;
}

Future<void> erwarteFarbe(
  WidgetTester tester,
  Offset punkt,
  Color ziel, {
  required String was,
  int toleranz = 10,
}) async {
  final c = await farbeAmPunkt(tester, punkt);
  expect(
    istFarbe(c, ziel, toleranz: toleranz),
    isTrue,
    reason: '$was bei $punkt zeigt $c, erwartet $ziel (Entwurf 09).',
  );
}

/// Punkt in [rechteck] am relativen Platz (0..1, 0..1).
Offset relativ(Rect rechteck, double fx, double fy) => Offset(
  rechteck.left + rechteck.width * fx,
  rechteck.top + rechteck.height * fy,
);

TextStyle stilVon(WidgetTester tester, Finder text) =>
    tester.widget<Text>(text).style!;

void pruefeSchrift(
  WidgetTester tester,
  Finder text, {
  required String was,
  required String familie,
  required FontWeight gewicht,
  required double groesse, // Entwurfsgröße (800×1280)
  required double skala,
  required Color farbe,
}) {
  final stil = stilVon(tester, text);
  expect(stil.fontFamily, familie, reason: '$was steht in $familie');
  expect(
    stil.fontWeight,
    gewicht,
    reason: '$was hat Schriftgewicht $gewicht',
  );
  expect(
    stil.fontSize,
    closeTo(groesse * skala, 0.6),
    reason: '$was hat Schriftgröße $groesse dp im Entwurf (skaliert)',
  );
  expect(stil.color, farbe, reason: '$was hat die Textfarbe $farbe');
}

/// Jede tappbare Fläche unter dem Rundenende (InkWell, Gesten, Knöpfe)
/// mit Name und Größe.
List<(String, Size)> ap9TouchFlaechen() {
  final flaechen = <String, Size>{};
  for (final typ in <Type>[
    InkWell,
    GestureDetector,
    RawGestureDetector,
    IconButton,
    TextButton,
    ElevatedButton,
    FloatingActionButton,
  ]) {
    for (final element in imRundenEnde(find.byType(typ)).evaluate()) {
      final render = element.renderObject;
      if (render is! RenderBox || !render.hasSize) continue;
      final widget = element.widget;
      final schluessel = widget.key;
      final name =
          '${widget.runtimeType}(${schluessel is ValueKey<String> ? schluessel.value : '#${flaechen.length}'})';
      flaechen[name] = render.size;
    }
  }
  return flaechen.entries.map((e) => (e.key, e.value)).toList();
}

void pruefeZiel(WidgetTester tester, Finder ziel, String wann, String name) {
  expect(
    ziel.hitTestable(),
    findsOneWidget,
    reason: '$wann: Touch-Ziel $name fehlt oder ist verdeckt',
  );
  final size = tester.getSize(ziel);
  expect(
    size.width,
    greaterThanOrEqualTo(72),
    reason: '$wann: $name zu schmal: $size',
  );
  expect(
    size.height,
    greaterThanOrEqualTo(72),
    reason: '$wann: $name zu klein: $size',
  );
}

/// Jede tappbare Fläche des Rundenendes ist mindestens 72 dp breit und
/// hoch; nichts dahinter (Spiel-Screen) ist noch erreichbar.
void pruefeTouchZiele(WidgetTester tester, String wann) {
  final flaechen = ap9TouchFlaechen();
  expect(flaechen, isNotEmpty, reason: '$wann: Touch-Flächen vorhanden');
  for (final (name, size) in flaechen) {
    expect(
      size.width,
      greaterThanOrEqualTo(72),
      reason: '$wann: Touch-Fläche $name zu schmal: $size',
    );
    expect(
      size.height,
      greaterThanOrEqualTo(72),
      reason: '$wann: Touch-Fläche $name zu klein: $size',
    );
  }
  // Jede erreichbare Fläche der App gehört zum Rundenende – das Spiel
  // dahinter (Kristalle, Blasen, Geld-Schlitten, Knöpfe) ist verdeckt.
  for (final element in find.byType(InkWell).hitTestable().evaluate()) {
    expect(
      find
          .ancestor(
            of: find.byWidgetPredicate(
              (w) => identical(w, element.widget),
            ),
            matching: find.byType(RundenEndeScreen),
          )
          .evaluate()
          .length,
      1,
      reason:
          '$wann: Die erreichbare Fläche ${element.widget.key} liegt '
          'nicht im Rundenende – das Spiel dahinter muss verdeckt sein',
    );
  }
}

/// Prüft das sichtbare Rundenende gegen den Entwurf 09_rundenende – mit
/// den Werten, die das Spiel liefert: Aufbau von oben nach unten (Kopfleiste
/// mit Zurück-Knopf und Lautsprecher, jubelnder Wizzy, Konfetti, weiße Karte
/// mit Titel, Sternen, Badges, Sticker-Karte, Knöpfe „Nochmal“/„Fertig →“),
/// Texte, Schriften, Grafiken aus assets/ui/ auf ihren Entwurfs-Plätzen,
/// sichtbare Farben, Touch-Ziele ≥ 72 dp – nichts überlappt, alles
/// vollständig auf dem Bildschirm, kein Überlauf.
///
/// [sterne] `null` = keine Sternen-Reihe (Duell: der Spielstand steht in der
/// Zeile unter dem Titel); [xp]/[muenzen]/[stickerName] `null` = kein
/// Badge bzw. keine Sticker-Karte (Niederlage im Duell). [stickerAsset] ist
/// die Grafik, die neben [stickerName] stehen muss (Issue #4: Name und Bild
/// bezeichnen dasselbe Motiv der gewählten Welt) – `null` prüft nur, dass
/// überhaupt ein Sticker aus `assets/ui/` gezeigt wird.
Future<void> pruefeRundenEnde(
  WidgetTester tester, {
  required Size groesse,
  required String id,
  required String titel,
  required int? sterne,
  required String? xp,
  String? muenzen,
  String? stickerName,
  String? stickerAsset,
  bool aufstieg = false,
}) async {
  final mass = '${groesse.width.toInt()}×${groesse.height.toInt()} dp';
  final skala = BilderbuchSkala.fuer(groesse);
  final breite = groesse.width;
  final hoehe = groesse.height;
  final rund = BilderbuchSkala.touchMit(skala, BilderbuchMasse.rund);
  // Unterkante der Kopfleiste: Außenabstand (skaliert) + Zurück-Knopf, der
  // nie unter 72 dp schrumpft (bei 600×960 also 21 + 72, nicht 75).
  final kopfUnten = BilderbuchMasse.kopfPadding * skala + rund;

  expect(
    tester.takeException(),
    isNull,
    reason: 'Bei $mass darf nichts überlaufen (RenderFlex-Overflow o. ä.).',
  );
  expect(
    ap9RundenEnde().hitTestable(),
    findsOneWidget,
    reason: 'Das Rundenende (09_rundenende) muss sichtbar sein.',
  );
  expect(ap9Key('$id-rundenende'), findsOneWidget);
  expect(
    find.byType(HomeScreen),
    findsNothing,
    reason: 'Der Home-Screen liegt hinter dem Spiel-Screen.',
  );
  expect(find.text(titel), findsOneWidget);
  for (final alt in const <String>[
    'Schatz gehoben!',
    'Markt geschlossen!',
    'Neuer Schatz-Sticker',
    'Neuer Markt-Sticker',
  ]) {
    expect(
      find.textContaining(alt),
      findsNothing,
      reason: 'Der alte Rundenende-Text „$alt“ ist dem Entwurf 09 gewichen',
    );
  }

  // Hintergrund bg_wiese, jubelnder Wizzy, Konfetti (ein Maler im
  // Ruhestand).
  expect(
    bilderImRundenEnde(BilderbuchAssets.bgWiese),
    findsOneWidget,
    reason: 'Hintergrund bg_wiese (Entwurf 09)',
  );
  final wizzys = bilderImRundenEnde(BilderbuchAssets.wizzyJubel);
  expect(wizzys, findsOneWidget, reason: 'Jubelnder Wizzy über der Karte');
  expect(
    tester.widget<Image>(wizzys).fit,
    BoxFit.contain,
    reason: 'Wizzy nie verzerren (Konvention)',
  );
  final konfetti = find.descendant(
    of: ap9RundenEnde(),
    matching: find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is KonfettiMalerei,
    ),
  );
  expect(konfetti, findsOneWidget, reason: 'Konfetti-Ebene');
  expect(
    (tester.widget<CustomPaint>(konfetti).painter! as KonfettiMalerei)
        .fortschritt,
    1,
    reason: 'Das Konfetti ist eingefallen und ruht (Entwurfs-Positionen)',
  );
  final himmel = await farbeAmPunkt(
    tester,
    Offset(20, kopfUnten + 10 * skala),
  );
  final (_, _, hb, _) = kanaele(himmel);
  expect(hb, greaterThan(150), reason: 'Neben Wizzy ist der Himmel: $himmel');

  // Kopfleiste: runder weißer Zurück-Knopf links (28/28), Lautsprecher
  // rechts (28 vom Rand); kein Titel, keine Zähler.
  final kopf = imRundenEnde(find.byType(Kopfleiste));
  expect(kopf, findsOneWidget, reason: 'Kopfleiste des Rundenendes');
  expect(
    find.descendant(of: kopf, matching: find.byType(Text)),
    findsNothing,
    reason: '09_rundenende hat keinen Titel in der Kopfleiste',
  );
  expect(
    find.descendant(of: kopf, matching: find.byType(ZaehlerPille)),
    findsNothing,
    reason: '09_rundenende zeigt weder Stern- noch Münz-Pille',
  );
  final zurueck = imRundenEnde(ap9Key('touch-zurueck'));
  final ton = imRundenEnde(ap9Key('touch-ton'));
  expect(zurueck.hitTestable(), findsOneWidget, reason: 'Zurück-Knopf');
  final zurueckRect = tester.getRect(zurueck);
  expect(zurueckRect.left, closeTo(28 * skala, 1));
  expect(zurueckRect.top, closeTo(28 * skala, 1));
  expect(zurueckRect.size.width, closeTo(rund, 1));
  expect(zurueckRect.size.height, closeTo(rund, 1));
  final chevron = find.descendant(
    of: zurueck,
    matching: find.byIcon(Icons.chevron_left),
  );
  expect(chevron, findsOneWidget, reason: 'Chevron links als Zurück-Symbol');
  expect(
    tester.widget<Icon>(chevron).color,
    BilderbuchFarben.lilaDunkel,
    reason: 'Symbol in Lila-Dunkel (Entwurf #5B3FE0)',
  );
  await erwarteFarbe(
    tester,
    Offset(zurueckRect.left + 10, zurueckRect.center.dy),
    BilderbuchFarben.karte,
    was: 'Zurück-Knopf (weißer Kreis)',
  );
  expect(ton.hitTestable(), findsOneWidget, reason: 'Lautsprecher-Knopf');
  final tonRect = tester.getRect(ton);
  expect(tonRect.size.width, closeTo(rund, 1));
  expect(tonRect.size.height, closeTo(rund, 1));
  expect(
    tonRect.right,
    closeTo(breite - 28 * skala, 1),
    reason: 'Lautsprecher 28 dp vom rechten Rand',
  );
  expect(tonRect.top, closeTo(28 * skala, 1));
  expect(
    find.descendant(of: ton, matching: find.byIcon(Icons.volume_up)),
    findsOneWidget,
    reason: 'Lautsprecher-Symbol',
  );
  await erwarteFarbe(
    tester,
    Offset(tonRect.right - 10, tonRect.center.dy),
    BilderbuchFarben.karte,
    was: 'Lautsprecher-Knopf (weißer Kreis)',
  );

  // Wizzy: 300 hoch, 20 unter der Kopfleiste (28 + 72), mittig.
  final wizzyRect = tester.getRect(wizzys);
  expect(
    wizzyRect.height,
    closeTo(300 * skala, 0.5),
    reason: 'Wizzy 300 hoch',
  );
  expect(
    wizzyRect.width,
    closeTo(300 * BilderbuchMasse.wizzyVerhaeltnis * skala, 0.5),
    reason: 'Wizzy im Bildverhältnis 512 × 584',
  );
  expect(
    wizzyRect.top,
    closeTo(kopfUnten + 20 * skala, 0.5),
    reason: 'Wizzy 20 unter der Kopfleiste',
  );
  expect(
    wizzyRect.center.dx,
    closeTo(breite / 2, 0.5),
    reason: 'Wizzy mittig',
  );
  // Sichtbar: Wizzys lila Gefieder an den Seiten des Körpers (vier Proben,
  // mindestens drei treffen Lila – die Körpermitte ist der helle Bauch).
  var lilaProben = 0;
  for (final (fx, fy) in const <(double, double)>[
    (0.25, 0.62),
    (0.75, 0.62),
    (0.3, 0.8),
    (0.7, 0.8),
  ]) {
    final c = await farbeAmPunkt(tester, relativ(wizzyRect, fx, fy));
    final (cr, cg, cb, _) = kanaele(c);
    if (cb > cg + 30 && cb > 150 && cr > 60) lilaProben++;
  }
  expect(
    lilaProben,
    greaterThanOrEqualTo(3),
    reason: 'Wizzy ist sichtbar (lila Gefieder) in $wizzyRect',
  );

  // Karte: 50 von den Seiten, 10 unter Wizzy, Radius 48, Weiß;
  // Innenabstand 40 oben/seitlich, 44 unten (einmal skaliert).
  final karte = imRundenEnde(find.byType(BilderbuchKarte));
  expect(karte, findsOneWidget, reason: 'Weiße Karte des Rundenendes');
  final karteRect = tester.getRect(karte);
  expect(
    karteRect.left,
    closeTo(50 * skala, 0.5),
    reason: 'Karte 50 vom linken Rand',
  );
  expect(
    karteRect.right,
    closeTo(breite - 50 * skala, 0.5),
    reason: 'Karte 50 vom rechten Rand',
  );
  expect(
    karteRect.top,
    closeTo(wizzyRect.bottom + 10 * skala, 0.5),
    reason: 'Karte 10 unter Wizzy',
  );
  final karteContainer = find
      .descendant(of: karte, matching: find.byType(Container))
      .first;
  final deko =
      tester.widget<Container>(karteContainer).decoration as BoxDecoration;
  expect(deko.color, BilderbuchFarben.karte, reason: 'Karte ist weiß');
  expect(
    deko.borderRadius,
    BorderRadius.circular(BilderbuchRadien.overlay * skala),
    reason: 'Radius 48 (Entwurf border-radius:48px)',
  );
  expect(deko.boxShadow, isNotNull, reason: 'Unterrand/Schatten der Karte');
  expect(deko.boxShadow!.first.color, BilderbuchFarben.kartenRand);
  await erwarteFarbe(
    tester,
    Offset(karteRect.left + 30 * skala, karteRect.top + 20 * skala),
    BilderbuchFarben.karte,
    was: 'Karte (weiß)',
  );
  final inhalt = tester.getRect(
    find.descendant(of: karte, matching: find.byType(Column)).first,
  );
  expect(
    inhalt.left - karteRect.left,
    closeTo(40 * skala, 0.5),
    reason: 'Innenabstand 40 links',
  );
  expect(
    karteRect.right - inhalt.right,
    closeTo(40 * skala, 0.5),
    reason: 'Innenabstand 40 rechts',
  );
  expect(
    inhalt.top - karteRect.top,
    closeTo(40 * skala, 0.5),
    reason: 'Innenabstand 40 oben',
  );
  expect(
    karteRect.bottom - inhalt.bottom,
    closeTo(44 * skala, 0.5),
    reason: 'Innenabstand 44 unten',
  );

  // Titel: Fredoka 700/54 Lila-Dunkel, mittig.
  final titelText = imRundenEnde(find.text(titel));
  pruefeSchrift(
    tester,
    titelText,
    was: 'Titel „$titel“',
    familie: 'Fredoka',
    gewicht: FontWeight.w700,
    groesse: 54,
    skala: skala,
    farbe: BilderbuchFarben.lilaDunkel,
  );
  final titelRect = tester.getRect(titelText);
  expect(
    titelRect.top,
    closeTo(karteRect.top + 40 * skala, 1),
    reason: 'Titel 40 unter dem Kartenrand',
  );
  expect(
    titelRect.center.dx,
    closeTo(karteRect.center.dx, 1),
    reason: 'Titel mittig',
  );
  var unterTitel = titelRect.bottom;

  // Duell: Zeile mit dem Spielstand (Nunito 800/26 Tinte), 6 darunter.
  if (id == 'duell') {
    final zeile = find.descendant(
      of: karte,
      matching: find.byWidgetPredicate(
        (w) =>
            w is Text &&
            w.style?.fontFamily == 'Nunito' &&
            w.style?.color == BilderbuchFarben.ink &&
            (w.style?.fontSize ?? 0) > 26 * skala - 0.05 &&
            (w.style?.fontSize ?? 0) < 26 * skala + 0.05,
      ),
    );
    expect(zeile, findsOneWidget, reason: 'Zeile unter dem Titel (Duell)');
    final zeileText = tester.widget<Text>(zeile).data!;
    final zeileRect = tester.getRect(zeile);
    expect(
      zeileRect.top - titelRect.bottom,
      closeTo(6 * skala, 1),
      reason: 'Zeile 6 unter dem Titel',
    );
    expect(
      zeileRect.center.dx,
      closeTo(karteRect.center.dx, 1),
      reason: 'Zeile mittig',
    );
    unterTitel = zeileRect.bottom;
    // Inhalt der Zeile: Sieger-Zeile oder freundliche Niederlage.
    expect(
      RegExp(r'^\d+ : \d+ gegen den Drachen$').hasMatch(zeileText) ||
          zeileText ==
              'Der Drache war diesmal schneller – beim nächsten Duell '
                  'klappt es!',
      isTrue,
      reason: 'Zeile: „$zeileText“',
    );
  }

  // Sterne (Schatzsuche, Markt): 22 unter dem Titel, 10 bis zu den Badges,
  // Lücke 12; Mitte 140, außen 110 und 30 von oben (unterkantig); Grafiken
  // stern/stern_leer, keine Icons.
  if (sterne != null) {
    final gefuellt = bilderImRundenEnde(BilderbuchAssets.stern);
    final leer = bilderImRundenEnde(BilderbuchAssets.sternLeer);
    expect(
      gefuellt,
      findsNWidgets(sterne),
      reason: '$sterne gefüllte Sterne als Grafik `stern`',
    );
    expect(
      leer,
      findsNWidgets(3 - sterne),
      reason: '${3 - sterne} leere Sterne als Grafik `stern_leer`',
    );
    expect(imRundenEnde(find.byIcon(Icons.star)), findsNothing);
    expect(imRundenEnde(find.byIcon(Icons.star_border)), findsNothing);
    expect(
      find.bySemanticsLabel('$sterne von 3 Sternen'),
      findsOneWidget,
      reason: 'Die Sternen-Reihe meldet die Sterne',
    );
    final sternReihe = find
        .ancestor(of: gefuellt.first, matching: find.byType(Row))
        .first;
    final bilder = find.descendant(
      of: sternReihe,
      matching: find.byWidgetPredicate(
        (w) =>
            w is Image &&
            (assetVon(w) == BilderbuchAssets.stern ||
                assetVon(w) == BilderbuchAssets.sternLeer),
      ),
    );
    expect(bilder, findsNWidgets(3));
    final mitte = tester.getRect(bilder.at(1));
    final links = tester.getRect(bilder.at(0));
    final rechts = tester.getRect(bilder.at(2));
    expect(
      mitte.width,
      closeTo(140 * skala, 0.5),
      reason: 'Mittlerer Stern 140',
    );
    expect(mitte.height, closeTo(140 * skala, 0.5));
    expect(
      links.width,
      closeTo(110 * skala, 0.5),
      reason: 'Äußerer Stern 110',
    );
    expect(rechts.width, closeTo(110 * skala, 0.5));
    expect(
      links.top - mitte.top,
      closeTo(30 * skala, 0.5),
      reason: 'Äußere Sterne 30 von oben (unterkantig)',
    );
    expect(rechts.top, closeTo(links.top, 0.5));
    expect(
      links.bottom,
      closeTo(mitte.bottom, 0.5),
      reason: 'Unterkantig',
    );
    expect(
      mitte.left - links.right,
      closeTo(12 * skala, 0.5),
      reason: 'Lücke 12 zwischen den Sternen',
    );
    expect(rechts.left - mitte.right, closeTo(12 * skala, 0.5));
    expect(
      mitte.center.dx,
      closeTo(karteRect.center.dx, 1),
      reason: 'Sternen-Reihe mittig',
    );
    expect(
      mitte.top - unterTitel,
      closeTo(22 * skala, 1),
      reason: 'Sterne 22 unter dem Titel',
    );
    // Sichtbar: gefüllte Sterne in Gelb, leere in hellem Lila.
    for (var i = 0; i < 3; i++) {
      final r = tester.getRect(bilder.at(i));
      final c = await farbeAmPunkt(tester, relativ(r, 0.5, 0.58));
      final (r1, g1, b1, _) = kanaele(c);
      if (i < sterne) {
        expect(
          r1,
          greaterThan(200),
          reason: 'Stern ${i + 1} ist gefüllt (Gelb): $c',
        );
        expect(
          r1 - b1,
          greaterThan(80),
          reason: 'Stern ${i + 1} ist gelb, nicht lila: $c',
        );
      } else {
        expect(
          r1,
          greaterThan(200),
          reason: 'Leerer Stern ${i + 1} ist blass: $c',
        );
        expect(
          b1,
          greaterThanOrEqualTo(g1),
          reason: 'Leerer Stern ${i + 1} ist helles Lila: $c',
        );
      }
    }
    unterTitel = mitte.bottom;
  } else {
    expect(
      bilderImRundenEnde(BilderbuchAssets.stern),
      findsNothing,
      reason:
          'Das Duell zeigt keine Sternen-Reihe (der Spielstand steht in '
          'der Zeile)',
    );
    expect(bilderImRundenEnde(BilderbuchAssets.sternLeer), findsNothing);
  }

  // Badges 18 darunter (Lücke 16): XP (Lila-Hell, Text Lila-Dunkel) und –
  // nur im Markt – Münz-Badge (Gelb, Text #8A5A00, Münz-Grafik 34).
  if (xp != null || muenzen != null) {
    final reihe = <Rect>[];
    final xpText = imRundenEnde(ap9Key('$id-xp'));
    final muenzenText = imRundenEnde(ap9Key('$id-muenzen'));
    if (xp != null) {
      expect(xpText, findsOneWidget);
      expect(tester.widget<Text>(xpText).data, xp);
      expect(
        imRundenEnde(find.text(xp)),
        findsOneWidget,
        reason: 'XP-Badge „$xp“',
      );
      final badge = find
          .ancestor(of: xpText, matching: find.byType(BilderbuchBadge))
          .first;
      final widget = tester.widget<BilderbuchBadge>(badge);
      expect(
        widget.farbe,
        BadgeFarbe.lilaHell,
        reason: 'XP-Badge in Lila-Hell',
      );
      expect(widget.bild, isNull);
      final r = tester.getRect(badge);
      expect(r.height, closeTo(52 * skala, 0.5), reason: 'XP-Badge 52 hoch');
      pruefeSchrift(
        tester,
        xpText,
        was: 'XP-Badge',
        familie: 'Fredoka',
        gewicht: FontWeight.w600,
        groesse: 26,
        skala: skala,
        farbe: BilderbuchFarben.lilaDunkel,
      );
      await erwarteFarbe(
        tester,
        Offset(r.left + 8 * skala, r.center.dy),
        BilderbuchFarben.lilaHell,
        was: 'XP-Badge (Lila-Hell #EDE8FF)',
      );
      reihe.add(r);
    } else {
      expect(xpText, findsNothing, reason: 'Ohne XP kein XP-Badge');
      expect(
        imRundenEnde(find.textContaining('XP')),
        findsNothing,
        reason: 'Ohne XP (Niederlage) kein XP-Text',
      );
    }
    if (muenzen != null) {
      expect(muenzenText, findsOneWidget);
      expect(tester.widget<Text>(muenzenText).data, muenzen);
      final badge = find
          .ancestor(of: muenzenText, matching: find.byType(BilderbuchBadge))
          .first;
      final widget = tester.widget<BilderbuchBadge>(badge);
      expect(widget.farbe, BadgeFarbe.gelb, reason: 'Münz-Badge in Gelb');
      expect(widget.bild, BilderbuchAssets.muenze);
      final r = tester.getRect(badge);
      expect(
        r.height,
        closeTo(52 * skala, 0.5),
        reason: 'Münz-Badge 52 hoch',
      );
      pruefeSchrift(
        tester,
        muenzenText,
        was: 'Münz-Badge',
        familie: 'Fredoka',
        gewicht: FontWeight.w600,
        groesse: 26,
        skala: skala,
        farbe: BilderbuchFarben.badgeGelbText,
      );
      final muenzeBild = find.descendant(
        of: badge,
        matching: ap9Bild(BilderbuchAssets.muenze),
      );
      expect(
        muenzeBild,
        findsOneWidget,
        reason: 'Münz-Grafik im Münz-Badge',
      );
      expect(
        tester.getSize(muenzeBild).width,
        closeTo(34 * skala, 0.5),
        reason: 'Münz-Grafik 34 breit (Entwurf)',
      );
      await erwarteFarbe(
        tester,
        Offset(r.right - 8 * skala, r.center.dy),
        BilderbuchFarben.badgeGelb,
        was: 'Münz-Badge (Gelb #FFF4D1)',
      );
      reihe.add(r);
    } else {
      expect(
        muenzenText,
        findsNothing,
        reason: 'Ohne Münz-Bonus (Schatzsuche, Duell) kein Münz-Badge',
      );
    }
    if (reihe.length == 2) {
      expect(
        reihe[1].left - reihe[0].right,
        closeTo(16 * skala, 1),
        reason: 'Lücke 16 zwischen den Badges',
      );
      expect(
        reihe[0].center.dy,
        closeTo(reihe[1].center.dy, 1),
        reason: 'Badges in einer Reihe',
      );
    }
    final badgesRect = reihe.reduce((a, b) => a.expandToInclude(b));
    expect(
      badgesRect.center.dx,
      closeTo(karteRect.center.dx, 1),
      reason: 'Badges mittig',
    );
    expect(
      badgesRect.top - unterTitel,
      closeTo(18 * skala, 1),
      reason: 'Badges 18 unter den Sternen (bzw. der Zeile)',
    );
    unterTitel = badgesRect.bottom;
  }

  // Duell: Detail-Zeile („90 Punkte · Beste Serie 5 · Level 5“) 14 unter
  // der Zeile bzw. den Badges, Nunito 800/22 Tinte-2, mit den Keys.
  if (id == 'duell') {
    final punkte = imRundenEnde(ap9Key('duell-punkte-endergebnis'));
    final serie = imRundenEnde(ap9Key('duell-beste-serie'));
    final level = imRundenEnde(ap9Key('duell-level-endergebnis'));
    expect(punkte, findsOneWidget);
    expect(serie, findsOneWidget);
    expect(level, findsOneWidget);
    expect(
      tester.widget<Text>(punkte).data,
      matches(RegExp(r'^\d+ Punkte$')),
    );
    expect(
      tester.widget<Text>(serie).data,
      matches(RegExp(r'^Beste Serie \d+$')),
    );
    expect(
      tester.widget<Text>(level).data,
      matches(RegExp(r'^Level \d+$')),
    );
    for (final eintrag in <Finder>[punkte, serie, level]) {
      pruefeSchrift(
        tester,
        eintrag,
        was: 'Detail-Zeile',
        familie: 'Nunito',
        gewicht: FontWeight.w800,
        groesse: 22,
        skala: skala,
        farbe: BilderbuchFarben.ink2,
      );
    }
    final detailTop = tester.getRect(punkte).top;
    expect(
      detailTop - unterTitel,
      closeTo(14 * skala, 1),
      reason: 'Detail-Zeile 14 unter der Zeile (bzw. den Badges)',
    );
    expect(
      imRundenEnde(find.text('·')),
      findsNWidgets(2),
      reason: '„·“ zwischen den drei Einträgen',
    );
    unterTitel = tester.getRect(punkte).bottom;
  }

  // Sticker-Karte 30 unter den Badges: 420 breit, Radius 30, #FFF6E3,
  // Innenabstand 20, Bild 110, 18 dazwischen, linksbündig „Neuer Sticker“
  // über dem Namen.
  var stickerKarteRect = Rect.zero;
  if (stickerName != null) {
    final nameText = imRundenEnde(ap9Key('$id-sticker-name'));
    expect(nameText, findsOneWidget);
    expect(tester.widget<Text>(nameText).data, stickerName);
    final label = imRundenEnde(find.text('Neuer Sticker'));
    expect(label, findsOneWidget, reason: '„Neuer Sticker“ über dem Namen');
    // Die Karte ist der nächste Container um den Namen (Sand-Fläche).
    final karteContainer = find
        .ancestor(of: nameText, matching: find.byType(Container))
        .first;
    final container = tester.widget<Container>(karteContainer);
    final containerDeko = container.decoration as BoxDecoration;
    expect(
      containerDeko.color,
      BilderbuchFarben.rundenEndeStickerKarte,
      reason: 'Sticker-Karte in #FFF6E3',
    );
    expect(
      containerDeko.borderRadius,
      BorderRadius.circular(30 * skala),
      reason: 'Sticker-Karte Radius 30',
    );
    final r = tester.getRect(karteContainer);
    stickerKarteRect = r;
    expect(
      r.width,
      closeTo(420 * skala, 0.5),
      reason: 'Sticker-Karte 420 breit',
    );
    expect(
      r.center.dx,
      closeTo(karteRect.center.dx, 1),
      reason: 'Sticker-Karte mittig',
    );
    expect(
      r.top - unterTitel,
      closeTo(30 * skala, 1),
      reason: 'Sticker-Karte 30 unter den Badges',
    );
    expect(container.padding, EdgeInsets.all(20 * skala));
    final nameRect = tester.getRect(nameText);
    final labelRect = tester.getRect(label);
    expect(
      nameRect.left - r.left,
      closeTo((20 + 110 + 18) * skala, 1),
      reason: 'Text 20 + 110 + 18 vom linken Kartenrand',
    );
    expect(
      labelRect.bottom,
      lessThanOrEqualTo(nameRect.top + 1),
      reason: '„Neuer Sticker“ über dem Namen',
    );
    pruefeSchrift(
      tester,
      label,
      was: '„Neuer Sticker“',
      familie: 'Nunito',
      gewicht: FontWeight.w800,
      groesse: 22,
      skala: skala,
      farbe: BilderbuchFarben.ink2,
    );
    pruefeSchrift(
      tester,
      nameText,
      was: 'Sticker-Name „$stickerName“',
      familie: 'Fredoka',
      gewicht: FontWeight.w700,
      // Seit Issue #4 28 statt 32 (`BilderbuchSchrift.rundenEndeStickerName`,
      // lib/app_theme.dart): der längste Motiv-Name „Schmuckkästchen“ bleibt
      // so in den Zielgrößen einzeilig.
      groesse: 28,
      skala: skala,
      farbe: BilderbuchFarben.ink,
    );
    // Probe in der Lücke (18) zwischen Sticker-Bild (110, 20 vom Kartenrand)
    // und Text: 20 + 110 + 9 vom linken Kartenrand. Im Bildbereich stünde
    // der weiße Stanzrand des Stickers, den der Entwurf 09 dort ebenfalls
    // zeigt – dort lässt sich die Sand-Fläche der Karte nicht prüfen.
    await erwarteFarbe(
      tester,
      Offset(r.left + (20 + 110 + 9) * skala, r.center.dy),
      BilderbuchFarben.rundenEndeStickerKarte,
      was: 'Sticker-Karte (Sand #FFF6E3, Lücke zwischen Bild und Text)',
    );
    // Der Sticker der Sticker-Karte ist seit AP11 die Grafik der gewählten
    // Sticker-Welt aus `assets/ui/` (PNG mit weißem Stanzrand) statt des
    // früheren gemalten Emblems – ein Bild aus dem Bundle, keine Malerei.
    expect(
      find.descendant(of: karteContainer, matching: find.byType(CustomPaint)),
      findsNothing,
      reason: 'Die Sticker-Karte zeigt keinen gemalten Sticker mehr (AP11)',
    );
    final stickerBild = find.descendant(
      of: karteContainer,
      matching: find.byWidgetPredicate(
        (w) => w is Image && '${assetVon(w)}'.startsWith('assets/ui/sticker_'),
      ),
    );
    expect(
      stickerBild,
      findsOneWidget,
      reason:
          'Die Sticker-Karte zeigt den PNG-Sticker der gewählten Welt aus '
          'assets/ui/ (AP11)',
    );
    if (stickerAsset != null) {
      expect(
        assetVon(tester.widget<Image>(stickerBild)),
        stickerAsset,
        reason:
            'Neben dem Namen „$stickerName“ steht genau die Grafik dieses '
            'Motivs (Issue #4: Name und Bild zeigen dasselbe Motiv)',
      );
    }
    final bildRect = tester.getRect(stickerBild);
    expect(
      bildRect.size,
      Size(110 * skala, 110 * skala),
      reason: 'Sticker-Bild 110 × 110',
    );
    expect(
      tester.widget<Image>(stickerBild).fit,
      BoxFit.contain,
      reason: 'Sticker nie verzerren (Konvention)',
    );
    // Sichtbar: im Bildbereich (110) links liegt der dekodierte Sticker –
    // ein Raster über seiner Fläche trifft Punkte, die klar (Abstand > 40)
    // vom Sand der Karte abweichen (Umriss, Mähne und Horn des Einhorns,
    // das rote Feuerwehrauto …); der weiße Stanzrand und der helle Leib
    // des Einhorns liegen unterhalb der Schwelle. Ohne Bild gäbe es keinen
    // solchen Punkt.
    final bildFlaeche = Rect.fromLTWH(
      r.left + 20 * skala,
      r.top + 20 * skala,
      110 * skala,
      r.height - 40 * skala,
    );
    final raster = <Offset>[
      for (var ix = 1; ix <= 12; ix++)
        for (var iy = 1; iy <= 12; iy++)
          relativ(bildFlaeche, ix / 13, iy / 13),
    ];
    final farben = await farbenAnPunkten(tester, raster);
    final farbigeProben = farben
        .where((c) => farbAbstand(c, BilderbuchFarben.rundenEndeStickerKarte) > 40)
        .length;
    expect(
      farbigeProben,
      greaterThanOrEqualTo(5),
      reason:
          'Der Sticker ist im Bildbereich sichtbar (dekodiert, Farben heben '
          'sich vom Sand der Karte ab): nur $farbigeProben von '
          '${farben.length} Rasterpunkten klar abweichend',
    );
    unterTitel = r.bottom;
  } else {
    expect(
      imRundenEnde(find.text('Neuer Sticker')),
      findsNothing,
      reason: 'Ohne neuen Sticker keine Sticker-Karte',
    );
    expect(ap9Key('$id-sticker-name'), findsNothing);
  }

  // Aufstieg des Duells (nach dem dritten Sieg): Karte in Sand mit der
  // Urkunde (Key) und „Aufstieg zur Bronze-Liga!“ / „Neue Urkunde: …“.
  if (aufstieg) {
    final aufstiegText = imRundenEnde(ap9Key('duell-aufstieg'));
    expect(aufstiegText, findsOneWidget);
    expect(
      tester.widget<Text>(aufstiegText).data,
      'Aufstieg zur Bronze-Liga!',
    );
    expect(imRundenEnde(ap9Key('duell-urkunde')), findsOneWidget);
    expect(
      tester.widget<Text>(imRundenEnde(ap9Key('duell-urkunde-name'))).data,
      'Neue Urkunde: Holz-Urkunde',
    );
    expect(
      imRundenEnde(find.text('Aufstieg zur Bronze-Liga!')),
      findsOneWidget,
    );
    expect(
      imRundenEnde(find.text('Neue Urkunde: Holz-Urkunde')),
      findsOneWidget,
    );
    final aufstiegKarteFinder = find
        .ancestor(of: aufstiegText, matching: find.byType(Container))
        .first;
    final aufstiegKarte = tester.getRect(aufstiegKarteFinder);
    final aufstiegDeko =
        tester.widget<Container>(aufstiegKarteFinder).decoration
            as BoxDecoration;
    expect(
      aufstiegDeko.color,
      BilderbuchFarben.rundenEndeStickerKarte,
      reason: 'Aufstiegs-Karte in #FFF6E3',
    );
    expect(
      aufstiegKarte.top - unterTitel,
      closeTo(30 * skala, 1),
      reason: 'Aufstiegs-Karte 30 unter der Detail-Zeile',
    );
    final urkunde = tester.getRect(imRundenEnde(ap9Key('duell-urkunde')));
    expect(
      urkunde.size.width,
      closeTo(110 * skala, 0.5),
      reason: 'Urkunde 110 breit',
    );
    expect(
      urkunde.left,
      closeTo(aufstiegKarte.left + 20 * skala, 1),
      reason: 'Urkunde 20 im Inneren der Aufstiegs-Karte',
    );
    expect(
      aufstiegKarte.bottom,
      closeTo(inhalt.bottom, 1),
      reason: 'Aufstiegs-Karte schließt den Karten-Inhalt ab',
    );
    pruefeSchrift(
      tester,
      aufstiegText,
      was: 'Aufstieg',
      familie: 'Fredoka',
      gewicht: FontWeight.w700,
      groesse: 28,
      skala: skala,
      farbe: BilderbuchFarben.lilaDunkel,
    );
  } else if (id == 'duell') {
    expect(ap9Key('duell-aufstieg'), findsNothing);
  }

  // Knöpfe: „Nochmal“ (Weiß, Kreis-Pfeil davor) links, „Fertig →“ (Mint,
  // Pfeil danach) rechts; 50 außen, 50 unten, Lücke 20; Höhe 96 (nie unter
  // 72 dp); Fredoka 700/34.
  final nochmal = imRundenEnde(ap9Key('$id-nochmal'));
  final fertig = imRundenEnde(ap9Key('$id-fertig'));
  expect(nochmal.hitTestable(), findsOneWidget, reason: 'Knopf „Nochmal“');
  expect(fertig.hitTestable(), findsOneWidget, reason: 'Knopf „Fertig“');
  expect(imRundenEnde(find.text('Nochmal')), findsOneWidget);
  expect(imRundenEnde(find.text('Fertig')), findsOneWidget);
  final nochmalRect = tester.getRect(nochmal);
  final fertigRect = tester.getRect(fertig);
  final knopfHoehe = math.max(72, 96 * skala);
  expect(
    nochmalRect.height,
    closeTo(knopfHoehe, 0.5),
    reason: '„Nochmal“ 96 hoch',
  );
  expect(
    fertigRect.height,
    closeTo(knopfHoehe, 0.5),
    reason: '„Fertig“ 96 hoch',
  );
  expect(
    nochmalRect.left,
    closeTo(50 * skala, 0.5),
    reason: '„Nochmal“ 50 vom linken Rand',
  );
  expect(
    fertigRect.right,
    closeTo(breite - 50 * skala, 0.5),
    reason: '„Fertig“ 50 vom rechten Rand',
  );
  expect(
    fertigRect.left - nochmalRect.right,
    closeTo(20 * skala, 0.5),
    reason: 'Lücke 20 zwischen den Knöpfen',
  );
  expect(
    fertigRect.bottom,
    closeTo(hoehe - 50 * skala, 0.5),
    reason: 'Knöpfe 50 über dem unteren Rand',
  );
  expect(
    nochmalRect.width,
    closeTo(fertigRect.width, 1),
    reason: 'Beide Knöpfe gleich breit',
  );
  expect(
    nochmalRect.top,
    greaterThanOrEqualTo(karteRect.bottom),
    reason: 'Die Knöpfe überlappen die Karte nicht',
  );
  final nochmalKnopf = tester.widget<BonbonKnopf>(nochmal);
  expect(
    nochmalKnopf.farbe,
    BonbonFarbe.weiss,
    reason: '„Nochmal“ ist weiß',
  );
  expect(
    nochmalKnopf.icon,
    Icons.refresh,
    reason: 'Kreis-Pfeil vor „Nochmal“',
  );
  final fertigKnopf = tester.widget<BonbonKnopf>(fertig);
  expect(fertigKnopf.farbe, BonbonFarbe.mint, reason: '„Fertig“ ist mint');
  expect(
    fertigKnopf.iconHinten,
    Icons.arrow_forward,
    reason: 'Pfeil hinter „Fertig“',
  );
  expect(
    tester
        .widget<Icon>(
          find.descendant(of: nochmal, matching: find.byIcon(Icons.refresh)),
        )
        .color,
    BilderbuchFarben.lilaDunkel,
  );
  pruefeSchrift(
    tester,
    imRundenEnde(find.text('Nochmal')),
    was: '„Nochmal“',
    familie: 'Fredoka',
    gewicht: FontWeight.w700,
    groesse: 34,
    skala: skala,
    farbe: BilderbuchFarben.lilaDunkel,
  );
  pruefeSchrift(
    tester,
    imRundenEnde(find.text('Fertig')),
    was: '„Fertig“',
    familie: 'Fredoka',
    gewicht: FontWeight.w700,
    groesse: 34,
    skala: skala,
    farbe: BilderbuchFarben.karte,
  );
  await erwarteFarbe(
    tester,
    Offset(nochmalRect.left + 10 * skala, nochmalRect.center.dy),
    BilderbuchFarben.karte,
    was: '„Nochmal“ (weiß)',
  );
  await erwarteFarbe(
    tester,
    Offset(fertigRect.right - 10 * skala, fertigRect.center.dy),
    BilderbuchFarben.mint,
    was: '„Fertig“ (mint)',
  );
  // Unterrand 8 dp: unter „Fertig“ Mint-Dunkel, unter „Nochmal“ #D9D2F5.
  // Der weiche Mint-Schein des Bonbon-Knopfs (30 %) liegt über dem Unterrand
  // und hellt ihn etwas auf (#1FB088 statt #18A47E) – known Nebenbefund
  // „BilderbuchSchatten.knopf“ seit AP1, von der Spezifikation als eigener
  // Schritt geplant; Toleranz 20 wie in der Abnahme AP6 („Bezahlen“) und AP8
  // („Spielen“). Die Knopffläche (Mint) läge 60, der Himmel darunter weit
  // über 20 entfernt.
  await erwarteFarbe(
    tester,
    Offset(fertigRect.center.dx, fertigRect.bottom + 3 * skala),
    BilderbuchFarben.mintDunkel,
    was: 'Unterrand von „Fertig“ (Mint-Dunkel)',
    toleranz: 20,
  );
  // Dasselbe unter „Nochmal“: der weiße Schein hellt #D9D2F5 um bis zu 14
  // Kanäle auf (gemessen #E4E0F8) – Toleranz 20 wie bei „Fertig“; die weiße
  // Knopffläche läge 45, der Rasen darunter weit über 20 entfernt.
  await erwarteFarbe(
    tester,
    Offset(nochmalRect.center.dx, nochmalRect.bottom + 3 * skala),
    BilderbuchFarben.zaehlerRand,
    was: 'Unterrand von „Nochmal“ (#D9D2F5)',
    toleranz: 20,
  );

  // Alles im Bild: Kopfleiste, Wizzy, Karte und Knöpfe vollständig auf dem
  // Bildschirm, nichts überlappt.
  for (final (name, rechteck) in <(String, Rect)>[
    ('Zurück-Knopf', zurueckRect),
    ('Lautsprecher', tonRect),
    ('Wizzy', wizzyRect),
    ('Karte', karteRect),
    ('„Nochmal“', nochmalRect),
    ('„Fertig“', fertigRect),
  ]) {
    expect(
      rechteck.left,
      greaterThanOrEqualTo(-0.5),
      reason: '$name beginnt am Bildschirm',
    );
    expect(
      rechteck.right,
      lessThanOrEqualTo(breite + 0.5),
      reason: '$name endet am Bildschirmrand',
    );
    expect(
      rechteck.top,
      greaterThanOrEqualTo(-0.5),
      reason: '$name beginnt am Bildschirm',
    );
    expect(
      rechteck.bottom,
      lessThanOrEqualTo(hoehe + 0.5),
      reason: '$name ist vollständig sichtbar',
    );
  }
  expect(
    wizzyRect.top,
    greaterThanOrEqualTo(zurueckRect.bottom - 1),
    reason: 'Wizzy unter der Kopfleiste',
  );
  expect(
    karteRect.bottom,
    lessThanOrEqualTo(nochmalRect.top + 1),
    reason: 'Karte über den Knöpfen',
  );
  if (stickerKarteRect != Rect.zero) {
    expect(
      stickerKarteRect.bottom,
      lessThanOrEqualTo(karteRect.bottom - 44 * skala + 1),
      reason: 'Sticker-Karte innerhalb der Karte',
    );
  }

  // Touch-Ziele: Zurück, Lautsprecher, „Nochmal“, „Fertig“ und jede weitere
  // tappbare Fläche ≥ 72 dp; das Spiel dahinter ist verdeckt.
  pruefeZiel(tester, zurueck, 'Rundenende ($mass)', 'touch-zurueck');
  pruefeZiel(tester, ton, 'Rundenende ($mass)', 'touch-ton');
  pruefeZiel(tester, nochmal, 'Rundenende ($mass)', '$id-nochmal');
  pruefeZiel(tester, fertig, 'Rundenende ($mass)', '$id-fertig');
  pruefeTouchZiele(tester, 'Rundenende ($mass)');
  expect(
    tester.takeException(),
    isNull,
    reason: 'Bei $mass darf nichts überlaufen',
  );
}
