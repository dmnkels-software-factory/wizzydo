import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_scope.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/audio/sound_backend.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/home_shell.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_repository.dart';
import 'package:lernolino/ui/screens/puzzle/puzzle_fortschritts_karte.dart';
import 'package:lernolino/ui/screens/puzzle_done/puzzle_belohnung.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/widgets/badge.dart';
import 'package:lernolino/ui/widgets/bonbon_knopf.dart';
import 'package:lernolino/ui/widgets/fortschritts_balken.dart';
import 'package:lernolino/ui/widgets/hintergrund.dart';
import 'package:lernolino/ui/widgets/karte.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/widgets/teile_balken.dart';
import 'package:lernolino/ui/widgets/untere_navigation.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahme AP2 – Puzzle lösen und Belohnung bekommen im Bilderbuch-Stil
/// (UI-Upgrade, PR #27). Kriterien der Spezifikation:
///
/// 1. „Vom Home-Screen öffnet sich das Puzzle gemäß Entwurf 02_puzzle.“
/// 2. „Nach dem Lösen erscheint die Belohnung gemäß Entwurf
///    03_puzzle_geschafft.“
/// 3. „Golden-Tests für 02_puzzle und 03_puzzle_geschafft in 800×1280 und
///    600×960 sind grün, kein Überlauf.“
/// 4. „Touch-Ziele im Puzzle sind mindestens 72 dp groß.“
///
/// Gespielt wie ein Kind es erlebt: App öffnen (echte App-Wurzel aus
/// `main.dart`), Karte „Puzzeln“ antippen, alle Teile per Touch in das Brett
/// ziehen, die Belohnung sehen, „Weiter“ drücken – auf beiden Zielgeräten
/// (Fire HD 10 600×960 dp, Lenovo M10 Plus 800×1280 dp). Die Schriften Fredoka
/// und Nunito werden geladen, damit Text und Ziffern lesbar sind.
///
/// Maßgeblich sind die Entwürfe `docs/design/entwuerfe/02_puzzle.png` und
/// `03_puzzle_geschafft.png` (Quellen in `docs/design/quellen/build.py`):
/// - 02_puzzle: Kopfleiste mit Stern- und Münz-Pille und Lautsprecher (kein
///   Zurück-Knopf – zurück führt der Reiter „Spielen“), Fortschritts-Karte mit
///   dem Sticker des Buchs, „Sticker N · Teil T von 3“ und Fortschritts-Balken
///   (sichtbar zu T/3 in Gelb gefüllt), Brett 3×3 mit gestrichelten leeren
///   Feldern auf weißer Karte, Ablage der fehlenden Teile darunter, untere
///   Navigation („Spielen“ aktiv) – alles über der Wiese (`bg_wiese`), die
///   um das Brett sichtbar bleibt (kein schwarzes Spielfeld).
/// - 03_puzzle_geschafft: dasselbe oben („Sticker N · Teil 3 von 3“, Balken
///   voll), Konfetti, weiße Karte „Super gemacht!“, großer Sticker, drei
///   Teile-Balken, „Sticker komplett!“, Badge „+1“ (Stern), Mint-Knopf
///   „Weiter“; die Wiese steht um die Karte – Brett, Teile und Ablage des
///   Spiels sind während der Belohnung nicht zu sehen (Review zu PR #27:
///   kein Brett-Teil im Spalt zwischen Fortschritts-Karte und
///   Belohnungs-Karte).
///
/// Seit Issue 5 (PR #22) gilt im Entwurf 03 eine Abweichung: Das Badge
/// „+10 Punkte“ ist entfallen (es gibt keine Punkte-Anzeige), und das „+1“
/// mit Stern ist wörtlich zu nehmen – die Stern-Pille der Kopfleiste zählt
/// mit dem gelösten Puzzle um 1 hoch (im Entwurfs-Stand 24 → 25).
///
/// Sichtbarkeit wird am gerenderten Bild geprüft (Farbe am Bildschirmpunkt
/// aus der Wurzel-Ebene, Muster `captureImage`), nicht nur an Widget-
/// Eigenschaften: Ein Balken ohne sichtbare Füllung, ein schwarzes Feld
/// hinter dem Brett oder ein durchscheinendes Brett um die Belohnungs-Karte
/// widersprechen den Entwürfen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final goldensAn = goldensAktiv();

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const kleinGeraet = Size(600, 960);
  const grossGeraet = Size(800, 1280);
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Fortschritt wie in den Entwürfen 02_puzzle/03_puzzle_geschafft: Sticker 2
  /// mit zwei von drei Teilen, 24 Sterne, 38 Münzen.
  const standDerEntwurfs = ProgressState(solvedPuzzles: 5, xp: 24, muenzen: 38);

  /// Puzzle-Sticker der Test-Standardwelt Fahrzeuge (Slots 0..4, Issue #38 AP3).
  const puzzleBuchSticker = <String>[
    'assets/ui/sticker_polizei.png',
    'assets/ui/sticker_krankenwagen.png',
    'assets/ui/sticker_traktor.png',
    'assets/ui/sticker_muellauto.png',
    'assets/ui/sticker_flugzeug.png',
  ];

  /// Flutter-Touch-Ziele des Puzzle-Screens (Konvention Bausteine).
  const touchZiele = <String>[
    'touch-ton',
    'touch-nav-spielen',
    'touch-nav-buch',
  ];

  Finder key(String id) => find.byKey(ValueKey<String>(id));

  /// Text der Fortschritts-Karte (Entwurf: „Sticker 2 · Teil 2 von 3“).
  String fortschrittsText(int sticker, int teil) =>
      'Sticker $sticker · Teil $teil von 3';

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Lässt die Grafiken dekodieren (Image.asset dekodiert asynchron – in
  /// Tests nur über runAsync + precacheImage), damit Sticker, Zähler und
  /// Hintergrund im Golden/Bildschirmfoto sichtbar sind.
  Future<void> ladeBilder(WidgetTester tester) async {
    await tester.pump();
    for (final element in find.byType(Image).evaluate().toList()) {
      final provider = (element.widget as Image).image;
      await tester.runAsync(
        () => precacheImage(provider, element, onError: (_, _) {}),
      );
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße –
  /// frisch oder mit vorbelegtem Fortschritt (Test-Seam `progressController`).
  Future<void> starteApp(
    WidgetTester tester,
    Size groesse, {
    ProgressController? controller,
  }) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(LernolinoApp(progressController: controller));
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    await ladeBilder(tester);
  }

  /// App-Struktur aus `main.dart` (MaterialApp + AudioScope + ProgressScope +
  /// HomeShell) mit einem fest geseedeten Puzzle-Repository: Nur darüber ist
  /// die Ablage-Reihenfolge des Puzzles pixel-stabil (Muster des N13-Goldens,
  /// `HomeShell.puzzleRepository`). `LernolinoApp` bietet diese Seam nicht.
  Future<void> starteAppFuerGolden(
    WidgetTester tester,
    Size groesse, {
    required ProgressController controller,
  }) async {
    stelleGroesseEin(tester, groesse);
    final audio = AudioService(backend: NoopSoundBackend.instance);
    addTearDown(audio.dispose);
    final welt = StickerWeltController(
      store: InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge),
    );
    addTearDown(welt.dispose);
    await welt.lade();
    await tester.pumpWidget(
      MaterialApp(
        title: 'Lernolino',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.bilderbuch,
        home: HomeShell(
          puzzleRepository: PuzzleRepository(random: math.Random(42)),
          stickerWelt: welt,
        ),
        builder: (context, child) => AudioScope(
          service: audio,
          child: ProgressScope(
            controller: controller,
            child: StickerWeltScope(
              controller: welt,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    await ladeBilder(tester);
  }

  ProgressController controllerMit(ProgressState stand) {
    final controller = ProgressController(initialState: stand);
    addTearDown(controller.dispose);
    return controller;
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> bildschirmfoto(
    WidgetTester tester,
    Finder wurzel,
    String name,
  ) async {
    Directory('build/abnahme-bilder').createSync(recursive: true);
    final vorher = autoUpdateGoldenFiles;
    autoUpdateGoldenFiles = true;
    try {
      await expectLater(
        wurzel,
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } finally {
      autoUpdateGoldenFiles = vorher;
    }
  }

  /// Asset-Pfad eines Bild-Widgets (Image.asset ggf. mit ResizeImage).
  String? assetVon(Image image) {
    final provider = image.image;
    if (provider is AssetImage) return provider.assetName;
    if (provider is ResizeImage && provider.imageProvider is AssetImage) {
      return (provider.imageProvider as AssetImage).assetName;
    }
    return null;
  }

  /// Farbe des Bildschirms an [punkt] (logische Koordinaten) – das, was ein
  /// Nutzer dort sieht. Gerendert wird die Wurzel-Ebene wie bei den Goldens
  /// (Muster `captureImage` aus flutter_test: Ebene der RenderView, Bild über
  /// `runAsync`). Voraussetzung: Bilder sind geladen ([ladeBilder]).
  Future<Color> farbeAmPunkt(WidgetTester tester, Offset punkt) async {
    final wurzel = tester.binding.renderViews.first;
    final ebene = wurzel.debugLayer! as OffsetLayer;
    final farbe = await tester.runAsync(() async {
      final image = await ebene.toImage(wurzel.paintBounds);
      try {
        final bytes = await image.toByteData();
        final massstab =
            image.width /
            (tester.view.physicalSize.width / tester.view.devicePixelRatio);
        final x = (punkt.dx * massstab).floor();
        final y = (punkt.dy * massstab).floor();
        final i = (y * image.width + x) * 4;
        return Color.fromARGB(
          bytes!.getUint8(i + 3),
          bytes.getUint8(i),
          bytes.getUint8(i + 1),
          bytes.getUint8(i + 2),
        );
      } finally {
        image.dispose();
      }
    });
    return farbe!;
  }

  /// Farbkanäle der Farbe [c] als 0..255: (r, g, b, a).
  (int, int, int, int) kanale(Color c) {
    final argb = c.toARGB32();
    return (
      (argb >> 16) & 0xFF,
      (argb >> 8) & 0xFF,
      argb & 0xFF,
      (argb >> 24) & 0xFF,
    );
  }

  /// Undurchsichtiges Schwarz – die Fläche, die das Flame-GameWidget ohne
  /// eigenem Hintergrund malt (Standard `Game.backgroundColor()` ist schwarz).
  bool istUndurchsichtigSchwarz(Color c) {
    final (r, g, b, a) = kanale(c);
    return a == 255 && r + g + b < 40;
  }

  /// Gelb-/Orange-Füllung des Fortschritts-Balkens (Token balkenVon #FFD34D →
  /// balkenBis #FFB300, Entwurf `.balken i`).
  bool istBalkenFuellung(Color c) {
    final (r, g, b, a) = kanale(c);
    return a == 255 && r >= 230 && g >= 150 && g <= 225 && b <= 110;
  }

  /// Fläche des Fortschritts-Balkens (Lila-Hell #EDE8FF, Entwurf 02).
  bool istBalkenFlaeche(Color c) {
    final (r, g, b, a) = kanale(c);
    return a == 255 && r >= 215 && g >= 210 && b >= 225;
  }

  /// Prüft sichtbar, dass der Fortschritts-Balken [teil] von [von] gefüllt
  /// zeigt (Entwurf 02: 66 % gelb, Rest Lila-Hell; Entwurf 03: voll): links
  /// muss bei teil ≥ 1 die Gelb-Füllung stehen, rechts nur bei teil == von,
  /// sonst die blasse Fläche.
  Future<void> pruefeBalkenFuellung(
    WidgetTester tester, {
    required Rect balken,
    required int teil,
    required int von,
  }) async {
    final links = await farbeAmPunkt(
      tester,
      Offset(balken.left + 16, balken.center.dy),
    );
    final rechts = await farbeAmPunkt(
      tester,
      Offset(balken.right - 16, balken.center.dy),
    );
    if (teil >= 1) {
      expect(
        istBalkenFuellung(links),
        isTrue,
        reason:
            'Fortschritts-Balken zeigt links keine Gelb-Füllung ($links) – '
            'Teil $teil von $von muss sichtbar gefüllt sein (Entwurf 02/03)',
      );
    } else {
      expect(
        istBalkenFlaeche(links),
        isTrue,
        reason: 'Fortschritts-Balken bei Teil 0 muss leer sein ($links)',
      );
    }
    if (teil == von) {
      expect(
        istBalkenFuellung(rechts),
        isTrue,
        reason:
            'Fortschritts-Balken ist bei Teil $von von $von nicht voll '
            'gefüllt ($rechts, Entwurf 03)',
      );
    } else {
      expect(
        istBalkenFlaeche(rechts),
        isTrue,
        reason:
            'Fortschritts-Balken darf bei Teil $teil von $von rechts nicht '
            'gefüllt sein ($rechts)',
      );
    }
  }

  /// Prüft, dass an [punkte] der Bilderbuch-Hintergrund (Wiese `bg_wiese`)
  /// sichtbar ist und nicht das schwarze Spielzeichenfeld – wie im Entwurf
  /// 02/03, wo die Wiese um das Brett und um die Belohnungs-Karte steht.
  Future<void> pruefeHintergrundSichtbar(
    WidgetTester tester,
    List<Offset> punkte,
  ) async {
    for (final p in punkte) {
      final c = await farbeAmPunkt(tester, p);
      expect(
        istUndurchsichtigSchwarz(c),
        isFalse,
        reason:
            'Bei $p steht undurchsichtiges Schwarz statt des '
            'Bilderbuch-Hintergrunds (Wiese) – Entwurf 02/03 zeigt die Wiese '
            'hinter Brett und Belohnung',
      );
    }
  }

  /// Alle Bilder, die den Sticker [sticker] (1-basiert) aus `assets/ui/` zeigen.
  Finder stickerBild(int sticker) => find.byWidgetPredicate(
    (w) => w is Image && assetVon(w) == puzzleBuchSticker[sticker - 1],
  );

  /// Brett (3×3 Felder) in Bildschirm-Koordinaten – das Brett malt Flame,
  /// daher aus den Feldern des Spiels und dem Ursprung der Spielfläche.
  Rect brettRect(WidgetTester tester, PuzzleGame game) {
    final origin = tester.getTopLeft(spielFlaeche());
    var r = Rect.zero;
    for (final slot in game.slots) {
      final s = Rect.fromLTWH(
        origin.dx + slot.position.x,
        origin.dy + slot.position.y,
        slot.size.x,
        slot.size.y,
      );
      r = r.isEmpty ? s : r.expandToInclude(s);
    }
    return r;
  }

  /// Ablage: Vereinigungsrechteck der noch nicht eingelegten Teile.
  Rect ablageRect(WidgetTester tester, PuzzleGame game) {
    final origin = tester.getTopLeft(spielFlaeche());
    var r = Rect.zero;
    for (final piece in game.pieces.where((p) => !p.placed)) {
      final c = piece.absoluteCenter;
      final s = Rect.fromCenter(
        center: Offset(origin.dx + c.x, origin.dy + c.y),
        width: piece.size.x * piece.scale.x,
        height: piece.size.y * piece.scale.y,
      );
      r = r.isEmpty ? s : r.expandToInclude(s);
    }
    return r;
  }

  /// Prüft den sichtbaren Puzzle-Screen gegen den Entwurf 02_puzzle: Aufbau
  /// (Kopfleiste, Fortschritts-Karte, Brett, Ablage, untere Navigation),
  /// Texte und Zähler, sichtbare Balken-Füllung, Wiese hinter dem Brett, kein
  /// Überlauf, alles vollständig auf dem Bildschirm und in der Reihenfolge des
  /// Entwurfs.
  Future<void> pruefePuzzleBildschirm(
    WidgetTester tester, {
    required Size groesse,
    required int sticker,
    required int teil,
    required ProgressState stand,
  }) async {
    final mass = '${groesse.width.toInt()}×${groesse.height.toInt()} dp';
    expect(
      tester.takeException(),
      isNull,
      reason: 'Bei $mass darf nichts überlaufen (RenderFlex-Overflow o. ä.).',
    );

    // Kopfleiste: Stern- und Münz-Pille, Lautsprecher – kein Zurück-Knopf
    // (Entwurf 02_puzzle: zurück führt der Reiter „Spielen“).
    final kopf = find.byType(Kopfleiste);
    expect(kopf, findsOneWidget, reason: 'Kopfleiste fehlt');
    expect(
      key('touch-zurueck'),
      findsNothing,
      reason:
          '02_puzzle zeigt keinen Zurück-Knopf in der Kopfleiste – zurück '
          'führt der Reiter „Spielen“ der unteren Navigation.',
    );
    expect(
      find.descendant(of: kopf, matching: find.text('${stand.xp}')),
      findsOneWidget,
      reason: 'Stern-Pille zeigt die Sterne (XP)',
    );
    expect(
      find.descendant(of: kopf, matching: find.text('${stand.muenzen}')),
      findsOneWidget,
      reason: 'Münz-Pille zeigt den Münzbestand',
    );
    expect(key('touch-ton'), findsOneWidget, reason: 'Lautsprecher-Knopf');

    // Fortschritts-Karte: Sticker des Buchs, „Sticker N · Teil T von 3“,
    // Fortschritts-Balken mit Füllung T/3.
    final text = find.text(fortschrittsText(sticker, teil));
    expect(text, findsOneWidget, reason: 'Text der Fortschritts-Karte');
    final balken = find.byType(FortschrittsBalken);
    expect(balken, findsOneWidget, reason: 'Fortschritts-Balken fehlt');
    expect(
      tester.widget<FortschrittsBalken>(balken).wert,
      closeTo(teil / 3, 0.01),
      reason: 'Fortschritts-Balken ist zu Teil $teil von 3 gefüllt',
    );
    expect(
      stickerBild(sticker),
      findsOneWidget,
      reason: 'Fortschritts-Karte zeigt den Sticker $sticker aus assets/ui/',
    );

    // Brett und Ablage (Flame-Spielfläche) sind da.
    expect(spielFlaeche(), findsOneWidget, reason: 'Puzzle-Brett fehlt');

    // Untere Navigation mit „Spielen“ (aktiv) und „Stickerbuch“.
    final nav = find.byType(UntereNavigation);
    expect(nav, findsOneWidget, reason: 'Untere Navigation fehlt');
    expect(
      tester.widget<UntereNavigation>(nav).aktiv,
      BilderbuchReiter.spielen,
      reason: 'Im Puzzle ist der Reiter „Spielen“ aktiv',
    );
    expect(
      find.descendant(of: nav, matching: find.text('Spielen')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: nav, matching: find.text('Stickerbuch')),
      findsOneWidget,
    );

    // Aufbau wie im Entwurf, von oben nach unten: Kopfleiste, Fortschritts-
    // Karte (Sticker links vom Text, Balken unter dem Text), Brett, Ablage,
    // Navigation; nichts überlappt, alles vollständig auf dem Bildschirm.
    final kopfRect = tester.getRect(kopf);
    final textRect = tester.getRect(text);
    final stickerRect = tester.getRect(stickerBild(sticker));
    final balkenRect = tester.getRect(balken);
    final game = spielVon(tester);
    final brett = brettRect(tester, game);
    final ablage = ablageRect(tester, game);
    final navRect = tester.getRect(nav);

    expect(
      textRect.top,
      greaterThanOrEqualTo(kopfRect.bottom - 0.5),
      reason: 'Fortschritts-Karte liegt unter der Kopfleiste',
    );
    expect(
      stickerRect.right,
      lessThanOrEqualTo(textRect.left),
      reason: 'Sticker steht links vom Text der Fortschritts-Karte',
    );
    expect(
      balkenRect.top,
      greaterThanOrEqualTo(textRect.bottom - 0.5),
      reason: 'Fortschritts-Balken liegt unter dem Text',
    );
    expect(
      brett.top,
      greaterThanOrEqualTo(balkenRect.bottom - 0.5),
      reason: 'Brett liegt unter der Fortschritts-Karte',
    );
    if (!ablage.isEmpty) {
      expect(
        ablage.top,
        greaterThanOrEqualTo(brett.bottom - 0.5),
        reason: 'Ablage liegt unter dem Brett',
      );
      expect(
        ablage.bottom,
        lessThanOrEqualTo(navRect.top + 0.5),
        reason: 'Ablage endet über der unteren Navigation',
      );
      expect(
        ablage.left,
        greaterThanOrEqualTo(0),
        reason: 'Ablage beginnt am Bildschirm',
      );
      expect(
        ablage.right,
        lessThanOrEqualTo(groesse.width),
        reason: 'Ablage endet am Bildschirmrand',
      );
    }
    expect(
      brett.bottom,
      lessThanOrEqualTo(navRect.top + 0.5),
      reason: 'Brett endet über der unteren Navigation',
    );
    expect(
      brett.left,
      greaterThanOrEqualTo(0),
      reason: 'Brett beginnt am Bildschirm',
    );
    expect(
      brett.right,
      lessThanOrEqualTo(groesse.width),
      reason: 'Brett endet am Bildschirmrand',
    );
    expect(
      navRect.bottom,
      lessThanOrEqualTo(groesse.height + 0.5),
      reason: 'Untere Navigation ist vollständig sichtbar',
    );

    // Sichtbar gefüllt: Der Balken der Fortschritts-Karte zeigt Teil [teil]
    // von 3 in Gelb, den Rest blass (Entwurf 02: 66 %, 03: voll).
    await pruefeBalkenFuellung(tester, balken: balkenRect, teil: teil, von: 3);

    // Wiese statt Schwarz: links vom Brett und im Streifen zwischen
    // Fortschritts-Karte und Brett zeigt der Entwurf den Hintergrund
    // (bg_wiese), nicht das schwarze Spielfeld.
    final spielRect = tester.getRect(spielFlaeche());
    await pruefeHintergrundSichtbar(tester, [
      Offset(brett.left - 12, brett.center.dy),
      Offset(spielRect.left + 6, brett.top - 8),
    ]);
  }

  /// Wartet den 600-ms-Erfolgsmoment ab und prüft die sichtbare Belohnung
  /// gegen den Entwurf 03_puzzle_geschafft: „Super gemacht!“, großer Sticker,
  /// Teile-Balken, „Sticker komplett!“ (bei Teil 3), Badge „+1“ (Stern),
  /// Mint-Knopf „Weiter“; darüber die Fortschritts-Karte mit dem neuen Teil
  /// („Sticker N · Teil T von 3“, Balken T/3) und die Stern-Pille mit dem
  /// Stand [sterneNach] – seit Issue 5 zählt das gelöste Puzzle den Stern-
  /// Zähler um genau 1 hoch, wie „+1“ verspricht; „+10 Punkte“ gibt es nicht
  /// (es keine Punkte-Anzeige).
  Future<void> pruefeBelohnung(
    WidgetTester tester, {
    required int sticker,
    required int teil,
    required int sterneNach,
  }) async {
    await tester.pump(const Duration(milliseconds: 700));
    expect(
      tester.takeException(),
      isNull,
      reason: 'Belohnung: nichts darf überlaufen (RenderFlex-Overflow o. ä.).',
    );

    expect(
      find.text('Super gemacht!'),
      findsOneWidget,
      reason: 'Titel der Belohnung heißt „Super gemacht!“ (Entwurf 03)',
    );
    expect(
      find.text('Sticker komplett!'),
      teil == 3 ? findsOneWidget : findsNothing,
      reason: '„Sticker komplett!“ nur beim dritten Teil',
    );

    // Sticker aus assets/ui/ groß in der Belohnung (und klein in der
    // Fortschritts-Karte darüber).
    final bilder = stickerBild(sticker);
    expect(
      bilder,
      findsAtLeastNWidgets(2),
      reason: 'Sticker in Fortschritts-Karte und Belohnung',
    );
    final gross = bilder.evaluate().where((e) {
      final render = e.renderObject;
      return render is RenderBox &&
          render.hasSize &&
          render.size.shortestSide >= 200;
    });
    expect(
      gross,
      isNotEmpty,
      reason: 'Der Sticker der Belohnung ist groß (Entwurf: 300 dp)',
    );

    // Drei Teile-Balken, [teil] davon gefüllt.
    final teile = find.byType(TeileBalken);
    expect(teile, findsOneWidget, reason: 'Teile-Balken fehlt');
    expect(
      tester.widget<TeileBalken>(teile).teile,
      teil,
      reason: 'Teile-Balken zeigt Teil $teil von 3',
    );
    expect(
      tester.widget<TeileBalken>(teile).von,
      3,
      reason: 'Drei Balken wie im Entwurf',
    );

    // Nur das Badge „+1“ mit Stern – genau ein BilderbuchBadge in der
    // Belohnung, mit dem Stern aus assets/ui/; „+10 Punkte“ (Issue 5) und
    // jeder andere Punkte-Text kommen in der Belohnung nicht vor.
    final belohnung = find.byType(PuzzleBelohnung);
    expect(belohnung, findsOneWidget, reason: 'Belohnungs-Fenster');
    final badges = find.descendant(
      of: belohnung,
      matching: find.byType(BilderbuchBadge),
    );
    expect(badges, findsOneWidget, reason: 'Genau ein Badge in der Belohnung');
    final badge = tester.widget<BilderbuchBadge>(badges);
    expect(badge.text, '+1', reason: 'Das Badge der Belohnung heißt „+1“');
    expect(
      badge.bild,
      BilderbuchAssets.stern,
      reason: 'Das Badge „+1“ zeigt den Stern',
    );
    expect(find.text('+1'), findsOneWidget, reason: 'Badge „+1“ fehlt');
    expect(
      find.text('+10 Punkte'),
      findsNothing,
      reason: 'Badge „+10 Punkte“ ist entfallen (Issue 5: keine Punkte-Anzeige)',
    );
    expect(
      find.descendant(
        of: belohnung,
        matching: find.textContaining('Punkte'),
      ),
      findsNothing,
      reason: 'Die Belohnung verspricht keine Punkte',
    );

    // Was die Belohnung nennt, steht im Zähler: Stern-Pille der Kopfleiste.
    expect(
      find.descendant(
        of: find.byType(Kopfleiste),
        matching: find.text('$sterneNach'),
      ),
      findsOneWidget,
      reason: 'Stern-Pille zeigt $sterneNach Sterne – das „+1“ der Belohnung '
          'ist im Zähler oben angekommen (Issue 5)',
    );

    // Mint-Knopf „Weiter →“: Hauptaktion in Mint (Konvention), Pfeil hinter
    // dem Text (Entwurf 03), kein Symbol davor.
    final weiterKnopf = find.ancestor(
      of: find.text('Weiter'),
      matching: find.byType(BonbonKnopf),
    );
    expect(weiterKnopf, findsOneWidget, reason: '„Weiter“-Knopf fehlt');
    final knopf = tester.widget<BonbonKnopf>(weiterKnopf);
    expect(
      knopf.farbe,
      BonbonFarbe.mint,
      reason: '„Weiter“ ist die Hauptaktion (Mint, Konvention)',
    );
    expect(knopf.icon, isNull, reason: 'Kein Symbol vor „Weiter“ (Entwurf 03)');
    expect(
      knopf.iconHinten,
      isNotNull,
      reason: 'Pfeil hinter „Weiter“ (Entwurf 03: „Weiter →“)',
    );
    final pfeil = find.descendant(of: weiterKnopf, matching: find.byType(Icon));
    expect(pfeil, findsOneWidget, reason: 'Pfeil-Symbol am „Weiter“-Knopf');
    expect(
      tester.getCenter(pfeil).dx,
      greaterThan(tester.getCenter(find.text('Weiter')).dx),
      reason: 'Der Pfeil steht hinter dem Text („Weiter →“)',
    );

    // Fortschritts-Karte über dem Brett zeigt das neue Teil.
    expect(
      find.text(fortschrittsText(sticker, teil)),
      findsOneWidget,
      reason: 'Fortschritts-Karte zeigt das neue Teil',
    );
    expect(
      tester.widget<FortschrittsBalken>(find.byType(FortschrittsBalken)).wert,
      closeTo(teil / 3, 0.01),
    );

    // Sichtbar: Der Balken ist bei Teil 3 voll gefüllt (Entwurf 03), sonst bis
    // Teil/3 in Gelb. Hinter der Belohnungs-Karte steht die Wiese, nicht das
    // schwarze Spielzeichenfeld (Entwurf: Wiese unten und um die Karte).
    final balkenRect = tester.getRect(find.byType(FortschrittsBalken));
    await pruefeBalkenFuellung(tester, balken: balkenRect, teil: teil, von: 3);
    final spielRect = tester.getRect(spielFlaeche());
    final navRect = tester.getRect(find.byType(UntereNavigation));
    await pruefeHintergrundSichtbar(tester, [
      Offset(spielRect.left + 3, spielRect.center.dy),
      Offset(spielRect.left + 3, navRect.top - 15),
    ]);
  }

  /// Prüft, dass die Belohnung weg ist und das nächste Puzzle läuft.
  void pruefeNaechstesPuzzle(
    WidgetTester tester, {
    required int sticker,
    required int teil,
  }) {
    expect(
      find.text('Super gemacht!'),
      findsNothing,
      reason: 'Belohnung ist nach „Weiter“ weg',
    );
    expect(find.byType(TeileBalken), findsNothing);
    final game = spielVon(tester);
    expect(game.phase.value, RoundPhase.playing, reason: 'Nächste Runde läuft');
    expect(game.placedCount, 0, reason: 'Neues Puzzle: nichts eingelegt');
    expect(game.pieces.where((p) => !p.placed), hasLength(9));
    expect(
      find.text(fortschrittsText(sticker, teil)),
      findsOneWidget,
      reason: 'Fortschritts-Karte nach „Weiter“',
    );
  }

  /// Größte Abweichung der Farbkanäle zwischen [a] und [b] (0..255).
  int farbAbstand(Color a, Color b) {
    final (r, g, b_, _) = kanale(a);
    final (r2, g2, b2, _) = kanale(b);
    return math.max(math.max((r - r2).abs(), (g - g2).abs()), (b_ - b2).abs());
  }

  /// Die Belohnungs-Karte (weiße Karte) in der Belohnung.
  Finder belohnungsKarte() => find.descendant(
    of: find.byType(PuzzleBelohnung),
    matching: find.byType(BilderbuchKarte),
  );

  /// Die weiße Karte in der Fortschritts-Karte.
  Finder fortschrittsKarte() => find.descendant(
    of: find.byType(PuzzleFortschrittsKarte),
    matching: find.byType(BilderbuchKarte),
  );

  /// Bildschirmpunkte rund um die Belohnungs-Karte – dort, wo vor der
  /// Korrektur (Review PR #27) Brett-Teile, die weiße Brettkarte oder deren
  /// Schatten durchschien: im Spalt zwischen Fortschritts-Karte und
  /// Belohnungs-Karte, dicht links und rechts der Karte (über dem Brett) und
  /// unter der Karte bis zur Navigation (über der Ablage).
  List<(String, Offset)> punkteUmBelohnungsKarte(
    Size groesse,
    Rect fortschritt,
    Rect karte,
  ) {
    final spalt = karte.top - fortschritt.bottom;
    final punkte = <(String, Offset)>[];
    if (spalt >= 2) {
      final y = fortschritt.bottom + spalt / 2;
      for (var x = karte.left + 20; x <= karte.right - 20; x += 40) {
        punkte.add(('Spalt zur Fortschritts-Karte', Offset(x, y)));
      }
    }
    for (final dy in const <double>[100, 0, -100]) {
      punkte.add((
        'links der Belohnungs-Karte',
        Offset(karte.left - 5, karte.center.dy + dy),
      ));
      punkte.add((
        'rechts der Belohnungs-Karte',
        Offset(karte.right + 5, karte.center.dy + dy),
      ));
    }
    for (final dx in const <double>[-200, 0, 200]) {
      for (final dy in const <double>[5, 20, 40]) {
        punkte.add((
          'unter der Belohnungs-Karte',
          Offset(karte.center.dx + dx, karte.bottom + dy),
        ));
      }
    }
    return punkte;
  }

  /// Prüft am gerenderten Bild, dass die Belohnungs-Karte frei auf Wiese und
  /// Himmel steht (Entwurf 03_puzzle_geschafft): Im Spalt zur Fortschritts-
  /// Karte, links und rechts der Karte und unter ihr bis zur Navigation ist
  /// genau das zu sehen, was Fortschritts-Karte und Belohnungs-Karte über dem
  /// Bilderbuch-Hintergrund allein zeigen – kein Brett-Teil, keine weiße
  /// Brettkarte, kein Schatten des Spiels dahinter.
  ///
  /// Referenz: dieselben Widgets (`PuzzleFortschrittsKarte`, `PuzzleBelohnung`)
  /// über dem Hintergrund `bg_wiese` allein, an denselben Positionen wie in
  /// der App (aus dem Bildschirm gemessen; Abweichungen der Positionen werden
  /// vor dem Vergleich angemahnt). Voraussetzung: Belohnung sichtbar, Bilder
  /// geladen ([ladeBilder]). Danach steht nur noch die Referenz auf dem
  /// Bildschirm – am Ende eines Tests aufrufen.
  Future<void> pruefeBelohnungFreiAufWiese(
    WidgetTester tester, {
    required Size groesse,
  }) async {
    final mass = '${groesse.width.toInt()}×${groesse.height.toInt()} dp';
    final fortschrittRect = tester.getRect(fortschrittsKarte());
    final karteRect = tester.getRect(belohnungsKarte());
    final navRect = tester.getRect(find.byType(UntereNavigation));
    final skala = tester
        .widget<BilderbuchSkala>(find.byType(BilderbuchSkala).first)
        .faktor;
    final punkte = punkteUmBelohnungsKarte(groesse, fortschrittRect, karteRect);

    final inDerApp = <String, Color>{};
    for (final (name, p) in punkte) {
      inDerApp['$name @ $p'] = await farbeAmPunkt(tester, p);
    }

    // Referenz: Wiese + Fortschritts-Karte + Belohnung – ohne Spiel.
    final refWelt = StickerWeltController(
      store: InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge),
    );
    addTearDown(refWelt.dispose);
    await refWelt.lade();
    await tester.pumpWidget(
      MaterialApp(
        title: 'Lernolino',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.bilderbuch,
        home: StickerWeltScope(
          controller: refWelt,
          child: BilderbuchSkala(
            faktor: skala,
            child: BilderbuchHintergrund(
              bild: BilderbuchAssets.bgWiese,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: fortschrittRect.top,
                    child: const PuzzleFortschrittsKarte(
                      stickerId: 2,
                      teile: 3,
                      von: 3,
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    bottom: groesse.height - navRect.top,
                    child: PuzzleBelohnung(
                      stickerId: 2,
                      teile: 3,
                      onWeiter: () {},
                      // Ruhender Endzustand (in der App nach 220 ms erreicht).
                      animate: false,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await ladeBilder(tester);

    // Die Referenz muss dieselbe Geometrie zeigen wie die App, sonst wäre
    // der Vergleich bedeutungslos.
    expect(
      tester.getRect(fortschrittsKarte()),
      fortschrittRect,
      reason: 'Referenz: Fortschritts-Karte liegt bei $mass wo in der App',
    );
    expect(
      tester.getRect(belohnungsKarte()),
      karteRect,
      reason: 'Referenz: Belohnungs-Karte liegt bei $mass wo in der App',
    );

    for (final (name, p) in punkte) {
      final referenz = await farbeAmPunkt(tester, p);
      final app = inDerApp['$name @ $p']!;
      expect(
        farbAbstand(app, referenz),
        lessThanOrEqualTo(1),
        reason:
            '$mass: $name bei $p zeigt in der App $app, auf Wiese und '
            'Himmel ohne Spiel wäre dort $referenz – die Belohnungs-Karte '
            'steht nicht frei auf Wiese und Himmel (Entwurf 03: kein Brett-'
            'Teil, keine Brettkarte, kein Spielschatten um die Karte)',
      );
    }
  }

  /// Alle tapparen Flächen (InkWell, GestureDetector, Knöpfe) mit Größe.
  List<(String, Size)> alleTouchFlaechen(WidgetTester tester) {
    final flaechen = <String, Size>{};
    for (final typ in <Type>[
      InkWell,
      GestureDetector,
      RawGestureDetector,
      IconButton,
      TextButton,
      ElevatedButton,
      FloatingActionButton,
    ]) {
      for (final element in find.byType(typ).evaluate()) {
        final render = element.renderObject;
        if (render is! RenderBox || !render.hasSize) continue;
        final widget = element.widget;
        final schluessel = widget.key;
        final name =
            '${widget.runtimeType}(${schluessel is ValueKey<String> ? schluessel.value : '#${flaechen.length}'})';
        flaechen[name] = render.size;
      }
    }
    return flaechen.entries.map((e) => (e.key, e.value)).toList();
  }

  /// Misst die Touch-Ziele des Spiels (Flame, nicht über Finder erreichbar):
  /// jedes Brett-Feld und jedes noch greifbare Ablage-Teil ≥ 72 dp in Breite
  /// und Höhe.
  void pruefeSpielZiele(WidgetTester tester, PuzzleGame game, String wann) {
    for (final slot in game.slots) {
      expect(
        slot.size.x,
        greaterThanOrEqualTo(72),
        reason: '$wann: Brett-Feld ${slot.slotIndex} zu schmal (${slot.size})',
      );
      expect(
        slot.size.y,
        greaterThanOrEqualTo(72),
        reason: '$wann: Brett-Feld ${slot.slotIndex} zu klein (${slot.size})',
      );
    }
    for (final piece in game.pieces.where((p) => !p.placed)) {
      final b = piece.size.x * piece.homeScale;
      final h = piece.size.y * piece.homeScale;
      expect(
        b,
        greaterThanOrEqualTo(72),
        reason:
            '$wann: Ablage-Teil ${piece.pieceId} zu schmal (${b.toStringAsFixed(1)} dp)',
      );
      expect(
        h,
        greaterThanOrEqualTo(72),
        reason:
            '$wann: Ablage-Teil ${piece.pieceId} zu klein (${h.toStringAsFixed(1)} dp)',
      );
    }
  }

  /// Legt [n] Teile der Reihe nach per Touch in ihr Feld ein.
  Future<void> legeTeile(WidgetTester tester, PuzzleGame game, int n) async {
    for (var i = 0; i < n; i++) {
      final piece = game.pieces.firstWhere((p) => !p.placed);
      await zieheTeilZuSlot(tester, game, piece.pieceId, piece.pieceId);
    }
  }

  /// Lässt alle Bewegungen auslaufen, die nicht pixel-stabil sind: die
  /// Sternchen des Einrast-Snap (0,6 s, zufällige Flugbahnen aus einem nicht
  /// geseedeten Zufall), den gelben Erfolgs-Puls des Felds (0,45 s), den
  /// Snap-Bounce (0,22 s) und das Konfetti des Erfolgsmoments (1,2 s). Erst
  /// der ruhende Zustand darf mit einem Referenz-Golden verglichen werden.
  Future<void> warteBisRuhig(WidgetTester tester, PuzzleGame game) async {
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (game.confetti.activeParticleCount == 0) break;
    }
    expect(
      game.confetti.activeParticleCount,
      0,
      reason: 'Konfetti/Sternchen müssen nach spätestens 8 s verklungen sein',
    );
    await tester.pump(const Duration(milliseconds: 600));
  }

  setUpAll(ladeBilderbuchSchriften);

  // ---- Kriterium 1: Vom Home-Screen öffnet sich das Puzzle (02_puzzle) ----

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP2-1: App starten → Karte „Puzzeln“ antippen → Puzzle gemäß 02_puzzle '
      '($name dp, echte App)',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffnePuzzle(tester);
        await ladeBilder(tester);

        // Bildschirmfoto für den Owner (kein Kriterium) – vor den Prüfungen,
        // damit das Bild auch bei einem abweichenden Stand entsteht.
        await bildschirmfoto(
          tester,
          find.byType(LernolinoApp),
          'ap2-puzzle-start-$name',
        );

        await pruefePuzzleBildschirm(
          tester,
          groesse: groesse,
          sticker: 1,
          teil: 0,
          stand: const ProgressState(),
        );
        final game = spielVon(tester);
        expect(game.session, isNotNull, reason: 'Runde ist geladen');
        expect(
          game.placedCount,
          0,
          reason: 'Frisches Puzzle: nichts eingelegt',
        );
        expect(
          game.pieces.where((p) => !p.placed),
          hasLength(9),
          reason: 'Alle neun Teile liegen in der Ablage',
        );
      },
    );
  }

  // ---- Kriterium 2: Nach dem Lösen erscheint die Belohnung (03) ----------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP2-2a: Puzzle per Touch lösen → Belohnung „Super gemacht!“ mit Teil 1 '
      '→ „Weiter“ lädt das nächste Puzzle ($name dp, echte App)',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffnePuzzle(tester);
        final game = spielVon(tester);
        expect(
          find.text(fortschrittsText(1, 0)),
          findsOneWidget,
          reason: 'Vor dem Lösen: Sticker 1 · Teil 0 von 3',
        );

        // Neun Teile der Reihe nach einlegen – nach dem letzten kommt der
        // Erfolgsmoment (Konfetti), danach die Belohnung.
        await lostPuzzleDurchTouch(tester, game);
        expect(game.phase.value, RoundPhase.celebrating);
        await tester.pump(const Duration(milliseconds: 700));
        await ladeBilder(tester);
        // Bildschirmfoto für den Owner (kein Kriterium; Sichtprüfung A5 zu
        // Issue 5 – das ruhende Belohnungsfenster, Schritt-Nummer 00, damit
        // es in der Auswahl der ap1-*-Bilder vorne steht) – vor den
        // Prüfungen, damit das Bild auch bei einem abweichenden Stand entsteht.
        await bildschirmfoto(
          tester,
          find.byType(LernolinoApp),
          'ap1-00-puzzle-geschafft-$name',
        );
        await pruefeBelohnung(tester, sticker: 1, teil: 1, sterneNach: 1);

        // „Weiter“ lädt das nächste Motiv – Belohnung weg, Runde läuft; der
        // Stern aus der Belohnung bleibt im Zähler.
        await tippeWeiter(tester);
        pruefeNaechstesPuzzle(tester, sticker: 1, teil: 1);
        expect(
          find.descendant(
            of: find.byType(Kopfleiste),
            matching: find.text('1'),
          ),
          findsOneWidget,
          reason: 'Nach „Weiter“ zeigt die Stern-Pille weiter den Stern',
        );
      },
    );
  }

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP2-2b: Drittes Teil eines Stickers gelöst → Belohnung „Sticker '
      'komplett!“ wie im Entwurf 03 ($name dp, echte App)',
      (tester) async {
        // Entwurfs-Stand: Sticker 2 hat schon zwei Teile, 24 Sterne.
        final controller = controllerMit(standDerEntwurfs);
        await starteApp(tester, groesse, controller: controller);
        await oeffnePuzzle(tester);
        final game = spielVon(tester);
        expect(find.text(fortschrittsText(2, 2)), findsOneWidget);

        await lostPuzzleDurchTouch(tester, game);
        await pruefeBelohnung(tester, sticker: 2, teil: 3, sterneNach: 25);
        await ladeBilder(tester);

        // Nach „Weiter“ beginnt Sticker 3.
        await tippeWeiter(tester);
        pruefeNaechstesPuzzle(tester, sticker: 3, teil: 0);
      },
    );
  }

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP2-2c: Belohnung steht frei auf Wiese und Himmel – kein Brett-Teil, '
      'keine Brettkarte um die Karte ($name dp, echte App)',
      (tester) async {
        // Entwurfs-Stand (Sticker 2 · Teil 3 von 3): Puzzle lösen, Belohnung.
        final controller = controllerMit(standDerEntwurfs);
        await starteApp(tester, groesse, controller: controller);
        await oeffnePuzzle(tester);
        final game = spielVon(tester);
        await lostPuzzleDurchTouch(tester, game);
        await tester.pump(const Duration(milliseconds: 700));
        expect(
          find.text('Super gemacht!'),
          findsOneWidget,
          reason: 'Belohnung muss nach dem Lösen erscheinen',
        );
        expect(find.text('Sticker komplett!'), findsOneWidget);
        // Einblend-Animation der Karte (220 ms) auslaufen lassen – erst der
        // ruhende Zustand wird mit der Referenz verglichen.
        await tester.pump(const Duration(milliseconds: 400));
        await ladeBilder(tester);

        await pruefeBelohnungFreiAufWiese(tester, groesse: groesse);
      },
    );
  }

  // ---- Kriterium 3: Goldens 02_puzzle und 03_puzzle_geschafft ------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP2-3a: Golden 02_puzzle $name dp (Entwurfs-Stand: Sticker 2 · Teil 2 '
      'von 3, sechs Teile eingelegt) – grün, kein Überlauf',
      (tester) async {
        final controller = controllerMit(standDerEntwurfs);
        await starteAppFuerGolden(tester, groesse, controller: controller);
        await oeffnePuzzle(tester);
        final game = spielVon(tester);

        // Sechs Teile eingelegt (Entwurf: es fehlen 2, 5, 7), drei in der
        // Ablage – die Fortschritts-Karte zählt noch Teil 2 von 3.
        for (final id in const <int>[0, 1, 3, 4, 6, 8]) {
          await zieheTeilZuSlot(tester, game, id, id);
        }
        expect(game.placedCount, 6);
        expect(game.pieces.where((p) => !p.placed), hasLength(3));
        // Snap-Sternchen und Feld-Puls des letzten Einrastens auslaufen
        // lassen – erst der ruhende Zustand ist pixel-stabil.
        await warteBisRuhig(tester, game);

        await ladeBilder(tester);
        // Bildschirmfoto für den Owner (kein Kriterium) – vor den Prüfungen,
        // damit das Bild auch bei einem abweichenden Stand entsteht.
        await bildschirmfoto(
          tester,
          find.byType(HomeShell),
          'ap2-puzzle-entwurf-$name',
        );
        await pruefePuzzleBildschirm(
          tester,
          groesse: groesse,
          sticker: 2,
          teil: 2,
          stand: standDerEntwurfs,
        );

        // Pixel-Golden (projektweiter Standard: läuft mit GOLDENS=1, Erzeugung
        // mit `flutter test --dart-define=GOLDENS=1 --update-goldens
        // test/abnahme/ap2_puzzle_abnahme_test.dart`).
        if (goldensAn) {
          await expectLater(
            find.byType(HomeShell),
            matchesGoldenFile('goldens/ap2_puzzle_$name.png'),
          );
        }
      },
    );
  }

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP2-3b: Golden 03_puzzle_geschafft $name dp (Entwurfs-Stand: Sticker 2 '
      '· Teil 3 von 3, „Sticker komplett!“, Stern-Pille 25, nur Badge „+1“) – '
      'grün, kein Überlauf',
      (tester) async {
        final controller = controllerMit(standDerEntwurfs);
        await starteAppFuerGolden(tester, groesse, controller: controller);
        await oeffnePuzzle(tester);
        final game = spielVon(tester);

        await lostPuzzleDurchTouch(tester, game);
        await tester.pump(const Duration(milliseconds: 700));
        await ladeBilder(tester);
        // Bildschirmfoto für den Owner (kein Kriterium) – vor den Prüfungen,
        // damit das Bild auch bei einem abweichenden Stand entsteht.
        await bildschirmfoto(
          tester,
          find.byType(HomeShell),
          'ap2-puzzle-geschafft-entwurf-$name',
        );
        await pruefeBelohnung(tester, sticker: 2, teil: 3, sterneNach: 25);

        // Konfetti des Erfolgsmoments, Brett-Hüpfer und Einflug-Animationen
        // auslaufen lassen – erst der ruhende Zustand ist pixel-stabil.
        await warteBisRuhig(tester, game);
        expect(tester.takeException(), isNull, reason: 'kein Überlauf');

        if (goldensAn) {
          await expectLater(
            find.byType(HomeShell),
            matchesGoldenFile('goldens/ap2_puzzle_geschafft_$name.png'),
          );
        }
      },
    );
  }

  // ---- Kriterium 4: Touch-Ziele ≥ 72 dp ------------------------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP2-4: Alle Touch-Ziele im Puzzle und in der Belohnung sind bei $name dp '
      'mindestens 72 dp groß',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffnePuzzle(tester);
        final game = spielVon(tester);

        void pruefeFlutterZiele(String wann) {
          for (final id in touchZiele) {
            expect(
              key(id),
              findsOneWidget,
              reason: '$wann: Touch-Ziel $id fehlt',
            );
            final size = tester.getSize(key(id));
            expect(
              size.width,
              greaterThanOrEqualTo(72),
              reason: '$wann: $id zu schmal: $size',
            );
            expect(
              size.height,
              greaterThanOrEqualTo(72),
              reason: '$wann: $id zu klein: $size',
            );
          }
          for (final (name2, size) in alleTouchFlaechen(tester)) {
            expect(
              size.width,
              greaterThanOrEqualTo(72),
              reason: '$wann: Touch-Fläche $name2 zu schmal: $size',
            );
            expect(
              size.height,
              greaterThanOrEqualTo(72),
              reason: '$wann: Touch-Fläche $name2 zu klein: $size',
            );
          }
        }

        // Zu Beginn: Lautsprecher, Reiter, Brett-Felder, neun Ablage-Teile …
        pruefeFlutterZiele('Puzzle-Beginn');
        pruefeSpielZiele(tester, game, 'Puzzle-Beginn');

        // … nach acht eingelegten Teilen (die Ablage rückt zusammen) …
        await legeTeile(tester, game, 8);
        expect(game.placedCount, 8);
        pruefeFlutterZiele('mit einem Rest-Teil');
        pruefeSpielZiele(tester, game, 'mit einem Rest-Teil');

        // … und in der Belohnung: „Weiter“ und jede weitere Fläche.
        await legeTeile(tester, game, 1);
        await tester.pump(const Duration(milliseconds: 700));
        expect(
          find.text('Super gemacht!'),
          findsOneWidget,
          reason: 'Belohnung muss nach dem Lösen erscheinen',
        );
        pruefeFlutterZiele('Belohnung');
        final weiter = find.ancestor(
          of: find.text('Weiter'),
          matching: find.byWidgetPredicate(
            (w) => w is InkWell || w is GestureDetector,
          ),
        );
        expect(weiter, findsWidgets, reason: '„Weiter“ muss tappbar sein');
        // Mindestens eine der Tipp-Flächen um „Weiter“ ist ein echtes
        // Touch-Ziel (Konvention: Knöpfe 96 dp hoch, mindestens 72 dp).
        final weiterFlaechen = weiter.evaluate().map((e) {
          final render = e.renderObject as RenderBox;
          return render.size;
        }).toList();
        expect(
          weiterFlaechen.any((s) => s.width >= 72 && s.height >= 72),
          isTrue,
          reason:
              'Keine Tipp-Fläche um „Weiter“ ist mindestens 72 dp groß: '
              '$weiterFlaechen',
        );
      },
    );
  }
}
