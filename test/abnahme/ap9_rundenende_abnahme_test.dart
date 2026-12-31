import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/duell/runde.dart';
import 'package:lernolino/games/markt/stand_screen.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/games/schatzsuche/welt.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/screens/market/waren_regal.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatzsuche_screen.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'ap9_rundenende_helfer.dart';

/// Abnahme AP9 – Gemeinsames Rundenende im Bilderbuch-Stil (UI-Upgrade,
/// PR #39, Entwurf 09_rundenende). Kriterien der Spezifikation:
///
/// 1. „Nach einer Runde Schatzsuche erscheint das Rundenende gemäß Entwurf
///    09_rundenende.“
/// 2. „Nach einer Runde Mathe-Markt erscheint dasselbe Rundenende.“
/// 3. „Nach einem Duell erscheint dasselbe Rundenende.“
/// 4. „Golden-Test für 09_rundenende in 800×1280 und 600×960 ist grün,
///    kein Überlauf.“ – seit Issue #4 in der kanonischen Suite
///    `test/golden/runden_ende_golden_test.dart` (eine Golden-Datei je
///    Screen, AP10-24a); der hiesige Block AP9-4 ist entfallen.
/// 5. „Touch-Ziele sind mindestens 72 dp groß.“
///
/// Gespielt wie ein Kind es erlebt: App öffnen (echte App-Wurzel aus
/// `main.dart`, Seeds 42/154 über die Test-Seams – die Aufgaben stehen fest,
/// der Golden ist pixelstabil), auf dem Home die Karte „Schatzsuche“,
/// „Mathe-Markt“ oder „Rechen-Duell“ antippen, die Runde spielen (Zauberspruch
/// lesen und ausrechnen, Kristall/Blase antippen, Geld hinlegen und die Kasse
/// drücken) – nach der letzten Truhe, dem fünften Auftrag bzw. dem fünften
/// Stern erscheint das Rundenende: Wizzy jubelt über der weißen Karte mit
/// „Runde geschafft!“, den Sternen als Grafiken, dem XP-Badge (und beim Markt
/// dem Münz-Badge „+7“ mit Münz-Grafik), der Sticker-Karte „Neuer Sticker“ und
/// unten „Nochmal“ / „Fertig →“; im Duell „Duell gewonnen!“ mit Spielstand,
/// nach einem verlorenen Duell freundlich „Knapp!“, nach dem dritten Sieg die
/// Aufstiegs-Karte mit der Urkunde. „Nochmal“ startet eine frische Runde,
/// „Fertig“ (und der Zurück-Pfeil) führen zum Home. Alles auf beiden
/// Zielgeräten (Fire HD 10 600×960 dp, Lenovo M10 Plus 800×1280 dp) und mit
/// geladenen Schriften Fredoka und Nunito, damit Text und Ziffern lesbar sind.
///
/// Maßgeblich ist der Entwurf `docs/design/entwuerfe/09_rundenende.png`
/// (Quelle `docs/design/quellen/build.py`, Abschnitt „09 Rundenende“, und
/// `screens.css`), Maße im 800×1280-Rahmen, skaliert mit dem Bilderbuch-
/// Maßstab (0,75 bei 600×960; Touch-Ziele nie unter 72 dp):
/// - Kopfleiste (`.top`, Außenabstand 28): runder weißer Zurück-Knopf 72
///   links (Chevron in Lila-Dunkel), runder weißer Lautsprecher 72 rechts;
///   kein Titel, keine Stern-/Münz-Pille.
/// - Jubelnder Wizzy 300 hoch (Bild 512 × 584), 20 unter der Kopfleiste,
///   mittig; Konfetti (einmaliges Einfallen, dann Ruhestand).
/// - Karte (`.karte`, Radius 48): 50 von den Seiten, 10 unter Wizzy,
///   Innenabstand 40 oben/seitlich, 44 unten, Weiß, Unterrand 6 #DCD5F7.
/// - Titel „Runde geschafft!“ Fredoka 700/54 Lila-Dunkel, mittig.
/// - Sterne 22 darunter, 10 bis zu den Badges, Lücke 12: Mitte 140 breit,
///   außen 110 und 30 von oben (unterkantig); `stern`/`stern_leer`.
/// - Badges 18 darunter, Lücke 16: „+6 XP“ (Lila-Hell #EDE8FF, Text Lila-
///   Dunkel) und „🪙 +5“ (Gelb #FFF4D1, Text #8A5A00, Münz-Grafik 34), Pille
///   52 hoch, Fredoka 600/26.
/// - Sticker-Karte 30 darunter: 420 breit, Radius 30, #FFF6E3, Innenabstand
///   20, Sticker-Bild 110, 18 dazwischen; linksbündig „Neuer Sticker“
///   (Nunito 800/22 Tinte-2) über dem Namen (Fredoka 700/28 Tinte – seit
///   Issue #4 28 statt 32, damit der längste Motiv-Name „Schmuckkästchen“
///   einzeilig bleibt).
/// - Knöpfe unten (50 außen, 50 unten, Lücke 20): „Nochmal“ (Weiß, Text
///   Lila-Dunkel, Kreis-Pfeil davor) und „Fertig →“ (Mint, Pfeil danach),
///   96 hoch, Radius 48, Fredoka 700/34, Unterrand 8 (#D9D2F5 bzw. Mint-
///   Dunkel).
///
/// Sichtbarkeit wird am gerenderten Bild geprüft (Farbe am Bildschirmpunkt
/// aus der Wurzel-Ebene, Muster `captureImage`), nicht nur an Widget-
/// Eigenschaften: Ein Knopf ohne sichtbare Füllfarbe, ein Stern ohne Farbe
/// auf dem Bild widerspricht dem Entwurf. Die Prüfungen des Rundenendes
/// stehen in `ap9_rundenende_helfer.dart` (`pruefeRundenEnde`).
///
/// STAND (Issue #4): Am Rundenende steht neben der Welt-Grafik der Name des
/// Motivs („Hubschrauber“ neben dem Hubschrauber), nicht mehr der alte
/// Spiel-Katalog-Name („Funkel-Juwel“). Unter `flutter test` startet die App
/// ohne eigene Ablage in der Welt Fahrzeuge (`main.dart`): Schatz-Sticker 1
/// = Slot 5 „Hubschrauber“, Schatz-Sticker 2 = Slot 6 „Schiff“, Markt-Sticker
/// 1 = Slot 9 „Lastwagen“. Die Pixel-Goldens des Rundenendes liegen seit
/// Issue #4 in der kanonischen Suite `test/golden/runden_ende_golden_test.dart`
/// (eine Golden-Datei je Screen, AP10-24a); der frühere Golden-Block AP9-4
/// dieser Datei ist entfallen, seine Layout-Prüfungen (kein Überlauf, Titel,
/// Sterne, XP) deckt AP9-1 unverändert ab.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const kleinGeraet = Size(600, 960);
  const grossGeraet = Size(800, 1280);
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Truhen bzw. Aufträge einer Klasse-1-Runde.
  const truhenDerRunde = 6;
  const auftraegeDerRunde = 5;

  final rechenMuster = RegExp(r'^(\d+)\s*([+−])\s*(\d+)$');
  final duellRechenMuster = RegExp(r'^(\d+)\s*([+−×÷])\s*(\d+)$');
  final dracheFindetMuster = RegExp(
    r'^Der Drache findet (\d+) Münzen zu seinen (\d+)\.',
  );
  final sterneAmHimmelMuster = RegExp(
    r'^Von (\d+) Sternen am Himmel verschwinden (\d+)\.',
  );
  final annaMuster = RegExp(r'^Anna hat (\d+) Tüten mit je (\d+) Äpfeln\.');
  final burgMuster = RegExp(
    r'^Die Burg zählt (\d+) Steine, (\d+) fallen ab\.',
  );
  final schiffMuster = RegExp(
    r'^Ein Schiff lädt (\d+) Kisten mit je (\d+) Münzen\.',
  );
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

  /// Waren des Entwurfs 06: Grafik aus assets/ui/ ↔ Name in Wizzys Satz.
  const warenNamen = <String, String>{
    BilderbuchAssets.apfel: 'Apfel',
    BilderbuchAssets.ball: 'Ball',
    BilderbuchAssets.buch: 'Buch',
  };

  // ---- Schatzsuche: der Weg eines Kindes ---------------------------------

  Finder schatzScreen() => find.byType(SchatzsucheScreen);
  Finder imSchatz(Finder matching) =>
      find.descendant(of: schatzScreen(), matching: matching);
  Finder zauberspruch() => imSchatz(find.byKey(SchatzKeys.zauberspruch));
  Finder kristallTouch(int i) => imSchatz(ap9Key('touch-antwort-$i'));

  /// Die laufende Runde hinter dem GameWidget (nur zum Lenken: welcher
  /// Kristall die richtige Antwort trägt).
  SchatzRunde schatzRundeVon(WidgetTester tester) => (tester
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

  Future<void> warteBisKristalleGreifbar(WidgetTester tester) async {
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

  /// Öffnet die Schatzsuche wie ein Kind: Karte „Schatzsuche“ auf dem Home-
  /// Screen antippen, bis der erste Zauberspruch steht und die Kristalle
  /// greifbar sind.
  Future<void> oeffneSchatzsuche(WidgetTester tester) async {
    final einstieg = find.byKey(homeSchatzsuche).hitTestable();
    expect(
      einstieg,
      findsOneWidget,
      reason:
          'Zum Schatzsuchen muss der Home-Screen mit der Karte „Schatzsuche“ '
          'sichtbar sein.',
    );
    await tester.tap(einstieg);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      schatzScreen().hitTestable(),
      findsOneWidget,
      reason: 'Die Karte „Schatzsuche“ muss die Schatzsuche öffnen.',
    );
    expect(zauberspruch(), findsOneWidget, reason: 'Der erste Zauberspruch');
    await warteBisKristalleGreifbar(tester);
    await dekodiereBilder(tester);
  }

  /// Spielt eine Station wie ein Kind: Aufgabe ausrechnen, den richtigen
  /// Kristall antippen, den Lauf zur nächsten Truhe (5 s) „erleben“.
  Future<void> loeseSchatzStation(WidgetTester tester) async {
    final text = zauberspruchVon(tester);
    final runde = schatzRundeVon(tester);
    final match = rechenMuster.firstMatch(text);
    final antwort = match == null
        ? runde.aufgabe!.antwort
        : (match.group(2) == '+'
              ? int.parse(match.group(1)!) + int.parse(match.group(3)!)
              : int.parse(match.group(1)!) - int.parse(match.group(3)!));
    final index = runde.aufgabe!.optionen.indexOf(antwort);
    expect(
      index,
      greaterThanOrEqualTo(0),
      reason: 'Das Ergebnis $antwort steht auf einem Kristall.',
    );
    await tester.tap(kristallTouch(index).hitTestable());
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  /// Spielt die Schatzsuche bis zum Rundenende („erleben“ in 500-ms-Schritten)
  /// und bringt das Konfetti zur Ruhe.
  Future<void> spieleSchatzrunde(WidgetTester tester) async {
    var schutz = 0;
    while (ap9RundenEnde().evaluate().isEmpty) {
      if (zauberspruch().evaluate().isNotEmpty) {
        await loeseSchatzStation(tester);
      } else {
        await tester.pump(const Duration(milliseconds: 500));
      }
      if (++schutz > 40) fail('Die Schatzsuche kommt nicht zum Rundenende.');
    }
    expect(
      ap9RundenEnde().hitTestable(),
      findsOneWidget,
      reason: 'Rundenende nach der letzten Truhe',
    );
    expect(schatzRundeVon(tester).phase, SchatzRundenPhase.abgeschlossen);
    // Das Konfetti der letzten Truhe und das einmalige Konfetti des
    // Rundenendes ausblenden lassen.
    await tester.pump(const Duration(milliseconds: 1600));
    await rundenEndeZurRuhe(tester);
  }

  /// „Nochmal“: frische Runde über den gleichnamigen Knopf.
  Future<void> schatzNochmal(WidgetTester tester) async {
    await tester.tap(imRundenEnde(ap9Key('schatz-nochmal')).hitTestable());
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 400));
      if (find.byType(SchatzsucheScreen).evaluate().length == 1) break;
    }
    expect(
      find.byType(SchatzsucheScreen),
      findsOneWidget,
      reason: 'Nach „Nochmal“ läuft genau eine Runde',
    );
    expect(
      zauberspruch(),
      findsOneWidget,
      reason: 'Die nächste Runde ist gestellt',
    );
    expect(ap9RundenEnde(), findsNothing, reason: 'Das Rundenende ist weg');
    expect(
      schatzRundeVon(tester).geoeffneteTruhen,
      0,
      reason: 'Frische Runde',
    );
  }

  // ---- Mathe-Markt: der Weg eines Kindes ---------------------------------

  Finder marktScreen() => find.byType(MarktScreen);
  Finder imMarkt(Finder matching) =>
      find.descendant(of: marktScreen(), matching: matching);
  Finder spruch() => imMarkt(find.byKey(MarktKeys.spruch));

  String satzVon(WidgetTester tester) {
    final text = tester.widget<Text>(
      find.descendant(of: spruch(), matching: find.byType(Text)),
    );
    return text.data ?? text.textSpan!.toPlainText();
  }

  /// Die Waren der Waren-Reihe: (Grafik-Pfad, Preisschild) je Ware.
  List<(String, String)> waren(WidgetTester tester) {
    final liste = <(String, String)>[];
    for (final element in imMarkt(
      find.byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey<String> && wareKeyMuster.hasMatch(k.value);
      }),
    ).evaluate()) {
      final wareKey = element.widget.key as ValueKey<String>;
      final index = int.parse(wareKeyMuster.firstMatch(wareKey.value)!.group(1)!);
      final wareFinder = imMarkt(
        find.byWidgetPredicate((w) {
          final wk = w.key;
          if (wk is! ValueKey<String>) return false;
          final m = wareKeyMuster.firstMatch(wk.value);
          return m != null && int.parse(m.group(1)!) == index;
        }),
      );
      final grafik = find.descendant(
        of: wareFinder,
        matching: find.byType(Image),
      );
      final schild = find.descendant(
        of: wareFinder,
        matching: find.byType(PreisSchild),
      );
      liste.add((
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
    return liste;
  }

  /// Zielbetrag des Kunden-Auftrags: Preise der beiden genannten Waren.
  int kundenZiel(WidgetTester tester, String satz) {
    final m = kundenSatz.firstMatch(satz)!;
    final namen = [m.group(2)!, m.group(4)!];
    var ziel = 0;
    for (final name in namen) {
      final schilder = waren(tester)
          .where((w) => warenNamen[w.$1] == name)
          .map((w) => int.parse(preisMuster.firstMatch(w.$2)!.group(1)!))
          .toList();
      expect(
        schilder,
        hasLength(1),
        reason:
            'Die Ware „$name“ steht genau einmal im Regal – gefunden: '
            '${waren(tester).map((w) => '${warenNamen[w.$1]} ${w.$2}').toList()}',
      );
      ziel += schilder.single;
    }
    return ziel;
  }

  String schildZahl(WidgetTester tester, String id) {
    final schild = find.descendant(
      of: ap9Key(id),
      matching: find.byType(PreisSchild),
    );
    expect(schild, findsOneWidget, reason: 'Preisschild mit der Zahl ($id)');
    return tester
        .widget<Text>(find.descendant(of: schild, matching: find.byType(Text)))
        .data!;
  }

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

  Future<void> legeBetragHin(WidgetTester tester, int ziel) async {
    var rest = ziel;
    var schutz = 0;
    while (rest > 0) {
      final stuecke = geldStuecke(tester);
      final passt = stuecke.firstWhere(
        (s) => s.$1 <= rest,
        orElse: () => fail(
          'Der Betrag $ziel lässt sich nicht zusammenlegen (Rest $rest).',
        ),
      );
      await tester.tap(find.byKey(passt.$2).hitTestable());
      await tester.pump(const Duration(milliseconds: 80));
      rest -= passt.$1;
      if (++schutz > 60) fail('Betrag $ziel nicht zusammenlegbar (Rest $rest).');
    }
  }

  Future<void> tippeBezahlen(WidgetTester tester) async {
    final knopf = imMarkt(find.byKey(MarktKeys.bezahlen)).hitTestable();
    expect(knopf, findsOneWidget);
    await tester.tap(knopf);
    await tester.pump(const Duration(milliseconds: 120));
  }

  List<(int, int)> antworten(WidgetTester tester) {
    final liste = <(int, int)>[];
    for (var i = 0; i < 6; i++) {
      final blase = imMarkt(find.byKey(MarktKeys.antwort(i)));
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

  /// Öffnet den Mathe-Markt wie ein Kind: Karte „Mathe-Markt“ antippen, bis
  /// Wizzys Satz zum ersten Auftrag steht.
  Future<void> oeffneMarkt(WidgetTester tester) async {
    final einstieg = find.byKey(homeMarkt).hitTestable();
    expect(einstieg, findsOneWidget, reason: 'Home mit Karte „Mathe-Markt“');
    await tester.tap(einstieg);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      marktScreen().hitTestable(),
      findsOneWidget,
      reason: 'Die Karte „Mathe-Markt“ öffnet den Markt.',
    );
    expect(spruch(), findsOneWidget, reason: 'Wizzys Satz zum ersten Auftrag');
    await dekodiereBilder(tester);
  }

  /// Löst den aktuellen Auftrag wie ein Kind: Satz lesen, Zahlen von den
  /// Schildern nehmen, selbst ausrechnen, Geld hinlegen/Blase tippen, das
  /// kurze Lob verstreichen lassen. Beim Stapel-Vergleich wählt das Kind
  /// zuerst den größeren Stapel (Issue #7, Schritt 1), dann tippt es die
  /// Blase (Schritt 2).
  Future<void> loeseMarktAuftrag(WidgetTester tester) async {
    var satz = satzVon(tester);
    if (imMarkt(find.byKey(MarktKeys.antwort(0))).evaluate().isEmpty &&
        vergleichStapelwahlSatz.hasMatch(satz)) {
      // Schritt 1: Zahlen auf den Stapel-Schildern lesen, den größeren
      // Stapel antippen – danach „Wie viele mehr?“ mit den Blasen.
      expect(
        imMarkt(find.byKey(MarktKeys.antwort(0))),
        findsNothing,
        reason: 'Schritt 1 des Stapel-Vergleichs hat keine Antwort-Blasen',
      );
      final a = int.parse(schildZahl(tester, 'markt-stapel-a'));
      final b = int.parse(schildZahl(tester, 'markt-stapel-b'));
      await tester.tap(imMarkt(find.byKey(a >= b ? MarktKeys.stapelA : MarktKeys.stapelB)).hitTestable());
      await tester.pump(const Duration(milliseconds: 120));
      satz = satzVon(tester);
      expect(
        vergleichSatz.hasMatch(satz),
        isTrue,
        reason: 'Nach der Stapelwahl steht Schritt 2 – gelesen: „$satz“',
      );
    }
    if (imMarkt(find.byKey(MarktKeys.antwort(0))).evaluate().isNotEmpty) {
      final vergleich = vergleichSatz.hasMatch(satz);
      expect(
        vergleich || teilSatz.hasMatch(satz),
        isTrue,
        reason:
            'Antwort-Blasen nur beim Stapel-Vergleich oder Teilen – gelesen: '
            '„$satz“',
      );
      final a = int.parse(
        schildZahl(tester, vergleich ? 'markt-stapel-a' : 'markt-teilen-aepfel'),
      );
      final b = int.parse(
        schildZahl(tester, vergleich ? 'markt-stapel-b' : 'markt-teilen-tueten'),
      );
      final ergebnis = vergleich ? a - b : a ~/ b;
      final blase = antworten(tester).firstWhere(
        (x) => x.$2 == ergebnis,
        orElse: () => fail('Das Ergebnis $ergebnis steht auf keiner Blase.'),
      );
      await tester.tap(
        imMarkt(find.byKey(MarktKeys.antwort(blase.$1))).hitTestable(),
      );
    } else if (wechselSatz.hasMatch(satz)) {
      final m = wechselSatz.firstMatch(satz)!;
      final preis = waren(tester)
          .where((w) => warenNamen[w.$1] == m.group(2))
          .map((w) => int.parse(preisMuster.firstMatch(w.$2)!.group(1)!))
          .single;
      await legeBetragHin(tester, int.parse(m.group(3)!) - preis);
      await tippeBezahlen(tester);
    } else {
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
    await tester.pump(const Duration(milliseconds: 1900));
  }

  /// Spielt die Markt-Runde bis zum Rundenende (5 Aufträge).
  Future<void> spieleMarktrunde(WidgetTester tester) async {
    for (var i = 0; i < auftraegeDerRunde; i++) {
      expect(
        spruch().hitTestable(),
        findsOneWidget,
        reason: 'Auftrag ${i + 1} steht',
      );
      await loeseMarktAuftrag(tester);
    }
    expect(
      ap9RundenEnde().hitTestable(),
      findsOneWidget,
      reason: 'Rundenende nach dem fünften Auftrag',
    );
    await tester.pump(const Duration(milliseconds: 300));
    await rundenEndeZurRuhe(tester);
  }

  /// Wartet, nach „Nochmal“ genau eine Markt-Runde im Baum (die ersetzte
  /// Route blendet über mehrere Frames aus).
  Future<void> warteBisEineMarktrunde(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 400));
      if (find.byType(MarktScreen).evaluate().length == 1) break;
    }
    expect(
      find.byType(MarktScreen),
      findsOneWidget,
      reason: 'Nach „Nochmal“ läuft genau eine Runde',
    );
    expect(spruch(), findsOneWidget, reason: 'Die nächste Runde ist gestellt');
    expect(ap9RundenEnde(), findsNothing);
  }

  // ---- Rechen-Duell: der Weg eines Kindes --------------------------------

  Finder duellScreen() => find.byType(DuellScreen);
  Finder imDuell(Finder matching) =>
      find.descendant(of: duellScreen(), matching: matching);
  Finder duellSpruch() => imDuell(find.byKey(DuellKeys.zauberspruch));

  String duellSpruchVon(WidgetTester tester) => tester
      .widget<Text>(
        find.descendant(of: duellSpruch(), matching: find.byType(Text)),
      )
      .data!;

  /// Löst den Spruch wie ein Kind: lesen und selbst ausrechnen.
  int rechne(String spruchText) {
    final rechen = duellRechenMuster.firstMatch(spruchText);
    if (rechen != null) {
      final a = int.parse(rechen.group(1)!);
      final b = int.parse(rechen.group(3)!);
      switch (rechen.group(2)) {
        case '+':
          return a + b;
        case '−':
          return a - b;
        case '×':
          return a * b;
        case '÷':
          return a ~/ b;
      }
    }
    var m = dracheFindetMuster.firstMatch(spruchText);
    if (m != null) return int.parse(m.group(1)!) + int.parse(m.group(2)!);
    m = sterneAmHimmelMuster.firstMatch(spruchText);
    if (m != null) return int.parse(m.group(1)!) - int.parse(m.group(2)!);
    m = annaMuster.firstMatch(spruchText);
    if (m != null) return int.parse(m.group(1)!) * int.parse(m.group(2)!);
    m = burgMuster.firstMatch(spruchText);
    if (m != null) return int.parse(m.group(1)!) - int.parse(m.group(2)!);
    m = schiffMuster.firstMatch(spruchText);
    if (m != null) return int.parse(m.group(1)!) * int.parse(m.group(2)!);
    fail('Unbekannter Spruch auf dem Band: „$spruchText“');
  }

  List<(int, int)> blasen(WidgetTester tester) {
    final liste = <(int, int)>[];
    for (var i = 0; i < 6; i++) {
      final blase = imDuell(find.byKey(DuellKeys.antwort(i)));
      if (blase.evaluate().isEmpty) break;
      final text = tester
          .widgetList<Text>(
            find.descendant(of: blase, matching: find.byType(Text)),
          )
          .map((t) => t.data ?? '')
          .firstWhere(RegExp(r'^\d+$').hasMatch, orElse: () => '');
      if (text.isEmpty) break;
      liste.add((i, int.parse(text)));
    }
    return liste;
  }

  Future<void> oeffneDuell(WidgetTester tester) async {
    final einstieg = find.byKey(homeDuell).hitTestable();
    expect(einstieg, findsOneWidget, reason: 'Home mit Karte „Rechen-Duell“');
    await tester.tap(einstieg);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(
      duellScreen().hitTestable(),
      findsOneWidget,
      reason: 'Die Karte „Rechen-Duell“ öffnet das Duell.',
    );
    expect(
      imDuell(find.byKey(DuellKeys.spruch)),
      findsOneWidget,
      reason: 'Der erste Zauberspruch steht auf dem Band.',
    );
    await dekodiereBilder(tester);
  }

  /// Beantwortet die aktuelle Aufgabe richtig und lässt das kurze Feiern
  /// verstreichen.
  Future<void> loeseDuellFrage(WidgetTester tester) async {
    final antwort = rechne(duellSpruchVon(tester));
    final blase = blasen(tester).where((b) => b.$2 == antwort).toList();
    expect(
      blase,
      hasLength(1),
      reason:
          'Die Antwort $antwort muss als Blase wählbar sein – Blasen: '
          '${blasen(tester).map((b) => b.$2).toList()}',
    );
    await tester.tap(
      imDuell(ap9Key('touch-antwort-duell-${blase.single.$1}')).hitTestable(),
    );
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 1480));
  }

  /// Spielt das Duell bis zum Rundenende (fünf Sterne fürs Kind).
  Future<void> spieleDuellBisRundenende(WidgetTester tester) async {
    var schutz = 0;
    while (ap9RundenEnde().evaluate().isEmpty) {
      expect(
        duellSpruch(),
        findsOneWidget,
        reason: 'Die nächste Aufgabe steht',
      );
      await loeseDuellFrage(tester);
      if (++schutz > 12) fail('Das Duell wird nach 12 Aufgaben nicht beendet.');
    }
    await tester.pump(const Duration(milliseconds: 200));
    await rundenEndeZurRuhe(tester);
    expect(
      imDuell(find.byKey(DuellKeys.spruch)).hitTestable(),
      findsNothing,
      reason: 'Das Duell hinter dem Rundenende ist verdeckt',
    );
  }

  /// Das Kind tippt nicht: Funki tippt allein (Seed 154: fünfmal richtig).
  ///
  /// Obere Grenze (Issue #9 AP1): fünfmal Funkis Bedenkzeit aus der Formel des
  /// Duells (Klasse 1, Holz-Liga – seit Issue #9 12 s statt 8 s) plus das
  /// kurze Feiern je Treffer, mit 10 s Marge für den Öffnen-Übergang und die
  /// 500-ms-Schritte; der Wert wird abgelesen, nicht fest eingeschrieben.
  Future<void> warteBisFunkiGewonnen(WidgetTester tester) async {
    final funkiSiegeHoechstens = Duration(
      milliseconds:
          ((DuellRunde.drachenVerzoegerung(klasse: 1, ligaIndex: 0) +
                      DuellRunde.erfolgDauer) *
                  DuellRunde.punkteZiel *
                  1000)
              .round() +
          10000,
    );
    final halbeSekundenHoechstens = funkiSiegeHoechstens.inMilliseconds ~/ 500;
    var halbeSekunden = 0;
    while (ap9RundenEnde().evaluate().isEmpty) {
      await tester.pump(const Duration(milliseconds: 500));
      if (++halbeSekunden > halbeSekundenHoechstens) {
        fail(
          'Funki gewinnt auch nach ${funkiSiegeHoechstens.inSeconds} s nicht '
          '(5 × (${DuellRunde.drachenVerzoegerung(klasse: 1, ligaIndex: 0)} s '
          'Bedenkzeit + ${DuellRunde.erfolgDauer} s Feiern) + 10 s Marge).',
        );
      }
      // Murmelt Funki daneben, bleibt die Aufgabe – dann tippt das Kind
      // richtig, damit das Duell vorankommt (kommt mit Seed 154 nicht vor).
      final wahl = imDuell(find.byKey(DuellKeys.dracheWahl));
      if (wahl.evaluate().isNotEmpty &&
          imDuell(find.byKey(DuellKeys.lob)).evaluate().isEmpty) {
        final drachenText = tester
            .widgetList<Text>(find.descendant(of: wahl, matching: find.byType(Text)))
            .map((t) => t.data ?? '')
            .join();
        if (drachenText.startsWith('Hmm … vielleicht')) {
          await loeseDuellFrage(tester);
        }
      }
    }
    await tester.pump(const Duration(milliseconds: 200));
    await rundenEndeZurRuhe(tester);
  }

  /// „Nochmal“: frisches Duell über den gleichnamigen Knopf.
  Future<void> duellNochmal(WidgetTester tester) async {
    await tester.tap(imRundenEnde(ap9Key('duell-nochmal')).hitTestable());
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    for (var i = 0; i < 8; i++) {
      if (find.byType(DuellScreen).evaluate().length == 1) break;
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(
      find.byType(DuellScreen),
      findsOneWidget,
      reason: 'Nach „Nochmal“ läuft genau ein Duell',
    );
    expect(
      imDuell(find.byKey(DuellKeys.spruch)),
      findsOneWidget,
      reason: 'Das frische Duell stellt eine Aufgabe',
    );
    expect(ap9RundenEnde(), findsNothing);
  }

  setUpAll(ladeBilderbuchSchriften);

  // ---- Kriterium 1: Rundenende nach einer Runde Schatzsuche ------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP9-1: App starten → Karte „Schatzsuche“ → sechs Truhen öffnen → '
      'Rundenende 09 (Wizzy jubelt, „Runde geschafft!“, drei Sterne als '
      'Grafiken, „+8 XP“, Sticker-Karte „Hubschrauber“, „Nochmal“/„Fertig →“) → '
      '„Nochmal“: frische Runde → zweite Runde: „Schiff“ → „Fertig“ → '
      'Home ($name dp, echte App)',
      (tester) async {
        await ap9StarteApp(tester, groesse);
        expect(ap9RundenEnde(), findsNothing);
        await oeffneSchatzsuche(tester);
        expect(schatzRundeVon(tester).klasse, 1);
        expect(schatzRundeVon(tester).truhenZahl, truhenDerRunde);
        expect(ap9RundenEnde(), findsNothing, reason: 'Vor der Runde kein Rundenende');

        await spieleSchatzrunde(tester);
        expect(
          schatzRundeVon(tester).geoeffneteTruhen,
          truhenDerRunde,
          reason: 'Alle sechs Truhen sind offen',
        );
        // Bildschirmfoto für den Owner (kein Kriterium) – vor den Prüfungen,
        // damit das Bild auch bei einem abweichenden Stand entsteht.
        await bildschirmfoto(tester, 'ap9-rundenende-schatzsuche-$name');
        await pruefeRundenEnde(
          tester,
          groesse: groesse,
          id: 'schatz',
          titel: 'Runde geschafft!',
          sterne: 3,
          xp: '+8 XP',
          // Welt Fahrzeuge (unter flutter test), Schatz-Sticker 1 = Slot 5.
          stickerName: 'Hubschrauber',
          stickerAsset: BilderbuchAssets.stickerHubschrauber,
        );
        // Das Spiel dahinter ist verdeckt: keine Kristalle, kein Band.
        expect(kristallTouch(0).hitTestable(), findsNothing);
        expect(imSchatz(find.byKey(SchatzKeys.lob)).hitTestable(), findsNothing);
        expect(
          imSchatz(find.byKey(SchatzKeys.zauberspruch)).hitTestable(),
          findsNothing,
        );

        // „Nochmal“: frische Runde mit neuer Aufgabe, Rundenende weg.
        await schatzNochmal(tester);
        await warteBisKristalleGreifbar(tester);
        await dekodiereBilder(tester);
        await spieleSchatzrunde(tester);
        await pruefeRundenEnde(
          tester,
          groesse: groesse,
          id: 'schatz',
          titel: 'Runde geschafft!',
          sterne: 3,
          xp: '+8 XP',
          // Zweite Runde: Schatz-Sticker 2 = Slot 6 der Welt Fahrzeuge.
          stickerName: 'Schiff',
          stickerAsset: BilderbuchAssets.stickerSchiff,
        );

        // „Fertig“ führt zurück zum Home-Screen.
        await tester.tap(imRundenEnde(ap9Key('schatz-fertig')).hitTestable());
        await warteBisHome(tester, schatzScreen());
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 2: Rundenende nach einer Runde Mathe-Markt ------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP9-2: App starten → Karte „Mathe-Markt“ → fünf Aufträge lösen → '
      'dasselbe Rundenende 09 („Runde geschafft!“, drei Sterne, „+5 XP“, '
      'Münz-Badge „+7“ mit Münz-Grafik, Sticker-Karte „Lastwagen“) → '
      '„Nochmal“: frische Runde → zurück → Home mit 27 Münzen '
      '($name dp, echte App)',
      (tester) async {
        await ap9StarteApp(tester, groesse);
        expect(
          muenzBestandAufHome(tester),
          '20',
          reason: 'Münz-Bestand vor dem Einkauf',
        );
        await oeffneMarkt(tester);
        expect(ap9RundenEnde(), findsNothing, reason: 'Vor der Runde kein Rundenende');
        await spieleMarktrunde(tester);
        await bildschirmfoto(tester, 'ap9-rundenende-markt-$name');
        await pruefeRundenEnde(
          tester,
          groesse: groesse,
          id: 'markt',
          titel: 'Runde geschafft!',
          sterne: 3,
          xp: '+5 XP',
          muenzen: '+7',
          // Welt Fahrzeuge (unter flutter test), Markt-Sticker 1 = Slot 9.
          stickerName: 'Lastwagen',
          stickerAsset: BilderbuchAssets.stickerLastwagen,
        );
        // Das Spiel dahinter ist verdeckt: keine Kasse, kein Satz, kein Geld.
        expect(
          imMarkt(find.byKey(MarktKeys.bezahlen)).hitTestable(),
          findsNothing,
        );
        expect(spruch().hitTestable(), findsNothing);
        for (final (wert, k) in geldStuecke(tester)) {
          expect(
            find.byKey(k).hitTestable(),
            findsNothing,
            reason: 'Geldstück $wert € ist verdeckt',
          );
        }

        // „Nochmal“: frische Runde, Rundenende weg; der Zurück-Pfeil der
        // Kopfleiste führt zum Home, dort zeigt die Münz-Pille den
        // Belohnungsbestand 20 + 7.
        await tester.tap(imRundenEnde(ap9Key('markt-nochmal')).hitTestable());
        await warteBisEineMarktrunde(tester);
        await tester.tap(imMarkt(ap9Key('touch-zurueck')).hitTestable());
        await warteBisHome(tester, marktScreen());
        expect(
          muenzBestandAufHome(tester),
          '27',
          reason: 'Der Münz-Bonus der Runde (+7) ist im Belohnungsbestand (20)',
        );
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 3: Rundenende nach einem Duell --------------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP9-3a: App starten → Karte „Rechen-Duell“ → fünf Sterne holen → '
      'dasselbe Rundenende 09 mit „Duell gewonnen!“, Spielstand-Zeile, '
      'XP-Badge und Detail-Zeile → „Nochmal“: frisches Duell → „Fertig“ → '
      'Home ($name dp, echte App)',
      (tester) async {
        await ap9StarteApp(tester, groesse);
        await oeffneDuell(tester);
        expect(ap9RundenEnde(), findsNothing, reason: 'Vor dem Duell kein Rundenende');
        await spieleDuellBisRundenende(tester);
        await bildschirmfoto(tester, 'ap9-rundenende-duell-gewonnen-$name');
        // Den Spielstand liest das Kind aus der Zeile des Rundenendes.
        final zeile = tester
            .widgetList<Text>(imRundenEnde(find.byType(Text)))
            .map((t) => t.data ?? '')
            .firstWhere(RegExp(r'^5 : \d gegen den Drachen$').hasMatch);
        expect(
          int.parse(zeile.split(' ')[2]),
          lessThan(5),
          reason: 'Funki hat weniger Sterne: „$zeile“',
        );
        await pruefeRundenEnde(
          tester,
          groesse: groesse,
          id: 'duell',
          titel: 'Duell gewonnen!',
          sterne: null,
          xp: '+3 XP',
          stickerName: null,
        );
        expect(imRundenEnde(find.text(zeile)), findsOneWidget);
        expect(imRundenEnde(find.text('Knapp!')), findsNothing);
        // Ohne dritten Sieg (0 von 3 vor dem Duell) kein Aufstieg.
        expect(imRundenEnde(ap9Key('duell-aufstieg')), findsNothing);
        // Das Spiel dahinter ist verdeckt: keine Blasen.
        expect(
          imDuell(ap9Key('touch-antwort-duell-0')).hitTestable(),
          findsNothing,
        );

        await duellNochmal(tester);
        await dekodiereBilder(tester);
        await spieleDuellBisRundenende(tester);
        await pruefeRundenEnde(
          tester,
          groesse: groesse,
          id: 'duell',
          titel: 'Duell gewonnen!',
          sterne: null,
          xp: '+3 XP',
          stickerName: null,
        );

        await tester.tap(imRundenEnde(ap9Key('duell-fertig')).hitTestable());
        await warteBisHome(tester, duellScreen());
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );

    testWidgets(
      'AP9-3b: Duell ohne Tipp des Kindes (Seed 154): Funki gewinnt 5 : 0 → '
      'dasselbe Rundenende, freundlich „Knapp!“, ohne XP-Badge, ohne '
      'Sterne ($name dp, echte App)',
      (tester) async {
        await ap9StarteApp(tester, groesse, duellSeed: ap9SeedFunkiGewinnt);
        await oeffneDuell(tester);
        await warteBisFunkiGewonnen(tester);
        if (name == '600x960') {
          await bildschirmfoto(tester, 'ap9-rundenende-duell-knapp-$name');
        }
        await pruefeRundenEnde(
          tester,
          groesse: groesse,
          id: 'duell',
          titel: 'Knapp!',
          sterne: null,
          xp: null,
          stickerName: null,
        );
        expect(
          imRundenEnde(
            find.text(
              'Der Drache war diesmal schneller – beim nächsten Duell klappt es!',
            ),
          ),
          findsOneWidget,
          reason: 'Freundliche Niederlagen-Zeile',
        );
        expect(
          imRundenEnde(find.text('Duell gewonnen!')),
          findsNothing,
          reason: 'Die Niederlage heißt nicht „Duell gewonnen!“',
        );
        expect(
          imRundenEnde(find.byIcon(Icons.close)),
          findsNothing,
          reason: 'Kein rotes X',
        );
        expect(imRundenEnde(ap9Key('duell-aufstieg')), findsNothing);
        // „Fertig“ führt zurück zum Home-Screen.
        await tester.tap(imRundenEnde(ap9Key('duell-fertig')).hitTestable());
        await warteBisHome(tester, duellScreen());
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );

    testWidgets(
      'AP9-3c: Dritter Sieg (2 Siege vorbelegt): „Duell gewonnen!“ mit '
      'Aufstiegs-Karte „Aufstieg zur Bronze-Liga!“ und „Neue Urkunde: '
      'Holz-Urkunde“ ($name dp, echte App)',
      (tester) async {
        await ap9StarteApp(
          tester,
          groesse,
          fortschritt: const ProgressState(duellSiege: 2),
        );
        await oeffneDuell(tester);
        await spieleDuellBisRundenende(tester);
        if (name == '600x960') {
          await bildschirmfoto(tester, 'ap9-rundenende-duell-aufstieg-$name');
        }
        await pruefeRundenEnde(
          tester,
          groesse: groesse,
          id: 'duell',
          titel: 'Duell gewonnen!',
          sterne: null,
          xp: '+3 XP',
          stickerName: null,
          aufstieg: true,
        );
        // „Fertig“ → Home.
        await tester.tap(imRundenEnde(ap9Key('duell-fertig')).hitTestable());
        await warteBisHome(tester, duellScreen());
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 4: Golden 09_rundenende --------------------------------
  // Seit Issue #4 liegt die Pixel-Golden-Suite des Rundenendes (beide Größen,
  // beide Welten, Schatzsuche und Mathe-Markt) in der kanonischen Datei
  // `test/golden/runden_ende_golden_test.dart` – eine Golden-Datei je Screen
  // (AP10-24a). Der frühere Block AP9-4 hier duplizierte sie; seine
  // Layout-Prüfungen (kein Überlauf, Titel, Sterne, XP) deckt AP9-1 ab.

  // ---- Kriterium 5: Touch-Ziele ≥ 72 dp ----------------------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP9-5: Am Rundenende sind Zurück-Knopf, Lautsprecher, „Nochmal“ und '
      '„Fertig“ sowie jede weitere Touch-Fläche bei $name dp mindestens '
      '72 dp groß und funktionieren: gedrückt bleibt „Nochmal“ groß, der '
      'Tap startet frisch, der Zurück-Pfeil führt zum Home – in allen drei '
      'Spielen',
      (tester) async {
        await ap9StarteApp(tester, groesse);
        // Markt-Runde (am schnellsten gespielt) bis zum Rundenende.
        await oeffneMarkt(tester);
        await spieleMarktrunde(tester);
        await pruefeRundenEnde(
          tester,
          groesse: groesse,
          id: 'markt',
          titel: 'Runde geschafft!',
          sterne: 3,
          xp: '+5 XP',
          muenzen: '+7',
          stickerName: 'Lastwagen',
          stickerAsset: BilderbuchAssets.stickerLastwagen,
        );
        // Auch beim gedrückten Knopf (er sinkt um den Unterrand) bleibt die
        // Fläche 72 dp; das Loslassen ist der Tap – „Nochmal“ startet frisch.
        final nochmal = imRundenEnde(ap9Key('markt-nochmal')).hitTestable();
        final gesten = await tester.startGesture(tester.getCenter(nochmal));
        await tester.pump(const Duration(milliseconds: 200));
        pruefeZiel(tester, nochmal, '„Nochmal“ gedrückt ($name)', 'markt-nochmal');
        expect(
          ap9RundenEnde(),
          findsOneWidget,
          reason: 'Gedrückt (noch nicht losgelassen)',
        );
        await gesten.up();
        await warteBisEineMarktrunde(tester);
        // Der Zurück-Pfeil der Kopfleiste der frischen Runde führt zum Home.
        await tester.tap(imMarkt(ap9Key('touch-zurueck')).hitTestable());
        await warteBisHome(tester, marktScreen());

        // Dasselbe am Rundenende der Schatzsuche: alle Ziele ≥ 72 dp, der
        // Zurück-Pfeil am Rundenende führt aus dem Spiel zum Home.
        await oeffneSchatzsuche(tester);
        await spieleSchatzrunde(tester);
        pruefeZiel(
          tester,
          imRundenEnde(ap9Key('touch-zurueck')),
          'Schatzsuche ($name)',
          'touch-zurueck',
        );
        pruefeZiel(
          tester,
          imRundenEnde(ap9Key('touch-ton')),
          'Schatzsuche ($name)',
          'touch-ton',
        );
        pruefeZiel(
          tester,
          imRundenEnde(ap9Key('schatz-nochmal')),
          'Schatzsuche ($name)',
          'schatz-nochmal',
        );
        pruefeZiel(
          tester,
          imRundenEnde(ap9Key('schatz-fertig')),
          'Schatzsuche ($name)',
          'schatz-fertig',
        );
        pruefeTouchZiele(tester, 'Schatzsuche ($name)');
        await tester.tap(imRundenEnde(ap9Key('touch-zurueck')).hitTestable());
        await warteBisHome(tester, schatzScreen());

        // Und am Rundenende des Duells.
        await oeffneDuell(tester);
        await spieleDuellBisRundenende(tester);
        pruefeZiel(
          tester,
          imRundenEnde(ap9Key('duell-nochmal')),
          'Duell ($name)',
          'duell-nochmal',
        );
        pruefeZiel(
          tester,
          imRundenEnde(ap9Key('duell-fertig')),
          'Duell ($name)',
          'duell-fertig',
        );
        pruefeTouchZiele(tester, 'Duell ($name)');
        await tester.tap(imRundenEnde(ap9Key('duell-fertig')).hitTestable());
        await warteBisHome(tester, duellScreen());
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 6)),
    );
  }
}
