import 'dart:io';

import 'package:crypto/crypto.dart' show sha256;
import 'package:drift/drift.dart' show MigrationStrategy, Migrator, OpeningDetails;
import 'package:drift/native.dart' show NativeDatabase;
import 'package:flame/game.dart' show GameWidget;
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/data/welt_wahl.dart';
import 'package:lernolino/fehlerberichte/fehler_kanal.dart'
    show FehlerBreadcrumbArt, FehlerBreadcrumbKategorie;
import 'package:lernolino/fehlerberichte/sentry_optionen.dart'
    show WeltNeutraleRouten;
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/fortschritt_db.dart';
import 'package:lernolino/progress/ladefehler.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/home/spielstand_hinweis_dialog.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/vorlesen/vorleser.dart';
import 'package:lernolino/welten/sticker_welt.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

import 'audio_test_doubles.dart';
import 'golden/golden_helfer.dart';
import 'helfer/aufzeichnender_fehlerkanal.dart';
import 'progress/fortschritt_helfer.dart';

/// Hinweis-Dialog beim Start (Issue #87 AP2, Entwurf Abschnitt 7): Aufbau
/// und Gestaltung des Dialogs (Karte, Truhe, Titel, Satz, Knopf „Weiter“),
/// „Weiter“ schließt ihn, Antippen außen hält den Dialog, die Zurück-Taste
/// wirkt wie „Weiter“; der Startfluss zeigt den Dialog nur bei
/// `SitzungsModus.mitHinweis` – ausdrücklich über `LernolinoApp(ladeErgebnis:)`
/// oder über den Controller eines `DriftProgressStore` nach einer
/// fehlgeschlagenen Migration (dann bleibt `fortschritt.db` byte-identisch).
/// Dazu Screenshot des Dialogs für den UI-Vergleich
/// (`build/abnahme-bilder/ap87-ap2-spielstand-hinweis-*.png`).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Screenshot-Dateien werden immer neu geschrieben (Registry-Anleitung
  // „Bildschirmfotos“): Der Vergleich mit dem Entwurf läuft über die Bilder.
  autoUpdateGoldenFiles = true;
  setUpAll(ladeBilderbuchSchriften);

  const mitHinweis = LadeErgebnis(
    modus: SitzungsModus.mitHinweis,
    klasse: LadeFehlerKlasse.sonstig,
    versuche: 1,
  );

  /// Öffnet den Dialog über einen Knopf; [geschlossen] wird `true`, sobald
  /// der `Future` von [zeigeSpielstandHinweis] endet. [groesse] = Fläche.
  Future<void> oeffne(
    WidgetTester tester, {
    required List<bool> geschlossen,
    Size groesse = const Size(800, 1280),
  }) async {
    tester.view.physicalSize = groesse;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.bilderbuch,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () async {
                  await zeigeSpielstandHinweis(context);
                  geschlossen.add(true);
                },
                child: const Text('öffnen'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('öffnen'));
    await tester.pump();
    await tester.pump(BilderbuchMasse.hinweisEinblenden);
  }

  Finder dialog() => find.byType(SpielstandHinweisDialog);

  /// Pumpt in 50-ms-Schritten (höchstens 1 s), bis der Dialog abgeräumt ist
  /// – die Ausblendung (150 ms) endet in der App je nach Frame eine Spur
  /// später; `pumpAndSettle` geht wegen der laufenden Home-Animationen nicht.
  Future<void> erwarteDialogWeg(WidgetTester tester) async {
    for (var i = 0; i < 20 && dialog().evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(dialog(), findsNothing, reason: 'Dialog ist nach „Weiter“ weg');
  }

  /// Die gemalte Schatztruhe (einziges CustomPaint innerhalb der Karte).
  Finder truhe() => find.descendant(
    of: find.byKey(SpielstandHinweisKeys.dialog),
    matching: find.byType(CustomPaint),
  );

  group('Aufbau und Gestaltung (Entwurf Abschnitt 4–5)', () {
    testWidgets('Karte mit Truhe, Titel „Oh, hoppla!“, Satz und „Weiter“ – '
        'alle Keys auffindbar, Texte ohne Fachwort', (tester) async {
      await oeffne(tester, geschlossen: <bool>[]);

      expect(find.byKey(SpielstandHinweisKeys.dialog), findsOneWidget);
      expect(find.byKey(SpielstandHinweisKeys.titel), findsOneWidget);
      expect(find.byKey(SpielstandHinweisKeys.satz), findsOneWidget);
      expect(find.byKey(SpielstandHinweisKeys.weiter), findsOneWidget);
      expect(truhe(), findsOneWidget);
      expect(find.text(SpielstandHinweisTexte.titel), findsOneWidget);
      expect(find.text(SpielstandHinweisTexte.satz), findsOneWidget);
      expect(find.text(SpielstandHinweisTexte.weiter), findsOneWidget);

      // Kindgerecht: kein Fachwort, keine Fehler-/Datei-Sprache.
      final texte =
          '${SpielstandHinweisTexte.titel} ${SpielstandHinweisTexte.satz} '
          '${SpielstandHinweisTexte.weiter}'
              .toLowerCase();
      for (final wort in const <String>[
        'migration',
        'datenbank',
        'datei',
        'fehler',
        'sqlite',
        'spielstand',
      ]) {
        expect(texte, isNot(contains(wort)), reason: 'Fachwort „$wort“');
      }
      expect(SpielstandHinweisTexte.titel, 'Oh, hoppla!');
      expect(
        SpielstandHinweisTexte.satz,
        'Heute konnte dein Spiel nicht richtig geladen werden. '
        'Keine Sorge – deine Sticker und deine Welt sind noch da! '
        'Du kannst trotzdem schon spielen.',
      );

      // Schriften aus den Tokens: Titel Fredoka 700/30, Satz Nunito 700/20
      // mit Zeilenhöhe 1,4, Knopf Fredoka 700/24 – alles zentriert.
      final titel = tester.widget<Text>(find.byKey(SpielstandHinweisKeys.titel));
      expect(titel.style, BilderbuchSchrift.hinweisTitel);
      expect(titel.style?.fontFamily, 'Fredoka');
      expect(titel.style?.fontSize, 30);
      expect(titel.textAlign, TextAlign.center);
      final satz = tester.widget<Text>(find.byKey(SpielstandHinweisKeys.satz));
      expect(satz.style, BilderbuchSchrift.hinweisText);
      expect(satz.style?.fontFamily, 'Nunito');
      expect(satz.style?.fontSize, 20);
      expect(satz.style?.height, 1.4);
      expect(satz.textAlign, TextAlign.center);
      final knopfText = tester.widget<Text>(
        find
            .descendant(
              of: find.byKey(SpielstandHinweisKeys.weiter),
              matching: find.byType(Text),
            )
            .first,
      );
      expect(knopfText.style, BilderbuchSchrift.hinweisKnopf);
      expect(knopfText.style?.fontFamily, 'Fredoka');
      expect(knopfText.style?.fontSize, 24);
      expect(knopfText.style?.fontWeight, FontWeight.w700);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Karte: Breite min(70 % der Bildschirmbreite, 480), Creme '
        '#FFF9F2, Radius 28, Innenabstand 24, weicher Schatten, mittig; '
        'Truhe 120 dp', (tester) async {
      await oeffne(tester, geschlossen: <bool>[]);
      final karte = find.byKey(SpielstandHinweisKeys.dialog);
      final container = tester.widget<Container>(karte);
      final schmuck = container.decoration! as BoxDecoration;
      expect(schmuck.color, const Color(0xFFFFF9F2));
      expect(schmuck.color, BilderbuchFarben.hinweisKarte);
      expect(
        schmuck.borderRadius,
        BorderRadius.circular(BilderbuchRadien.hinweisKarte),
      );
      expect(schmuck.borderRadius, BorderRadius.circular(28));
      expect(schmuck.boxShadow, BilderbuchSchatten.hinweisKarte);
      expect(schmuck.boxShadow!.single.blurRadius, 24);
      expect(
        (schmuck.boxShadow!.single.color.a * 255).round(),
        closeTo(0.18 * 255, 1),
      );
      expect(container.padding, const EdgeInsets.all(24));
      expect(tester.getSize(karte).width, 480);
      expect(tester.getCenter(karte).dx, 400, reason: 'mittig bei 800 breit');
      expect(
        tester.getSize(truhe()),
        const Size(120, 120),
      );
      // Alles im Viewport.
      final r = tester.getRect(karte);
      expect(r.left, greaterThanOrEqualTo(0));
      expect(r.right, lessThanOrEqualTo(800));
      expect(r.top, greaterThanOrEqualTo(0));
      expect(r.bottom, lessThanOrEqualTo(1280));
    });

    testWidgets('bei 600 dp Breite ist die Karte 70 % breit (420), alles im '
        'Viewport', (tester) async {
      await oeffne(
        tester,
        geschlossen: <bool>[],
        groesse: const Size(600, 960),
      );
      final karte = find.byKey(SpielstandHinweisKeys.dialog);
      expect(tester.getSize(karte).width, 420);
      final r = tester.getRect(karte);
      expect(r.left, greaterThanOrEqualTo(0));
      expect(r.right, lessThanOrEqualTo(600));
      expect(r.top, greaterThanOrEqualTo(0));
      expect(r.bottom, lessThanOrEqualTo(960));
      expect(find.byKey(SpielstandHinweisKeys.weiter).hitTestable(),
          findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Knopf „Weiter“: sichtbar 64 hoch mit Radius 18 in #FFB300 '
        'über die volle Kartenbreite, Touch-Fläche 72 hoch, Text #4E342E',
        (tester) async {
      await oeffne(tester, geschlossen: <bool>[]);

      final flaeche = find.byKey(SpielstandHinweisKeys.weiter);
      final karte = tester.getRect(find.byKey(SpielstandHinweisKeys.dialog));
      final flaecheRect = tester.getRect(flaeche);
      expect(flaecheRect.height, BilderbuchMasse.touchMin);
      expect(flaecheRect.left, karte.left + 24);
      expect(flaecheRect.right, karte.right - 24,
          reason: 'volle Innenbreite der Karte');

      final sichtbar = tester.widget<Container>(
        find.descendant(of: flaeche, matching: find.byType(Container)).first,
      );
      final schmuck = sichtbar.decoration! as BoxDecoration;
      expect(sichtbar.constraints?.maxHeight, 64);
      expect(tester.getSize(find.descendant(
        of: flaeche,
        matching: find.byType(Container),
      ).first).height, 64);
      expect(schmuck.color, const Color(0xFFFFB300));
      expect(schmuck.color, BilderbuchFarben.hinweisKnopf);
      expect(schmuck.borderRadius, BorderRadius.circular(18));
      final text = tester.widget<Text>(find.descendant(
        of: flaeche,
        matching: find.byType(Text),
      ).first);
      expect(text.style?.color, const Color(0xFF4E342E));
      expect(text.data, 'Weiter');
    });

    testWidgets('Keine Unterstreichung: Titel, Satz und „Weiter“ erben nicht '
        'den Fehler-Textstil der Route (MaterialApp: gelb, doppelt '
        'unterstrichen) – der Dialog bringt sein eigenes Material mit',
        (tester) async {
      await oeffne(tester, geschlossen: <bool>[]);
      // Ohne Material in der Route trägt jeder Text die gelbe Doppel-
      // Unterstreichung, die MaterialApp als DefaultTextStyle setzt (sie war
      // in den Screenshots von #96 sichtbar).
      final texte = find.descendant(
        of: find.byKey(SpielstandHinweisKeys.dialog),
        matching: find.byType(Text),
      );
      expect(texte, findsNWidgets(3));
      for (final element in texte.evaluate()) {
        final text = element.widget as Text;
        final effektiv = DefaultTextStyle.of(element).style.merge(text.style);
        expect(
          effektiv.decoration,
          anyOf(isNull, TextDecoration.none),
          reason: '„${text.data}“ darf nicht unterstrichen sein',
        );
        expect(
          effektiv.decorationColor,
          anyOf(isNull, isNot(const Color(0xFFFFFF00))),
        );
      }
      expect(
        find.descendant(of: dialog(), matching: find.byType(Material)),
        findsOneWidget,
        reason: 'Dialog liegt in einem transparenten Material (wie `Dialog`)',
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('Bedienung (Entwurf Abschnitt 4–5)', () {
    testWidgets('„Weiter“ schließt den Dialog; die Route endet und der '
        'Bildschirm dahinter ist unverändert', (tester) async {
      final geschlossen = <bool>[];
      await oeffne(tester, geschlossen: geschlossen);

      await tester.tap(find.byKey(SpielstandHinweisKeys.weiter));
      await tester.pumpAndSettle();

      expect(dialog(), findsNothing);
      expect(find.text('öffnen'), findsOneWidget);
      expect(geschlossen, <bool>[true]);
    });

    testWidgets('Antippen neben den Dialog schließt ihn nicht; der Knopf '
        'bleibt bedienbar', (tester) async {
      final geschlossen = <bool>[];
      await oeffne(tester, geschlossen: geschlossen);

      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();
      expect(dialog(), findsOneWidget);
      await tester.tapAt(const Offset(792, 1272));
      await tester.pumpAndSettle();
      expect(dialog(), findsOneWidget);
      expect(geschlossen, isEmpty);

      await tester.tap(find.byKey(SpielstandHinweisKeys.weiter));
      await tester.pumpAndSettle();
      expect(dialog(), findsNothing);
      expect(geschlossen, <bool>[true]);
    });

    testWidgets('die Zurück-Taste wirkt wie „Weiter“ (Route wird '
        'geschlossen, nichts bleibt stehen)', (tester) async {
      final geschlossen = <bool>[];
      await oeffne(tester, geschlossen: geschlossen);

      // Android-Zurück: der Navigator popped die oberste Route.
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      final gepoppt = await navigator.maybePop();
      await tester.pumpAndSettle();

      expect(gepoppt, isTrue);
      expect(dialog(), findsNothing);
      expect(geschlossen, <bool>[true]);
      expect(find.text('öffnen'), findsOneWidget);
    });

    testWidgets('Bewegung: Fade + Skala 0,92 → 1,0 in 250 ms, Ausblenden '
        '150 ms – danach kommt alles zur Ruhe', (tester) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.bilderbuch,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => zeigeSpielstandHinweis(context),
                  child: const Text('öffnen'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('öffnen'));
      await tester.pump();

      // Erster Frame der Route: Skala am Anfang (0,92), Deckkraft 0.
      final anfangs = tester.getRect(dialog());
      final deckkraftAnfangs = tester
          .widgetList<FadeTransition>(find.ancestor(
            of: dialog(),
            matching: find.byType(FadeTransition),
          ))
          .map((f) => f.opacity.value)
          .toList();
      expect(deckkraftAnfangs, isNotEmpty);
      expect(deckkraftAnfangs.every((w) => w < 0.05), isTrue,
          reason: 'Karte blendet ein: $deckkraftAnfangs');
      await tester.pump(BilderbuchMasse.hinweisEinblenden);
      final ende = tester.getRect(dialog());
      expect(
        anfangs.width,
        closeTo(ende.width * BilderbuchMasse.hinweisSkalaVon, ende.width * 0.03),
        reason: 'Skala 0,92 → 1,0 (Anfang ${anfangs.width}, Ende ${ende.width})',
      );
      expect(anfangs.height, lessThan(ende.height));
      expect(
        tester
            .widgetList<FadeTransition>(find.ancestor(
              of: dialog(),
              matching: find.byType(FadeTransition),
            ))
            .every((f) => f.opacity.value == 1.0),
        isTrue,
      );
      // Kein Dauerticker: alles zur Ruhe.
      await tester.pumpAndSettle();
      expect(dialog(), findsOneWidget);

      // Ausblenden: nach „Weiter“ ist der Dialog noch 150 ms zu sehen.
      await tester.tap(find.byKey(SpielstandHinweisKeys.weiter));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(dialog(), findsOneWidget, reason: 'Ausblenden läuft (150 ms)');
      await tester.pump(const Duration(milliseconds: 60));
      expect(dialog(), findsNothing);
    });
  });

  group('Startfluss (LernolinoApp): Dialog nur bei mitHinweis', () {
    Future<void> starte(
      WidgetTester tester, {
      required LadeErgebnis? ladeErgebnis,
      StickerWeltStore? weltStore,
      Vorleser? vorleser,
    }) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        LernolinoApp(
          key: UniqueKey(),
          soundBackend: RecordingSoundBackend(),
          presetStore: InMemoryAudioPresetStore(),
          stickerWeltStore: weltStore,
          vorleser: vorleser,
          ladeErgebnis: ladeErgebnis,
        ),
      );
      await tester.pump();
      await tester.pump(BilderbuchMasse.hinweisEinblenden);
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('mitHinweis: Startbildschirm erscheint, darüber der Dialog; '
        'nach „Weiter“ ist die App vollständig nutzbar (Karte „Puzzeln“ '
        'öffnet das Puzzle); die Weltwahl darunter bleibt', (tester) async {
      await starte(tester, ladeErgebnis: mitHinweis);

      expect(dialog(), findsOneWidget);
      expect(find.byType(SpielstandHinweisBeimStart), findsOneWidget);
      // Solange der Dialog offen ist, ist der Startbildschirm verdeckt.
      expect(find.byKey(const ValueKey<String>('home-puzzle')).hitTestable(),
          findsNothing);

      await tester.tap(find.byKey(SpielstandHinweisKeys.weiter));
      await tester.pump();
      await tester.pump(BilderbuchMasse.hinweisAusblenden);
      await erwarteDialogWeg(tester);

      // Danach: Home bedienbar, das Puzzle öffnet.
      await tester.tap(find.byKey(const ValueKey<String>('home-puzzle')));
      await tester.pump(const Duration(milliseconds: 800));
      expect(
        find.byWidgetPredicate((w) => w is GameWidget),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('normal, ohneSpielstand und null: kein Dialog, Start wie '
        'bisher', (tester) async {
      for (final ergebnis in <LadeErgebnis?>[
        const LadeErgebnis(modus: SitzungsModus.normal),
        const LadeErgebnis(
          modus: SitzungsModus.ohneSpielstand,
          klasse: LadeFehlerKlasse.voruebergehend,
          versuche: 6,
        ),
        null,
      ]) {
        await starte(tester, ladeErgebnis: ergebnis);
        expect(dialog(), findsNothing, reason: '$ergebnis');
        expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
      }
    });

    testWidgets('einmalig: Nach „Weiter“ zeigt auch ein Neuaufbau der '
        'App-Wurzel (gleicher Baum) den Dialog nicht erneut', (tester) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Widget app() => LernolinoApp(
        soundBackend: RecordingSoundBackend(),
        presetStore: InMemoryAudioPresetStore(),
        ladeErgebnis: mitHinweis,
      );
      await tester.pumpWidget(app());
      await tester.pump();
      await tester.pump(BilderbuchMasse.hinweisEinblenden);
      expect(dialog(), findsOneWidget);
      await tester.tap(find.byKey(SpielstandHinweisKeys.weiter));
      await tester.pump();
      await tester.pump(BilderbuchMasse.hinweisAusblenden);
      await erwarteDialogWeg(tester);

      // Gleiche Wurzel ohne Schlüssel: derselbe Baum wird neu gebaut, der
      // State des Hosts bleibt – kein zweiter Dialog.
      await tester.pumpWidget(app());
      await tester.pump();
      await tester.pump(BilderbuchMasse.hinweisEinblenden);
      expect(dialog(), findsNothing, reason: 'einmalig je Start');
    });

    testWidgets('Der Satz wird vorgelesen; die Frage der Weltwahl dahinter '
        'erst, wenn der Dialog weg ist', (tester) async {
      final vorleser = _AufzeichnenderVorleser();
      await starte(
        tester,
        ladeErgebnis: mitHinweis,
        weltStore: InMemoryStickerWeltStore(),
        vorleser: vorleser,
      );
      expect(dialog(), findsOneWidget);
      expect(vorleser.gesprochen, contains(SpielstandHinweisTexte.satz));
      expect(
        vorleser.gesprochen,
        isNot(contains('Bist du ein Mädchen oder ein Junge? Tippe auf dein Bild!')),
        reason: 'unter dem Dialog wird nichts vorgelesen',
      );

      await tester.tap(find.byKey(SpielstandHinweisKeys.weiter));
      await tester.pump();
      await tester.pump(BilderbuchMasse.hinweisAusblenden);
      await tester.pump();
      expect(
        vorleser.gesprochen.last,
        'Bist du ein Mädchen oder ein Junge? Tippe auf dein Bild!',
      );
    });

    testWidgets('Navigations-Breadcrumb: push und pop der Route mit dem '
        'weltneutralen Namen, ohne Texte des Dialogs', (tester) async {
      final kanal = verwendeAufzeichnendenFehlerkanal();
      await starte(tester, ladeErgebnis: mitHinweis);
      await tester.tap(find.byKey(SpielstandHinweisKeys.weiter));
      await tester.pump();
      await tester.pump(BilderbuchMasse.hinweisAusblenden);

      final wechsel = kanal.breadcrumbs
          .where((e) => e.kategorie == FehlerBreadcrumbKategorie.navigation)
          .where((e) => e.name == WeltNeutraleRouten.spielstandHinweis)
          .map((e) => e.art)
          .toList();
      expect(
        wechsel,
        <FehlerBreadcrumbArt>[
          FehlerBreadcrumbArt.push,
          FehlerBreadcrumbArt.pop,
        ],
      );
      final verlauf = kanal.breadcrumbs.map((e) => '$e').join(' | ');
      expect(verlauf, isNot(contains('hoppla')));
      expect(verlauf, isNot(contains('Sticker')));
      expect(WeltNeutraleRouten.alle, contains(WeltNeutraleRouten.spielstandHinweis));
    });
  });

  group('Echter Ablauf: fehlgeschlagene Migration zeigt den Hinweis, die '
      'Datei bleibt', () {
    late Directory tempOrdner;

    setUp(() {
      tempOrdner = Directory.systemTemp.createTempSync('wizzydo_ap87_ap2_');
    });

    tearDown(() {
      if (tempOrdner.existsSync()) {
        tempOrdner.deleteSync(recursive: true);
      }
    });

    /// Pumpt (Testuhr, 20-ms-Schritte), bis [bedingung] zutrifft – die
    /// In-Memory-SQLite-Lesung der Welt-Wahl läuft über Microtasks und
    /// braucht nur Frames (kein `runAsync`, das hier nicht abgeschlossen
    /// werden dürfte, bevor `dekodiereBilder` es erneut aufruft).
    Future<void> warteBis(WidgetTester tester, bool Function() bedingung) async {
      for (var i = 0; i < 60 && !bedingung(); i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    testWidgets('DriftProgressStore mit werfender Migration → Controller '
        'trägt mitHinweis → LernolinoApp zeigt den Dialog ohne ladeErgebnis; '
        'nach „Weiter“ Weltwahl und Home nutzbar; fortschritt.db nach der '
        'Sitzung byte-identisch, kein .defekt', (tester) async {
      final datei = File('${tempOrdner.path}/${DriftProgressStore.dateiName}');
      // Ein gespeicherter Stand, wie eine frühere Sitzung ihn hinterlassen hat,
      // auf Schema 2 zurückgestuft – so läuft die (werfende) Migration v2→v3.
      final vorher = DriftProgressStore.datei(datei);
      await vorher.speichern(vollerStand);
      await vorher.schliessen();
      final roh = sqlite3.open(datei.path);
      roh.execute('PRAGMA user_version = 2');
      roh.close();
      final hashVorher = sha256.convert(datei.readAsBytesSync());

      final gemeldet = <Object>[];
      final store = DriftProgressStore.datei(
        datei,
        fehlerMelder: (fehler, _) => gemeldet.add(fehler),
        warte: (_) async {},
        oeffner: (f) async => _WerfendeMigrationsDb(f),
      );
      addTearDown(store.schliessen);
      // Das Laden braucht keine Wiederholung („sonstiger“ Fehler wird nicht
      // wiederholt) und läuft über Microtasks – direkt awaiten.
      final controller = await ProgressController.ladenAusStore(store);
      expect(store.sitzungsModus, SitzungsModus.mitHinweis);
      expect(controller.ladeErgebnis?.modus, SitzungsModus.mitHinweis);
      expect(controller.ladeErgebnis?.klasse, LadeFehlerKlasse.sonstig);
      expect(controller.state, const ProgressState());

      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final weltStore = DriftStickerWeltStore.mitDatenbankLieferant(
        store.oeffneDatenbank,
      );
      await tester.pumpWidget(
        LernolinoApp(
          key: UniqueKey(),
          soundBackend: RecordingSoundBackend(),
          presetStore: InMemoryAudioPresetStore(),
          progressController: controller,
          stickerWeltStore: weltStore,
        ),
      );
      await tester.pump();
      await tester.pump(BilderbuchMasse.hinweisEinblenden);
      expect(dialog(), findsOneWidget, reason: 'Modus aus dem Controller');

      // Weiter: Dialog weg, die Weltwahl (Ersatzsitzung ohne Welt) ist frei.
      await tester.tap(find.byKey(SpielstandHinweisKeys.weiter));
      await tester.pump();
      await tester.pump(BilderbuchMasse.hinweisAusblenden);
      await erwarteDialogWeg(tester);
      await warteBis(
        tester,
        () => find.byType(WeltwahlScreen).hitTestable().evaluate().isNotEmpty,
      );
      expect(find.byType(WeltwahlScreen).hitTestable(), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('touch-weltwahl-fahrzeuge')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));
      expect(find.byType(WeltwahlScreen), findsNothing);
      expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);

      // Kurze Sitzung: ein Fortschritt und die Welt-Wahl schreiben nur in
      // den Speicher.
      controller.onPuzzleSolved();
      await controller.ausstehendeSpeicherungen;
      await weltStore.read();
      expect(controller.solvedPuzzles, 1);
      expect(
        sha256.convert(datei.readAsBytesSync()),
        hashVorher,
        reason: 'fortschritt.db ist nach der Sitzung byte-identisch',
      );
      expect(
        File('${datei.path}${DriftProgressStore.defektEndung}').existsSync(),
        isFalse,
      );
      expect(gemeldet, hasLength(1));
      expect(klassifiziereLadeFehler(gemeldet.single), LadeFehlerKlasse.sonstig);
      expect(tester.takeException(), isNull);
    });
  });

  group('Screenshot für den UI-Vergleich', () {
    Future<void> screenshot(
      WidgetTester tester,
      Size groesse,
      String name,
    ) async {
      tester.view.physicalSize = groesse * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        LernolinoApp(
          key: UniqueKey(),
          soundBackend: RecordingSoundBackend(),
          presetStore: InMemoryAudioPresetStore(),
          // Ersatzsitzung: keine Welt gespeichert → Weltwahl unter dem Dialog.
          stickerWeltStore: InMemoryStickerWeltStore(),
          ladeErgebnis: const LadeErgebnis(
            modus: SitzungsModus.mitHinweis,
            klasse: LadeFehlerKlasse.sonstig,
            versuche: 1,
          ),
        ),
      );
      // Die In-Memory-Ablage der Welt-Wahl liefert über Microtasks: ein paar
      // Frames genügen (wie in test/welten/weltwahl_ap1_test.dart).
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(WeltwahlScreen), findsOneWidget);
      await dekodiereBilder(tester);
      await tester.pump(BilderbuchMasse.hinweisEinblenden);
      await tester.pump(const Duration(milliseconds: 100));
      expect(dialog(), findsOneWidget);
      await expectLater(
        find.byType(LernolinoApp),
        matchesGoldenFile('../build/abnahme-bilder/$name.png'),
      );
    }

    testWidgets('Dialog über der Weltwahl, 800×1280 (1600×2560 px)',
        (tester) async {
      await screenshot(
        tester,
        const Size(800, 1280),
        'ap87-ap2-spielstand-hinweis-800x1280',
      );
    });

    testWidgets('Dialog über der Weltwahl, 600×960 (1200×1920 px)',
        (tester) async {
      await screenshot(
        tester,
        const Size(600, 960),
        'ap87-ap2-spielstand-hinweis-600x960',
      );
    });
  });
}

/// Zeichnet jeden gesprochenen Text auf (AP2 Vorlesen, Test-Doppel).
class _AufzeichnenderVorleser implements Vorleser {
  final List<String> gesprochen = <String>[];

  @override
  bool get verfuegbar => true;

  @override
  Future<void> sprechen(String text) async {
    gesprochen.add(text);
  }

  @override
  Future<void> stoppen() async {}
}

/// [FortschrittDb] mit einer Migration, die beim Upgrade wirft – wie eine
/// fehlgeschlagene künftige Migration (gleicher Doppel wie in
/// `test/fortschritt_store_laden_test.dart`).
class _WerfendeMigrationsDb extends FortschrittDb {
  _WerfendeMigrationsDb(File datei) : super(NativeDatabase(datei));

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      throw StateError('Migration von $from nach $to fehlgeschlagen');
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
