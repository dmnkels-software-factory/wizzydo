import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/ui/widgets/bonbon_knopf.dart';
import 'package:lernolino/ui/widgets/fortschritts_balken.dart';
import 'package:lernolino/ui/widgets/hintergrund.dart';
import 'package:lernolino/ui/widgets/karte.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/widgets/spruch_band.dart';
import 'package:lernolino/ui/widgets/sterne_reihe.dart';
import 'package:lernolino/ui/widgets/untere_navigation.dart';
import 'package:lernolino/ui/widgets/wizzy_sprechblase.dart';
import 'package:material_ui/material_ui.dart';

void _nichts() {}

/// Asset-Pfad eines [Image]: `Image.asset` mit `cacheWidth` verpackt den
/// Provider in ein `ResizeImage`, daher der Blick hinein.
String assetVon(Image image) {
  final provider = image.image;
  if (provider is AssetImage) return provider.assetName;
  if (provider is ResizeImage) {
    return (provider.imageProvider as AssetImage).assetName;
  }
  return provider.toString();
}

/// Finder für ein [Image] mit diesem Asset.
Finder findeBild(String asset) => find.byWidgetPredicate(
  (w) => w is Image && assetVon(w) == asset,
);

/// Bausteine des Bilderbuch-Stils (AP1, Entwurf Abschnitt 2): Aufbau, Maße
/// und Touch-Ziele (≥ 72 dp), keys mit dem Präfix `touch-`, Rückrufe.
void main() {
  Future<void> pumpe(
    WidgetTester tester,
    Widget kind, {
    Size groesse = const Size(800, 1280),
    double faktor = 1,
  }) async {
    tester.view.physicalSize = groesse;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.bilderbuch,
        home: Scaffold(
          body: BilderbuchSkala(
            faktor: faktor,
            child: Center(child: kind),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  /// Prüft, dass das Touch-Ziel mit [id] (Key `touch-<id>`) mindestens
  /// 72 × 72 dp groß ist.
  void erwarteTouchZiel(WidgetTester tester, String id) {
    final groesse = tester.getSize(find.byKey(touchKey(id)));
    expect(
      groesse.height,
      greaterThanOrEqualTo(BilderbuchMasse.touchMin),
      reason: 'touch-$id ist zu klein (Höhe ${groesse.height}).',
    );
    expect(
      groesse.width,
      greaterThanOrEqualTo(BilderbuchMasse.touchMin),
      reason: 'touch-$id ist zu schmal (Breite ${groesse.width}).',
    );
  }

  group('BilderbuchSkala', () {
    test('Entwurfsgröße 800×1280 ist Faktor 1', () {
      expect(BilderbuchSkala.fuer(const Size(800, 1280)), 1.0);
    });

    test('Fire HD 10 (600×960) skaliert auf 0,75', () {
      expect(BilderbuchSkala.fuer(const Size(600, 960)), closeTo(0.75, 1e-9));
    });

    test('sehr kleine und große Flächen sind geklemmt', () {
      expect(BilderbuchSkala.fuer(const Size(320, 480)), 0.5);
      expect(BilderbuchSkala.fuer(const Size(2000, 3200)), 1.25);
    });

    testWidgets('ohne Skala im Baum gilt Faktor 1', (tester) async {
      late double faktor;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              faktor = BilderbuchSkala.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(faktor, 1.0);
    });
  });

  group('BonbonKnopf', () {
    testWidgets('Hauptaktion: 96 hoch, mint, Fredoka 700, Key touch-weiter',
        (tester) async {
      var getippt = 0;
      await pumpe(
        tester,
        BonbonKnopf(id: 'weiter', label: 'Weiter', onTap: () => getippt++),
      );
      erwarteTouchZiel(tester, 'weiter');
      expect(tester.getSize(find.byKey(touchKey('weiter'))).height, 96);
      final deko = tester
          .widget<Container>(find.byKey(touchKey('weiter')))
          .decoration! as BoxDecoration;
      expect(deko.color, BilderbuchFarben.mint);
      expect(deko.boxShadow!.first.color, BilderbuchFarben.mintDunkel);
      expect(deko.boxShadow!.first.offset, const Offset(0, 8));
      expect(deko.borderRadius, BorderRadius.circular(48));
      final text = tester.widget<Text>(find.text('Weiter'));
      expect(text.style!.fontFamily, 'Fredoka');
      expect(text.style!.fontWeight, FontWeight.w700);
      expect(text.style!.fontSize, 34);
      await tester.tap(find.byKey(touchKey('weiter')));
      expect(getippt, 1);
    });

    testWidgets('Varianten färben Fläche, Unterrand und Text', (tester) async {
      await pumpe(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BonbonKnopf(id: 'a', label: 'Lila', farbe: BonbonFarbe.lila, onTap: () {}),
            BonbonKnopf(id: 'b', label: 'Gelb', farbe: BonbonFarbe.gelb, onTap: () {}),
            BonbonKnopf(id: 'c', label: 'Weiß', farbe: BonbonFarbe.weiss, onTap: () {}),
          ],
        ),
      );
      BoxDecoration deko(String id) => tester
          .widget<Container>(find.byKey(touchKey(id)))
          .decoration! as BoxDecoration;
      expect(deko('a').color, BilderbuchFarben.lila);
      expect(deko('a').boxShadow!.first.color, BilderbuchFarben.lilaDunkel);
      expect(deko('b').color, BilderbuchFarben.gelb);
      expect(deko('b').boxShadow!.first.color, BilderbuchFarben.gelbDunkel);
      expect(deko('c').color, BilderbuchFarben.karte);
      expect(deko('c').boxShadow!.first.color, BilderbuchFarben.zaehlerRand);
      expect(
        tester.widget<Text>(find.text('Gelb')).style!.color,
        BilderbuchFarben.gelbText,
      );
      expect(
        tester.widget<Text>(find.text('Weiß')).style!.color,
        BilderbuchFarben.lilaDunkel,
      );
    });

    testWidgets('mit Symbol; kleiner Bildschirm bleibt ≥ 72 dp', (tester) async {
      await pumpe(
        tester,
        BonbonKnopf(id: 'ok', label: 'OK', icon: Icons.check, onTap: () {}),
        groesse: const Size(600, 960),
        faktor: 0.75,
      );
      expect(find.byIcon(Icons.check), findsOneWidget);
      erwarteTouchZiel(tester, 'ok');
      expect(tester.getSize(find.byKey(touchKey('ok'))).height, 72);
    });

    testWidgets('Symbol hinter dem Text (Entwurf 03: „Weiter →“)', (tester) async {
      await pumpe(
        tester,
        BonbonKnopf(
          id: 'weiter',
          label: 'Weiter',
          iconHinten: Icons.arrow_forward,
          onTap: _nichts,
        ),
      );
      expect(find.text('Weiter'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward), findsOneWidget);
      // Der Pfeil steht rechts vom Text, nicht davor.
      expect(
        tester.getCenter(find.byIcon(Icons.arrow_forward)).dx,
        greaterThan(tester.getCenter(find.text('Weiter')).dx),
      );
      // 38 dp groß wie das führende Symbol, in der Textfarbe des Knopfs.
      final icon = tester.widget<Icon>(find.byIcon(Icons.arrow_forward));
      expect(icon.size, BilderbuchMasse.knopfIcon);
      expect(icon.color, BilderbuchFarben.karte);
      erwarteTouchZiel(tester, 'weiter');
      expect(tester.takeException(), isNull);
    });

    testWidgets('Symbol vor und hinter dem Text: Reihenfolge Symbol, Text, Symbol',
        (tester) async {
      await pumpe(
        tester,
        BonbonKnopf(
          id: 'beide',
          label: 'Los',
          icon: Icons.check,
          iconHinten: Icons.arrow_forward,
          onTap: _nichts,
        ),
      );
      final check = tester.getCenter(find.byIcon(Icons.check)).dx;
      final text = tester.getCenter(find.text('Los')).dx;
      final pfeil = tester.getCenter(find.byIcon(Icons.arrow_forward)).dx;
      expect(check, lessThan(text));
      expect(text, lessThan(pfeil));
    });

    testWidgets('nur Symbol hinter dem Text (ohne Label)', (tester) async {
      await pumpe(
        tester,
        BonbonKnopf(id: 'pfeil', iconHinten: Icons.arrow_forward, onTap: _nichts),
      );
      expect(find.byIcon(Icons.arrow_forward), findsOneWidget);
      erwarteTouchZiel(tester, 'pfeil');
    });
  });

  group('Fortschritts-Balken', () {
    /// Die sichtbare Füllung: DecoratedBox mit dem Gelb-Verlauf (die Fläche
    /// des Balkens ist ein Container, also ebenfalls ein DecoratedBox – ohne
    /// Verlauf).
    Finder fuellung() => find.byWidgetPredicate((w) {
          if (w is! DecoratedBox) return false;
          final d = w.decoration;
          return d is BoxDecoration && d.gradient != null;
        });

    Future<void> pumpeBalken(WidgetTester tester, double wert) => pumpe(
          tester,
          SizedBox(
            width: 300,
            height: BilderbuchMasse.balkenHoehe,
            child: FortschrittsBalken(wert: wert),
          ),
        );

    testWidgets('Füllung ist sichtbar: volle Balkenhöhe, Breite = wert',
        (tester) async {
      for (final (wert, breite) in const <(double, double)>[
        (2 / 3, 200),
        (1, 300),
        (1 / 3, 100),
      ]) {
        await pumpeBalken(tester, wert);
        expect(fuellung(), findsOneWidget, reason: 'Füllung bei $wert');
        final size = tester.getSize(fuellung());
        expect(size.height, BilderbuchMasse.balkenHoehe,
            reason: 'Füllung bei $wert füllt die Höhe (nicht 0)');
        expect(size.width, closeTo(breite, 0.5),
            reason: 'Füllung bei $wert ist zu $wert der Breite');
        // Die Füllung beginnt links.
        expect(
          tester.getTopLeft(fuellung()).dx,
          tester.getTopLeft(find.byType(FortschrittsBalken)).dx,
        );
      }
    });

    testWidgets('Bei 0 ist die Füllung breitenlos (nichts gefüllt)',
        (tester) async {
      await pumpeBalken(tester, 0);
      expect(fuellung(), findsOneWidget);
      expect(tester.getSize(fuellung()).width, 0);
      expect(tester.getSize(fuellung()).height, BilderbuchMasse.balkenHoehe);
    });

    testWidgets('Farben aus den Tokens: Gelb-Verlauf auf der Fläche',
        (tester) async {
      await pumpeBalken(tester, 1);
      final deko =
          tester.widget<DecoratedBox>(fuellung()).decoration as BoxDecoration;
      final verlauf = deko.gradient as LinearGradient;
      expect(verlauf.colors, const [
        BilderbuchFarben.balkenVon,
        BilderbuchFarben.balkenBis,
      ]);
      // Fläche (Container-Dekoration des Balkens) trägt die Flächenfarbe.
      final flaeche = tester
          .widget<Container>(find.descendant(
            of: find.byType(FortschrittsBalken),
            matching: find.byType(Container),
          ))
          .decoration! as BoxDecoration;
      expect(flaeche.color, BilderbuchFarben.balkenHintergrund);
      expect(
        tester.widget<FortschrittsBalken>(find.byType(FortschrittsBalken))
            .flaeche,
        BilderbuchFarben.balkenHintergrund,
      );
    });

    testWidgets('Puzzle-Fortschritts-Karte: Lila-Hell als Fläche, Füllung T/3',
        (tester) async {
      await pumpe(
        tester,
        const SizedBox(
          width: 300,
          child: FortschrittsBalken(
            wert: 2 / 3,
            flaeche: BilderbuchFarben.fortschrittsBalken,
          ),
        ),
      );
      final flaeche = tester
          .widget<Container>(find.descendant(
            of: find.byType(FortschrittsBalken),
            matching: find.byType(Container),
          ))
          .decoration! as BoxDecoration;
      expect(flaeche.color, BilderbuchFarben.lilaHell);
      expect(tester.getSize(fuellung()).width, closeTo(200, 0.5));
    });
  });

  group('Karte, Pille, runder Knopf', () {
    testWidgets('Karte: weiß, Radius 32, Unterrand kartenRand', (tester) async {
      await pumpe(tester, const BilderbuchKarte(child: Text('Inhalt')));
      final deko = tester.widget<Container>(
        find.ancestor(of: find.text('Inhalt'), matching: find.byType(Container)).first,
      ).decoration! as BoxDecoration;
      expect(deko.color, BilderbuchFarben.karte);
      expect(deko.borderRadius, BorderRadius.circular(32));
      expect(deko.boxShadow!.first.color, BilderbuchFarben.kartenRand);
      expect(deko.boxShadow!.first.offset, const Offset(0, 6));
    });

    testWidgets('Große Karte nutzt Radius 40', (tester) async {
      await pumpe(tester, const BilderbuchKarte(gross: true, child: Text('x')));
      final deko = tester.widget<Container>(
        find.ancestor(of: find.text('x'), matching: find.byType(Container)).first,
      ).decoration! as BoxDecoration;
      expect(deko.borderRadius, BorderRadius.circular(40));
    });

    testWidgets('Zähler-Pille: 60 hoch, Bild + Zahl, Fredoka 600/28',
        (tester) async {
      await pumpe(
        tester,
        const ZaehlerPille(bild: BilderbuchAssets.stern, text: '24'),
      );
      final pille = find.ancestor(
        of: find.text('24'),
        matching: find.byType(Container),
      ).first;
      expect(tester.getSize(pille).height, 60);
      expect(findeBild(BilderbuchAssets.stern), findsOneWidget);
      final text = tester.widget<Text>(find.text('24'));
      expect(text.style!.fontFamily, 'Fredoka');
      expect(text.style!.fontWeight, FontWeight.w600);
      expect(text.style!.fontSize, 28);
    });

    testWidgets('Runder Knopf: 72 × 72, Key touch-zurueck, Tippen meldet',
        (tester) async {
      var getippt = 0;
      await pumpe(
        tester,
        RunderKnopf(id: 'zurueck', icon: Icons.chevron_left, onTap: () => getippt++),
        groesse: const Size(600, 960),
        faktor: 0.75,
      );
      expect(tester.getSize(find.byKey(touchKey('zurueck'))), const Size(72, 72));
      await tester.tap(find.byKey(touchKey('zurueck')));
      expect(getippt, 1);
    });
  });

  group('Kopfleiste', () {
    testWidgets('Screen-Variante: Zurück, Titel, Stern, Münze, Lautsprecher',
        (tester) async {
      var zurueck = 0, ton = 0;
      await pumpe(
        tester,
        Kopfleiste(
          titel: 'Schatzsuche',
          onZurueck: () => zurueck++,
          sterne: 12,
          muenzen: 7,
          onTon: () => ton++,
        ),
      );
      expect(find.text('Schatzsuche'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_left), findsOneWidget);
      expect(find.byIcon(Icons.volume_up), findsOneWidget);
      for (final id in const <String>['zurueck', 'ton']) {
        erwarteTouchZiel(tester, id);
      }
      await tester.tap(find.byKey(touchKey('zurueck')));
      await tester.tap(find.byKey(touchKey('ton')));
      expect(zurueck, 1);
      expect(ton, 1);
      expect(
        tester.widget<Text>(find.text('Schatzsuche')).style!.fontSize,
        40,
      );
    });

    testWidgets('Home-Variante: Stufen-Pille statt Zurück, Ton aus', (tester) async {
      await pumpe(
        tester,
        const Kopfleiste(stufe: 3, sterne: 0, muenzen: 20, onTon: _nichts, tonAn: false),
      );
      expect(find.text('Stufe 3'), findsOneWidget);
      expect(find.byKey(touchKey('zurueck')), findsNothing);
      expect(find.byIcon(Icons.volume_off), findsOneWidget);
    });

    testWidgets('Zähler null blendet Pillen aus', (tester) async {
      await pumpe(tester, const Kopfleiste(onZurueck: null, stufe: 1));
      expect(find.byType(ZaehlerPille), findsOneWidget);
    });

    testWidgets(
        'kleiner Bildschirm (0,75): Standard-Leiste ist so hoch wie ihre 72-dp-Knöpfe',
        (tester) async {
      await pumpe(
        tester,
        const Kopfleiste(titel: 'Ligen', onZurueck: _nichts),
        groesse: const Size(600, 960),
        faktor: 0.75,
      );
      // 28 × 0,75 oben + 72 dp Knopf: Der Inhalt drückt die Leiste auf 93 dp.
      expect(tester.getSize(find.byType(Kopfleiste)).height, 93);
    });

    testWidgets(
        'entwurfsHoehe (0,75): Leiste belegt 28 + 72 im Maßstab, Knopf bleibt 72 und ist unter der Leiste antippbar',
        (tester) async {
      var zurueck = 0;
      await pumpe(
        tester,
        Kopfleiste(
          titel: 'Ligen',
          onZurueck: () => zurueck++,
          entwurfsHoehe: true,
        ),
        groesse: const Size(600, 960),
        faktor: 0.75,
      );
      // Die Leiste belegt die Entwurfshöhe (28 + 72) × 0,75 = 75 dp ...
      final leiste = tester.getRect(find.byType(Kopfleiste));
      expect(leiste.height, 75);
      // ... der Knopf behält 72 dp und ragt 18 dp unter die Leiste.
      final knopf = tester.getRect(find.byKey(touchKey('zurueck')));
      expect(knopf.left, leiste.left + 21);
      expect(knopf.top, leiste.top + 21);
      expect(knopf.size, const Size(72, 72));
      expect(knopf.bottom - leiste.bottom, 18);
      // Der Titel hängt mittig an den Knöpfen.
      expect(
        tester.getRect(find.text('Ligen')).center.dy,
        closeTo(knopf.center.dy, 0.5),
      );
      // Ein Tipp im überhängenden Teil (3 dp über der Knopf-Unterkante,
      // 15 dp unter der Leiste) kommt an.
      await tester.tapAt(Offset(knopf.center.dx, knopf.bottom - 3));
      expect(zurueck, 1);
      erwarteTouchZiel(tester, 'zurueck');
    });

    testWidgets('entwurfsHoehe bei Maßstab 1: Knöpfe ragen nicht heraus',
        (tester) async {
      var zurueck = 0;
      await pumpe(
        tester,
        Kopfleiste(
          titel: 'Ligen',
          onZurueck: () => zurueck++,
          unten: 10,
          entwurfsHoehe: true,
        ),
      );
      final leiste = tester.getRect(find.byType(Kopfleiste));
      expect(leiste.height, 28 + 72 + 10, reason: '28 + 72 + Abstand unten');
      final knopf = tester.getRect(find.byKey(touchKey('zurueck')));
      expect(knopf.bottom, lessThanOrEqualTo(leiste.bottom));
      await tester.tap(find.byKey(touchKey('zurueck')));
      expect(zurueck, 1);
    });
  });

  group('Wizzy-Sprechblase', () {
    testWidgets('Text, Wizzy, Lautsprecher-Kreis, Tippen meldet', (tester) async {
      var gesprochen = 0;
      await pumpe(
        tester,
        WizzySprechblase(text: 'Was spielen wir heute?', onSprechen: () => gesprochen++),
      );
      expect(find.text('Was spielen wir heute?'), findsOneWidget);
      expect(findeBild(BilderbuchAssets.wizzy), findsOneWidget);
      final text = tester.widget<Text>(find.text('Was spielen wir heute?'));
      expect(text.style!.fontFamily, 'Nunito');
      expect(text.style!.fontWeight, FontWeight.w800);
      erwarteTouchZiel(tester, 'sprechblase');
      await tester.tap(find.byKey(touchKey('sprechblase')));
      expect(gesprochen, 1);
    });

    testWidgets('kleiner Bildschirm: Blase bleibt mindestens 72 dp hoch',
        (tester) async {
      await pumpe(
        tester,
        const WizzySprechblase(text: 'Kurz'),
        groesse: const Size(600, 960),
        faktor: 0.75,
      );
      expect(
        tester.getSize(find.byKey(touchKey('sprechblase'))).height,
        greaterThanOrEqualTo(72),
      );
    });

    testWidgets('Jubel-Variante nutzt wizzy_jubel', (tester) async {
      await pumpe(tester, const WizzySprechblase(text: 'Juhu!', jubel: true));
      expect(findeBild(BilderbuchAssets.wizzyJubel), findsOneWidget);
    });
  });

  group('Spruch-Band', () {
    testWidgets('Aufgabe in Fredoka 700/76, 132 hoch, Rand 40', (tester) async {
      await pumpe(tester, const SpruchBand(text: '3 + 4 ='));
      final text = tester.widget<Text>(find.text('3 + 4 ='));
      expect(text.style!.fontFamily, 'Fredoka');
      expect(text.style!.fontSize, 76);
      final band = find.ancestor(of: find.text('3 + 4 ='), matching: find.byType(Container)).first;
      expect(tester.getSize(band).height, 132);
      expect(
        tester.widget<Container>(band).margin,
        const EdgeInsets.symmetric(horizontal: 40),
      );
      expect(
        find.descendant(
          of: find.byType(SpruchBand),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );
    });

    testWidgets('ohne Lücke zeigt kein Kästchen', (tester) async {
      await pumpe(tester, const SpruchBand(text: 'Super!', ohneLuecke: true));
      expect(
        find.descendant(
          of: find.byType(SpruchBand),
          matching: find.byType(CustomPaint),
        ),
        findsNothing,
      );
    });

    testWidgets('Lücke trägt die Lösung', (tester) async {
      await pumpe(tester, const SpruchBand(text: '3 + 4 =', lueckeText: '7'));
      expect(find.text('7'), findsOneWidget);
    });
  });

  group('Untere Navigation', () {
    testWidgets('zwei Reiter mit Keys, aktiver Lila, inaktiver Tinte-2',
        (tester) async {
      final gewaehlt = <BilderbuchReiter>[];
      await pumpe(
        tester,
        UntereNavigation(aktiv: BilderbuchReiter.spielen, onSelect: gewaehlt.add),
      );
      expect(find.text('Spielen'), findsOneWidget);
      expect(find.text('Stickerbuch'), findsOneWidget);
      erwarteTouchZiel(tester, 'nav-spielen');
      erwarteTouchZiel(tester, 'nav-buch');
      expect(tester.getSize(find.byKey(touchKey('nav-spielen'))).height, 104);

      BoxDecoration deko(String id) => tester
          .widget<Container>(find.byKey(touchKey(id)))
          .decoration! as BoxDecoration;
      expect(deko('nav-spielen').color, BilderbuchFarben.lila);
      expect(deko('nav-spielen').boxShadow!.first.color, BilderbuchFarben.lilaDunkel);
      expect(deko('nav-buch').color, Colors.transparent);
      expect(
        tester.widget<Text>(find.text('Spielen')).style!.color,
        BilderbuchFarben.karte,
      );
      expect(
        tester.widget<Text>(find.text('Stickerbuch')).style!.color,
        BilderbuchFarben.ink2,
      );

      await tester.tap(find.byKey(touchKey('nav-buch')));
      expect(gewaehlt, <BilderbuchReiter>[BilderbuchReiter.buch]);
    });

    testWidgets('kleiner Bildschirm: Reiter bleiben mindestens 72 dp hoch',
        (tester) async {
      await pumpe(
        tester,
        UntereNavigation(aktiv: BilderbuchReiter.buch, onSelect: (_) {}),
        groesse: const Size(600, 960),
        faktor: 0.75,
      );
      for (final id in const <String>['nav-spielen', 'nav-buch']) {
        expect(
          tester.getSize(find.byKey(touchKey(id))).height,
          greaterThanOrEqualTo(72),
        );
      }
    });
  });

  group('Sterne-Reihe und Hintergrund', () {
    test('Sterne je Fortschrittsdrittel (aufgerundet)', () {
      expect(SterneReihe.fuerFortschritt(0, 15), 0);
      expect(SterneReihe.fuerFortschritt(1, 15), 1);
      expect(SterneReihe.fuerFortschritt(7, 15), 2);
      expect(SterneReihe.fuerFortschritt(10, 15), 2);
      expect(SterneReihe.fuerFortschritt(11, 15), 3);
      expect(SterneReihe.fuerFortschritt(15, 15), 3);
      expect(SterneReihe.fuerFortschritt(2, 4), 2);
      expect(SterneReihe.fuerFortschritt(4, 4), 3);
      expect(SterneReihe.fuerFortschritt(3, 0), 0);
    });

    testWidgets('Reihe zeigt gefüllte und leere Sterne aus assets/ui',
        (tester) async {
      await pumpe(tester, const SterneReihe(anzahl: 2));
      final bilder = tester
          .widgetList<Image>(find.byType(Image))
          .map(assetVon)
          .toList();
      expect(bilder, <String>[
        BilderbuchAssets.stern,
        BilderbuchAssets.stern,
        BilderbuchAssets.sternLeer,
      ]);
      expect(tester.getSize(find.byType(SterneReihe)).height, 40);
    });

    testWidgets('Hintergrund: Bild cover, unten ausgerichtet, Inhalt darüber',
        (tester) async {
      const key = ValueKey<String>('inhalt');
      await pumpe(
        tester,
        const BilderbuchHintergrund(
          bild: BilderbuchAssets.bgWiese,
          child: SizedBox(key: key, width: 10, height: 10),
        ),
      );
      final bild = tester.widget<Image>(find.byType(Image));
      expect(assetVon(bild), BilderbuchAssets.bgWiese);
      expect(bild.fit, BoxFit.cover);
      expect(bild.alignment, Alignment.bottomCenter);
      expect(bild.filterQuality, FilterQuality.medium);
      expect(find.byKey(key), findsOneWidget);
    });
  });
}
