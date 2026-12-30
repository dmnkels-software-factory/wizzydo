import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/markt/stand_screen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/screens/market/waren_regal.dart';
import 'package:lernolino/ui/widgets/karte.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:material_ui/material_ui.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';


/// Abnahme N11 – „Mathe-Markt“ (Kriterien N11-1 bis N11-4): Spiellogik des
/// Markts, die das UI-Upgrade unverändert lässt (Spezifikation Anforderung 3).
///
/// STAND (Test-Lauf zu PR #32, AP6): Der Markt trägt den Bilderbuch-Look
/// (Entwurf 06_mathe_markt). Der Auftrag steht nicht mehr als Rechen-Zettel
/// („3 € + 4 €“) auf dem Bildschirm, sondern in Wizzys Sprechblase („Ich
/// nehme den Apfel und den Ball. Wie viel kostet das?“) – die Zahlen liest
/// das Kind von den Preisschildern der Waren, beim Verkäufer den Schein aus
/// dem Satz, beim Stapel-Vergleich und beim Teilen die Anzahl auf den Schildern
/// der Stapel-Karten. Beim Kunden stehen drei Waren im Regal (Entwurf 06:
/// Apfel, Ball, Buch), der Satz nennt zwei davon – nur die zwei genannten
/// zählen für den Betrag, die dritte steht zur Auswahl. Die Kopfleiste des
/// Markts zeigt keinen Titel und keine Zähler mehr (Entwurf 06): Der
/// Belohnungsbestand (Münz-Pille) ist auf dem Home-Screen sichtbar – vor dem
/// Einkauf und nach „Fertig“. Das Rundenende zeigt seit AP9 das gemeinsame
/// Rundenende im Bilderbuch-Stil (Entwurf 09_rundenende): Titel „Runde
/// geschafft!“ (statt „Markt geschlossen!“), Sterne als Grafiken
/// `stern`/`stern_leer` aus assets/ui/ (statt Icons.star/star_border), das
/// XP-Badge unter `markt-xp`, der Münz-Badge „+7“ mit Münz-Grafik unter
/// `markt-muenzen` (statt „+7 Münzen für den Geldbeutel“), die Sticker-Karte
/// „Neuer Sticker“ mit dem Motiv-Namen unter `markt-sticker-name` (statt
/// „Neuer Markt-Sticker: …“); die Zeile „N von 5 Aufträge geschafft“ ist
/// entfallen. Die Spiellogik (Sterne, XP, Münz-Bonus, Sticker-Reihenfolge)
/// ist unverändert.
///
/// STAND (Test-Lauf zu PR #23, Issue 6 AP1): Der Knopf „Zurück“ der Kasse ist
/// weg (er nahm dem Kind das Geld weg, ohne dass es das verstand); der grüne
/// Knopf steht allein und liest „Bezahlen“ (Kunde) bzw. „Fertig“ (Verkäufer).
/// Liegendes Geld bleibt liegen – das Kind legt den Rest dazulegen, statt
/// abzuräumen. N11-1 und N11-3 spielen das so; in beiden wird geprüft, dass
/// kein „Zurück“-Knopf (Key `markt-zuruecklegen` oder Text) im Markt steht.
///
/// Alle Tests starten die **echte App-Wurzel** (`LernolinoApp` aus
/// `main.dart`) und spielen den Markt so, wie ein Kind ihn erlebt: Einstieg
/// über die Home-Karte, Auftrag **lesen und selbst ausrechnen**, Münzen/
/// Scheine in den Geldschlitten tippen, die Kasse drücken – oder beim Stapel-
/// Vergleich die richtige Antwort-Blase antippen. Geprüft wird am Sichtbaren
/// (Satz, Preisschilder, Tisch-Summe, Lob-/Hinweis-Zeilen, Rundenende);
/// interne Werte dienen nur dem Lenken.
///
/// Der Markt hat bewusst keinen Zeitdruck (N11-3): Verstreichen lassen wird
/// über `tester.pump(<Dauer>)` simuliert – jede gepumpte Sekunde ist eine
/// erlebte Sekunde, ohne Echtzeit-Warten.
void main() {
  /// Logische Portrait-Zielgröße Fire HD 10 (600 × 960 dp).
  const Size zielGroesse = Size(600, 960);

  /// Startwert der Test-Seam `LernolinoApp(marktSeed:)`: Waren, Preise,
  /// Scheine und Stapel der Runden stehen fest („Nochmal“ setzt den Zufalls-
  /// generator fort), die Abläufe sind damit reproduzierbar.
  const int marktSeed = 42;

  /// Wizzys Sätze (Entwurf 06: Waren und Geldbeträge hervorgehoben).
  final kundenSatz = RegExp(
    r'^Ich nehme (\S+) (.+?) und (\S+) (.+?)\. Wie viel kostet das\?$',
  );
  final wechselSatz = RegExp(
    r'^Ich nehme (\S+) (.+?) und zahle mit (\d+) €\. Wie viel Wechselgeld '
    r'bekomme ich\?$',
  );
  final vergleichSatz = RegExp(
    r'^Welcher Stapel hat mehr Äpfel\? Wie viele mehr\?$',
  );
  final vielfachSatz = RegExp(
    r'^Ich nehme (\d+) (.+?) für je (\d+) €\. Wie viel kostet das\?$',
  );
  final teilSatz = RegExp(
    r'^(\d+) Äpfel gerecht auf (\d+) Tüten\. Wie viele in jede Tüte\?$',
  );

  /// Preisschild einer Ware („3 €“).
  final preisMuster = RegExp(r'^(\d+) €$');

  /// Zahl auf einem Schild (Anzahl) oder einer Antwort-Blase.
  final zahlMuster = RegExp(r'^\d+$');

  /// Key eines Geldstücks im Geld-Schlitten (`markt-muenze-<wert>` bzw.
  /// `markt-schein-<wert>`).
  final stueckMuster = RegExp(r'^markt-(muenze|schein)-(\d+)$');

  /// Key einer Ware der Waren-Reihe (`markt-ware-<index>-<motiv>`).
  final wareKeyMuster = RegExp(r'^markt-ware-(\d+)-(.+)$');

  /// Waren des Entwurfs 06: Motiv im Key ↔ Name in Wizzys Satz.
  const warenNamen = <String, String>{
    'apfel': 'Apfel',
    'ball': 'Ball',
    'buch': 'Buch',
  };

  Finder key(String id) => find.byKey(ValueKey<String>(id));
  Finder screen() => find.byType(MarktScreen);
  Finder inScreen(Finder matching) =>
      find.descendant(of: screen(), matching: matching);
  Finder spruch() => inScreen(find.byKey(MarktKeys.spruch));
  Finder rundenEnde() => key('markt-rundenende');
  Finder imRundenEnde(Finder matching) =>
      find.descendant(of: rundenEnde(), matching: matching);

  /// Startet die echte App-Wurzel in der logischen Zielgröße [groesse]; der
  /// Home-Screen ist sichtbar.
  Future<void> starteAppInZielgroesse(WidgetTester tester, Size groesse) async {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const LernolinoApp(marktSeed: marktSeed));
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
  }

  /// Der Münz-Bestand des Belohnungssystems, wie ihn das Kind auf dem
  /// Home-Screen sieht (Münz-Pille der Kopfleiste, Entwurf 01_home). Im Markt
  /// selbst gibt es seit Entwurf 06 keinen Münz-Beutel mehr.
  String muenzBestandAufHome(WidgetTester tester) {
    final pille = find.descendant(
      of: find.byType(HomeScreen),
      matching: find.byWidgetPredicate(
        (w) => w is ZaehlerPille && w.bild == BilderbuchAssets.muenze,
      ),
    );
    expect(
      pille,
      findsOneWidget,
      reason:
          'Die Münz-Pille der Home-Kopfleiste zeigt den Belohnungsbestand '
          '(Entwurf 01_home)',
    );
    return tester
        .widget<Text>(find.descendant(of: pille, matching: find.byType(Text)))
        .data!;
  }

  /// Der Weg eines Kindes: Home-Karte „Mathe-Markt“ antippen, bis der erste
  /// Kundenauftrag in Wizzys Sprechblase steht.
  Future<void> starteMarkt(WidgetTester tester) async {
    await starteAppInZielgroesse(tester, zielGroesse);

    // Bezahlt wird mit Münzen/Scheinen aus dem Belohnungsbestand: Vor dem
    // Einkauf zeigt der Home-Screen den gefüllten Bestand (Start: 20).
    expect(
      muenzBestandAufHome(tester),
      '20',
      reason:
          'Der Münz-Bestand des bestehenden Belohnungssystems ist sichtbar '
          'gefüllt, bevor das Kind einkauft',
    );

    final einstieg = find.byKey(homeMarkt).hitTestable();
    expect(
      einstieg,
      findsOneWidget,
      reason: 'N11-1: Der Mathe-Markt muss vom Home-Screen aus startbar sein',
    );
    expect(
      tester.getSize(einstieg).width,
      greaterThanOrEqualTo(72),
      reason: 'Die Home-Karte ist ein Touch-Target ≥ 72 dp (Akzeptanz UI-Upgrade)',
    );
    expect(
      tester.getSize(einstieg).height,
      greaterThanOrEqualTo(72),
      reason: 'Die Home-Karte ist ein Touch-Target ≥ 72 dp (Akzeptanz UI-Upgrade)',
    );

    await tester.tap(einstieg);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    // Entwurf 06_mathe_markt: kein Titel und keine Zähler in der Kopfleiste
    // des Markts – der Screen selbst ist offen und stellt den ersten Auftrag.
    expect(
      screen().hitTestable(),
      findsOneWidget,
      reason: 'Die Karte „Mathe-Markt“ öffnet den Mathe-Markt (06_mathe_markt)',
    );
    expect(
      find.descendant(
        of: inScreen(find.byType(Kopfleiste)),
        matching: find.byType(Text),
      ),
      findsNothing,
      reason: '06_mathe_markt hat keinen Titel in der Kopfleiste (Entwurf)',
    );
    expect(
      spruch().hitTestable(),
      findsOneWidget,
      reason: 'Der erste Kundenauftrag steht in Wizzys Sprechblase',
    );
  }

  /// Wizzys Satz, wie er dasteht (Text.rich mit hervorgehobenen Waren →
  /// Klartext).
  String satzVon(WidgetTester tester) {
    final texte = inScreen(
      find.descendant(of: spruch(), matching: find.byType(Text)),
    );
    expect(texte, findsOneWidget, reason: 'Genau ein Satz in der Sprechblase');
    final text = tester.widget<Text>(texte);
    return text.data ?? text.textSpan!.toPlainText();
  }

  /// Text des Preisschilds unter dem Widget mit dem Key [id] (Ware oder
  /// Stapel-Karte) – die Zahl, die das Kind dort liest.
  String schildUnter(WidgetTester tester, String id) {
    final schild = find.descendant(
      of: inScreen(key(id)),
      matching: find.byType(PreisSchild),
    );
    expect(schild, findsOneWidget, reason: 'Preisschild unter $id');
    return tester
        .widget<Text>(find.descendant(of: schild, matching: find.byType(Text)))
        .data!;
  }

  /// Die Waren der Waren-Reihe in Reihenfolge: (Index, Motiv, Preisschild) –
  /// gelesen wie ein Kind: Bild und Schild. Entwurf 06_mathe_markt: drei
  /// Waren (Apfel, Ball, Buch) über dem Holzbalken.
  List<(int, String, String)> regalWaren(WidgetTester tester) {
    final liste = <(int, String, String)>[];
    for (final element in inScreen(
      find.byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey<String> && wareKeyMuster.hasMatch(k.value);
      }),
    ).evaluate()) {
      final k = (element.widget.key as ValueKey<String>).value;
      final m = wareKeyMuster.firstMatch(k)!;
      final schild = find.descendant(
        of: find.byWidgetPredicate((w) => w.key == element.widget.key),
        matching: find.byType(PreisSchild),
      );
      expect(schild, findsOneWidget, reason: 'Jede Ware trägt ein Preisschild');
      liste.add((
        int.parse(m.group(1)!),
        m.group(2)!,
        tester
            .widget<Text>(find.descendant(of: schild, matching: find.byType(Text)))
            .data!,
      ));
    }
    liste.sort((a, b) => a.$1.compareTo(b.$1));
    return liste;
  }

  /// Die Preisschilder der Waren-Reihe in Reihenfolge („3 €“).
  List<String> preisSchilder(WidgetTester tester) =>
      regalWaren(tester).map((w) => w.$3).toList();

  /// Preise der Waren („3 €“ → 3) in Reihenfolge der Waren-Reihe.
  List<int> preise(WidgetTester tester) => preisSchilder(tester)
      .map((s) => int.parse(preisMuster.firstMatch(s)!.group(1)!))
      .toList();

  /// Die Waren, die Wizzys Satz nennt (Kunde: zwei, Verkäufer: eine): so
  /// liest ein Kind den Auftrag – Namen im Satz, Preisschild im Regal. Eine
  /// Ware, die nur im Regal steht (Entwurf 06: die dritte neben den beiden
  /// gekauften), gehört nicht zum Auftrag.
  List<String> genannteWaren(String satz) {
    final kunde = kundenSatz.firstMatch(satz);
    if (kunde != null) return [kunde.group(2)!, kunde.group(4)!];
    final wechsel = wechselSatz.firstMatch(satz);
    return wechsel == null ? const [] : [wechsel.group(2)!];
  }

  /// Preis der Ware mit Namen [name] – von ihrem Preisschild im Regal.
  int preisDerWare(WidgetTester tester, String name) {
    final schilder = regalWaren(tester)
        .where((w) => warenNamen[w.$2] == name)
        .map((w) => int.parse(preisMuster.firstMatch(w.$3)!.group(1)!))
        .toList();
    expect(
      schilder,
      hasLength(1),
      reason:
          'Die Ware „$name“ aus Wizzys Satz steht genau einmal mit Preisschild '
          'im Regal – gefunden: '
          '${regalWaren(tester).map((w) => '${warenNamen[w.$2]} ${w.$3}').toList()}',
    );
    return schilder.single;
  }

  /// Der Zielbetrag des aktuellen Auftrags – selbst gerechnet wie ein Kind:
  /// Satz lesen und die Zahlen von den Schildern nehmen (+ / − / × / ÷).
  int zielBetragVon(WidgetTester tester, String satz) {
    var match = kundenSatz.firstMatch(satz);
    if (match != null) {
      // Kunde: Preise der beiden genannten Waren von den Schildern
      // zusammenzählen (die dritte Ware im Regal zählt nicht mit).
      final p = genannteWaren(satz).map((n) => preisDerWare(tester, n)).toList();
      expect(p, hasLength(2), reason: 'Der Kunde kauft zwei Waren ($satz)');
      return p[0] + p[1];
    }
    match = wechselSatz.firstMatch(satz);
    if (match != null) {
      // Verkäufer: Schein aus dem Satz, Preis der Ware vom Schild.
      return int.parse(match.group(3)!) - preise(tester).single;
    }
    match = vielfachSatz.firstMatch(satz);
    if (match != null) {
      // Vielfach-Kauf: „n Waren für je p €“ – n × p.
      return int.parse(match.group(1)!) * int.parse(match.group(3)!);
    }
    match = vergleichSatz.firstMatch(satz);
    if (match != null) {
      // Stapel-Vergleich: Anzahl auf den Schildern der Stapel, Differenz.
      return int.parse(schildUnter(tester, 'markt-stapel-a')) -
          int.parse(schildUnter(tester, 'markt-stapel-b'));
    }
    match = teilSatz.firstMatch(satz);
    if (match != null) {
      // Teilen: Äpfel-Haufen ÷ Tüten (Anzahl auf den Schildern).
      return int.parse(schildUnter(tester, 'markt-teilen-aepfel')) ~/
          int.parse(schildUnter(tester, 'markt-teilen-tueten'));
    }
    fail('Unbekannter Auftragstext in der Sprechblase: „$satz“');
  }

  /// Die sichtbare Summe auf dem Tisch („12 €“).
  String summeVon(WidgetTester tester) =>
      tester.widget<Text>(inScreen(find.byKey(MarktKeys.summe))).data!;

  /// Alle Münzen/Scheine des Geldschlittens (Wert absteigend) mit ihrem
  /// Touch-Schlüssel – so legt der Test wie ein Kind Geld hin.
  List<(int, Key)> geldStuecke(WidgetTester tester) {
    final stuecke = <(int, Key)>[];
    for (final widget in tester.widgetList<InkWell>(
      inScreen(find.byType(InkWell)),
    )) {
      final k = widget.key;
      if (k is! ValueKey<String>) continue;
      final match = stueckMuster.firstMatch(k.value);
      if (match != null) stuecke.add((int.parse(match.group(2)!), k));
    }
    stuecke.sort((a, b) => b.$1.compareTo(a.$1));
    return stuecke;
  }

  /// Geldstück [wert] wie ein Kind antippen: es wandert auf den Tisch.
  Future<void> tippeStueck(WidgetTester tester, int wert) async {
    final stueck = inScreen(
      find.byWidgetPredicate((w) {
        final k = w.key;
        if (k is! ValueKey<String>) return false;
        final m = stueckMuster.firstMatch(k.value);
        return m != null && int.parse(m.group(2)!) == wert;
      }),
    ).hitTestable();
    expect(
      stueck,
      findsOneWidget,
      reason: 'Geldstück $wert € muss im Geld-Schlitten sichtbar sein',
    );
    await tester.tap(stueck);
    await tester.pump(const Duration(milliseconds: 80));
  }

  /// Legt den Betrag [ziel] hin: gierig mit dem größten Stück beginnen, bis
  /// die sichtbare Summe stimmt (so legt ein Kind Geld hin).
  Future<void> legeBetragHin(WidgetTester tester, int ziel) async {
    var rest = ziel;
    var schutz = 0;
    while (rest > 0) {
      final stuecke = geldStuecke(tester);
      final passt = stuecke.firstWhere(
        (stueck) => stueck.$1 <= rest,
        orElse: () => fail(
          'Der Betrag $ziel lässt sich nicht zusammenlegen (Rest $rest; '
          'Schlitten: ${stuecke.map((s) => s.$1).toList()}).',
        ),
      );
      await tester.tap(find.byKey(passt.$2).hitTestable());
      await tester.pump(const Duration(milliseconds: 80));
      rest -= passt.$1;
      if (++schutz > 60) {
        fail('Der Betrag $ziel lässt sich nicht zusammenlegen (Rest $rest).');
      }
    }
  }

  /// Die Zahl auf dem Tisch („8 €“ → 8).
  int summeZahl(WidgetTester tester) =>
      int.parse(RegExp(r'^(\d+) €$').firstMatch(summeVon(tester))!.group(1)!);

  /// Seit Issue 6 gibt es im Mathe-Markt keinen „Zurück“-Knopf mehr (er
  /// nahm dem Kind das Geld weg, ohne dass es das verstand): kein Widget
  /// trägt seinen Key, nirgends im Markt steht „Zurück“ – das liegende Geld
  /// bleibt liegen.
  void erwarteKeinZurueckKnopf(WidgetTester tester, String wann) {
    expect(
      inScreen(find.byKey(MarktKeys.zuruecklegen)),
      findsNothing,
      reason: '$wann: Kein Knopf mit dem Key des früheren „Zurück“ '
          '(markt-zuruecklegen) – Issue 6',
    );
    expect(
      inScreen(find.text('Zurück')),
      findsNothing,
      reason: '$wann: Im Mathe-Markt steht nirgends „Zurück“ – Issue 6',
    );
    expect(
      inScreen(find.text('Zurücklegen')),
      findsNothing,
      reason: '$wann: Im Mathe-Markt steht nirgends „Zurücklegen“ – Issue 6',
    );
  }

  /// Das Kind legt das fehlende Geld dazu, bis [ziel] auf dem Tisch liegt:
  /// Das liegende Geld bleibt liegen (seit Issue 6 gibt es keinen
  /// „Zurück“-Knopf mehr – eine zu hohe Summe ließe sich sonst nicht mehr
  /// verringern), gelegt wird nur die Differenz.
  Future<void> legeRestHin(WidgetTester tester, int ziel) async {
    final liegt = summeZahl(tester);
    expect(
      liegt,
      lessThanOrEqualTo(ziel),
      reason: 'Das liegende Geld ($liegt €) darf den Zielbetrag ($ziel €) '
          'nicht übersteigen – ohne „Zurück“-Knopf (Issue 6) ließe sich der '
          'Auftrag sonst nicht mehr lösen',
    );
    await legeBetragHin(tester, ziel - liegt);
    expect(
      summeVon(tester),
      '$ziel €',
      reason: 'Mit dem dazugelegten Rest liegt der Zielbetrag auf dem Tisch',
    );
  }

  /// Die Kasse drücken – sie prüft den Betrag.
  Future<void> tippeBezahlen(WidgetTester tester) async {
    await tester.tap(inScreen(find.byKey(MarktKeys.bezahlen)).hitTestable());
    await tester.pump(const Duration(milliseconds: 120));
  }

  /// Löst den aktuellen Auftrag wie ein Kind und lässt das kurze Lob
  /// verstreichen: Danach steht der nächste Auftrag.
  Future<void> loeseAuftrag(WidgetTester tester) async {
    final satz = satzVon(tester);
    if (vergleichSatz.hasMatch(satz) || teilSatz.hasMatch(satz)) {
      // Stapel-Vergleich und Teilen: die Antwort-Blase mit dem richtigen
      // Ergebnis antippen.
      final antwort = zielBetragVon(tester, satz);
      var getippt = false;
      for (var i = 0; i < 6 && !getippt; i++) {
        final blase = inScreen(key('markt-antwort-$i'));
        if (blase.evaluate().isEmpty) continue;
        final text = tester
            .widgetList<Text>(
              find.descendant(of: blase, matching: find.byType(Text)),
            )
            .map((t) => t.data ?? '')
            .firstWhere(zahlMuster.hasMatch, orElse: () => '');
        if (text == '$antwort') {
          await tester.tap(blase.hitTestable());
          getippt = true;
        }
      }
      expect(getippt, isTrue, reason: 'Die richtige Blase muss sichtbar sein');
    } else {
      await legeBetragHin(tester, zielBetragVon(tester, satz));
      await tippeBezahlen(tester);
    }
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      inScreen(find.byKey(MarktKeys.lob)),
      findsOneWidget,
      reason: 'Gelöster Auftrag feiert kurz („Super! Die Kasse klingelt!“)',
    );
    expect(find.text('Super! Die Kasse klingelt!').hitTestable(), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1900));
  }

  /// Spielt die laufende Runde komplett richtig zu Ende – [bereitsGeloest]
  /// Aufträge sind schon gelöst (der Test hat sie selbst bezahlt).
  Future<void> spieleRunde(WidgetTester tester, {int bereitsGeloest = 0}) async {
    for (var i = bereitsGeloest; i < 5; i++) {
      await loeseAuftrag(tester);
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(imRundenEnde(find.text('Runde geschafft!')), findsOneWidget);
    expect(find.text('Markt geschlossen!'), findsNothing);
  }

  /// „Nochmal“: frische Runde über den gleichnamigen Knopf des Rundenendes.
  /// Die ersetzte Route blendet über mehrere Frames aus (kurz sind zwei
  /// Markt-Stände im Baum); erst wenn der Ablauf Ruhe hat, spielt der Test
  /// weiter.
  Future<void> nochmal(WidgetTester tester) async {
    await tester.tap(key('markt-nochmal').hitTestable());
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    for (var i = 0; i < 8; i++) {
      if (find.byType(MarktScreen).evaluate().length == 1) break;
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(
      find.byType(MarktScreen),
      findsOneWidget,
      reason:
          'Nach „Nochmal“ läuft genau eine Markt-Runde (die alte Route ist '
          'ausgeblendet)',
    );
    expect(
      spruch(),
      findsOneWidget,
      reason: 'Die nächste Runde ist gestellt',
    );
  }

  /// „Fertig“ beendet den Markt und führt zurück zum Home-Screen.
  Future<void> fertig(WidgetTester tester) async {
    await tester.tap(key('markt-fertig').hitTestable());
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 400));
      if (find.byKey(homeMarkt).hitTestable().evaluate().isNotEmpty) break;
    }
    // Der Routenwechsel muss abschließen, bevor der Markt aus dem Baum
    // verschwindet.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 400));
  }

  setUpAll(ladeBilderbuchSchriften);

  testWidgets(
    'N11-1: Vom Home-Screen in den Marktstand – Waren mit Preisschildern, '
    'Bezahlen mit Münzen/Scheinen aus dem Belohnungsbestand',
    (tester) async {
      await starteMarkt(tester);

      // Erster Auftrag ist das Kunden-Szenario: zwei Waren zusammenzählen.
      final satz = satzVon(tester);
      expect(
        kundenSatz.hasMatch(satz),
        isTrue,
        reason:
            'Der Einstieg ist das Zusammenzählen zweier Preise (gelesen: '
            '„$satz“)',
      );
      final genannte = genannteWaren(satz);
      final preiseDerWare = genannte.map((n) => preisDerWare(tester, n)).toList();
      expect(preiseDerWare, hasLength(2), reason: 'Der Kunde kauft zwei Waren');
      final a = preiseDerWare[0];
      final b = preiseDerWare[1];
      expect(
        a + b,
        lessThanOrEqualTo(20),
        reason: 'Start bei Klasse 1: Zahlenraum 20',
      );

      // Der Marktstand zeigt Waren mit Preisschildern (Entwurf 06_mathe_markt:
      // drei Waren – Apfel, Ball, Buch –, der Satz nennt zwei davon): Die
      // Schilder der genannten Waren tragen die Preise a und b als sichtbaren
      // Text; daneben steht eine dritte, nicht genannte Ware zur Auswahl.
      final regal = regalWaren(tester);
      expect(
        regal.map((w) => w.$2).toSet(),
        containsAll(warenNamen.keys),
        reason:
            'Der Marktstand zeigt Apfel, Ball und Buch mit Preisschildern '
            '(Entwurf 06) – gefunden: '
            '${regal.map((w) => '${warenNamen[w.$2]} ${w.$3}').toList()}',
      );
      for (var i = 0; i < genannte.length; i++) {
        expect(
          regal.where((w) => warenNamen[w.$2] == genannte[i]).single.$3,
          '${preiseDerWare[i]} €',
          reason:
              'Das Preisschild der Ware „${genannte[i]}“ zeigt den Preis des '
              'Auftrags (${preiseDerWare[i]} €)',
        );
      }
      expect(
        regal.where((w) => !genannte.contains(warenNamen[w.$2])),
        hasLength(1),
        reason:
            'Neben den zwei genannten Waren steht eine dritte zur Auswahl '
            '(Entwurf 06: drei Waren im Regal, zwei im Auftrag)',
      );
      expect(
        preise(tester),
        containsAll(<int>[a, b]),
        reason:
            'Die Preisschilder der Waren-Reihe führen die Preise des Auftrags '
            '($a € und $b €)',
      );

      // Jeder Tipp legt ein Geldstück hin, die Summe wächst sichtbar.
      await tippeStueck(tester, 1);
      expect(summeVon(tester), '1 €', reason: 'Erste Münze liegt auf dem Tisch');
      await tippeStueck(tester, 2);
      expect(
        summeVon(tester),
        '3 €',
        reason: 'Die Tisch-Summe wächst mit jedem Geldstück sichtbar',
      );

      // Seit Issue 6 gibt es keinen „Zurück“-Knopf mehr, der das Geld wieder
      // wegnehmen würde: Das Geld bleibt liegen, das Kind legt den Rest dazulegen.
      erwarteKeinZurueckKnopf(tester, 'Tisch mit 3 €');
      expect(
        summeVon(tester),
        '3 €',
        reason: 'Ohne „Zurück“-Knopf bleibt das Geld auf dem Tisch (Issue 6)',
      );

      // Den Rest dazulegen und passend bezahlen löst den Auftrag: kurzes
      // Lob, dann geht es weiter.
      await legeRestHin(tester, a + b);
      expect(summeVon(tester), '${a + b} €');
      await tippeBezahlen(tester);
      expect(
        find.text('Super! Die Kasse klingelt!').hitTestable(),
        findsOneWidget,
        reason: 'Der bezahlte Auftrag wird gefeiert',
      );
    },
  );

  testWidgets(
    'N11-3: Kein Zeitdruck – nichts passiert ohne Eingabe; falscher Betrag '
    'ist ein freundlicher Anreiz ohne Abzug',
    (tester) async {
      await starteMarkt(tester);
      final satz = satzVon(tester);

      // 45 Sekunden warten, ohne etwas anzufassen: Der Auftrag bleibt
      // gestellt, es erscheint kein Countdown, keine Sanduhr, kein Hinweis.
      for (var sekunde = 0; sekunde < 45; sekunde++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(
        satzVon(tester),
        satz,
        reason:
            'N11-3: Ohne Eingabe bleibt derselbe Auftrag gestellt – der Markt '
            'hat keinen Zeitdruck',
      );
      expect(
        inScreen(find.byKey(MarktKeys.hinweis)),
        findsNothing,
        reason: 'Keine Zeit-meldung erscheint von allein',
      );
      expect(
        inScreen(find.byIcon(Icons.hourglass_empty)),
        findsNothing,
        reason: 'Keine Sanduhr',
      );
      expect(inScreen(find.byIcon(Icons.hourglass_bottom)), findsNothing);
      expect(inScreen(find.byIcon(Icons.hourglass_top)), findsNothing);
      expect(inScreen(find.byIcon(Icons.timer)), findsNothing);
      expect(inScreen(find.byIcon(Icons.timer_off)), findsNothing);
      expect(
        inScreen(
          find.textContaining(RegExp('zeit|Sekunde|Eile', caseSensitive: false)),
        ),
        findsNothing,
        reason: 'Kein Text drängt zur Zeit',
      );

      // Falscher Betrag: 1 € hinlegen und die Kasse drücken (das Ziel der
      // Klasse-1-Aufträge ist immer mindestens 2 €).
      expect(
        zielBetragVon(tester, satz),
        greaterThan(1),
        reason: 'Der Zielbetrag ist mindestens 2 € (1 € ist sicher falsch)',
      );
      await tippeStueck(tester, 1);
      expect(summeVon(tester), '1 €', reason: 'Die falsche Münze liegt auf dem Tisch');
      await tippeBezahlen(tester);

      expect(
        find.text('Fast! Zähl die Münzen nochmal.').hitTestable(),
        findsOneWidget,
        reason: 'Falscher Betrag erzeugt einen freundlichen Anreiz',
      );
      expect(
        inScreen(find.byKey(MarktKeys.hinweis)),
        findsOneWidget,
        reason: 'Der Hinweis steht auf dem Tisch (markt-hinweis)',
      );
      expect(
        satzVon(tester),
        satz,
        reason: 'Dieselbe Aufgabe bleibt gestellt (neuer Versuch)',
      );
      expect(
        inScreen(find.byIcon(Icons.close)),
        findsNothing,
        reason: 'Kein rotes X, keine Bestrafung',
      );

      // Neuer Versuch (seit Issue 6 ohne „Zurück“-Knopf): Die 1 € bleibt
      // liegen, das Kind legt den Rest des richtigen Betrags dazulegen und
      // bezahlt – dann die übrigen Aufträge lösen.
      erwarteKeinZurueckKnopf(tester, 'Nach dem Hinweis');
      expect(summeVon(tester), '1 €', reason: 'Ohne „Zurück“ bleibt die Münze liegen');
      await legeRestHin(tester, zielBetragVon(tester, satz));
      await tippeBezahlen(tester);
      expect(
        find.text('Super! Die Kasse klingelt!').hitTestable(),
        findsOneWidget,
        reason: 'Der richtig bezahlte Auftrag wird gefeiert',
      );
      await tester.pump(const Duration(milliseconds: 1900));

      await spieleRunde(tester, bereitsGeloest: 1);

      // Kein Abzug: alle 5 Aufträge zählen voll – XP und Münz-Bonus
      // ungeschmälert trotz des einen Fehlversuchs.
      expect(imRundenEnde(find.text('Runde geschafft!')), findsOneWidget);
      expect(find.text('Markt geschlossen!'), findsNothing);
      expect(
        imRundenEnde(find.text('5 von 5 Aufträgen geschafft')),
        findsNothing,
        reason: 'Die Auftrags-Zeile ist dem gemeinsamen Rundenende gewichen',
      );
      // Quote 5 von 6 Versuchen (83 %) → zwei Sterne als Grafiken, einer leer.
      expect(imRundenEnde(bildMitAsset(BilderbuchAssets.stern)), findsNWidgets(2));
      expect(imRundenEnde(bildMitAsset(BilderbuchAssets.sternLeer)), findsOneWidget);
      expect(imRundenEnde(find.byIcon(Icons.star)), findsNothing);
      expect(
        tester.widget<Text>(imRundenEnde(key('markt-xp'))).data,
        '+5 XP',
        reason: 'Der Fehlversuch zieht keine XP ab (1 je Auftrag, alle 5 voll)',
      );
      expect(
        tester.widget<Text>(imRundenEnde(key('markt-muenzen'))).data,
        '+7',
        reason:
            'Der Münz-Badge „+7“ bleibt ungeschmälert (5 Aufträge + 2 '
            'Rundenbonus; Entwurf 09: Münz-Grafik + Zahl)',
      );
      expect(
        imRundenEnde(bildMitAsset(BilderbuchAssets.muenze)),
        findsOneWidget,
        reason: 'Der Münz-Badge trägt die Münz-Grafik (Entwurf 09)',
      );
    },
  );

  testWidgets(
    'N11-4: Perfekte Runde gibt 3 Sterne, +5 XP und +7 Münzen; die nächste '
    'Runde schaltet das nächste Markt-Sticker-Motiv frei; „Fertig“ führt '
    'zurück',
    (tester) async {
      await starteMarkt(tester);

      await spieleRunde(tester);

      expect(imRundenEnde(find.text('Runde geschafft!')), findsOneWidget);
      expect(
        imRundenEnde(find.text('5 von 5 Aufträgen geschafft')),
        findsNothing,
        reason: 'Die Auftrags-Zeile ist dem gemeinsamen Rundenende gewichen',
      );
      expect(
        imRundenEnde(bildMitAsset(BilderbuchAssets.stern)),
        findsNWidgets(3),
        reason: '100 % Erfolgsquote → 3 Sterne',
      );
      expect(imRundenEnde(bildMitAsset(BilderbuchAssets.sternLeer)), findsNothing);
      expect(imRundenEnde(find.byIcon(Icons.star)), findsNothing);
      expect(
        tester.widget<Text>(imRundenEnde(key('markt-xp'))).data,
        '+5 XP',
        reason: 'XP: 1 je gelöstem Kundenauftrag',
      );
      expect(
        tester.widget<Text>(imRundenEnde(key('markt-muenzen'))).data,
        '+7',
        reason: 'Münz-Bonus: 1 je Auftrag + 2 Rundenbonus',
      );
      expect(imRundenEnde(find.text('Neuer Sticker')), findsOneWidget);
      expect(
        tester.widget<Text>(imRundenEnde(key('markt-sticker-name'))).data,
        // Issue #4: Am Rundenende steht der Name des Motivs der gewählten
        // Welt (unter flutter test: Fahrzeuge, `main.dart`) – Markt-Sticker 1
        // = Slot 9 „Lastwagen“ – nicht mehr der Spiel-Katalog-Name
        // „Glücks-Apfel“.
        'Lastwagen',
        reason: 'Die erste Runde schaltet das erste Motiv frei',
      );
      expect(
        imRundenEnde(find.text('Neuer Markt-Sticker: Lastwagen')),
        findsNothing,
        reason: 'Die alte Textform ist der Sticker-Karte gewichen (AP9)',
      );
      expect(
        imRundenEnde(find.text('Glücks-Apfel')),
        findsNothing,
        reason: 'Der alte Spiel-Katalog-Name steht nicht mehr am Rundenende',
      );

      // „Nochmal“: zweite Runde – dasselbe System schaltet das NÄCHSTE
      // Motiv frei.
      await nochmal(tester);
      await spieleRunde(tester);
      expect(
        tester.widget<Text>(imRundenEnde(key('markt-sticker-name'))).data,
        // Markt-Sticker 2 = Slot 10 „Bagger“ in der Welt Fahrzeuge.
        'Bagger',
        reason:
            'Die zweite Runde muss das NÄCHSTE Motiv über dasselbe System '
            'freischalten',
      );
      expect(
        imRundenEnde(find.text('Lastwagen')),
        findsNothing,
        reason:
            'Das Motiv der ersten Runde steht am zweiten Rundenende nicht '
            'mehr',
      );
      expect(
        imRundenEnde(find.text('Karotten-Bund')),
        findsNothing,
        reason: 'Der alte Spiel-Katalog-Name steht nicht mehr am Rundenende',
      );

      // „Fertig“ beendet das Spiel und führt zurück zum Home-Screen; dort
      // zeigt die Münz-Pille den Belohnungsbestand: Beide Münz-Boni sind
      // angekommen (20 + 7 + 7 = 34).
      await fertig(tester);
      erwarteHomeScreen(tester);
      expect(
        find.byKey(homeMarkt),
        findsOneWidget,
        reason: 'Zurück am Home-Screen',
      );
      expect(
        screen(),
        findsNothing,
        reason: 'Der Markt ist geschlossen',
      );
      expect(
        muenzBestandAufHome(tester),
        '34',
        reason:
            'Die Münz-Boni beider Runden sind im bestehenden Belohnungs-'
            'bestand angekommen (20 + 7 + 7)',
      );
    },
  );

  testWidgets(
    'N11-2: Aufgaben folgen der Geraden – Zusammenzählen, Wechselgeld, '
    'Anzahlen vergleichen in Klasse 1; ab Klasse 3 Vielfach-Käufe '
    '(„3 Tüten à 5“) und Teilen („18 ÷ 3“) über den gemeinsamen Generator',
    (tester) async {
      await starteMarkt(tester);

      var richtige = 0;
      final klasse1Zahlen = <int>[];
      var klasse1HatKunde = false;
      var klasse1HatWechselgeld = false;
      var klasse1HatVergleich = false;
      var klasse3VielfachSpruch = '';
      var klasse3TeilSpruch = '';
      var klasse3HatTeilenOberflaeche = false;
      var klasse3GrossePreise = <int>[];
      var klasse3Scheine = false;

      // Aufstiegs-Heuristik (Entscheid A): 10 richtige Antworten → nächste
      // Klasse, app-weit über den Fortschritt in lib/progress; die Runde
      // friert ihre Klasse beim Start ein. 5 Aufträge je Runde ⇒ Runde 5
      // startet mit Klasse 3 (20 richtige zuvor).
      int erwarteteKlasse() =>
          1 + (richtige >= 10 ? 1 : 0) + (richtige >= 20 ? 1 : 0);

      for (var rundenNr = 1; rundenNr <= 5; rundenNr++) {
        final klasse = erwarteteKlasse();
        final sprueche = <String>[];

        for (var auftrag = 0; auftrag < 5; auftrag++) {
          final satz = satzVon(tester);
          sprueche.add(satz);

          if (klasse == 1) {
            // Die Zahlen des Auftrags: Preise auf den Schildern, Schein im
            // Satz, Anzahlen auf den Stapel-Karten.
            final zahlen = <int>[
              ...preise(tester),
              if (wechselSatz.hasMatch(satz))
                int.parse(wechselSatz.firstMatch(satz)!.group(3)!),
              if (vergleichSatz.hasMatch(satz)) ...[
                int.parse(schildUnter(tester, 'markt-stapel-a')),
                int.parse(schildUnter(tester, 'markt-stapel-b')),
              ],
            ];
            klasse1Zahlen.addAll(zahlen);
            if (kundenSatz.hasMatch(satz)) klasse1HatKunde = true;
            if (wechselSatz.hasMatch(satz)) klasse1HatWechselgeld = true;
            if (vergleichSatz.hasMatch(satz)) klasse1HatVergleich = true;
            expect(
              vielfachSatz.hasMatch(satz),
              isFalse,
              reason: 'Klasse 1 hat noch keine Vielfach-Käufe („$satz“)',
            );
            expect(
              teilSatz.hasMatch(satz),
              isFalse,
              reason: 'Klasse 1 hat noch kein Teilen („$satz“)',
            );
          }
          if (klasse == 3 && vielfachSatz.hasMatch(satz)) {
            klasse3VielfachSpruch = satz;
            // Vielfach-Kauf: „n Waren für je p €“ – die Waren-Reihe zeigt n
            // gleiche Waren mit dem Preis p auf dem Schild.
            final m = vielfachSatz.firstMatch(satz)!;
            final n = int.parse(m.group(1)!);
            final p = int.parse(m.group(3)!);
            expect(
              preisSchilder(tester),
              List.filled(n, '$p €'),
              reason: 'Der Vielfach-Kauf zeigt $n Waren à $p € mit Preisschild',
            );
          }
          if (klasse == 3 && teilSatz.hasMatch(satz)) {
            // Teilen (N11-2: „ab Klasse 3 auch Malnehmen/Teilen“): Der
            // Gesamtmenge wird gerecht auf die Tüten verteilt – sichtbar als
            // Äpfel-Haufen und Tüten-Karte, beantwortet über Antwort-Blasen.
            klasse3TeilSpruch = satz;
            final match = teilSatz.firstMatch(satz)!;
            final aepfel = int.parse(match.group(1)!);
            final tueten = int.parse(match.group(2)!);
            final jeTuete = aepfel ~/ tueten;
            expect(
              aepfel % tueten,
              0,
              reason: 'Teilen ist restfrei ($aepfel ÷ $tueten)',
            );
            expect(
              schildUnter(tester, 'markt-teilen-aepfel'),
              '$aepfel',
              reason: 'Der Haufen zeigt die Gesamtmenge des Satzes',
            );
            expect(
              schildUnter(tester, 'markt-teilen-tueten'),
              '$tueten',
              reason: 'Die Tüten-Karte zeigt den Teiler des Satzes',
            );
            final blasen = <String>{
              for (var i = 0; i < 6; i++)
                if (inScreen(key('markt-antwort-$i')).evaluate().isNotEmpty)
                  tester
                      .widgetList<Text>(
                        find.descendant(
                          of: inScreen(key('markt-antwort-$i')),
                          matching: find.byType(Text),
                        ),
                      )
                      .map((t) => t.data ?? '')
                      .first,
            };
            expect(
              blasen,
              contains('$jeTuete'),
              reason: 'Die richtige Teil-Antwort ist als Blase wählbar',
            );
            klasse3HatTeilenOberflaeche = true;
          }
          if (klasse == 3 && kundenSatz.hasMatch(satz)) {
            klasse3GrossePreise.addAll(preise(tester));
          }
          if (klasse == 3 &&
              inScreen(key('markt-schein-100')).evaluate().isNotEmpty) {
            klasse3Scheine = true;
          }

          await loeseAuftrag(tester);
          richtige++;
        }

        await tester.pump(const Duration(milliseconds: 300));
        expect(
          imRundenEnde(find.text('Runde geschafft!')),
          findsOneWidget,
          reason: 'Runde $rundenNr endet mit der Ergebnis-Anzeige',
        );

        if (rundenNr < 5) {
          await nochmal(tester);
        }
      }

      // Klasse 1 (Runden 1–2): Zahlenraum 20, alle drei leichten Familien.
      expect(
        klasse1Zahlen.every((zahl) => zahl <= 20),
        isTrue,
        reason: 'Klasse 1 bleibt im Zahlenraum 20 ($klasse1Zahlen)',
      );
      expect(klasse1HatKunde, isTrue, reason: 'Zusammenzählen kommt vor');
      expect(klasse1HatWechselgeld, isTrue, reason: 'Wechselgeld kommt vor');
      expect(klasse1HatVergleich, isTrue, reason: 'Anzahlen vergleichen kommt vor');

      // Klasse 3 (Runde 5): Vielfach-Kauf (Malnehmen) und größere Beträge.
      expect(
        klasse3VielfachSpruch,
        isNotEmpty,
        reason:
            'Ab Klasse 3 kommt der Vielfach-Kauf dazu (Malnehmen, z. B. '
            '„3 Bälle für je 5 €“). Bleibt er aus, ist die Runde nicht auf '
            'Klasse 3 gestiegen – der Lernstand aus lib/progress erreicht das '
            'Spiel dann nicht (Entscheidung A).',
      );
      expect(
        vielfachSatz.hasMatch(klasse3VielfachSpruch),
        isTrue,
        reason: 'Der Vielfach-Spruch folgt dem Format „Ich nehme n X für je p €“',
      );
      expect(
        klasse3TeilSpruch,
        isNotEmpty,
        reason:
            'Ab Klasse 3 kommt das Teilen dazu (z. B. „18 Äpfel gerecht auf '
            '3 Tüten“). Bleibt er aus, ist der Malnehmen/Teilen-Teil von '
            'N11-2 nur halb umgesetzt.',
      );
      expect(
        teilSatz.hasMatch(klasse3TeilSpruch),
        isTrue,
        reason: 'Der Teil-Spruch folgt dem Format „gesamt ÷ tüten“',
      );
      expect(
        klasse3HatTeilenOberflaeche,
        isTrue,
        reason:
            'Die Teil-Aufgabe ist in die Spielwelt verwoben: Haufen und '
            'Tüten sind sichtbar, die Antwort wird über Blasen getippt',
      );
      expect(
        klasse3GrossePreise.any((zahl) => zahl >= 40),
        isTrue,
        reason:
            'Die Klasse-3-Preise liegen deutlich über dem Klasse-1-Raum '
            '($klasse3GrossePreise)',
      );
      expect(
        klasse3Scheine,
        isTrue,
        reason: 'Ab Klasse 3 hält der Geldschlitten große Scheine bereit',
      );
    },
  );
}
