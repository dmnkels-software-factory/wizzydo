import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/ui/screens/market/antwort_blase.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/screens/market/waren_regal.dart';
import 'package:lernolino/widgets/hinweis_banner.dart';
import 'package:material_ui/material_ui.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme Issue #7 / AP1 – „Mathe-Markt Vergleich: zwei Fragen, aber nur
/// Antworten für eine“: Der Vergleichs-Auftrag läuft zweistufig – erst wählt
/// das Kind den größeren Stapel (dabei spielt ein falscher Stapel nur den
/// Fehlerklang und zählt nirgends), dann die Zahl wie bisher – und die Runde
/// zählt den Auftrag genau einmal.
///
/// Kriterien der Spezifikation (AK1–AK4; AK5 sind die Prüfbefehle):
///
/// 1. „Öffnet das Kind einen Vergleichs-Auftrag, sieht es den Text „Welcher
///    Stapel hat mehr Äpfel?“, zwei Stapel und keine Antwortblasen; beide
///    Stapel lassen sich antippen, jede Tap-Fläche ist mindestens 72×72 dp
///    groß.“
/// 2. „Ein Tipp auf den kleineren Stapel spielt den Fehlerklang; der
///    Bildschirm bleibt in Schritt 1 (Text unverändert, weiterhin keine
///    Antwortblasen); der Lernstand verzeichnet keinen Fehlversuch.“
/// 3. „Ein Tipp auf den größeren Stapel wechselt den Text zu „Wie viele
///    mehr?“ und zeigt die Antwortblasen; die Zahl-Auswahl funktioniert wie
///    bisher (richtige Zahl schließt den Auftrag ab, falsche Zahl spielt den
///    Fehlerklang).“
/// 4. „Durchläuft das Kind beide Schritte – auch nach einem oder mehreren
///    falschen Stapeln –, zählt die Runde den Auftrag genau einmal.“
///
/// Gespielt wie ein Kind es erlebt: die echte App-Wurzel aus `main.dart`
/// starten (Ton über das aufzeichnende Backend, Fortschritt über den
/// injizierten Controller – beides Test-Seams der Wurzel), auf dem Home die
/// Karte „Mathe-Markt“ antippen, die ersten zwei Aufträge an der Kasse lösen,
/// dann beim dritten Auftrag (Stapel-Vergleich) die Zahlen auf den
/// Preisschildern lesen und den Stapel antippen. Der Fehlerklang ist am
/// Backend nachweisbar (`AudioService.wrongAsset`), der Lernstand am
/// injizierten Controller – verglichen wird alles, was ein Fehlversuch
/// ändern würde: Stufe, Antwortfenster, Fehler in Folge, Spiel der letzten
/// Antwort. Auf beiden Zielgeräten (Fire HD 10 600×960 dp, Lenovo M10 Plus
/// 800×1280 dp) und mit geladenen Schriften, damit die Bildschirmfotos lesbar
/// sind.
void main() {
  setUpAll(ladeBilderbuchSchriften);

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const geraete = <(String, Size)>[
    ('600x960', Size(600, 960)),
    ('800x1280', Size(800, 1280)),
  ];

  /// Dauer des Lobs zwischen zwei Aufträgen (Rundenlogik 1,6 s) plus Puffer.
  const lobDauer = Duration(milliseconds: 1900);

  /// Die Sätze des Stapel-Vergleichs, wie ein Kind sie liest.
  const stapelwahlSatz = 'Welcher Stapel hat mehr Äpfel?';
  const zahlenwahlSatz = 'Wie viele mehr?';
  const zwitterSatz = 'Welcher Stapel hat mehr Äpfel? Wie viele mehr?';

  /// Mindest-Touch-Ziel (Konvention „Touch-Ziele mindestens 72 dp“).
  const touchMin = 72.0;

  /// Der Lernstand, wie ihn ein Fehlversuch ändern würde: Stufe und
  /// Antwortfenster (dauerhaft, Gleichheit von `Lernstand`), Fehler in Folge
  /// und das Spiel der letzten Antwort (Sitzung, die `==` bewusst ausnimmt).
  (Lernstand, int, MatheSpiel?) lernstand(ProgressController controller) {
    final l = controller.state.lernstand;
    return (l, l.fehlerInFolge, l.letztesSpiel);
  }

  /// Assets der seit dem letzten Aufruf gespielten Effekte (keine Musik).
  List<String> effekte(RecordingSoundBackend backend) =>
      backend.plays.map((call) => call.asset!).toList();

  /// Ein Satz [text] im Mathe-Markt.
  Finder satz(String text) => imMarkt(find.text(text));

  /// Tap-Fläche des Stapels [seite] (`a`/`b`): der `GestureDetector` mit dem
  /// touch-Key der Konvention um die Stapel-Karte.
  Finder stapelFlaeche(String seite) =>
      imMarkt(find.byKey(ValueKey<String>('touch-stapel-markt-$seite')));

  /// Bild-Widgets mit der Grafik [asset] (Image.asset ggf. mit ResizeImage).
  Finder bild(String asset) => find.byWidgetPredicate((w) {
        if (w is! Image) return false;
        final provider = w.image;
        if (provider is AssetImage) return provider.assetName == asset;
        if (provider is ResizeImage && provider.imageProvider is AssetImage) {
          return (provider.imageProvider as AssetImage).assetName == asset;
        }
        return false;
      });

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße mit
  /// aufzeichnendem Ton und eigenem Fortschritt, öffnet den Mathe-Markt wie
  /// ein Kind (Karte „Mathe-Markt“) und löst die ersten zwei Aufträge an der
  /// Kasse – danach steht der dritte Auftrag, der Stapel-Vergleich, in
  /// Schritt 1. Der Seed legt die Aufträge der Runde fest (wie AP6).
  Future<ProgressController> starteBisStapelwahl(
    WidgetTester tester,
    Size groesse,
    RecordingSoundBackend backend,
  ) async {
    final controller = ProgressController();
    addTearDown(controller.dispose);
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      LernolinoApp(
        soundBackend: backend,
        progressController: controller,
        marktSeed: spielSeed,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    await oeffneMarkt(tester);
    await loeseMarktAuftrag(tester);
    await loeseMarktAuftrag(tester);
    expect(
      marktSatzVon(tester),
      stapelwahlSatz,
      reason:
          'Der dritte Auftrag ist der Stapel-Vergleich und startet in Schritt 1 '
          '– gelesen: „${marktSatzVon(tester)}“',
    );
    return controller;
  }

  /// AK1 – Schritt 1, wie ein Kind ihn sieht: nur der Satz „Welcher Stapel
  /// hat mehr Äpfel?“ (nicht der zweite, nicht der alte Zwitter), zwei
  /// Stapel-Karten mit Äpfeln und Zahl auf dem Preisschild, keine
  /// Antwort-Blasen, keine Kasse, kein Lob; beide Stapel lassen sich antippen
  /// (Tap-Fläche mit Tipp-Handler, an der Karten-Mitte antreffbar), jede
  /// Tap-Fläche ist mindestens 72 × 72 dp groß, die Flächen überlappen nicht.
  /// Liefert die Zahlen der Stapel (A, B), gelesen von den Preisschildern.
  (int, int) pruefeSchrittEins(WidgetTester tester, String name) {
    expect(
      marktSatzVon(tester),
      stapelwahlSatz,
      reason: 'Schritt 1 zeigt nur die Stapel-Frage – gelesen: '
          '„${marktSatzVon(tester)}“',
    );
    expect(satz(stapelwahlSatz), findsOneWidget, reason: 'Der Satz steht im Markt');
    expect(
      satz(zahlenwahlSatz),
      findsNothing,
      reason: 'In Schritt 1 steht die Zahl-Frage noch nicht',
    );
    expect(
      satz(zwitterSatz),
      findsNothing,
      reason: 'Der alte Zwitter aus beiden Fragen ist weg',
    );
    for (var i = 0; i < 6; i++) {
      expect(
        marktAntwort(i),
        findsNothing,
        reason: 'In Schritt 1 gibt es keine Antwort-Blase $i',
      );
    }
    expect(
      imMarkt(find.byType(AntwortBlase)),
      findsNothing,
      reason: 'In Schritt 1 ist keine Antwort-Blase im Baum',
    );
    expect(
      find.byKey(MarktKeys.bezahlen),
      findsNothing,
      reason: 'Beim Stapel-Vergleich gibt es keine Kasse',
    );
    expect(find.byKey(MarktKeys.lob), findsNothing, reason: 'Kein Lob in Schritt 1');

    final zahlen = <int>[];
    for (final (seite, karte) in const [('a', MarktKeys.stapelA), ('b', MarktKeys.stapelB)]) {
      expect(find.byKey(karte), findsOneWidget, reason: 'Stapel-Karte $seite');
      expect(
        find.byKey(karte).hitTestable(),
        findsOneWidget,
        reason: 'Stapel $seite ist an der Karten-Mitte antreffbar',
      );
      final aepfel = find.descendant(of: find.byKey(karte), matching: bild(BilderbuchAssets.apfel));
      expect(aepfel, findsWidgets, reason: 'Stapel $seite zeigt Äpfel als Grafik');
      final schild = find.descendant(of: find.byKey(karte), matching: find.byType(PreisSchild));
      expect(schild, findsOneWidget, reason: 'Stapel $seite trägt sein Preisschild mit der Anzahl');
      zahlen.add(int.parse(schildZahl(tester, karte)));

      // Tap-Fläche: der GestureDetector mit dem touch-Key unter dem Karten-Key
      // trägt den Tipp-Handler und ist mindestens 72 × 72 dp groß.
      final flaeche = stapelFlaeche(seite);
      expect(flaeche, findsOneWidget, reason: 'Tap-Fläche touch-stapel-markt-$seite');
      expect(
        find.descendant(of: find.byKey(karte), matching: flaeche),
        findsOneWidget,
        reason: 'Die Tap-Fläche liegt unter der Stapel-Karte $seite',
      );
      expect(
        tester.widget<GestureDetector>(flaeche).onTap,
        isNotNull,
        reason: 'Stapel $seite lässt sich in Schritt 1 antippen (Tipp-Handler)',
      );
      final flaecheGross = tester.getSize(flaeche);
      expect(
        flaecheGross.width,
        greaterThanOrEqualTo(touchMin),
        reason: 'Tap-Fläche Stapel $seite bei $name ist mindestens 72 dp breit: $flaecheGross',
      );
      expect(
        flaecheGross.height,
        greaterThanOrEqualTo(touchMin),
        reason: 'Tap-Fläche Stapel $seite bei $name ist mindestens 72 dp hoch: $flaecheGross',
      );
      expect(
        tester.getRect(flaeche).contains(tester.getCenter(find.byKey(karte))),
        isTrue,
        reason: 'Die Tap-Fläche umschließt die Mitte der Stapel-Karte $seite',
      );
    }
    expect(
      tester.getRect(stapelFlaeche('a')).overlaps(tester.getRect(stapelFlaeche('b'))),
      isFalse,
      reason: 'Die Tap-Flächen der beiden Stapel überlappen nicht',
    );
    expect(zahlen[0], isNot(zahlen[1]), reason: 'Ein Stapel hat mehr Äpfel als der andere');
    return (zahlen[0], zahlen[1]);
  }

  /// AK2 – ein Tipp auf den kleineren Stapel ([karte]), wie ein Kind ihn
  /// erlebt: nur der Fehlerklang (der [tipps].te bis hierher, sonst nichts);
  /// derselbe Satz, weiterhin keine Antwort-Blasen, beide Stapel bleiben;
  /// kein Lob, kein Hinweis; der Lernstand ist unverändert ([vorher]).
  Future<void> tippeKleinerenStapel(
    WidgetTester tester,
    RecordingSoundBackend backend,
    ProgressController controller,
    Key karte,
    int tipps,
    (Lernstand, int, MatheSpiel?) vorher,
  ) async {
    await tester.tap(find.byKey(karte).hitTestable());
    await tester.pump(const Duration(milliseconds: 120));

    expect(
      effekte(backend),
      List.filled(tipps, AudioService.wrongAsset),
      reason: 'Tipp $tipps auf den kleineren Stapel: nur der bestehende Fehlerklang',
    );
    expect(
      marktSatzVon(tester),
      stapelwahlSatz,
      reason: 'Tipp $tipps: der Bildschirm bleibt in Schritt 1, derselbe Satz – '
          'gelesen: „${marktSatzVon(tester)}“',
    );
    expect(satz(zahlenwahlSatz), findsNothing, reason: 'Tipp $tipps: keine Zahl-Frage');
    expect(
      imMarkt(find.byType(AntwortBlase)),
      findsNothing,
      reason: 'Tipp $tipps: weiterhin keine Antwort-Blasen',
    );
    expect(find.byKey(MarktKeys.stapelA), findsOneWidget, reason: 'Tipp $tipps: Stapel A bleibt');
    expect(find.byKey(MarktKeys.stapelB), findsOneWidget, reason: 'Tipp $tipps: Stapel B bleibt');
    expect(find.byKey(MarktKeys.lob), findsNothing, reason: 'Tipp $tipps: kein Lob');
    expect(
      imMarkt(find.byType(HinweisBanner)),
      findsNothing,
      reason: 'Tipp $tipps: kein Hinweis',
    );
    expect(
      lernstand(controller),
      vorher,
      reason: 'Tipp $tipps: der Lernstand verzeichnet keinen Fehlversuch '
          '(Stufe, Fenster, Fehler in Folge, letztes Spiel) – vorher: $vorher, '
          'jetzt: ${lernstand(controller)}',
    );
  }

  // ---- AK1, AK2, AK4: falsche Stapel, dann zählt die Runde einmal --------
  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP1-1 ($name dp, echte App): Auftrag öffnen → Schritt 1 „Welcher Stapel '
      'hat mehr Äpfel?“, zwei Stapel, keine Blasen, Tap-Flächen ≥ 72 dp → '
      'zweimal der kleinere Stapel: Fehlerklang, Schritt 1 bleibt, kein '
      'Fehlversuch → größerer Stapel: „Wie viele mehr?“ mit Blasen → richtige '
      'Zahl → Lob → Runde zu Ende: 5 Aufträge, „+5 XP“, drei Sterne',
      (tester) async {
        final backend = RecordingSoundBackend();
        final controller = await starteBisStapelwahl(tester, groesse, backend);
        // Bildschirmfotos (kein Prüfkriterium, höchstens 8 je Paket): Schritt 1
        // und Schritt 2 auf beiden Zielgeräten, falscher Stapel und
        // Rundenende nur auf dem großen.
        final grossesGeraet = name == '800x1280';

        // AK1: Schritt 1, wie ihn das Kind beim Öffnen des Auftrags sieht.
        final (a, b) = pruefeSchrittEins(tester, name);
        await ladeBilder(tester);
        await bildschirmfoto(tester, 'ap1-markt-vergleich-schritt1-$name');

        // AK2: der kleinere Stapel – zweimal, wie ein Kind raten würde.
        final kleiner = a < b ? MarktKeys.stapelA : MarktKeys.stapelB;
        final groesser = a < b ? MarktKeys.stapelB : MarktKeys.stapelA;
        final lernstandVor = lernstand(controller);
        backend.calls.clear();
        await tippeKleinerenStapel(
          tester,
          backend,
          controller,
          kleiner,
          1,
          lernstandVor,
        );
        if (grossesGeraet) {
          await bildschirmfoto(tester, 'ap1-markt-vergleich-falscher-stapel-$name');
        }
        await tippeKleinerenStapel(
          tester,
          backend,
          controller,
          kleiner,
          2,
          lernstandVor,
        );

        // AK3: der größere Stapel wechselt in Schritt 2 – die Blasen erscheinen.
        await tester.tap(find.byKey(groesser).hitTestable());
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          marktSatzVon(tester),
          zahlenwahlSatz,
          reason: 'Nach der Wahl des größeren Stapels steht „Wie viele mehr?“ – '
              'gelesen: „${marktSatzVon(tester)}“',
        );
        expect(satz(stapelwahlSatz), findsNothing, reason: 'Die Stapel-Frage ist weg');
        expect(marktAntwort(0), findsOneWidget, reason: 'Schritt 2 zeigt die Antwort-Blasen');
        final blasen = marktAntworten(tester);
        expect(
          blasen.length,
          inInclusiveRange(3, 4),
          reason: '3–4 Antwort-Blasen mit Zahlen in Schritt 2',
        );
        expect(
          blasen.map((x) => x.$2),
          contains(a - b),
          reason: 'Das Ergebnis $a − $b steht auf einer Blase',
        );
        expect(
          effekte(backend),
          [AudioService.wrongAsset, AudioService.wrongAsset],
          reason: 'Die Wahl des richtigen Stapels spielt keinen Klang',
        );
        expect(
          lernstand(controller),
          lernstandVor,
          reason: 'Die Stapelwahl ist keine Antwort – der Lernstand bleibt unverändert',
        );
        // Ab Schritt 2 reagiert kein Stapel mehr.
        await tester.tap(find.byKey(kleiner).hitTestable());
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          effekte(backend),
          [AudioService.wrongAsset, AudioService.wrongAsset],
          reason: 'Ab Schritt 2 spielt ein Tipp auf einen Stapel keinen Klang',
        );
        expect(marktSatzVon(tester), zahlenwahlSatz, reason: 'Schritt 2 bleibt');
        await ladeBilder(tester);
        await bildschirmfoto(tester, 'ap1-markt-vergleich-schritt2-$name');

        // Richtige Zahl: der Auftrag ist abgeschlossen – Lob wie bisher.
        final richtige = blasen.singleWhere((x) => x.$2 == a - b);
        await tester.tap(marktAntwort(richtige.$1).hitTestable());
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          imMarkt(find.byKey(MarktKeys.lob)).hitTestable(),
          findsOneWidget,
          reason: 'Die richtige Zahl schließt den Auftrag ab (Lob-Zeile)',
        );
        expect(
          imMarkt(find.text(MarktTexte.lob)).hitTestable(),
          findsOneWidget,
          reason: 'Wizzy lobt wie bisher',
        );
        expect(
          effekte(backend),
          [AudioService.wrongAsset, AudioService.wrongAsset, AudioService.solvedAsset],
          reason: 'Zweimal Fehlerklang (falsche Stapel), dann der Erfolgsklang',
        );
        final nachAuftrag = lernstand(controller);
        expect(
          nachAuftrag,
          (
            lernstandVor.$1.erfasse(true, spiel: MatheSpiel.markt),
            0,
            MatheSpiel.markt,
          ),
          reason: 'Genau eine richtige Antwort kam dazu – kein Fehlversuch',
        );
        await tester.pump(lobDauer);

        // AK4: die letzten zwei Aufträge (Kunde, Verkäufer) → Rundenende.
        expect(marktRundenEnde(), findsNothing, reason: 'Die Runde läuft noch');
        await loeseMarktAuftrag(tester);
        await loeseMarktAuftrag(tester);
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          marktRundenEnde().hitTestable(),
          findsOneWidget,
          reason: 'Rundenende nach fünf Aufträgen',
        );
        expect(
          imMarkt(find.text('Runde geschafft!')).hitTestable(),
          findsOneWidget,
          reason: 'Das Rundenende feiert die Runde',
        );
        // Fünf Aufträge, einmal gezählt: +5 XP (ein XP je Auftrag) und drei
        // Sterne (nur bei 5 von 5 Versuchen) – die falschen Stapel haben
        // nicht gezählt.
        expect(
          tester.widget<Text>(find.byKey(const ValueKey<String>('markt-xp'))).data,
          '+5 XP',
          reason: 'Die Runde zählt den Vergleichs-Auftrag genau einmal (5 × 1 XP)',
        );
        expect(
          tester.widget<Text>(find.byKey(const ValueKey<String>('markt-muenzen'))).data,
          '+7',
          reason: 'Münz-Bonus 5 + 2 wie bisher',
        );
        expect(
          find.descendant(
            of: marktRundenEnde(),
            matching: bild(BilderbuchAssets.stern),
          ),
          findsNWidgets(3),
          reason: 'Drei volle Sterne am Rundenende',
        );
        expect(
          find.descendant(
            of: marktRundenEnde(),
            matching: bild(BilderbuchAssets.sternLeer),
          ),
          findsNothing,
          reason: 'Kein leerer Stern – die Runde war 5 von 5',
        );
        final erwartet = lernstandVor.$1
            .erfasse(true, spiel: MatheSpiel.markt)
            .erfasse(true, spiel: MatheSpiel.markt)
            .erfasse(true, spiel: MatheSpiel.markt);
        expect(
          lernstand(controller),
          (erwartet, 0, MatheSpiel.markt),
          reason: 'Der Lernstand hat genau die fünf richtigen Antworten der Runde '
              '(kein Fehlversuch durch die Stapel) – jetzt: ${lernstand(controller)}',
        );
        expect(erwartet.fenster, hasLength(5));
        expect(erwartet.fenster, everyElement(isTrue));
        await ladeBilder(tester);
        if (grossesGeraet) {
          await bildschirmfoto(tester, 'ap1-markt-vergleich-rundenende-$name');
        }

        // „Fertig“ führt wie bisher zurück zum Home.
        await marktFertig(tester);
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- AK3: Zahl-Auswahl ab Schritt 2 wie bisher --------------------------
  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP1-2 ($name dp, echte App): Größerer Stapel → „Wie viele mehr?“ mit '
      'Blasen → falsche Zahl: Fehlerklang, Frage bleibt → richtige Zahl: '
      'Auftrag abgeschlossen, Lob → nächster Auftrag',
      (tester) async {
        final backend = RecordingSoundBackend();
        await starteBisStapelwahl(tester, groesse, backend);
        final (a, b) = pruefeSchrittEins(tester, name);
        final groesser = a > b ? MarktKeys.stapelA : MarktKeys.stapelB;

        await tester.tap(find.byKey(groesser).hitTestable());
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          marktSatzVon(tester),
          zahlenwahlSatz,
          reason: 'Tipp auf den größeren Stapel wechselt den Text zu „Wie viele mehr?“ – '
              'gelesen: „${marktSatzVon(tester)}“',
        );
        final blasen = marktAntworten(tester);
        expect(blasen, isNotEmpty, reason: 'Die Antwort-Blasen erscheinen');
        expect(blasen.map((x) => x.$2), contains(a - b));

        // Falsche Zahl: Fehlerklang wie bisher, dieselbe Frage mit ihren
        // Blasen bleibt, kein Lob.
        final falsche = blasen.firstWhere((x) => x.$2 != a - b);
        backend.calls.clear();
        await tester.tap(marktAntwort(falsche.$1).hitTestable());
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          effekte(backend),
          [AudioService.wrongAsset],
          reason: 'Eine falsche Zahl spielt den Fehlerklang wie bisher',
        );
        expect(marktSatzVon(tester), zahlenwahlSatz, reason: 'Dieselbe Frage bleibt gestellt');
        expect(
          marktAntworten(tester).map((x) => x.$2).toSet(),
          blasen.map((x) => x.$2).toSet(),
          reason: 'Die Antwort-Blasen bleiben',
        );
        expect(find.byKey(MarktKeys.lob), findsNothing, reason: 'Eine falsche Zahl löst nicht');

        // Richtige Zahl: der Auftrag ist abgeschlossen – Lob wie bisher,
        // danach kommt der nächste Auftrag.
        final richtige = blasen.singleWhere((x) => x.$2 == a - b);
        await tester.tap(marktAntwort(richtige.$1).hitTestable());
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          imMarkt(find.text(MarktTexte.lob)).hitTestable(),
          findsOneWidget,
          reason: 'Die richtige Zahl schließt den Auftrag ab (Lob)',
        );
        expect(
          effekte(backend),
          [AudioService.wrongAsset, AudioService.solvedAsset],
          reason: 'Fehlerklang (falsche Zahl), dann Erfolgsklang (richtige Zahl)',
        );
        await tester.pump(lobDauer);
        expect(find.byKey(MarktKeys.lob), findsNothing, reason: 'Das Lob weicht dem nächsten Auftrag');
        expect(marktSpruch(), findsOneWidget, reason: 'Der nächste Auftrag steht');
        expect(
          istVergleichsSatz(marktSatzVon(tester)),
          isFalse,
          reason: 'Der vierte Auftrag ist ein anderer – gelesen: „${marktSatzVon(tester)}“',
        );
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}
