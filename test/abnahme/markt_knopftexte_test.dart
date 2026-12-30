import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/widgets/bonbon_knopf.dart';

import '../golden/golden_helfer.dart' show ladeBilderbuchSchriften;
import 'spiel_ablauf_helfer.dart';

/// Abnahme Issue 6 AP1 – Knopf-Texte im Mathe-Markt passen zur Aufgabe.
///
/// Akzeptanzkriterien der Spezifikation:
///
/// 1. „Bei `MarktAuftragArt.verkaeufer` (z. B. Aufgabe „Wie viel Wechselgeld
///    bekomme ich?“) zeigt der grüne Knopf „Fertig“, bei allen anderen
///    Auftragsarten „Bezahlen“.“
/// 2. „Der Knopf „Zurück“ (`MarktTexte.zuruecklegen`) ist weg; der zugehörige
///    Key in `markt_keys.dart` bleibt unverändert.“
///
/// Gespielt wie ein Kind es erlebt: App öffnen (echte App-Wurzel aus
/// `main.dart`), auf dem Home die Karte „Mathe-Markt“ antippen, Wizzys Satz
/// lesen und auf den grünen Knopf schauen; den Auftrag lösen, den nächsten
/// Satz lesen – durch alle Auftragsarten einer Runde. Die Klasse-3-Runde
/// deckt Kunde, Verkäufer, Stapel-Vergleich, Vielfach-Kauf und Teilen ab, die
/// Einstiegsstufe zusätzlich das Zählen; bei Vergleich, Teilen und Zählen
/// steht statt der Kasse eine Antwort-Blase (kein grüner Knopf). In jedem
/// Zustand: nirgends ein „Zurück“-Knopf (weder Text noch Key), und der grüne
/// Knopf steht allein, mittig, mindestens 72 dp hoch.
///
/// Dass `MarktTexte.zuruecklegen` entfernt ist, stellt der Kompilauf fest
/// (jede Referenz darauf bricht `flutter analyze`); hier ist geprüft, was das
/// Kind sieht: kein Widget mit dem Key des früheren Knopfs, kein „Zurück“.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const kleinGeraet = Size(600, 960);
  const grossGeraet = Size(800, 1280);
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Wizzys Satz zum Zähl-Auftrag der Einstiegsstufe (die Anzahl steht
  /// nirgends im Satz).
  const zaehlSatz = 'Wie viele Äpfel hat der Stapel? Zähl sie!';

  setUpAll(ladeBilderbuchSchriften);

  /// Startet die echte App mit einem Kind in Klasse [klasse] und öffnet den
  /// Mathe-Markt über die Home-Karte – der erste Auftrag steht.
  Future<void> starteMarkt(
    WidgetTester tester, {
    required int klasse,
    required Size groesse,
  }) async {
    final controller = ProgressController(
      initialState: ProgressState(lernstand: Lernstand(klasse: klasse)),
    );
    addTearDown(controller.dispose);
    await starteAppMitStand(tester, groesse, controller);
    await oeffneMarkt(tester);
    await ladeBilder(tester);
  }

  /// Der grüne Knopf der Kasse trägt den Text [text] – gelesen wie ein Kind
  /// ihn liest: auf dem Knopf, der unter dem Tisch steht. Er ist der einzige
  /// Knopf der Knopfzeile, steht allein mittig und ist mindestens 72 dp hoch
  /// (Touch-Ziel, Konvention). [satz] nennt die Aufgabe, zu der er gehört.
  void pruefeGruenenKnopf(
    WidgetTester tester,
    Size groesse,
    String text, {
    required String satz,
    required String was,
  }) {
    final knopf = imMarkt(find.byKey(MarktKeys.bezahlen));
    expect(
      knopf.hitTestable(),
      findsOneWidget,
      reason: '$was: Der grüne Knopf der Kasse steht unter dem Tisch – '
          'Aufgabe „$satz“',
    );
    final label = find.descendant(of: knopf, matching: find.byType(Text));
    expect(
      tester.widgetList<Text>(label).map((t) => t.data).toList(),
      <String>[text],
      reason: '$was: Der grüne Knopf heißt „$text“ (Aufgabe „$satz“) – '
          'Issue 6: Der Text passt zur Aufgabe',
    );
    expect(
      imMarkt(find.byType(BonbonKnopf)),
      findsOneWidget,
      reason: '$was: Der grüne Knopf steht allein in der Knopfzeile – kein '
          'zweiter Knopf mehr daneben („Zurück“ ist weg)',
    );
    final r = tester.getRect(knopf);
    expect(
      r.height,
      greaterThanOrEqualTo(72),
      reason: '$was: Touch-Ziel des grünen Knopfs nie unter 72 dp ($r)',
    );
    expect(
      (r.center.dx - groesse.width / 2).abs(),
      lessThanOrEqualTo(1.5),
      reason: '$was: Der grüne Knopf steht allein mittig ($r)',
    );
    expect(
      find.descendant(of: knopf, matching: find.byIcon(Icons.check)),
      findsOneWidget,
      reason: '$was: Der Kassen-Knopf trägt den Haken (unveränderte Optik)',
    );
    expect(tester.takeException(), isNull, reason: '$was: kein Überlauf');
  }

  /// Kein „Zurück“ mehr im Markt: kein Widget trägt den Key des früheren
  /// Knopfs, nirgends steht der Text.
  void pruefeKeinZurueck(WidgetTester tester, {required String was}) {
    expect(
      imMarkt(find.byKey(MarktKeys.zuruecklegen)),
      findsNothing,
      reason: '$was: Kein Widget trägt den Key des früheren „Zurück“-Knopfs '
          '(markt-zuruecklegen) – Issue 6: der Knopf ist weg',
    );
    expect(
      imMarkt(find.text('Zurück')),
      findsNothing,
      reason: '$was: Im Mathe-Markt steht nirgends „Zurück“ – Issue 6',
    );
    expect(
      imMarkt(find.text('Zurücklegen')),
      findsNothing,
      reason: '$was: Im Mathe-Markt steht nirgends „Zurücklegen“ – Issue 6',
    );
  }

  /// Aufgaben mit Antwort-Blasen (Vergleich, Teilen, Zählen) haben keine
  /// Kasse – und auch dort keinen „Zurück“-Knopf.
  void pruefeOhneKasse(WidgetTester tester, {required String was}) {
    expect(
      imMarkt(find.byKey(MarktKeys.bezahlen)),
      findsNothing,
      reason: '$was: Antwort-Blasen statt Kasse – kein grüner Knopf',
    );
    expect(
      imMarkt(find.text(MarktTexte.fertig)),
      findsNothing,
      reason: '$was: kein „Fertig“-Knopf (nur die Antwort-Blasen)',
    );
    expect(
      imMarkt(find.text(MarktTexte.bezahlen)),
      findsNothing,
      reason: '$was: kein „Bezahlen“-Knopf (nur die Antwort-Blasen)',
    );
    pruefeKeinZurueck(tester, was: was);
    expect(marktAntwort(0).hitTestable(), findsOneWidget, reason: '$was: Antwort-Blasen');
    expect(tester.takeException(), isNull, reason: '$was: kein Überlauf');
  }

  /// Bildschirmfoto für den Owner (kein Kriterium): kurz warten, damit der
  /// Touch-Splash des zuletzt getippten Stücks abgeklungen ist.
  Future<void> foto(WidgetTester tester, String name) async {
    await ladeBilder(tester);
    await tester.pump(const Duration(milliseconds: 600));
    await bildschirmfoto(tester, name);
  }

  // ---- Kriterium 2: Key des früheren Knopfs bleibt unverändert ------------

  test(
    'Issue 6 AP1: Der Key des früheren „Zurück“-Knopfs bleibt in markt_keys.dart '
    'unverändert (Name und Wert) – nur der Knopf ist weg',
    () {
      // Der Key ist Teil des stabilen Vertrags der Markt-Keys (N11): gleicher
      // Typ, gleicher Wert wie vor Issue 6.
      expect(MarktKeys.zuruecklegen, isA<ValueKey<String>>());
      expect(
        (MarktKeys.zuruecklegen as ValueKey<String>).value,
        'markt-zuruecklegen',
        reason: 'MarktKeys.zuruecklegen behält Name und Wert (Issue 6, '
            'Kriterium 2)',
      );
      expect(MarktKeys.bezahlen, const ValueKey<String>('markt-bezahlen'));
    },
  );

  // ---- Kriterium 1: Knopf-Text je Auftragsart (Klasse 3) ------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'Issue 6 AP1: Kunde → „Bezahlen“, Verkäufer („Wie viel Wechselgeld bekomme '
      'ich?“) → „Fertig“, Vielfach-Kauf → „Bezahlen“; Vergleich und Teilen ohne '
      'Kasse – nirgends „Zurück“, der grüne Knopf allein mittig ≥ 72 dp '
      '($name dp, Klasse 3, echte App)',
      (tester) async {
        await starteMarkt(tester, klasse: 3, groesse: groesse);

        // Auftrag 1 – Kunde: zwei Waren zusammenzählen, der Knopf heißt
        // „Bezahlen“.
        var satz = marktSatzVon(tester);
        expect(
          kundenSatz.hasMatch(satz),
          isTrue,
          reason: 'Der erste Auftrag ist der Kunde – gelesen: „$satz“',
        );
        pruefeGruenenKnopf(
          tester,
          groesse,
          MarktTexte.bezahlen,
          satz: satz,
          was: 'Kunden-Auftrag',
        );
        pruefeKeinZurueck(tester, was: 'Kunden-Auftrag');
        await foto(tester, 'issue6-ap1-markt-kunde-$name');

        // Auftrag 2 – Verkäufer: „… Wie viel Wechselgeld bekomme ich?“ – das
        // Kind gibt Geld heraus, der Knopf heißt „Fertig“.
        await loeseMarktAuftrag(tester);
        satz = marktSatzVon(tester);
        expect(
          wechselSatz.hasMatch(satz),
          isTrue,
          reason: 'Der zweite Auftrag ist der Verkäufer – gelesen: „$satz“',
        );
        expect(satz, contains('Wie viel Wechselgeld bekomme ich?'));
        expect(
          imMarkt(find.text(MarktTexte.wechselgeld)),
          findsOneWidget,
          reason: 'Die Tisch-Karte ist auf „Wechselgeld“ gestellt',
        );
        pruefeGruenenKnopf(
          tester,
          groesse,
          MarktTexte.fertig,
          satz: satz,
          was: 'Verkäufer-Auftrag (Wechselgeld)',
        );
        expect(
          imMarkt(find.text(MarktTexte.bezahlen)),
          findsNothing,
          reason: 'Beim Wechselgeld-Auftrag steht nirgends „Bezahlen“ – Issue 6',
        );
        pruefeKeinZurueck(tester, was: 'Verkäufer-Auftrag');
        await foto(tester, 'issue6-ap1-markt-wechselgeld-$name');

        // Auch nach einem Fehlversuch (zu wenig hingelegt, Kasse gedrückt)
        // bleibt „Fertig“ – der Knopf wechselt seinen Text nicht mit der
        // Tisch-Summe, sondern mit der Aufgabe.
        final m = wechselSatz.firstMatch(satz)!;
        final wechselgeld =
            int.parse(m.group(3)!) - preisDerWare(tester, m.group(2)!);
        expect(
          wechselgeld,
          greaterThan(1),
          reason: 'Das Wechselgeld ist mehr als das kleinste Stück (1 €)',
        );
        await tippeStueck(tester, 1);
        await tippeBezahlen(tester);
        expect(
          imMarkt(find.byKey(MarktKeys.hinweis)).hitTestable(),
          findsOneWidget,
          reason: 'Zu wenig Wechselgeld: der freundliche Hinweis',
        );
        pruefeGruenenKnopf(
          tester,
          groesse,
          MarktTexte.fertig,
          satz: satz,
          was: 'Verkäufer-Auftrag nach einem Fehlversuch',
        );
        // Das Kind legt das fehlende Geld dazu und drückt „Fertig“.
        await legeBetragHin(tester, wechselgeld - 1);
        expect(
          tester.widget<Text>(imMarkt(find.byKey(MarktKeys.summe))).data,
          '$wechselgeld €',
          reason: 'Das Wechselgeld liegt vollständig auf dem Tisch',
        );
        await tippeBezahlen(tester);
        expect(
          find.text(MarktTexte.lob).hitTestable(),
          findsOneWidget,
          reason: '„Fertig“ mit dem richtigen Wechselgeld löst den Auftrag',
        );
        await tester.pump(const Duration(milliseconds: 1900));

        // Auftrag 3 – Stapel-Vergleich: Antwort-Blasen, keine Kasse.
        satz = marktSatzVon(tester);
        expect(
          vergleichSatz.hasMatch(satz),
          isTrue,
          reason: 'Der dritte Auftrag ist der Stapel-Vergleich – gelesen: „$satz“',
        );
        pruefeOhneKasse(tester, was: 'Stapel-Vergleich');
        await loeseMarktAuftrag(tester);

        // Auftrag 4 – Vielfach-Kauf („3 Bälle für je 5 €“): wieder Kasse,
        // der Knopf heißt „Bezahlen“.
        satz = marktSatzVon(tester);
        expect(
          vielfachSatz.hasMatch(satz),
          isTrue,
          reason: 'Der vierte Auftrag ist der Vielfach-Kauf – gelesen: „$satz“',
        );
        expect(
          imMarkt(find.text(MarktTexte.fertig)),
          findsNothing,
          reason: 'Beim Vielfach-Kauf steht nirgends „Fertig“',
        );
        pruefeGruenenKnopf(
          tester,
          groesse,
          MarktTexte.bezahlen,
          satz: satz,
          was: 'Vielfach-Kauf',
        );
        pruefeKeinZurueck(tester, was: 'Vielfach-Kauf');
        await foto(tester, 'issue6-ap1-markt-vielfach-$name');
        await loeseMarktAuftrag(tester);

        // Auftrag 5 – Teilen: Antwort-Blasen, keine Kasse.
        satz = marktSatzVon(tester);
        expect(
          teilSatz.hasMatch(satz),
          isTrue,
          reason: 'Der fünfte Auftrag ist das Teilen – gelesen: „$satz“',
        );
        pruefeOhneKasse(tester, was: 'Teilen');

        // Runde zu Ende: das Rundenende steht („Nochmal“/„Fertig“), kein
        // „Zurück“-Knopf der Kasse.
        await loeseMarktAuftrag(tester);
        expect(marktRundenEnde().hitTestable(), findsOneWidget);
        expect(
          imMarkt(find.byKey(MarktKeys.zuruecklegen)),
          findsNothing,
          reason: 'Auch im Rundenende kein Widget mit dem Zurück-Knopf-Key',
        );
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 1: Einstiegsstufe – Kunde „Bezahlen“, Zählen ohne Kasse --

  testWidgets(
    'Issue 6 AP1: Einstiegsstufe (Vorschule) – Kunde → „Bezahlen“, Zählen → '
    'Antwort-Blasen ohne Kasse; nirgends „Zurück“ (800x1280 dp, echte App)',
    (tester) async {
      await starteMarkt(tester, klasse: Lernstand.einstiegsStufe, groesse: grossGeraet);

      var satz = marktSatzVon(tester);
      expect(
        kundenSatz.hasMatch(satz),
        isTrue,
        reason: 'Der Einstieg ist der Kunde – gelesen: „$satz“',
      );
      pruefeGruenenKnopf(
        tester,
        grossGeraet,
        MarktTexte.bezahlen,
        satz: satz,
        was: 'Einstiegsstufe, Kunden-Auftrag',
      );
      pruefeKeinZurueck(tester, was: 'Einstiegsstufe, Kunden-Auftrag');

      // Auftrag lösen (Preise der beiden Waren), dann der Zähl-Auftrag.
      final m = kundenSatz.firstMatch(satz)!;
      final ziel =
          preisDerWare(tester, m.group(2)!) + preisDerWare(tester, m.group(4)!);
      await legeBetragHin(tester, ziel);
      await tippeBezahlen(tester);
      expect(find.text(MarktTexte.lob).hitTestable(), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1900));

      satz = marktSatzVon(tester);
      expect(
        satz,
        zaehlSatz,
        reason: 'Der zweite Auftrag der Einstiegsstufe ist das Zählen',
      );
      pruefeOhneKasse(tester, was: 'Einstiegsstufe, Zähl-Auftrag');
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
