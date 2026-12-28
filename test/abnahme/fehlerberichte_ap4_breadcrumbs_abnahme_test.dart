import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/fehlerberichte/fehler_kanal.dart';
import 'package:lernolino/fehlerberichte/sentry_optionen.dart'
    show WeltNeutraleRouten;
import 'package:lernolino/games/duell/liga_screen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/progress/progress_store.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:material_ui/material_ui.dart' show AlertDialog, SnackBar, Text;
import 'package:sentry_flutter/sentry_flutter.dart' show Sentry;

import '../golden/golden_helfer.dart';
import '../helfer/aufzeichnender_fehlerkanal.dart';
import '../helfer/sperre_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP4 – „Breadcrumbs für Navigation und Fehler“ (Spezifikation
/// „Fehlerberichte an Sentry“, PR #79). Kriterium dieses Pakets:
///
/// 7. „Breadcrumbs nur für Navigation und Fehler, keine Texte aus der
///    Oberfläche: Nach einem Routenwechsel enthält der Breadcrumb-Verlauf einen
///    Eintrag mit Routennamen ohne Argumente, nach einem gemeldeten Fehler
///    einen Fehler-Eintrag; Texte und Eingaben aus der Oberfläche erscheinen
///    nicht.“
///
/// Ablauf wie ihn ein Nutzer erlebt: Die App öffnen und wie ein Kind durch
/// die Screens gehen – Schatzsuche spielen und zurück, das Eltern-Blatt
/// öffnen und schließen, im Duell die Liga-Übersicht ansehen, gewinnen,
/// „Nochmal“, zurück – und dabei scheitert auf dem „Tablett“ der
/// Fortschrittsspeicher, ohne dass das Kind etwas merkt. Beobachtet wird der
/// Breadcrumb-Verlauf über den gemeinsamen Fake-Kanal (Entwurf:
/// `AufzeichnenderFehlerkanal` – die einzige Stelle, über die Breadcrumbs
/// entstehen; produktiv `Sentry.addBreadcrumb`).
///
/// Kein Test startet Sentry: `Sentry.isEnabled` bleibt falsch.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Finder ligen() => find.byType(LigaScreen);
  Finder inLigen(Finder matching) =>
      find.descendant(of: ligen(), matching: matching);

  /// Navigations-Eintrag der App, wie der Beobachter ihn trägt: Art des
  /// Wechsels und Routenname – mehr nicht.
  FehlerBreadcrumb nav(FehlerBreadcrumbArt art, String name) =>
      FehlerBreadcrumb.navigation(art, name);

  /// Pumpt, bis [bedingung] zutrifft (höchstens zehnmal 200 ms).
  Future<void> pumpBis(WidgetTester tester, bool Function() bedingung) async {
    for (var i = 0; i < 10 && !bedingung(); i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pump(const Duration(milliseconds: 200));
  }

  /// Alle Texte, die gerade im Baum der Oberfläche stehen – gelesen wie ein
  /// Kind sie liest (Aufgaben auf dem Band, Zahlen auf den Kristallen und
  /// Blasen, Titel, Knöpfe).
  Set<String> sichtbareTexte(WidgetTester tester) => tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
      .where((t) => t.trim().isNotEmpty)
      .toSet();

  /// Der Breadcrumb-Verlauf als Text – alles, was ein Bericht tragen würde.
  String verlauf(AufzeichnenderFehlerkanal kanal) =>
      kanal.breadcrumbs.map((e) => '$e').join(' | ');

  /// Kein Eintrag trägt einen Text oder eine Eingabe aus der Oberfläche:
  /// jeder geprüfte Text ist mindestens zwei Zeichen lang (Einzelzeichen
  /// können keine Aussage tragen) und kein Routenname – der Name der Route
  /// ist ausdrücklich erlaubt.
  void erwarteKeineOberflaechenTexte(
    AufzeichnenderFehlerkanal kanal,
    Set<String> texte,
  ) {
    final alle = verlauf(kanal);
    for (final text in texte) {
      if (text.length < 2 || WeltNeutraleRouten.alle.contains(text)) continue;
      expect(
        alle,
        isNot(contains(text)),
        reason: 'Text/Eingabe aus der Oberfläche darf im Breadcrumb-Verlauf '
            'nicht stehen: „$text“ – Verlauf: $alle',
      );
    }
  }

  /// Jeder Eintrag des Verlaufs ist entweder ein Routenwechsel mit Art und
  /// einem weltneutralen Routennamen der App (ohne Argumente – der Eintrag
  /// trägt nichts außer Kategorie, Art und Name) oder ein Fehler-Eintrag mit
  /// nur der Fehlerart.
  void erwarteNurNavigationUndFehler(AufzeichnenderFehlerkanal kanal) {
    for (final eintrag in kanal.breadcrumbs) {
      switch (eintrag.kategorie) {
        case FehlerBreadcrumbKategorie.navigation:
          expect(eintrag.art, isNot(FehlerBreadcrumbArt.fehler));
          expect(
            WeltNeutraleRouten.alle,
            contains(eintrag.name),
            reason: 'Routenname ohne Argumente: $eintrag',
          );
        case FehlerBreadcrumbKategorie.error:
          expect(eintrag.art, FehlerBreadcrumbArt.fehler);
          expect(
            eintrag.name,
            matches(RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$')),
            reason: 'Nur die Fehlerart (runtimeType), nie die Meldung: $eintrag',
          );
      }
    }
  }

  /// Fehlerberichte sind unsichtbar (Entwurf Abschnitt 4): kein Dialog, kein
  /// Toast, kein Fehlertext, kein durchgeschlagener Fehler.
  void erwarteKeineFehlerOberflaeche(WidgetTester tester) {
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.textContaining('Fehler'), findsNothing);
    expect(tester.takeException(), isNull);
  }

  setUpAll(ladeBilderbuchSchriften);

  group('FB-AP4-7', () {
    testWidgets(
        'FB-AP4-7a: Schatzsuche spielen und zurück, Eltern-Blatt, Duell mit '
        'Liga-Übersicht, „Nochmal“ und zurück → jeder Routenwechsel steht als '
        'Eintrag mit Art und Routenname im Verlauf, nichts vom Bildschirm',
        (tester) async {
      // Der Fake-Kanal an Stelle von Sentry.addBreadcrumb.
      final kanal = verwendeAufzeichnendenFehlerkanal();
      final texte = <String>{};

      // App öffnen: Die Startseite erscheint, der Start ist kein Wechsel.
      await starteAppMitStand(tester, grossGeraet, ProgressController());
      expect(
        kanal.breadcrumbs,
        isEmpty,
        reason: 'Der allererste Push legt die Startseite an – kein Eintrag.',
      );
      expect(kanal.meldungen, isEmpty);
      texte.addAll(sichtbareTexte(tester));
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap4-01-home-start');

      // Schatzsuche: Karte antippen, die Aufgabe auf dem Band lesen, den
      // richtigen Kristall antippen, über den Zurück-Knopf zurück.
      await oeffneSchatzsuche(tester);
      expect(
        kanal.breadcrumbs,
        <FehlerBreadcrumb>[
          nav(FehlerBreadcrumbArt.push, WeltNeutraleRouten.schatzsuche),
        ],
        reason: 'Nach dem Öffnen steht der Routenwechsel mit Routennamen.',
      );
      final spruch = zauberspruchVon(tester);
      final antwort = rechneSchatz(tester);
      final kristall = schatzRundeVon(tester).aufgabe!.optionen.indexOf(antwort);
      texte.addAll(sichtbareTexte(tester));
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap4-02-schatzsuche-aufgabe');
      await loeseStation(tester);
      expect(
        kanal.breadcrumbs,
        hasLength(1),
        reason: 'Eine gelöste Station ist kein Routenwechsel.',
      );
      await tester.tap(imSchatz(key('touch-zurueck')).hitTestable());
      await warteBisWeg(tester, schatz());
      erwarteHomeScreen(tester);
      expect(
        kanal.breadcrumbs,
        <FehlerBreadcrumb>[
          nav(FehlerBreadcrumbArt.push, WeltNeutraleRouten.schatzsuche),
          nav(FehlerBreadcrumbArt.pop, WeltNeutraleRouten.schatzsuche),
        ],
        reason: '„Zurück“ steht als pop mit demselben Routennamen.',
      );

      // Eltern-Blatt: Langer Druck auf den Lautsprecher öffnet zuerst die
      // Erwachsenen-Sperre (Issue #85 AP2: eigener Bildschirmwechsel mit
      // weltneutralem Namen), der Erwachsene besteht sie, dann öffnet das
      // Blatt; Tipp daneben.
      await tester.longPress(find.byKey(tonKnopf).hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(ElternBereichSheet), findsNothing);
      expect(find.byKey(SperreKeys.dialog), findsOneWidget);
      expect(
        kanal.breadcrumbs.last,
        nav(
          FehlerBreadcrumbArt.push,
          WeltNeutraleRouten.erwachsenensperre,
        ),
        reason: 'Der Sperren-Dialog ist ein eigener Bildschirmwechsel.',
      );
      await loeseSperre(tester);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ElternBereichSheet), findsOneWidget);
      expect(
        kanal.breadcrumbs.skip(kanal.breadcrumbs.length - 3),
        <FehlerBreadcrumb>[
          nav(
            FehlerBreadcrumbArt.push,
            WeltNeutraleRouten.erwachsenensperre,
          ),
          nav(
            FehlerBreadcrumbArt.pop,
            WeltNeutraleRouten.erwachsenensperre,
          ),
          nav(
            FehlerBreadcrumbArt.push,
            WeltNeutraleRouten.elternbereich,
          ),
        ],
        reason:
            'Sperre öffnen, Sperre bestehen (pop) und Eltern-Blatt öffnen – '
            'in dieser Reihenfolge, mit denselben Routennamen.',
      );
      texte.addAll(sichtbareTexte(tester));
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap4-03-elternbereich');
      await tester.tapAt(const Offset(30, 40));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ElternBereichSheet), findsNothing);
      expect(
        kanal.breadcrumbs.last,
        nav(
          FehlerBreadcrumbArt.pop,
          WeltNeutraleRouten.elternbereich,
        ),
      );

      // Duell: Karte „Rechen-Duell“, im Duell das Liga-Badge, zurück, gewinnen,
      // „Nochmal“, zurück.
      await oeffneDuell(tester);
      expect(
        kanal.breadcrumbs.last,
        nav(FehlerBreadcrumbArt.push, WeltNeutraleRouten.duell),
      );
      await tester.tap(imDuell(key('touch-liga-info')).hitTestable());
      await pumpBis(tester, () => ligen().evaluate().isNotEmpty);
      expect(ligen(), findsOneWidget, reason: 'Liga-Übersicht ist offen.');
      expect(
        kanal.breadcrumbs.last,
        nav(FehlerBreadcrumbArt.push, WeltNeutraleRouten.ligen),
      );
      texte.addAll(sichtbareTexte(tester));
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap4-04-ligen-uebersicht');
      await tester.tap(inLigen(key('touch-zurueck')).hitTestable());
      await pumpBis(tester, () => ligen().evaluate().isEmpty);
      expect(ligen(), findsNothing, reason: 'Zurück im Duell.');
      expect(
        kanal.breadcrumbs.last,
        nav(FehlerBreadcrumbArt.pop, WeltNeutraleRouten.ligen),
      );

      await gewinneDuell(tester);
      texte.addAll(sichtbareTexte(tester));
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap4-05-duell-gewonnen');
      expect(
        kanal.breadcrumbs,
        hasLength(9),
        reason: 'Das Rundenende ist kein Routenwechsel.',
      );
      await duellNochmal(tester);
      expect(
        kanal.breadcrumbs.last,
        nav(
          FehlerBreadcrumbArt.replace,
          WeltNeutraleRouten.duell,
        ),
        reason: '„Nochmal“ ersetzt das Duell durch ein frisches.',
      );
      await duellZurueckLaufend(tester);
      expect(
        kanal.breadcrumbs.last,
        nav(FehlerBreadcrumbArt.pop, WeltNeutraleRouten.duell),
      );

      // Der ganze Verlauf: nur Navigation, jeder Wechsel genau einmal, in der
      // Reihenfolge des Kindes – kein Fehler, nichts vom Bildschirm.
      expect(
        kanal.breadcrumbs,
        <FehlerBreadcrumb>[
          nav(FehlerBreadcrumbArt.push, WeltNeutraleRouten.schatzsuche),
          nav(FehlerBreadcrumbArt.pop, WeltNeutraleRouten.schatzsuche),
          nav(
            FehlerBreadcrumbArt.push,
            WeltNeutraleRouten.erwachsenensperre,
          ),
          nav(FehlerBreadcrumbArt.pop, WeltNeutraleRouten.erwachsenensperre),
          nav(FehlerBreadcrumbArt.push, WeltNeutraleRouten.elternbereich),
          nav(FehlerBreadcrumbArt.pop, WeltNeutraleRouten.elternbereich),
          nav(FehlerBreadcrumbArt.push, WeltNeutraleRouten.duell),
          nav(FehlerBreadcrumbArt.push, WeltNeutraleRouten.ligen),
          nav(FehlerBreadcrumbArt.pop, WeltNeutraleRouten.ligen),
          nav(FehlerBreadcrumbArt.replace, WeltNeutraleRouten.duell),
          nav(FehlerBreadcrumbArt.pop, WeltNeutraleRouten.duell),
        ],
      );
      erwarteNurNavigationUndFehler(kanal);
      expect(kanal.meldungen, isEmpty, reason: 'Unterwegs ist nichts falsch.');
      expect(
        kanal.protokoll,
        kanal.breadcrumbs,
        reason: 'Neben den Breadcrumbs entstand nichts anderes.',
      );
      // Die Aufgabe und die getippte Antwort stehen in keinem Eintrag …
      final alle = verlauf(kanal);
      expect(spruch, isNotEmpty, reason: 'Die Aufgabe stand auf dem Band.');
      expect(
        texte,
        containsAll(<String>[spruch, 'Duell gewonnen!']),
        reason: 'Die geprüften Texte standen wirklich auf dem Bildschirm.',
      );
      expect(alle, isNot(contains(spruch)));
      expect(alle, isNot(contains('$antwort')));
      expect(kristall, greaterThanOrEqualTo(0), reason: 'Kristall war wählbar.');
      // … und kein anderer Text der Oberfläche auch nicht.
      erwarteKeineOberflaechenTexte(kanal, texte);
      erwarteKeineFehlerOberflaeche(tester);
      expect(Sentry.isEnabled, isFalse, reason: 'Kein echtes Sentry im Test.');
    });

    testWidgets(
        'FB-AP4-7b: Fortschrittsspeicher auf dem Tablet defekt → nach dem '
        'gemeldeten Fehler steht ein Fehler-Eintrag (nur die Fehlerart) im '
        'Verlauf, davor und danach die Routenwechsel; die App läuft weiter: '
        'Puzzeln → lösen → „Super gemacht!“ → „Weiter“',
        (tester) async {
      // Der Fake-Kanal an Stelle von Sentry.addBreadcrumb.
      final kanal = verwendeAufzeichnendenFehlerkanal();
      final texte = <String>{};
      const fehlerEintrag = FehlerBreadcrumb(
        kategorie: FehlerBreadcrumbKategorie.error,
        art: FehlerBreadcrumbArt.fehler,
        name: 'SpeicherDefekt',
      );
      FehlerBreadcrumb speicherFehler() =>
          FehlerBreadcrumb.fehler(DefekterStore.fehler);

      // App öffnen – der Fortschrittsspeicher (SQLite-Datei) ist beschädigt,
      // das Lesen beim Start scheitert an der echten Fangstelle.
      stelleGroesseEin(tester, grossGeraet);
      await tester.pumpWidget(
        LernolinoApp(
          progressStore: DefekterStore(),
          schatzSeed: spielSeed,
          marktSeed: spielSeed,
          duellSeed: spielSeed,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      erwarteHomeScreen(tester);
      expect(
        kanal.breadcrumbs,
        <FehlerBreadcrumb>[speicherFehler()],
        reason: 'Der gemeldete Lesefehler hinterlässt einen Fehler-Eintrag – '
            'und der Start keinen Navigations-Eintrag.',
      );
      expect(kanal.breadcrumbs.single, fehlerEintrag);
      expect(kanal.meldungen, hasLength(1));
      expect(
        kanal.protokoll.map((e) => e.runtimeType).toList(),
        <Type>[FehlerBreadcrumb, Fehlermeldung],
        reason: 'Erst der Fehler-Eintrag, dann die Meldung.',
      );
      expect(identical(kanal.meldungen.single.fehler, DefekterStore.fehler), isTrue);
      texte.addAll(sichtbareTexte(tester));

      // Schatzsuche öffnen und zurück: die Wechsel rahmen den Fehler ein.
      await oeffneSchatzsuche(tester);
      expect(
        kanal.breadcrumbs.last,
        nav(FehlerBreadcrumbArt.push, WeltNeutraleRouten.schatzsuche),
      );
      texte.addAll(sichtbareTexte(tester));
      await tester.tap(imSchatz(key('touch-zurueck')).hitTestable());
      await warteBisWeg(tester, schatz());
      erwarteHomeScreen(tester);
      expect(
        kanal.breadcrumbs.last,
        nav(FehlerBreadcrumbArt.pop, WeltNeutraleRouten.schatzsuche),
      );

      // Das Kind puzzelt ganz normal – das Speichern nach dem Lösen scheitert
      // an derselben Fangstelle, die Runde läuft weiter.
      await oeffnePuzzle(tester);
      final game = spielVon(tester);
      expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
      expect(
        kanal.breadcrumbs,
        hasLength(3),
        reason: 'Das Puzzle ist ein Bereich der Shell, keine Route.',
      );
      await lostPuzzleDurchTouch(tester, game);
      expect(game.placedCount, 9);
      await erwarteBelohnungsOverlay(
        tester,
        erwartetesTeil: 1,
        erwarteterTitel: 'Super gemacht!',
      );
      await pumpBis(tester, () => kanal.meldungen.length >= 2);
      expect(
        kanal.meldungen,
        hasLength(2),
        reason: 'Lesen beim Start und Speichern nach dem Lösen – beide '
            'gemeldet. Verlauf: ${verlauf(kanal)}',
      );
      expect(
        kanal.breadcrumbs,
        <FehlerBreadcrumb>[
          speicherFehler(),
          nav(FehlerBreadcrumbArt.push, WeltNeutraleRouten.schatzsuche),
          nav(FehlerBreadcrumbArt.pop, WeltNeutraleRouten.schatzsuche),
          speicherFehler(),
        ],
        reason: 'Fehler-Eintrag, Routenwechsel, Fehler-Eintrag – in dieser '
            'Reihenfolge.',
      );
      expect(
        kanal.protokoll.map((e) => e.runtimeType).toList(),
        <Type>[
          FehlerBreadcrumb,
          Fehlermeldung,
          FehlerBreadcrumb,
          FehlerBreadcrumb,
          FehlerBreadcrumb,
          Fehlermeldung,
        ],
        reason: 'Vor jeder Meldung steht ihr Fehler-Eintrag.',
      );
      texte.addAll(sichtbareTexte(tester));
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap4-06-beloehnung-trotz-speicherfehler');

      // „Weiter“ lädt die nächste Runde – wieder spielbar.
      await tippeWeiter(tester);
      await tester.pump(const Duration(milliseconds: 800));
      expect(game.session!.spec.id, 2, reason: 'Nächstes Motiv.');
      expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);
      final zweites = game.pieces.firstWhere((p) => !p.placed);
      await zieheTeilZuSlot(tester, game, zweites.pieceId, zweites.pieceId);
      expect(game.placedCount, 1, reason: 'Auch die nächste Runde läuft.');
      expect(kanal.breadcrumbs, hasLength(4));
      texte.addAll(sichtbareTexte(tester));

      // Fehler-Einträge tragen nur die Fehlerart – nicht die Meldung des
      // Speichers, keinen Pfad, nichts vom Bildschirm.
      erwarteNurNavigationUndFehler(kanal);
      final alle = verlauf(kanal);
      expect(
        texte,
        containsAll(<String>['Super gemacht!', 'Sticker 1 · Teil 1 von 3']),
        reason: 'Die geprüften Texte standen wirklich auf dem Bildschirm.',
      );
      expect(alle, isNot(contains('Datenbank')));
      expect(alle, isNot(contains('${DefekterStore.fehler}')));
      erwarteKeineOberflaechenTexte(kanal, texte);
      erwarteKeineFehlerOberflaeche(tester);
      expect(Sentry.isEnabled, isFalse, reason: 'Kein echtes Sentry im Test.');
    });
  });
}

/// Fortschritts-Ablage eines Tablets, dessen Speicher beschädigt ist: Lesen
/// und Speichern werfen – die echte Fangstelle (`ProgressController.laden`
/// bzw. `_einreihen`) fängt das ab und meldet es; die App läuft weiter.
class DefekterStore extends ProgressStore {
  static const Object fehler = SpeicherDefekt();

  @override
  Future<ProgressState?> laden() async => throw fehler;

  @override
  Future<void> speichern(ProgressState zustand) async => throw fehler;

  @override
  Future<void> zuruecksetzen() async => throw fehler;
}

/// Der Fehler des Speichers – seine Meldung darf nie in einem Breadcrumb
/// stehen, nur seine Art („SpeicherDefekt“).
class SpeicherDefekt implements Exception {
  const SpeicherDefekt();

  @override
  String toString() => 'Datenbank defekt: /data/user/0/de.wizzydo/app.db';
}
