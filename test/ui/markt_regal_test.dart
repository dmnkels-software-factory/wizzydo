import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/markt/szenarien.dart';
import 'package:lernolino/mathe/generator.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/screens/market/waren_regal.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:material_ui/material_ui.dart';

/// Waren-Reihe des Mathe-Markts beim Kunden-Auftrag (Entwurf 06_mathe_markt):
/// Drei verschiedene Waren mit Preisschild – Apfel, Ball und Buch –, Wizzys
/// Satz nennt zwei davon und hebt genau diese hervor (Regression zur Abnahme
/// AP6-1c: vorher standen zweimal dieselbe Ware im Regal, „Ich nehme den
/// Apfel und den Apfel“).
void main() {
  /// Kundenauftrag der Klasse 1 mit festem Zufall (wie die Runde ihn stellt).
  MarktAuftrag kunde(int seed) => MarktSzenarien.auftragFuerIndex(
    index: 0,
    klasse: 1,
    generator: const MatheGenerator(),
    rng: math.Random(seed),
  );

  /// Pumpt die Waren-Reihe wie im Screen: volle Breite (die Reihe bringt
  /// ihren Rand von 60 × Faktor selbst mit), Bildhöhe 150 × Faktor.
  Future<void> pumpe(WidgetTester tester, MarktAuftrag auftrag, double faktor) async {
    tester.view.physicalSize = Size(800 * faktor, 1280 * faktor);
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
            child: Align(
              alignment: Alignment.topCenter,
              child: WarenRegal(auftrag: auftrag, bildHoehe: 150 * faktor),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  /// Asset-Pfad eines Bild-Widgets (Image.asset ggf. mit ResizeImage).
  String assetVon(Image image) {
    final provider = image.image;
    if (provider is AssetImage) return provider.assetName;
    if (provider is ResizeImage && provider.imageProvider is AssetImage) {
      return (provider.imageProvider as AssetImage).assetName;
    }
    return '';
  }

  /// (Key-Index, Grafik, Schild-Text) der Waren in Reihenfolge.
  List<(int, String, String)> waren(WidgetTester tester) {
    final liste = <(int, String, String)>[];
    for (final element in find.byWidgetPredicate((w) {
      final k = w.key;
      return k is ValueKey<String> && k.value.startsWith('markt-ware-');
    }).evaluate()) {
      final key = element.widget.key as ValueKey<String>;
      final index = int.parse(key.value.split('-')[2]);
      final bild = find.descendant(of: find.byKey(key), matching: find.byType(Image));
      final schild = find.descendant(of: find.byKey(key), matching: find.byType(PreisSchild));
      liste.add((
        index,
        assetVon(tester.widget<Image>(bild)),
        tester.widget<Text>(find.descendant(of: schild, matching: find.byType(Text))).data!,
      ));
    }
    liste.sort((a, b) => a.$1.compareTo(b.$1));
    return liste;
  }

  group('WarenRegal mit Kunden-Auftrag', () {
    for (final (name, faktor) in const [('800×1280', 1.0), ('600×960', 0.75)]) {
      testWidgets('drei verschiedene Waren mit Preisschild ($name)', (
        tester,
      ) async {
        final auftrag = kunde(42);
        await pumpe(tester, auftrag, faktor);
        final liste = waren(tester);
        expect(
          liste.map((w) => w.$2).toSet(),
          {BilderbuchAssets.apfel, BilderbuchAssets.ball, BilderbuchAssets.buch},
          reason: 'Apfel, Ball und Buch stehen im Regal (Entwurf 06) – $liste',
        );
        expect(liste.map((w) => w.$1), [0, 1, 2]);
        expect(liste[0].$3, '${auftrag.waren[0].preis} €');
        expect(liste[1].$3, '${auftrag.waren[1].preis} €');
        expect(liste[2].$3, '${auftrag.dekoWare!.preis} €');
        for (final (index, _, _) in liste) {
          expect(find.byKey(MarktKeys.ware(index, auftrag.regal[index].motiv)), findsOneWidget);
        }
        // Gleichmäßig verteilt (space-around, 60 außen): Jede Ware steht
        // mittig in ihrem Drittel der Reihe.
        final regal = tester.getRect(find.byType(WarenRegal));
        final innen = regal.width - 120 * faktor;
        for (final (index, _, _) in liste) {
          final r = tester.getRect(find.byKey(MarktKeys.ware(index, auftrag.regal[index].motiv)));
          final soll = regal.left + 60 * faktor + innen * (index + 0.5) / 3;
          expect(r.center.dx, closeTo(soll, 1), reason: 'Ware $index mittig in ihrem Platz');
        }
        expect(tester.takeException(), isNull, reason: 'Kein Layout-Überlauf');
      });
    }

    test('Wizzys Satz nennt zwei verschiedene Waren und hebt genau sie hervor', () {
      for (var seed = 0; seed < 12; seed++) {
        final auftrag = kunde(seed);
        final satz = MarktSatz.fuer(auftrag);
        final a = auftrag.waren[0];
        final b = auftrag.waren[1];
        expect(
          satz.text,
          'Ich nehme ${a.artikel} ${a.name} und ${b.artikel} ${b.name}. '
          'Wie viel kostet das?',
        );
        expect(a.motiv, isNot(b.motiv), reason: 'Seed $seed: zwei verschiedene Waren');
        expect(satz.akzente, [a.name, b.name]);
        expect(satz.akzente, isNot(contains(auftrag.dekoWare!.name)));
      }
    });

    test('Verkäufer: eine Ware, keine dritte im Regal', () {
      final auftrag = MarktSzenarien.auftragFuerIndex(
        index: 1,
        klasse: 1,
        generator: const MatheGenerator(),
        rng: math.Random(42),
      );
      expect(auftrag.art, MarktAuftragArt.verkaeufer);
      expect(auftrag.dekoWare, isNull);
      expect(auftrag.regal, auftrag.waren);
      expect(auftrag.regal, hasLength(1));
    });
  });
}
