import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/games/duell/liga_screen.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/duel/liga_badge.dart';
import 'package:lernolino/ui/screens/duel/liga_karte.dart';
import 'package:lernolino/ui/screens/duel/liga_keys.dart';
import 'package:lernolino/ui/screens/duel/sieg_kreise.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/widgets/wizzy_sprechblase.dart';
import 'package:material_ui/material_ui.dart';

/// Liga-Übersicht im Bilderbuch-Stil (AP8, Entwurf 08_ligen): Aufbau von
/// oben nach unten (Kopfleiste „Ligen“, Funki, vier Karten Gold → Holz,
/// Wizzys Sprechblase), Zustände der Karten über den Fortschritt aus
/// `lib/progress`, keine gemalten Grafiken, kein Überlauf und Touch-Ziele
/// ≥ 72 dp bei 800 × 1280 und 600 × 960.
void main() {
  const zielgroessen = <Size>[Size(800, 1280), Size(600, 960)];

  /// Stand wie im Entwurf 08_ligen: Silber-Liga mit zwei Siegen, Holz und
  /// Bronze geschafft.
  const entwurfsStand = ProgressState(
    duellSiege: 2,
    duellLiga: 2,
    duellUrkunden: 2,
  );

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

  Finder bild(String asset) => find.byWidgetPredicate(
    (w) => w is Image && assetVon(w) == asset,
  );

  Finder karte(int index) => find.byKey(LigaKeys.karte(index));

  Future<void> pumpe(
    WidgetTester tester, {
    required Size groesse,
    ProgressState? stand,
    VoidCallback? onSpielen,
  }) async {
    tester.view.physicalSize = groesse;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final controller = ProgressController(initialState: stand);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.bilderbuch,
        home: ProgressScope(
          controller: controller,
          child: LigaScreen(onSpielen: onSpielen),
        ),
      ),
    );
    await tester.pump();
    // Bilder dekodieren lassen: Image.asset dekodiert asynchron – in Tests
    // muss die Dekodierung per runAsync + precacheImage abgewartet werden.
    for (final element in find.byType(Image).evaluate().toList()) {
      final provider = (element.widget as Image).image;
      await tester.runAsync(
        () => precacheImage(provider, element, onError: (_, _) {}),
      );
    }
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Alle Touch-Ziele (`touch-<id>`-Keys) mit ihren Rechtecken.
  Map<String, Rect> touchZiele(WidgetTester tester) {
    final ziele = <String, Rect>{};
    for (final element in find.byWidgetPredicate(
      (w) => w.key is ValueKey<String> &&
          (w.key as ValueKey<String>).value.startsWith('touch-'),
    ).evaluate()) {
      final id = (element.widget.key as ValueKey<String>).value;
      ziele[id] = tester.getRect(find.byElementPredicate((e) => e == element));
    }
    return ziele;
  }

  group('LigaTexte', () {
    test('Wizzys Satz zählt die Siege bis zur Urkunde der aktuellen Liga', () {
      expect(
        LigaTexte.wizzyText(
          siegeBisAufstieg: 1,
          liga: DuellLiga.silber,
          alleUrkunden: false,
        ),
        'Noch 1 Sieg bis zur Silber-Urkunde!',
      );
      expect(
        LigaTexte.wizzyText(
          siegeBisAufstieg: 3,
          liga: DuellLiga.holz,
          alleUrkunden: false,
        ),
        'Noch 3 Siege bis zur Holz-Urkunde!',
      );
      expect(
        LigaTexte.wizzyText(
          siegeBisAufstieg: 0,
          liga: DuellLiga.gold,
          alleUrkunden: true,
        ),
        'Alle Urkunden geschafft – du bist Meister!',
      );
    });
  });

  for (final (name, groesse) in <(String, Size)>[
    ('800x1280', zielgroessen[0]),
    ('600x960', zielgroessen[1]),
  ]) {
    final skala = BilderbuchSkala.fuer(groesse);

    testWidgets('Aufbau 08_ligen bei $name', (tester) async {
      await pumpe(tester, groesse: groesse, stand: entwurfsStand);

      // Kopfleiste: Zurück-Knopf, Titel „Ligen“ in Weiß, Lautsprecher nur
      // mit AudioScope (hier ohne App-Wurzel: keiner).
      expect(find.byType(Kopfleiste), findsOneWidget);
      expect(find.byKey(LigaKeys.zurueck), findsOneWidget);
      final titel = tester.widget<Text>(find.text(LigaTexte.titel));
      expect(titel.style?.color, BilderbuchFarben.karte,
          reason: 'Titel weiß auf der Arena');
      expect(find.text('Ligen & Urkunden'), findsNothing);

      // Funki über den Karten: drache_freut, 220 hoch (skaliert), mittig.
      final funki = tester.getRect(bild(BilderbuchAssets.dracheFreut));
      expect(funki.height, closeTo(220 * skala, 0.5));
      expect(funki.center.dx, closeTo(groesse.width / 2, 1));
      expect(funki.top, closeTo(tester.getRect(find.byType(Kopfleiste)).bottom + 10 * skala, 0.5));

      // Vier Karten in der Reihenfolge Gold → Silber → Bronze → Holz, alle
      // im Bildschirm und unter Funki.
      final rechtecke = <int, Rect>{};
      for (var i = 0; i < 4; i++) {
        expect(karte(i), findsOneWidget, reason: 'Karte $i sichtbar');
        expect(karte(i).hitTestable(), findsOneWidget,
            reason: 'Karte $i liegt im Bildschirm');
        rechtecke[i] = tester.getRect(karte(i));
        expect(rechtecke[i]!.left, closeTo(40 * skala, 0.5));
        expect(rechtecke[i]!.right, closeTo(groesse.width - 40 * skala, 0.5));
        expect(rechtecke[i]!.top, greaterThanOrEqualTo(funki.bottom));
      }
      expect(rechtecke[3]!.top, lessThan(rechtecke[2]!.top), reason: 'Gold oben');
      expect(rechtecke[2]!.top, lessThan(rechtecke[1]!.top), reason: 'Silber darunter');
      expect(rechtecke[1]!.top, lessThan(rechtecke[0]!.top), reason: 'Holz unten');
      expect(rechtecke[3]!.bottom, lessThanOrEqualTo(rechtecke[2]!.top));
      expect(rechtecke[2]!.bottom, lessThanOrEqualTo(rechtecke[1]!.top));
      expect(rechtecke[1]!.bottom, lessThanOrEqualTo(rechtecke[0]!.top));

      // Jede Karte zeigt ihre Medaille aus assets/ui/ (nichts gemalt).
      for (var i = 0; i < 4; i++) {
        final liga = DuellLiga.fuerIndex(i);
        expect(
          find.descendant(of: karte(i), matching: bild(LigaBadge.medaille(liga))),
          findsOneWidget,
          reason: 'Karte ${liga.anzeigeName} zeigt ${LigaBadge.medaille(liga)}',
        );
        expect(
          find.descendant(of: karte(i), matching: find.text(liga.anzeigeName)),
          findsOneWidget,
        );
      }
      for (var i = 0; i < 4; i++) {
        expect(find.descendant(of: karte(i), matching: find.byType(CustomPaint)),
            findsNothing,
            reason: 'Karte $i: keine gemalten Grafiken (CustomPaint)');
      }

      // Silber ist aktuell: Gelb-Ring, Sieg-Kreise mit zwei Siegen, „Spielen“.
      // Die Karten-Fläche ist der Container mit dem Kartenschatten.
      final container = find.descendant(
        of: karte(2),
        matching: find.byType(Container),
      );
      final flaechen = tester
          .widgetList<Container>(container)
          .where((c) =>
              c.decoration is BoxDecoration &&
              ((c.decoration as BoxDecoration).boxShadow ?? const <BoxShadow>[]).any((s) => s.color == BilderbuchFarben.gelb))
          .toList();
      expect(flaechen, hasLength(1));
      final farben = (flaechen.single.decoration as BoxDecoration).boxShadow!.map((s) => s.color).toList();
      expect(farben, contains(BilderbuchFarben.gelb), reason: 'Gelb-Ring');
      expect(farben, contains(BilderbuchFarben.gelbDunkel), reason: 'Gelb-Dunkel-Unterrand');
      // Der Ring liegt zuoberst (zuletzt gemalt), Gelb-Dunkel darunter.
      expect(farben.last, BilderbuchFarben.gelb);
      expect(farben[farben.length - 2], BilderbuchFarben.gelbDunkel);
      expect(
        find.descendant(of: karte(2), matching: find.byType(SiegKreise)),
        findsOneWidget,
      );
      final kreise = tester.widget<SiegKreise>(
        find.descendant(of: karte(2), matching: find.byType(SiegKreise)),
      );
      expect(kreise.siege, 2);
      expect(kreise.von, DuellLiga.siegeBisAufstieg);
      expect(
        find.descendant(of: karte(2), matching: find.text(LigaTexte.siege)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: karte(2), matching: find.text(LigaTexte.spielen)),
        findsOneWidget,
      );
      expect(find.byKey(LigaKeys.spielen), findsOneWidget);
      expect(tester.widget<Text>(find.text('Silber-Liga')).style?.fontSize,
          closeTo(38 * skala, 0.01), reason: 'Name der aktuellen Liga Fredoka 38');
      expect(tester.widget<Text>(find.text('Gold-Liga')).style?.fontSize,
          closeTo(32 * skala, 0.01), reason: 'Name der übrigen Ligen Fredoka 32');

      // Medaille der aktuellen Liga 110 breit, der anderen 90.
      expect(
        tester.getSize(find.descendant(
          of: karte(2),
          matching: bild(BilderbuchAssets.ligaSilber),
        )).width,
        closeTo(110 * skala, 0.5),
      );
      expect(
        tester.getSize(find.descendant(
          of: karte(1),
          matching: bild(BilderbuchAssets.ligaBronze),
        )).width,
        closeTo(90 * skala, 0.5),
      );

      // Bronze und Holz geschafft, Gold gesperrt (grau, 60 % Deckkraft).
      expect(find.descendant(of: karte(1), matching: find.text(LigaTexte.geschafft)), findsOneWidget);
      expect(find.descendant(of: karte(0), matching: find.text(LigaTexte.geschafft)), findsOneWidget);
      expect(find.text(LigaTexte.geschafft), findsNWidgets(2));
      expect(find.text(LigaTexte.gesperrt), findsOneWidget);
      expect(find.descendant(of: karte(3), matching: find.byType(Opacity)), findsOneWidget);
      expect(
        tester.widget<Opacity>(find.descendant(of: karte(3), matching: find.byType(Opacity))).opacity,
        BilderbuchMasse.ligenGesperrtDeckkraft,
      );
      expect(find.descendant(of: karte(3), matching: find.byType(ColorFiltered)), findsOneWidget);
      expect(find.descendant(of: karte(2), matching: find.byType(Opacity)), findsNothing);
      expect(find.descendant(of: karte(1), matching: find.byType(ColorFiltered)), findsNothing);
      expect(
        find.descendant(of: karte(3), matching: find.text(LigaTexte.gesperrt)),
        findsOneWidget,
      );

      // Wizzys Sprechblase unten mit dem Satz zum Entwurfsstand.
      expect(find.byType(WizzySprechblase), findsOneWidget);
      expect(find.byKey(LigaKeys.sprechblase), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(WizzySprechblase),
          matching: find.text('Noch 1 Sieg bis zur Silber-Urkunde!'),
        ),
        findsOneWidget,
      );
      final blase = tester.getRect(find.byKey(LigaKeys.sprechblase));
      expect(blase.bottom, lessThanOrEqualTo(groesse.height - 50 * skala + 0.5));
      expect(blase.top, greaterThanOrEqualTo(rechtecke[0]!.bottom), reason: 'Blase unter der letzten Karte');
      expect(find.descendant(of: find.byType(WizzySprechblase), matching: bild(BilderbuchAssets.wizzy)), findsOneWidget);

      // Kein Überlauf: Flutter meldet Layout-Überläufe als Test-Ausnahme.
      expect(tester.takeException(), isNull);
    });

    testWidgets('Touch-Ziele ≥ 72 dp bei $name', (tester) async {
      await pumpe(tester, groesse: groesse, stand: entwurfsStand);
      final ziele = touchZiele(tester);
      expect(ziele.keys, containsAll(<String>['touch-zurueck', 'touch-liga-spielen', 'touch-sprechblase']));
      for (final eintrag in ziele.entries) {
        expect(eintrag.value.height, greaterThanOrEqualTo(BilderbuchMasse.touchMin),
            reason: '${eintrag.key} ist ${eintrag.value.height} hoch');
        expect(eintrag.value.width, greaterThanOrEqualTo(BilderbuchMasse.touchMin),
            reason: '${eintrag.key} ist ${eintrag.value.width} breit');
        expect(eintrag.value.left, greaterThanOrEqualTo(0), reason: eintrag.key);
        expect(eintrag.value.top, greaterThanOrEqualTo(0), reason: eintrag.key);
        expect(eintrag.value.right, lessThanOrEqualTo(groesse.width), reason: eintrag.key);
        expect(eintrag.value.bottom, lessThanOrEqualTo(groesse.height), reason: eintrag.key);
      }
      // Die tatsächlich tappbare Fläche des Knopfs „Spielen“ füllt das Ziel.
      final spielen = find.byKey(LigaKeys.spielen);
      final ink = tester.getRect(find.descendant(of: spielen, matching: find.byType(InkWell)));
      expect(ink.height, greaterThanOrEqualTo(BilderbuchMasse.touchMin));
      expect(ink.width, greaterThanOrEqualTo(BilderbuchMasse.touchMin));
      expect(tester.takeException(), isNull);
    });

    testWidgets('„Spielen“ und Zurück bei $name', (tester) async {
      var gespielt = 0;
      await pumpe(tester, groesse: groesse, stand: entwurfsStand, onSpielen: () => gespielt++);
      await tester.tap(find.byKey(LigaKeys.spielen));
      await tester.pump(const Duration(milliseconds: 300));
      expect(gespielt, 1, reason: 'Spielen ruft die Aktion des Aufrufers (zurück ins Duell)');
      expect(find.byType(LigaScreen), findsOneWidget);
    });

    testWidgets(
        'Kopfleiste in Entwurfshöhe, Startzustand: Gelb-Ring der Holz-Liga bleibt frei bei $name',
        (tester) async {
      // Startzustand (Holz-Liga aktuell): Der Ring liegt auf der letzten
      // Karte direkt über Wizzy – im Entwurf mit 20 px freiem Abstand.
      await pumpe(tester, groesse: groesse);

      // Die Leiste belegt nur die Entwurfshöhe (28 + 72 im Maßstab) ...
      final kopf = tester.getRect(find.byType(Kopfleiste));
      expect(kopf.height,
          closeTo((BilderbuchMasse.kopfPadding + BilderbuchMasse.rund) * skala, 0.5),
          reason: 'Kopfleiste 28 + 72 im Maßstab hoch');
      // ... ihre Knöpfe behalten 72 dp (Touch-Ziel nie kleiner) ...
      final zurueck = tester.getRect(find.byKey(touchKey('zurueck')));
      expect(zurueck.top, closeTo(28 * skala, 0.5));
      expect(zurueck.left, closeTo(28 * skala, 0.5));
      expect(zurueck.size, const Size(72, 72));
      // ... und reichen bei Maßstab < 1 unter die Leiste (18 dp bei 0,75).
      expect(zurueck.bottom, closeTo(28 * skala + 72, 0.5));
      expect(zurueck.bottom - kopf.bottom, closeTo(72 * (1 - skala), 0.5));
      // Der Titel hängt mittig an den Knöpfen, nicht an der Leiste.
      expect(tester.getRect(find.text(LigaTexte.titel)).center.dy,
          closeTo(zurueck.center.dy, 0.5));
      // Funki 10 unter der Leiste, mittig – die Knöpfe am Rand überlappen ihn nicht.
      final funki = tester.getRect(bild(BilderbuchAssets.dracheFreut));
      expect(funki.top, closeTo(kopf.bottom + 10 * skala, 0.5));
      expect(funki.left, greaterThanOrEqualTo(zurueck.right),
          reason: 'Funki rechts vom Zurück-Knopf');
      expect(funki.bottom, closeTo(funki.top + 220 * skala, 0.5));

      // Der Gelb-Ring der Holz-Karte (6 Gelb + 6 Gelb-Dunkel) bleibt frei:
      // Wizzys Zeile beginnt erst mit dem Abstand des Entwurfs (20 px) darunter,
      // die Sprechblase (72 dp hoch) überdeckt ihn nicht.
      final ringUnten = tester.getRect(karte(0)).bottom + 12 * skala;
      final wizzy = tester.getRect(find.descendant(
        of: find.byType(WizzySprechblase),
        matching: bild(BilderbuchAssets.wizzy),
      ));
      final blase = tester.getRect(find.byKey(LigaKeys.sprechblase));
      expect(wizzy.top - ringUnten, greaterThanOrEqualTo(20 * skala - 1),
          reason: 'Wizzys Hut 20 px (skaliert) unter dem Ring: ${wizzy.top - ringUnten}');
      expect(blase.top, greaterThanOrEqualTo(ringUnten),
          reason: 'Sprechblase überdeckt den Ring nicht: Blase ab ${blase.top}, Ring bis $ringUnten');
      expect(find.descendant(of: karte(0), matching: find.text(LigaTexte.spielen)),
          findsOneWidget, reason: 'Holz-Liga ist aktuell');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      '600x960: Der Teil des Zurück-Knopfs unter der Kopfleiste ist antippbar',
      (tester) async {
    // Die 72-dp-Knöpfe ragen bei Maßstab 0,75 18 dp unter die Leiste; ein
    // Treffer dort muss trotzdem ankommen (RenderBox.hitTest antwortet
    // außerhalb der eigenen Box sonst mit falsch).
    tester.view.physicalSize = zielgroessen[1];
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.bilderbuch,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              key: const ValueKey<String>('oeffnen'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const LigaScreen()),
              ),
              child: const Text('öffnen'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey<String>('oeffnen')));
    await tester.pumpAndSettle();
    expect(find.byType(LigaScreen), findsOneWidget);

    final kopf = tester.getRect(find.byType(Kopfleiste));
    final zurueck = tester.getRect(find.byKey(touchKey('zurueck')));
    expect(zurueck.bottom - kopf.bottom, closeTo(18, 0.5),
        reason: 'Knopf ragt 18 dp unter die Leiste');
    // Tipp 3 dp über der Unterkante des Knopfs – 15 dp unter der Leiste.
    await tester.tapAt(Offset(zurueck.center.dx, zurueck.bottom - 3));
    await tester.pumpAndSettle();
    expect(find.byType(LigaScreen), findsNothing,
        reason: 'Zurück wirkt auch im überhängenden Teil des Knopfs');
    expect(find.byKey(const ValueKey<String>('oeffnen')), findsOneWidget);
  });

  testWidgets('Startzustand: Holz ist aktuell, drei Ligen gesperrt', (tester) async {
    await pumpe(tester, groesse: zielgroessen[0]);
    expect(find.text(LigaTexte.gesperrt), findsNWidgets(3));
    expect(find.text(LigaTexte.geschafft), findsNothing);
    expect(find.text('Noch 3 Siege bis zur Holz-Urkunde!'), findsOneWidget);
    expect(find.descendant(of: karte(0), matching: find.text(LigaTexte.spielen)), findsOneWidget);
    expect(find.descendant(of: karte(3), matching: find.text(LigaTexte.spielen)), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Gold mit allen Urkunden: Gold bleibt aktuell, Wizzy feiert', (tester) async {
    await pumpe(
      tester,
      groesse: zielgroessen[0],
      stand: const ProgressState(duellSiege: 0, duellLiga: 3, duellUrkunden: 4),
    );
    expect(find.text(LigaTexte.geschafft), findsNWidgets(3));
    expect(find.text(LigaTexte.gesperrt), findsNothing);
    expect(find.descendant(of: karte(3), matching: find.text(LigaTexte.spielen)), findsOneWidget);
    expect(find.text('Alle Urkunden geschafft – du bist Meister!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Liga-Karte ohne Zustand-Aktion: „Spielen“ ohne Aktion ist kein Crash', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.bilderbuch,
        home: Scaffold(
          body: Center(
            child: LigaKarte(
              liga: DuellLiga.holz,
              zustand: LigaKarteZustand.aktuell,
              siege: 1,
              spielenKey: LigaKeys.spielen,
            ),
          ),
        ),
      ),
    );
    expect(find.text(LigaTexte.spielen), findsOneWidget);
    await tester.tap(find.byKey(LigaKeys.spielen));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Zurück-Knopf schließt die Übersicht: zurück zur Seite darunter', (tester) async {
    tester.view.physicalSize = zielgroessen[0];
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.bilderbuch,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              key: const ValueKey<String>('oeffnen'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const LigaScreen()),
              ),
              child: const Text('öffnen'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey<String>('oeffnen')));
    await tester.pumpAndSettle();
    expect(find.byType(LigaScreen), findsOneWidget);
    expect(find.text(LigaTexte.titel), findsOneWidget);

    await tester.tap(find.byKey(LigaKeys.zurueck));
    await tester.pumpAndSettle();
    expect(find.byType(LigaScreen), findsNothing);
    expect(find.byKey(const ValueKey<String>('oeffnen')), findsOneWidget);
  });
}
