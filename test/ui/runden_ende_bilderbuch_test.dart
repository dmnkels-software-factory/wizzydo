import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/games/duell/runde.dart';
import 'package:lernolino/games/markt/runde.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/ui/round_end/round_end_view_data.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/screens/book_complete/buch_voll_feier.dart';
import 'package:lernolino/ui/widgets/karte.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:material_ui/material_ui.dart';

/// Gemeinsames Rundenende (AP9, Entwurf 09_rundenende): Aufbau für
/// Schatzsuche, Mathe-Markt und Duell (dasselbe Widget, anderes Modell),
/// Maße des Entwurfs, Rückrufe der Knöpfe und der Kopfleiste, Touch-Ziele
/// ≥ 72 dp und kein Überlauf bei 800 × 1280, 600 × 960 und 520 × 915, die
/// Sterne als Grafiken (keine Icons) und das einmalige Konfetti.
void main() {
  const zielgroessen = <Size>[Size(800, 1280), Size(600, 960), Size(520, 915)];

  String assetVon(Image image) {
    final provider = image.image;
    if (provider is AssetImage) return provider.assetName;
    if (provider is ResizeImage) {
      return (provider.imageProvider as AssetImage).assetName;
    }
    return provider.toString();
  }

  Finder bild(String asset) =>
      find.byWidgetPredicate((w) => w is Image && assetVon(w) == asset);

  Finder key(String id) => find.byKey(ValueKey<String>(id));

  RundenErgebnis schatzErgebnis() => RundenErgebnis(
    klasse: 1,
    truhenZahl: 6,
    geoeffneteTruhen: 6,
    versuche: 6,
    xp: 8,
    sterne: 2,
    dauerSekunden: 30,
  );

  MarktErgebnis marktErgebnis() => MarktErgebnis(
    klasse: 1,
    auftraegeZahl: 5,
    erledigteAuftraege: 5,
    versuche: 6,
    xp: 5,
    muenzBonus: 7,
    sterne: 3,
  );

  DuellErgebnis duellErgebnis({bool sieg = true}) => DuellErgebnis(
    klasse: 1,
    liga: DuellLiga.holz,
    sieg: sieg,
    kindSterne: sieg ? 5 : 3,
    dracheSterne: sieg ? 2 : 5,
    punkte: 90,
    richtige: sieg ? 5 : 3,
    versuche: 5,
    level: 5,
    besteSerie: 5,
  );

  late int nochmal;
  late int fertig;
  late int ton;

  Future<void> pumpe(
    WidgetTester tester, {
    required Size groesse,
    required RundenEndeViewData daten,
    bool animate = false,
  }) async {
    nochmal = 0;
    fertig = 0;
    ton = 0;
    tester.view.physicalSize = groesse;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.bilderbuch,
        home: Scaffold(
          body: RundenEndeScreen(
            daten: daten,
            onNochmal: () => nochmal++,
            onFertig: () => fertig++,
            onTon: () => ton++,
            animate: animate,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  /// Jede tappbare Fläche ist mindestens 72 dp breit und hoch.
  void pruefeTouchZiele(WidgetTester tester, String wann) {
    for (final typ in <Type>[InkWell, GestureDetector]) {
      for (final element in find.byType(typ).evaluate()) {
        final render = element.renderObject;
        if (render is! RenderBox || !render.hasSize) continue;
        expect(render.size.width, greaterThanOrEqualTo(72),
            reason: '$wann: $typ zu schmal ${render.size}');
        expect(render.size.height, greaterThanOrEqualTo(72),
            reason: '$wann: $typ zu klein ${render.size}');
      }
    }
  }

  group('Schatzsuche: Rundenende gemäß 09_rundenende', () {
    for (final groesse in zielgroessen) {
      final name = '${groesse.width.toInt()}×${groesse.height.toInt()}';
      testWidgets(
        'bei $name dp: Kopfleiste, Wizzy, Karte mit Titel, Sternen, XP-Badge, '
        'Sticker-Karte, Knöpfe; kein Überlauf; Touch-Ziele ≥ 72 dp',
        (tester) async {
          await pumpe(
            tester,
            groesse: groesse,
            daten: RundenEndeViewData.schatzsuche(
              ergebnis: schatzErgebnis(),
              stickerIndex: 0,
            ),
          );
          expect(tester.takeException(), isNull);

          // Wurzel mit dem Key der Abnahme, füllt den Screen.
          final wurzel = tester.getRect(key('schatz-rundenende'));
          expect(wurzel.size, groesse);

          // Hintergrund bg_wiese, jubelnder Wizzy, Konfetti (ein Maler).
          expect(bild(BilderbuchAssets.bgWiese), findsOneWidget);
          expect(bild(BilderbuchAssets.wizzyJubel), findsOneWidget);
          expect(
            find.byWidgetPredicate(
              (w) => w is CustomPaint && w.painter is KonfettiMalerei,
            ),
            findsOneWidget,
          );
          final wizzy = tester.getRect(bild(BilderbuchAssets.wizzyJubel));
          final skala = BilderbuchSkala.fuer(groesse);
          expect(wizzy.height, closeTo(300 * skala, 0.01));
          expect(wizzy.center.dx, closeTo(groesse.width / 2, 0.5));

          // Karte: Titel, zwei gefüllte Sterne und ein leerer, XP-Badge,
          // Sticker-Karte „Neuer Sticker / Funkel-Juwel“.
          expect(find.text('Runde geschafft!'), findsOneWidget);
          expect(find.text('+8 XP'), findsOneWidget);
          expect(tester.widget<Text>(key('schatz-xp')).data, '+8 XP');
          expect(bild(BilderbuchAssets.stern), findsNWidgets(2));
          expect(bild(BilderbuchAssets.sternLeer), findsOneWidget);
          expect(find.byIcon(Icons.star), findsNothing);
          expect(find.byIcon(Icons.star_border), findsNothing);
          expect(find.text('Neuer Sticker'), findsOneWidget);
          expect(find.text('Funkel-Juwel'), findsOneWidget);
          expect(tester.widget<Text>(key('schatz-sticker-name')).data,
              'Funkel-Juwel');
          // Der mittlere Stern ist der größte.
          final sterne = tester.getRect(bild(BilderbuchAssets.stern).at(1));
          expect(sterne.width, closeTo(140 * skala, 0.01));

          // Knöpfe „Nochmal“ (weiß) und „Fertig →“ (mint) mit den Keys der
          // Abnahme, unten, überlappungsfrei.
          final nochmalRect = tester.getRect(key('schatz-nochmal'));
          final fertigRect = tester.getRect(key('schatz-fertig'));
          expect(find.text('Nochmal'), findsOneWidget);
          expect(find.text('Fertig'), findsOneWidget);
          expect(nochmalRect.right, lessThan(fertigRect.left));
          expect(nochmalRect.bottom, lessThanOrEqualTo(groesse.height));
          expect(fertigRect.bottom, closeTo(groesse.height - 50 * skala, 0.01));
          expect(nochmalRect.height, greaterThanOrEqualTo(72));
          pruefeTouchZiele(tester, 'Schatzsuche $name');

          // Rückrufe.
          await tester.tap(key('schatz-nochmal'));
          await tester.tap(key('schatz-fertig'));
          await tester.tap(key('touch-ton'));
          await tester.pump();
          expect(nochmal, 1);
          expect(fertig, 1);
          expect(ton, 1);
          // Zurück-Knopf der Kopfleiste führt wie „Fertig“ aus dem Spiel.
          expect(key('touch-zurueck'), findsOneWidget);
          await tester.tap(key('touch-zurueck'));
          await tester.pump();
          expect(fertig, 2);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Mathe-Markt und Duell: dasselbe Widget, anderes Modell', () {
    testWidgets('Markt: Münz-Badge neben XP, Markt-Sticker, Keys', (tester) async {
      await pumpe(
        tester,
        groesse: const Size(800, 1280),
        daten: RundenEndeViewData.markt(
          ergebnis: marktErgebnis(),
          stickerIndex: 0,
        ),
      );
      expect(find.text('Runde geschafft!'), findsOneWidget);
      expect(tester.widget<Text>(key('markt-xp')).data, '+5 XP');
      expect(tester.widget<Text>(key('markt-muenzen')).data, '+7');
      expect(
        find.descendant(
          of: find.ancestor(of: key('markt-muenzen'), matching: find.byType(Row)).first,
          matching: bild(BilderbuchAssets.muenze),
        ),
        findsOneWidget,
        reason: 'Der Münz-Badge trägt die Münz-Grafik',
      );
      expect(bild(BilderbuchAssets.stern), findsNWidgets(3));
      expect(find.text('Glücks-Apfel'), findsOneWidget);
      expect(key('markt-rundenende'), findsOneWidget);
      expect(key('markt-nochmal'), findsOneWidget);
      expect(key('markt-fertig'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Duell-Sieg: Titel, Spielstand, XP, Detail-Zeile, keine Sterne',
        (tester) async {
      await pumpe(
        tester,
        groesse: const Size(800, 1280),
        daten: RundenEndeViewData.duell(ergebnis: duellErgebnis()),
      );
      expect(find.text('Duell gewonnen!'), findsOneWidget);
      expect(find.text('5 : 2 gegen den Drachen'), findsOneWidget);
      expect(tester.widget<Text>(key('duell-xp')).data, '+3 XP');
      expect(tester.widget<Text>(key('duell-punkte-endergebnis')).data,
          '90 Punkte');
      expect(tester.widget<Text>(key('duell-beste-serie')).data,
          'Beste Serie 5');
      expect(tester.widget<Text>(key('duell-level-endergebnis')).data,
          'Level 5');
      expect(bild(BilderbuchAssets.stern), findsNothing);
      expect(bild(BilderbuchAssets.sternLeer), findsNothing);
      expect(find.text('Neuer Sticker'), findsNothing);
      expect(key('duell-aufstieg'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Duell-Niederlage: freundlich, ohne XP-Badge', (tester) async {
      await pumpe(
        tester,
        groesse: const Size(600, 960),
        daten: RundenEndeViewData.duell(ergebnis: duellErgebnis(sieg: false)),
      );
      expect(find.text('Knapp!'), findsOneWidget);
      expect(
        find.text(RundenEndeTexte.duellNiederlageZeile),
        findsOneWidget,
      );
      expect(key('duell-xp'), findsNothing);
      expect(find.text('Neuer Sticker'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    for (final groesse in const <Size>[Size(800, 1280), Size(600, 960)]) {
      testWidgets(
        'Duell-Aufstieg bei ${groesse.width}×${groesse.height}: Urkunde-Karte, '
        'Keys, kein Überlauf, Touch-Ziele ≥ 72 dp',
        (tester) async {
          await pumpe(
            tester,
            groesse: groesse,
            daten: RundenEndeViewData.duell(
              ergebnis: duellErgebnis(),
              aufstieg: true,
              neueLiga: DuellLiga.bronze,
              urkundenIndex: 0,
            ),
          );
          expect(find.text('Aufstieg zur Bronze-Liga!'), findsOneWidget);
          expect(find.text('Neue Urkunde: Holz-Urkunde'), findsOneWidget);
          expect(key('duell-aufstieg'), findsOneWidget);
          expect(key('duell-urkunde'), findsOneWidget);
          expect(key('duell-urkunde-name'), findsOneWidget);
          final urkunde = tester.getRect(key('duell-urkunde'));
          expect(urkunde.bottom, lessThanOrEqualTo(groesse.height));
          expect(urkunde.top, greaterThanOrEqualTo(0));
          pruefeTouchZiele(tester, 'Aufstieg ${groesse.width}');
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Innenabstand der Karte (Entwurf 09: 40 oben/seitlich, 44 unten)', () {
    // Der Innenabstand wird genau einmal skaliert – BilderbuchKarte rechnet
    // ihn selbst mit dem Maßstab um, der Screen liefert die Entwurfsgröße
    // (Regression: die doppelte Skalierung lieferte bei 600×960 22,5 statt
    // 30 dp und 24,75 statt 33 dp).
    for (final groesse in const <Size>[Size(800, 1280), Size(600, 960)]) {
      final name = '${groesse.width.toInt()}×${groesse.height.toInt()}';
      testWidgets('bei $name dp: einmal skaliert, Karte schrumpft nicht',
          (tester) async {
        await pumpe(
          tester,
          groesse: groesse,
          daten: RundenEndeViewData.schatzsuche(
            ergebnis: schatzErgebnis(),
            stickerIndex: 0,
          ),
        );
        expect(tester.takeException(), isNull);

        final skala = BilderbuchSkala.fuer(groesse);
        // Wizzy und Karte teilen sich die FittedBox-Fläche: Wizzys Höhe zeigt
        // den Maßstab der Karte.
        final wizzy = tester.getRect(bild(BilderbuchAssets.wizzyJubel));
        final faktor = wizzy.height / (BilderbuchMasse.rundenEndeWizzyHoehe * skala);
        expect(faktor, closeTo(1, 0.001),
            reason: 'Auf der Zielgröße schrumpft die Karte nicht');

        final karte = tester.getRect(find.byType(BilderbuchKarte));
        final inhalt = tester.getRect(
          find
              .descendant(of: find.byType(BilderbuchKarte), matching: find.byType(Column))
              .first,
        );
        expect(inhalt.left - karte.left,
            closeTo(BilderbuchMasse.rundenEndePaddingHorizontal * skala, 0.01));
        expect(karte.right - inhalt.right,
            closeTo(BilderbuchMasse.rundenEndePaddingHorizontal * skala, 0.01));
        expect(inhalt.top - karte.top,
            closeTo(BilderbuchMasse.rundenEndePaddingOben * skala, 0.01));
        expect(karte.bottom - inhalt.bottom,
            closeTo(BilderbuchMasse.rundenEndePaddingUnten * skala, 0.01));
      });
    }
  });

  testWidgets('Mit animate fällt das Konfetti einmal ein und ruht dann',
      (tester) async {
    await pumpe(
      tester,
      groesse: const Size(800, 1280),
      daten: RundenEndeViewData.schatzsuche(
        ergebnis: schatzErgebnis(),
        stickerIndex: 0,
      ),
      animate: true,
    );
    KonfettiMalerei maler() => tester
        .widget<CustomPaint>(
          find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is KonfettiMalerei,
          ),
        )
        .painter! as KonfettiMalerei;
    expect(maler().fortschritt, lessThan(1), reason: 'Das Einfallen läuft');
    await tester.pump(BilderbuchMasse.feierKonfettiDauer);
    await tester.pump(const Duration(milliseconds: 100));
    expect(maler().fortschritt, 1, reason: 'Ruhestand = Entwurfs-Positionen');
    // Kein Loop: pumpAndSettle kommt zur Ruhe.
    await tester.pumpAndSettle();
    expect(maler().fortschritt, 1);
  });
}
