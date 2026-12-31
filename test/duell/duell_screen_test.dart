import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_scope.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/audio/sound_backend.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/duell/liga_screen.dart';
import 'package:lernolino/games/duell/runde.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/home_shell.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/duel/sieg_kreise.dart';
import 'package:lernolino/ui/screens/market/antwort_blase.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:material_ui/material_ui.dart';

/// Deterministischer Rng: `nextDouble` 0.0 → der Drache trifft immer,
/// 0.99 → er murmelt immer daneben (Trefferquote Holz-Liga: 0.35).
class _KonstanterRng implements math.Random {
  _KonstanterRng(this.doubleWert);

  final double doubleWert;

  @override
  double nextDouble() => doubleWert;

  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => doubleWert < 0.5;
}

/// Geseedeter Rng für Paar-Vergleiche (AP3): Die Aufgaben hängen allein vom
/// [seed] ab (der Generator zieht nur `nextInt`), der Treffer-Wurf des
/// Drachen (`nextDouble`) vom festen [treffer]-Wert. Zwei Duells mit gleichem
/// [seed] stellen also dieselben Aufgaben – einmal mit Funkis Treffer nach
/// Time-out, einmal mit seinem Murmeln.
class _SeedRng implements math.Random {
  _SeedRng(this.seed, {required this.treffer}) : _inner = math.Random(seed);

  final int seed;
  final double treffer;
  final math.Random _inner;

  @override
  double nextDouble() => treffer;

  @override
  int nextInt(int max) => _inner.nextInt(max);

  @override
  bool nextBool() => _inner.nextBool();
}

/// Asset-Pfad eines Bild-Widgets (`Image.asset`, ggf. in einer `ResizeImage`).
String? _assetVon(Image image) {
  final provider = image.image;
  if (provider is AssetImage) return provider.assetName;
  if (provider is ResizeImage && provider.imageProvider is AssetImage) {
    return (provider.imageProvider as AssetImage).assetName;
  }
  return null;
}

/// Funkis Bedenkzeit in Klasse [klasse], Liga [ligaIndex] – über die Formel
/// abgelesen statt fest eingeschrieben (Issue 9 AP1:
/// `max(8 s, [12, 12, 14, 18][Stufe − 1] − Liga)`: Klasse 1 in der Holz-Liga
/// 12 s, Klasse 4 in der Gold-Liga 15 s; vorher 8 s bzw. 3,5 s).
double funkiZeit(int klasse, int ligaIndex) =>
    DuellRunde.drachenVerzoegerung(klasse: klasse, ligaIndex: ligaIndex);

/// Ganze Sekunden, die nach dem Start eines Duells (0,3 s Anlauf beim Pumpen
/// des Screens) vergehen müssen, bis von Funkis Bedenkzeit noch etwa [rest]
/// Sekunden übrig sind (Klasse 1, Holz-Liga, 0,7 s Rest: 11 s).
int sekundenBisRest(double rest, {int klasse = 1, int ligaIndex = 0}) =>
    (funkiZeit(klasse, ligaIndex) - 0.3 - rest).round();

