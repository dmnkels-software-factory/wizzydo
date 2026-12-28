import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/sperre/sperre_aufgabe.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/sperre/sperre_logik.dart';
import 'package:material_ui/material_ui.dart';

import '../golden/golden_helfer.dart';
import '../helfer/sperre_helfer.dart';

/// Sperren-Dialog für sich (Issue #85 AP1, Entwurf Abschnitt 7): alle Keys
/// auffindbar; richtige Eingabe → Route endet mit `true`; drei falsche →
/// `false`; X → `false`; Tipp auf die Barriere → Dialog bleibt;
/// `sperre_antwort` zeigt die getippte Zahl.
void main() {
  const seed = 42;

  /// Erwartete erste Aufgabe für den Seed (dieselbe Logik wie der Dialog).
  SperreAufgabe ersteAufgabe() => SperreLogik(rng: Random(seed)).aufgabe;

  setUpAll(ladeBilderbuchSchriften);

  /// Öffnet die Sperre über einen Knopf; [ergebnis] nimmt das Ergebnis der
  /// Route auf. [theme] = App-Optik statt Standard-Theme, [groesse] = Fläche.
  Future<void> oeffne(
    WidgetTester tester, {
    required List<bool?> ergebnis,
    ThemeData? theme,
    Size groesse = const Size(800, 1280),
  }) async {
    tester.view.physicalSize = groesse;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () async {
                  ergebnis.add(
                    await zeigeErwachsenenSperre(
                      context,
                      hinweis: SperreTexte.hinweisNochmalVonVorn,
                      rng: Random(seed),
                    ),
                  );
                },
                child: const Text('öffnen'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('öffnen'));
    await tester.pumpAndSettle();
  }

  Finder taste(int z) => find.byKey(SperreKeys.ziffer(z));

  testWidgets('Alle Keys auffindbar: Dialog, Aufgabe „a × b“, Antwort „—“, '
      'Ziffern 0–9, Löschen, ausgegrautes Bestätigen, Schließen – mit Titel '
      'und Hinweis des Aufrufers', (tester) async {
    await oeffne(tester, ergebnis: <bool?>[]);

    expect(find.byKey(SperreKeys.dialog), findsOneWidget);
    expect(find.byType(ErwachsenenSperreDialog), findsOneWidget);
    expect(find.text(SperreTexte.titel), findsOneWidget);
    expect(find.text(SperreTexte.hinweisNochmalVonVorn), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);

    final aufgabe = tester.widget<Text>(find.byKey(SperreKeys.aufgabe));
    expect(aufgabe.data, ersteAufgabe().text);
    expect(aufgabe.data, matches(RegExp(r'^\d{2} \u00D7 \d{2}$')));

    expect(sperreAntwort(tester), SperreLogik.platzhalter);
    expect(find.byKey(SperreKeys.zurueck), findsOneWidget);
    expect(find.byKey(SperreKeys.schliessen), findsOneWidget);
    for (var z = 0; z <= 9; z++) {
      expect(taste(z), findsOneWidget, reason: 'Ziffer $z fehlt');
    }
    expect(find.text('1'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);

    final bestatigen = tester.widget<FilledButton>(
      find.byKey(SperreKeys.bestatigen),
    );
    expect(bestatigen.onPressed, isNull, reason: 'ohne Eingabe ausgegraut');
    expect(find.text(SperreTexte.bestatigen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Richtige Eingabe → Dialog schließt, Route endet mit true',
      (tester) async {
    final ergebnis = <bool?>[];
    await oeffne(tester, ergebnis: ergebnis);

    await tippeSperreZahl(tester, ersteAufgabe().produkt);
    expect(sperreAntwort(tester), '${ersteAufgabe().produkt}');
    await tester.tap(find.byKey(SperreKeys.bestatigen));
    await tester.pumpAndSettle();

    expect(find.byKey(SperreKeys.dialog), findsNothing);
    expect(ergebnis, <bool?>[true]);
    // Der Bildschirm dahinter ist unverändert.
    expect(find.text('öffnen'), findsOneWidget);
  });

  testWidgets('Falsche Antwort: Feedback „noch 2 Versuche“/„noch 1 Versuch“, '
      'neue Aufgabe, leere Eingabe; dritte falsche → Dialog schließt mit '
      'false', (tester) async {
    final ergebnis = <bool?>[];
    await oeffne(tester, ergebnis: ergebnis);
    final aufgabe1 = liesSperreAufgabe(tester);

    // Erste falsche Antwort.
    await tippeSperreZahl(tester, aufgabe1.produkt + 1);
    await tester.tap(find.byKey(SperreKeys.bestatigen));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(SperreKeys.dialog), findsOneWidget);
    expect(find.text(SperreTexte.feedback(2)), findsOneWidget);
    expect(find.text(SperreTexte.hinweisNochmalVonVorn), findsNothing);
    final aufgabe2 = liesSperreAufgabe(tester);
    expect(aufgabe2.produkt, isNot(aufgabe1.produkt));
    expect(sperreAntwort(tester), SperreLogik.platzhalter);
    expect(
      tester.widget<FilledButton>(find.byKey(SperreKeys.bestatigen)).onPressed,
      isNull,
    );

    // Zweite falsche Antwort.
    await tippeFalscheSperreAntwort(tester);
    expect(find.byKey(SperreKeys.dialog), findsOneWidget);
    expect(find.text(SperreTexte.feedback(1)), findsOneWidget);
    expect(liesSperreAufgabe(tester).produkt, isNot(aufgabe2.produkt));

    // Dritte falsche Antwort: Schluss ohne Aktion.
    final aufgabe3 = liesSperreAufgabe(tester);
    await tippeSperreZahl(tester, aufgabe3.produkt + 1);
    await tester.tap(find.byKey(SperreKeys.bestatigen));
    await tester.pumpAndSettle();
    expect(find.byKey(SperreKeys.dialog), findsNothing);
    expect(ergebnis, <bool?>[false]);
  });

  testWidgets('Falsche Antwort: 250 ms Schütteln mit alter Aufgabe und '
      'alter Antwort, danach neue Aufgabe und „—“', (tester) async {
    await oeffne(tester, ergebnis: <bool?>[]);
    final aufgabe = liesSperreAufgabe(tester);
    await tippeSperreZahl(tester, aufgabe.produkt + 1);
    final falsche = sperreAntwort(tester);
    await tester.tap(find.byKey(SperreKeys.bestatigen));
    await tester.pump();

    // Während des Schüttelns (250 ms): alte Aufgabe, alte Antwort, Feedback.
    await tester.pump(const Duration(milliseconds: 100));
    expect(liesSperreAufgabe(tester).produkt, aufgabe.produkt);
    expect(sperreAntwort(tester), falsche);
    expect(find.text(SperreTexte.feedback(2)), findsOneWidget);

    // Danach (insgesamt 300 ms > 250 ms): neue Aufgabe, leere Eingabe,
    // Feedback bleibt.
    await tester.pump(const Duration(milliseconds: 200));
    expect(liesSperreAufgabe(tester).produkt, isNot(aufgabe.produkt));
    expect(sperreAntwort(tester), SperreLogik.platzhalter);
    expect(find.text(SperreTexte.feedback(2)), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(SperreKeys.dialog), findsOneWidget);
  });

  testWidgets('Schließen (X) → Dialog schließt mit false, nichts passiert',
      (tester) async {
    final ergebnis = <bool?>[];
    await oeffne(tester, ergebnis: ergebnis);
    await tippeSperreZahl(tester, 12);

    await tester.tap(find.byKey(SperreKeys.schliessen));
    await tester.pumpAndSettle();

    expect(find.byKey(SperreKeys.dialog), findsNothing);
    expect(ergebnis, <bool?>[false]);
    expect(find.text('öffnen'), findsOneWidget);
  });

  testWidgets('Android-Zurück-Taste bricht ab: Dialog schließt mit false',
      (tester) async {
    final ergebnis = <bool?>[];
    await oeffne(tester, ergebnis: ergebnis);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byKey(SperreKeys.dialog), findsNothing);
    expect(ergebnis, <bool?>[false]);
  });

  testWidgets('Tipp auf die Barriere: Dialog bleibt (nicht abweisbar)',
      (tester) async {
    await oeffne(tester, ergebnis: <bool?>[]);

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(find.byKey(SperreKeys.dialog), findsOneWidget);
    expect(find.byType(ErwachsenenSperreDialog), findsOneWidget);
  });

  testWidgets('Eingabe: getippte Zahl wird angezeigt, vierte Ziffer und '
      'führende Null ignoriert, Löschen entfernt die letzte Ziffer und gibt '
      'Bestätigen wieder frei', (tester) async {
    await oeffne(tester, ergebnis: <bool?>[]);

    await tester.tap(taste(0));
    await tester.pump();
    expect(sperreAntwort(tester), SperreLogik.platzhalter);
    for (final z in <int>[2, 1, 0, 7]) {
      await tester.tap(taste(z));
      await tester.pump();
    }
    expect(sperreAntwort(tester), '210');
    expect(
      tester.widget<FilledButton>(find.byKey(SperreKeys.bestatigen)).onPressed,
      isNotNull,
    );

    await tester.tap(find.byKey(SperreKeys.zurueck));
    await tester.pump();
    expect(sperreAntwort(tester), '21');
    await tester.tap(find.byKey(SperreKeys.zurueck));
    await tester.tap(find.byKey(SperreKeys.zurueck));
    await tester.pump();
    expect(sperreAntwort(tester), SperreLogik.platzhalter);
    expect(
      tester.widget<FilledButton>(find.byKey(SperreKeys.bestatigen)).onPressed,
      isNull,
    );
    // Ohne Eingabe ist „Bestätigen“ wirkungslos: kein Fehlversuch.
    await tester.tap(find.byKey(SperreKeys.bestatigen), warnIfMissed: false);
    await tester.pump();
    expect(find.text(SperreTexte.feedback(2)), findsNothing);
    expect(find.text(SperreTexte.hinweisNochmalVonVorn), findsOneWidget);
  });

  testWidgets('Ohne Animationen (System-Einstellung) steht die neue Aufgabe '
      'sofort nach einer falschen Antwort', (tester) async {
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    await oeffne(tester, ergebnis: <bool?>[]);
    final aufgabe = liesSperreAufgabe(tester);
    await tippeSperreZahl(tester, aufgabe.produkt + 1);
    await tester.tap(find.byKey(SperreKeys.bestatigen));
    await tester.pump();

    expect(liesSperreAufgabe(tester).produkt, isNot(aufgabe.produkt));
    expect(sperreAntwort(tester), SperreLogik.platzhalter);
    expect(find.text(SperreTexte.feedback(2)), findsOneWidget);
  });

  testWidgets('Sperre wird nicht gespeichert: Nach Schließen beginnt ein '
      'neuer Durchlauf mit leerer Eingabe und ohne Feedback', (tester) async {
    final ergebnis = <bool?>[];
    await oeffne(tester, ergebnis: ergebnis);
    await tippeFalscheSperreAntwort(tester);
    expect(find.text(SperreTexte.feedback(2)), findsOneWidget);
    await tester.tap(find.byKey(SperreKeys.schliessen));
    await tester.pumpAndSettle();

    await tester.tap(find.text('öffnen'));
    await tester.pumpAndSettle();
    expect(find.byKey(SperreKeys.dialog), findsOneWidget);
    expect(sperreAntwort(tester), SperreLogik.platzhalter);
    expect(find.text(SperreTexte.feedback(2)), findsNothing);
    expect(find.text(SperreTexte.hinweisNochmalVonVorn), findsOneWidget);
  });

  testWidgets('Maße im Hochformat (800×1280): Dialog ≤ 400 breit, Schließen '
      'und Löschen 48 × 48, Ziffern 72 hoch, Bestätigen 56 hoch, nichts zu '
      'scrollen', (tester) async {
    await oeffne(tester, ergebnis: <bool?>[]);
    // Die Fläche des Dialogs ist sein Material (der Dialog-Container füllt
    // mit seinem Außenabstand den ganzen Bildschirm).
    final dialog = tester.getRect(
      find
          .descendant(
            of: find.byKey(SperreKeys.dialog),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(dialog.width, lessThanOrEqualTo(BilderbuchMasse.sperreBreite));
    for (final key in <Key>[SperreKeys.schliessen, SperreKeys.zurueck]) {
      final r = tester.getRect(find.byKey(key));
      expect(r.width, greaterThanOrEqualTo(BilderbuchMasse.sperreIkonKnopf));
      expect(r.height, greaterThanOrEqualTo(BilderbuchMasse.sperreIkonKnopf));
    }
    for (var z = 0; z <= 9; z++) {
      expect(
        tester.getRect(taste(z)).height,
        greaterThanOrEqualTo(BilderbuchMasse.sperreZifferHoehe),
      );
    }
    expect(
      tester.getRect(find.byKey(SperreKeys.bestatigen)).height,
      greaterThanOrEqualTo(BilderbuchMasse.sperreKnopfHoehe),
    );
    // Alles liegt im sichtbaren Dialog.
    expect(
      tester.getRect(find.byKey(SperreKeys.bestatigen)).bottom,
      lessThanOrEqualTo(dialog.bottom),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Querformat (960×600) mit App-Theme: scrollbar statt Überlauf, '
      'Bestätigen erreichbar', (tester) async {
    await oeffne(
      tester,
      ergebnis: <bool?>[],
      theme: AppTheme.bilderbuch,
      groesse: const Size(960, 600),
    );
    expect(find.byKey(SperreKeys.dialog), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Der Knopf liegt im scrollbaren Inhalt und lässt sich hinscrollen.
    await tester.ensureVisible(find.byKey(SperreKeys.bestatigen));
    await tester.pumpAndSettle();
    final knopf = tester.getRect(find.byKey(SperreKeys.bestatigen));
    // Die Fläche des Dialogs ist sein Material (der Dialog-Container füllt
    // mit seinem Außenabstand den ganzen Bildschirm).
    final dialog = tester.getRect(
      find
          .descendant(
            of: find.byKey(SperreKeys.dialog),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(knopf.bottom, lessThanOrEqualTo(dialog.bottom + 0.5));
    expect(
      tester.widget<FilledButton>(find.byKey(SperreKeys.bestatigen)).onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });
}
