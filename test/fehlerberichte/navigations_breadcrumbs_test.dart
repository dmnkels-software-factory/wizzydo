import 'dart:async' show unawaited;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/fehlerberichte/fehler_melder.dart';
import 'package:lernolino/fehlerberichte/navigations_breadcrumbs.dart';
import 'package:lernolino/fehlerberichte/sentry_optionen.dart'
    show WeltNeutraleRouten, breadcrumbAllowListe;
import 'package:lernolino/main.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatzsuche_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart'
    show Breadcrumb, Hint, Sentry, SentryLevel;

import '../helfer/aufzeichnender_fehlerkanal.dart';
import '../helfer/sperre_helfer.dart';

/// Akzeptanzkriterium 7 (AP4 „Breadcrumbs für Navigation und Fehler“):
/// Breadcrumbs nur für Navigation und Fehler, keine Texte aus der
/// Oberfläche. Nach einem Routenwechsel enthält der Verlauf einen Eintrag mit
/// Routennamen ohne Argumente, nach einem gemeldeten Fehler einen
/// Fehler-Eintrag; Texte und Eingaben aus der Oberfläche erscheinen nicht.
///
/// Beobachtet wird über den Fake-Kanal – kein Test startet Sentry, kein
/// Netzwerk.
void main() {
  /// Eine MaterialApp mit dem Beobachter; [start] ist die Startseite.
  Widget testApp(Widget start) => MaterialApp(
    navigatorObservers: <NavigatorObserver>[NavigationsBreadcrumbObserver()],
    home: start,
  );

  /// Öffnet über einen Knopf eine Route mit [name] und [arguments], die
  /// [inhalt] zeigt – jeder Wechsel wird vom Test ausgelöst.
  Widget oeffneRoute({
    required String name,
    Object? arguments,
    required Widget inhalt,
  }) {
    return Builder(
      builder: (context) => TextButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            settings: RouteSettings(name: name, arguments: arguments),
            builder: (_) => inhalt,
          ),
        ),
        child: const Text('offnen'),
      ),
    );
  }

  group('K7: Navigations-Breadcrumbs in einer MaterialApp', () {
    testWidgets('push und pop einer benannten Route ergeben je einen Eintrag '
        'mit Art und Routenname – ohne Argumente', (tester) async {
      final kanal = verwendeAufzeichnendenFehlerkanal();
      await tester.pumpWidget(
        testApp(
          oeffneRoute(
            name: WeltNeutraleRouten.schatzsuche,
            arguments: 'GEHEIM: Eingabe des Kindes',
            inhalt: const Text('Truhe 3 von 7'),
          ),
        ),
      );

      await tester.tap(find.text('offnen'));
      await tester.pumpAndSettle();

      expect(kanal.breadcrumbs, const <FehlerBreadcrumb>[
        FehlerBreadcrumb.navigation(
          FehlerBreadcrumbArt.push,
          WeltNeutraleRouten.schatzsuche,
        ),
      ], reason: 'Der Start (allererster Push) ist kein Bildschirmwechsel');
      expect(
        '${kanal.breadcrumbs.single}',
        isNot(contains('GEHEIM')),
        reason: 'Argumente der Route gehören nie in den Eintrag',
      );

      Navigator.of(tester.element(find.text('Truhe 3 von 7'))).pop();
      await tester.pumpAndSettle();

      expect(kanal.breadcrumbs, const <FehlerBreadcrumb>[
        FehlerBreadcrumb.navigation(
          FehlerBreadcrumbArt.push,
          WeltNeutraleRouten.schatzsuche,
        ),
        FehlerBreadcrumb.navigation(
          FehlerBreadcrumbArt.pop,
          WeltNeutraleRouten.schatzsuche,
        ),
      ]);
      expect(kanal.meldungen, isEmpty, reason: 'kein Fehler gemeldet');
      expect(Sentry.isEnabled, isFalse);
    });

    testWidgets('pushReplacement ergibt einen replace-Eintrag mit der neuen '
        'Route, removeRoute einen remove-Eintrag', (tester) async {
      final kanal = verwendeAufzeichnendenFehlerkanal();
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          navigatorObservers: <NavigatorObserver>[
            NavigationsBreadcrumbObserver(),
          ],
          home: const Text('start'),
        ),
      );
      final navigator = navigatorKey.currentState!;

      final duell = benannteRoute(WeltNeutraleRouten.duell);
      unawaited(navigator.push(duell));
      await tester.pumpAndSettle();

      final ligen = benannteRoute(WeltNeutraleRouten.ligen);
      // Ersetzt die oberste Route (das Duell) durch die Liga-Übersicht.
      unawaited(navigator.pushReplacement(ligen));
      await tester.pumpAndSettle();

      navigator.removeRoute(ligen);
      await tester.pumpAndSettle();
      expect(find.text(WeltNeutraleRouten.ligen), findsNothing);

      expect(kanal.breadcrumbs, const <FehlerBreadcrumb>[
        FehlerBreadcrumb.navigation(
          FehlerBreadcrumbArt.push,
          WeltNeutraleRouten.duell,
        ),
        FehlerBreadcrumb.navigation(
          FehlerBreadcrumbArt.replace,
          WeltNeutraleRouten.ligen,
        ),
        FehlerBreadcrumb.navigation(
          FehlerBreadcrumbArt.remove,
          WeltNeutraleRouten.ligen,
        ),
      ]);
    });

    testWidgets('eine unbenannte Route bekommt keinen Eintrag', (tester) async {
      final kanal = verwendeAufzeichnendenFehlerkanal();
      await tester.pumpWidget(
        testApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const Text('Ohne Namen'),
                ),
              ),
              child: const Text('offnen'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('offnen'));
      await tester.pumpAndSettle();

      expect(find.text('Ohne Namen'), findsOneWidget);
      expect(kanal.breadcrumbs, isEmpty);
    });

    testWidgets('Texte und Eingaben aus der Oberfläche erscheinen in keinem '
        'Eintrag; nach einem gemeldeten Fehler steht ein Fehler-Eintrag vor '
        'der Meldung', (tester) async {
      final kanal = verwendeAufzeichnendenFehlerkanal();
      await tester.pumpWidget(
        testApp(
          oeffneRoute(
            name: WeltNeutraleRouten.markt,
            arguments: const <String>['Anna', '7 Äpfel'],
            inhalt: const Text('Anna kauft 7 Äpfel für 12 €'),
          ),
        ),
      );

      await tester.tap(find.text('offnen'));
      await tester.pumpAndSettle();
      expect(find.text('Anna kauft 7 Äpfel für 12 €'), findsOneWidget);

      meldeGefangenenFehler(
        StateError('Meldung mit Eingabe: Anna'),
        StackTrace.current,
      );

      // Der Fehler-Eintrag liegt vor der Meldung im Verlauf.
      expect(kanal.protokoll.map((e) => e.runtimeType).toList(), <Type>[
        FehlerBreadcrumb,
        FehlerBreadcrumb,
        Fehlermeldung,
      ]);

      expect(kanal.breadcrumbs, <FehlerBreadcrumb>[
        const FehlerBreadcrumb.navigation(
          FehlerBreadcrumbArt.push,
          WeltNeutraleRouten.markt,
        ),
        FehlerBreadcrumb.fehler(StateError('x')),
      ]);
      final fehlerEintrag = kanal.breadcrumbs.last;
      expect(fehlerEintrag.kategorie, FehlerBreadcrumbKategorie.error);
      expect(fehlerEintrag.art, FehlerBreadcrumbArt.fehler);
      expect(fehlerEintrag.name, 'StateError');
      // Die Meldung selbst erreicht den Kanal unverändert (Fehler + Trace) …
      expect(kanal.meldungen, hasLength(1));
      expect('${kanal.meldungen.single.fehler}', contains('Anna'));
      expect(kanal.meldungen.single.stackTrace.toString(), isNotEmpty);
      // … aber kein Breadcrumb trägt einen Text oder eine Eingabe.
      final texte = kanal.breadcrumbs.map((e) => '$e').join(' | ');
      for (final geheim in const <String>['Anna', 'Äpfel', '12 €', 'Meldung']) {
        expect(texte, isNot(contains(geheim)), reason: 'Geheim: $geheim');
      }
      expect(Sentry.isEnabled, isFalse);
    });
  });

  group('Produktiver Kanal: Abbildung in den SDK-Breadcrumb', () {
    test('navigation-Eintrag: Kategorie und Typ navigation, Name als Meldung, '
        'Art im Datenfeld – die Allow-Liste lässt ihn durch', () {
      const eintrag = FehlerBreadcrumb.navigation(
        FehlerBreadcrumbArt.push,
        WeltNeutraleRouten.schatzsuche,
      );

      final Breadcrumb crumb = sentryBreadcrumb(eintrag);

      expect(crumb.category, 'navigation');
      expect(crumb.type, 'navigation');
      expect(crumb.message, WeltNeutraleRouten.schatzsuche);
      expect(crumb.level, SentryLevel.info);
      expect(crumb.data, <String, dynamic>{'art': 'push'});
      expect(breadcrumbAllowListe(crumb, Hint()), same(crumb));
    });

    test('fehler-Eintrag: Kategorie und Typ error, nur die Fehlerart als '
        'Meldung – die Allow-Liste lässt ihn durch', () {
      final eintrag = FehlerBreadcrumb.fehler(
        const FormatException('Meldung mit Eingabe: Anna'),
      );

      final Breadcrumb crumb = sentryBreadcrumb(eintrag);

      expect(eintrag.kategorie, FehlerBreadcrumbKategorie.error);
      expect(eintrag.art, FehlerBreadcrumbArt.fehler);
      expect(crumb.category, 'error');
      expect(crumb.type, 'error');
      expect(crumb.message, 'FormatException');
      expect(crumb.level, SentryLevel.error);
      expect(crumb.data, <String, dynamic>{'art': 'fehler'});
      expect(crumb.message, isNot(contains('Anna')));
      expect(breadcrumbAllowListe(crumb, Hint()), same(crumb));
    });

    test('SentryFehlerkanal.fuegeBreadcrumbHinzu ist ohne aktives SDK '
        'wirkungslos und wirft nicht', () {
      expect(Sentry.isEnabled, isFalse);

      const SentryFehlerkanal().fuegeBreadcrumbHinzu(
        FehlerBreadcrumb.navigation(
          FehlerBreadcrumbArt.push,
          WeltNeutraleRouten.home,
        ),
      );

      expect(Sentry.isEnabled, isFalse, reason: 'kein Test startet Sentry');
    });

    test('FehlerBreadcrumb: Gleichheit über Kategorie, Art und Name', () {
      const a = FehlerBreadcrumb.navigation(FehlerBreadcrumbArt.pop, 'home');
      const b = FehlerBreadcrumb(
        kategorie: FehlerBreadcrumbKategorie.navigation,
        art: FehlerBreadcrumbArt.pop,
        name: 'home',
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect('$a', 'navigation pop home');
      expect(
        FehlerBreadcrumb.fehler(StateError('Meldung')),
        FehlerBreadcrumb.fehler(StateError('andere Meldung')),
        reason: 'gleiche Fehlerart, Meldung zählt nicht',
      );
      expect(
        FehlerBreadcrumb.fehler(StateError('x')),
        isNot(
          FehlerBreadcrumb.navigation(FehlerBreadcrumbArt.fehler, 'StateError'),
        ),
        reason: 'Kategorie unterscheidet die Einträge',
      );
    });
  });

  group('K7 in der echten App-Wurzel', () {
    void stelleTabletEin(WidgetTester tester) {
      tester.view.physicalSize = const Size(520 * 3, 915 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    /// Pumpt, bis [bedingung] zutrifft (höchstens zehnmal 200 ms).
    Future<void> pumpBis(WidgetTester tester, bool Function() bedingung) async {
      for (var i = 0; i < 10 && !bedingung(); i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.pump(const Duration(milliseconds: 200));
    }

    testWidgets('Spiel öffnen und zurück sowie das Eltern-Blatt hinterlassen '
        'Navigations-Breadcrumbs mit weltneutralen Routennamen', (
      tester,
    ) async {
      stelleTabletEin(tester);
      final kanal = verwendeAufzeichnendenFehlerkanal();
      await tester.pumpWidget(LernolinoApp());
      await tester.pump(const Duration(milliseconds: 400));
      expect(kanal.breadcrumbs, isEmpty, reason: 'Start ist kein Wechsel');

      // Schatzsuche öffnen (Karte der Home-Auswahl) …
      await tester.tap(
        find.byKey(const ValueKey<String>('home-schatzsuche')).hitTestable(),
      );
      await pumpBis(
        tester,
        () => find.byType(SchatzsucheScreen).evaluate().isNotEmpty,
      );
      expect(find.byType(SchatzsucheScreen), findsOneWidget);
      // … und über den Zurück-Knopf der Kopfleiste wieder schließen.
      await tester.tap(
        find
            .descendant(
              of: find.byType(SchatzsucheScreen),
              matching: find.byKey(const ValueKey<String>('touch-zurueck')),
            )
            .hitTestable(),
      );
      await pumpBis(
        tester,
        () => find.byType(SchatzsucheScreen).evaluate().isEmpty,
      );
      expect(find.byType(SchatzsucheScreen), findsNothing);

      // Eltern-Bereich als Sheet-Route hinter der Erwachsenen-Sperre (langer
      // Druck auf den Lautsprecher, Issue #85 AP2): erst die Sperre als
      // Dialog-Route `erwachsenensperre`, nach bestandener Aufgabe das
      // Sheet …
      await tester.longPress(
        find.byKey(const ValueKey<String>('touch-ton')).hitTestable(),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(SperreKeys.dialog), findsOneWidget);
      expect(find.byType(ElternBereichSheet), findsNothing);
      await loeseSperre(tester);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ElternBereichSheet), findsOneWidget);
      // … und mit einem Tipp neben das Sheet schließen.
      await tester.tapAt(const Offset(30, 40));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ElternBereichSheet), findsNothing);

      expect(kanal.breadcrumbs, const <FehlerBreadcrumb>[
        FehlerBreadcrumb.navigation(
          FehlerBreadcrumbArt.push,
          WeltNeutraleRouten.schatzsuche,
        ),
        FehlerBreadcrumb.navigation(
          FehlerBreadcrumbArt.pop,
          WeltNeutraleRouten.schatzsuche,
        ),
        FehlerBreadcrumb.navigation(
          FehlerBreadcrumbArt.push,
          WeltNeutraleRouten.erwachsenensperre,
        ),
        FehlerBreadcrumb.navigation(
          FehlerBreadcrumbArt.pop,
          WeltNeutraleRouten.erwachsenensperre,
        ),
        FehlerBreadcrumb.navigation(
          FehlerBreadcrumbArt.push,
          WeltNeutraleRouten.elternbereich,
        ),
        FehlerBreadcrumb.navigation(
          FehlerBreadcrumbArt.pop,
          WeltNeutraleRouten.elternbereich,
        ),
      ]);
      expect(kanal.meldungen, isEmpty);
      expect(Sentry.isEnabled, isFalse);
    });
  });
}

/// Eine Route mit weltneutralem Namen [name], die ihn als Text zeigt.
Route<void> benannteRoute(String name) => MaterialPageRoute<void>(
  settings: RouteSettings(name: name),
  builder: (_) => Text(name),
);
