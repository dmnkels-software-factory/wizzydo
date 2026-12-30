import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/round_end/round_end_view_data.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/widgets/badge.dart';
import 'package:lernolino/ui/widgets/karte.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';

import '../golden/golden_helfer.dart' hide assetVon;
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP2 (Issue #89 – „Neuer-Sticker-Hinweis ab Runde 5 nur bei
/// echtem Fund“).
///
/// Geprüfte Akzeptanzkriterien des Arbeitspakets:
///
/// A2.1 „Ab der 5. Markt-Runde erscheint „Neuer Sticker“ auf dem
///      Zwischen-Runden-Bildschirm genau dann, wenn in der Runde tatsächlich
///      ein neuer Sticker freigeschaltet wurde.“
/// A2.2 „Ab der 5. Schatz-Runde erscheint „Neuer Sticker“ genauso nur bei
///      tatsächlich neu freigeschaltetem Sticker.“
///
/// Gespielt wie ein Kind: App öffnen (echte Wurzel, Welt gewählt, Fortschritt
/// „vier Runden gespielt“ – alle vier Motive im Album, die Welt-Slots 9–12
/// bzw. 5–8 frei, wie die App sie selbst nach den Runden gespeichert hätte),
/// im Stickerbuch nachsehen, Spiel öffnen, die 5. Runde zu Ende spielen, das
/// Rundenende lesen → „Nochmal“ → 6. Runde zu Ende → „Fertig“ → Home und
/// Stickerbuch nachsehen. Erwartet: Das Rundenende der 5. und 6. Runde zeigt
/// weiter Sterne, XP (und Münzen), aber weder den Hinweis „Neuer Sticker“
/// noch einen Motiv-Namen noch ein Sticker-Bild – und das Buch bleibt
/// unverändert. Der Gegenbeweis „genau dann“: Startet das Kind mit drei
/// Runden, zeigt das Rundenende der 4. Runde den Hinweis mit dem vierten
/// Motiv der Welt (seit Issue #4 dessen Motiv-Name, z. B. „Schloss“/„Kran“
/// in Prinzessinnen/Fahrzeuge – vorher der Spiel-Katalog-Name
/// „Bonbon-Blume“/„Zauberschlüssel“), und nach „Nochmal“ die 5. Runde
/// keinen mehr – derselbe Spielsitz, derselbe Weg.
///
/// Fehlerfall vorher: Ab der 5. Runde schalten Markt und Schatzsuche nichts
/// mehr frei (der Zähler steht bei 4 von 4), das Rundenende zeigte aber
/// weiter die Karte „Neuer Sticker“ mit dem längst bekannten vierten Motiv.
///
/// A2.3 („Regressionstest nachgestellt und grün“) hat die Prüfart
/// `schritt:flutter test`; der Regressionstest der Entwicklung liegt in
/// `test/ui/runden_ende_neuer_sticker_test.dart`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const geraete = <(String, Size)>[
    ('600x960', Size(600, 960)),
    ('800x1280', Size(800, 1280)),
  ];
  const gross = '800x1280';
  const grossSize = Size(800, 1280);

  /// Die 15 Motive je Welt in Slot-Reihenfolge 0–14 (Issue #38, Spezifikation
  /// AP2/AP3) – erwartet am Bildschirm, nicht aus dem Katalog gelesen.
  /// Schatz-Sticker 1–4 = Slot 5–8, Markt-Sticker 1–4 = Slot 9–12.
  const slotAssets = <StickerWelt, List<String>>{
    StickerWelt.prinzessinnen: <String>[
      'assets/ui/sticker_prinzessin.png', // 0
      'assets/ui/sticker_kutsche.png', // 1
      'assets/ui/sticker_schuh.png', // 2
      'assets/ui/sticker_spiegel.png', // 3
      'assets/ui/sticker_fee.png', // 4
      'assets/ui/sticker_frosch.png', // 5 – Schatz-Sticker 1
      'assets/ui/sticker_diadem.png', // 6 – Schatz-Sticker 2
      'assets/ui/sticker_schmuckkasten.png', // 7 – Schatz-Sticker 3
      'assets/ui/sticker_schwan.png', // 8 – Schatz-Sticker 4 „Schwan“
      'assets/ui/sticker_teeparty.png', // 9 – Markt-Sticker 1
      'assets/ui/sticker_einhorn.png', // 10 – Markt-Sticker 2
      'assets/ui/sticker_krone.png', // 11 – Markt-Sticker 3
      'assets/ui/sticker_schloss.png', // 12 – Markt-Sticker 4 „Schloss“
      'assets/ui/sticker_zauberstab.png', // 13
      'assets/ui/sticker_herz.png', // 14
    ],
    StickerWelt.fahrzeuge: <String>[
      'assets/ui/sticker_polizei.png', // 0
      'assets/ui/sticker_krankenwagen.png', // 1
      'assets/ui/sticker_traktor.png', // 2
      'assets/ui/sticker_muellauto.png', // 3
      'assets/ui/sticker_flugzeug.png', // 4
      'assets/ui/sticker_hubschrauber.png', // 5 – Schatz-Sticker 1
      'assets/ui/sticker_schiff.png', // 6 – Schatz-Sticker 2
      'assets/ui/sticker_motorrad.png', // 7 – Schatz-Sticker 3
      'assets/ui/sticker_kran.png', // 8 – Schatz-Sticker 4 „Kran“
      'assets/ui/sticker_lastwagen.png', // 9 – Markt-Sticker 1
      'assets/ui/sticker_bagger.png', // 10 – Markt-Sticker 2
      'assets/ui/sticker_feuerwehr.png', // 11 – Markt-Sticker 3
      'assets/ui/sticker_rennauto.png', // 12 – Markt-Sticker 4 „Rennauto“
      'assets/ui/sticker_zug.png', // 13
      'assets/ui/sticker_rakete.png', // 14
    ],
  };

  /// Die vier Namen des alten Spiel-Katalogs je Spiel (Katalog N10-4/N11-4)
  /// – vor Issue #4 standen sie am Rundenende; keiner darf dort ab der 5.
  /// Runde noch auftauchen.
  const marktNamen = <String>[
    'Glücks-Apfel',
    'Karotten-Bund',
    'Gold-Käse',
    'Bonbon-Blume',
  ];
  const schatzNamen = <String>[
    'Funkel-Juwel',
    'Sternen-Krone',
    'Schatzkarte',
    'Zauberschlüssel',
  ];

  /// Die vier Motiv-Namen je Spiel und Welt (Issue #4: Schatz-Sticker 1–4 =
  /// Slot 5–8, Markt-Sticker 1–4 = Slot 9–12 der Welt) – seit Issue #4 stehen
  /// sie am Rundenende der 4. Runde, und ab der 5. Runde darf keiner davon
  /// mehr auftauchen.
  const motivNamen = <StickerWelt, Map<RundenEndeStickerArt, List<String>>>{
    StickerWelt.prinzessinnen: <RundenEndeStickerArt, List<String>>{
      RundenEndeStickerArt.schatz: <String>[
        'Froschkönig',
        'Diadem',
        'Schmuckkästchen',
        'Schwan',
      ],
      RundenEndeStickerArt.markt: <String>[
        'Teeparty',
        'Einhorn',
        'Krone',
        'Schloss',
      ],
    },
    StickerWelt.fahrzeuge: <RundenEndeStickerArt, List<String>>{
      RundenEndeStickerArt.schatz: <String>[
        'Hubschrauber',
        'Schiff',
        'Motorrad',
        'Kran',
      ],
      RundenEndeStickerArt.markt: <String>[
        'Lastwagen',
        'Bagger',
        'Feuerwehrauto',
        'Rennauto',
      ],
    },
  };

  /// Alle Namen, die am Rundenende des Spiels [art] in [welt] je stehen
  /// könnten – die alten Katalog-Namen und die Motiv-Namen der Welt.
  List<String> alleNamen(StickerWelt welt, RundenEndeStickerArt art) =>
      <String>[
        ...switch (art) {
          RundenEndeStickerArt.schatz => schatzNamen,
          RundenEndeStickerArt.markt => marktNamen,
          RundenEndeStickerArt.urkunde => const <String>[],
        },
        ...motivNamen[welt]![art]!,
      ];

  String motivName(String asset) =>
      asset.split('/').last.replaceFirst(RegExp(r'^sticker_|\.png$'), '');

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße, mit
  /// gewählter Welt [welt] und dem Fortschritt [stand]; der Home-Screen ist
  /// sichtbar.
  Future<ProgressController> starteApp(
    WidgetTester tester, {
    required Size groesse,
    required StickerWelt welt,
    required ProgressState stand,
  }) async {
    stelleGroesseEin(tester, groesse);
    final controller = ProgressController(initialState: stand);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      LernolinoApp(
        progressController: controller,
        stickerWeltStore: InMemoryStickerWeltStore(initial: welt),
        schatzSeed: spielSeed,
        marktSeed: spielSeed,
        duellSeed: spielSeed,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    expect(
      find.byType(WeltwahlScreen),
      findsNothing,
      reason: 'Die Welt ist bereits gewählt – kein Auswahlbildschirm.',
    );
    await dekodiereBilder(tester);
    return controller;
  }

  /// Öffnet das Stickerbuch über die untere Navigation und liest alle 15
  /// Slots wie ein Kind: freigeschaltete Slots zeigen ihr Motiv, alle
  /// übrigen das Schloss; der Fortschritt steht in der Kopfzeile. Danach ist
  /// das Stickerbuch noch offen.
  Future<void> pruefeStickerbuch(
    WidgetTester tester, {
    required String wo,
    required Set<int> frei,
    required List<String> assets,
  }) async {
    expect(
      find.byKey(navBuch).hitTestable(),
      findsOneWidget,
      reason: '$wo: Reiter „Stickerbuch“ der unteren Navigation',
    );
    await tester.tap(find.byKey(navBuch).hitTestable());
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.byType(StickerbuchScreen).hitTestable(),
      findsOneWidget,
      reason: '$wo: Das Stickerbuch ist offen',
    );
    expect(
      find.byKey(StickerbuchKeys.raster),
      findsOneWidget,
      reason: '$wo: Sticker-Raster',
    );
    await dekodiereBilder(tester);
    expect(
      tester
          .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
          .properties
          .label,
      '${frei.length} von 15 Stickern',
      reason: '$wo: Fortschritt in der Kopfzeile des Stickerbuchs',
    );
    for (var i = 0; i < 15; i++) {
      final slot = find.byKey(StickerbuchKeys.slot(i));
      expect(slot, findsOneWidget, reason: '$wo: Slot $i steht im Raster');
      final bild = find.descendant(of: slot, matching: find.byType(Image));
      final schloss = find.descendant(
        of: slot,
        matching: find.byIcon(Icons.lock_rounded),
      );
      if (frei.contains(i)) {
        expect(bild, findsOneWidget, reason: '$wo: Slot $i ist freigeschaltet');
        expect(
          assetVon(tester.widget<Image>(bild)),
          assets[i],
          reason:
              '$wo: Slot $i zeigt Motiv ${i + 1} '
              '(„${motivName(assets[i])}“) wie im Katalog',
        );
        expect(schloss, findsNothing, reason: '$wo: Slot $i ohne Schloss');
      } else {
        expect(
          schloss,
          findsOneWidget,
          reason: '$wo: Slot $i ist noch gesperrt',
        );
        expect(bild, findsNothing, reason: '$wo: Slot $i zeigt kein Motiv');
      }
    }
  }

  // ---- Rundenende lesen ------------------------------------------------------

  Finder rundenEnde() => find.byType(RundenEndeScreen);
  Finder imRundenEnde(Finder matching) =>
      find.descendant(of: rundenEnde(), matching: matching);

  /// Sticker-Bilder (assets/ui/sticker_*.png) im Rundenende.
  Finder stickerBilderImRundenEnde() => imRundenEnde(
    find.byWidgetPredicate(
      (w) => w is Image && assetVon(w).startsWith('assets/ui/sticker_'),
    ),
  );

  /// „+N“ der Badge unter [schluessel] („+6 XP“, „+5“).
  int badgeZahl(WidgetTester tester, String schluessel) => int.parse(
    RegExp(r'^\+(\d+)')
        .firstMatch(
          tester.widget<Text>(find.byKey(ValueKey<String>(schluessel))).data!,
        )!
        .group(1)!,
  );

  /// Liest das Rundenende wie ein Kind und prüft den Aufbau: Titel, Sterne,
  /// XP-Badge (und Münz-Badge), Knöpfe – und dass die Karte ohne Sticker-Karte
  /// keine Lücke lässt (die Badges schließen den Karten-Inhalt ab, 44 über
  /// dem Kartenrand; die Knöpfe stehen wie im Entwurf 50 über dem Rand).
  void pruefeRundenEndeGrundgeruest(
    WidgetTester tester, {
    required Size groesse,
    required String id,
    required String wo,
    required bool mitMuenzen,
    required bool mitStickerKarte,
  }) {
    final skala = BilderbuchSkala.fuer(groesse);
    expect(
      rundenEnde().hitTestable(),
      findsOneWidget,
      reason: '$wo: Das Rundenende ist sichtbar',
    );
    expect(find.text('Runde geschafft!'), findsOneWidget, reason: '$wo: Titel');
    expect(imRundenEnde(find.text('Nochmal')), findsOneWidget);
    expect(imRundenEnde(find.text('Fertig')), findsOneWidget);
    expect(
      tester.takeException(),
      isNull,
      reason: '$wo: kein Überlauf, kein Renderfehler',
    );

    // Sterne als Grafiken (drei, gefüllt oder leer).
    final sterne = imRundenEnde(bildMitAsset(BilderbuchAssets.stern));
    final leere = imRundenEnde(bildMitAsset(BilderbuchAssets.sternLeer));
    expect(
      sterne.evaluate().length + leere.evaluate().length,
      3,
      reason: '$wo: drei Sterne im Rundenende',
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^[1-3] von 3 Sternen$')),
      findsOneWidget,
      reason: '$wo: Die Sternen-Reihe meldet die Sterne',
    );

    // Badges: XP (und am Markt Münzen) – die Zeile ist der letzte Block der
    // Karte: 44 (skaliert) zwischen Badge-Unterkante und Kartenrand. Bliebe
    // hier der Platz der Sticker-Karte frei, stünde die Lücke dort.
    final xp = find.byKey(ValueKey<String>('$id-xp'));
    final muenzen = find.byKey(ValueKey<String>('$id-muenzen'));
    expect(xp, findsOneWidget, reason: '$wo: XP-Badge „+N XP“ bleibt');
    expect(
      tester.widget<Text>(xp).data,
      matches(RegExp(r'^\+[1-9]\d* XP$')),
      reason: '$wo: XP-Badge zeigt die XP der Runde',
    );
    if (mitMuenzen) {
      expect(muenzen, findsOneWidget, reason: '$wo: Münz-Badge „+N“ bleibt');
      expect(
        tester.widget<Text>(muenzen).data,
        matches(RegExp(r'^\+[1-9]\d*$')),
        reason: '$wo: Münz-Badge zeigt den Bonus der Runde',
      );
    } else {
      expect(muenzen, findsNothing, reason: '$wo: Schatzsuche ohne Münz-Badge');
    }
    final letzteBadge = find
        .ancestor(
          of: mitMuenzen ? muenzen : xp,
          matching: find.byType(BilderbuchBadge),
        )
        .first;
    final karte = imRundenEnde(find.byType(BilderbuchKarte));
    expect(karte, findsOneWidget, reason: '$wo: weiße Karte des Rundenendes');
    final karteRect = tester.getRect(karte);
    final badgeRect = tester.getRect(letzteBadge);
    if (!mitStickerKarte) {
      // Ohne Sticker-Karte sind die Badges der letzte Block: 44 (skaliert)
      // zwischen Badge-Unterkante und Kartenrand. Bliebe der Platz der
      // Sticker-Karte frei, stünde die Lücke dort.
      expect(
        karteRect.bottom - badgeRect.bottom,
        closeTo(BilderbuchMasse.rundenEndePaddingUnten * skala, 1.5),
        reason:
            '$wo: Die Badges schließen den Karten-Inhalt ab (Innenabstand 44) – '
            'ohne Sticker-Karte bleibt keine Lücke',
      );
    } else {
      // Mit Sticker-Karte: Das Sticker-Bild steht unter den Badges und
      // innerhalb der Karte (die Sticker-Karte schließt den Inhalt ab).
      final bild = imRundenEnde(
        find.byWidgetPredicate(
          (w) => w is Image && assetVon(w).startsWith('assets/ui/sticker_'),
        ),
      );
      expect(
        bild,
        findsOneWidget,
        reason: '$wo: Sticker-Bild der Sticker-Karte',
      );
      final bildRect = tester.getRect(bild);
      expect(
        bildRect.top,
        greaterThan(badgeRect.bottom),
        reason: '$wo: Die Sticker-Karte steht unter den Badges',
      );
      expect(
        bildRect.bottom,
        lessThan(karteRect.bottom),
        reason: '$wo: Die Sticker-Karte liegt innerhalb der Karte',
      );
    }

    // Knöpfe „Nochmal“/„Fertig“ wie im Entwurf 09: 50 über dem unteren Rand,
    // mindestens 72 hoch, unter der Karte.
    final nochmal = find.byKey(ValueKey<String>('$id-nochmal'));
    final fertig = find.byKey(ValueKey<String>('$id-fertig'));
    expect(nochmal.hitTestable(), findsOneWidget, reason: '$wo: „Nochmal“');
    expect(fertig.hitTestable(), findsOneWidget, reason: '$wo: „Fertig“');
    final nochmalRect = tester.getRect(nochmal);
    final fertigRect = tester.getRect(fertig);
    expect(
      fertigRect.bottom,
      closeTo(groesse.height - BilderbuchMasse.rundenEndeKnopfUnten * skala, 1),
      reason: '$wo: „Fertig“ 50 über dem unteren Rand',
    );
    expect(
      nochmalRect.bottom,
      closeTo(fertigRect.bottom, 1),
      reason: '$wo: Beide Knöpfe in einer Reihe',
    );
    expect(
      nochmalRect.height,
      greaterThanOrEqualTo(72),
      reason: '$wo: „Nochmal“ mindestens 72 dp hoch',
    );
    expect(
      fertigRect.height,
      greaterThanOrEqualTo(72),
      reason: '$wo: „Fertig“ mindestens 72 dp hoch',
    );
    expect(
      karteRect.bottom,
      lessThanOrEqualTo(nochmalRect.top + 1),
      reason: '$wo: Die Karte überlappt die Knöpfe nicht',
    );
  }

  /// Das Rundenende ab der 5. Runde: kein Hinweis „Neuer Sticker“, kein
  /// Motiv-Name, kein Sticker-Bild – der Rest der Belohnung steht.
  void pruefeRundenEndeOhneHinweis(
    WidgetTester tester, {
    required Size groesse,
    required String id,
    required String wo,
    required List<String> namen,
    required bool mitMuenzen,
  }) {
    pruefeRundenEndeGrundgeruest(
      tester,
      groesse: groesse,
      id: id,
      wo: wo,
      mitMuenzen: mitMuenzen,
      mitStickerKarte: false,
    );
    expect(
      imRundenEnde(find.text('Neuer Sticker')),
      findsNothing,
      reason:
          '$wo: Ab der 5. Runde wird kein Sticker freigeschaltet – der Hinweis '
          '„Neuer Sticker“ darf nicht erscheinen (Fehlerfall vorher)',
    );
    expect(
      find.text('Neuer Sticker'),
      findsNothing,
      reason: '$wo: Nirgends auf dem Bildschirm steht „Neuer Sticker“',
    );
    expect(
      find.byKey(ValueKey<String>('$id-sticker-name')),
      findsNothing,
      reason: '$wo: Kein Sticker-Name unter dem Key der Abnahme',
    );
    for (final name in namen) {
      expect(
        find.text(name),
        findsNothing,
        reason: '$wo: Das Motiv „$name“ ist längst im Album – keine Anzeige',
      );
    }
    expect(
      stickerBilderImRundenEnde(),
      findsNothing,
      reason: '$wo: Kein Sticker-Bild im Rundenende',
    );
    expect(
      imRundenEnde(find.textContaining('Sticker')),
      findsNothing,
      reason: '$wo: Kein Text über einen Sticker im Rundenende',
    );
  }

  /// Das Rundenende der 4. Runde (letztes Motiv): Hinweis „Neuer Sticker“
  /// mit dem Namen [name] und dem Sticker-Bild [asset] der Welt.
  void pruefeRundenEndeMitHinweis(
    WidgetTester tester, {
    required Size groesse,
    required String id,
    required String wo,
    required String name,
    required String asset,
    required bool mitMuenzen,
  }) {
    pruefeRundenEndeGrundgeruest(
      tester,
      groesse: groesse,
      id: id,
      wo: wo,
      mitMuenzen: mitMuenzen,
      mitStickerKarte: true,
    );
    expect(
      imRundenEnde(find.text('Neuer Sticker')),
      findsOneWidget,
      reason: '$wo: Die 4. Runde schaltet ein Motiv frei – der Hinweis bleibt',
    );
    expect(
      tester
          .widget<Text>(find.byKey(ValueKey<String>('$id-sticker-name')))
          .data,
      name,
      reason: '$wo: Der Name des neuen Motivs steht in der Sticker-Karte',
    );
    expect(
      imRundenEnde(bildMitAsset(asset)),
      findsOneWidget,
      reason:
          '$wo: Die Sticker-Karte zeigt den Sticker „${motivName(asset)}“, '
          'der neu im Buch landet',
    );
  }

  // ---- Spiel-Abläufe: „Nochmal“ ---------------------------------------------

  /// „Nochmal“ im Markt-Rundenende: frische Runde, Rundenende weg.
  Future<void> marktNochmal(WidgetTester tester) async {
    final knopf = find.byKey(const ValueKey<String>('markt-nochmal'));
    expect(knopf.hitTestable(), findsOneWidget, reason: '„Nochmal“ im Markt');
    await tester.tap(knopf.hitTestable());
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 400));
      if (markt().evaluate().length == 1 &&
          marktSpruch().evaluate().isNotEmpty) {
        break;
      }
    }
    expect(
      markt(),
      findsOneWidget,
      reason: 'Nach „Nochmal“ läuft genau eine Markt-Runde',
    );
    expect(marktSpruch(), findsOneWidget, reason: 'Der nächste Auftrag steht');
    expect(marktRundenEnde(), findsNothing, reason: 'Das Rundenende ist weg');
  }

  /// „Nochmal“ im Schatzsuche-Rundenende: frische Runde mit geladener Welt
  /// (die Antwort-Kristalle greifbar), Rundenende weg.
  Future<void> schatzNochmal(WidgetTester tester) async {
    final knopf = find.byKey(const ValueKey<String>('schatz-nochmal'));
    expect(
      knopf.hitTestable(),
      findsOneWidget,
      reason: '„Nochmal“ in der Schatzsuche',
    );
    await tester.tap(knopf.hitTestable());
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 400));
      if (schatz().evaluate().length == 1 &&
          zauberspruch().evaluate().isNotEmpty) {
        break;
      }
    }
    expect(
      schatz(),
      findsOneWidget,
      reason: 'Nach „Nochmal“ läuft genau eine Runde',
    );
    expect(zauberspruch(), findsOneWidget, reason: 'Die nächste Aufgabe steht');
    expect(schatzRundenEnde(), findsNothing, reason: 'Das Rundenende ist weg');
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
      reason: 'Die Antwort-Kristalle der neuen Runde sind greifbar.',
    );
  }

  // ---- A2.1: Mathe-Markt -----------------------------------------------------

  for (final welt in StickerWelt.values) {
    final assets = slotAssets[welt]!;

    for (final (name, groesse) in geraete) {
      testWidgets(
        'A2.1 ${welt.titel} $name: Kind mit 4/4 Markt-Stickern spielt die 5. '
        'Runde → Rundenende ohne „Neuer Sticker“ (Sterne, XP, Münzen bleiben) → '
        '„Nochmal“ → 6. Runde ebenfalls ohne Hinweis → „Fertig“ → Home 4/4 '
        'mit XP und Münzen → Stickerbuch unverändert 4 von 15 (echte App)',
        (tester) async {
          // Vier Markt-Runden gespielt: alle vier Waren-Motive frei (Welt-
          // Slots 9–12), sonst nichts.
          const stand = ProgressState(
            marktSticker: 4,
            weltStickerSlots: <int>[9, 10, 11, 12],
          );
          await starteApp(tester, groesse: groesse, welt: welt, stand: stand);
          final anzeige = FortschrittsAnzeige.vonStand(stand);
          erwarteKopfleiste(
            tester,
            wo: 'Home vor der 5. Runde',
            stufe: anzeige.stufe,
            sterne: anzeige.sterne,
            muenzen: anzeige.muenzen,
          );
          erwarteHomeKarten(
            tester,
            wo: 'Home vor der 5. Runde',
            puzzle: 0,
            schaetze: 0,
            markt: 4,
            urkunden: 0,
          );
          await pruefeStickerbuch(
            tester,
            wo: 'Stickerbuch vor der 5. Runde',
            frei: const <int>{9, 10, 11, 12},
            assets: assets,
          );
          await zurueckZumHome(tester);

          // 5. Runde: Karte „Mathe-Markt“ antippen, Aufträge wie ein Kind
          // lösen, Rundenende lesen.
          await oeffneMarkt(tester);
          expect(
            marktRundenEnde(),
            findsNothing,
            reason: 'Vor der Runde kein Ende',
          );
          final (xp5, muenzen5) = await spieleMarktrundeBisEnde(tester);
          await rundenEndeZurRuhe(tester);
          pruefeRundenEndeOhneHinweis(
            tester,
            groesse: groesse,
            id: 'markt',
            wo: '${welt.titel} $name – Rundenende der 5. Markt-Runde',
            namen: alleNamen(welt, RundenEndeStickerArt.markt),
            mitMuenzen: true,
          );
          expect(
            badgeZahl(tester, 'markt-xp'),
            xp5,
            reason: 'Das Rundenende zeigt die XP der Runde',
          );
          expect(
            badgeZahl(tester, 'markt-muenzen'),
            muenzen5,
            reason: 'Das Rundenende zeigt den Münz-Bonus der Runde',
          );
          if ((welt == StickerWelt.prinzessinnen && name == gross) ||
              (welt == StickerWelt.fahrzeuge && name == '600x960')) {
            await bildschirmfoto(
              tester,
              'ap89-ap2-markt-runde5-ohne-hinweis-${welt.schluessel}-$name',
            );
          }

          // „Nochmal“: 6. Runde – genauso wenig ein neuer Sticker.
          await marktNochmal(tester);
          final (xp6, muenzen6) = await spieleMarktrundeBisEnde(tester);
          await rundenEndeZurRuhe(tester);
          pruefeRundenEndeOhneHinweis(
            tester,
            groesse: groesse,
            id: 'markt',
            wo: '${welt.titel} $name – Rundenende der 6. Markt-Runde',
            namen: alleNamen(welt, RundenEndeStickerArt.markt),
            mitMuenzen: true,
          );
          expect(badgeZahl(tester, 'markt-xp'), xp6);

          // „Fertig“ → Home: Karte weiter 4/4, Sterne und Münzen um beide
          // Runden gewachsen.
          await marktFertig(tester);
          erwarteHomeKarten(
            tester,
            wo: 'Home nach der 6. Markt-Runde',
            puzzle: 0,
            schaetze: 0,
            markt: 4,
            urkunden: 0,
          );
          erwarteKopfleiste(
            tester,
            wo: 'Home nach der 6. Markt-Runde',
            sterne: anzeige.sterne + xp5 + xp6,
            muenzen: anzeige.muenzen + muenzen5 + muenzen6,
          );

          // Das Kind blättert im Stickerbuch: nichts ist neu dazugekommen.
          await pruefeStickerbuch(
            tester,
            wo: '${welt.titel} $name – Stickerbuch nach der 6. Markt-Runde',
            frei: const <int>{9, 10, 11, 12},
            assets: assets,
          );
          if (name == gross && welt == StickerWelt.prinzessinnen) {
            await bildschirmfoto(
              tester,
              'ap89-ap2-markt-buch-nach-runde6-${welt.schluessel}-$name',
            );
          }
          // (Bildschirmfotos: höchstens 8 je Paket – hier nur eine Auswahl.)
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );
    }

    testWidgets(
      'A2.1 ${welt.titel} $gross: Kind mit 3/4 Markt-Stickern spielt die 4. '
      'Runde → Rundenende MIT „Neuer Sticker“ „${motivNamen[welt]![RundenEndeStickerArt.markt]![3]}“ → „Nochmal“ → '
      '5. Runde OHNE Hinweis → „Fertig“ → Home 4/4 → Stickerbuch 5 von 15 '
      'mit Slot 12 neu (echte App)',
      (tester) async {
        // Drei Markt-Runden gespielt: drei Waren-Motive frei (Slots 9–11).
        const stand = ProgressState(
          marktSticker: 3,
          weltStickerSlots: <int>[9, 10, 11],
        );
        await starteApp(tester, groesse: grossSize, welt: welt, stand: stand);
        erwarteHomeKarten(
          tester,
          wo: 'Home vor der 4. Runde',
          puzzle: 0,
          schaetze: 0,
          markt: 3,
          urkunden: 0,
        );
        await pruefeStickerbuch(
          tester,
          wo: 'Stickerbuch vor der 4. Runde',
          frei: const <int>{9, 10, 11},
          assets: assets,
        );
        await zurueckZumHome(tester);

        // 4. Runde: das vierte Motiv wird frei – der Hinweis steht.
        await oeffneMarkt(tester);
        final (xp4, muenzen4) = await spieleMarktrundeBisEnde(tester);
        await rundenEndeZurRuhe(tester);
        pruefeRundenEndeMitHinweis(
          tester,
          groesse: grossSize,
          id: 'markt',
          wo: '${welt.titel} – Rundenende der 4. Markt-Runde',
          // Issue #4: der Name des vierten Markt-Motivs der Welt (Slot 12),
          // nicht mehr der alte Spiel-Katalog-Name „Bonbon-Blume“.
          name: motivNamen[welt]![RundenEndeStickerArt.markt]![3],
          asset: assets[12],
          mitMuenzen: true,
        );
        if (welt == StickerWelt.prinzessinnen) {
          await bildschirmfoto(
            tester,
            'ap89-ap2-markt-runde4-mit-hinweis-${welt.schluessel}-$gross',
          );
        }

        // „Nochmal“: 5. Runde – nichts mehr frei, kein Hinweis.
        await marktNochmal(tester);
        final (xp5, muenzen5) = await spieleMarktrundeBisEnde(tester);
        await rundenEndeZurRuhe(tester);
        pruefeRundenEndeOhneHinweis(
          tester,
          groesse: grossSize,
          id: 'markt',
          wo: '${welt.titel} – Rundenende der 5. Markt-Runde nach „Nochmal“',
          namen: alleNamen(welt, RundenEndeStickerArt.markt),
          mitMuenzen: true,
        );

        // „Fertig“ → Home 4/4; Sterne und Münzen aus beiden Runden.
        await marktFertig(tester);
        erwarteHomeKarten(
          tester,
          wo: 'Home nach der 5. Markt-Runde',
          puzzle: 0,
          schaetze: 0,
          markt: 4,
          urkunden: 0,
        );
        erwarteKopfleiste(
          tester,
          wo: 'Home nach der 5. Markt-Runde',
          sterne: xp4 + xp5,
          muenzen: ProgressState.startMuenzen + muenzen4 + muenzen5,
        );

        // Stickerbuch: genau Slot 12 ist neu – dasselbe Motiv wie im Hinweis.
        await pruefeStickerbuch(
          tester,
          wo: '${welt.titel} – Stickerbuch nach der 5. Markt-Runde',
          frei: const <int>{9, 10, 11, 12},
          assets: assets,
        );
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- A2.2: Schatzsuche -----------------------------------------------------

  for (final welt in StickerWelt.values) {
    final assets = slotAssets[welt]!;

    for (final (name, groesse) in geraete) {
      testWidgets(
        'A2.2 ${welt.titel} $name: Kind mit 4/4 Schatz-Stickern spielt die 5. '
        'Runde → Rundenende ohne „Neuer Sticker“ (Sterne und XP bleiben) → '
        '„Nochmal“ → 6. Runde ebenfalls ohne Hinweis → „Fertig“ → Home 4/4 '
        'mit XP → Stickerbuch unverändert 4 von 15 (echte App)',
        (tester) async {
          // Vier Schatzsuche-Runden gespielt: alle vier Motive frei (Welt-
          // Slots 5–8), sonst nichts.
          const stand = ProgressState(
            schatzSticker: 4,
            weltStickerSlots: <int>[5, 6, 7, 8],
          );
          await starteApp(tester, groesse: groesse, welt: welt, stand: stand);
          final anzeige = FortschrittsAnzeige.vonStand(stand);
          erwarteKopfleiste(
            tester,
            wo: 'Home vor der 5. Runde',
            stufe: anzeige.stufe,
            sterne: anzeige.sterne,
            muenzen: anzeige.muenzen,
          );
          erwarteHomeKarten(
            tester,
            wo: 'Home vor der 5. Runde',
            puzzle: 0,
            schaetze: 4,
            markt: 0,
            urkunden: 0,
          );
          await pruefeStickerbuch(
            tester,
            wo: 'Stickerbuch vor der 5. Runde',
            frei: const <int>{5, 6, 7, 8},
            assets: assets,
          );
          await zurueckZumHome(tester);

          // 5. Runde: Karte „Schatzsuche“ antippen, Truhen wie ein Kind
          // öffnen, Rundenende lesen.
          await oeffneSchatzsuche(tester);
          expect(
            schatzRundenEnde(),
            findsNothing,
            reason: 'Vor der Runde kein Ende',
          );
          final (xp5, _) = await spieleSchatzrundeBisEnde(tester);
          await rundenEndeZurRuhe(tester);
          pruefeRundenEndeOhneHinweis(
            tester,
            groesse: groesse,
            id: 'schatz',
            wo: '${welt.titel} $name – Rundenende der 5. Schatz-Runde',
            namen: alleNamen(welt, RundenEndeStickerArt.schatz),
            mitMuenzen: false,
          );
          expect(
            badgeZahl(tester, 'schatz-xp'),
            xp5,
            reason: 'Das Rundenende zeigt die XP der Runde',
          );
          if ((welt == StickerWelt.prinzessinnen && name == gross) ||
              (welt == StickerWelt.fahrzeuge && name == '600x960')) {
            await bildschirmfoto(
              tester,
              'ap89-ap2-schatz-runde5-ohne-hinweis-${welt.schluessel}-$name',
            );
          }

          // „Nochmal“: 6. Runde – genauso wenig ein neuer Sticker.
          await schatzNochmal(tester);
          final (xp6, _) = await spieleSchatzrundeBisEnde(tester);
          await rundenEndeZurRuhe(tester);
          pruefeRundenEndeOhneHinweis(
            tester,
            groesse: groesse,
            id: 'schatz',
            wo: '${welt.titel} $name – Rundenende der 6. Schatz-Runde',
            namen: alleNamen(welt, RundenEndeStickerArt.schatz),
            mitMuenzen: false,
          );
          expect(badgeZahl(tester, 'schatz-xp'), xp6);

          // „Fertig“ → Home: Karte weiter 4/4, Sterne um beide Runden gewachsen.
          await schatzFertig(tester);
          erwarteHomeKarten(
            tester,
            wo: 'Home nach der 6. Schatz-Runde',
            puzzle: 0,
            schaetze: 4,
            markt: 0,
            urkunden: 0,
          );
          erwarteKopfleiste(
            tester,
            wo: 'Home nach der 6. Schatz-Runde',
            sterne: anzeige.sterne + xp5 + xp6,
            muenzen: anzeige.muenzen,
          );

          // Das Kind blättert im Stickerbuch: nichts ist neu dazugekommen.
          await pruefeStickerbuch(
            tester,
            wo: '${welt.titel} $name – Stickerbuch nach der 6. Schatz-Runde',
            frei: const <int>{5, 6, 7, 8},
            assets: assets,
          );
          if (name == gross && welt == StickerWelt.fahrzeuge) {
            await bildschirmfoto(
              tester,
              'ap89-ap2-schatz-buch-nach-runde6-${welt.schluessel}-$name',
            );
          }
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 6)),
      );
    }

    testWidgets(
      'A2.2 ${welt.titel} $gross: Kind mit 3/4 Schatz-Stickern spielt die 4. '
      'Runde → Rundenende MIT „Neuer Sticker“ „${motivNamen[welt]![RundenEndeStickerArt.schatz]![3]}“ → „Nochmal“ → '
      '5. Runde OHNE Hinweis → „Fertig“ → Home 4/4 → Stickerbuch 5 von 15 '
      'mit Slot 8 neu (echte App)',
      (tester) async {
        // Drei Schatzsuche-Runden gespielt: drei Motive frei (Slots 5–7).
        const stand = ProgressState(
          schatzSticker: 3,
          weltStickerSlots: <int>[5, 6, 7],
        );
        await starteApp(tester, groesse: grossSize, welt: welt, stand: stand);
        erwarteHomeKarten(
          tester,
          wo: 'Home vor der 4. Runde',
          puzzle: 0,
          schaetze: 3,
          markt: 0,
          urkunden: 0,
        );
        await pruefeStickerbuch(
          tester,
          wo: 'Stickerbuch vor der 4. Runde',
          frei: const <int>{5, 6, 7},
          assets: assets,
        );
        await zurueckZumHome(tester);

        // 4. Runde: das vierte Motiv wird frei – der Hinweis steht.
        await oeffneSchatzsuche(tester);
        final (xp4, _) = await spieleSchatzrundeBisEnde(tester);
        await rundenEndeZurRuhe(tester);
        pruefeRundenEndeMitHinweis(
          tester,
          groesse: grossSize,
          id: 'schatz',
          wo: '${welt.titel} – Rundenende der 4. Schatz-Runde',
          // Issue #4: der Name des vierten Schatz-Motivs der Welt (Slot 8),
          // nicht mehr der alte Spiel-Katalog-Name „Zauberschlüssel“.
          name: motivNamen[welt]![RundenEndeStickerArt.schatz]![3],
          asset: assets[8],
          mitMuenzen: false,
        );
        if (welt == StickerWelt.prinzessinnen) {
          await bildschirmfoto(
            tester,
            'ap89-ap2-schatz-runde4-mit-hinweis-${welt.schluessel}-$gross',
          );
        }

        // „Nochmal“: 5. Runde – nichts mehr frei, kein Hinweis.
        await schatzNochmal(tester);
        final (xp5, _) = await spieleSchatzrundeBisEnde(tester);
        await rundenEndeZurRuhe(tester);
        pruefeRundenEndeOhneHinweis(
          tester,
          groesse: grossSize,
          id: 'schatz',
          wo: '${welt.titel} – Rundenende der 5. Schatz-Runde nach „Nochmal“',
          namen: alleNamen(welt, RundenEndeStickerArt.schatz),
          mitMuenzen: false,
        );

        // „Fertig“ → Home 4/4; Sterne aus beiden Runden.
        await schatzFertig(tester);
        erwarteHomeKarten(
          tester,
          wo: 'Home nach der 5. Schatz-Runde',
          puzzle: 0,
          schaetze: 4,
          markt: 0,
          urkunden: 0,
        );
        erwarteKopfleiste(
          tester,
          wo: 'Home nach der 5. Schatz-Runde',
          sterne: xp4 + xp5,
          muenzen: ProgressState.startMuenzen,
        );

        // Stickerbuch: genau Slot 8 ist neu – dasselbe Motiv wie im Hinweis.
        await pruefeStickerbuch(
          tester,
          wo: '${welt.titel} – Stickerbuch nach der 5. Schatz-Runde',
          frei: const <int>{5, 6, 7, 8},
          assets: assets,
        );
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 6)),
    );
  }
}
