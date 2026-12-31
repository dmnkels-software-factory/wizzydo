import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/parents/eltern_keys.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/widgets/wizzy_sprechblase.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';
import '../helfer/sperre_helfer.dart';

/// Höchstmaße des Eltern-Sheets über dem Home-Screen (AP10: „Das Sheet lässt
/// den Home-Screen sichtbar – Kopfleiste und Wizzys Begrüßung stehen frei
/// über ihm“) mit den Stufen-Knöpfen aus Issue #8 AP2: Auf 600×960 passt der
/// Inhalt dafür nicht mehr unter die Begrüßung – das Sheet bleibt trotzdem
/// darunter und scrollt innen (die Stufen-Knöpfe werden durch Scrollen
/// vollständig sichtbar und bleiben bedienbar), auf 800×1280 passt alles.
/// Ohne Begrüßung dahinter (Stickerbuch, Spiele) bleibt das Sheet so hoch wie
/// sein Inhalt.
void main() {
  const kleinGeraet = Size(600, 960);
  const grossGeraet = Size(800, 1280);
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  late RecordingSoundBackend backend;
  late InMemoryAudioPresetStore tonStore;

  const Key tonKnopf = ValueKey<String>('touch-ton');
  const Key wurzel = ValueKey<String>('hoehe-wurzel');

  Finder sheet() => find.byType(ElternBereichSheet);
  Finder inSheet(Finder matching) =>
      find.descendant(of: sheet(), matching: matching);
  Finder stufeTouch(int stufe) =>
      inSheet(find.byKey(ElternStufeKeys.touch(stufe)));

  setUp(() {
    backend = RecordingSoundBackend();
    tonStore = InMemoryAudioPresetStore();
  });

  setUpAll(ladeBilderbuchSchriften);

  // ---- ElternBereichSheet.freierRaumUnterBegruessung (reine Messung) -----

  group('ElternBereichSheet.freierRaumUnterBegruessung', () {
    /// Baut [kind] unter einer Wurzel mit dem Key [wurzel] in einem 600×960
    /// großen Bildschirm (Maßstab 0,75) mit [systemRandUnten] und gibt den
    /// gemessenen Raum von der Wurzel aus zurück – zusammen mit der globalen
    /// Unterkante der Wizzy-Zeile (−1 ohne Zeile).
    Future<({double? raum, double blaseUnten})> messe(
      WidgetTester tester,
      Widget kind, {
      double systemRandUnten = 0,
    }) async {
      tester.view.physicalSize = kleinGeraet * 2;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      tester.view.padding = FakeViewPadding(bottom: systemRandUnten * 2);
      addTearDown(tester.view.resetPadding);
      tester.platformDispatcher.textScaleFactorTestValue = 1.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: BilderbuchSkala(
            faktor: 0.75,
            child: KeyedSubtree(key: wurzel, child: kind),
          ),
        ),
      );
      final blase = find.byType(WizzySprechblase);
      return (
        raum: ElternBereichSheet.freierRaumUnterBegruessung(
          tester.element(find.byKey(wurzel)),
        ),
        blaseUnten: blase.evaluate().isEmpty
            ? -1.0
            : tester.getRect(blase.first).bottom,
      );
    }

    /// Wizzy-Zeile (Wizzy 100 dp im Entwurf), ihre Oberkante [ueber] dp
    /// unter dem Bildschirmrand.
    Widget wizzyZeile({double ueber = 100}) => Column(
      children: [
        SizedBox(height: ueber),
        const WizzySprechblase(text: 'Hallo', hoehe: 100),
      ],
    );

    testWidgets('ohne Wizzy-Begrüßung im Teilbaum: null', (tester) async {
      final (raum: raum, blaseUnten: _) = await messe(tester, const SizedBox());
      expect(raum, isNull);
    });

    testWidgets('Begrüßung im Kopfbereich: Raum von ihrer Unterkante bis '
        'zum unteren Rand', (tester) async {
      final (raum: raum, blaseUnten: unten) = await messe(tester, wizzyZeile());
      expect(unten, lessThanOrEqualTo(960 * 0.4), reason: 'im Kopfbereich');
      expect(raum, closeTo(960 - unten, 0.01));
    });

    testWidgets('der Systemrand unten kommt dazu (er liegt im Sheet, darf '
        'den Inhalt nicht verkleinern)', (tester) async {
      final (raum: raum, blaseUnten: unten) = await messe(
        tester,
        wizzyZeile(),
        systemRandUnten: 48,
      );
      expect(raum, closeTo(960 - unten + 48, 0.01));
    });

    testWidgets('Begrüßung weiter unten (Stickerbuch, Markt, Ligen): '
        'keine Begrenzung', (tester) async {
      final (raum: raum, blaseUnten: unten) = await messe(
        tester,
        wizzyZeile(ueber: 500),
      );
      expect(unten, greaterThan(960 * 0.4), reason: 'nicht im Kopfbereich');
      expect(raum, isNull);
    });

    testWidgets('verdeckte Begrüßung (Home hinter dem Stickerbuch im '
        'IndexedStack der Shell) zählt nicht', (tester) async {
      final (raum: raum, blaseUnten: unten) = await messe(
        tester,
        IndexedStack(
          index: 1,
          children: [wizzyZeile(), const SizedBox()],
        ),
      );
      expect(unten, lessThanOrEqualTo(960 * 0.4), reason: 'läge im Kopfbereich');
      expect(raum, isNull);
    });

    testWidgets('sichtbare Begrüßung im IndexedStack zählt', (tester) async {
      final (raum: raum, blaseUnten: unten) = await messe(
        tester,
        IndexedStack(
          index: 0,
          children: [wizzyZeile(), const SizedBox()],
        ),
      );
      expect(raum, closeTo(960 - unten, 0.01));
    });
  });

  // ---- Über der echten App -----------------------------------------------

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Startet die echte App-Wurzel in [groesse] mit einem Kind in Klasse 2
  /// (Häkchen nicht auf der Startstufe 1).
  Future<ProgressController> starteApp(WidgetTester tester, Size groesse) async {
    final controller = ProgressController(
      initialState: const ProgressState(lernstand: Lernstand(klasse: 2)),
    );
    addTearDown(controller.dispose);
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      LernolinoApp(
        soundBackend: backend,
        presetStore: tonStore,
        progressController: controller,
      ),
    );
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    return controller;
  }

  /// Öffnet den Eltern-Bereich wie ein Elternteil: langes Drücken auf den
  /// Lautsprecher-Knopf der Kopfleiste öffnet die Sperre (Issue #85 AP2),
  /// die gelöste Aufgabe das Sheet.
  Future<void> oeffneElternbereich(WidgetTester tester) async {
    await tester.longPress(find.byKey(tonKnopf).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(SperreKeys.dialog), findsOneWidget);
    expect(sheet(), findsNothing);
    await loeseSperre(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(sheet(), findsOneWidget);
  }

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP10/AP2 ($name dp): Über dem Home bleibt das Sheet unter Wizzys '
      'Begrüßung und nie ein Vollbild-Sheet; die Stufen-Knöpfe sind komplett '
      'im Sheet, (nach Scrollen) vollständig sichtbar und „Stufe 3“ wählt',
      (tester) async {
        final controller = await starteApp(tester, groesse);
        await oeffneElternbereich(tester);

        final sRect = tester.getRect(find.byKey(ElternKeys.sheet));
        final blase = tester.getRect(find.byType(WizzySprechblase));
        expect(blase.bottom, lessThanOrEqualTo(groesse.height * 0.4));
        expect(
          sRect.top,
          greaterThanOrEqualTo(blase.bottom - 0.5),
          reason: 'Sheet oben ${sRect.top}, Begrüßung unten ${blase.bottom}',
        );
        expect(
          sRect.bottom,
          closeTo(groesse.height, 0.5),
          reason: 'unten bündig',
        );
        expect(sRect.height, lessThan(groesse.height * 0.8));
        expect(
          tester.getRect(find.byType(HomeScreen)).overlaps(sRect),
          isTrue,
          reason: 'Das Sheet liegt über dem Home-Screen',
        );
        expect(
          tester.widget<ElternBereichSheet>(sheet()).maxHoehe,
          closeTo(sRect.height, 0.5),
          reason: 'Das Sheet ist genau so hoch wie der Raum unter der Begrüßung',
        );

        // Vier Stufen-Knöpfe im Sheet, Häkchen auf Stufe 2.
        expect(inSheet(find.byType(ElternStufeKnopf)), findsNWidgets(4));
        expect(inSheet(find.byIcon(Icons.check)), findsOneWidget);
        for (var stufe = 1; stufe <= 4; stufe++) {
          final r = tester.getRect(stufeTouch(stufe));
          expect(r.height, closeTo(72, 0.5), reason: '„Stufe $stufe“');
          expect(r.width, greaterThanOrEqualTo(72));
          // Im Sheet-Inhalt: zwischen dessen Ober- und Unterkante (im
          // Scroll-Inhalt, nicht nur im sichtbaren Ausschnitt).
          final inhalt = tester.getRect(find.byType(ElternBereichInhalt));
          expect(r.top, greaterThanOrEqualTo(inhalt.top - 0.5));
          expect(r.bottom, lessThanOrEqualTo(inhalt.bottom + 0.5));
        }

        // Sichtbar: entweder sofort (Inhalt passt) oder nach dem Scrollen.
        await tester.ensureVisible(stufeTouch(3));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final sichtbar = tester.getRect(stufeTouch(3));
        expect(
          sichtbar.top,
          greaterThanOrEqualTo(sRect.top - 0.5),
          reason: '„Stufe 3“ nach dem Scrollen vollständig im Sheet '
              '($sichtbar in $sRect)',
        );
        expect(sichtbar.bottom, lessThanOrEqualTo(sRect.bottom + 0.5));
        expect(stufeTouch(3).hitTestable(), findsOneWidget);

        await tester.tap(stufeTouch(3).hitTestable());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(controller.klasse, 3);
        expect(
          tester.widget<ElternStufeKnopf>(
            inSheet(
              find.byWidgetPredicate(
                (w) => w is ElternStufeKnopf && w.stufe == 3,
              ),
            ),
          ).ausgewaehlt,
          isTrue,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    '800x1280: Der Inhalt passt unter die Begrüßung – die Stufen-Knöpfe '
    'sind ohne Scrollen sichtbar; Griff und Titel stehen oben',
    (tester) async {
      await starteApp(tester, grossGeraet);
      await oeffneElternbereich(tester);
      final sRect = tester.getRect(find.byKey(ElternKeys.sheet));
      final griff = tester.getRect(inSheet(find.byKey(ElternKeys.griff)));
      expect(griff.top, closeTo(sRect.top + 20, 1));
      for (var stufe = 1; stufe <= 4; stufe++) {
        expect(stufeTouch(stufe).hitTestable(), findsOneWidget);
        expect(
          tester.getRect(stufeTouch(stufe)).bottom,
          lessThanOrEqualTo(grossGeraet.height + 0.5),
        );
      }
    },
  );

  testWidgets(
    'Im Stickerbuch (keine Begrüßung im Kopfbereich) bleibt das Sheet so '
    'hoch wie sein Inhalt: die Stufen-Knöpfe sind auf 600x960 ohne Scrollen '
    'sichtbar',
    (tester) async {
      await starteApp(tester, kleinGeraet);
      await tester.tap(
        find.byKey(const ValueKey<String>('touch-nav-buch')).hitTestable(),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await oeffneElternbereich(tester);
      final sRect = tester.getRect(find.byKey(ElternKeys.sheet));
      final inhalt = tester.getRect(find.byType(ElternBereichInhalt));
      final inhaltUnten = inhalt.bottom + BilderbuchMasse.elternPaddingUnten * 0.75;
      expect(inhaltUnten, closeTo(sRect.bottom, 1));
      expect(stufeTouch(3).hitTestable(), findsOneWidget);
      expect(
        tester.getRect(stufeTouch(3)).bottom,
        lessThanOrEqualTo(kleinGeraet.height + 0.5),
      );
    },
  );
}
