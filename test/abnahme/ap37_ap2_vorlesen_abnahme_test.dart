import 'dart:async';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/games/duell/liga_screen.dart';
import 'package:lernolino/games/duell/runde.dart' as duell;
import 'package:lernolino/games/schatzsuche/runde.dart' as schatzlogik;
import 'package:lernolino/main.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/screens/book_complete/buch_voll_feier.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/duel/liga_keys.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/ui/widgets/karte.dart';
import 'package:lernolino/ui/widgets/spruch_band.dart';
import 'package:lernolino/ui/widgets/wizzy_sprechblase.dart';
import 'package:lernolino/widgets/hinweis_banner.dart';
import 'package:lernolino/vorlesen/geraete_vorleser.dart';
import 'package:lernolino/vorlesen/vorleser.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'apk_voraussetzung.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP2 (Issue 37 „Aufgaben vorlesen“, Teil 1 und Teil 2): Aufgaben,
/// Sprechblasen und Hinweise werden beim Anzeigen automatisch mit deutscher
/// Stimme vorgelesen, der Vorlese-Knopf wiederholt den Text, und ohne deutsche
/// Stimme erscheint ein Hinweis – alles offline.
///
/// Akzeptanzkriterien der Spezifikation:
///
/// 4. „Aufgaben, Sprechblasen und Hinweise werden beim Anzeigen automatisch
///    mit deutscher Stimme vorgelesen.“
/// 5. „Der Vorlese-Knopf wiederholt den Text.“
/// 6. „Vorlesen funktioniert ohne Internet; fehlt eine deutsche Stimme,
///    erscheint ein Hinweis, dass Vorlesen auf diesem Gerät nicht möglich
///    ist.“
///
/// Gespielt wird wie ein Kind es erlebt: die echte App-Wurzel aus `main.dart`
/// (erster Start, Home, Stickerbuch, Schatzsuche, Duell, Ligen, Mathe-Markt),
/// alles über den Bildschirm – getippt wird nur dort, wo das Kind tippt.
/// Geprüft wird am Sichtbaren (Satz in der Blase, Zauberspruch auf dem Band,
/// Hinweis-Badge, SnackBar) und daran, was die Sprachausgabe erhält: über
/// einen aufzeichnenden Vorleser hinter der Seam `LernolinoApp(vorleser:)`
/// sowie – für die Offline-Stimmwahl – den echten [GeraeteVorleser] über den
/// nachgebildeten Android-Sprachkanal (`flutter_tts`), ohne jedes Netz: Netzwerk-
/// Stimmen werden nie gewählt (gleichgültig, wo sie in der Liste stehen), ohne
/// deutsche Stimme oder ohne Sprach-Engine erscheint der Hinweis, auch auf dem
/// allerersten Screen. Ein Wachtest am echten Release-APK sichert die
/// Paket-Abfrage `TTS_SERVICE` im Android-Manifest – ohne sie bindet Android 11
/// (Fire OS 8, Lenovo M10 Plus) keine Sprach-Engine.
///
/// Teil 2 (PR „Teil 2“): der Rest der Texte, die ein Kind erlebt, wenn es
/// spielt – Funkis Blase im Duell, der Hinweis der Tisch-Karte im Markt, das
/// Rundenende aller drei Mathe-Spiele, Belohnung und Fortschritts-Karte beim
/// Puzzeln, die Abschluss-Feier „Buch voll!“ –, die faire Antwortzeit (Drache
/// und Zeitfenster warten, bis vorgelesen ist) und der Stopp beim
/// Bildschirmwechsel (Spiel öffnen, Eltern-Blatt, Liga, Reiter).
///
/// Teil 3 (PR „Teil 3“): Die Beschriftung der Tisch-Karte im Mathe-Markt
/// („Auf dem Tisch“ bzw. „Wechselgeld“) schweigt, wenn sie nach dem Hinweis
/// zurückkehrt – der Hinweis wird dabei nicht abgeschnitten und kommt beim
/// nächsten falschen Betrag erneut (wird erneut vorgelesen); der Vorlese-Knopf
/// wiederholt in diesem Zustand den Auftrag. Und: Meldet die Sprachausgabe
/// nie ein Ende, läuft das Duell trotzdem weiter (Funki tippt nach seiner
/// Antwortzeit).
///
/// Abschluss (PR „Abschluss“, nur README): ein ganzer Ablauf mit der echten
/// Sprachausgabe des Geräts über den nachgebildeten Kanal – Schatzsuche
/// öffnen, während Wizzy begrüßt, Vorlese-Knopf bei laufender Aufgabe, Hinweis,
/// Lob, nächste Aufgabe –, damit „deutsche Stimme“, Stopp und Wiederholen nicht
/// nur am aufzeichnenden Doppel, sondern am Geräte-Vorleser erlebt sind.
///
/// Stand seit AP3 (Issue 37): Eine falsche Antwort im Duell kostet die Aufgabe
/// – Funki holt den Stern und seine Blase „Ich hab’s! N“ wird vorgelesen; der
/// frühere Duell-Hinweis „Fast! Tipp noch einmal.“ existiert nicht mehr (der
/// Fehler-Hinweis der Schatzsuche „Fast! Probier es nochmal.“ bleibt).
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern
/// auf den Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Der Hinweis, wenn das Gerät keine deutsche Stimme hat (Anforderung 4).
  const String keinVorleseHinweis = 'Vorlesen geht auf diesem Tablet nicht.';

  /// Startet die echte App-Wurzel mit dem Vorleser [vorleser] in der Zielgröße
  /// (800 × 1280, Tablet-Portrait) und festen Seeds; der Home-Screen ist
  /// sichtbar (bei erstem Start die Sticker-Welt-Auswahl). Über [controller]
  /// lässt sich der Fortschritt vorbelegen (Test-Seam der App-Wurzel, z. B.
  /// „14 Puzzles gelöst“ für das 15.).
  Future<void> starteAppMitVorleser(
    WidgetTester tester,
    Vorleser vorleser, {
    StickerWeltStore? stickerWeltStore,
    bool erwarteHome = true,
    ProgressController? controller,
  }) async {
    stelleGroesseEin(tester, grossGeraet);
    await tester.pumpWidget(
      LernolinoApp(
        progressController: controller ?? ProgressController(),
        vorleser: vorleser,
        stickerWeltStore: stickerWeltStore,
        schatzSeed: spielSeed,
        marktSeed: spielSeed,
        duellSeed: spielSeed,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    if (erwarteHome) erwarteHomeScreen(tester);
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> foto(WidgetTester tester, String name) async {
    await ladeBilder(tester);
    await bildschirmfoto(tester, name);
  }

  /// Der Satz, der in Wizys Sprechblase von [screen] gerade zu lesen ist.
  String blaseText(WidgetTester tester, Finder screen) => tester
      .widget<WizzySprechblase>(
        find.descendant(of: screen, matching: find.byType(WizzySprechblase)),
      )
      .text;

  /// Die stille Zeile der Tisch-Karte im Mathe-Markt („Auf dem Tisch“ bzw.
  /// „Wechselgeld“), wie sie dasteht.
  String tischZeile(WidgetTester tester) =>
      tester.widget<Text>(imMarkt(key('markt-tisch-zeile'))).data!;

  /// Der sichtbare Text in [bereich] (auch `Text.rich`).
  String sichtbarerText(WidgetTester tester, Finder bereich) {
    final text = tester.widget<Text>(
      find.descendant(of: bereich, matching: find.byType(Text)).first,
    );
    return text.data ?? text.textSpan!.toPlainText();
  }

  /// Alles, was auf den Karten von [screen] zu lesen steht (auch `Text.rich`),
  /// in der Reihenfolge des Bildschirms – die Knöpfe darunter und reine
  /// Satzzeichen (Trennpunkte) zählen nicht.
  List<String> kartenTexte(WidgetTester tester, Finder screen) => tester
      .widgetList<Text>(
        find.descendant(
          of: find.descendant(
            of: screen,
            matching: find.byType(BilderbuchKarte),
          ),
          matching: find.byType(Text),
        ),
      )
      .map((t) => t.data ?? t.textSpan!.toPlainText())
      .where((t) => RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(t))
      .toList();

  /// Die gefüllten Sterne auf [screen] (Stern-Grafik statt leerer Stern).
  int gefuellteSterne(WidgetTester tester, Finder screen) => find
      .descendant(of: screen, matching: bildMitAsset(BilderbuchAssets.stern))
      .evaluate()
      .length;

  /// Ein Marktsatz, wie eine deutsche Stimme ihn liest: „€“ als „Euro“, „à“
  /// als „je“, mehrfache Leerzeichen zusammengefasst.
  String euroGesprochen(String satz) => satz
      .replaceAll('€', ' Euro ')
      .replaceAll('à', ' je ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// Liest [satz] den Bildschirm-Text [text] vor? Erwartet wird er so, wie er
  /// dasteht, oder gesprochen: „+6 XP“ ohne Plus, „5 : 2“ als „5 zu 2“,
  /// „5 €“ als „5 Euro“.
  bool liestVor(String satz, String text) {
    final ohnePlus = text.replaceFirst(RegExp(r'^\+'), '');
    final formen = <String>{
      ohnePlus,
      ohnePlus.replaceAll(' : ', ' zu '),
      euroGesprochen(ohnePlus),
    };
    return formen.any(satz.contains);
  }

  /// Lässt [sekunden] vergehen – Sekunde für Sekunde, wie die Uhr des Kindes.
  Future<void> warte(WidgetTester tester, int sekunden) async {
    for (var i = 0; i < sekunden; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  }

  /// Der Zauberspruch vom Band, wie eine deutsche Stimme ihn als Frage liest:
  /// „7 + 5“ → „Wie viel ist 7 plus 5?“.
  String frageGesprochen(String spruch) {
    final m = RegExp(r'^(\d+)\s*([+−×÷])\s*(\d+)$').firstMatch(spruch);
    expect(m, isNotNull, reason: 'Zauberspruch „$spruch“ ist eine Rechnung');
    final zeichen = m!.group(2)!;
    final wort = switch (zeichen) {
      '+' => 'plus',
      '−' => 'minus',
      '×' => 'mal',
      _ => 'geteilt durch',
    };
    return 'Wie viel ist ${m.group(1)} $wort ${m.group(3)}?';
  }

  /// Ein frischer Fortschritt mit [stand] (Test-Seam `progressController`).
  ProgressController fortschritt(ProgressState stand) {
    final controller = ProgressController(initialState: stand);
    addTearDown(controller.dispose);
    return controller;
  }

  /// Der Zielbetrag des Kassen-Auftrags, der gerade auf Wizzys Blase steht –
  /// von den Preisschildern gelesen wie ein Kind (Kunde: beide Waren;
  /// Verkäufer: Schein ohne Preis der Ware).
  int marktZielBetrag(WidgetTester tester) {
    final satz = marktSatzVon(tester);
    final kunde = kundenSatz.firstMatch(satz);
    if (kunde != null) {
      return preisDerWare(tester, kunde.group(2)!) +
          preisDerWare(tester, kunde.group(4)!);
    }
    final vielfach = vielfachSatz.firstMatch(satz);
    if (vielfach != null) {
      return int.parse(vielfach.group(1)!) * int.parse(vielfach.group(3)!);
    }
    final wechsel = wechselSatz.firstMatch(satz);
    expect(
      wechsel,
      isNotNull,
      reason: 'Wizzys Satz ist ein Kassen-Auftrag – gelesen: „$satz“',
    );
    return int.parse(wechsel!.group(3)!) -
        preisDerWare(tester, wechsel.group(2)!);
  }

  /// Ein Kassen-Auftrag des Mathe-Markts mit der Tisch-Zeile [zeile], wie ein
  /// Kind ihn nach einem Fehler erlebt: falscher Betrag (der Hinweis erscheint
  /// und wird vorgelesen, seine Wiedergabe läuft noch) → das Kind legt ein
  /// Stück hin (die Zeile [zeile] kommt zurück und schweigt, ohne den Hinweis
  /// abzuschneiden) → erneut falscher Betrag (der Hinweis kommt zurück und
  /// wird erneut vorgelesen) → „Zurück“ räumt ab (schweigt) → das Kind legt
  /// den richtigen Betrag (Lob). Danach steht der nächste Auftrag bzw. das
  /// Rundenende. Mit [fotoName] entsteht ein Bildschirmfoto der Tisch-Karte
  /// mit der Zeile und dem Stück (kein Prüfkriterium).
  Future<void> spieleStilleTischZeile(
    WidgetTester tester,
    ProtokollVorleser vorleser, {
    required String zeile,
    String? fotoName,
  }) async {
    await tester.pump();
    final satz = marktSatzVon(tester);
    expect(
      tischZeile(tester),
      zeile,
      reason:
          'Vor dem ersten Fehler steht die Beschriftung auf der Tisch-Karte',
    );
    // Wizzys Satz geht so an die Sprachausgabe, wie er dasteht (das „€“ liest
    // die Stimme des Geräts als „Euro“).
    final auftrag = satz;
    expect(
      vorleser.gesprochen.last,
      auftrag,
      reason: 'Der Auftrag wird beim Anzeigen vorgelesen',
    );

    // Falscher Betrag: das kleinste Stück allein (stets daneben – bei leerem
    // Tisch zeigt seit Issue 86 nicht die Tisch-Karte, sondern das Banner den
    // Hinweis). Der Hinweis erscheint auf der Tisch-Karte und wird vorgelesen;
    // seine Wiedergabe läuft noch.
    final klein = geldStuecke(tester).last.$1;
    final ziel = marktZielBetrag(tester);
    expect(
      klein,
      lessThan(ziel),
      reason: 'Das kleinste Stück allein ist kein richtiger Betrag',
    );
    vorleser.offen = Completer<void>();
    var start = vorleser.protokoll.length;
    await tippeStueck(tester, klein);
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      vorleser.protokoll.sublist(start),
      isEmpty,
      reason: 'Das Hinlegen des Stücks liest nichts vor',
    );
    await tippeBezahlen(tester);
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.byKey(MarktKeys.hinweis),
      findsOneWidget,
      reason: 'Nach dem falschen Betrag steht der Hinweis auf der Tisch-Karte',
    );
    expect(vorleser.protokoll.sublist(start), <String>[
      'sprechen: ${MarktTexte.hinweis}',
    ], reason: 'Der Hinweis nach dem falschen Betrag wird vorgelesen');
    start = vorleser.protokoll.length;

    // Das Kind handelt nach dem Hinweis: ein weiteres Stück auf den Tisch –
    // ein anderer, weiter falscher Betrag (kein Stück, das damit genau den
    // Zielbetrag träfe).
    final zweites = geldStuecke(tester)
        .map((s) => s.$1)
        .firstWhere((wert) => klein + wert != ziel);
    await tippeStueck(tester, zweites);
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.byKey(MarktKeys.hinweis),
      findsNothing,
      reason: 'Sobald das Kind ein Stück hinlegt, weicht der Hinweis der Zeile',
    );
    expect(
      tischZeile(tester),
      zeile,
      reason: 'Die Beschriftung „$zeile“ steht wieder auf der Tisch-Karte',
    );
    expect(
      tester.widget<Text>(find.byKey(MarktKeys.summe)).data,
      '${klein + zweites} €',
      reason: 'Beide Stücke liegen: die Summe steht auf der Tisch-Karte',
    );
    expect(
      vorleser.protokoll.sublist(start),
      isEmpty,
      reason:
          'Die Beschriftung „$zeile“ ist nur ein Etikett: Sie wird nicht '
          'vorgelesen und schneidet den laufenden Hinweis nicht ab – weder '
          '„sprechen“ noch „stoppen“ (Protokoll: ${vorleser.protokoll.sublist(start)})',
    );
    if (fotoName != null) await foto(tester, fotoName);
    // Der Hinweis ist zu Ende gesprochen.
    vorleser.offen!.complete();
    vorleser.offen = null;
    await tester.pump();

    // Erneut bezahlen (die beiden Stücke reichen nicht): Der Hinweis kommt
    // zurück – ein neuer Hinweis zu einem anderen falschen Betrag (Issue 86:
    // eine neue Summe zählt erneut als Fehler), der erneut vorgelesen wird.
    var gesprochenVor = vorleser.gesprochen.length;
    await tippeBezahlen(tester);
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.byKey(MarktKeys.hinweis),
      findsOneWidget,
      reason: 'Nach dem nächsten falschen Betrag steht der Hinweis wieder',
    );
    expect(
      find.byKey(const ValueKey<String>('markt-tisch-zeile')),
      findsNothing,
    );
    expect(
      vorleser.gesprochen.sublist(gesprochenVor),
      <String>[MarktTexte.hinweis],
      reason:
          'Der zurückgekehrte Hinweis wird erneut vorgelesen – er war vom '
          'Bildschirm verschwunden und gilt nicht als schon gelesen '
          '(zuletzt gesprochen: ${vorleser.gesprochen.reversed.take(3).toList()})',
    );

    // „Zurück“ räumt den Tisch ab (schweigt); das Kind legt den richtigen
    // Betrag (schweigt) und bezahlt → Lob.
    start = vorleser.protokoll.length;
    await tester.tap(find.byKey(MarktKeys.zuruecklegen).hitTestable());
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      vorleser.protokoll.sublist(start),
      isEmpty,
      reason: 'Das Zurücklegen des Gelds liest nichts vor',
    );
    expect(
      tischZeile(tester),
      zeile,
      reason: 'Nach dem Aufräumen steht wieder die Beschriftung da',
    );
    await legeBetragHin(tester, ziel);
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      vorleser.protokoll.sublist(start),
      isEmpty,
      reason:
          'Das Hinlegen des richtigen Betrags liest nichts vor – auch die '
          'Beschriftung „$zeile“ nicht',
    );
    gesprochenVor = vorleser.gesprochen.length;
    await tippeBezahlen(tester);
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      find.text(MarktTexte.lob).hitTestable(),
      findsOneWidget,
      reason: 'Der richtige Betrag klingelt die Kasse',
    );
    expect(vorleser.gesprochen.sublist(gesprochenVor), <String>[
      MarktTexte.lob,
    ], reason: 'Beim gelösten Auftrag wird das Lob vorgelesen');
    // Das Lob verstreichen lassen: Der nächste Auftrag (oder das Rundenende)
    // erscheint.
    await tester.pump(const Duration(milliseconds: 1900));
  }

  group('AP2-4 (Issue 37) Automatisches Vorlesen', () {
    testWidgets('Erster Start: Die Eingangsfrage der Weltwahl wird automatisch '
        'vorgelesen (ohne Lesetext), nach der Wahl die Bestätigung und '
        'anschließend die Begrüßung auf dem Home', (tester) async {
      final vorleser = ProtokollVorleser();
      await starteAppMitVorleser(
        tester,
        vorleser,
        stickerWeltStore: InMemoryStickerWeltStore(),
        erwarteHome: false,
      );
      await tester.pump();

      // Erster Start: die Weltwahl ohne Lesetext steht über allem.
      expect(
        find.byKey(WeltwahlKeys.screen).hitTestable(),
        findsOneWidget,
        reason: 'Beim ersten Start erscheint die Weltwahl',
      );
      expect(
        find.descendant(
          of: find.byType(WeltwahlScreen),
          matching: find.byType(Text),
        ),
        findsNothing,
        reason: 'Die Weltwahl zeigt keinen Lesetext (Issue #38 AP1)',
      );
      expect(vorleser.gesprochen, [
        WeltwahlTexte.frage,
      ], reason: 'Beim ersten Start wird die Eingangsfrage automatisch vorgelesen');
      await foto(tester, 'ap2-erster-start-frage');

      // Das Kind wählt eine Sticker-Welt → Bestätigung wird vorgelesen → nach
      // der kurzen Blende erscheint der Home-Screen erstmals → Wizys Begrüßung
      // muss jetzt automatisch vorgelesen werden.
      await tester.tap(
        find
            .byKey(WeltwahlKeys.karteTouch(StickerWelt.fahrzeuge))
            .hitTestable(),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump();
      erwarteHomeScreen(tester);
      await tester.pump();
      expect(
        vorleser.gesprochen,
        contains(WeltwahlTexte.bestaetigung(StickerWelt.fahrzeuge)),
        reason: 'Die gewählte Welt wird per Sprachausgabe bestätigt',
      );
      expect(
        vorleser.gesprochen.last,
        'Was spielen wir heute?',
        reason:
            'Nach der Wahl der Sticker-Welt erscheint der Home-Screen – '
            'Wizys Begrüßung „Was spielen wir heute?“ muss beim Anzeigen '
            'automatisch vorgelesen werden (gesprochen: ${vorleser.gesprochen})',
      );
    });

    testWidgets('Sprechblasen und Markt-Runde: Home, alle vier Stickerbuch-Reiter und '
        'alle fünf Markt-Aufträge mit Lob werden automatisch vorgelesen – ohne '
        'den gelösten Auftrag am Rundenende zu wiederholen', (tester) async {
      final vorleser = ProtokollVorleser();
      await starteAppMitVorleser(tester, vorleser);
      await tester.pump();

      // Home: Begrüßung ohne jeden Tipp.
      final begruessung = blaseText(tester, find.byType(HomeScreen));
      expect(begruessung, 'Was spielen wir heute?');
      expect(vorleser.gesprochen, [begruessung]);
      expect(
        vorleser.gestoppt,
        0,
        reason: 'Beim ersten Anzeigen läuft nichts, das gestoppt würde',
      );
      await foto(tester, 'ap2-home-begruessung');

      // Stickerbuch (seit Issue #38 AP3 das textfreie 15-Slot-Welt-Buch):
      // beim Öffnen wird die gesprochene Welt-Ansage automatisch vorgelesen.
      await tester.tap(find.byKey(navBuch).hitTestable());
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(StickerbuchScreen).hitTestable(), findsOneWidget);
      await tester.pump();
      expect(
        vorleser.gesprochen.last,
        StickerbuchTexte.weltAnsage(0, 15),
        reason: 'Das 15-Slot-Stickerbuch liest seine Ansage automatisch vor',
      );

      // Zurück zum Home → Begrüßung erklingt erneut.
      await zurueckZumHome(tester);
      await tester.pump();
      expect(vorleser.gesprochen.last, 'Was spielen wir heute?');

      // Mathe-Markt: erster Auftrag erklingt automatisch.
      await oeffneMarkt(tester);
      await tester.pump();
      final ersterAuftrag = marktSatzVon(tester);
      expect(vorleser.gesprochen.last, ersterAuftrag);

      // Ganze Markt-Runde durchspielen: nach jedem gelösten Auftrag kommt
      // das Lob („Super! Die Kasse klingelt!“) und der nächste Auftrag;
      // beim Rundenende („Runde geschafft!“) darf der bereits gelöste fünfte
      // Auftrag NICHT erneut vorgelesen werden.
      var letzterAuftrag = ersterAuftrag;
      var auftraege = 0;
      while (marktRundenEnde().evaluate().isEmpty && auftraege < 8) {
        letzterAuftrag = marktSatzVon(tester);
        expect(
          vorleser.gesprochen.last,
          letzterAuftrag,
          reason: 'Auftrag ${auftraege + 1} wurde beim Anzeigen vorgelesen',
        );
        await loeseMarktAuftrag(tester);
        expect(
          vorleser.gesprochen,
          contains('Super! Die Kasse klingelt!'),
          reason: 'Nach dem Lösen wird das Lob vorgelesen',
        );
        auftraege++;
      }
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        marktRundenEnde().hitTestable(),
        findsOneWidget,
        reason: 'Nach allen Aufträgen steht das Rundenende',
      );
      expect(
        vorleser.gesprochen.last,
        isNot(letzterAuftrag),
        reason:
            'Auf dem Rundenende („Runde geschafft!“) darf der bereits '
            'gelöste letzte Markt-Auftrag nicht erneut vorgelesen werden '
            '(letzte Ansagen: ${vorleser.gesprochen.reversed.take(3).toList()})',
      );
    });

    testWidgets(
      'Aufgaben, Hinweise und Lob: Schatzsuche, Rechen-Duell und Ligen lesen '
      'Zauberspruch, Fehler-Hinweis, Lob und nächste Aufgabe automatisch vor; '
      'App-Pause stoppt die laufende Ausgabe',
      (tester) async {
        final vorleser = ProtokollVorleser();
        await starteAppMitVorleser(tester, vorleser);

        // Schatzsuche: erste Aufgabe als Frage.
        await oeffneSchatzsuche(tester);
        await tester.pump(const Duration(milliseconds: 200));
        final ersteSchatzFrage = frageGesprochen(zauberspruchVon(tester));
        expect(vorleser.gesprochen.last, ersteSchatzFrage);

        // Falscher Kristall → Hinweis-Badge wird automatisch vorgelesen.
        final richtig = rechneSchatz(tester);
        final optionen = schatzRundeVon(tester).aufgabe!.optionen;
        final falschIndex = optionen.indexWhere((o) => o != richtig);
        expect(
          falschIndex,
          greaterThanOrEqualTo(0),
          reason: 'Es gibt falsche Kristalle',
        );
        await tester.tap(kristallTouch(falschIndex).hitTestable());
        await tester.pump(const Duration(milliseconds: 300));
        final schatzHinweis = sichtbarerText(
          tester,
          imSchatz(find.byKey(SchatzKeys.hinweis)),
        );
        expect(schatzHinweis, 'Fast! Probier es nochmal.');
        expect(vorleser.gesprochen.last, schatzHinweis);
        expect(
          vorleser.gesprochen.where((t) => t == ersteSchatzFrage).length,
          1,
          reason: 'Die unveränderte Aufgabe wird dabei nicht wiederholt',
        );

        // Richtiger Kristall → Lob („Super! Die Truhe ist offen!“) → nächste
        // Truhe → neue Aufgabe erklingt automatisch.
        await loeseStation(tester);
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          vorleser.gesprochen,
          contains('Super! Die Truhe ist offen!'),
          reason: 'Das Lob-Band der Schatzsuche wird vorgelesen',
        );
        final zweiteSchatzFrage = frageGesprochen(zauberspruchVon(tester));
        expect(
          vorleser.gesprochen.last,
          zweiteSchatzFrage,
          reason: 'Die nächste Aufgabe erklingt automatisch',
        );

        // Zurück zum Home, dann Rechen-Duell.
        await zurueck(tester);
        await oeffneDuell(tester);
        await tester.pump();
        final ersteDuellFrage = frageGesprochen(duellSpruchVon(tester));
        expect(vorleser.gesprochen.last, ersteDuellFrage);

        // Falsche Antwort im Duell (AP3, Issue 37): Die Aufgabe geht an Funki –
        // seine Blase „Ich hab’s! N“ wird automatisch vorgelesen; der frühere
        // Fehler-Hinweis „Fast! Tipp noch einmal.“ gibt es nicht mehr.
        await tippeDuellFalsch(tester);
        final funkiSatz = funkiBlase(tester);
        expect(
          vorleser.gesprochen.last,
          funkiSatz,
          reason: 'Funkis Blase wird vorgelesen, sobald sie erscheint',
        );
        expect(
          vorleser.gesprochen,
          isNot(contains('Fast! Tipp noch einmal.')),
          reason: 'Der frühere Duell-Hinweis wird nicht mehr vorgelesen',
        );
        expect(find.text('Fast! Tipp noch einmal.'), findsNothing);

        // Nach Funkis kurzer Freudendarstellung kommt die nächste Aufgabe und
        // erklingt automatisch.
        for (var i = 0; i < 12 && duellSpruch().evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        await tester.pump();
        final zweiteDuellFrage = frageGesprochen(duellSpruchVon(tester));
        expect(
          vorleser.gesprochen.last,
          zweiteDuellFrage,
          reason: 'Die nächste Aufgabe erklingt automatisch',
        );

        // Liga-Übersicht öffnen → Wizys Liga-Blase erklingt automatisch.
        await tester.tap(duellLigaBand().hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(LigaScreen).hitTestable(), findsOneWidget);
        final ligaSatz = blaseText(tester, find.byType(LigaScreen));
        expect(vorleser.gesprochen.last, ligaSatz);

        // Zurück ins Duell → Aufgabe erklingt wieder; lösen → Lob + nächste.
        await tester.tap(find.byKey(LigaKeys.zurueck).hitTestable());
        await warteBisWeg(tester, find.byType(LigaScreen));
        expect(vorleser.gesprochen.last, zweiteDuellFrage);

        await loeseDuellFrage(tester);
        expect(
          vorleser.gesprochen,
          contains('Super! Weiter geht’s!'),
          reason: 'Das Lob-Band des Duells wird vorgelesen',
        );
        final dritteDuellFrage = frageGesprochen(duellSpruchVon(tester));
        expect(vorleser.gesprochen.last, dritteDuellFrage);

        // App-Pause während laufender Ausgabe stoppt die Sprachausgabe.
        final stoppsVorPause = vorleser.gestoppt;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(
          vorleser.gestoppt,
          greaterThan(stoppsVorPause),
          reason: 'Bei App-Pause wird die Sprachausgabe gestoppt',
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
      },
    );

    // ---- Teil 2: Puzzeln (Fortschritts-Karte, Belohnung, Feier) ------------

    testWidgets(
      'Puzzeln: Die Fortschritts-Karte liest „Sticker 1 · Teil 0 von 3“ vor, '
      'nach dem Lösen die Belohnung „Super gemacht! Noch 2 Puzzles bis zum '
      'Sticker!“ und nach „Weiter“ die neue Karte',
      (tester) async {
        final vorleser = ProtokollVorleser();
        await starteAppMitVorleser(tester, vorleser);
        await tester.pump();

        // Das Kind tippt die Karte „Puzzeln“: Die Fortschritts-Karte über dem
        // Brett erscheint zum ersten Mal und wird vorgelesen.
        await oeffnePuzzle(tester);
        await tester.pump();
        expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
        expect(
          vorleser.gesprochen.last,
          'Sticker 1, Teil 0 von 3',
          reason:
              'Die Fortschritts-Karte des Puzzels wird beim Anzeigen '
              'vorgelesen',
        );

        // Alle neun Teile per Touch einlegen → Belohnung.
        await lostPuzzleDurchTouch(tester, spielVon(tester));
        await erwarteBelohnungsOverlay(tester, erwartetesTeil: 1);
        await tester.pump();
        expect(find.text('Noch 2 Puzzles bis zum Sticker!'), findsOneWidget);
        expect(
          vorleser.gesprochen.last,
          'Super gemacht! Noch 2 Puzzles bis zum Sticker!',
          reason: 'Die Belohnung liest Titel und Zeile vor',
        );
        expect(
          vorleser.gesprochen,
          isNot(contains('Sticker 1, Teil 1 von 3')),
          reason:
              'Neben der Belohnung schweigt die Fortschritts-Karte – das Lob '
              'sagt den Fortschritt schon',
        );

        // „Weiter“ → das nächste Motiv; die Fortschritts-Karte steht wieder
        // allein da und liest ihren neuen Stand.
        await tippeWeiter(tester);
        await tester.pump();
        expect(find.text('Super gemacht!'), findsNothing);
        expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);
        expect(
          vorleser.gesprochen.last,
          'Sticker 1, Teil 1 von 3',
          reason:
              'Nach „Weiter“ ist die Fortschritts-Karte wieder zu sehen und '
              'liest ihren Stand',
        );
      },
    );

    testWidgets(
      'Das 15. Puzzle (15. Welt-Slot): Die Belohnung liest „Super gemacht! '
      'Alle Sticker gesammelt!“, nach „Weiter“ die Welt-Feier „Juhu! Dein '
      'Buch ist voll! Du hast alle 15 Sticker gesammelt.“, im Stickerbuch die '
      'Ansage zum vollen Buch',
      (tester) async {
        final vorleser = ProtokollVorleser();
        await starteAppMitVorleser(
          tester,
          vorleser,
          controller: fortschritt(
            const ProgressState(
              solvedPuzzles: 14,
              schatzSticker: 4,
              marktSticker: 4,
              duellUrkunden: 2,
            ),
          ),
        );
        await tester.pump();

        await oeffnePuzzle(tester);
        await tester.pump();
        expect(find.text('Sticker 5 · Teil 2 von 3'), findsOneWidget);
        expect(vorleser.gesprochen.last, 'Sticker 5, Teil 2 von 3');

        // Das letzte Puzzle lösen → Belohnung „Alle Sticker gesammelt!“.
        await lostPuzzleDurchTouch(tester, spielVon(tester));
        await erwarteBelohnungsOverlay(tester, erwartetesTeil: 3);
        await tester.pump();
        expect(find.text('Alle Sticker gesammelt!'), findsOneWidget);
        expect(
          find.byType(CelebrationScreen),
          findsNothing,
          reason: 'Vor „Weiter“ steht die Belohnung, nicht die Feier',
        );
        expect(
          vorleser.gesprochen.last,
          'Super gemacht! Alle Sticker gesammelt!',
          reason: 'Die Belohnung des letzten Puzzels wird vorgelesen',
        );
        await foto(tester, 'ap2-puzzle-belohnung');

        // „Weiter“ → die Fahrzeug-Abschluss-Feier erscheint und wird vorgelesen.
        await tippeWeiter(tester);
        await tester.pump(const Duration(milliseconds: 1300));
        expect(find.byType(CelebrationScreen).hitTestable(), findsOneWidget);
        expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsOneWidget);
        expect(find.text('Buch voll!'), findsOneWidget);
        expect(find.text('Du hast alle 15 Sticker gesammelt.'), findsOneWidget);
        expect(
          vorleser.gesprochen.last,
          BuchVollTexte.weltVorleseText(15),
          reason: 'Die Welt-Feier liest ihre Jubel-Ansage beim Erscheinen vor',
        );
        expect(
          vorleser.gesprochen.any((t) => t.contains('Stickerbuch voll')),
          isFalse,
          reason: 'Unter der Feier liest der verdeckte Puzzle-Bereich nichts',
        );
        await foto(tester, 'ap2-buch-voll-feier');

        // „Stickerbuch ansehen“ → das volle 15-Slot-Buch, Ansage erklingt.
        await tester.tap(key('touch-stickerbuch-ansehen').hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(CelebrationScreen), findsNothing);
        expect(find.byType(StickerbuchScreen).hitTestable(), findsOneWidget);
        await tester.pump();
        expect(
          vorleser.gesprochen.last,
          StickerbuchTexte.weltAnsage(15, 15),
          reason: 'Das Stickerbuch liest die Ansage zum vollen 15-Slot-Buch',
        );
      },
    );

    // ---- Teil 2: Rechen-Duell (Funkis Blase, faire Antwortzeit) ------------

    testWidgets(
      'Rechen-Duell: Solange die Aufgabe vorgelesen wird, tippt Funki nicht; '
      'danach tippt er und seine Blase wird vorgelesen – auch die zweite '
      'Aufgabe wartet aufs Vorlesen; das gewonnene Duell liest das Rundenende '
      'vor, „Nochmal“ die neue Aufgabe',
      (tester) async {
        // Funkis Antwortzeit in Klasse 1 (Holz-Liga) nach den Spielregeln
        // (Entwurf 07: max(3 s, 9 s − Klasse)).
        final antwortzeit = duell.DuellRunde.drachenVerzoegerung(
          klasse: 1,
          ligaIndex: 0,
        ).ceil();

        final vorleser = ProtokollVorleser()..offen = Completer<void>();
        await starteAppMitVorleser(tester, vorleser);
        await tester.pump();
        // Wizzy begrüßt noch (die Wiedergabe läuft), das Kind öffnet das
        // Duell.
        await oeffneDuell(tester);
        await tester.pump();
        final ersteAufgabe = frageGesprochen(duellSpruchVon(tester));
        expect(
          vorleser.gesprochen.last,
          ersteAufgabe,
          reason: 'Die Aufgabe des Duells wird vorgelesen',
        );

        // Funki überlegt laut – seine Blase steht da, aber die Aufgabe gewinnt.
        final denkt = sichtbarerText(
          tester,
          imDuell(find.byKey(DuellKeys.dracheDenkt)),
        );
        expect(denkt, startsWith('Hmm … '));
        expect(
          vorleser.gesprochen,
          isNot(contains(denkt)),
          reason: 'Beim Start der Aufgabe gewinnt das Spruch-Band den Vorrang',
        );

        // Die Ansage der Aufgabe läuft: Es vergeht mehr als Funkis Antwortzeit
        // …
        await warte(tester, antwortzeit + 2);
        expect(
          find.byKey(DuellKeys.dracheDenkt),
          findsOneWidget,
          reason:
              'Funki denkt noch – seine Antwortzeit steht während des '
              'Vorlesens still',
        );
        expect(find.byKey(DuellKeys.dracheWahl), findsNothing);
        expect(vorleser.gesprochen.last, ersteAufgabe);

        // … erst als das Vorlesen vorbei ist, beginnt seine Antwortzeit.
        vorleser.offen!.complete();
        vorleser.offen = null;
        await tester.pump();
        await warte(tester, antwortzeit - 1);
        expect(
          find.byKey(DuellKeys.dracheWahl),
          findsNothing,
          reason:
              'Funki tippt nicht sofort nach dem Vorlesen, sondern nach '
              'seiner Antwortzeit ($antwortzeit s)',
        );
        for (
          var i = 0;
          i < 12 && find.byKey(DuellKeys.dracheWahl).evaluate().isEmpty;
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(
          find.byKey(DuellKeys.dracheWahl),
          findsOneWidget,
          reason: 'Funki hat nach seiner Antwortzeit getippt',
        );
        final funkiBlase = sichtbarerText(
          tester,
          imDuell(find.byKey(DuellKeys.dracheWahl)),
        );
        expect(
          funkiBlase,
          matches(RegExp(r'^(Hmm … vielleicht \d+\?|Ich hab’s! \d+)$')),
        );
        expect(
          vorleser.gesprochen.last,
          funkiBlase,
          reason: 'Funkis Blase wird vorgelesen, sobald sie erscheint',
        );
        await foto(tester, 'ap2-duell-funki-blase');

        // Das Kind rechnet die Aufgabe und tippt richtig → Lob → nächste
        // Aufgabe. Von nun an bleibt jede Ansage offen (wie eine lange
        // Wiedergabe): Auch für die zweite Aufgabe wartet Funki.
        for (var i = 0; i < 12 && duellSpruch().evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        final loesung = rechneDuell(duellSpruchVon(tester));
        final richtige = blasen(tester).where((b) => b.$2 == loesung).toList();
        expect(
          richtige,
          hasLength(1),
          reason: 'Das Ergebnis steht auf einer Blase',
        );
        await tester.tap(blaseTouch(richtige.single.$1).hitTestable());
        await tester.pump(const Duration(milliseconds: 120));
        expect(imDuell(find.byKey(DuellKeys.lob)), findsOneWidget);
        expect(vorleser.gesprochen.last, 'Super! Weiter geht’s!');
        vorleser.offen = Completer<void>();
        await tester.pump(const Duration(milliseconds: 1500));
        final zweiteAufgabe = frageGesprochen(duellSpruchVon(tester));
        expect(
          vorleser.gesprochen.last,
          zweiteAufgabe,
          reason: 'Die nächste Aufgabe wird vorgelesen',
        );
        await warte(tester, antwortzeit + 2);
        expect(
          find.byKey(DuellKeys.dracheDenkt),
          findsOneWidget,
          reason:
              'Auch die zweite Aufgabe wird erst zu Ende vorgelesen, bevor '
              'Funkis Antwortzeit läuft',
        );
        expect(vorleser.gesprochen.last, zweiteAufgabe);
        vorleser.offen!.complete();
        vorleser.offen = null;
        await tester.pump();

        // Das Duell gewinnen → das Rundenende wird vorgelesen: alles, was auf
        // seiner Karte steht.
        await gewinneDuell(tester);
        await tester.pump();
        final satz = vorleser.gesprochen.last;
        final karte = find.byType(RundenEndeScreen);
        expect(
          satz,
          startsWith('Duell gewonnen!'),
          reason:
              'Der Titel des Rundenendes wird vorgelesen (gesprochen: „$satz“)',
        );
        for (final text in kartenTexte(tester, karte)) {
          expect(
            liestVor(satz, text),
            isTrue,
            reason:
                '„$text“ steht auf der Karte des Rundenendes und muss '
                'vorgelesen werden (gesprochen: „$satz“)',
          );
        }

        // „Nochmal“ → frisches Duell, die erste Aufgabe erklingt; „Zurück“ →
        // Home, Wizzy begrüßt.
        await duellNochmal(tester);
        await tester.pump();
        expect(
          vorleser.gesprochen.last,
          frageGesprochen(duellSpruchVon(tester)),
          reason: 'Nach „Nochmal“ wird die erste Aufgabe des neuen Duells vorgelesen',
        );
        await duellZurueckLaufend(tester);
        await tester.pump();
        expect(vorleser.gesprochen.last, 'Was spielen wir heute?');
      },
    );

    // ---- Teil 2: Mathe-Markt (Tisch-Karte, Rundenende) ---------------------

    testWidgets(
      'Mathe-Markt: Der Hinweis der Tisch-Karte nach einem falschen Betrag '
      'wird vorgelesen; das Rundenende liest Titel, Sterne, XP, Münzen und den '
      'neuen Sticker vor; „Nochmal“ liest den ersten Auftrag, „Zurück“ die '
      'Begrüßung',
      (tester) async {
        final vorleser = ProtokollVorleser();
        await starteAppMitVorleser(tester, vorleser);
        await oeffneMarkt(tester);
        await tester.pump();
        final auftrag = marktSatzVon(tester);
        expect(vorleser.gesprochen.last, euroGesprochen(auftrag));
        expect(
          find.byKey(MarktKeys.bezahlen).hitTestable(),
          findsOneWidget,
          reason: 'Der erste Auftrag hat eine Kasse (Tisch-Karte)',
        );

        // Das Kind tippt „Bezahlen“, obwohl noch nichts auf dem Tisch liegt
        // (Issue 86): kein Fehler, die Tisch-Karte schweigt – der Hinweis im
        // Banner über dem Knopf wird vorgelesen.
        final vorDemTipp = vorleser.gesprochen.length;
        await tippeBezahlen(tester);
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.byKey(MarktKeys.hinweis),
          findsNothing,
          reason: 'Bei leerem Tisch zeigt die Tisch-Karte keinen Hinweis',
        );
        expect(
          find.byType(HinweisBanner),
          findsOneWidget,
          reason: 'Der Hinweis „Leg erst Geld auf den Tisch!“ steht im Banner',
        );
        expect(vorleser.gesprochen.sublist(vorDemTipp), <String>[
          MarktTexte.hinweisLeererTisch,
        ], reason: 'Der Hinweis des Banners wird vorgelesen');
        await foto(tester, 'ap2-markt-leerer-tisch-banner');

        // Das Kind legt ein Stück hin (der Hinweis weicht der Zeile, schweigt)
        // und kassiert damit – falsch: Der Hinweis erscheint auf der Tisch-Karte
        // und wird vorgelesen.
        final vorDemFehler = vorleser.gesprochen.length;
        final ziel = marktZielBetrag(tester);
        final klein = geldStuecke(tester).last.$1;
        await tippeStueck(tester, klein == ziel ? 2 : klein);
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.byType(HinweisBanner),
          findsNothing,
          reason: 'Geld hinlegen beendet den Hinweis',
        );
        expect(
          vorleser.gesprochen.sublist(vorDemFehler),
          isEmpty,
          reason: 'Das Hinlegen liest nichts vor',
        );
        await tippeBezahlen(tester);
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.byKey(MarktKeys.hinweis),
          findsOneWidget,
          reason:
              'Der Hinweis nach dem falschen Betrag steht auf der Tisch-Karte',
        );
        expect(
          tester.widget<Text>(imMarkt(find.byKey(MarktKeys.hinweis))).data,
          'Fast! Zähl die Münzen nochmal.',
        );
        expect(vorleser.gesprochen.sublist(vorDemFehler), <String>[
          'Fast! Zähl die Münzen nochmal.',
        ], reason: 'Der Hinweis der Tisch-Karte wird vorgelesen');
        await foto(tester, 'ap2-markt-tisch-hinweis');

        // Das Kind legt das richtige Geld hin – „Zurück“ räumt dazu den Tisch
        // (schweigt) – und bezahlt → Lob → nächste Aufträge, bis die Runde
        // endet.
        await tester.tap(find.byKey(MarktKeys.zuruecklegen).hitTestable());
        await tester.pump(const Duration(milliseconds: 300));
        await loeseMarktAuftrag(tester);
        expect(
          vorleser.gesprochen,
          contains('Super! Die Kasse klingelt!'),
          reason: 'Das Lob des Markts wird vorgelesen',
        );
        final (xp, muenzen) = await spieleMarktrundeBisEnde(tester);
        await tester.pump();
        expect(find.text('Runde geschafft!'), findsOneWidget);

        // Das Rundenende liest vor, was auf seiner Karte steht.
        final satz = vorleser.gesprochen.last;
        final karte = find.byType(RundenEndeScreen);
        final sterne = gefuellteSterne(tester, karte);
        expect(satz, startsWith('Runde geschafft!'));
        expect(
          satz,
          matches(RegExp('$sterne (von 3 )?Sternen')),
          reason:
              'Die $sterne gefüllten Sterne des Rundenendes werden vorgelesen '
              '(gesprochen: „$satz“)',
        );
        expect(
          liestVor(satz, '+$xp XP'),
          isTrue,
          reason: 'Die XP der Runde (gesprochen: „$satz“)',
        );
        expect(
          liestVor(satz, '+$muenzen'),
          isTrue,
          reason: 'Die Münzen der Runde (gesprochen: „$satz“)',
        );
        for (final text in kartenTexte(tester, karte)) {
          expect(
            liestVor(satz, text),
            isTrue,
            reason:
                '„$text“ steht auf der Karte des Rundenendes und muss '
                'vorgelesen werden (gesprochen: „$satz“)',
          );
        }
        // (Kein Foto: Das Rundenende fotografieren die Tests des AP9.)

        // „Nochmal“ → eine neue Runde, ihr erster Auftrag erklingt; „Zurück“ →
        // Home, Wizzy begrüßt.
        await tester.tap(key('markt-nochmal').hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        expect(marktRundenEnde(), findsNothing);
        expect(
          vorleser.gesprochen.last,
          euroGesprochen(marktSatzVon(tester)),
          reason: 'Nach „Nochmal“ wird der erste Auftrag der neuen Runde vorgelesen',
        );
        await zurueck(tester);
        await warteBisWeg(tester, markt());
        erwarteHomeScreen(tester);
        await tester.pump();
        expect(vorleser.gesprochen.last, 'Was spielen wir heute?');
      },
    );

    // ---- Teil 3: Die stille Zeile der Tisch-Karte ---------------------------

    testWidgets(
      'Mathe-Markt, Kunden-Auftrag: Nach dem Hinweis legt das Kind ein '
      'Geldstück hin – die Zeile „Auf dem Tisch“ kommt zurück und schweigt, '
      'der laufende Hinweis wird nicht abgeschnitten; der nächste falsche '
      'Betrag liest den Hinweis erneut, der richtige das Lob',
      (tester) async {
        final vorleser = ProtokollVorleser();
        await starteAppMitVorleser(tester, vorleser);
        await oeffneMarkt(tester);
        expect(
          wechselSatz.hasMatch(marktSatzVon(tester)),
          isFalse,
          reason: 'Der erste Auftrag der Runde ist ein Kunden-Auftrag',
        );
        await spieleStilleTischZeile(
          tester,
          vorleser,
          zeile: MarktTexte.tisch,
          fotoName: 'ap2-markt-tisch-zeile',
        );
        // Der zweite Auftrag (Verkäufer) steht und wird vorgelesen.
        expect(wechselSatz.hasMatch(marktSatzVon(tester)), isTrue);
        expect(vorleser.gesprochen.last, marktSatzVon(tester));
      },
    );

    testWidgets(
      'Mathe-Markt, Verkäufer-Auftrag: Nach dem Hinweis legt das Kind ein '
      'Geldstück hin – die Zeile „Wechselgeld“ kommt zurück und schweigt, '
      'der laufende Hinweis wird nicht abgeschnitten; der nächste falsche '
      'Betrag liest den Hinweis erneut, der richtige das Lob',
      (tester) async {
        final vorleser = ProtokollVorleser();
        await starteAppMitVorleser(tester, vorleser);
        await oeffneMarkt(tester);

        // Den ersten Auftrag (Kunde) lösen → der zweite ist der
        // Verkäufer-Auftrag mit der Zeile „Wechselgeld“.
        await loeseMarktAuftrag(tester);
        expect(
          wechselSatz.hasMatch(marktSatzVon(tester)),
          isTrue,
          reason: 'Der zweite Auftrag der Runde ist ein Verkäufer-Auftrag',
        );
        await spieleStilleTischZeile(
          tester,
          vorleser,
          zeile: MarktTexte.wechselgeld,
        );
        // Der dritte Auftrag (Stapel-Vergleich) steht in Schritt 1 (Issue #7:
        // nur die Stapel-Frage, keine Antwort-Blasen) und wird vorgelesen.
        expect(vergleichStapelwahlSatz.hasMatch(marktSatzVon(tester)), isTrue);
        expect(marktAntwort(0), findsNothing);
        expect(vorleser.gesprochen.last, marktSatzVon(tester));
      },
    );

    // ---- Teil 3: Sprachausgabe, die nie ein Ende meldet ---------------------

    testWidgets('Sprachausgabe meldet nie ein Ende: Funki wartet nur so lange, wie die '
        'Wiedergabe laufen darf, und tippt dann nach seiner Antwortzeit – das '
        'Duell läuft weiter, das Kind kann die Aufgabe lösen', (tester) async {
      // Eine Sprach-Engine, die das Sprechen beginnt, aber nie ein Ende
      // meldet (kein Fehler, keine Antwort) – über den nachgebildeten
      // Android-Sprachkanal, ohne jedes Netz.
      const kanal = MethodChannel('flutter_tts');
      final aufrufe = <MethodCall>[];
      final gemeldet = <Object>[];
      final nieFertig = Completer<Object?>();
      addTearDown(() => nieFertig.complete(1));
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(kanal, (call) async {
            aufrufe.add(call);
            switch (call.method) {
              case 'isLanguageAvailable':
                return true;
              case 'getVoices':
                return null;
              case 'speak':
                return nieFertig.future;
              default:
                return 1;
            }
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(kanal, null);
      });

      await starteAppMitVorleser(
        tester,
        GeraeteVorleser(fehlerMelder: (fehler, _) => gemeldet.add(fehler)),
      );
      // Funkis Antwortzeit in Klasse 1 (Holz-Liga) nach den Spielregeln.
      final antwortzeit = duell.DuellRunde.drachenVerzoegerung(
        klasse: 1,
        ligaIndex: 0,
      ).ceil();

      // Das Kind öffnet das Duell; die Aufgabe geht an die Sprachausgabe.
      await oeffneDuell(tester);
      await tester.pump();
      final frage = frageGesprochen(duellSpruchVon(tester));
      expect(
        aufrufe.where((c) => c.method == 'speak').last.arguments,
        frage,
        reason: 'Die Aufgabe des Duells geht an die Sprachausgabe des Geräts',
      );
      expect(find.byKey(DuellKeys.dracheDenkt), findsOneWidget);

      // Die Wiedergabe hängt: Sie gilt als laufend, Funki tippt nicht –
      // bis kurz vor der Höchstdauer der Wiedergabe.
      final hoechst = GeraeteVorleser.hoehstDauer(frage);
      var zeit = Duration.zero;
      while (zeit < hoechst - const Duration(seconds: 2)) {
        await tester.pump(const Duration(seconds: 1));
        zeit += const Duration(seconds: 1);
      }
      expect(
        find.byKey(DuellKeys.dracheWahl),
        findsNothing,
        reason:
            'Solange die Wiedergabe läuft (höchstens ${hoechst.inSeconds} s), '
            'wartet Funki mit seiner Antwort',
      );
      expect(find.byKey(DuellKeys.dracheDenkt), findsOneWidget);

      // Nach der Höchstdauer gibt der Wachhund die Wiedergabe auf: Funkis
      // Antwortzeit läuft, und er tippt.
      while (zeit < hoechst + Duration(seconds: antwortzeit + 6) &&
          find.byKey(DuellKeys.dracheWahl).evaluate().isEmpty) {
        await tester.pump(const Duration(milliseconds: 500));
        zeit += const Duration(milliseconds: 500);
      }
      expect(
        find.byKey(DuellKeys.dracheWahl),
        findsOneWidget,
        reason:
            'Meldet die Sprachausgabe nie ein Ende, tippt Funki trotzdem – '
            'nach der Höchstdauer (${hoechst.inSeconds} s) plus seiner '
            'Antwortzeit ($antwortzeit s); vergangen: ${zeit.inSeconds} s',
      );
      expect(
        gemeldet.whereType<TimeoutException>(),
        isNotEmpty,
        reason: 'Die hängende Wiedergabe wird als Störung gemeldet',
      );
      expect(
        aufrufe.lastIndexWhere((c) => c.method == 'stop'),
        greaterThan(
          aufrufe.indexWhere(
            (c) => c.method == 'speak' && c.arguments == frage,
          ),
        ),
        reason:
            'Der Wachhund stoppt die hängende Wiedergabe der Aufgabe – nach '
            'ihrem „speak“ folgt ein „stop“ (Aufrufe: '
            '${aufrufe.map((c) => c.method).toList()})',
      );
      expect(tester.takeException(), isNull);

      // Das Duell ist weiter spielbar: Hat Funki recht, folgt sein Feiern –
      // auch seine Blase hängt an der Sprachausgabe, bis der Wachhund sie
      // beendet –, dann die nächste Aufgabe. Sobald eine Aufgabe auf dem
      // Band steht, löst das Kind sie → Lob.
      for (var i = 0; i < 80 && duellSpruch().evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(
        duellSpruch(),
        findsOneWidget,
        reason: 'Das Duell läuft weiter: Eine Aufgabe steht auf dem Band',
      );
      await tester.pump();
      final loesung = rechneDuell(duellSpruchVon(tester));
      final richtige = blasen(tester).where((b) => b.$2 == loesung).toList();
      expect(
        richtige,
        hasLength(1),
        reason: 'Das Ergebnis steht auf einer Blase',
      );
      await tester.tap(blaseTouch(richtige.single.$1).hitTestable());
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        imDuell(find.byKey(DuellKeys.lob)),
        findsOneWidget,
        reason: 'Die richtige Antwort des Kindes wird gefeiert',
      );
      expect(duellRundenEnde(), findsNothing, reason: 'Das Duell läuft noch');

      // Zurück zum Home: Dort hängt die Begrüßung ebenfalls an der
      // Sprachausgabe, bis der Wachhund sie beendet – dann ruht die App.
      await duellZurueckLaufend(tester);
      expect(
        aufrufe.where((c) => c.method == 'speak').last.arguments,
        'Was spielen wir heute?',
        reason: 'Der Home liest seine Begrüßung',
      );
      await tester.pump(const Duration(seconds: 12));
    });

    // ---- Teil 2: Schatzsuche (faires Zeitfenster, Rundenende) --------------

    testWidgets(
      'Schatzsuche: Während Wizzy die Aufgabe vorliest, läuft das Zeitfenster '
      'nicht – nach 30 s steht die Aufgabe noch ohne Hinweis, und die Runde '
      'endet mit drei Sternen, deren Rundenende vorgelesen wird',
      (tester) async {
        final vorleser = ProtokollVorleser()..offen = Completer<void>();
        await starteAppMitVorleser(tester, vorleser);
        await oeffneSchatzsuche(tester);
        await tester.pump();
        final frage = zauberspruchVon(tester);
        expect(vorleser.gesprochen.last, frageGesprochen(frage));

        // Mehr als das Zeitfenster der ersten Truhe (26 s in Klasse 1):
        // Wizzy liest noch, die Fackel darf dem Kind nicht davonlaufen.
        await warte(tester, 30);
        expect(
          zauberspruchVon(tester),
          frage,
          reason: 'Die Aufgabe steht unverändert',
        );
        expect(
          imSchatz(find.byKey(SchatzKeys.hinweis)),
          findsNothing,
          reason:
              'Das Zeitfenster ist während des Vorlesens nicht abgelaufen – '
              'kein Hinweis',
        );
        expect(vorleser.gesprochen.last, frageGesprochen(frage));

        // Das Vorlesen ist vorbei: Das Kind öffnet alle Truhen → Rundenende
        // mit drei Sternen (kein Zeitfenster ist abgelaufen).
        vorleser.offen!.complete();
        vorleser.offen = null;
        await tester.pump();
        await spieleSchatzrundeBisEnde(tester);
        await tester.pump();
        final satz = vorleser.gesprochen.last;
        final karte = find.byType(RundenEndeScreen);
        expect(
          gefuellteSterne(tester, karte),
          3,
          reason: 'Das Zuhören hat keine Zeit gekostet: alle drei Sterne',
        );
        expect(satz, startsWith('Runde geschafft!'));
        expect(
          satz,
          matches(RegExp(r'3 (von 3 )?Sternen')),
          reason: 'Die drei Sterne werden vorgelesen (gesprochen: „$satz“)',
        );
        for (final text in kartenTexte(tester, karte)) {
          expect(
            liestVor(satz, text),
            isTrue,
            reason:
                '„$text“ steht auf der Karte des Rundenendes und muss '
                'vorgelesen werden (gesprochen: „$satz“)',
          );
        }
      },
    );

    testWidgets(
      'Schatzsuche: Nach dem Vorlesen läuft das Zeitfenster ab – dieselbe '
      'Aufgabe bleibt ohne Hinweis stehen, nichts wird vorgelesen, das Glühen '
      'der Truhe startet neu (Issue #2)',
      (tester) async {
        final vorleser = ProtokollVorleser();
        await starteAppMitVorleser(tester, vorleser);
        await oeffneSchatzsuche(tester);
        final frage = zauberspruchVon(tester);
        final fenster = schatzlogik.SchatzRunde.fensterFuerTruhe(
          index: 0,
          klasse: 1,
        ).ceil();
        expect(vorleser.gesprochen.last, frageGesprochen(frage));
        final gesprochenVorAblauf = vorleser.gesprochen.length;
        // Die Truhe steht erst, nachdem die Welt geladen hat (onLoad): bis
        // ihr Glühen sichtbar ist.
        for (var i = 0; i < 30 && schatzGluehen(tester) == 0; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(schatzGluehen(tester), greaterThan(0.9),
            reason: 'Ein frisches Zeitfenster glüht in voller Stärke');

        // Das Kind rechnet zu lange: Das Zeitfenster der ersten Truhe brennt
        // nach dem Vorlesen herunter (die faire Antwortzeit ist vorbei).
        await warte(tester, fenster - 1);
        expect(schatzGluehen(tester), lessThan(0.5),
            reason: 'Die Fackel ist fast abgebrannt – das Zeitfenster ist '
                'nach dem Vorlesen gelaufen');
        expect(imSchatz(find.byKey(SchatzKeys.hinweis)), findsNothing);

        // Ablauf: Seit Issue #2 erscheint kein Hinweis „Fast! Probier es
        // nochmal.“ und nichts wird vorgelesen – nur das Glühen der Truhe
        // springt zurück auf voll (neues Fenster), dieselbe Aufgabe bleibt.
        final gewartet = await warteBisZeitfensterNeu(tester);
        expect(gewartet, lessThanOrEqualTo(const Duration(seconds: 3)));
        expect(schatzGluehen(tester), greaterThan(0.9),
            reason: 'Das Zeitfenster hat neu gestartet: Das Glühen der Truhe '
                'brennt wieder in voller Stärke');
        expect(
          imSchatz(find.byKey(SchatzKeys.hinweis)),
          findsNothing,
          reason: 'Issue #2: Nach dem abgelaufenen Zeitfenster steht kein '
              'Hinweis',
        );
        expect(find.text('Fast! Probier es nochmal.'), findsNothing);
        expect(
          vorleser.gesprochen.length,
          gesprochenVorAblauf,
          reason: 'Nach dem Zeitablauf wird nichts vorgelesen – es gibt '
              'keinen Hinweis (gesprochen: ${vorleser.gesprochen})',
        );
        expect(
          zauberspruchVon(tester),
          frage,
          reason: 'Dieselbe Aufgabe bleibt gestellt',
        );
      },
    );

    // ---- Teil 2: Stopp beim Bildschirmwechsel -------------------------------

    testWidgets('Bildschirmwechsel stoppt die laufende Ansage – Spiel öffnen, '
        'Eltern-Blatt, Liga, Reiter – und der nun sichtbare Screen liest seinen '
        'Text', (tester) async {
      final vorleser = ProtokollVorleser()..offen = Completer<void>();
      await starteAppMitVorleser(tester, vorleser);
      await tester.pump();
      expect(vorleser.gesprochen, <String>['Was spielen wir heute?']);
      expect(
        vorleser.gestoppt,
        0,
        reason: 'Beim Start läuft nichts, das gestoppt würde',
      );

      // Wizzy spricht noch, das Kind öffnet das Duell.
      await oeffneDuell(tester);
      await tester.pump();
      final aufgabe = frageGesprochen(duellSpruchVon(tester));
      expect(
        vorleser.gestoppt,
        1,
        reason: 'Das Öffnen des Spiels stoppt die Begrüßung',
      );
      expect(vorleser.gesprochen.last, aufgabe);

      // Eltern-Blatt (langer Druck auf den Lautsprecher) öffnen und
      // wieder schließen: Das Duell ist wieder zu sehen und liest seine
      // Aufgabe. Seit Issue #85 AP2 liegt die Erwachsenen-Sperre davor: Sperre
      // öffnen (push), Sperre bestehen (pop) und das Eltern-Blatt öffnen
      // (push) sind drei Bildschirmwechsel.
      await oeffneTonEinstellungen(tester);
      expect(
        vorleser.gestoppt,
        4,
        reason:
            'Sperre öffnen, Sperre bestehen und Eltern-Blatt öffnen sind '
            'Bildschirmwechsel',
      );
      await tester.tapAt(const Offset(30, 40));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.text('Lautstärke'),
        findsNothing,
        reason: 'Das Eltern-Blatt ist geschlossen',
      );
      expect(
        vorleser.gestoppt,
        5,
        reason: 'Das Schließen des Eltern-Blatts ist ein Bildschirmwechsel',
      );
      await tester.pump();
      expect(
        vorleser.gesprochen.last,
        aufgabe,
        reason: 'Das wieder sichtbare Duell liest seine Aufgabe erneut',
      );

      // Liga-Übersicht öffnen → Wizys Liga-Satz; zurück → die Aufgabe.
      await tester.tap(duellLigaBand().hitTestable());
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(LigaScreen).hitTestable(), findsOneWidget);
      expect(vorleser.gestoppt, 6);
      final ligaSatz = blaseText(tester, find.byType(LigaScreen));
      expect(vorleser.gesprochen.last, ligaSatz);
      await tester.tap(find.byKey(LigaKeys.zurueck).hitTestable());
      await warteBisWeg(tester, find.byType(LigaScreen));
      expect(vorleser.gestoppt, 7);
      expect(vorleser.gesprochen.last, aufgabe);

      // Zurück zum Home → Begrüßung; Reiter „Stickerbuch“ → Wizys Satz im
      // Buch; Reiter „Spielen“ → Begrüßung.
      await duellZurueckLaufend(tester);
      await tester.pump();
      expect(vorleser.gestoppt, 8);
      expect(vorleser.gesprochen.last, 'Was spielen wir heute?');
      await tester.tap(find.byKey(navBuch).hitTestable());
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        vorleser.gestoppt,
        9,
        reason: 'Der Reiterwechsel ist ein Bildschirmwechsel',
      );
      expect(vorleser.gesprochen.last, StickerbuchTexte.weltAnsage(0, 15));
      await zurueckZumHome(tester);
      await tester.pump();
      expect(vorleser.gestoppt, 10);
      expect(vorleser.gesprochen.last, 'Was spielen wir heute?');
    });
  });

  group('AP2-5 (Issue 37) Vorlese-Knopf', () {
    testWidgets(
      'Erster Start: Ein Tipp auf den Lautsprecher-Knopf wiederholt die '
      'Eingangsfrage der Weltwahl, nach der Wahl der Welt wiederholt der '
      'Knopf auf dem Home die Begrüßung',
      (tester) async {
        final vorleser = ProtokollVorleser()..offen = Completer<void>();
        await starteAppMitVorleser(
          tester,
          vorleser,
          stickerWeltStore: InMemoryStickerWeltStore(),
          erwarteHome: false,
        );
        await tester.pump();
        expect(vorleser.gesprochen, [
          WeltwahlTexte.frage,
        ], reason: 'Die Frage des ersten Starts wird automatisch vorgelesen');

        // Die Frage läuft noch → Tipp auf den Lautsprecher-Knopf: erst
        // stoppen, dann dieselbe Frage erneut (der Vorlese-Knopf des
        // allerersten Screens, den ein Vorschulkind sieht).
        await tester.tap(find.byKey(WeltwahlKeys.lautsprecher).hitTestable());
        await tester.pump();
        expect(vorleser.protokoll.sublist(1), <String>[
          'stoppen',
          'sprechen: ${WeltwahlTexte.frage}',
        ], reason: 'Der Vorlese-Knopf des ersten Starts stoppt und wiederholt');

        // Ab sofort sofort abschließende Wiedergaben.
        vorleser.offen!.complete();
        vorleser.offen = null;
        await tester.pump();

        // Welt wählen → Bestätigung → Home erscheint → Begrüßung erklingt →
        // Tipp auf die Home-Blase wiederholt genau diese Begrüßung.
        await tester.tap(
          find
              .byKey(WeltwahlKeys.karteTouch(StickerWelt.prinzessinnen))
              .hitTestable(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1200));
        await tester.pump();
        erwarteHomeScreen(tester);
        await tester.pump();
        expect(vorleser.gesprochen.last, 'Was spielen wir heute?');
        final start = vorleser.protokoll.length;
        await tester.tap(
          find
              .descendant(
                of: find.byType(HomeScreen),
                matching: key('touch-sprechblase'),
              )
              .hitTestable(),
        );
        await tester.pump();
        expect(vorleser.protokoll.sublist(start), <String>[
          'stoppen',
          'sprechen: Was spielen wir heute?',
        ], reason: 'Der Vorlese-Knopf des Home wiederholt die Begrüßung');
      },
    );

    testWidgets(
      'Ein Tipp auf die Sprechblase (Home, Stickerbuch, Mathe-Markt, Ligen) '
      'stoppt die laufende Wiedergabe und spielt denselben Text erneut ab',
      (tester) async {
        final vorleser = ProtokollVorleser()..offen = Completer<void>();
        await starteAppMitVorleser(tester, vorleser);
        await tester.pump();
        expect(vorleser.gesprochen, ['Was spielen wir heute?']);

        // Home: während die Begrüßung noch läuft, Vorlese-Knopf tippen →
        // erst stoppen, dann denselben Text erneut.
        await tester.tap(
          find
              .descendant(
                of: find.byType(HomeScreen),
                matching: key('touch-sprechblase'),
              )
              .hitTestable(),
        );
        await tester.pump();
        expect(vorleser.protokoll, <String>[
          'sprechen: Was spielen wir heute?',
          'stoppen',
          'sprechen: Was spielen wir heute?',
        ], reason: 'Der Vorlese-Knopf stoppt zuerst und wiederholt den Text');

        // Ab hier sofort abschließende Wiedergabe für die weiteren Screens.
        vorleser.offen!.complete();
        vorleser.offen = null;
        await tester.pump();

        // Mathe-Markt: Tipp auf die Auftrags-Blase wiederholt den Auftrag.
        await oeffneMarkt(tester);
        await tester.pump();
        final marktAuftrag = marktSatzVon(tester);
        final marktProtokollStart = vorleser.protokoll.length;
        await tester.tap(imMarkt(key('touch-markt-spruch')).hitTestable());
        await tester.pump();
        expect(vorleser.protokoll.sublist(marktProtokollStart), <String>[
          'stoppen',
          'sprechen: $marktAuftrag',
        ], reason: 'Vorlese-Knopf im Mathe-Markt wiederholt den Auftrag');

        // Ligen: Tipp auf Wizys Blase wiederholt den Liga-Satz.
        await zurueck(tester);
        await oeffneDuell(tester);
        await tester.tap(duellLigaBand().hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(LigaScreen).hitTestable(), findsOneWidget);
        final ligaSatz = blaseText(tester, find.byType(LigaScreen));
        final ligaProtokollStart = vorleser.protokoll.length;
        await tester.tap(find.byKey(LigaKeys.sprechblase).hitTestable());
        await tester.pump();
        expect(vorleser.protokoll.sublist(ligaProtokollStart), <String>[
          'stoppen',
          'sprechen: $ligaSatz',
        ], reason: 'Vorlese-Knopf in den Ligen wiederholt den Satz');
      },
    );

    testWidgets(
      'Ein Tipp auf das Spruch-Band der Schatzsuche und des Duells stoppt '
      'und wiederholt die Aufgabe',
      (tester) async {
        final vorleser = ProtokollVorleser();
        await starteAppMitVorleser(tester, vorleser);

        // Schatzsuche: Tipp auf das Spruch-Band.
        await oeffneSchatzsuche(tester);
        await tester.pump();
        final schatzFrage = vorleser.gesprochen.last;
        final schatzStart = vorleser.protokoll.length;
        await tester.tap(
          find.descendant(of: schatz(), matching: find.byType(SpruchBand)),
        );
        await tester.pump();
        expect(vorleser.protokoll.sublist(schatzStart), <String>[
          'stoppen',
          'sprechen: $schatzFrage',
        ], reason: 'Spruch-Band der Schatzsuche wiederholt die Frage');

        // Duell: Tipp auf das Spruch-Band.
        await zurueck(tester);
        await oeffneDuell(tester);
        await tester.pump();
        final duellFrage = vorleser.gesprochen.last;
        final duellStart = vorleser.protokoll.length;
        await tester.tap(duellSpruch().hitTestable());
        await tester.pump();
        expect(vorleser.protokoll.sublist(duellStart), <String>[
          'stoppen',
          'sprechen: $duellFrage',
        ], reason: 'Spruch-Band des Duells wiederholt die Frage');
      },
    );

    testWidgets(
      'Nach den neuen Texten wiederholt der Knopf den Text des Bildschirms: '
      'im Duell nach Funkis Blase das Spruch-Band die Aufgabe, im Markt nach '
      'dem Hinweis der Tisch-Karte die Auftrags-Blase den Auftrag – auch '
      'während die Ansage läuft',
      (tester) async {
        final vorleser = ProtokollVorleser();
        await starteAppMitVorleser(tester, vorleser);

        // Duell: Funki tippt nach seiner Antwortzeit, seine Blase wird
        // vorgelesen. Das Kind tippt auf das Spruch-Band.
        await oeffneDuell(tester);
        for (
          var i = 0;
          i < 60 && find.byKey(DuellKeys.dracheWahl).evaluate().isEmpty;
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(
          find.byKey(DuellKeys.dracheWahl),
          findsOneWidget,
          reason: 'Funki hat getippt',
        );
        expect(
          vorleser.gesprochen.last,
          sichtbarerText(tester, imDuell(find.byKey(DuellKeys.dracheWahl))),
          reason: 'Zuletzt wurde Funkis Blase vorgelesen',
        );
        // Hat Funki recht, folgt sein kurzes Feiern und die nächste Aufgabe –
        // warten, bis das Spruch-Band mit einer Aufgabe wieder da ist.
        for (var i = 0; i < 12 && duellSpruch().evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        final aufgabe = frageGesprochen(duellSpruchVon(tester));
        final duellStart = vorleser.protokoll.length;
        await tester.tap(duellSpruch().hitTestable());
        await tester.pump();
        expect(
          vorleser.protokoll.sublist(duellStart),
          <String>['stoppen', 'sprechen: $aufgabe'],
          reason:
              'Das Spruch-Band ist der Vorlese-Knopf der Aufgabe: erst '
              'stoppen, dann dieselbe Aufgabe erneut',
        );
        await duellZurueckLaufend(tester);

        // Markt: Das Kind legt einen falschen Betrag hin und tippt „Bezahlen“,
        // der Hinweis der Tisch-Karte erscheint – seine Ansage läuft noch (die
        // Wiedergabe bleibt offen; bei leerem Tisch käme seit Issue 86 nur das
        // Hinweis-Banner). Das Kind tippt auf Wizzys Auftrags-Blase.
        await oeffneMarkt(tester);
        await tester.pump();
        final auftrag = euroGesprochen(marktSatzVon(tester));
        final klein = geldStuecke(tester).last.$1;
        vorleser.offen = Completer<void>();
        await tippeStueck(
          tester,
          klein == marktZielBetrag(tester) ? 2 : klein,
        );
        await tester.pump(const Duration(milliseconds: 150));
        await tippeBezahlen(tester);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(MarktKeys.hinweis), findsOneWidget);
        expect(vorleser.gesprochen.last, 'Fast! Zähl die Münzen nochmal.');
        final marktStart = vorleser.protokoll.length;
        await tester.tap(imMarkt(key('touch-markt-spruch')).hitTestable());
        await tester.pump();
        expect(
          vorleser.protokoll.sublist(marktStart),
          <String>['stoppen', 'sprechen: $auftrag'],
          reason:
              'Die Auftrags-Blase ist der Vorlese-Knopf des Auftrags: erst '
              'stoppen, dann denselben Auftrag erneut',
        );
      },
    );

    // ---- Teil 3: Vorlese-Knopf, nachdem der Hinweis der Tisch-Karte schwieg --

    testWidgets(
      'Mathe-Markt: Hat der Hinweis der Tisch-Karte der stillen Zeile „Auf '
      'dem Tisch“ gewichen, wiederholt ein Tipp auf die Auftrags-Blase den '
      'Auftrag – nicht die Zeile; nach dem erneuten Hinweis, während er läuft, '
      'ebenso den Auftrag',
      (tester) async {
        final vorleser = ProtokollVorleser();
        await starteAppMitVorleser(tester, vorleser);
        await oeffneMarkt(tester);
        await tester.pump();
        final auftrag = marktSatzVon(tester);

        // Falscher Betrag (ein Stück allein) → Hinweis; das Kind legt ein
        // weiteres Stück hin → die Zeile „Auf dem Tisch“ steht statt des
        // Hinweises auf der Tisch-Karte.
        final ziel = marktZielBetrag(tester);
        final klein = geldStuecke(tester).last.$1;
        final erstes = klein == ziel ? 2 : klein;
        await tippeStueck(tester, erstes);
        await tester.pump(const Duration(milliseconds: 150));
        await tippeBezahlen(tester);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(MarktKeys.hinweis), findsOneWidget);
        final zweites = geldStuecke(tester)
            .map((s) => s.$1)
            .firstWhere((wert) => erstes + wert != ziel);
        await tippeStueck(tester, zweites);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(MarktKeys.hinweis), findsNothing);
        expect(tischZeile(tester), MarktTexte.tisch);

        // Tipp auf die Auftrags-Blase: erst stoppen, dann denselben Auftrag –
        // nicht die Zeile, nicht den Hinweis.
        var start = vorleser.protokoll.length;
        await tester.tap(imMarkt(key('touch-markt-spruch')).hitTestable());
        await tester.pump();
        expect(
          vorleser.protokoll.sublist(start),
          <String>['stoppen', 'sprechen: $auftrag'],
          reason:
              'Der Vorlese-Knopf wiederholt den Text des Bildschirms, den '
              'Auftrag – die stille Zeile „${MarktTexte.tisch}“ bleibt stumm',
        );

        // Erneut falscher Betrag (die beiden Stücke – eine andere Summe als
        // vorhin, Issue 86: zählt erneut): Der Hinweis kommt zurück und läuft;
        // ein Tipp auf die Auftrags-Blase wiederholt ebenfalls den Auftrag.
        vorleser.offen = Completer<void>();
        await tippeBezahlen(tester);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(MarktKeys.hinweis), findsOneWidget);
        expect(vorleser.gesprochen.last, MarktTexte.hinweis);
        start = vorleser.protokoll.length;
        await tester.tap(imMarkt(key('touch-markt-spruch')).hitTestable());
        await tester.pump();
        expect(
          vorleser.protokoll.sublist(start),
          <String>['stoppen', 'sprechen: $auftrag'],
          reason:
              'Auch nach dem erneuten Hinweis stoppt der Vorlese-Knopf die '
              'Ansage und spielt denselben Auftrag erneut ab',
        );
      },
    );
  });

  group('AP2-6 (Issue 37) Offline und fehlende Stimme', () {
    testWidgets(
      'Keine deutsche Stimme: Der Hinweis erscheint als SnackBar, nichts wird '
      'gesprochen, die App bleibt bedienbar und der Hinweis kommt nur einmal '
      'pro Sitzung',
      (tester) async {
        final vorleser = ProtokollVorleser(verfuegbar: false);
        await starteAppMitVorleser(tester, vorleser);
        // SnackBar einhängen und Einblend-Animation (250 ms) abwarten.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.text(keinVorleseHinweis).hitTestable(),
          findsOneWidget,
          reason: 'Ohne deutsche Stimme erscheint der Hinweis sichtbar',
        );
        expect(vorleser.gesprochen, isEmpty);
        await foto(tester, 'ap2-keine-stimme-hinweis');

        // Alles bleibt bedienbar: das Puzzeln öffnet wie sonst.
        await oeffnePuzzle(tester);
        expect(spielFlaeche(), findsOneWidget);

        // Nach wenigen Sekunden verschwindet der Hinweis von allein …
        await tester.pump(const Duration(seconds: 5));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text(keinVorleseHinweis), findsNothing);

        // … und weitere Screens sowie der Vorlese-Knopf zeigen keinen zweiten
        // Hinweis (einmal pro Sitzung, Anforderung 4).
        await wechsleReiter(tester, 'Stickerbuch');
        expect(find.byType(StickerbuchScreen).hitTestable(), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          find.text(keinVorleseHinweis),
          findsNothing,
          reason: 'Der Hinweis erscheint nur einmal pro Sitzung',
        );
        await zurueckZumHome(tester);
        await tester.tap(
          find
              .descendant(
                of: find.byType(HomeScreen),
                matching: key('touch-sprechblase'),
              )
              .hitTestable(),
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          find.text(keinVorleseHinweis),
          findsNothing,
          reason: 'Auch der Vorlese-Knopf zeigt keinen zweiten Hinweis',
        );
        expect(vorleser.gesprochen, isEmpty);
      },
    );

    testWidgets(
      'Erster Start ohne deutsche Stimme: Der Hinweis erscheint auch über der '
      'Auswahl der Sticker-Welt, nichts wird gesprochen, und die Welt lässt '
      'sich trotzdem wählen',
      (tester) async {
        final vorleser = ProtokollVorleser(verfuegbar: false);
        await starteAppMitVorleser(
          tester,
          vorleser,
          stickerWeltStore: InMemoryStickerWeltStore(),
          erwarteHome: false,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Der allererste Screen (Tablet ohne deutsche Stimme): Der Hinweis
        // steht sichtbar über der Auswahl, nichts wird gesprochen.
        expect(
          find.byKey(WeltwahlKeys.screen).hitTestable(),
          findsOneWidget,
          reason: 'Beim ersten Start erscheint die Auswahl der Sticker-Welt',
        );
        expect(
          find.text(keinVorleseHinweis).hitTestable(),
          findsWidgets,
          reason:
              'Ohne deutsche Stimme erscheint der Hinweis auch über der '
              'Auswahl des ersten Starts',
        );
        expect(vorleser.gesprochen, isEmpty);

        // Das Kind wählt trotzdem eine Welt → Home erscheint.
        await tester.tap(
          find
              .byKey(WeltwahlKeys.karteTouch(StickerWelt.fahrzeuge))
              .hitTestable(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1200));
        await tester.pump();
        erwarteHomeScreen(tester);
        expect(vorleser.gesprochen, isEmpty);

        // Der Vorlese-Knopf auf dem Home zeigt keinen zweiten Hinweis
        // (einmal pro Sitzung, Anforderung 4).
        final hinweiseVorTipp = find.byType(SnackBar).evaluate().length;
        expect(hinweiseVorTipp, greaterThan(0));
        await tester.tap(
          find
              .descendant(
                of: find.byType(HomeScreen),
                matching: key('touch-sprechblase'),
              )
              .hitTestable(),
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          find.byType(SnackBar).evaluate().length,
          hinweiseVorTipp,
          reason: 'Der Hinweis erscheint nur einmal pro Sitzung',
        );
        expect(vorleser.gesprochen, isEmpty);

        // Nach vier Sekunden ist der Hinweis von allein weg.
        await tester.pump(const Duration(seconds: 5));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text(keinVorleseHinweis), findsNothing);
      },
    );

    testWidgets(
      'Keine Sprach-Engine auf dem Gerät: Meldet der Android-Sprachkanal einen '
      'Fehler, spricht nichts, der Hinweis erscheint und die App bleibt '
      'bedienbar',
      (tester) async {
        // Ein Gerät ganz ohne Sprach-Ausgabe (keine Engine installiert):
        // Der Kanal des Plugins antwortet auf jeden Aufruf mit einem Fehler.
        const kanal = MethodChannel('flutter_tts');
        final aufrufe = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(kanal, (call) async {
              aufrufe.add(call);
              throw PlatformException(
                code: 'tts_init_failure',
                message: 'Keine Sprach-Engine auf diesem Gerät',
              );
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(kanal, null);
        });

        final gemeldet = <Object>[];
        await starteAppMitVorleser(
          tester,
          GeraeteVorleser(fehlerMelder: (fehler, _) => gemeldet.add(fehler)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Nichts gesprochen, der Hinweis ist sichtbar, die App stürzt nicht.
        expect(
          aufrufe.where((c) => c.method == 'speak'),
          isEmpty,
          reason:
              'Ohne Sprach-Engine wird nichts gesprochen – Aufrufe: '
              '${aufrufe.map((c) => c.method).toList()}',
        );
        expect(
          find.text(keinVorleseHinweis).hitTestable(),
          findsOneWidget,
          reason: 'Fehlt die Sprach-Engine, erscheint der Hinweis sichtbar',
        );
        expect(tester.takeException(), isNull);

        // Alles bleibt bedienbar: Das Puzzeln öffnet wie sonst.
        await oeffnePuzzle(tester);
        expect(spielFlaeche(), findsOneWidget);
      },
    );

    /// Startet die echte App mit dem [GeraeteVorleser] über den nachgebildeten
    /// Android-Sprachkanal des Plugins `flutter_tts` – er steht im Test für
    /// die lokale Sprachausgabe des Geräts (Android TextToSpeech), ohne jedes
    /// Netz. [stimmen] ist die Liste, die das Gerät meldet (Format von
    /// `FlutterTtsPlugin.kt`: `name`, `locale`, `network_required`). Gibt die
    /// Aufrufe am Kanal zurück.
    Future<List<MethodCall>> starteMitStimmen(
      WidgetTester tester,
      List<Map<String, String>> stimmen,
    ) async {
      const kanal = MethodChannel('flutter_tts');
      final aufrufe = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(kanal, (call) async {
            aufrufe.add(call);
            switch (call.method) {
              case 'isLanguageAvailable':
              case 'isLanguageInstalled':
                return true;
              case 'getVoices':
                return stimmen;
              default:
                return 1;
            }
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(kanal, null);
      });

      await starteAppMitVorleser(
        tester,
        GeraeteVorleser(fehlerMelder: (_, _) {}),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      return aufrufe;
    }

    /// Eine Stimme der Liste im Format des Android-Plugins: lokal
    /// (`network_required: '0'`) oder Netzwerk-Stimme (`'1'`).
    Map<String, String> stimme(String locale, {bool netzwerk = false}) =>
        <String, String>{
          'name': '${locale.toLowerCase()}-${netzwerk ? 'network' : 'local'}',
          'locale': locale,
          'network_required': netzwerk ? '1' : '0',
        };

    /// Das Argument des (einzigen) Aufrufs [methode] am Kanal.
    Object? argument(List<MethodCall> aufrufe, String methode) =>
        aufrufe.singleWhere((c) => c.method == methode).arguments;

    /// Prüft, dass der Geräte-Vorleser Deutsch eingerichtet und Wizys
    /// Begrüßung gesprochen hat (ohne den Hinweis).
    void erwarteDeutschGesprochen(List<MethodCall> aufrufe) {
      final methoden = aufrufe.map((c) => c.method).toList();
      expect(
        methoden,
        containsAllInOrder(<String>[
          'isLanguageAvailable',
          'setLanguage',
          'setSpeechRate',
          'setPitch',
          'awaitSpeakCompletion',
          'speak',
        ]),
        reason:
            'Der Geräte-Vorleser richtet die Stimme ein und spricht – '
            'Aufrufe: $methoden',
      );
      expect(
        argument(aufrufe, 'setLanguage'),
        'de-DE',
        reason: 'Die Sprache ist Deutsch (de-DE)',
      );
      expect(
        argument(aufrufe, 'speak'),
        'Was spielen wir heute?',
        reason: 'Der Begrüßungstext geht an die Sprachausgabe des Geräts',
      );
      expect(find.text(keinVorleseHinweis), findsNothing);
    }

    testWidgets(
      'Offline: Der Geräte-Vorleser wählt die lokale deutsche Offline-Stimme '
      '(de-DE, network_required 0) und nicht die Netzwerk-Stimme – die '
      'Engine nennt sie hinter der lokalen Stimme',
      (tester) async {
        final aufrufe = await starteMitStimmen(tester, <Map<String, String>>[
          stimme('en-US'),
          stimme('de-DE'),
          stimme('de-DE', netzwerk: true),
        ]);
        erwarteDeutschGesprochen(aufrufe);
        expect(
          aufrufe.map((c) => c.method),
          containsAllInOrder(<String>['setVoice', 'speak']),
          reason: 'Die Stimme wird vor dem Sprechen gewählt',
        );
        expect(
          argument(aufrufe, 'setVoice'),
          <String, String>{'name': 'de-de-local', 'locale': 'de-DE'},
          reason:
              'Offline-Vorlesen (Anforderung 4): Es muss die lokale deutsche '
              'Offline-Stimme (network_required: 0) gewählt werden, nicht eine '
              'Netzwerk-Stimme (network_required: 1)',
        );
      },
    );

    testWidgets(
      'Offline: Eine Netzwerk-Stimme wird auch dann übergangen, wenn die '
      'Engine sie zuerst nennt',
      (tester) async {
        final aufrufe = await starteMitStimmen(tester, <Map<String, String>>[
          stimme('de-DE', netzwerk: true),
          stimme('en-US'),
          stimme('de-DE'),
        ]);
        erwarteDeutschGesprochen(aufrufe);
        expect(
          argument(aufrufe, 'setVoice'),
          <String, String>{'name': 'de-de-local', 'locale': 'de-DE'},
          reason:
              'Auch hinter einer Netzwerk-Stimme in der Liste gewinnt die '
              'lokale deutsche Stimme – offline spräche eine Netzwerk-Stimme '
              'ins Leere',
        );
      },
    );

    testWidgets(
      'Offline: Gibt es neben einer deutschen Netzwerk-Stimme nur eine '
      'österreichische Offline-Stimme, spricht die Offline-Stimme',
      (tester) async {
        final aufrufe = await starteMitStimmen(tester, <Map<String, String>>[
          stimme('en-US'),
          stimme('de-DE', netzwerk: true),
          stimme('de-AT'),
        ]);
        erwarteDeutschGesprochen(aufrufe);
        expect(
          argument(aufrufe, 'setVoice'),
          <String, String>{'name': 'de-at-local', 'locale': 'de-AT'},
          reason:
              'Jede deutsche Offline-Stimme geht einer Netzwerk-Stimme vor '
              '(Anforderung 4: Vorlesen ohne Internet)',
        );
      },
    );

    testWidgets(
      'Offline mit der Sprachausgabe des Geräts, ein ganzer Ablauf: Das Kind '
      'öffnet die Schatzsuche, während Wizzy noch begrüßt – die Begrüßung wird '
      'gestoppt, die Aufgabe geht auf Deutsch an die Stimme; ein Tipp auf das '
      'Spruch-Band, während sie läuft, stoppt sie und spricht dieselbe Aufgabe '
      'erneut; falscher Kristall → Hinweis, richtiger → Lob und die nächste '
      'Aufgabe – ohne Störung, ohne Hinweis „Vorlesen geht nicht“',
      (tester) async {
        // Die Sprachausgabe des Geräts über den nachgebildeten Kanal, ohne
        // jedes Netz: Jede Wiedergabe läuft so lange, bis der Test sie enden
        // lässt – wie eine echte Stimme, die zu Ende kommt oder gestoppt
        // wird.
        const kanal = MethodChannel('flutter_tts');
        final aufrufe = <MethodCall>[];
        final laufend = <Completer<void>>[];
        Future<Object?> sprachKanal(MethodCall call) async {
          aufrufe.add(call);
          switch (call.method) {
            case 'isLanguageAvailable':
            case 'isLanguageInstalled':
              return true;
            case 'getVoices':
              return <Map<String, String>>[
                stimme('en-US'),
                stimme('de-DE', netzwerk: true),
                stimme('de-DE'),
              ];
            case 'speak':
              final ende = Completer<void>();
              laufend.add(ende);
              await ende.future;
              return null;
            default:
              return 1;
          }
        }

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(kanal, sprachKanal);
        addTearDown(() {
          for (final ende in laufend) {
            if (!ende.isCompleted) ende.complete();
          }
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(kanal, null);
        });

        /// Was die Stimme des Geräts bis jetzt gesprochen hat, in Reihenfolge.
        List<Object?> gesprochen() => aufrufe
            .where((c) => c.method == 'speak')
            .map((c) => c.arguments)
            .toList();

        /// Pumpt (höchstens eine Sekunde in 50-ms-Schritten), bis [bedingung]
        /// gilt – die Antworten des Sprachkanals kommen asynchron.
        Future<void> erwarteBis(
          bool Function() bedingung,
          String grund,
        ) async {
          for (var i = 0; i < 20 && !bedingung(); i++) {
            await tester.pump(const Duration(milliseconds: 50));
          }
          expect(bedingung(), isTrue, reason: grund);
        }

        /// Lässt jede laufende Wiedergabe zu Ende kommen (wie eine Stimme, die
        /// ihren Satz beendet).
        Future<void> allesGesprochen() async {
          for (final ende in laufend) {
            if (!ende.isCompleted) ende.complete();
          }
          await tester.pump();
        }

        final gemeldet = <Object>[];
        await starteAppMitVorleser(
          tester,
          GeraeteVorleser(fehlerMelder: (fehler, _) => gemeldet.add(fehler)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Home: Wizzy begrüßt über die deutsche Offline-Stimme des Geräts –
        // die Wiedergabe läuft noch.
        erwarteDeutschGesprochen(aufrufe);
        expect(
          aufrufe.map((c) => c.method),
          containsAllInOrder(<String>['setVoice', 'speak']),
          reason: 'Die Stimme wird gewählt, bevor gesprochen wird',
        );
        expect(
          argument(aufrufe, 'setVoice'),
          <String, String>{'name': 'de-de-local', 'locale': 'de-DE'},
          reason: 'Offline (Anforderung 4): die lokale deutsche Stimme, nicht '
              'die Netzwerk-Stimme',
        );
        expect(laufend, hasLength(1));
        expect(
          laufend.single.isCompleted,
          isFalse,
          reason: 'Die Begrüßung läuft noch an der Sprachausgabe',
        );

        // Das Kind öffnet die Schatzsuche, während Wizzy noch spricht: Der
        // Bildschirmwechsel stoppt die Begrüßung, die Aufgabe geht an die
        // Stimme.
        await oeffneSchatzsuche(tester);
        final spruch = zauberspruchVon(tester);
        final frage = frageGesprochen(spruch);
        await erwarteBis(
          () => gesprochen().isNotEmpty && gesprochen().last == frage,
          'Die Aufgabe der Schatzsuche geht an die Sprachausgabe des Geräts '
          '(gesprochen: ${gesprochen()})',
        );
        final begruessung = aufrufe.indexWhere((c) => c.method == 'speak');
        final aufgabe = aufrufe.lastIndexWhere((c) => c.method == 'speak');
        expect(
          aufrufe
              .sublist(begruessung + 1, aufgabe)
              .any((c) => c.method == 'stop'),
          isTrue,
          reason:
              'Der Bildschirmwechsel stoppt die laufende Begrüßung, bevor die '
              'Aufgabe gesprochen wird (Aufrufe: '
              '${aufrufe.map((c) => c.method).toList()})',
        );
        expect(find.text(keinVorleseHinweis), findsNothing);
        // Die gestoppte Begrüßung endet (die Engine meldet das Ende).
        laufend[0].complete();
        await tester.pump();

        // Die Aufgabe läuft an der Sprachausgabe – das Kind tippt auf das
        // Spruch-Band: erst stoppen, dann dieselbe Aufgabe erneut.
        expect(
          laufend[1].isCompleted,
          isFalse,
          reason: 'Die Aufgabe läuft noch, als das Kind den Knopf tippt',
        );
        final vorTipp = aufrufe.length;
        await tester.tap(
          find.descendant(of: schatz(), matching: find.byType(SpruchBand)),
        );
        await erwarteBis(
          () =>
              aufrufe.length > vorTipp &&
              aufrufe.last.method == 'speak' &&
              aufrufe.last.arguments == frage,
          'Der Vorlese-Knopf spricht dieselbe Aufgabe erneut (Aufrufe: '
          '${aufrufe.map((c) => c.method).toList()})',
        );
        final nachTipp = aufrufe.sublist(vorTipp);
        expect(
          nachTipp.first.method,
          'stop',
          reason: 'Der Vorlese-Knopf stoppt zuerst die laufende Wiedergabe '
              '(Aufrufe: ${nachTipp.map((c) => c.method).toList()})',
        );
        expect(
          nachTipp.where((c) => c.method == 'speak').length,
          1,
          reason: 'Danach spricht die Stimme genau einmal – dieselbe Aufgabe',
        );
        expect(
          nachTipp.lastIndexWhere((c) => c.method == 'stop'),
          lessThan(nachTipp.indexWhere((c) => c.method == 'speak')),
          reason: 'Das Stoppen kommt vor dem erneuten Sprechen',
        );
        expect(
          zauberspruchVon(tester),
          spruch,
          reason: 'Dieselbe Aufgabe steht weiter auf dem Band',
        );
        expect(laufend, hasLength(3));
        expect(
          laufend[2].isCompleted,
          isFalse,
          reason: 'Die wiederholte Aufgabe läuft an der Sprachausgabe',
        );
        await allesGesprochen();

        // Falscher Kristall → der Hinweis erscheint und geht an die Stimme.
        final richtig = rechneSchatz(tester);
        final optionen = schatzRundeVon(tester).aufgabe!.optionen;
        final falschIndex = optionen.indexWhere((o) => o != richtig);
        expect(
          falschIndex,
          greaterThanOrEqualTo(0),
          reason: 'Es gibt falsche Kristalle',
        );
        await tester.tap(kristallTouch(falschIndex).hitTestable());
        await tester.pump(const Duration(milliseconds: 300));
        expect(imSchatz(find.byKey(SchatzKeys.hinweis)), findsOneWidget);
        expect(
          sichtbarerText(tester, imSchatz(find.byKey(SchatzKeys.hinweis))),
          'Fast! Probier es nochmal.',
        );
        await erwarteBis(
          () =>
              gesprochen().length >= 4 &&
              gesprochen().last == 'Fast! Probier es nochmal.',
          'Der Hinweis nach dem Fehler geht an die Sprachausgabe des Geräts '
          '(gesprochen: ${gesprochen()})',
        );
        expect(gesprochen().sublist(3), <Object?>['Fast! Probier es nochmal.']);
        await allesGesprochen();

        // Richtiger Kristall → Lob, dann die nächste Aufgabe – beides geht an
        // die Stimme; nichts davon ist eine Störung.
        await loeseStation(tester);
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          gesprochen(),
          containsAllInOrder(<Object?>[
            'Fast! Probier es nochmal.',
            'Super! Die Truhe ist offen!',
          ]),
          reason:
              'Das Lob der Schatzsuche geht an die Sprachausgabe (gesprochen: '
              '${gesprochen()})',
        );
        final zweiteFrage = frageGesprochen(zauberspruchVon(tester));
        expect(
          gesprochen().last,
          zweiteFrage,
          reason:
              'Die nächste Aufgabe geht an die Sprachausgabe des Geräts '
              '(gesprochen: ${gesprochen()})',
        );
        await allesGesprochen();
        expect(
          gemeldet,
          isEmpty,
          reason: 'Der Ablauf meldet keine Störung der Sprachausgabe',
        );
        expect(find.text(keinVorleseHinweis), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Offline ohne deutsche Stimme: Meldet das Gerät beim ersten Sprechen '
      'keine deutsche Stimme, spricht nichts und der Hinweis erscheint',
      (tester) async {
        const kanal = MethodChannel('flutter_tts');
        final aufrufe = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(kanal, (call) async {
              aufrufe.add(call);
              switch (call.method) {
                case 'isLanguageAvailable':
                case 'isLanguageInstalled':
                  return false;
                case 'getVoices':
                  return <Map<String, String>>[
                    <String, String>{
                      'name': 'en-us-x-sfg-local',
                      'locale': 'en-US',
                      'network_required': '0',
                    },
                  ];
                default:
                  return 1;
              }
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(kanal, null);
        });

        await starteAppMitVorleser(
          tester,
          GeraeteVorleser(fehlerMelder: (_, _) {}),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          aufrufe.where((c) => c.method == 'speak'),
          isEmpty,
          reason:
              'Ohne deutsche Stimme wird nichts gesprochen – Aufrufe: '
              '${aufrufe.map((c) => c.method).toList()}',
        );
        expect(
          find.text(keinVorleseHinweis).hitTestable(),
          findsOneWidget,
          reason: 'Fehlt eine deutsche Stimme, erscheint der Hinweis sichtbar',
        );
      },
    );

    testWidgets(
      'Keine deutsche Stimme beim Spielen: Die Antwortzeit des Duells wartet '
      'nicht auf eine Ansage, Funki tippt nach seiner Zeit; Belohnung und Feier '
      'erscheinen ohne Ansage und ohne zweiten Hinweis, alles bleibt bedienbar',
      (tester) async {
        final vorleser = ProtokollVorleser(verfuegbar: false);
        await starteAppMitVorleser(
          tester,
          vorleser,
          controller: fortschritt(
            const ProgressState(
              solvedPuzzles: 14,
              schatzSticker: 4,
              marktSticker: 4,
              duellUrkunden: 2,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text(keinVorleseHinweis).hitTestable(), findsOneWidget);

        // Duell: Ohne Stimme läuft Funkis Antwortzeit sofort wie bisher
        // (nichts hält ihn auf).
        final antwortzeit = duell.DuellRunde.drachenVerzoegerung(
          klasse: 1,
          ligaIndex: 0,
        ).ceil();
        await oeffneDuell(tester);
        for (
          var i = 0;
          i < (antwortzeit + 2) * 4 &&
              find.byKey(DuellKeys.dracheWahl).evaluate().isEmpty;
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(
          find.byKey(DuellKeys.dracheWahl),
          findsOneWidget,
          reason:
              'Ohne Stimme wartet Funki nicht auf eine Ansage, die nie '
              'kommt – er tippt nach seiner Antwortzeit ($antwortzeit s)',
        );
        await duellZurueckLaufend(tester);

        // Das 15. Puzzle: Belohnung, „Weiter“, Feier – alles ohne Ansage.
        await oeffnePuzzle(tester);
        await lostPuzzleDurchTouch(tester, spielVon(tester));
        await erwarteBelohnungsOverlay(tester, erwartetesTeil: 3);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Alle Sticker gesammelt!'), findsOneWidget);
        await tippeWeiter(tester);
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(CelebrationScreen), findsOneWidget);
        expect(find.text('Buch voll!'), findsOneWidget);
        expect(
          vorleser.gesprochen,
          isEmpty,
          reason: 'Ohne deutsche Stimme wird nichts gesprochen',
        );
        expect(
          find.text(keinVorleseHinweis),
          findsNothing,
          reason:
              'Belohnung und Feier zeigen keinen zweiten Hinweis (einmal '
              'pro Sitzung)',
        );

        // Alles bleibt bedienbar.
        await tester.tap(key('touch-stickerbuch-ansehen').hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(StickerbuchScreen).hitTestable(), findsOneWidget);
        expect(vorleser.gesprochen, isEmpty);
      },
    );

    test('Wachtest: Das Release-APK fragt die Sprach-Ausgabe des Geräts ab '
        '(TTS_SERVICE im Android-Manifest) – ohne diese Abfrage bindet '
        'Android 11 (Fire OS 8, Lenovo M10 Plus) keine Stimme und das Vorlesen '
        'bliebe auf dem Zielgerät stumm', () {
      // Das Vorlesen läuft allein über die Sprach-Ausgabe des Geräts
      // (Anforderung 4 „offline“). Ab Android 11 darf eine App eine fremde
      // App – hier die TTS-Engine – nur noch mit einer Abfrage im
      // Manifest sehen (`<queries>`). Das lässt sich im Widget-Test nicht
      // erleben; geprüft wird deshalb am echten Release-Artefakt, das der
      // Vorbau der Factory liefert. Dieser Test baut nie selbst (AP10).
      final apk = File(apkStandardPfad);
      if (!apk.existsSync()) {
        markTestSkipped(
          'Kein Release-APK unter $apkStandardPfad – wird nur im Bau-Schritt '
          'der Factory gebaut, nie im Test.',
        );
        return;
      }
      final zip = ZipDecoder().decodeBytes(apk.readAsBytesSync());
      final eintrag = zip.findFile('AndroidManifest.xml');
      expect(
        eintrag,
        isNotNull,
        reason: 'AndroidManifest.xml fehlt im Release-APK.',
      );
      final manifest = eintrag!.content;
      const abfrage = 'android.intent.action.TTS_SERVICE';
      // Gegenprobe: Die Suche im String-Pool findet nur, was wirklich drin
      // steht (kein Treffer für eine erfundene Abfrage).
      expect(
        _enthaeltText(manifest, '${abfrage}_GIBT_ES_NICHT'),
        isFalse,
        reason: 'Gegenprobe der Manifest-Suche',
      );
      expect(
        _enthaeltText(manifest, abfrage),
        isTrue,
        reason:
            'Das kompilierte AndroidManifest des Release-APK muss die '
            'Abfrage „$abfrage“ enthalten (Paket-Sichtbarkeit ab Android 11); '
            'sonst findet die App auf Fire HD 10 und Lenovo M10 Plus keine '
            'Sprach-Engine.',
      );
    });
  });
}

/// Ob [bytes] den ASCII-Text [text] enthält – im String-Pool des binären
/// AndroidManifest entweder als UTF-8 oder als UTF-16LE.
bool _enthaeltText(Uint8List bytes, String text) {
  bool hat(List<int> nadel) {
    if (nadel.length > bytes.length) return false;
    for (var i = 0; i <= bytes.length - nadel.length; i++) {
      var gleich = true;
      for (var j = 0; j < nadel.length; j++) {
        if (bytes[i + j] != nadel[j]) {
          gleich = false;
          break;
        }
      }
      if (gleich) return true;
    }
    return false;
  }

  final utf8 = text.codeUnits;
  final utf16 = <int>[
    for (final c in text.codeUnits) ...[c & 0xFF, c >> 8],
  ];
  return hat(utf8) || hat(utf16);
}

/// Zeichnet auf, was die Sprachausgabe des Geräts erhält (kein Plattformkanal,
/// kein Netz): jeden gesprochenen Text, jedes Stoppen – in Reihenfolge.
class ProtokollVorleser implements Vorleser {
  ProtokollVorleser({this.verfuegbar = true});

  @override
  bool verfuegbar;

  /// Protokoll der Aufrufe (`sprechen: <text>`, `stoppen`) in Reihenfolge.
  final List<String> protokoll = <String>[];

  /// Belässt jede Wiedergabe offen, bis der Completer abgeschlossen wird –
  /// so bleibt eine Wiedergabe „laufend“, wie eine echte Stimme.
  Completer<void>? offen;

  @override
  Future<void> sprechen(String text) async {
    protokoll.add('sprechen: $text');
    final completer = offen;
    if (completer != null) await completer.future;
  }

  @override
  Future<void> stoppen() async => protokoll.add('stoppen');

  /// Die gesprochenen Texte in Reihenfolge.
  List<String> get gesprochen => protokoll
      .where((e) => e.startsWith('sprechen: '))
      .map((e) => e.substring('sprechen: '.length))
      .toList();

  /// Wie oft die Wiedergabe gestoppt wurde.
  int get gestoppt => protokoll.where((e) => e == 'stoppen').length;
}