/// Widget-Tests des Blitz-Rechen-Duells (N12): Erreichbarkeit über den
/// Home-Screen, Arena mit Drache und Antwort-Bubbles, falsche Antwort kostet
/// die Aufgabe und wird wie Funkis Treffer nach Time-out dargestellt (AP3),
/// Drache antwortet verzögert eigenständig, Rundenende mit XP und
/// Liga-Progression inkl. Aufstieg/Urkunde über lib/progress.
void main() {
  ProgressController controller = ProgressController();

  const dracheKey = ValueKey<String>('duell-drache');
  const dracheDenktKey = ValueKey<String>('duell-drache-denkt');
  const dracheWahlKey = ValueKey<String>('duell-drache-wahl');
  const lobKey = ValueKey<String>('duell-lob');
  const spruchKey = ValueKey<String>('duell-spruch');
  const kindSterneKey = ValueKey<String>('duell-kind-sterne');
  const dracheSterneKey = ValueKey<String>('duell-drache-sterne');

  /// Funkis Grafik im Screen (`drache_denkt` / `drache` / `drache_freut`).
  String? funkiBild(WidgetTester tester) => _assetVon(
    tester.widget<Image>(
      find.descendant(of: find.byKey(dracheKey), matching: find.byType(Image)),
    ),
  );

  /// Die Antwort-Blase [index] (Widget unter `duell-antwort-<index>`).
  AntwortBlase blase(WidgetTester tester, int index) =>
      tester.widget<AntwortBlase>(
        find.descendant(
          of: find.byKey(ValueKey<String>('duell-antwort-$index')),
          matching: find.byType(AntwortBlase),
        ),
      );

  /// Gefüllte Sterne (Grafik `stern`) einer Spielerkarte.
  int gefuellteSterne(WidgetTester tester, Key schluessel) => find
      .descendant(
        of: find.byKey(schluessel),
        matching: find.byWidgetPredicate(
          (w) => w is Image && _assetVon(w) == BilderbuchAssets.stern,
        ),
      )
      .evaluate()
      .length;

  /// Der sichtbare Zustand der Verlust-Darstellung (AP3): Funkis Grafik und
  /// Blase, Bänder, Sterne und der Zustand der Antwort-Blasen. Muss nach
  /// einer falschen Antwort genau so aussehen wie nach Funkis Treffer nach
  /// Time-out.
  Map<String, Object?> verlustAnsicht(WidgetTester tester, DuellRunde duell) {
    final wahlTexte = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byKey(dracheWahlKey),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data)
        .toList();
    return <String, Object?>{
      'funki': funkiBild(tester),
      'denkt': find.byKey(dracheDenktKey).evaluate().length,
      'wahl': find.byKey(dracheWahlKey).evaluate().length,
      'wahlTexte': wahlTexte,
      'lob': find.byKey(lobKey).evaluate().length,
      'spruch': find.byKey(spruchKey).evaluate().length,
      'hinweis': find.byKey(DuellKeys.hinweis).evaluate().length,
      'hinweisText': find.text(DuellTexte.hinweis).evaluate().length,
      'sterneKind': gefuellteSterne(tester, kindSterneKey),
      'sterneFunki': gefuellteSterne(tester, dracheSterneKey),
      'blasen': <Object?>[
        for (var i = 0; i < duell.aufgabe!.optionen.length; i++)
          (blase(tester, i).enabled, blase(tester, i).falschGetippt),
      ],
      'phase': duell.phase,
      'aufgabe': duell.aufgabe!.zauberspruch,
      'dracheWahl': duell.dracheWahl,
      'kindSterne': duell.kindSterne,
      'dracheSterne': duell.dracheSterne,
    };
  }

  /// Lässt [sekunden] in 1-s-Schritten vergehen (ohne Zeitsprung über
  /// [DuellScreen.zeitsprungSchwelle]).
  Future<void> warteSekunden(WidgetTester tester, int sekunden) async {
    for (var i = 0; i < sekunden; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  }

  /// Pumpt einen frischen Screen für [duell] (eigener Key, damit kein
  /// früherer Screen-Zustand wiederverwendet wird).
  Future<void> pumpeFrisch(WidgetTester tester, DuellRunde duell) async {
    await tester.pumpWidget(
      ProgressScope(
        controller: controller,
        child: MaterialApp(
          home: DuellScreen(key: UniqueKey(), runde: duell),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Beendet das Duell als Sieg des Kindes (5 richtige in Folge) und feiert
  /// bis zum Rundenende-Overlay.
  Future<void> spieleSieg(WidgetTester tester, DuellRunde duell) async {
    while (duell.phase != DuellPhase.abgeschlossen) {
      duell.phase == DuellPhase.frage
          ? duell.debugAntworteRichtig()
          : duell.tick(DuellRunde.erfolgDauer);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 200));
  }

  Future<DuellRunde> pumpe(
    WidgetTester tester, {
    DuellRunde? duell,
    ProgressController? progress,
    int klasse = 1,
    int ligaIndex = 0,
    math.Random? rng,
  }) async {
    final eigenes =
        duell ??
        DuellRunde(
          klasse: klasse,
          ligaIndex: ligaIndex,
          rng: rng ?? _KonstanterRng(0.99),
          antwortMelder: (progress ?? controller).erfasseMatheAntwort,
        );
    await tester.pumpWidget(
      ProgressScope(
        controller: progress ?? controller,
        child: MaterialApp(home: DuellScreen(runde: eigenes)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return eigenes;
  }

  setUp(() {
    controller = ProgressController();
    addTearDown(controller.dispose);
  });

  testWidgets('Start: Arena mit Funki, Spruch, 3 Bubbles und Liga-Badge', (
    tester,
  ) async {
    final duell = await pumpe(tester);

    // AP7 (Entwurf 07_rechen_duell): kein Titel mehr – das Liga-Badge der
    // Kopfleiste nennt die Liga und öffnet die Übersicht.
    expect(
      find.byKey(const ValueKey<String>('duell-liga-info')),
      findsOneWidget,
    );
    expect(
      find.text('Holz-Liga'),
      findsOneWidget,
      reason: 'Start in der Holz-Liga',
    );
    expect(
      find.text('Blitz-Rechen-Duell'),
      findsNothing,
      reason: 'Der Titel des alten Look ist seit AP7 weg',
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('duell-zauberspruch')),
        matching: find.text(duell.aufgabe!.zauberspruch),
      ),
      findsOneWidget,
      reason: 'Der Spruch des gemeinsamen Generators steht im Band',
    );
    for (var i = 0; i < duell.aufgabe!.optionen.length; i++) {
      expect(find.byKey(ValueKey<String>('duell-antwort-$i')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey<String>('duell-drache')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('duell-kind-sterne')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('duell-drache-sterne')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('duell-punkte')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('duell-streak')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('duell-drache-wahl')),
      findsNothing,
      reason: 'Der Drache hat noch nicht getippt',
    );
  });

  testWidgets(
    'Falsche Antwort: Funki holt den Stern, dargestellt wie nach Time-out (AP3)',
    (tester) async {
      final duell = await pumpe(tester); // Funki murmelt immer daneben
      final frage = duell.aufgabe!;
      final falschIndex = frage.optionen.indexOf(
        frage.optionen.firstWhere((o) => o != frage.antwort),
      );
      final richtigIndex = frage.optionen.indexOf(frage.antwort);

      await tester.tap(
        find.byKey(ValueKey<String>('duell-antwort-$falschIndex')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      // Die Aufgabe ist sofort an Funki gegangen …
      expect(duell.phase, DuellPhase.drache);
      expect(duell.dracheSterne, 1);
      expect(duell.kindSterne, 0);
      expect(duell.punkte, 0, reason: 'Kein Punktabzug');

      // … und sieht aus wie sein Treffer nach Time-out: `drache_freut`, Blase
      // „Ich hab’s! N“, Lob-Band, Stern bei Funki – kein Hinweis, kein Wobble.
      expect(funkiBild(tester), BilderbuchAssets.dracheFreut);
      expect(find.byKey(dracheDenktKey), findsNothing);
      expect(find.byKey(dracheWahlKey), findsOneWidget);
      expect(
        find.text(DuellTexte.dracheRichtig(frage.antwort)),
        findsOneWidget,
      );
      expect(find.byKey(lobKey), findsOneWidget);
      expect(find.byKey(spruchKey), findsNothing);
      expect(find.byKey(DuellKeys.hinweis), findsNothing);
      expect(find.text(DuellTexte.hinweis), findsNothing);
      expect(gefuellteSterne(tester, dracheSterneKey), 1);
      expect(gefuellteSterne(tester, kindSterneKey), 0);
      expect(find.byIcon(Icons.close), findsNothing, reason: 'Kein rotes X');

      // Antwort-Blasen gesperrt: kein Wobble, keine orange Markierung.
      for (var i = 0; i < frage.optionen.length; i++) {
        expect(blase(tester, i).enabled, isFalse, reason: 'Blase $i gesperrt');
        expect(
          blase(tester, i).falschGetippt,
          isFalse,
          reason: 'Blase $i wackelt nicht',
        );
      }

      // Tipp auf die richtige Blase während der Verlust-Animation: ohne Wirkung.
      await tester.tap(
        find.byKey(ValueKey<String>('duell-antwort-$richtigIndex')),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(duell.kindSterne, 0, reason: 'Kein Stern nach dem Fehlertipp');
      expect(duell.versuche, 1, reason: 'Der gesperrte Tipp ist kein Versuch');
      expect(duell.phase, DuellPhase.drache);

      // Nach dem kurzen Feiern: nächste Aufgabe, Blasen wieder frei.
      await tester.pump(const Duration(milliseconds: 1500));
      expect(duell.phase, DuellPhase.frage);
      expect(duell.level, 2);
      expect(duell.aufgabe, isNot(same(frage)));
      expect(funkiBild(tester), BilderbuchAssets.dracheDenkt);
      for (var i = 0; i < duell.aufgabe!.optionen.length; i++) {
        expect(blase(tester, i).enabled, isTrue, reason: 'Blase $i frei');
      }
    },
  );

  testWidgets(
    'Verlust nach falscher Antwort und nach Time-out: derselbe sichtbare '
    'Zustand (AP3)',
    (tester) async {
      // Gleicher Seed → dieselbe Aufgabe. Erst verliert das Kind die Aufgabe
      // durch Funkis Treffer nach Time-out, dann (frischer Screen) durch eine
      // falsche Antwort – beide Ansichten müssen übereinstimmen.
      final perZeit = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _SeedRng(11, treffer: 0.0), // Funki trifft immer
        antwortMelder: controller.erfasseMatheAntwort,
      );
      await pumpeFrisch(tester, perZeit);
      await warteSekunden(tester, sekundenBisRest(0));
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        perZeit.phase,
        DuellPhase.drache,
        reason: 'Time-out: Funki trifft',
      );
      final nachZeit = verlustAnsicht(tester, perZeit);

      final perFehler = DuellRunde(
        klasse: 1,
        ligaIndex: 0,
        rng: _SeedRng(11, treffer: 0.99), // Funki murmelt immer daneben
        antwortMelder: controller.erfasseMatheAntwort,
      );
      await pumpeFrisch(tester, perFehler);
      final frage = perFehler.aufgabe!;
      expect(
        frage.zauberspruch,
        perZeit.aufgabe!.zauberspruch,
        reason: 'Voraussetzung: dieselbe Aufgabe',
      );
      final falschIndex = frage.optionen.indexOf(
        frage.optionen.firstWhere((o) => o != frage.antwort),
      );
      await tester.tap(
        find.byKey(ValueKey<String>('duell-antwort-$falschIndex')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(perFehler.phase, DuellPhase.drache);

      expect(verlustAnsicht(tester, perFehler), nachZeit);
    },
  );

  testWidgets(
    'Funki murmelt daneben: dieselbe Aufgabe ohne Hinweis, das Kind tippt in '
    'Ruhe richtig',
    (tester) async {
      final duell = await pumpe(tester, rng: _KonstanterRng(0.99));
      final frage = duell.aufgabe!;
      await warteSekunden(tester, sekundenBisRest(0) + 1);
      expect(
        find.byKey(dracheWahlKey),
        findsOneWidget,
        reason: 'Funki hat getippt (murmelt daneben)',
      );
      expect(
        tester
            .widget<Text>(
              find.descendant(
                of: find.byKey(dracheWahlKey),
                matching: find.byType(Text),
              ),
            )
            .data,
        DuellTexte.dracheMurmelt(duell.dracheWahl!),
      );
      expect(duell.phase, DuellPhase.frage, reason: 'Das Kind rechnet weiter');
      expect(duell.aufgabe, same(frage));
      expect(duell.dracheSterne, 0);
      expect(funkiBild(tester), BilderbuchAssets.drache);
      expect(find.byKey(DuellKeys.hinweis), findsNothing);
      for (var i = 0; i < frage.optionen.length; i++) {
        expect(
          blase(tester, i).enabled,
          isTrue,
          reason: 'Blase $i bleibt frei',
        );
      }

      await tester.tap(
        find.byKey(
          ValueKey<String>(
            'duell-antwort-${frage.optionen.indexOf(frage.antwort)}',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(duell.kindSterne, 1);
      expect(find.byKey(lobKey), findsOneWidget);
    },
  );

  testWidgets(
    'Falsche Antwort nach Funkis Murmeln kostet ebenfalls die Aufgabe (AP3)',
    (tester) async {
      final duell = await pumpe(tester, rng: _KonstanterRng(0.99));
      final frage = duell.aufgabe!;
      await warteSekunden(tester, sekundenBisRest(0) + 1);
      expect(
        duell.phase,
        DuellPhase.frage,
        reason: 'Funki hat daneben getippt',
      );

      final falschIndex = frage.optionen.indexOf(
        frage.optionen.firstWhere((o) => o != frage.antwort),
      );
      await tester.tap(
        find.byKey(ValueKey<String>('duell-antwort-$falschIndex')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      expect(duell.phase, DuellPhase.drache);
      expect(duell.dracheSterne, 1, reason: 'Auch jetzt holt Funki den Stern');
      expect(duell.kindSterne, 0);
      expect(funkiBild(tester), BilderbuchAssets.dracheFreut);
      // Funki korrigiert sich: Seine Blase nennt jetzt die richtige Antwort.
      expect(
        find.text(DuellTexte.dracheRichtig(frage.antwort)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(dracheWahlKey),
          matching: find.textContaining('vielleicht'),
        ),
        findsNothing,
      );
      expect(find.byKey(DuellKeys.hinweis), findsNothing);
    },
  );

  testWidgets(
    'Antwort-Blasen bündig mit dem Spruch-Band (40 außen, 18 nur zwischen den Blasen)',
    (tester) async {
      // Zielgröße 800×1280 (Maßstab 1).
      tester.view.physicalSize = const Size(1600, 2560);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      final duell = await pumpe(tester);
      final optionen = duell.aufgabe!.optionen;

      final band = tester.getRect(
        find
            .descendant(
              of: find.byKey(const ValueKey<String>('duell-spruch')),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(band.left, closeTo(40, 1), reason: 'Spruch-Band 40 außen');
      expect(band.right, closeTo(760, 1));

      Rect? vorherige;
      for (var i = 0; i < optionen.length; i++) {
        final r = tester.getRect(
          find.byKey(ValueKey<String>('touch-antwort-duell-$i')),
        );
        expect(r.height, closeTo(128, 1), reason: 'Blase $i 128 hoch');
        if (i == 0) {
          expect(
            r.left,
            closeTo(band.left, 1),
            reason: 'Erste Blase bündig mit dem Band',
          );
        } else {
          expect(
            r.left - vorherige!.right,
            closeTo(18, 1),
            reason: 'Lücke 18 nur zwischen den Blasen',
          );
          expect(
            r.width,
            closeTo(vorherige.width, 0.5),
            reason: 'Blasen gleich breit',
          );
        }
        if (i == optionen.length - 1) {
          expect(
            r.right,
            closeTo(band.right, 1),
            reason: 'Letzte Blase bündig mit dem Band',
          );
        }
        vorherige = r;
      }
    },
  );

  testWidgets('Der Drache antwortet verzögert eigenständig (N12-1)', (
    tester,
  ) async {
    final duell = await pumpe(tester, rng: _KonstanterRng(0.1));
    final frage = duell.aufgabe!;

    // Kurz vor der Drachen-Verzögerung (Klasse 1, Holz: 12 s, Issue 9 AP1)
    // noch nichts.
    await warteSekunden(tester, sekundenBisRest(0.7));
    expect(
      find.byKey(const ValueKey<String>('duell-drache-wahl')),
      findsNothing,
    );

    await warteSekunden(tester, 2);
    expect(
      find.byKey(const ValueKey<String>('duell-drache-wahl')),
      findsOneWidget,
    );
    expect(
      find.text('${frage.antwort}'),
      findsWidgets,
      reason: 'Der Drache zeigt seine richtige Antwort an',
    );
    expect(duell.dracheSterne, 1, reason: 'Der Stern geht an den Drachen');
  });

  testWidgets(
    'Sieg: Rundenende mit Sternen, Punkten, XP und Fortschritt (N12-2)',
    (tester) async {
      final duell = await pumpe(tester);
      await spieleSieg(tester, duell);

      expect(
        find.byKey(const ValueKey<String>('duell-rundenende')),
        findsOneWidget,
      );
      expect(find.text('Duell gewonnen!'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('duell-xp')), findsNWidgets(1));
      expect(controller.xp, 3, reason: '3 XP je Sieg über lib/progress');
      expect(controller.duellSiege, 1, reason: 'Der Sieg zählt für die Liga');
      expect(controller.duellUrkunden, 0, reason: 'Erst 1 von 3 Siegen');
      expect(
        duell.ergebnis!.punkte,
        90,
        reason: '10+10+20+20+30 mit Streak ×2/×3',
      );
      // Der Punktestand steht im Badge der Arena und in der Zusammenfassung.
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('duell-punkte-endergebnis')),
            )
            .data,
        '90 Punkte',
      );
    },
  );

  testWidgets('Aufstieg nach 3 Siegen: Urkunde frei, Liga Bronze (N12-3)', (
    tester,
  ) async {
    final fortgeschritten = ProgressController(
      initialState: const ProgressState(duellSiege: 2),
    );
    addTearDown(fortgeschritten.dispose);
    final duell = await pumpe(tester, progress: fortgeschritten);
    await spieleSieg(tester, duell);

    expect(
      fortgeschritten.duellSiege,
      0,
      reason: 'Nach dem Aufstieg neu zählen',
    );
    expect(fortgeschritten.duellLiga, 1, reason: 'Aufstieg Holz → Bronze');
    expect(
      fortgeschritten.duellUrkunden,
      1,
      reason: 'Holz-Urkunde freigeschaltet',
    );
    expect(
      find.byKey(const ValueKey<String>('duell-aufstieg')),
      findsOneWidget,
    );
    expect(find.text('Aufstieg zur Bronze-Liga!'), findsOneWidget);
    expect(find.text('Neue Urkunde: Holz-Urkunde'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('duell-urkunde')), findsOneWidget);
  });

  testWidgets('Niederlage: freundlich, ohne XP- oder Ligaverlust (N12-1)', (
    tester,
  ) async {
    final duell = await pumpe(tester, rng: _KonstanterRng(0.1));
    // Der Drache trifft immer: 5mal tippen lassen, Duell ist verloren.
    for (var i = 0; i < 5; i++) {
      duell.tick(funkiZeit(1, 0));
      await tester.pump(const Duration(milliseconds: 50));
      duell.tick(DuellRunde.erfolgDauer);
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(duell.phase, DuellPhase.abgeschlossen);
    expect(duell.ergebnis!.sieg, isFalse);
    await tester.pump(const Duration(milliseconds: 200));

    expect(
      find.byKey(const ValueKey<String>('duell-rundenende')),
      findsOneWidget,
    );
    expect(find.text('Knapp!'), findsOneWidget);
    expect(controller.xp, 0, reason: 'Keine Bestrafung, aber kein Sieg-XP');
    expect(controller.duellSiege, 0);
  });

  testWidgets(
    'Liga-Übersicht: vier Ligen mit Urkunden, zurück ins Duell (N12-3)',
    (tester) async {
      await pumpe(tester);

      await tester.tap(find.byKey(const ValueKey<String>('duell-liga-info')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 300));
      // AP8 (Entwurf 08_ligen): Titel „Ligen“, die aktuelle Liga zeigt ihre
      // Sieg-Kreise und „Spielen“, die höheren Ligen „Noch gesperrt“.
      expect(find.text('Ligen'), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        expect(find.byKey(ValueKey<String>('liga-karte-$i')), findsOneWidget);
        expect(find.byKey(ValueKey<String>('liga-urkunde-$i')), findsOneWidget);
      }
      expect(
        find.text('Noch gesperrt'),
        findsNWidgets(3),
        reason: 'Holz ist aktuell – Bronze, Silber und Gold sind gesperrt',
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('liga-karte-0')),
          matching: find.byType(SiegKreise),
        ),
        findsOneWidget,
        reason: 'Aktuelle Liga zeigt den Sieg-Fortschritt',
      );
      expect(find.text('Noch 3 Siege bis zur Holz-Urkunde!'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('liga-zurueck')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byType(DuellScreen),
        findsOneWidget,
        reason: 'Zurück im Duell',
      );
    },
  );

  testWidgets('Erreichbar über den Home-Screen und wieder zurück (N12-1)', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeShell()));
    await tester.pump(const Duration(milliseconds: 300));

    final einstieg = find.byKey(const ValueKey<String>('home-duell'));
    expect(einstieg, findsOneWidget);
    expect(tester.getRect(einstieg).height, greaterThanOrEqualTo(48));

    await tester.tap(einstieg);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.byType(DuellScreen),
      findsOneWidget,
      reason: 'Der Spiel-Screen ist offen',
    );

    await tester.tap(find.byKey(const ValueKey<String>('duell-zurueck')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.byKey(const ValueKey<String>('home-duell')),
      findsOneWidget,
      reason: 'Zurück am Home-Screen',
    );
  });

  // muenzrakete-#11-Standard (beide Zielgerät-Auflösungen, Portrait): keine
  // Überlappung/kein Überlauf, Touch-Targets ≥ 48 dp.
  for (final groesse in <Size>[const Size(600, 960), const Size(800, 1280)]) {
    testWidgets(
      'UI-Standard ${groesse.width}×${groesse.height} dp: kein Überlauf, '
      'Touch-Targets ≥ 48 dp',
      (tester) async {
        tester.view.physicalSize = groesse * 2;
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);

        final duell = await pumpe(tester);
        expect(
          tester.takeException(),
          isNull,
          reason: 'Kein Überlauf/keine Überlappung',
        );

        final zurueck = tester.getRect(
          find.byKey(const ValueKey<String>('duell-zurueck')),
        );
        expect(zurueck.width, greaterThanOrEqualTo(48));
        expect(zurueck.height, greaterThanOrEqualTo(48));

        final ligaInfo = tester.getRect(
          find.byKey(const ValueKey<String>('duell-liga-info')),
        );
        expect(ligaInfo.width, greaterThanOrEqualTo(48));
        expect(ligaInfo.height, greaterThanOrEqualTo(48));

        final spruch = tester.getRect(
          find.byKey(const ValueKey<String>('duell-spruch')),
        );
        expect(spruch.left, greaterThanOrEqualTo(0));
        expect(spruch.right, lessThanOrEqualTo(groesse.width));

        // Alle Antwort-Bubbles sind große Touch-Targets im Bildschirm und
        // überlappen das Spruch-Band nicht (≥ 72 dp hoch, Entwurf Abschnitt 4).
        final anzahl = duell.aufgabe!.optionen.length;
        for (var i = 0; i < anzahl; i++) {
          final blase = tester.getRect(
            find.byKey(ValueKey<String>('duell-antwort-$i')),
          );
          expect(
            blase.width,
            greaterThanOrEqualTo(48),
            reason: 'Blase $i Breite',
          );
          expect(
            blase.height,
            greaterThanOrEqualTo(48),
            reason: 'Blase $i Höhe',
          );
          expect(blase.bottom, lessThanOrEqualTo(groesse.height));
          expect(
            blase.overlaps(spruch),
            isFalse,
            reason: 'Blase $i überlappt das Spruch-Band nicht',
          );
        }

        // Stand-Zeile bleibt innerhalb des Bildschirms.
        final punkte = tester.getRect(
          find.byKey(const ValueKey<String>('duell-punkte')),
        );
        expect(punkte.top, greaterThanOrEqualTo(0));
        expect(punkte.bottom, lessThanOrEqualTo(groesse.height));
      },
    );

    testWidgets(
      'Liga-Badge ${groesse.width}×${groesse.height}: die Ink-Fläche füllt '
      'das 72-dp-Touch-Ziel, ober- und unterhalb des Bandes ist tappbar',
      (tester) async {
        tester.view.physicalSize = groesse * 2;
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);

        await pumpe(tester);
        final touch = find.byKey(touchKey('liga-info'));
        expect(touch, findsOneWidget);
        final flaeche = tester.getRect(touch);
        expect(
          flaeche.height,
          greaterThanOrEqualTo(BilderbuchMasse.touchMin),
          reason: 'Touch-Ziel touch-liga-info Höhe',
        );
        expect(
          flaeche.width,
          greaterThanOrEqualTo(BilderbuchMasse.touchMin),
          reason: 'Touch-Ziel touch-liga-info Breite',
        );

        // Die tatsächlich tappbare Fläche ist das InkWell unter dem Key – es
        // muss das ganze Touch-Ziel ausfüllen, nicht nur das 60-dp-Band.
        final ink = tester.getRect(
          find.descendant(of: touch, matching: find.byType(InkWell)),
        );
        expect(
          ink.height,
          greaterThanOrEqualTo(BilderbuchMasse.touchMin),
          reason:
              'Ink-Fläche des Liga-Badges ist zu klein (Höhe ${ink.height})',
        );
        expect(ink.top, moreOrLessEquals(flaeche.top, epsilon: 0.01));
        expect(ink.bottom, moreOrLessEquals(flaeche.bottom, epsilon: 0.01));

        // Das Band bleibt im Entwurfsmaß (60 dp · Skala) und sitzt zentriert.
        final band = tester.getRect(
          find.byKey(const ValueKey<String>('duell-liga')),
        );
        expect(band.height, lessThan(flaeche.height));
        expect(
          band.center.dy,
          moreOrLessEquals(flaeche.center.dy, epsilon: 0.01),
        );

        // Ein Tipp im Rand oberhalb des Bandes öffnet die Liga-Übersicht.
        expect(band.top - flaeche.top, greaterThanOrEqualTo(2));
        await tester.tapAt(Offset(flaeche.center.dx, flaeche.top + 1));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.byType(LigaScreen),
          findsOneWidget,
          reason: 'Auch der Rand der Touch-Fläche ist tappbar',
        );
      },
    );

    testWidgets(
      'UI-Standard ${groesse.width}×${groesse.height} dp im Rundenende mit '
      'Aufstieg: Knöpfe ≥ 48 dp, keine Überlappung',
      (tester) async {
        tester.view.physicalSize = groesse * 2;
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);

        final fortgeschritten = ProgressController(
          initialState: const ProgressState(duellSiege: 2),
        );
        addTearDown(fortgeschritten.dispose);
        final duell = await pumpe(tester, progress: fortgeschritten);
        await spieleSieg(tester, duell);
        expect(tester.takeException(), isNull);

        for (final schluessel in <String>['duell-nochmal', 'duell-fertig']) {
          final knopf = tester.getRect(
            find.byKey(ValueKey<String>(schluessel)),
          );
          expect(
            knopf.width,
            greaterThanOrEqualTo(48),
            reason: '$schluessel Breite',
          );
          expect(
            knopf.height,
            greaterThanOrEqualTo(48),
            reason: '$schluessel Höhe',
          );
          expect(knopf.bottom, lessThanOrEqualTo(groesse.height));
        }
        final urkunde = tester.getRect(
          find.byKey(const ValueKey<String>('duell-urkunde')),
        );
        expect(urkunde.top, greaterThanOrEqualTo(0));
        expect(urkunde.bottom, lessThanOrEqualTo(groesse.height));
      },
    );
  }

  group('AP7: Drache wartet nach Rückkehr aus dem Hintergrund', () {
    /// Setzt den App-Lifecycle am Testende zuverlässig zurück auf `resumed`,
    /// damit kein nachfolgender Test im Zustand `paused` startet.
    void resetLifecycleNachTest(WidgetTester tester) {
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
    }

    testWidgets(
      '30 s Hintergrund bei kurzer Restzeit (0,7 s): Drache antwortet weder '
      'im Hintergrund noch vor 2 s nach Rückkehr, danach normal',
      (tester) async {
        resetLifecycleNachTest(tester);
        // Klasse 1, Holz-Liga: 12 s Bedenkzeit (Issue 9 AP1); Funki trifft
        // immer (0.0).
        final duell = await pumpe(tester, rng: _KonstanterRng(0.0));
        // Nach pumpe (0,3 s) + 11 s sind nur noch 0,7 s übrig.
        await warteSekunden(tester, sekundenBisRest(0.7));
        expect(duell.dracheRest, closeTo(0.7, 0.05));
        expect(duell.dracheWahl, isNull);

        // App geht in den Hintergrund und bleibt dort 30 s.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump(const Duration(seconds: 30));
        expect(
          duell.dracheWahl,
          isNull,
          reason: 'Während des Hintergrunds darf der Drache nicht antworten',
        );
        expect(duell.phase, DuellPhase.frage);
        expect(duell.dracheSterne, 0);

        // Rückkehr in den Vordergrund.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(
          duell.dracheRest,
          closeTo(DuellScreen.mindestWartezeitNachRueckkehr, 0.01),
          reason: 'Restzeit wurde auf mindestens 2 s angehoben',
        );
        expect(
          find.byKey(dracheWahlKey),
          findsNothing,
          reason: 'Unmittelbar nach Rückkehr keine Antwort des Drachen',
        );

        // Nach 1,9 s nach Rückkehr: immer noch keine Antwort.
        await tester.pump(const Duration(milliseconds: 1900));
        expect(
          find.byKey(dracheWahlKey),
          findsNothing,
          reason: 'Vor Ablauf von 2 s antwortet der Drache nicht',
        );
        expect(duell.phase, DuellPhase.frage);

        // Erst nach mindestens 2 s (hier 2,1 s) antwortet der Drache normal.
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byKey(dracheWahlKey), findsOneWidget);
        expect(duell.phase, DuellPhase.drache);
        expect(duell.dracheSterne, 1);
      },
    );

    testWidgets(
      '30 s Hintergrund bei langer Restzeit (10,7 s): verbleibende Zeit bleibt '
      'erhalten (wird nicht auf 2 s verkürzt)',
      (tester) async {
        resetLifecycleNachTest(tester);
        final duell = await pumpe(tester, rng: _KonstanterRng(0.0));
        await warteSekunden(tester, 1);
        // 12 s Bedenkzeit − 0,3 s Anlauf − 1 s.
        final rest = funkiZeit(1, 0) - 1.3;
        expect(duell.dracheRest, closeTo(rest, 0.05));

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump(const Duration(seconds: 30));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(duell.dracheRest, closeTo(rest, 0.05));

        await warteSekunden(tester, rest.floor());
        expect(
          find.byKey(dracheWahlKey),
          findsNothing,
          reason: 'Noch 0,7 s übrig – keine Verkürzung auf 2 s',
        );
        await warteSekunden(tester, 1);
        expect(find.byKey(dracheWahlKey), findsOneWidget);
        expect(duell.dracheSterne, 1);
      },
    );

    testWidgets(
      'Android-Lifecycle-Kette ohne Frames im Hintergrund (binding.delayed '
      '30 s, Klasse 4 Gold-Liga mit 0,5 s Rest): mindestens 2 s Wartezeit',
      (tester) async {
        resetLifecycleNachTest(tester);
        // Klasse 4, Gold-Liga: mit 15 s die längste Bedenkzeit (Issue 9 AP1).
        final duell = await pumpe(
          tester,
          klasse: 4,
          ligaIndex: 3,
          rng: _KonstanterRng(0.0),
        );
        // Nach pumpe (0,3 s) + 14,2 s sind nur noch 0,5 s übrig.
        await warteSekunden(tester, sekundenBisRest(0.7, klasse: 4, ligaIndex: 3));
        await tester.pump(const Duration(milliseconds: 200));
        expect(duell.dracheRest, closeTo(0.5, 0.05));

        // Echte Android-Reihenfolge: inactive → hidden → paused, 30 s ohne
        // einen einzigen Frame, dann hidden → inactive → resumed.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.binding.delayed(const Duration(seconds: 30));
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        expect(duell.dracheWahl, isNull);
        expect(duell.dracheRest, closeTo(2.0, 0.01));

        await tester.pump(const Duration(milliseconds: 1950));
        expect(
          find.byKey(dracheWahlKey),
          findsNothing,
          reason: 'Auch in Klasse 4 Gold-Liga mindestens 2 s nach Rückkehr',
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byKey(dracheWahlKey), findsOneWidget);
        expect(duell.dracheSterne, 1);
      },
    );

    testWidgets(
      'Kurze Unterbrechung (inactive → 0,5 s → resumed) bei 0,2 s Rest: '
      'sichert trotzdem mindestens 2 s',
      (tester) async {
        resetLifecycleNachTest(tester);
        final duell = await pumpe(tester, rng: _KonstanterRng(0.0));
        await warteSekunden(tester, sekundenBisRest(0.7));
        await tester.pump(const Duration(milliseconds: 500));
        expect(duell.dracheRest, closeTo(0.2, 0.05));

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump(const Duration(milliseconds: 500));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        await tester.pump(const Duration(milliseconds: 1900));
        expect(find.byKey(dracheWahlKey), findsNothing);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byKey(dracheWahlKey), findsOneWidget);
      },
    );

    testWidgets(
      'Wiederholtes Pausieren sichert bei jeder Rückkehr erneut mindestens 2 s',
      (tester) async {
        resetLifecycleNachTest(tester);
        final duell = await pumpe(tester, rng: _KonstanterRng(0.0));
        await warteSekunden(tester, sekundenBisRest(0.7));
        expect(duell.dracheRest, closeTo(0.7, 0.05));

        // Erster Ausflug in den Hintergrund.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump(const Duration(seconds: 20));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1500));
        expect(duell.dracheRest, closeTo(0.5, 0.05));
        expect(find.byKey(dracheWahlKey), findsNothing);

        // Zweiter Ausflug in den Hintergrund, bevor Funki tippen konnte.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump(const Duration(seconds: 15));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1900));
        expect(
          find.byKey(dracheWahlKey),
          findsNothing,
          reason: 'Auch nach dem zweiten Hintergrund mindestens 2 s Wartezeit',
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byKey(dracheWahlKey), findsOneWidget);
      },
    );

    testWidgets(
      'Doppeltes resumed ohne vorherige Pause verlängert die Restzeit nicht',
      (tester) async {
        resetLifecycleNachTest(tester);
        final duell = await pumpe(tester, rng: _KonstanterRng(0.0));
        await warteSekunden(tester, sekundenBisRest(0.7));
        expect(duell.dracheRest, closeTo(0.7, 0.05));

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(
          duell.dracheRest,
          closeTo(0.7, 0.05),
          reason: 'Ohne echte Pause bleibt die Restzeit unverändert',
        );
      },
    );

    testWidgets(
      'Ticker-Klemmung: ungemeldeter 30-s-Zeitsprung ohne Lifecycle-Wechsel '
      'wird abgefangen und sichert mindestens 2 s',
      (tester) async {
        final duell = await pumpe(tester, rng: _KonstanterRng(0.0));
        await warteSekunden(tester, sekundenBisRest(0.7));
        expect(duell.dracheRest, closeTo(0.7, 0.05));

        // Einzelner Frame springt um 30 s (z. B. OS-Hänger ohne paused).
        await tester.pump(const Duration(seconds: 30));
        expect(
          find.byKey(dracheWahlKey),
          findsNothing,
          reason: 'Ein einzelner 30-s-Sprung lässt den Drachen nicht antworten',
        );
        expect(duell.phase, DuellPhase.frage);
        expect(duell.dracheRest, closeTo(2.0, 0.01));

        await tester.pump(const Duration(milliseconds: 1900));
        expect(find.byKey(dracheWahlKey), findsNothing);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byKey(dracheWahlKey), findsOneWidget);
      },
    );

    testWidgets(
      'Pause während der kurzen Feier-Phase: Feier läuft erst nach Rückkehr '
      'weiter, nächste Aufgabe startet mit voller Antwortzeit',
      (tester) async {
        resetLifecycleNachTest(tester);
        final duell = await pumpe(tester, rng: _KonstanterRng(0.0));
        duell.debugAntworteRichtig();
        await tester.pump(const Duration(milliseconds: 400));
        expect(duell.phase, DuellPhase.erfolg);
        expect(duell.erfolgsRest, closeTo(1.0, 0.05));

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump(const Duration(seconds: 30));
        expect(
          duell.phase,
          DuellPhase.erfolg,
          reason: 'Feier-Phase läuft im Hintergrund nicht ab',
        );

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1100));
        expect(duell.phase, DuellPhase.frage);
        expect(duell.level, 2);
        expect(duell.dracheRest, closeTo(funkiZeit(1, 0), 0.05));
      },
    );

    testWidgets(
      'Pause am Rundenende (abgeschlossen): kein Fehler, Stand bleibt',
      (tester) async {
        resetLifecycleNachTest(tester);
        final duell = await pumpe(tester);
        await spieleSieg(tester, duell);
        expect(duell.phase, DuellPhase.abgeschlossen);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump(const Duration(seconds: 30));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump(const Duration(seconds: 1));
        expect(duell.phase, DuellPhase.abgeschlossen);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Liga-Übersicht 30 s offen bei 0,9 s Rest: Zeitsprung nach TickerMode-'
      'Rückkehr wird abgefangen und sichert mindestens 2 s',
      (tester) async {
        final duell = await pumpe(tester, rng: _KonstanterRng(0.0));
        // 10 s warten (1,7 s übrig); der 800-ms-Übergang zur Liga-Übersicht
        // lässt rund 0,9 s Restzeit stehen, bevor TickerMode auf aus geht.
        await warteSekunden(tester, sekundenBisRest(1.7));
        expect(duell.dracheRest, closeTo(1.7, 0.05));

        await tester.tap(find.byKey(DuellKeys.ligaInfo));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(LigaScreen), findsOneWidget);
        expect(duell.dracheRest, lessThan(1.5));
        expect(duell.dracheWahl, isNull);

        // 30 s in der Liga-Übersicht (TickerMode des Duells ist aus).
        await tester.pump(const Duration(seconds: 30));
        expect(duell.dracheWahl, isNull);
        expect(duell.phase, DuellPhase.frage);

        // Zurück ins Duell: Der erste Frame nach TickerMode-Rückkehr sieht
        // den 30-s-Sprung → abgefangen, Restzeit auf 2 s angehoben.
        await tester.tap(find.byKey(const ValueKey<String>('liga-zurueck')));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.byType(LigaScreen), findsNothing);
        expect(
          find.byKey(dracheWahlKey),
          findsNothing,
          reason: 'Nach 30 s in der Liga-Übersicht keine Sofort-Antwort',
        );

        await tester.pump(const Duration(milliseconds: 1300));
        expect(find.byKey(dracheWahlKey), findsNothing);

        await tester.pump(const Duration(milliseconds: 800));
        expect(find.byKey(dracheWahlKey), findsOneWidget);
      },
    );

    testWidgets(
      'Ton-Wechsel (didChangeDependencies ohne Pause) verändert die Restzeit '
      'nicht',
      (tester) async {
        final audio = AudioService(backend: NoopSoundBackend.instance);
        addTearDown(audio.dispose);
        final duell = DuellRunde(
          klasse: 1,
          ligaIndex: 0,
          rng: _KonstanterRng(0.0),
          antwortMelder: controller.erfasseMatheAntwort,
        );
        await tester.pumpWidget(
          AudioScope(
            service: audio,
            child: ProgressScope(
              controller: controller,
              child: MaterialApp(home: DuellScreen(runde: duell)),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await warteSekunden(tester, sekundenBisRest(0.7));
        expect(duell.dracheRest, closeTo(0.7, 0.05));

        await tester.tap(find.byKey(touchKey('ton')));
        await tester.pump();
        expect(
          duell.dracheRest,
          closeTo(0.7, 0.05),
          reason: 'Ton-Wechsel darf die Drachen-Restzeit nicht verlängern',
        );
      },
    );

    testWidgets(
      'Kind kann innerhalb der 2-s-Schonfrist nach Rückkehr selbst richtig '
      'antworten und den Stern holen',
      (tester) async {
        resetLifecycleNachTest(tester);
        final duell = await pumpe(tester, rng: _KonstanterRng(0.0));
        await warteSekunden(tester, sekundenBisRest(0.7));
        expect(duell.dracheRest, closeTo(0.7, 0.05));

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump(const Duration(seconds: 30));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(duell.phase, DuellPhase.frage);

        final frage = duell.aufgabe!;
        final richtigIndex = frage.optionen.indexOf(frage.antwort);
        await tester.tap(
          find.byKey(ValueKey<String>('duell-antwort-$richtigIndex')),
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(duell.phase, DuellPhase.erfolg);
        expect(duell.kindSterne, 1);
        expect(duell.dracheSterne, 0);
      },
    );
  });
}
