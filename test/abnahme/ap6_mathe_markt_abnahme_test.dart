import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/markt/stand_screen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/market/antwort_blase.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/screens/market/waren_regal.dart';
import 'package:lernolino/ui/widgets/karte.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/widgets/wizzy_sprechblase.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahme AP6 – Mathe-Markt im Bilderbuch-Stil (UI-Upgrade, PR #32).
/// Kriterien der Spezifikation:
///
/// 1. „Der Mathe-Markt öffnet sich gemäß Entwurf 06_mathe_markt mit Markise
///    und Waren mit Preisschild.“
/// 2. „Der Tisch zeigt die Summe und die Münzen/Scheine.“ (seit 26.12.2026
///    eigenes Spielgeld statt der Abbilder echter Euro-Münzen und -Scheine)
/// 3. „Golden-Test für 06_mathe_markt in 800×1280 und 600×960 ist grün,
///    kein Überlauf.“
/// 4. „Touch-Ziele sind mindestens 72 dp groß.“
///
/// Gespielt wie ein Kind es erlebt: App öffnen (echte App-Wurzel aus
/// `main.dart`), auf dem Home die Karte „Mathe-Markt“ antippen, Wizzys Satz
/// und die Preisschilder lesen, den Betrag selbst ausrechnen, mit zu wenig
/// Geld die Kasse drücken (freundlicher Hinweis in Orange, derselbe Auftrag),
/// „Zurück“ legt das Geld zurück, den richtigen Betrag aus Münzen und
/// Scheinen legen (die Summe auf dem Tisch wächst), „Bezahlen“ – die Kasse
/// klingelt, danach kommen Verkäufer-Auftrag (Wechselgeld) und Stapel-
/// Vergleich (Antwort-Blasen) –, die Runde zu Ende spielen und über „Fertig“
/// zum Home zurück. Alles auf beiden Zielgeräten (Fire HD 10 600×960 dp,
/// Lenovo M10 Plus 800×1280 dp) und mit geladenen Schriften Fredoka und
/// Nunito, damit Text und Ziffern lesbar sind.
///
/// Maßgeblich ist der Entwurf `docs/design/entwuerfe/06_mathe_markt.png`
/// (Quelle `docs/design/quellen/build.py`, Abschnitt „06 Mathe-Markt“, und
/// `screens.css`), Maße im 800×1280-Rahmen, skaliert mit dem Bilderbuch-
/// Maßstab (0,75 bei 600×960; Touch-Ziele nie unter 72 dp):
/// - Kopfleiste (`.top`, Außenabstand 28): runder weißer Zurück-Knopf 72
///   links (Chevron in Lila-Dunkel), runder weißer Lautsprecher 72 rechts;
///   kein Titel, keine Stern-/Münz-Pille.
/// - Markise `markise.png` 20 unter der Kopfleiste, volle Breite (800 × 56).
/// - Waren-Reihe (40 oben, 60 außen, gleichmäßig verteilt, unten bündig):
///   Ware 150 hoch (Grafik apfel/ball/buch aus assets/ui/) und 10 darunter
///   das Preisschild (weiß, Radius 16, Innenabstand 4/16, Fredoka 700/30
///   Tinte, „2 €“, Unterrand 4 in Sand #E9C58E).
/// - Holzbalken 6 unter der Reihe, 14 hoch, 40 außen, Radius 7, #C98B54.
/// - Wizzy-Sprechblase (Außenabstand 34): Wizzy 160 hoch, weiße Blase (Radius
///   28, Innenabstand 20/26, Nunito 800/26 Tinte, 51 über der Unterkante der
///   Zeile) mit Lautsprecher-Kreis 56 in Lila-Hell; Satz „Ich nehme den
///   **Ball** und das **Buch**. Wie viel kostet das?“, Waren in Lila-Dunkel.
/// - Tisch-Karte 24 darüber (34 außen, Radius 32, Innenabstand 22/26, Inhalt
///   mindestens 150 hoch, fast weiß #FFFDF8): links das Geld (Schein 190
///   breit, −4° gedreht; 2 € 88, 1 € 80 breit; Abstand 12), rechts
///   „Auf dem Tisch“ (Nunito 800/22 Tinte-2) und die Summe „13 €“ (Fredoka
///   700/76 Mint-Dunkel), 18 dazwischen.
/// - Geld-Schlitten: 40 über der ersten Reihe, 18 zwischen den Reihen, drei
///   Stücke je Reihe (1 €, 2 €, 5 € / 10 €, 20 €), Münze 100 (2 € 110), Schein
///   206 breit, Lücke 18 (Münzen) bzw. 24 (Scheine).
/// - Knöpfe 30 oben, 34 außen, 40 unten: „Zurück“ (weiß, Text Lila-Dunkel,
///   Bogen-Pfeil) und „Bezahlen“ (Mint, Haken) im Verhältnis 1 : 1,6, Lücke
///   20, 96 hoch, Radius 48, Fredoka 700/34, Unterrand 8 (#D9D2F5 bzw. Mint-
///   Dunkel).
/// - Spielgeld (Konvention „Geld“): 1 €/2 € als Münzen
///   (`muenze_e1/e2`), 5/10/20 € als Scheine (`schein_5/10/20`), Schatten
///   0 6 6 rgba(0,0,0,.25) – kein Zeichnen.
///
/// Sichtbarkeit wird am gerenderten Bild geprüft (Farbe am Bildschirmpunkt
/// aus der Wurzel-Ebene, Muster `captureImage`), nicht nur an Widget-
/// Eigenschaften: Ein Knopf ohne sichtbare Füllfarbe, eine Münze ohne Farbe
/// auf dem Bild widerspricht dem Entwurf.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final goldensAn = goldensAktiv();

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const kleinGeraet = Size(600, 960);
  const grossGeraet = Size(800, 1280);
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Startwert der Test-Seam `LernolinoApp(marktSeed:)` – die Aufträge der
  /// Markt-Runde (Waren, Preise, Schein, Stapel) stehen damit fest.
  const marktSeed = 42;

  /// Holzbalken unter der Waren-Reihe (Entwurf `#C98B54`).
  const balkenFarbe = Color(0xFFC98B54);

  /// Tisch-Karte (Entwurf `#FFFDF8`).
  const tischFarbe = Color(0xFFFFFDF8);

  /// Unterrand des weißen Knopfs (Entwurf `.btn.weiss` `#D9D2F5`).
  const knobWeissRand = Color(0xFFD9D2F5);

  /// Unterrand des Preisschilds (Entwurf `#E9C58E`).
  const schildRand = Color(0xFFE9C58E);

  /// Spielgeld-Grafiken je Nennwert (Konvention „Geld“, Schlitten des
  /// Entwurfs: 1 €, 2 € als Münzen, 5/10/20 € als Scheine).
  final euroAsset = <int, String>{
    1: BilderbuchAssets.muenzeE1,
    2: BilderbuchAssets.muenzeE2,
    5: BilderbuchAssets.schein5,
    10: BilderbuchAssets.schein10,
    20: BilderbuchAssets.schein20,
  };

  /// Dekodierte Geld-Grafiken (Asset → RGBA), je Test einmal dekodiert.
  final vorlagen = <String, Future<_Vorlage>>{};

  /// Mittlere Abweichung (Median über die Messpunkte, stärkster Kanal in
  /// 0..255), ab der eine Münze auf dem Bildschirm als „nicht ihre Grafik“
  /// gilt. Gerendert weicht das Bild nur durch Rasterung und Details von
  /// der PNG ab (gemessen ≤ 6 in Schlitten und Tisch, 600×960 und 800×1280);
  /// Holztisch oder Tisch-Karte an derselben Stelle um 40–130. Die Grenze
  /// liegt deutlich über dem gerenderten Bild und deutlich unter jedem
  /// Hintergrund.
  const muenzBildGrenze = 18.0;

  /// Waren des Entwurfs: Grafik aus assets/ui/ ↔ Name in Wizzys Satz.
  const warenNamen = <String, String>{
    BilderbuchAssets.apfel: 'Apfel',
    BilderbuchAssets.ball: 'Ball',
    BilderbuchAssets.buch: 'Buch',
  };

  /// Wizzys Sätze (Entwurf 06: Waren und Geldbeträge hervorgehoben).
  final kundenSatz = RegExp(
    r'^Ich nehme (\S+) (.+?) und (\S+) (.+?)\. Wie viel kostet das\?$',
  );
  final wechselSatz = RegExp(
    r'^Ich nehme (\S+) (.+?) und zahle mit (\d+) €\. Wie viel Wechselgeld bekomme ich\?$',
  );
  /// Schritt 2 des Stapel-Vergleichs (Issue #7): steht erst nach der Wahl
  /// des größeren Stapels.
  final vergleichSatz = RegExp(r'^Wie viele mehr\?$');
  /// Schritt 1 des Stapel-Vergleichs (Issue #7): nur die Stapel-Frage.
  final vergleichStapelwahlSatz = RegExp(
    r'^Welcher Stapel hat mehr Äpfel\?$',
  );
  final vielfachSatz = RegExp(
    r'^Ich nehme (\d+) (.+?) für je (\d+) €\. Wie viel kostet das\?$',
  );
  final teilSatz = RegExp(
    r'^(\d+) Äpfel gerecht auf (\d+) Tüten\. Wie viele in jede Tüte\?$',
  );

  final preisMuster = RegExp(r'^(\d+) €$');
  final zahlMuster = RegExp(r'^(\d+)$');
  final stueckMuster = RegExp(r'^markt-(muenze|schein)-(\d+)$');
  final wareKeyMuster = RegExp(r'^markt-ware-(\d+)-(.+)$');

  /// Dauer des Lobs zwischen zwei Aufträgen (Rundenlogik 1,6 s) plus Puffer.
  const lobDauer = Duration(milliseconds: 1900);

  Finder key(String id) => find.byKey(ValueKey<String>(id));
  Finder screen() => find.byType(MarktScreen);
  Finder inScreen(Finder matching) =>
      find.descendant(of: screen(), matching: matching);
  Finder zurueckKnopf() => inScreen(key('touch-zurueck'));
  Finder tonKnopf() => inScreen(key('touch-ton'));
  Finder spruch() => inScreen(find.byKey(MarktKeys.spruch));
  Finder tisch() => inScreen(find.byKey(MarktKeys.tisch));
  Finder summe() => inScreen(find.byKey(MarktKeys.summe));
  Finder hinweis() => inScreen(find.byKey(MarktKeys.hinweis));
  Finder lob() => inScreen(find.byKey(MarktKeys.lob));
  Finder knopfZurueck() => inScreen(find.byKey(MarktKeys.zuruecklegen));
  Finder knopfBezahlen() => inScreen(find.byKey(MarktKeys.bezahlen));
  Finder antwort(int i) => inScreen(find.byKey(MarktKeys.antwort(i)));
  Finder rundenEnde() => inScreen(key('markt-rundenende'));
  Finder spielText(String text) => inScreen(find.text(text));

  /// Ware [index] der Waren-Reihe (Key `markt-ware-<index>-<motiv>`).
  Finder ware(int index) => inScreen(
    find.byWidgetPredicate((w) {
      final k = w.key;
      if (k is! ValueKey<String>) return false;
      final m = wareKeyMuster.firstMatch(k.value);
      return m != null && int.parse(m.group(1)!) == index;
    }),
  );

  /// Das Geldstück [wert] im Geld-Schlitten (bestehender Key
  /// `markt-muenze-<wert>` bzw. `markt-schein-<wert>` auf dem InkWell).
  Finder stueckKey(int wert) => inScreen(
    find.byWidgetPredicate((w) {
      final k = w.key;
      if (k is! ValueKey<String>) return false;
      final m = stueckMuster.firstMatch(k.value);
      return m != null && int.parse(m.group(2)!) == wert;
    }),
  );

  /// Antwort-Blasen-Keys (`touch-antwort-markt-<id>`) im Screen.
  Finder blasenTouchKeys() => inScreen(
    find.byWidgetPredicate((w) {
      final k = w.key;
      return k is ValueKey<String> && k.value.startsWith('touch-antwort-markt-');
    }),
  );

  /// Asset-Pfad eines Bild-Widgets (Image.asset ggf. mit ResizeImage).
  String? assetVon(Image image) {
    final provider = image.image;
    if (provider is AssetImage) return provider.assetName;
    if (provider is ResizeImage && provider.imageProvider is AssetImage) {
      return (provider.imageProvider as AssetImage).assetName;
    }
    return null;
  }

  Finder bild(String asset) =>
      find.byWidgetPredicate((w) => w is Image && assetVon(w) == asset);

  Finder bilderIn(Finder von, String asset) =>
      find.descendant(of: von, matching: bild(asset));

  /// Fläche mit der Füllfarbe [farbe] (Container/DecoratedBox/ColoredBox).
  Finder flaecheMit(Color farbe) => find.byWidgetPredicate((w) {
    if (w is ColoredBox) return w.color == farbe;
    if (w is DecoratedBox) {
      final d = w.decoration;
      return d is BoxDecoration && d.color == farbe;
    }
    return false;
  });

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Lässt die Grafiken dekodieren (Image.asset dekodiert asynchron – in
  /// Tests nur über runAsync + precacheImage), damit Markise, Waren, Wizzy
  /// und das Spielgeld im Golden/Bildschirmfoto sichtbar sind.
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

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße;
  /// der Home-Screen ist sichtbar. Über die Test-Seam `marktSeed` bekommt
  /// der Mathe-Markt einen fest geseedeten Zufallsgenerator – Waren, Preise
  /// und Schein der Runde stehen damit in jedem Lauf gleich (pixelstabile
  /// Goldens, wie `schatzSeed` bei der Schatzsuche).
  Future<void> starteApp(WidgetTester tester, Size groesse) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(const LernolinoApp(marktSeed: marktSeed));
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    await ladeBilder(tester);
  }

  /// Öffnet den Mathe-Markt wie ein Kind: Karte „Mathe-Markt“ auf dem
  /// Home-Screen antippen, bis Wizzys Satz zum ersten Auftrag steht.
  Future<void> oeffneMarkt(WidgetTester tester) async {
    final einstieg = find.byKey(homeMarkt).hitTestable();
    expect(
      einstieg,
      findsOneWidget,
      reason:
          'Zum Einkaufen muss der Home-Screen mit der Karte „Mathe-Markt“ '
          'sichtbar sein.',
    );
    await tester.tap(einstieg);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      screen().hitTestable(),
      findsOneWidget,
      reason: 'Die Karte „Mathe-Markt“ muss den Mathe-Markt öffnen.',
    );
    expect(
      spruch(),
      findsOneWidget,
      reason:
          'Wizzys Satz zum Auftrag steht in der Sprechblase (markt-spruch).',
    );
    await ladeBilder(tester);
  }

  /// Der Satz-Text unter dem markt-spruch-Key (Text.rich → Klartext).
  Text satzWidget(WidgetTester tester) => tester.widget<Text>(
    find.descendant(of: spruch(), matching: find.byType(Text)),
  );

  /// Wizzys Satz, wie er dasteht.
  String satzVon(WidgetTester tester) {
    final text = satzWidget(tester);
    return text.data ?? text.textSpan!.toPlainText();
  }

  /// Die hervorgehobenen Wörter des Satzes (Lila-Dunkel) – die Nennungen
  /// der Waren und Geldbeträge (Entwurf: `<b style="color:var(--lila-d)">`).
  List<String> akzenteVon(WidgetTester tester) {
    final namen = <String>[];
    satzWidget(tester).textSpan?.visitChildren((s) {
      if (s is TextSpan &&
          s.text != null &&
          s.style?.color == BilderbuchFarben.lilaDunkel) {
        namen.add(s.text!);
      }
      return true;
    });
    return namen;
  }

  /// Die Waren der Waren-Reihe in Reihenfolge: (Index, Grafik-Pfad,
  /// Preisschild-Text) – gelesen wie ein Kind: Bild und Schild.
  List<(int, String, String)> waren(WidgetTester tester) {
    final liste = <(int, String, String)>[];
    for (final element in inScreen(
      find.byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey<String> && wareKeyMuster.hasMatch(k.value);
      }),
    ).evaluate()) {
      final k = (element.widget.key as ValueKey<String>).value;
      final index = int.parse(wareKeyMuster.firstMatch(k)!.group(1)!);
      final grafik = find.descendant(of: ware(index), matching: find.byType(Image));
      final schild = find.descendant(
        of: ware(index),
        matching: find.byType(PreisSchild),
      );
      liste.add((
        index,
        grafik.evaluate().isEmpty
            ? ''
            : assetVon(tester.widget<Image>(grafik))!,
        schild.evaluate().isEmpty
            ? ''
            : tester
                  .widget<Text>(
                    find.descendant(of: schild, matching: find.byType(Text)),
                  )
                  .data!,
      ));
    }
    liste.sort((a, b) => a.$1.compareTo(b.$1));
    return liste;
  }

  /// Die Waren, die Wizzys Satz nennt (Kunde: zwei, Verkäufer: eine) – so
  /// liest ein Kind den Auftrag: Namen im Satz, Preisschild im Regal. Eine
  /// Ware, die nur im Regal steht (Entwurf: der Apfel neben Ball und Buch),
  /// gehört nicht zum Auftrag.
  List<String> genannteWaren(String satz) {
    final kunde = kundenSatz.firstMatch(satz);
    if (kunde != null) return [kunde.group(2)!, kunde.group(4)!];
    final wechsel = wechselSatz.firstMatch(satz);
    return wechsel == null ? const [] : [wechsel.group(2)!];
  }

  /// Summe der Preisschilder („N €“ → N) aller Regal-Waren mit Namen [name].
  int preisDerWare(WidgetTester tester, String name) {
    final schilder = waren(tester)
        .where((w) => warenNamen[w.$2] == name)
        .map((w) => int.parse(preisMuster.firstMatch(w.$3)!.group(1)!))
        .toList();
    expect(
      schilder,
      isNotEmpty,
      reason: 'Die Ware „$name“ aus Wizzys Satz steht mit Preisschild im Regal – '
          'gefunden: ${waren(tester).map((w) => '${warenNamen[w.$2]} ${w.$3}').toList()}',
    );
    return schilder.fold(0, (summe, p) => summe + p);
  }

  /// Zielbetrag eines Kunden-Auftrags: die Summe der Preisschilder der
  /// verschiedenen Waren, die Wizzys Satz nennt.
  int kundenZiel(WidgetTester tester, String satz) => genannteWaren(satz)
      .toSet()
      .fold(0, (summe, name) => summe + preisDerWare(tester, name));

  /// Zahl auf dem Preisschild einer Stapel-Karte (Vergleich/Teilen).
  String schildZahl(WidgetTester tester, String id) {
    final schild = find.descendant(
      of: key(id),
      matching: find.byType(PreisSchild),
    );
    expect(schild, findsOneWidget, reason: 'Preisschild mit der Zahl ($id)');
    return tester
        .widget<Text>(find.descendant(of: schild, matching: find.byType(Text)))
        .data!;
  }

  /// Alle Geldstücke des Geld-Schlittens mit ihrem Key, Wert absteigend –
  /// so legt der Test wie ein Kind Geld hin (gierig mit dem größten Stück);
  /// die Keys sind positionsunabhängig.
  List<(int, Key)> geldStuecke(WidgetTester tester) {
    final stuecke = <(int, Key)>[];
    for (final widget in tester.widgetList<InkWell>(
      inScreen(find.byType(InkWell)),
    )) {
      final k = widget.key;
      if (k is! ValueKey<String>) continue;
      final m = stueckMuster.firstMatch(k.value);
      if (m != null) stuecke.add((int.parse(m.group(2)!), k));
    }
    stuecke.sort((a, b) => b.$1.compareTo(a.$1));
    return stuecke;
  }

  /// Die Geldstücke des Schlittens, wie sie auf dem Bildschirm stehen: von
  /// oben nach unten, in der Reihe von links nach rechts – so liest ein Kind
  /// den Schlitten.
  List<(int, Key, Rect)> geldStueckeAmBildschirm(WidgetTester tester) {
    final stuecke = [
      for (final (wert, k) in geldStuecke(tester))
        (wert, k, tester.getRect(find.byKey(k))),
    ];
    stuecke.sort((a, b) {
      final reihe = a.$3.center.dy.compareTo(b.$3.center.dy);
      return reihe != 0 ? reihe : a.$3.left.compareTo(b.$3.left);
    });
    return stuecke;
  }

  /// Die sichtbare Summe auf dem Tisch („13 €“).
  String summeText(WidgetTester tester) => tester.widget<Text>(summe()).data!;

  /// Geldstück [wert] wie ein Kind antippen: es wandert auf den Tisch.
  Future<void> tippeStueck(WidgetTester tester, int wert) async {
    final stueck = stueckKey(wert).hitTestable();
    expect(
      stueck,
      findsOneWidget,
      reason: 'Geldstück $wert € muss im Geld-Schlitten sichtbar sein.',
    );
    await tester.tap(stueck);
    await tester.pump(const Duration(milliseconds: 80));
  }

  /// „Bezahlen“ – die Kasse prüft den Betrag.
  Future<void> tippeBezahlen(WidgetTester tester) async {
    expect(
      knopfBezahlen().hitTestable(),
      findsOneWidget,
      reason: 'Knopf „Bezahlen“ muss sichtbar sein.',
    );
    await tester.tap(knopfBezahlen());
    await tester.pump(const Duration(milliseconds: 120));
  }

  /// „Zurück“ – legt das Geld vom Tisch zurück in den Schlitten.
  Future<void> tippeZurueck(WidgetTester tester) async {
    expect(
      knopfZurueck().hitTestable(),
      findsOneWidget,
      reason: 'Knopf „Zurück“ (Geld zurücklegen) muss sichtbar sein.',
    );
    await tester.tap(knopfZurueck());
    await tester.pump(const Duration(milliseconds: 80));
  }

  /// Legt den Betrag [ziel] hin: gierig mit dem größten Stück beginnen, bis
  /// die sichtbare Summe stimmt (so legt ein Kind Geld hin). Liefert die
  /// Nennwerte in Legereihenfolge.
  Future<List<int>> legeBetragHin(WidgetTester tester, int ziel) async {
    var rest = ziel;
    final gelegt = <int>[];
    while (rest > 0) {
      final stuecke = geldStuecke(tester);
      final passt = stuecke.firstWhere(
        (stueck) => stueck.$1 <= rest,
        orElse: () => fail(
          'Der Betrag $ziel lässt sich nicht zusammenlegen (Rest $rest; '
          'Schlitten: ${stuecke.map((s) => s.$1).toList()}).',
        ),
      );
      await tippeStueck(tester, passt.$1);
      gelegt.add(passt.$1);
      rest -= passt.$1;
      if (gelegt.length > 60) fail('Betrag $ziel nicht zusammenlegbar (Rest $rest).');
    }
    return gelegt;
  }

  /// Die Antwort-Blasen (Vergleich/Teilen) mit ihrer Zahl: (Key-Index, Zahl).
  List<(int, int)> antworten(WidgetTester tester) {
    final liste = <(int, int)>[];
    for (var i = 0; i < 6; i++) {
      final blase = antwort(i);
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

  /// Wählt wie ein Kind in Schritt 1 des Stapel-Vergleichs (Issue #7) den
  /// größeren Stapel: Zahlen auf den Preisschildern lesen, die Karte des
  /// größeren Stapels antippen – danach steht „Wie viele mehr?“ mit den
  /// Antwort-Blasen (Schritt 2). Liefert (Stapel A, Stapel B).
  Future<(int, int)> waehleGroesserenStapel(WidgetTester tester) async {
    final satz = satzVon(tester);
    expect(
      vergleichStapelwahlSatz.hasMatch(satz),
      isTrue,
      reason:
          'Schritt 1 des Stapel-Vergleichs zeigt nur die Stapel-Frage – '
          'gelesen: „$satz“',
    );
    expect(
      antwort(0),
      findsNothing,
      reason: 'In Schritt 1 gibt es keine Antwort-Blasen (Issue #7)',
    );
    final a = int.parse(schildZahl(tester, 'markt-stapel-a'));
    final b = int.parse(schildZahl(tester, 'markt-stapel-b'));
    final karte = key(a >= b ? 'markt-stapel-a' : 'markt-stapel-b').hitTestable();
    expect(
      karte,
      findsOneWidget,
      reason: 'Die Karte des größeren Stapels ist antippbar',
    );
    await tester.tap(karte);
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      vergleichSatz.hasMatch(satzVon(tester)),
      isTrue,
      reason:
          'Nach der Wahl des größeren Stapels steht „Wie viele mehr?“ – '
          'gelesen: „${satzVon(tester)}“',
    );
    expect(
      antwort(0),
      findsOneWidget,
      reason: 'In Schritt 2 stehen die Antwort-Blasen (Issue #7)',
    );
    return (a, b);
  }

  /// Löst den aktuellen Auftrag wie ein Kind und lässt das kurze Lob
  /// verstreichen: Danach steht der nächste Auftrag (oder die Runde endet).
  /// Beim Stapel-Vergleich erst den größeren Stapel wählen (Issue #7).
  Future<void> loeseAuftrag(WidgetTester tester) async {
    var satz = satzVon(tester);
    if (antwort(0).evaluate().isEmpty &&
        vergleichStapelwahlSatz.hasMatch(satz)) {
      await waehleGroesserenStapel(tester);
      satz = satzVon(tester);
    }
    if (antwort(0).evaluate().isNotEmpty) {
      // Stapel-Vergleich (Schritt 2) / Teilen: Zahlen auf den Preisschildern
      // lesen und die Antwort-Blase mit dem Ergebnis antippen.
      final vergleich = vergleichSatz.hasMatch(satz);
      expect(
        vergleich || teilSatz.hasMatch(satz),
        isTrue,
        reason: 'Antwort-Blasen gibt es nur beim Stapel-Vergleich oder Teilen – gelesen: „$satz“',
      );
      final a = int.parse(
        schildZahl(tester, vergleich ? 'markt-stapel-a' : 'markt-teilen-aepfel'),
      );
      final b = int.parse(
        schildZahl(tester, vergleich ? 'markt-stapel-b' : 'markt-teilen-tueten'),
      );
      final ergebnis = vergleich ? a - b : a ~/ b;
      final blase = antworten(tester).firstWhere(
        (a) => a.$2 == ergebnis,
        orElse: () => fail('Das Ergebnis $ergebnis steht auf keiner Blase.'),
      );
      await tester.tap(antwort(blase.$1).hitTestable());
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
        ziel = kundenZiel(tester, satz);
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
    await tester.pump(lobDauer);
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  /// Vor der Aufnahme wartet der Test kurz, damit der Touch-Splash des zuletzt
  /// getippten Geldstücks (InkWell, blendet nach dem Loslassen aus) im Bild
  /// abgeklungen ist – auf dem Tablet ist er nach einem Moment verschwunden.
  Future<void> bildschirmfoto(WidgetTester tester, String name) async {
    await tester.pump(const Duration(milliseconds: 600));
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

  /// Farben des Bildschirms an [punkte] (logische Koordinaten) – das, was
  /// ein Nutzer dort sieht (Muster `captureImage` aus flutter_test); eine
  /// Aufnahme für alle Punkte.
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

        return [for (final punkt in punkte) pixel(punkt)];
      } finally {
        image.dispose();
      }
    });
    return farben!;
  }

  /// Farbe des Bildschirms an [punkt] (logische Koordinaten).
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
    return math.max(math.max((r - r2).abs(), (g - g2).abs()), (b_ - b2).abs());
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
      reason: '$was bei $punkt zeigt $c, erwartet $ziel (Entwurf 06).',
    );
  }

  /// Lila des 10-€-Scheins: Blau führt klar vor Rot und Grün.
  bool istLila(Color c) {
    final (r, g, b, _) = kanaele(c);
    return b > 200 && b - r >= 30 && b - g >= 45;
  }

  /// Buntes Motiv (Apfel rot, Ball blau/rot, Buch blau): kräftig gesättigt –
  /// die Wand des Markts (Sand, Farbspreizung gut 50) und die Regal-Fläche
  /// (fast weiß) zählen nicht mit.
  bool istBunt(Color c) {
    final (r, g, b, a) = kanaele(c);
    return a == 255 &&
        math.max(r, math.max(g, b)) - math.min(r, math.min(g, b)) > 80;
  }

  /// Punkt in [rechteck] am relativen Platz (0..1, 0..1).
  Offset relativ(Rect rechteck, double fx, double fy) => Offset(
    rechteck.left + rechteck.width * fx,
    rechteck.top + rechteck.height * fy,
  );

  /// Der wirksame Textstil wie RichText ihn auflöst: Standardstil · Textstil ·
  /// Stil des Wurzel-Spans (bei `Text.rich(TextSpan(style: …))` ist
  /// `Text.style` null, der Stil steht am Span – so baut die Wizzy-Sprechblase
  /// Wizzys Satz mit hervorgehobenen Waren).
  TextStyle stilVon(WidgetTester tester, Finder text) {
    final sichtbar = text.hitTestable();
    final finder = sichtbar.evaluate().isNotEmpty ? sichtbar : text;
    final widget = tester.widget<Text>(finder);
    final basis = DefaultTextStyle.of(
      tester.element(finder),
    ).style.merge(widget.style);
    final spanStil = widget.textSpan?.style;
    return spanStil == null ? basis : basis.merge(spanStil);
  }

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
    expect(
      stil.fontFamily,
      familie,
      reason: '$was steht in $familie (Konvention Schriften)',
    );
    expect(
      stil.fontWeight,
      gewicht,
      reason: '$was hat Schriftgewicht $gewicht (Entwurf 06)',
    );
    expect(
      stil.fontSize,
      closeTo(groesse * skala, 0.6),
      reason: '$was hat Schriftgröße $groesse dp im Entwurf (skaliert)',
    );
    expect(
      stil.color,
      farbe,
      reason: '$was hat die Textfarbe $farbe (Entwurf 06)',
    );
  }

  /// Deckt die Kopfleiste ab (Entwurf `.top`, Außenabstand 28): runder weißer
  /// Zurück-Knopf 72 links mit Chevron in Lila-Dunkel, runder weißer
  /// Lautsprecher 72 rechts; kein Titel, keine Zähler-Pillen.
  Future<void> pruefeKopfleiste(
    WidgetTester tester, {
    required double skala,
    required double rund,
  }) async {
    final kopf = inScreen(find.byType(Kopfleiste));
    expect(kopf, findsOneWidget, reason: 'Kopfleiste des Mathe-Markts');
    expect(
      find.descendant(of: kopf, matching: find.byType(Text)),
      findsNothing,
      reason: '06_mathe_markt hat keinen Titel in der Kopfleiste',
    );
    expect(
      find.descendant(of: kopf, matching: find.byType(ZaehlerPille)),
      findsNothing,
      reason: '06_mathe_markt zeigt weder Stern- noch Münz-Pille',
    );
    expect(
      zurueckKnopf().hitTestable(),
      findsOneWidget,
      reason: 'Zurück-Knopf der Kopfleiste',
    );
    final zurueckRect = tester.getRect(zurueckKnopf());
    expect(
      zurueckRect.left,
      closeTo(BilderbuchMasse.kopfPadding * skala, 1),
    );
    expect(zurueckRect.top, closeTo(BilderbuchMasse.kopfPadding * skala, 1));
    expect(
      zurueckRect.size.width,
      closeTo(rund, 1),
      reason: 'Zurück-Knopf 72 dp breit',
    );
    expect(
      zurueckRect.size.height,
      closeTo(rund, 1),
      reason: 'Zurück-Knopf 72 dp hoch',
    );
    expect(
      find.descendant(
        of: zurueckKnopf(),
        matching: find.byIcon(Icons.chevron_left),
      ),
      findsOneWidget,
      reason: 'Chevron links als Zurück-Symbol (Entwurf ICO_BACK)',
    );
    expect(
      tester
          .widget<Icon>(
            find.descendant(
              of: zurueckKnopf(),
              matching: find.byIcon(Icons.chevron_left),
            ),
          )
          .color,
      BilderbuchFarben.lilaDunkel,
      reason: 'Symbol in Lila-Dunkel (Entwurf #5B3FE0)',
    );
    await erwarteFarbe(
      tester,
      Offset(zurueckRect.left + 10, zurueckRect.center.dy),
      BilderbuchFarben.karte,
      was: 'Zurück-Knopf (weißer Kreis)',
    );
    expect(
      tonKnopf().hitTestable(),
      findsOneWidget,
      reason: 'Lautsprecher-Knopf der Kopfleiste',
    );
    final tonRect = tester.getRect(tonKnopf());
    expect(tonRect.size.width, closeTo(rund, 1));
    expect(tonRect.size.height, closeTo(rund, 1));
    expect(
      tonRect.top,
      closeTo(BilderbuchMasse.kopfPadding * skala, 1),
    );
    expect(
      find.descendant(of: tonKnopf(), matching: find.byIcon(Icons.volume_up)),
      findsOneWidget,
      reason: 'Lautsprecher-Symbol',
    );
    await erwarteFarbe(
      tester,
      Offset(tonRect.right - 10, tonRect.center.dy),
      BilderbuchFarben.karte,
      was: 'Lautsprecher-Knopf (weißer Kreis)',
    );
  }

  /// Die gelieferte Geld-Grafik [asset] aus assets/ui/ dekodiert (RGBA,
  /// Speicher unprämultipliziert) – die Referenz für den Vergleich „das Bild
  /// auf dem Bildschirm folgt der PNG“. Nur im `runAsync` aufrufen; die
  /// Vorlagen werden je Test einmal dekodiert.
  Future<_Vorlage> vorlageVon(String asset) => vorlagen.putIfAbsent(asset, () async {
    final codec = await ui.instantiateImageCodec(File(asset).readAsBytesSync());
    final frame = await codec.getNextFrame();
    try {
      final data = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      return _Vorlage(frame.image.width, frame.image.height, data!.buffer.asUint8List());
    } finally {
      frame.image.dispose();
    }
  });

  /// Mittlerer Wert (Median) einer Zahlenliste.
  double median(List<int> werte) {
    final s = [...werte]..sort();
    final mitte = s.length ~/ 2;
    return s.length.isOdd ? s[mitte].toDouble() : (s[mitte - 1] + s[mitte]) / 2;
  }

  /// Prüft das Spielgeld an [finder] (Tisch oder Schlitten): eigene Grafik
  /// je Nennwert (nie verzerrt), Schatten 0 6 6 darunter, Münze und
  /// 10-€-Schein am Bild sichtbar.
  ///
  /// Sichtbar ist eine Münze, wenn das Bild auf dem Bildschirm innerhalb
  /// ihrer Scheibe der PNG folgt, die die App lädt (`euroAsset`): gemessen an
  /// der Mitte, acht Punkten der Innenseite (0,3 R) und zwölf Punkten des
  /// Rings (0,8 R, so wie die zwölf Sterne zwischen ihnen liegen) gegen die
  /// PNG an denselben relativen Stellen. Der Hintergrund unmittelbar links
  /// der Münze (Holztisch #B57944 im Schlitten, Tisch-Karte auf dem Tisch)
  /// muss sich an denselben Stellen deutlich von der PNG unterscheiden –
  /// sonst wäre der Vergleich bedeutungslos. Ein leerer Schatten-Rahmen
  /// zeigte genau diesen Hintergrund und fällt dadurch auf.
  ///
  /// Der Vergleich gegen die PNG prüft „die Münze ist zu sehen“ und hängt
  /// nicht an einzelnen Farben – er gilt damit für jedes Münzmotiv (seit
  /// 26.12.2026 eigenes Spielgeld statt der Abbilder echter Euro-Münzen).
  Future<void> pruefeEuroGeld(
    WidgetTester tester,
    Finder grafik,
    int wert,
    double skala, {
    required String wo,
    required double breite,
    double toleranz = 12,
  }) async {
    expect(
      grafik,
      findsOneWidget,
      reason:
          '$wo: Geldstück $wert € zeigt nicht die Spielgeld-Grafik '
          '${euroAsset[wert]} aus assets/ui/ (Konvention „Geld“: kein Zeichnen)',
    );
    expect(
      assetVon(tester.widget<Image>(grafik)),
      euroAsset[wert],
      reason: '$wo: $wert € zeigt die Grafik ${euroAsset[wert]}',
    );
    expect(
      tester.widget<Image>(grafik).fit,
      BoxFit.contain,
      reason: '$wo: Geld-Grafik nie verzerren (Konvention)',
    );
    final r = tester.getRect(grafik);
    expect(
      r.width,
      closeTo(breite * skala, toleranz * skala),
      reason: '$wo: $wert € etwa ${breite.toStringAsFixed(0)} breit (Entwurf)',
    );
    final kasten = tester.widget<Container>(
      find.ancestor(of: grafik, matching: find.byType(Container)).first,
    );
    final deko = kasten.decoration as BoxDecoration?;
    expect(
      deko?.boxShadow?.any(
        (s) => s.offset == Offset(0, 6 * skala) && s.blurRadius == 6 * skala,
      ),
      isTrue,
      reason: '$wo: Schatten unter dem Geldstück $wert € (drop-shadow 0 6 6)',
    );
    if (wert <= 2) {
      final vorlage = (await tester.runAsync(
        () => vorlageVon(euroAsset[wert]!),
      ))!;
      // Relative Messpunkte (0..1) über der quadratischen Münz-Grafik –
      // innerhalb ihrer opaken Scheibe (Halbmesser [rho], die PNG hält um
      // die Scheibe einen transparenten Rand): Mitte, acht Punkte der
      // Innenseite (0,35 ρ: silberne Mitte der 1 €, goldene der 2 €) und
      // zwölf Punkte des Rings (0,8 ρ: Goldring der 1 €, Silberring der 2 €).
      final rho = vorlage.opakerRadius;
      Offset imKreis(double anteil, double grad) => Offset(
        0.5 + rho * anteil * math.cos(grad * math.pi / 180),
        0.5 + rho * anteil * math.sin(grad * math.pi / 180),
      );
      final relPunkte = <Offset>[
        const Offset(0.5, 0.5),
        for (var k = 0; k < 8; k++) imKreis(0.35, 22.5 + 45 * k),
        for (var k = 0; k < 12; k++) imKreis(0.8, 15.0 + 30 * k),
      ];
      final punkte = <Offset>[
        for (final p in relPunkte)
          Offset(r.left + p.dx * r.width, r.top + p.dy * r.height),
      ];
      final farben = await farbenAnPunkten(tester, [
        ...punkte,
        Offset(r.left - 4 * skala, r.center.dy),
      ]);
      final hintergrund = farben.last;
      final bild = <int>[
        for (var i = 0; i < punkte.length; i++)
          farbAbstand(
            farben[i],
            vorlage.an(relPunkte[i].dx, relPunkte[i].dy),
          ),
      ];
      final leere = <int>[
        for (final p in relPunkte)
          farbAbstand(hintergrund, vorlage.an(p.dx, p.dy)),
      ];
      // Gerendert weicht das Bild nur durch Rasterung und Details (Sterne,
      // Prägung) von der PNG ab (gemessen: Median 0–1, Einzelteile ≤ 54);
      // der Hintergrund (Holztisch bzw. Tisch-Karte) an derselben Stelle um
      // ein Vielfaches (gemessen: Median 73–148).
      expect(
        median(leere),
        greaterThanOrEqualTo(30),
        reason:
            '$wo: Münze $wert € – der Hintergrund $hintergrund links der '
            'Münze unterscheidet sich an den Messpunkten kaum von der PNG '
            '(Median ${median(leere)}): ein nicht gemalter Münz-Rahmen wäre '
            'so nicht erkennbar.',
      );
      expect(
        median(bild),
        lessThanOrEqualTo(muenzBildGrenze),
        reason:
            '$wo: Münze $wert € zeigt auf dem Bildschirm nicht ihre Grafik '
            '${euroAsset[wert]} (Abweichung im Median ${median(bild)} > '
            '$muenzBildGrenze, Punkte $bild) – gegenüber dem Hintergrund '
            'links der Münze ($hintergrund) läge die Abweichung bei '
            '${median(leere)}.',
      );
    } else if (wert == 10) {
      // Auf der Fläche des Scheins, neben Zahl und Motiv.
      final farben = await farbenAnPunkten(tester, [
        for (final (fx, fy) in const [(0.1, 0.35), (0.1, 0.65), (0.4, 0.15), (0.85, 0.85)])
          relativ(r, fx, fy),
      ]);
      expect(
        farben.where(istLila).length,
        greaterThanOrEqualTo(3),
        reason: '$wo: 10-€-Schein ist sichtbar (lila): $farben',
      );
    }
  }

  /// Prüft den sichtbaren Mathe-Markt im Kassen-Zustand gegen den Entwurf
  /// 06_mathe_markt – mit [gelegt] Geldstücken auf dem Tisch (Entwurfs-
  /// Stand: 10 €, 2 €, 1 € = 13 €): Aufbau von oben nach unten (Kopfleiste,
  /// Markise, Waren-Reihe mit Preisschildern, Holzbalken, Wizzy-Sprechblase,
  /// Tisch-Karte mit Geld und Summe, Geld-Schlitten mit Spielgeld,
  /// Knöpfe „Zurück“/„Bezahlen“), Texte, Schriften, Grafiken aus assets/ui/
  /// auf ihren Entwurfs-Plätzen, sichtbare Farben – nichts überlappt, alles
  /// vollständig auf dem Bildschirm, kein Überlauf.
  Future<void> pruefeMarktKasse(
    WidgetTester tester, {
    required Size groesse,
    required List<int> gelegt,
    required bool wechselgeld,
  }) async {
    final mass = '${groesse.width.toInt()}×${groesse.height.toInt()} dp';
    expect(
      tester.takeException(),
      isNull,
      reason: 'Bei $mass darf nichts überlaufen (RenderFlex-Overflow o. ä.).',
    );
    final skala = BilderbuchSkala.fuer(groesse);
    final breite = groesse.width;
    final hoehe = groesse.height;
    // Touch-Ziel: nie unter 72 dp, auch wenn der Rest skaliert.
    final rund = BilderbuchSkala.touchMit(skala, BilderbuchMasse.rund);
    final kopfUnten = BilderbuchMasse.kopfPadding * skala + rund;

    // Der Screen liegt über dem Home (Route), der Home ist verdeckt.
    expect(
      screen().hitTestable(),
      findsOneWidget,
      reason: 'Der Mathe-Markt (06_mathe_markt) muss sichtbar sein.',
    );
    expect(
      find.byType(HomeScreen),
      findsNothing,
      reason: 'Der Home-Screen liegt hinter dem Mathe-Markt.',
    );
    expect(find.byKey(homeMarkt).hitTestable(), findsNothing);

    // Nichts mehr vom bisherigen Look: kein Titel „Mathe-Markt“, kein
    // Münz-Beutel, keine gemalten Waren oder Münzen (CustomPaint).
    final alt = <String>[
      if (spielText('Mathe-Markt').evaluate().isNotEmpty) 'Titel „Mathe-Markt“',
      if (inScreen(key('markt-geldbeutel')).evaluate().isNotEmpty)
        'Münz-Beutel (markt-geldbeutel)',
      if (inScreen(find.byType(CustomPaint)).evaluate().isNotEmpty)
        'gemalte Waren/Geld (CustomPaint)',
    ];
    expect(
      alt,
      isEmpty,
      reason:
          'Der Mathe-Markt zeigt noch den bisherigen Look statt des Entwurfs '
          '06_mathe_markt: ${alt.join(', ')}',
    );

    // Hintergrund: Markt `bg_markt`.
    expect(
      bilderIn(screen(), BilderbuchAssets.bgMarkt),
      findsOneWidget,
      reason: 'Hintergrund bg_markt (Entwurf 06)',
    );

    await pruefeKopfleiste(tester, skala: skala, rund: rund);

    // Markise: 20 unter der Kopfleiste, volle Breite, Bildverhältnis 800:56;
    // sichtbar: Koralle-Rote Bögen.
    final markise = bilderIn(screen(), BilderbuchAssets.markise);
    expect(
      markise,
      findsOneWidget,
      reason:
          'Markise über dem Stand (Entwurf 06: `markise`, 20 unter der '
          'Kopfleiste, volle Breite)',
    );
    final markiseRect = tester.getRect(markise);
    expect(
      markiseRect.top,
      closeTo(kopfUnten + 20 * skala, 1),
      reason: 'Markise 20 dp unter der Kopfleiste',
    );
    expect(markiseRect.left, closeTo(0, 0.5), reason: 'Markise am linken Rand');
    expect(markiseRect.right, closeTo(breite, 0.5), reason: 'Markise volle Breite');
    expect(
      markiseRect.height,
      closeTo(breite * 56 / 800, 1),
      reason: 'Markise im Bildverhältnis 800 × 56',
    );
    var koralleTreffer = 0;
    for (var i = 0; i < 12; i++) {
      final c = await farbeAmPunkt(
        tester,
        Offset(
          breite * (i + 0.5) / 12,
          markiseRect.top + markiseRect.height * 0.55,
        ),
      );
      final (r, g, b, _) = kanaele(c);
      if (r > 200 && g < 170 && b < 170 && r - g > 60) koralleTreffer++;
    }
    expect(
      koralleTreffer,
      greaterThanOrEqualTo(3),
      reason: 'Die Markise zeigt die korall-roten Bögen des Entwurfs',
    );

    // Waren-Reihe: 40 oben, 60 außen, gleichmäßig verteilt, unten bündig;
    // Ware 150 hoch (Grafik aus assets/ui/) und 10 darunter das Preisschild.
    final warenListe = waren(tester);
    expect(
      warenListe.length,
      wechselgeld ? 1 : greaterThanOrEqualTo(2),
      reason: 'Der Auftrag zeigt seine Ware(n) mit Preisschild (Entwurf: Regal)',
    );
    final warenOben = <double>[];
    final schildUnten = <double>[];
    for (final (index, grafik, schildText) in warenListe) {
      expect(
        warenNamen.containsKey(grafik),
        isTrue,
        reason:
            'Ware $index zeigt die Grafik aus assets/ui/ (Apfel, Ball, Buch) '
            '– gefunden: „$grafik“',
      );
      final wareBild = find.descendant(of: ware(index), matching: bild(grafik));
      final bildRect = tester.getRect(wareBild);
      expect(
        bildRect.height,
        closeTo(150 * skala, 1),
        reason: 'Ware $index ist 150 dp hoch (Entwurf `height:150px`)',
      );
      expect(
        tester.widget<Image>(wareBild).fit,
        BoxFit.contain,
        reason: 'Waren-Grafik nie verzerren (Konvention)',
      );
      warenOben.add(bildRect.top);
      // 40 (Innenabstand) bis 46 (Rest der Reihe 290) unter der Markise.
      expect(
        bildRect.top - markiseRect.bottom,
        inInclusiveRange(40 * skala - 1, 50 * skala + 1),
        reason: 'Waren-Reihe beginnt 40 unter der Markise',
      );
      // Sichtbar: die Ware trägt Farbe (Apfel rot, Ball blau/rot, Buch blau)
      // – ein Raster über der Grafik, nicht ein Einzelpunkt (der Ball hat
      // links oben eine weiße Fläche).
      final raster = <Offset>[
        for (var ix = 1; ix <= 7; ix++)
          for (var iy = 1; iy <= 7; iy++) relativ(bildRect, ix / 8, iy / 8),
      ];
      final rasterFarben = await farbenAnPunkten(tester, raster);
      final bunt = rasterFarben.where(istBunt).length;
      expect(
        bunt,
        greaterThanOrEqualTo(8),
        reason:
            'Ware $index ist sichtbar (farbiges Motiv): nur $bunt von 49 '
            'Rasterpunkten farbig – ${rasterFarben.take(7).toList()} …',
      );
      // Preisschild: 10 unter dem Bild, weiß, Radius 16, Fredoka 700/30 Tinte.
      expect(
        preisMuster.hasMatch(schildText),
        isTrue,
        reason:
            'Preisschild der Ware $index zeigt „N €“ – gefunden: '
            '„$schildText“',
      );
      final schild = find.descendant(
        of: ware(index),
        matching: find.byType(PreisSchild),
      );
      final schildRect = tester.getRect(schild);
      expect(
        schildRect.top - bildRect.bottom,
        closeTo(10 * skala, 1),
        reason: 'Preisschild 10 dp unter der Ware',
      );
      expect(
        schildRect.height,
        closeTo(44 * skala, 1.5),
        reason: 'Preisschild 44 hoch (36 Zeile + 8 Innenabstand)',
      );
      final schildKasten = tester.widget<Container>(
        find.descendant(of: schild, matching: find.byType(Container)).first,
      );
      final schildDeko = schildKasten.decoration as BoxDecoration;
      expect(schildDeko.color, BilderbuchFarben.karte, reason: 'Preisschild weiß');
      expect(
        schildDeko.borderRadius,
        BorderRadius.circular(16 * skala),
        reason: 'Preisschild Radius 16',
      );
      expect(
        schildDeko.boxShadow?.single.color,
        schildRand,
        reason: 'Unterrand des Preisschilds in Sand (#E9C58E)',
      );
      expect(
        schildDeko.boxShadow?.single.offset,
        Offset(0, 4 * skala),
        reason: 'Unterrand des Preisschilds 4 dp',
      );
      pruefeSchrift(
        tester,
        find.descendant(of: schild, matching: find.byType(Text)),
        was: 'Preisschild „$schildText“',
        familie: 'Fredoka',
        gewicht: FontWeight.w700,
        groesse: 30,
        skala: skala,
        farbe: BilderbuchFarben.ink,
      );
      schildUnten.add(schildRect.bottom);
      expect(
        (schildRect.center.dx - (60 * skala + (breite - 120 * skala) * (index + 0.5) / warenListe.length)).abs(),
        lessThanOrEqualTo(2),
        reason: 'Ware $index steht mittig in ihrem Platz (space-around, 60 außen)',
      );
    }
    // Unten bündig (align-items:flex-end).
    for (final u in schildUnten) {
      expect(
        (u - schildUnten.first).abs(),
        lessThanOrEqualTo(1),
        reason: 'Preisschilder unten bündig (align-items:flex-end)',
      );
    }

    // Holzbalken: 6 unter der Reihe, 14 hoch, 40 außen, Radius 7, #C98B54.
    final balken = inScreen(flaecheMit(balkenFarbe));
    expect(
      balken,
      findsOneWidget,
      reason: 'Holzbalken unter der Waren-Reihe (Entwurf #C98B54)',
    );
    final balkenRect = tester.getRect(balken);
    expect(
      balkenRect.top - schildUnten.first,
      closeTo(6 * skala, 1),
      reason: 'Holzbalken 6 dp unter den Preisschildern',
    );
    expect(
      balkenRect.height,
      closeTo(14 * skala, 0.5),
      reason: 'Holzbalken 14 hoch',
    );
    expect(balkenRect.left, closeTo(40 * skala, 0.5), reason: 'Holzbalken 40 außen');
    expect(balkenRect.right, closeTo(breite - 40 * skala, 0.5));
    await erwarteFarbe(tester, balkenRect.center, balkenFarbe, was: 'Holzbalken');

    // Wizzy-Sprechblase: Wizzy 160 hoch links (34 außen), Blase rechts bis
    // 34 an den Rand, 51 über der Unterkante der Zeile; Satz mit den Waren
    // in Lila-Dunkel; Text Nunito 800/26 Tinte; Lautsprecher-Kreis 56.
    final blaseWidget = inScreen(find.byType(WizzySprechblase));
    expect(blaseWidget, findsOneWidget, reason: 'Wizzy-Sprechblase mit dem Auftrag');
    expect(spruch().hitTestable(), findsOneWidget, reason: 'markt-spruch: Wizzys Satz');
    final wizzyBild = bilderIn(blaseWidget, BilderbuchAssets.wizzy);
    expect(wizzyBild, findsOneWidget, reason: 'Wizzy links an der Blase');
    expect(
      bilderIn(blaseWidget, BilderbuchAssets.wizzyJubel),
      findsNothing,
      reason: 'Zum Auftrag steht der normale Wizzy',
    );
    final wizzyRect = tester.getRect(wizzyBild);
    expect(wizzyRect.height, closeTo(160 * skala, 1), reason: 'Wizzy 160 hoch');
    expect(wizzyRect.left, closeTo(34 * skala, 1), reason: 'Wizzy 34 vom linken Rand');
    expect(
      wizzyRect.top - balkenRect.bottom,
      inInclusiveRange(-1, 40 * skala + 1),
      reason: 'Wizzy-Zeile unter dem Holzbalken (Spacer 40)',
    );
    final blaseRect = tester.getRect(spruch());
    expect(
      blaseRect.right,
      closeTo(breite - 34 * skala, 1),
      reason: 'Blase 34 vom rechten Rand',
    );
    expect(
      wizzyRect.bottom - blaseRect.bottom,
      closeTo(160 * 0.32 * skala, 1.5),
      reason: 'Blase 51 über der Unterkante der Zeile',
    );
    expect(
      blaseRect.left,
      greaterThan(wizzyRect.right),
      reason: 'Blase rechts neben Wizzy',
    );
    await erwarteFarbe(
      tester,
      Offset(blaseRect.center.dx, blaseRect.top + 6 * skala),
      BilderbuchFarben.karte,
      was: 'Sprechblase (weiß)',
    );
    final satzTexte = find.descendant(of: spruch(), matching: find.byType(Text));
    expect(satzTexte, findsOneWidget, reason: 'Genau ein Satz unter dem markt-spruch-Key');
    final satz = satzVon(tester);
    expect(
      wechselgeld ? wechselSatz.hasMatch(satz) : kundenSatz.hasMatch(satz),
      isTrue,
      reason:
          'Wizzys Satz zum Auftrag (Entwurf: „Ich nehme den Ball und das Buch. '
          'Wie viel kostet das?“) – gelesen: „$satz“',
    );
    pruefeSchrift(
      tester,
      satzTexte,
      was: 'Wizzys Satz',
      familie: 'Nunito',
      gewicht: FontWeight.w800,
      groesse: 26,
      skala: skala,
      farbe: BilderbuchFarben.ink,
    );
    // Die hervorgehobenen Wörter sind die Waren des Satzes (Grafik ↔ Name
    // wie im Entwurf: „Ich nehme den Ball und das Buch.“); jede genannte
    // Ware steht im Regal. Beim Verkäufer kommt der Schein dazu.
    final akzente = akzenteVon(tester);
    final erwarteteNamen = genannteWaren(satz);
    expect(erwarteteNamen, isNotEmpty, reason: 'Wizzys Satz nennt die Ware(n) des Auftrags');
    for (final name in erwarteteNamen) {
      expect(
        warenListe.where((w) => warenNamen[w.$2] == name),
        isNotEmpty,
        reason: 'Die Ware „$name“ aus Wizzys Satz steht im Regal (Grafik ↔ Name)',
      );
    }
    expect(
      akzente.take(erwarteteNamen.length).toList(),
      erwarteteNamen,
      reason:
          'Wizzys Satz hebt die Waren in Lila-Dunkel hervor (Entwurf '
          '`<b style="color:var(--lila-d)">`)',
    );
    if (wechselgeld) {
      expect(
        akzente.length,
        erwarteteNamen.length + 1,
        reason: 'Beim Verkäufer ist zusätzlich der Schein hervorgehoben',
      );
    }
    final satzRect = tester.getRect(satzTexte);
    expect(
      (satzRect.center.dy - blaseRect.center.dy).abs(),
      lessThanOrEqualTo(2),
      reason: 'Satz senkrecht mittig in der Blase',
    );
    // Lautsprecher-Kreis: 56 in Lila-Hell, rechts im Innenabstand 26.
    final lautKreis = find.descendant(
      of: spruch(),
      matching: find.byWidgetPredicate((w) {
        if (w is! Container) return false;
        final d = w.decoration;
        return d is BoxDecoration &&
            d.color == BilderbuchFarben.lilaHell &&
            d.shape == BoxShape.circle;
      }),
    );
    expect(lautKreis, findsOneWidget, reason: 'Lautsprecher-Kreis in der Blase');
    final lautRect = tester.getRect(lautKreis);
    expect(lautRect.width, closeTo(56 * skala, 1), reason: 'Lautsprecher-Kreis 56');
    expect(
      lautRect.right,
      closeTo(blaseRect.right - 26 * skala, 1),
      reason: 'Lautsprecher-Kreis 26 vom rechten Blasen-Rand',
    );
    expect(
      tester
          .widget<Icon>(
            find.descendant(
              of: lautKreis,
              matching: find.byIcon(Icons.volume_up),
            ),
          )
          .color,
      BilderbuchFarben.lila,
      reason: 'Lautsprecher-Symbol in Lila (Entwurf ICO_SPK_L #7B5CFF)',
    );

    // Tisch-Karte: 24 über der Wizzy-Zeile, 34 außen, fast weiß #FFFDF8,
    // Radius 32, Inhalt mindestens 150 hoch; rechts „Auf dem Tisch“ (bzw.
    // „Wechselgeld“) über der Summe (Fredoka 700/76 Mint-Dunkel); links das
    // gelegte Geld als Spielgeld-Grafiken.
    expect(
      tisch().hitTestable(),
      findsOneWidget,
      reason: 'Tisch-Karte „Auf dem Tisch“ (markt-tisch)',
    );
    final tischRect = tester.getRect(tisch());
    expect(
      tischRect.top - wizzyRect.bottom,
      closeTo(24 * skala, 1.5),
      reason: 'Tisch-Karte 24 unter der Wizzy-Zeile',
    );
    expect(tischRect.left, closeTo(34 * skala, 1), reason: 'Tisch-Karte 34 außen');
    expect(tischRect.right, closeTo(breite - 34 * skala, 1));
    expect(
      tischRect.height,
      closeTo(194 * skala, 1.5),
      reason: 'Tisch-Karte: 22 + 150 (Inhalt) + 22 hoch',
    );
    final tischKasten = tester.widget<Container>(tisch());
    final tischDeko = tischKasten.decoration as BoxDecoration;
    expect(tischDeko.color, tischFarbe, reason: 'Tisch-Karte fast weiß (#FFFDF8)');
    expect(
      tischDeko.borderRadius,
      BorderRadius.circular(32 * skala),
      reason: 'Tisch-Karte Radius 32',
    );
    expect(
      tischDeko.boxShadow?.any(
        (s) => s.color == BilderbuchFarben.kartenRand && s.offset == const Offset(0, 6),
      ),
      isTrue,
      reason: 'Unterrand der Tisch-Karte 6 in #DCD5F7',
    );
    await erwarteFarbe(
      tester,
      Offset(tischRect.left + 40 * skala, tischRect.top + 8),
      tischFarbe,
      was: 'Tisch-Karte (#FFFDF8)',
    );
    final zeile = spielText(wechselgeld ? 'Wechselgeld' : 'Auf dem Tisch');
    expect(
      zeile.hitTestable(),
      findsOneWidget,
      reason: 'Zeile „${wechselgeld ? 'Wechselgeld' : 'Auf dem Tisch'}“ über der Summe',
    );
    pruefeSchrift(
      tester,
      zeile,
      was: 'Zeile über der Summe',
      familie: 'Nunito',
      gewicht: FontWeight.w800,
      groesse: 22,
      skala: skala,
      farbe: BilderbuchFarben.ink2,
    );
    final zeileRect = tester.getRect(zeile);
    expect(
      zeileRect.right,
      closeTo(tischRect.right - 26 * skala, 1.5),
      reason: 'Zeile rechtsbündig (Innenabstand 26)',
    );
    final erwarteteSumme = gelegt.fold(0, (s, w) => s + w);
    expect(
      summeText(tester),
      '$erwarteteSumme €',
      reason: 'Die Summe auf dem Tisch entspricht dem gelegten Geld',
    );
    pruefeSchrift(
      tester,
      summe(),
      was: 'Summe „${summeText(tester)}“',
      familie: 'Fredoka',
      gewicht: FontWeight.w700,
      groesse: 76,
      skala: skala,
      farbe: BilderbuchFarben.mintDunkel,
    );
    final summeRect = tester.getRect(summe());
    expect(
      summeRect.right,
      closeTo(tischRect.right - 26 * skala, 1.5),
      reason: 'Summe rechtsbündig (Innenabstand 26)',
    );
    expect(
      summeRect.top,
      greaterThanOrEqualTo(zeileRect.bottom - 1),
      reason: 'Summe unter der Zeile',
    );
    expect(
      summeRect.bottom,
      lessThanOrEqualTo(tischRect.bottom - 22 * skala + 1),
      reason: 'Summe innerhalb des Innenabstands der Karte',
    );
    // Kein gemaltes Münz-Symbol: das einzige „€“ gehört zur Summe.
    expect(
      find.descendant(of: tisch(), matching: find.text('€')),
      findsNothing,
      reason:
          'Auf dem Tisch liegt kein gemaltes Münz-Symbol (Konvention: kein '
          'Zeichnen)',
    );
    expect(hinweis(), findsNothing, reason: 'Kein Hinweis ohne Fehlversuch');
    // Das gelegte Geld: je Stück eine Spielgeld-Grafik in Legereihenfolge.
    final tischGeld = find.descendant(of: tisch(), matching: find.byType(Image));
    expect(
      tischGeld,
      findsNWidgets(gelegt.length),
      reason: 'Auf dem Tisch liegt jedes gelegte Stück als Grafik (${gelegt.length})',
    );
    var geldLinks = tischRect.left + 26 * skala;
    for (var i = 0; i < gelegt.length; i++) {
      final wert = gelegt[i];
      final stueckBild = tischGeld.at(i);
      await pruefeEuroGeld(
        tester,
        stueckBild,
        wert,
        skala,
        wo: 'Tisch',
        breite: wert == 1 ? 80 : wert == 2 ? 88 : 190,
      );
      // Der Layout-Platz des Stücks (SizedBox um Bild und Schatten; beim
      // gedrehten Schein der Kasten des gedrehten Bildes – das Bild selbst
      // hängt schief im Kasten, sein Rechteck ist kein Maß für den Abstand).
      final platz = tester.getRect(
        find.ancestor(of: stueckBild, matching: find.byType(SizedBox)).first,
      );
      expect(
        platz.left,
        greaterThanOrEqualTo(geldLinks - 1),
        reason: 'Geld in Legereihenfolge nebeneinander (Abstand 12)',
      );
      expect(
        platz.center.dy,
        closeTo(tischRect.top + 22 * skala + 75 * skala, 2),
        reason: 'Geld senkrecht mittig im Tisch (Inhalt 150)',
      );
      geldLinks = platz.right + 12 * skala - 1;
    }

    // Geld-Schlitten: die Stücke der Kasse in Reihen zu dreien, wie der
    // Entwurf 06 sie zeigt (`build.py`: `muenze_e1`, `muenze_e2`, `schein_5`
    // oben, `schein_10`, `schein_20` unten) – in der Reihe steigt der
    // Nennwert von links nach rechts, von Reihe zu Reihe ebenso; 40 über der
    // Tisch-Karte, Reihen mittig; Münze 100 (2 € 110), Schein 206 breit; Lücke
    // 18–24 in der Reihe, 18 zwischen den Reihen. Gelesen wird der Schlitten
    // in Bildschirm-Reihenfolge (oben nach unten, links nach rechts).
    final amBildschirm = geldStueckeAmBildschirm(tester);
    expect(
      amBildschirm.map((s) => s.$1).toList(),
      containsAll(<int>[1, 2, 5, 10, 20]),
      reason:
          'Der Geld-Schlitten hält Münzen 1/2 € und Scheine 5/10/20 € bereit '
          '(Klasse 1)',
    );
    final reihen = <List<Rect>>[[]];
    final reihenWerte = <List<int>>[[]];
    Rect? vorherige;
    for (final (wert, k, r) in amBildschirm) {
      expect(
        r.top,
        greaterThanOrEqualTo(tischRect.bottom + 40 * skala - 1),
        reason: 'Geld-Schlitten 40 unter der Tisch-Karte ($wert €)',
      );
      if (vorherige != null && (r.center.dy - vorherige.center.dy).abs() <= 1) {
        expect(
          r.left - vorherige.right,
          inInclusiveRange(17 * skala, 25 * skala),
          reason: 'Lücke 18 (Münzen) bzw. 24 (Scheine) zwischen den Stücken',
        );
        expect(
          wert,
          greaterThan(reihenWerte.last.last),
          reason:
              'In der Reihe steigt der Nennwert von links nach rechts (Entwurf '
              '06: oben 1 €, 2 €, 5 €; unten 10 €, 20 €) – gelesen: '
              '${reihenWerte.last} dann $wert',
        );
        reihen.last.add(r);
        reihenWerte.last.add(wert);
      } else {
        if (vorherige != null) {
          expect(
            wert,
            greaterThan(reihenWerte.last.last),
            reason:
                'Die nächste Reihe setzt den Schlitten mit dem größeren Nennwert '
                'fort (Entwurf 06: oben 1/2/5 €, unten 10/20 €) – gelesen: '
                '${reihenWerte.last} dann $wert',
          );
          reihen.add([]);
          reihenWerte.add([]);
        }
        reihen.last.add(r);
        reihenWerte.last.add(wert);
      }
      vorherige = r;
      if (euroAsset.containsKey(wert)) {
        await pruefeEuroGeld(
          tester,
          find.descendant(of: find.byKey(k), matching: bild(euroAsset[wert]!)),
          wert,
          skala,
          wo: 'Schlitten',
          breite: wert == 2 ? 110 : wert <= 1 ? 100 : 206,
          toleranz: wert <= 2 ? 12 : 30,
        );
      }
    }
    // Klasse 1: der Schlitten des Entwurfs – oben die Münzen 1 €, 2 € und der
    // 5-€-Schein, unten die Scheine 10 €, 20 € und (Kasse der Spiellogik,
    // unverändert) 50 € als Ersatzschein ohne Asset; die Reihenfolge ist im
    // Entwurf festgelegt (aufsteigend, Münzen oben, drei je Reihe), nicht dem
    // Zufall überlassen.
    expect(
      reihenWerte,
      <List<int>>[
        [1, 2, 5],
        [10, 20, 50],
      ],
      reason:
          'Geld-Schlitten aufsteigend wie im Entwurf 06 (oben 1/2/5 €, unten '
          '10/20/50 €; in der Reihe links klein, rechts groß)',
    );
    for (final reihe in reihen) {
      final links = reihe.map((r) => r.left).reduce(math.min);
      final rechts = reihe.map((r) => r.right).reduce(math.max);
      expect(
        ((links + rechts) / 2 - breite / 2).abs(),
        lessThanOrEqualTo(3),
        reason: 'Geld-Schlitten: Reihe mittig (justify-content:center)',
      );
    }
    for (var i = 1; i < reihen.length; i++) {
      final oben = reihen[i].map((r) => r.top).reduce(math.min);
      final unten = reihen[i - 1].map((r) => r.bottom).reduce(math.max);
      expect(
        oben - unten,
        inInclusiveRange(17 * skala - 1, 30 * skala + 1),
        reason: '18 zwischen den Reihen des Schlittens',
      );
    }

    // Knöpfe: „Zurück“ (weiß, 1 Teil) und „Bezahlen“ (Mint, 1,6 Teile), 20
    // Lücke, 34 außen, 40 unten, 96 hoch.
    expect(
      knopfZurueck().hitTestable(),
      findsOneWidget,
      reason: 'Knopf „Zurück“ (Geld zurücklegen)',
    );
    expect(knopfBezahlen().hitTestable(), findsOneWidget, reason: 'Knopf „Bezahlen“');
    final zr = tester.getRect(knopfZurueck());
    final bz = tester.getRect(knopfBezahlen());
    for (final (name, r) in <(String, Rect)>[('Zurück', zr), ('Bezahlen', bz)]) {
      expect(r.height, closeTo(96 * skala, 1), reason: 'Knopf „$name“ 96 hoch');
      expect(
        r.bottom,
        closeTo(hoehe - 40 * skala, 1),
        reason: 'Knopf „$name“ endet 40 über dem unteren Rand',
      );
    }
    expect(zr.left, closeTo(34 * skala, 1), reason: '„Zurück“ 34 vom linken Rand');
    expect(
      bz.right,
      closeTo(breite - 34 * skala, 1),
      reason: '„Bezahlen“ 34 vom rechten Rand',
    );
    expect(
      bz.left - zr.right,
      closeTo(20 * skala, 1),
      reason: 'Lücke 20 zwischen den Knöpfen',
    );
    expect(
      bz.width / zr.width,
      closeTo(1.6, 0.05),
      reason:
          'Breiten-Verhältnis „Zurück“ : „Bezahlen“ = 1 : 1,6 (Entwurf flex 1 / 1.6)',
    );
    final zurueckText = find.descendant(
      of: knopfZurueck(),
      matching: find.byType(Text),
    );
    final bezahlText = find.descendant(
      of: knopfBezahlen(),
      matching: find.byType(Text),
    );
    expect(
      tester.widgetList<Text>(zurueckText).map((t) => t.data).single,
      'Zurück',
      reason: 'Knopf heißt „Zurück“ (Entwurf)',
    );
    expect(
      tester.widgetList<Text>(bezahlText).map((t) => t.data).single,
      'Bezahlen',
      reason: 'Knopf heißt „Bezahlen“ (Entwurf)',
    );
    pruefeSchrift(
      tester,
      zurueckText,
      was: '„Zurück“',
      familie: 'Fredoka',
      gewicht: FontWeight.w700,
      groesse: 34,
      skala: skala,
      farbe: BilderbuchFarben.lilaDunkel,
    );
    pruefeSchrift(
      tester,
      bezahlText,
      was: '„Bezahlen“',
      familie: 'Fredoka',
      gewicht: FontWeight.w700,
      groesse: 34,
      skala: skala,
      farbe: BilderbuchFarben.karte,
    );
    expect(
      find.descendant(of: knopfZurueck(), matching: find.byType(Icon)),
      findsOneWidget,
      reason: '„Zurück“ trägt ein Symbol (Entwurf ICO_ZURUECK)',
    );
    expect(
      find.descendant(of: knopfBezahlen(), matching: find.byIcon(Icons.check)),
      findsOneWidget,
      reason: '„Bezahlen“ trägt den Haken (Entwurf ICO_KASSE)',
    );
    await erwarteFarbe(
      tester,
      Offset(zr.center.dx, zr.top + 6 * skala),
      BilderbuchFarben.karte,
      was: 'Knopf „Zurück“ (weiß)',
    );
    await erwarteFarbe(
      tester,
      Offset(bz.center.dx, bz.top + 6 * skala),
      BilderbuchFarben.mint,
      was: 'Knopf „Bezahlen“ (Mint)',
    );
    // Unterrand 8 unter dem Knopf (Bonbon-Knopf, Konvention „Knopf“): hier
    // liegt zusätzlich der weiche Schimmer der Knopffarbe darüber (30 %,
    // Unschärfe 24), daher Toleranz 20 – die Hintergrundfarbe des Tischs
    // (#C98B54) und die Knopffläche selbst (Weiß) lägen über 30 entfernt.
    await erwarteFarbe(
      tester,
      Offset(zr.center.dx, zr.bottom + 4),
      knobWeissRand,
      was: 'Unterrand von „Zurück“ (#D9D2F5)',
      toleranz: 20,
    );
    await erwarteFarbe(
      tester,
      Offset(bz.center.dx, bz.bottom + 4),
      BilderbuchFarben.mintDunkel,
      was: 'Unterrand von „Bezahlen“ (Mint-Dunkel)',
      toleranz: 20,
    );

    // Aufbau von oben nach unten: Kopfleiste, Markise, Waren, Balken, Wizzy/
    // Blase, Tisch, Schlitten, Knöpfe – nichts überlappt, alles vollständig
    // auf dem Bildschirm.
    final knopfOben = math.min(zr.top, bz.top);
    for (final (name, r) in <(String, Rect)>[
      ('Markise', markiseRect),
      ('Holzbalken', balkenRect),
      ('Wizzy', wizzyRect),
      ('Sprechblase', blaseRect),
      ('Tisch-Karte', tischRect),
      ('Knopf „Zurück“', zr),
      ('Knopf „Bezahlen“', bz),
    ]) {
      expect(r.left, greaterThanOrEqualTo(-0.5), reason: '$name beginnt am Bildschirm');
      expect(r.right, lessThanOrEqualTo(breite + 0.5), reason: '$name endet am Bildschirmrand');
      expect(r.top, greaterThanOrEqualTo(-0.5), reason: '$name beginnt am Bildschirm');
      expect(r.bottom, lessThanOrEqualTo(hoehe + 0.5), reason: '$name ist vollständig sichtbar');
    }
    expect(
      markiseRect.top,
      greaterThanOrEqualTo(kopfUnten - 1),
      reason: 'Markise unter der Kopfleiste',
    );
    expect(
      warenOben.every((t) => t >= markiseRect.bottom - 1),
      isTrue,
      reason: 'Waren unter der Markise',
    );
    expect(
      balkenRect.top,
      greaterThanOrEqualTo(schildUnten.first - 1),
      reason: 'Holzbalken unter den Waren',
    );
    expect(
      tischRect.top,
      greaterThanOrEqualTo(wizzyRect.bottom - 1),
      reason: 'Tisch unter der Wizzy-Zeile',
    );
    expect(
      knopfOben,
      greaterThanOrEqualTo(tischRect.bottom),
      reason: 'Knöpfe unter der Tisch-Karte',
    );
    for (final (_, k, _) in amBildschirm) {
      final r = tester.getRect(find.byKey(k));
      expect(
        r.bottom,
        lessThanOrEqualTo(knopfOben + 1),
        reason: 'Geld-Schlitten über den Knöpfen',
      );
    }
    expect(
      tester.takeException(),
      isNull,
      reason: 'Bei $mass darf nichts überlaufen',
    );
  }

  /// Prüft den Stapel-Vergleich (dritter Auftrag der Klasse-1-Runde) gegen
  /// den Entwurf: Wizzys Satz, zwei Stapel-Karten mit Äpfeln und Zahl auf dem
  /// Preisschild, Antwort-Blasen (weiße Pillen 128 hoch, Fredoka 700/52
  /// Tinte – Maße der Blasen aus `screens.css` `.blasen .antwort`) statt
  /// Tisch und Schlitten, 24 unter der Wizzy-Zeile, bündig mit der Waren-Reihe.
  Future<void> pruefeVergleich(WidgetTester tester, {required Size groesse}) async {
    final mass = '${groesse.width.toInt()}×${groesse.height.toInt()} dp';
    expect(tester.takeException(), isNull, reason: 'Bei $mass darf nichts überlaufen');
    final skala = BilderbuchSkala.fuer(groesse);
    final breite = groesse.width;
    final satz = satzVon(tester);
    expect(
      vergleichSatz.hasMatch(satz),
      isTrue,
      reason: 'Wizzys Satz zum Stapel-Vergleich – gelesen: „$satz“',
    );
    expect(tisch(), findsNothing, reason: 'Beim Stapel-Vergleich gibt es keinen Tisch');
    expect(stueckKey(1), findsNothing, reason: 'Beim Stapel-Vergleich gibt es keinen Geld-Schlitten');
    expect(knopfBezahlen(), findsNothing, reason: 'Beim Stapel-Vergleich gibt es keine Kasse');
    // Stapel-Karten: Äpfel als Grafik, Zahl auf dem Preisschild.
    for (final id in const ['markt-stapel-a', 'markt-stapel-b']) {
      final stapel = key(id);
      expect(stapel, findsOneWidget, reason: 'Stapel-Karte $id');
      expect(
        find.descendant(of: stapel, matching: bild(BilderbuchAssets.apfel)),
        findsWidgets,
        reason: 'Stapel-Karte $id zeigt Äpfel als Grafik aus assets/ui/',
      );
      expect(
        zahlMuster.hasMatch(schildZahl(tester, id)),
        isTrue,
        reason: 'Preisschild von $id zeigt die Anzahl',
      );
    }
    // Antwort-Blasen: 24 unter der Wizzy-Zeile, 40 außen, Lücke 18, 128 hoch,
    // weiß, Zahl Fredoka 700/52 Tinte.
    final blasen = antworten(tester);
    expect(
      blasen.length,
      inInclusiveRange(3, 4),
      reason: '3–4 Antwort-Blasen',
    );
    expect(
      inScreen(find.byType(AntwortBlase)),
      findsNWidgets(blasen.length),
      reason: 'Jede Antwort steht auf einer Antwort-Blase',
    );
    final wizzyRect = tester.getRect(bilderIn(screen(), BilderbuchAssets.wizzy));
    Rect? vorherige;
    for (var i = 0; i < blasen.length; i++) {
      final blase = antwort(i);
      expect(blase.hitTestable(), findsOneWidget, reason: 'Antwort-Blase $i');
      final r = tester.getRect(blase);
      expect(r.height, closeTo(128 * skala, 1), reason: 'Antwort-Blase 128 hoch');
      expect(
        r.top - wizzyRect.bottom,
        greaterThanOrEqualTo(24 * skala - 1),
        reason: 'Blasen 24 unter der Wizzy-Zeile',
      );
      if (i == 0) {
        // Der Entwurf 06 zeigt nur den Kassen-Stand; für die Antwort-Blasen
        // gelten Maße und Stil der Blasen des Entwurfs (128 hoch, Lücke 18,
        // Fredoka 700/52). Horizontal liegen sie bündig mit der Waren-Reihe
        // (60 außen), damit die Blasen mit den Stapel-Karten darüber fluchten.
        expect(
          r.left,
          closeTo(60 * skala, 1.5),
          reason: 'Erste Blase bündig mit der Waren-Reihe (60 außen)',
        );
      } else {
        expect(
          r.left - vorherige!.right,
          closeTo(18 * skala, 1.5),
          reason: 'Lücke 18 zwischen den Blasen',
        );
        expect(r.top, closeTo(vorherige.top, 0.5), reason: 'Blasen in einer Reihe');
      }
      if (i == blasen.length - 1) {
        expect(
          r.right,
          closeTo(breite - 60 * skala, 1.5),
          reason: 'Letzte Blase bündig mit der Waren-Reihe (60 außen)',
        );
      }
      vorherige = r;
      pruefeSchrift(
        tester,
        find.descendant(of: blase, matching: find.byType(Text)),
        was: 'Zahl auf Blase $i',
        familie: 'Fredoka',
        gewicht: FontWeight.w700,
        groesse: 52,
        skala: skala,
        farbe: BilderbuchFarben.ink,
      );
      await erwarteFarbe(
        tester,
        Offset(r.center.dx, r.top + 6 * skala),
        BilderbuchFarben.karte,
        was: 'Antwort-Blase $i (weiß)',
      );
    }
    expect(tester.takeException(), isNull, reason: 'Bei $mass darf nichts überlaufen');
  }

  /// Konvention „Nichts darf überlaufen“ für die Stapel-Karten (Stapel-
  /// Vergleich und Teilen): Jeder Apfel liegt in der Bildfläche seiner Karte
  /// – zwischen der Oberkante der Karte und der Unterkante der Bildfläche
  /// (10 über dem Preisschild) – und überlappt weder das Preisschild noch
  /// ragt er seitlich heraus. Ein `Wrap` meldet keinen Überlauf an Flutter;
  /// sichtbar wären die Äpfel aber außerhalb der Karte (oben im Sand, unten
  /// hinter dem Schild).
  void pruefeStapelOhneUeberlauf(WidgetTester tester, String id, double skala) {
    final stapel = key(id);
    expect(stapel, findsOneWidget, reason: 'Stapel-Karte $id');
    final karte = tester.getRect(stapel);
    final schild = tester.getRect(
      find.descendant(of: stapel, matching: find.byType(PreisSchild)),
    );
    final bildFlaecheUnten = schild.top - BilderbuchMasse.wareGap * skala;
    final aepfel = find.descendant(of: stapel, matching: bild(BilderbuchAssets.apfel));
    expect(aepfel, findsWidgets, reason: 'Stapel-Karte $id zeigt Äpfel als Grafik');
    for (var i = 0; i < aepfel.evaluate().length; i++) {
      final r = tester.getRect(aepfel.at(i));
      final lage = 'Apfel $i: $r, Karte: $karte, Preisschild: $schild';
      expect(
        r.top,
        greaterThanOrEqualTo(karte.top - 0.5),
        reason: '$id: Ein Apfel ragt über die Oberkante der Stapel-Karte '
            '(Überlauf der Bildfläche) – $lage',
      );
      expect(
        r.bottom,
        lessThanOrEqualTo(bildFlaecheUnten + 0.5),
        reason: '$id: Ein Apfel ragt unter die Bildfläche der Stapel-Karte '
            '(Überlauf Richtung Preisschild) – $lage',
      );
      expect(
        r.overlaps(schild),
        isFalse,
        reason: '$id: Ein Apfel überlappt das Preisschild – $lage',
      );
      expect(
        r.left,
        greaterThanOrEqualTo(karte.left - 0.5),
        reason: '$id: Ein Apfel ragt seitlich aus der Stapel-Karte – $lage',
      );
      expect(
        r.right,
        lessThanOrEqualTo(karte.right + 0.5),
        reason: '$id: Ein Apfel ragt seitlich aus der Stapel-Karte – $lage',
      );
    }
  }

  /// Alle tapparen Flächen des Mathe-Markts (InkWell, GestureDetector,
  /// Knöpfe) mit Größe.
  List<(String, Size)> alleTouchFlaechen(WidgetTester tester) {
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
      for (final element in inScreen(find.byType(typ)).evaluate()) {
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
      reason: '$wann: Touch-Ziel $name fehlt',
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

  /// Jede weitere tappbare Fläche des Mathe-Markts ist mindestens 72 dp
  /// breit und hoch.
  void pruefeAlleFlaechen(WidgetTester tester, String wann) {
    for (final (name, size) in alleTouchFlaechen(tester)) {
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
  }

  /// Touch-Ziele der Kopfleiste und der Sprechblase – in jedem Zustand.
  void pruefeGemeinsameZiele(WidgetTester tester, String wann) {
    pruefeZiel(tester, zurueckKnopf(), wann, 'touch-zurueck');
    pruefeZiel(tester, tonKnopf(), wann, 'touch-ton');
    pruefeZiel(tester, spruch(), wann, 'markt-spruch (Sprechblase)');
  }

  /// Touch-Ziele im Kassen-Zustand: Kopfleiste, Sprechblase, jedes Geldstück
  /// des Schlittens, „Zurück“ und „Bezahlen“ plus jede weitere Fläche ≥ 72 dp.
  void pruefeTouchZieleKasse(WidgetTester tester, String wann) {
    pruefeGemeinsameZiele(tester, wann);
    for (final (wert, k) in geldStuecke(tester)) {
      pruefeZiel(tester, find.byKey(k), wann, 'Geldstück $wert € ($k)');
    }
    pruefeZiel(tester, knopfZurueck(), wann, 'markt-zuruecklegen');
    pruefeZiel(tester, knopfBezahlen(), wann, 'markt-bezahlen');
    pruefeAlleFlaechen(tester, wann);
  }

  setUpAll(ladeBilderbuchSchriften);

  // ---- Kriterium 1: Öffnet sich gemäß Entwurf 06 mit Markise und Waren --

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP6-1a: App starten → Karte „Mathe-Markt“ → Markt 06 mit Markise, '
      'Waren mit Preisschild, Wizzy-Sprechblase, Tisch und Geld-Schlitten; '
      'Zurück-Knopf führt zum Home ($name dp, echte App)',
      (tester) async {
        await starteApp(tester, groesse);
        expect(screen(), findsNothing);
        pruefeZiel(tester, find.byKey(homeMarkt).hitTestable(), 'Home', 'home-markt');
        expect(
          find.text('Mathe-Markt'),
          findsOneWidget,
          reason: 'Karte „Mathe-Markt“ auf dem Home-Screen',
        );

        await oeffneMarkt(tester);
        // Bildschirmfoto für den Owner (kein Kriterium) – vor den Prüfungen,
        // damit das Bild auch bei einem abweichenden Stand entsteht.
        await bildschirmfoto(tester, 'ap6-markt-start-$name');
        await pruefeMarktKasse(
          tester,
          groesse: groesse,
          gelegt: const [],
          wechselgeld: false,
        );

        // Zurück-Knopf: zurück zum Home-Screen, von dort wieder hinein.
        await tester.tap(zurueckKnopf());
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          if (find.byKey(homeMarkt).hitTestable().evaluate().isNotEmpty) {
            break;
          }
        }
        // Der Routenwechsel (300 ms) muss abschließen, bevor der Markt aus
        // dem Baum verschwindet.
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 400));
        erwarteHomeScreen(tester);
        expect(screen(), findsNothing, reason: 'Zurück schließt den Mathe-Markt');
        expect(zurueckKnopf(), findsNothing);
        await oeffneMarkt(tester);
        expect(screen().hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 1 (Entwurf): Regal mit drei Waren, Satz nennt zwei -----

  // Entwurf 06 (`build.py`, Abschnitt „06 Mathe-Markt“): Über dem Holzbalken
  // stehen drei verschiedene Waren mit Preisschild – Apfel (2 €), Ball (5 €),
  // Buch (8 €) – und Wizzys Satz lautet „Ich nehme den **Ball** und das
  // **Buch**. Wie viel kostet das?“: Das Kind sucht die zwei genannten Waren
  // im Regal, liest ihre Preisschilder und rechnet sie zusammen; die dritte
  // Ware bleibt stehen. Ein Satz, der dieselbe Ware zweimal nennt („Ich nehme
  // den Apfel und den Apfel“), und ein Regal ohne die dritte Ware entsprechen
  // nicht dem Entwurf.
  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP6-1c: Das Regal zeigt Apfel, Ball und Buch mit Preisschild wie im '
      'Entwurf 06, Wizzys Satz nennt zwei verschiedene davon – der erste '
      'Auftrag ist über die Preisschilder der genannten Waren lösbar '
      '($name dp)',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffneMarkt(tester);
        final satz = satzVon(tester);
        final kunde = kundenSatz.firstMatch(satz);
        expect(
          kunde,
          isNotNull,
          reason:
              'Der erste Auftrag ist der Kunde (Entwurf: „Ich nehme den Ball '
              'und das Buch. Wie viel kostet das?“) – gelesen: „$satz“',
        );

        // Regal: die drei Waren des Entwurfs, jede mit Grafik und Preisschild.
        final regal = waren(tester);
        final regalText = regal.map((w) => '${warenNamen[w.$2] ?? w.$2} ${w.$3}').toList();
        expect(
          regal.map((w) => w.$2).toSet(),
          containsAll(warenNamen.keys),
          reason:
              'Das Regal zeigt Apfel, Ball und Buch mit Preisschild (Entwurf '
              '06: drei Waren über dem Holzbalken) – gefunden: $regalText',
        );
        for (final (index, _, schild) in regal) {
          expect(
            preisMuster.hasMatch(schild),
            isTrue,
            reason: 'Preisschild der Ware $index zeigt „N €“ – gefunden: „$schild“',
          );
        }

        // Satz: zwei verschiedene Waren, beide im Regal, beide hervorgehoben.
        expect(
          kunde!.group(2),
          isNot(kunde.group(4)),
          reason:
              'Wizzys Satz nennt zwei verschiedene Waren (Entwurf: „Ich nehme '
              'den Ball und das Buch.“) – gelesen: „$satz“',
        );
        final namen = genannteWaren(satz);
        for (final n in namen) {
          expect(
            regal.where((w) => warenNamen[w.$2] == n),
            hasLength(1),
            reason:
                'Die genannte Ware „$n“ steht genau einmal im Regal (ein '
                'eindeutiges Preisschild) – gefunden: $regalText',
          );
        }
        expect(
          akzenteVon(tester),
          namen,
          reason: 'Genau die zwei genannten Waren sind im Satz hervorgehoben',
        );
        expect(
          regal.length,
          greaterThan(namen.length),
          reason:
              'Neben den genannten Waren steht eine weitere im Regal (Entwurf: '
              'drei Waren, zwei davon im Auftrag) – gefunden: $regalText',
        );

        // Lösbar wie im Entwurf: Summe der Preisschilder der genannten Waren
        // hinlegen, die Kasse klingelt.
        final ziel = kundenZiel(tester, satz);
        expect(ziel, inInclusiveRange(2, 20), reason: 'Start bei Klasse 1: Zahlenraum 20');
        await legeBetragHin(tester, ziel);
        expect(summeText(tester), '$ziel €');
        await tippeBezahlen(tester);
        expect(
          find.text('Super! Die Kasse klingelt!').hitTestable(),
          findsOneWidget,
          reason: 'Der Betrag der genannten Waren lässt die Kasse klingeln',
        );
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 1 (Ablauf): Kind kauft ein ------------------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP6-1b: Wizzys Satz und Preisschilder lesen → zu wenig Geld: Kasse '
      'drücken → Hinweis in Orange, derselbe Auftrag → „Zurück“ räumt ab → '
      'richtiger Betrag → Kasse klingelt → Wechselgeld-Auftrag → Stapel-'
      'Vergleich mit Antwort-Blasen → Runde zu Ende → „Fertig“ → Home '
      '($name dp)',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffneMarkt(tester);

        // Erster Auftrag: Kunde – zwei Waren, Preise von den Schildern.
        final satz = satzVon(tester);
        expect(
          kundenSatz.hasMatch(satz),
          isTrue,
          reason: 'Der Einstieg ist das Zusammenzählen zweier Preise (gelesen: „$satz“)',
        );
        final ziel = kundenZiel(tester, satz);
        expect(ziel, inInclusiveRange(2, 20), reason: 'Start bei Klasse 1: Zahlenraum 20');
        expect(summeText(tester), '0 €', reason: 'Der Tisch ist anfangs leer');

        // Zu wenig: 1 € hinlegen und die Kasse drücken – freundlicher
        // Hinweis in Orange statt der Zeile, die Summe in Orange, derselbe
        // Auftrag bleibt gestellt (kein Rot, kein X, kein Abzug).
        await tippeStueck(tester, 1);
        expect(summeText(tester), '1 €', reason: 'Erste Münze liegt auf dem Tisch');
        await tippeBezahlen(tester);
        expect(
          hinweis().hitTestable(),
          findsOneWidget,
          reason: 'Nach einem falschen Betrag steht der Hinweis auf dem Tisch',
        );
        expect(find.text('Fast! Zähl die Münzen nochmal.'), findsOneWidget);
        expect(
          spielText('Auf dem Tisch'),
          findsNothing,
          reason: 'Der Hinweis ersetzt die Zeile „Auf dem Tisch“',
        );
        expect(
          stilVon(tester, find.text('Fast! Zähl die Münzen nochmal.')).color,
          BilderbuchFarben.orange,
          reason: 'Der Hinweis ist orange (freundlich, kein Rot)',
        );
        expect(
          stilVon(tester, summe()).color,
          BilderbuchFarben.orange,
          reason: 'Die Summe erscheint nach einem falschen Betrag in Orange',
        );
        expect(satzVon(tester), satz, reason: 'Dieselbe Aufgabe bleibt gestellt (kein Punktabzug)');
        expect(lob(), findsNothing, reason: 'Nur der richtige Betrag lässt die Kasse klingeln');
        expect(find.byIcon(Icons.close), findsNothing, reason: 'Kein rotes X, keine Bestrafung');
        // Die Münze auf dem Tisch dekodieren lassen, bevor das Foto entsteht.
        await ladeBilder(tester);
        await bildschirmfoto(tester, 'ap6-markt-hinweis-$name');

        // „Zurück“ räumt den Tisch ab – ein freundlicher Neustart.
        await tippeZurueck(tester);
        expect(summeText(tester), '0 €', reason: '„Zurück“ räumt den Tisch ab');
        expect(
          find.descendant(of: tisch(), matching: find.byType(Image)),
          findsNothing,
          reason: 'Nach „Zurück“ liegt kein Geld mehr auf dem Tisch',
        );
        expect(hinweis(), findsNothing, reason: 'Der Hinweis verschwindet mit dem zurückgelegten Geld');
        expect(find.text('Auf dem Tisch'), findsOneWidget);

        // Richtiger Betrag: gierig legen wie ein Kind, die Summe wächst mit
        // jedem Stück (jedes als Spielgeld-Grafik in Legereihenfolge auf dem
        // Tisch – der Entwurfs-Stand 13 € steht in AP6-2); dann die Kasse –
        // das Lob, danach der nächste Auftrag.
        final gelegt = await legeBetragHin(tester, ziel);
        expect(summeText(tester), '$ziel €', reason: 'Die Tisch-Summe zeigt den gelegten Betrag');
        await ladeBilder(tester);
        final tischGeld = find.descendant(of: tisch(), matching: find.byType(Image));
        expect(tischGeld, findsNWidgets(gelegt.length), reason: 'Jedes gelegte Stück liegt als Grafik auf dem Tisch');
        for (var i = 0; i < gelegt.length; i++) {
          expect(
            assetVon(tester.widget<Image>(tischGeld.at(i))),
            euroAsset[gelegt[i]],
            reason: 'Gelegtes Stück ${i + 1} ist die echte ${gelegt[i]}-€-Grafik',
          );
        }
        await tippeBezahlen(tester);
        expect(
          lob().hitTestable(),
          findsOneWidget,
          reason: 'Die Kasse klingelt (Lob-Zeile markt-lob)',
        );
        expect(find.text('Super! Die Kasse klingelt!'), findsOneWidget);
        expect(hinweis(), findsNothing, reason: 'Der Hinweis verschwindet mit dem Erfolg');

        // Nach dem Lob steht der zweite Auftrag (Verkäufer): ein Schein, die
        // Ware mit Preisschild, „Wechselgeld“ auf dem Tisch.
        await tester.pump(lobDauer);
        expect(lob(), findsNothing, reason: 'Das Lob weicht dem nächsten Auftrag');
        expect(summeText(tester), '0 €', reason: 'Der Tisch ist für den nächsten Auftrag leer');
        final wechsel = wechselSatz.firstMatch(satzVon(tester));
        expect(
          wechsel,
          isNotNull,
          reason:
              'Der zweite Auftrag ist der Verkäufer („… und zahle mit N €. Wie '
              'viel Wechselgeld bekomme ich?“) – gelesen: „${satzVon(tester)}“',
        );
        expect(
          akzenteVon(tester),
          contains('${wechsel!.group(3)} €'),
          reason: 'Der Schein, mit dem gezahlt wird, ist im Satz hervorgehoben',
        );
        await ladeBilder(tester);
        await pruefeMarktKasse(
          tester,
          groesse: groesse,
          gelegt: const [],
          wechselgeld: true,
        );

        // Dritter Auftrag (Stapel-Vergleich, Issue #7 zweistufig): Schritt 1
        // zeigt nur die Stapel-Frage und die beiden Stapel – keine Antwort-
        // Blasen, keine Kasse; erst die Wahl des größeren Stapels bringt die
        // Blasen (Schritt 2).
        await loeseAuftrag(tester);
        expect(lob(), findsNothing);
        expect(
          vergleichStapelwahlSatz.hasMatch(satzVon(tester)),
          isTrue,
          reason:
              'Der dritte Auftrag ist der Stapel-Vergleich – Schritt 1 mit nur '
              'der Stapel-Frage – gelesen: „${satzVon(tester)}“',
        );
        expect(
          antwort(0),
          findsNothing,
          reason: 'In Schritt 1 des Stapel-Vergleichs gibt es keine Antwort-Blasen',
        );
        expect(knopfBezahlen(), findsNothing, reason: 'Beim Stapel-Vergleich gibt es keine Kasse');
        expect(key('markt-stapel-a'), findsOneWidget, reason: 'Stapel-Karte A');
        expect(key('markt-stapel-b'), findsOneWidget, reason: 'Stapel-Karte B');
        await ladeBilder(tester);
        await bildschirmfoto(tester, 'ap6-markt-vergleich-schritt1-$name');
        await waehleGroesserenStapel(tester);
        expect(lob(), findsNothing, reason: 'Die Stapelwahl allein löst den Auftrag nicht');
        await ladeBilder(tester);
        await bildschirmfoto(tester, 'ap6-markt-vergleich-$name');
        await pruefeVergleich(tester, groesse: groesse);
        // Falsche Blase: freundlich, dieselbe Frage bleibt; richtige Blase:
        // Lob.
        final ergebnis = int.parse(schildZahl(tester, 'markt-stapel-a')) -
            int.parse(schildZahl(tester, 'markt-stapel-b'));
        expect(ergebnis, greaterThan(0), reason: 'Der erste Stapel hat mehr Äpfel');
        final falsch = antworten(tester).firstWhere((a) => a.$2 != ergebnis);
        await tester.tap(antwort(falsch.$1).hitTestable());
        await tester.pump(const Duration(milliseconds: 120));
        expect(lob(), findsNothing, reason: 'Eine falsche Blase löst den Auftrag nicht');
        expect(
          vergleichSatz.hasMatch(satzVon(tester)),
          isTrue,
          reason: 'Dieselbe Frage bleibt gestellt',
        );
        await loeseAuftrag(tester);

        // Die letzten zwei Aufträge (Kunde, Verkäufer) → Rundenende; „Fertig“
        // führt zurück zum Home-Screen (Rundenende bis AP9 im bisherigen Look).
        await loeseAuftrag(tester);
        await loeseAuftrag(tester);
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          rundenEnde().hitTestable(),
          findsOneWidget,
          reason: 'Rundenende nach fünf Aufträgen',
        );
        await tester.tap(key('markt-fertig').hitTestable());
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 400));
          if (find.byKey(homeMarkt).hitTestable().evaluate().isNotEmpty) break;
        }
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 400));
        erwarteHomeScreen(tester);
        expect(screen(), findsNothing, reason: '„Fertig“ schließt den Mathe-Markt');
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 2: Tisch zeigt Summe und Münzen/Scheine ----------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP6-2: Geld-Schlitten zeigt Spielgeld-Grafiken (1 €, 2 € als Münzen, '
      '5/10/20 € als Scheine, keine gemalten Chips) → 10 €, 2 €, 1 € legen → '
      'Tisch zeigt „13 €“ mit Schein und Münzen als Grafiken → „Zurück“ '
      'leert den Tisch ($name dp)',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffneMarkt(tester);
        final skala = BilderbuchSkala.fuer(groesse);

        // Schlitten: je Nennwert die Spielgeld-Grafik, kein Ziffer-Chip.
        for (final wert in const [1, 2, 5, 10, 20]) {
          final stueck = stueckKey(wert);
          expect(
            stueck,
            findsOneWidget,
            reason: 'Geldstück $wert € liegt im Geld-Schlitten',
          );
          await pruefeEuroGeld(
            tester,
            find.descendant(of: stueck, matching: bild(euroAsset[wert]!)),
            wert,
            skala,
            wo: 'Schlitten',
            breite: wert == 2 ? 110 : wert == 1 ? 100 : 206,
            toleranz: wert <= 2 ? 12 : 30,
          );
          expect(
            find.descendant(of: stueck, matching: find.text('$wert')),
            findsNothing,
            reason: 'Geldstück $wert € ist kein gemalter Chip mit Ziffer',
          );
        }

        // Legen wie im Entwurf: 10 €, 2 €, 1 € – die Summe wächst sichtbar,
        // jedes Stück liegt als Grafik auf dem Tisch.
        await tippeStueck(tester, 10);
        expect(summeText(tester), '10 €');
        await tippeStueck(tester, 2);
        expect(summeText(tester), '12 €');
        await tippeStueck(tester, 1);
        expect(summeText(tester), '13 €', reason: 'Tisch-Summe nach 10 + 2 + 1');
        await ladeBilder(tester);
        final tischGeld = find.descendant(of: tisch(), matching: find.byType(Image));
        expect(tischGeld, findsNWidgets(3), reason: 'Drei Geldstücke als Grafiken auf dem Tisch');
        expect(
          assetVon(tester.widget<Image>(tischGeld.at(0))),
          BilderbuchAssets.schein10,
          reason: 'Erstes Stück: 10-€-Schein',
        );
        expect(
          assetVon(tester.widget<Image>(tischGeld.at(1))),
          BilderbuchAssets.muenzeE2,
          reason: 'Zweites Stück: 2-€-Münze',
        );
        expect(
          assetVon(tester.widget<Image>(tischGeld.at(2))),
          BilderbuchAssets.muenzeE1,
          reason: 'Drittes Stück: 1-€-Münze',
        );
        await bildschirmfoto(tester, 'ap6-markt-tisch-13-$name');
        await pruefeMarktKasse(
          tester,
          groesse: groesse,
          gelegt: const [10, 2, 1],
          wechselgeld: false,
        );

        // „Zurück“: Tisch leer, Summe 0 €, kein Geld mehr als Grafik.
        await tippeZurueck(tester);
        expect(summeText(tester), '0 €');
        expect(tischGeld, findsNothing, reason: 'Nach „Zurück“ liegt kein Geld auf dem Tisch');
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 3: Golden 06_mathe_markt, beide Größen, kein Überlauf ---

  // Pixel-stabil über die Seed-Seam `marktSeed` (wie `schatzSeed`, AP5); der
  // Pixel-Vergleich läuft projektweit nur mit GOLDENS=1, die Referenz liegt
  // in `test/abnahme/goldens/ap6_mathe_markt_<größe>.png`.
  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP6-3: Golden 06_mathe_markt $name dp (erster Auftrag, über die echte '
      'App) – grün, kein Überlauf',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffneMarkt(tester);
        expect(
          tester.takeException(),
          isNull,
          reason: 'Kein Überlauf bei $name dp',
        );
        expect(screen().hitTestable(), findsOneWidget);

        // Bildschirmfoto für den Owner (kein Kriterium) – vor dem Vergleich,
        // damit das Bild auch bei einem abweichenden Stand entsteht.
        await bildschirmfoto(tester, 'ap6-markt-start-$name');

        // Pixel-Golden (projektweiter Standard: läuft mit GOLDENS=1, Erzeugung
        // mit `flutter test --dart-define=GOLDENS=1 --update-goldens
        // test/abnahme/ap6_mathe_markt_abnahme_test.dart`).
        if (goldensAn) {
          await expectLater(
            find.byType(LernolinoApp),
            matchesGoldenFile('goldens/ap6_mathe_markt_$name.png'),
          );
        }
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // „Kein Überlauf“ gilt für jeden Zustand des Screens 06, nicht nur für
  // den Golden-Zustand: Beim Stapel-Vergleich und beim Teilen zeigen die
  // Stapel-Karten bis zu zwölf Äpfel in einer Bildfläche von 150 dp – ab
  // zehn Äpfeln werden es vier Reihen (4 × 44 + 3 × 4 = 188 dp), die letzte
  // ragt unter die Bildfläche und hinter das Preisschild. Mit vorbelegter
  // Klasse 3 (Seam `progressController`) liegen sowohl der Stapel-Vergleich
  // (dritter Auftrag, Anzahlen bis 300 → zwölf gezeigte Äpfel) als auch das
  // Teilen (fünfter Auftrag) in derselben Runde.
  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP6-3b: Kein Überlauf im Stapel-Vergleich und beim Teilen – die Äpfel '
      'bleiben in ihrer Stapel-Karte ($name dp, Klasse 3 vorbelegt)',
      (tester) async {
        stelleGroesseEin(tester, groesse);
        final skala = BilderbuchSkala.fuer(groesse);
        final controller = ProgressController(
          initialState: const ProgressState(
            lernstand: Lernstand(klasse: 3),
          ),
        );
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          LernolinoApp(progressController: controller, marktSeed: marktSeed),
        );
        await tester.pump(const Duration(milliseconds: 400));
        erwarteHomeScreen(tester);
        await ladeBilder(tester);
        await oeffneMarkt(tester);

        // Aufträge 1–2 lösen → dritter Auftrag ist der Stapel-Vergleich
        // (Issue #7: startet in Schritt 1 mit nur der Stapel-Frage; die
        // Stapel-Karten mit ihren Äpfeln stehen schon hier).
        await loeseAuftrag(tester);
        await loeseAuftrag(tester);
        expect(
          vergleichStapelwahlSatz.hasMatch(satzVon(tester)),
          isTrue,
          reason:
              'Der dritte Auftrag ist der Stapel-Vergleich (Schritt 1) – '
              'gelesen: „${satzVon(tester)}“',
        );
        await ladeBilder(tester);
        pruefeStapelOhneUeberlauf(tester, 'markt-stapel-a', skala);
        pruefeStapelOhneUeberlauf(tester, 'markt-stapel-b', skala);

        // Aufträge 3–4 lösen → fünfter Auftrag (Klasse 3) ist das Teilen.
        await loeseAuftrag(tester);
        await loeseAuftrag(tester);
        expect(
          teilSatz.hasMatch(satzVon(tester)),
          isTrue,
          reason:
              'Der fünfte Auftrag ist das Teilen – gelesen: '
              '„${satzVon(tester)}“',
        );
        await ladeBilder(tester);
        pruefeStapelOhneUeberlauf(tester, 'markt-teilen-aepfel', skala);
        expect(tester.takeException(), isNull, reason: 'Bei $name dp darf nichts überlaufen');
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 4: Touch-Ziele ≥ 72 dp ---------------------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP6-4: Home-Karte, Zurück-Knopf, Lautsprecher, Sprechblase, Geld-'
      'Stücke, „Zurück“/„Bezahlen“, Antwort-Blasen und alle Touch-Flächen des '
      'Mathe-Markts sind bei $name dp mindestens 72 dp groß – frisch, im '
      'Hinweis-Zustand, im Lob-Zustand, beim Stapel-Vergleich und am '
      'Rundenende',
      (tester) async {
        await starteApp(tester, groesse);
        pruefeZiel(tester, find.byKey(homeMarkt).hitTestable(), 'Home', 'home-markt');
        await oeffneMarkt(tester);
        pruefeTouchZieleKasse(tester, 'Kassen-Zustand frisch ($name)');

        // Auch während ein Geldstück gedrückt wird (es schrumpft kurz) bleibt
        // die Fläche 72 dp – der Knopf bleibt groß genug.
        final gesten = await tester.startGesture(tester.getCenter(stueckKey(1)));
        await tester.pump(const Duration(milliseconds: 200));
        pruefeZiel(tester, stueckKey(1), 'Geldstück gedrückt ($name)', 'markt-muenze-1');
        await gesten.up();
        await tester.pump(const Duration(milliseconds: 200));

        // Falscher Betrag: Hinweis-Zustand, alles bleibt Touch-Ziel.
        await tippeStueck(tester, 1);
        await tippeBezahlen(tester);
        expect(hinweis(), findsOneWidget);
        pruefeTouchZieleKasse(tester, 'Hinweis-Zustand ($name)');
        await tippeZurueck(tester);

        // Richtiger Betrag: Lob-Zustand (Tisch leer, Kasse klingelt).
        final ziel = kundenZiel(tester, satzVon(tester));
        await legeBetragHin(tester, ziel);
        await tippeBezahlen(tester);
        expect(lob(), findsOneWidget);
        pruefeGemeinsameZiele(tester, 'Lob-Zustand ($name)');
        pruefeZiel(tester, knopfZurueck(), 'Lob-Zustand ($name)', 'markt-zuruecklegen');
        pruefeZiel(tester, knopfBezahlen(), 'Lob-Zustand ($name)', 'markt-bezahlen');
        pruefeAlleFlaechen(tester, 'Lob-Zustand ($name)');
        await tester.pump(lobDauer);

        // Verkäufer-Auftrag: derselbe Kassen-Aufbau.
        pruefeTouchZieleKasse(tester, 'Wechselgeld-Auftrag ($name)');

        // Stapel-Vergleich (Issue #7): In Schritt 1 sind die Tap-Flächen um
        // die beiden Stapel-Karten Touch-Ziele (≥ 72 dp), Blasen gibt es
        // nicht; nach der Wahl des größeren Stapels (Schritt 2) sind die
        // Antwort-Blasen Touch-Ziele.
        await loeseAuftrag(tester);
        expect(vergleichStapelwahlSatz.hasMatch(satzVon(tester)), isTrue);
        expect(antwort(0), findsNothing, reason: 'Schritt 1: keine Antwort-Blasen');
        pruefeGemeinsameZiele(tester, 'Stapel-Vergleich, Schritt 1 ($name)');
        pruefeZiel(
          tester,
          inScreen(find.byKey(const ValueKey<String>('touch-stapel-markt-a'))),
          'Stapel-Vergleich, Schritt 1 ($name)',
          'touch-stapel-markt-a',
        );
        pruefeZiel(
          tester,
          inScreen(find.byKey(const ValueKey<String>('touch-stapel-markt-b'))),
          'Stapel-Vergleich, Schritt 1 ($name)',
          'touch-stapel-markt-b',
        );
        pruefeZiel(tester, key('markt-stapel-a'), 'Stapel-Vergleich, Schritt 1 ($name)', 'markt-stapel-a');
        pruefeZiel(tester, key('markt-stapel-b'), 'Stapel-Vergleich, Schritt 1 ($name)', 'markt-stapel-b');
        pruefeAlleFlaechen(tester, 'Stapel-Vergleich, Schritt 1 ($name)');
        await waehleGroesserenStapel(tester);
        expect(antwort(0), findsOneWidget);
        pruefeGemeinsameZiele(tester, 'Stapel-Vergleich, Schritt 2 ($name)');
        final blasen = blasenTouchKeys();
        expect(blasen, findsNWidgets(antworten(tester).length), reason: 'Jede Antwort-Blase hat ihr Touch-Key');
        for (var i = 0; i < blasen.evaluate().length; i++) {
          pruefeZiel(tester, blasen.at(i), 'Stapel-Vergleich ($name)', 'touch-antwort-markt-$i');
        }
        pruefeAlleFlaechen(tester, 'Stapel-Vergleich ($name)');

        // Runde zu Ende spielen: „Nochmal“ und „Fertig“ ≥ 72 dp.
        await loeseAuftrag(tester);
        await loeseAuftrag(tester);
        await loeseAuftrag(tester);
        await tester.pump(const Duration(milliseconds: 300));
        expect(rundenEnde().hitTestable(), findsOneWidget);
        pruefeZiel(tester, key('markt-nochmal'), 'Rundenende ($name)', 'markt-nochmal');
        pruefeZiel(tester, key('markt-fertig'), 'Rundenende ($name)', 'markt-fertig');
        pruefeAlleFlaechen(tester, 'Rundenende ($name)');
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}

/// Dekodierte Geld-Grafik (RGBA, unprämultipliziert) mit Pixelzugriff an
/// relativen Stellen (0..1, 0..1) – so wie `BoxFit.contain` sie in ihr
/// rechteckiges Bild-Widget legt.
class _Vorlage {
  _Vorlage(this.breite, this.hoehe, this.bytes);

  final int breite;
  final int hoehe;
  final Uint8List bytes;

  /// Farbe der PNG an der relativen Stelle ([u], [v]).
  Color an(double u, double v) {
    final x = (u * breite).floor().clamp(0, breite - 1);
    final y = (v * hoehe).floor().clamp(0, hoehe - 1);
    final i = (y * breite + x) * 4;
    return Color.fromARGB(bytes[i + 3], bytes[i], bytes[i + 1], bytes[i + 2]);
  }

  /// Alpha (0..255) am Pixel ([x], [y]).
  int alpha(int x, int y) => bytes[(y * breite + x) * 4 + 3];

  /// Halbmesser der opaken Scheibe der Münz-Grafik relativ zur Breite der
  /// PNG (0..0,5): entlang der Mittelachse von links und rechts sowie von
  /// oben und unten bis zum ersten opaken Pixel (Alpha > 200) – die Scheibe
  /// füllt das quadratische Bild nicht bis zum Rand, außen bleibt ein
  /// transparenter Rand (Schattenfreiheit).
  late final double opakerRadius = () {
    int ersterOpaker(List<int> alphaWerte) =>
        alphaWerte.indexWhere((a) => a > 200);
    // Randabstände entlang der Mittelachsen: links, rechts, oben, unten.
    final y = hoehe ~/ 2;
    final x = breite ~/ 2;
    final links = ersterOpaker([for (var i = 0; i < breite; i++) alpha(i, y)]);
    final rechts = ersterOpaker([for (var i = breite - 1; i >= 0; i--) alpha(i, y)]);
    final oben = ersterOpaker([for (var i = 0; i < hoehe; i++) alpha(x, i)]);
    final unten = ersterOpaker([for (var i = hoehe - 1; i >= 0; i--) alpha(x, i)]);
    if (links < 0 || rechts < 0 || oben < 0 || unten < 0) {
      fail('Geld-Grafik hat keine opake Scheibe (Alpha > 200) auf den Mittelachsen.');
    }
    final durchmesserX = (breite - links - rechts) / breite;
    final durchmesserY = (hoehe - oben - unten) / hoehe;
    return (durchmesserX + durchmesserY) / 4;
  }();
}
