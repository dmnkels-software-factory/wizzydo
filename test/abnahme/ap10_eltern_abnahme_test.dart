import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/audio/audio_scope.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/audio/presets.dart';
import 'package:lernolino/audio/tone_settings.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/parents/eltern_keys.dart';
import 'package:lernolino/ui/screens/parents/eltern_regler.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/widgets/badge.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/widgets/wizzy_sprechblase.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahme AP10 – Eltern-Bereich mit Ton-Einstellungen (UI-Upgrade, PR #46).
/// Kriterien der Spezifikation:
///
/// 1. „Der Eltern-Bereich öffnet sich gemäß Entwurf 11_eltern.“
/// 2. „Die Ton-Einstellungen öffnen sich als Sheet mit getrennten Reglern für
///    Musik und Effekte.“
/// 3. „Golden-Test für 11_eltern in 800×1280 und 600×960 ist grün, kein
///    Überlauf.“
/// 4. „Touch-Ziele (Regler) sind mindestens 72 dp groß.“
///
/// Erlebt wie ein Elternteil: App öffnen (echte App-Wurzel aus `main.dart`),
/// auf dem Home-Screen den Lautsprecher-Knopf der Kopfleiste lange drücken –
/// das Eltern-Sheet fährt von unten hoch: abgedunkelter Home, weißes Sheet
/// mit runder Oberkante, Griff, „Für Eltern“ mit der Badge „langer Druck
/// auf 🔊“, Abschnitt „Lautstärke“ mit den Segmenten Standard/Kindergarten,
/// die beiden Regler „Musik“ und „Effekte“, Abschnitt „Sticker-Welt“ mit den
/// Karten Prinzessinnen/Fahrzeuge, Abschnitt „Rechen-Start“ mit den Karten
/// Vorschule/Grundschule. Regler ziehen ändert nur seinen Kanal und
/// ist sichtbar; die Presets setzen beide; alles bleibt nach dem Neustart.
/// Schließen durch Tipp neben das Sheet oder Ziehen am Griff. Alles auf
/// beiden Zielgeräten (Fire HD 10 600×960 dp, Lenovo M10 Plus 800×1280 dp)
/// mit geladenen Schriften Fredoka und Nunito.
///
/// Maßgeblich ist der Entwurf `docs/design/entwuerfe/11_eltern.png` (Quelle
/// `docs/design/quellen/build.py`, Abschnitt „11 Eltern: Ton-Einstellungen“,
/// und `screens.css`), Maße im 800×1280-Rahmen, skaliert mit dem
/// Bilderbuch-Maßstab (0,75 bei 600×960; Touch-Ziele nie unter 72 dp):
/// - Sheet: unten bündig, volle Breite, weiß, Radius oben 48, Innenabstand
///   20 oben / 44 seitlich / 54 unten; darüber der abgedunkelte Screen
///   (Tinte 55 %).
/// - Griff 90 × 10 (Radius 5, #E3DDFB), mittig, 26 darunter.
/// - Titelzeile: „Für Eltern“ in Fredoka 700/40 Tinte links, rechts die
///   Badge „langer Druck auf 🔊“ (52 hoch, Radius 26, Fredoka 600/22 Tinte 2
///   auf #F4F1FF, Lautsprecher-Symbol), 14 zwischen beidem.
/// - „Lautstärke“ in Nunito 800/24 Tinte 2, 30 unter der Titelzeile, 14
///   darüber den Segmenten.
/// - Segmente „Standard“ (aktiv: Lila, weiße Schrift, 6 dp Unterrand in
///   Lila-Dunkel) und „Kindergarten“ (#F4F1FF, Tinte), 18 Lücke, Radius 30,
///   Innenabstand 24; Titel Fredoka 700/30, Erklärung Nunito 700/21 (80 %)
///   4 darunter.
/// - Regler „Musik“ / „Effekte“: Beschriftung Nunito 800/24 Tinte 150 breit,
///   18 Lücke, Bahn 18 hoch in Lila-Hell mit Lila-Füllung bis zum Wert,
///   Daumen 40 weiß mittig auf der Bahn. (Abweichung zugunsten der 72-dp-
///     Touch-Ziele: Die Zeilen sind 72 dp hoch, die Bahn liegt mittig.)
/// - „Sticker-Welt“ in Nunito 800/24 Tinte 2, 14 darüber den Karten
///   Prinzessinnen (#FFF0F7, Ring 5 Pink, `sticker_prinzessin`) und Fahrzeuge
///   (#EEF7FF, `sticker_polizei`), Radius 30, Innenabstand 18, Sticker
///   80, 12 zum Namen in Fredoka 700/28 Tinte, 18 zwischen den Karten.
///   (Seit Issue #38 AP4 zeigen die Karten Prinzessin und Polizeifahrzeug
///   sowie 13 darunter die Bestätigungszeile „Die Sticker deines Kindes
///   bleiben erhalten.“ in Nunito 700, mindestens 16 sp, 17 über
///   „Rechen-Start“.)
///
/// **Seit AP5b (Issue 37, Anforderung 10 „Vorschulkinder starten in der
/// Einstiegsstufe“) hat das Sheet einen dritten Abschnitt** – der Entwurf
/// 11_eltern zeigt noch zwei. Das Sheet ist dadurch höher als im Entwurf
/// (rund 72 % der Bildschirmhöhe bei 800×1280, rund 75 % bei 600×960 statt
/// rund 55 %); sichtbar bleiben über dem Sheet die Kopfleiste (Stufe, Sterne,
/// Münzen, Lautsprecher) und Wizzys Begrüßung „Was spielen wir heute?“. Der
/// Entwurf 11_eltern gilt für die beiden oberen Abschnitte unverändert; der
/// dritte folgt derselben Bauart wie „Sticker-Welt“:
/// - „Rechen-Start“ in Nunito 800/24 Tinte 2, 17 unter der Bestätigungszeile
///   (13 unter den Sticker-Welt-Karten), 14 darüber den Karten.
/// - Karten „Vorschule“ (#FFF8DF, runde Zahlen-Kachel „10“ in Gelb, Erklärung
///   „Zählen bis 10“) und „Grundschule“ (Lila-Hell, Kachel „1–4“ in Lila,
///   „Ab Stufe 1“): gleiche Maße wie die Sticker-Welt-Karten (Radius 30,
///   Innenabstand 18, Kachel 80, 12 zum Namen in Fredoka 700/28 Tinte,
///   Erklärung Nunito 700/21 in 80 % Tinte 4 darunter, 18 zwischen den
///   Karten); die zum Stand des Kindes passende Karte trägt den Ring 5 (ein
///   Kind ab „Stufe 1“: „Grundschule“ in Lila).
/// - Seit Issue #8 AP2 folgt unter den Karten des Rechen-Starts bei
///   gewählter „Grundschule“ die Stufen-Zeile: Beschriftung „Stufe“ links
///   (Nunito 800/24 Tinte, 150 breit, 18 Lücke, wie die Reglerzeilen), rechts
///   vier gleich breite Knöpfe „Stufe 1“ … „Stufe 4“ (Fredoka 600/16) in
///   einer 72 dp hohen Touch-Zeile, 13 unter den Karten, 8 zwischen den
///   Knöpfen, die aktuelle Stufe mit weißem Häkchen auf Lila; die Zeile ist
///   der letzte Inhalt, der Sheet-Rand (54) liegt unter ihr. Das Sheet bleibt
///   unter Wizzys Begrüßung: Auf 800×1280 passt alles, auf 600×960 scrollt es
///   innen (die Zeile beginnt sichtbar und ist nach dem Ziehen vollständig
///   sichtbar).
///
/// Sichtbarkeit wird am gerenderten Bild geprüft (Farbe am Bildschirmpunkt
/// aus der Wurzel-Ebene, Muster `captureImage`), nicht nur an Widget-
/// Eigenschaften.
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

  /// Fortschritt wie im Entwurf 11_eltern (Home dahinter: Stufe 4, 24
  /// Sterne, 38 Münzen) – derselbe Stand wie im Entwurf 01_home.
  const standDerEntwurfs = ProgressState(
    solvedPuzzles: 7,
    xp: 24,
    schatzSticker: 2,
    marktSticker: 1,
    muenzen: 38,
    lernstand: Lernstand(klasse: 4),
  );

  late RecordingSoundBackend backend;
  late InMemoryAudioPresetStore store;

  setUp(() {
    backend = RecordingSoundBackend();
    store = InMemoryAudioPresetStore();
  });

  Finder sheet() => find.byType(ElternBereichSheet);
  Finder inSheet(Finder matching) =>
      find.descendant(of: sheet(), matching: matching);
  Finder griff() => inSheet(find.byKey(ElternKeys.griff));
  Finder titel() => inSheet(find.byKey(ElternKeys.titel));
  Finder segmentTouch(AudioPreset preset) =>
      inSheet(find.byKey(ElternKeys.presetTouch(preset)));
  Finder segmentSemantics(AudioPreset preset) =>
      inSheet(find.byKey(ElternKeys.preset(preset)));
  Finder reglerSemantics(String kanal) =>
      inSheet(find.byKey(ElternKeys.regler(kanal)));
  Finder reglerTouch(String kanal) =>
      inSheet(find.byKey(ElternKeys.reglerTouch(kanal)));
  Finder regler(String kanal) => find.ancestor(
        of: reglerSemantics(kanal),
        matching: find.byType(ElternRegler),
      );
  Finder weltKarte(String name) => find.ancestor(
        of: inSheet(find.text(name)),
        matching: find.byType(ElternWeltKarte),
      );

  /// Karte des Rechen-Starts („Vorschule“ / „Grundschule“, AP5b) nach ihrem
  /// Namen; ihre Touch-Fläche ist `touch-eltern-start-<name>`.
  Finder startKarte(String name) => find.ancestor(
        of: inSheet(find.text(name)),
        matching: find.byType(ElternStartKarte),
      );
  Finder startKarteVon(RechenStart start) =>
      find.byKey(ElternKeys.rechenStartTouch(start));

  /// Wert des Reglers [kanal], wie ihn das Sheet gerade zeigt.
  double wertVon(WidgetTester tester, String kanal) =>
      tester.widget<ElternRegler>(regler(kanal)).wert;

  /// Abgelesener Wert des Reglers für Bedienungshilfen („80 %“).
  String? prozentText(WidgetTester tester, String kanal) => tester
      .widget<Semantics>(reglerSemantics(kanal))
      .properties
      .value;

  /// Asset-Pfad eines Bild-Widgets (Image.asset ggf. mit ResizeImage).
  String? assetVon(Image image) {
    final provider = image.image;
    if (provider is AssetImage) return provider.assetName;
    if (provider is ResizeImage && provider.imageProvider is AssetImage) {
      return (provider.imageProvider as AssetImage).assetName;
    }
    return null;
  }

  Finder bild(String asset) =>
      find.byWidgetPredicate((w) => w is Image && assetVon(w) == asset);
  Finder bilderIn(Finder von, String asset) =>
      find.descendant(of: von, matching: bild(asset));

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße;
  /// der Home-Screen ist sichtbar. Über [fortschritt] lässt sich der
  /// Entwurfsstand vorbelegen, über [schluessel] ein Neustart erzwingen
  /// (frischer Zustand, derselbe Ton-Speicher).
  Future<AudioService> starteApp(
    WidgetTester tester,
    Size groesse, {
    ProgressState? fortschritt,
    Key? schluessel,
  }) async {
    stelleGroesseEin(tester, groesse);
    if (fortschritt != null) {
      final controller = ProgressController(initialState: fortschritt);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        LernolinoApp(
          key: schluessel,
          soundBackend: backend,
          presetStore: store,
          progressController: controller,
          stickerWeltStore: InMemoryStickerWeltStore(
            initial: StickerWelt.prinzessinnen,
          ),
        ),
      );
    } else {
      await tester.pumpWidget(
        LernolinoApp(
          key: schluessel,
          soundBackend: backend,
          presetStore: store,
          stickerWeltStore: InMemoryStickerWeltStore(
            initial: StickerWelt.prinzessinnen,
          ),
        ),
      );
    }
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    await dekodiereBilder(tester);
    return tester.widget<AudioScope>(find.byType(AudioScope)).notifier!;
  }

  /// Öffnet den Eltern-Bereich wie ein Elternteil: langes Drücken auf den
  /// Lautsprecher-Knopf der Kopfleiste (Badge des Entwurfs „langer Druck
  /// auf 🔊“) öffnet seit Issue #85 AP2 zuerst die Erwachsenen-Sperre; der
  /// Erwachsene besteht sie, erst dann fährt das Sheet hoch. Wartet, bis das
  /// Sheet offen ist.
  Future<void> oeffneElternbereich(WidgetTester tester) async {
    expect(
      sheet(),
      findsNothing,
      reason: 'Vor dem langen Drücken ist kein Eltern-Sheet offen.',
    );
    expect(
      find.byKey(tonKnopf).hitTestable(),
      findsOneWidget,
      reason:
          'Der Lautsprecher-Knopf muss sichtbar sein (Kopfleiste, '
          'touch-ton).',
    );
    await tester.longPress(find.byKey(tonKnopf).hitTestable());
    await bestaetigeErwachsenenSperre(tester);
    expect(
      sheet(),
      findsOneWidget,
      reason:
          'Langes Drücken auf den Lautsprecher öffnet nach bestandener '
          'Erwachsenen-Sperre den Eltern-Bereich.',
    );
    await dekodiereBilder(tester);
  }

  /// Schließt das Sheet wie ein Elternteil: Tipp neben das Sheet (oben auf
  /// den abgedunkelten Screen).
  Future<void> schliesseMitTippNebenDemSheet(WidgetTester tester) async {
    expect(find.byType(ModalBarrier), findsWidgets);
    await tester.tapAt(const Offset(30, 40));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      sheet(),
      findsNothing,
      reason: 'Tipp neben das Sheet schließt den Eltern-Bereich.',
    );
  }

  /// Schließt das Sheet wie ein Elternteil: Griff nach unten ziehen.
  Future<void> schliesseMitGriff(WidgetTester tester) async {
    expect(find.byType(ModalBarrier), findsWidgets);
    await tester.fling(griff(), const Offset(0, 600), 2000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      sheet(),
      findsNothing,
      reason: 'Ziehen am Griff schließt den Eltern-Bereich.',
    );
  }

  /// Messpunkt auf dem Home oberhalb des Sheets, an dem die Abdunkelung
  /// sichtbar wird: die Lücke zwischen Kopfleiste (Lautsprecher-Knopf) und
  /// Wizzys Begrüßung, rechts außen (Himmel). Seit AP5b beginnt das Sheet
  /// bei rund 31 % der Höhe – der frühere Punkt bei 30 % läge auf ihm.
  Offset homeMesspunkt(WidgetTester tester, Size groesse) {
    final kopfleiste = tester.getRect(find.byType(Kopfleiste));
    final sprechblase = tester.getRect(find.byType(WizzySprechblase));
    return Offset(
      groesse.width - 30,
      (kopfleiste.bottom + sprechblase.top) / 2,
    );
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> bildschirmfoto(WidgetTester tester, String name) async {
    await tester.pump(const Duration(milliseconds: 600));
    Directory('build/abnahme-bilder').createSync(recursive: true);
    final vorher = autoUpdateGoldenFiles;
    autoUpdateGoldenFiles = true;
    try {
      await expectLater(
        find.byType(LernolinoApp),
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } finally {
      autoUpdateGoldenFiles = vorher;
    }
  }

  /// Farben des Bildschirms an [punkte] (logische Koordinaten) – das, was
  /// ein Nutzer dort sieht (Muster `captureImage` aus flutter_test).
  Future<List<Color>> farbenAnPunkten(
    WidgetTester tester,
    List<Offset> punkte,
  ) async {
    final wurzel = tester.binding.renderViews.first;
    final ebene = wurzel.debugLayer! as OffsetLayer;
    final farben = await tester.runAsync(() async {
      final image = await ebene.toImage(wurzel.paintBounds);
      try {
        final bytes = await image.toByteData();
        final massstab =
            image.width /
            (tester.view.physicalSize.width / tester.view.devicePixelRatio);
        Color pixel(Offset punkt) {
          final x = (punkt.dx * massstab).floor().clamp(0, image.width - 1);
          final y = (punkt.dy * massstab).floor().clamp(0, image.height - 1);
          final i = (y * image.width + x) * 4;
          return Color.fromARGB(
            bytes!.getUint8(i + 3),
            bytes.getUint8(i),
            bytes.getUint8(i + 1),
            bytes.getUint8(i + 2),
          );
        }

        return [for (final p in punkte) pixel(p)];
      } finally {
        image.dispose();
      }
    });
    return farben!;
  }

  Future<Color> farbeAmPunkt(WidgetTester tester, Offset punkt) async =>
      (await farbenAnPunkten(tester, [punkt])).single;

  (int, int, int, int) kanaele(Color c) {
    final argb = c.toARGB32();
    return (
      (argb >> 16) & 0xFF,
      (argb >> 8) & 0xFF,
      argb & 0xFF,
      (argb >> 24) & 0xFF,
    );
  }

  int farbAbstand(Color a, Color b) {
    final (r, g, b_, _) = kanaele(a);
    final (r2, g2, b2, _) = kanaele(b);
    return math.max(math.max((r - r2).abs(), (g - g2).abs()), (b_ - b2).abs());
  }

  bool istFarbe(Color c, Color ziel, {int toleranz = 10}) {
    final (_, _, _, a) = kanaele(c);
    return a == 255 && farbAbstand(c, ziel) <= toleranz;
  }

  Future<void> erwarteFarbe(
    WidgetTester tester,
    Offset punkt,
    Color ziel, {
    required String was,
    int toleranz = 10,
  }) async {
    final c = await farbeAmPunkt(tester, punkt);
    expect(
      istFarbe(c, ziel, toleranz: toleranz),
      isTrue,
      reason: '$was bei $punkt zeigt $c, erwartet $ziel (Entwurf 11).',
    );
  }

  /// Der wirksame Textstil wie RichText ihn auflöst.
  TextStyle stilVon(WidgetTester tester, Finder text) {
    final sichtbar = text.hitTestable();
    final finder = sichtbar.evaluate().isNotEmpty ? sichtbar : text;
    final widget = tester.widget<Text>(finder);
    final basis = DefaultTextStyle.of(tester.element(finder)).style
        .merge(widget.style);
    final spanStil = widget.textSpan?.style;
    return spanStil == null ? basis : basis.merge(spanStil);
  }

  void pruefeSchrift(
    WidgetTester tester,
    Finder text, {
    required String was,
    required String familie,
    required FontWeight gewicht,
    required double groesse, // Entwurfsgröße (800×1280)
    required double skala,
    required Color farbe,
  }) {
    final stil = stilVon(tester, text);
    expect(
      stil.fontFamily,
      familie,
      reason: '$was steht in $familie (Konvention Schriften)',
    );
    expect(
      stil.fontWeight,
      gewicht,
      reason: '$was hat Schriftgewicht $gewicht (Entwurf 11)',
    );
    expect(
      stil.fontSize,
      closeTo(groesse * skala, 0.6),
      reason: '$was hat Schriftgröße $groesse dp im Entwurf (skaliert)',
    );
    expect(
      stil.color,
      farbe,
      reason: '$was hat die Textfarbe $farbe (Entwurf 11)',
    );
  }

  /// Rechteck der Bahn (Track) eines Reglers: 18 dp hoch (skaliert), rechts
  /// neben der 150 breiten Beschriftung mit 18 Lücke, bis zum rechten
  /// Sheet-Rand (44).
  Rect bahnVon(WidgetTester tester, String kanal, double skala, double breite) {
    final flaeche = tester.getRect(reglerTouch(kanal));
    final label = inSheet(find.text(kanal == 'musik' ? 'Musik' : 'Effekte'));
    final l = tester.getRect(label);
    return Rect.fromLTRB(
      l.right + 18 * skala,
      flaeche.center.dy - 9 * skala,
      breite - 44 * skala,
      flaeche.center.dy + 9 * skala,
    );
  }

  /// Sichtbarer Zustand eines Reglers: Lila-Füllung von links bis zum Wert,
  /// dahinter Lila-Hell, der weiße Daumen mittig auf dem Wert.
  Future<void> pruefeReglerSichtbar(
    WidgetTester tester,
    String kanal,
    double wert, {
    required double skala,
    required double breite,
  }) async {
    final bahn = bahnVon(tester, kanal, skala, breite);
    final mitte = Offset(0, bahn.height / 2);
    // Füllung: Lila links vom Daumen, Lila-Hell rechts von ihm (Punkte
    // außerhalb des 40-Daumens um den Wert).
    final punkteLinks = <double>[0.04, 0.2, 0.4];
    final punkteRechts = <double>[0.6, 0.8, 0.96];
    final links = <Offset>[
      for (final a in punkteLinks)
        if (a < wert - 0.08) Offset(bahn.left + bahn.width * a, bahn.top) + mitte,
    ];
    final rechts = <Offset>[
      for (final a in punkteRechts)
        if (a > wert + 0.08) Offset(bahn.left + bahn.width * a, bahn.top) + mitte,
    ];
    if (links.isNotEmpty) {
      final farben = await farbenAnPunkten(tester, links);
      for (var i = 0; i < farben.length; i++) {
        expect(
          istFarbe(farben[i], BilderbuchFarben.lila),
          isTrue,
          reason:
              'Regler „$kanal“ ($wert): Füllung links des Wertes bei '
              '${links[i]} zeigt ${farben[i]}, erwartet ${BilderbuchFarben.lila}',
        );
      }
    }
    if (rechts.isNotEmpty) {
      final farben = await farbenAnPunkten(tester, rechts);
      for (var i = 0; i < farben.length; i++) {
        expect(
          istFarbe(farben[i], BilderbuchFarben.lilaHell),
          isTrue,
          reason:
              'Regler „$kanal“ ($wert): Bahn rechts des Wertes bei '
              '${rechts[i]} zeigt ${farben[i]}, erwartet ${BilderbuchFarben.lilaHell}',
        );
      }
    }
    // Daumen: weiß, rund, an der Wert-Position (Mitte der Bahn); er ragt
    // über und unter die 18-hohe Bahn hinaus (Daumen 40, skaliert).
    final daumenMitte = Offset(bahn.left + bahn.width * wert, bahn.center.dy);
    final radius = 20 * skala;
    await erwarteFarbe(
      tester,
      daumenMitte,
      BilderbuchFarben.karte,
      was: 'Daumen des Reglers „$kanal“ ($wert)',
    );
    await erwarteFarbe(
      tester,
      daumenMitte + Offset(0, -0.8 * radius),
      BilderbuchFarben.karte,
      was: 'Daumen des Reglers „$kanal“ ragt über die Bahn',
    );
    await erwarteFarbe(
      tester,
      daumenMitte + Offset(0, 0.8 * radius),
      BilderbuchFarben.karte,
      was: 'Daumen des Reglers „$kanal“ ragt unter die Bahn',
    );
    // Der Daumen hat einen Durchmesser von 40 (skaliert): 90 % des Radius
    // neben seiner Mitte ist er noch da (Weiß auf der Bahn), 110 % daneben
    // nicht mehr (Bahn in Lila-Füllung bzw. Lila-Hell, kein Weiß) – soweit
    // der Punkt noch auf der Bahn liegt (nicht am Bahn-Ende).
    await erwarteFarbe(
      tester,
      daumenMitte + Offset(-0.9 * radius, 0),
      BilderbuchFarben.karte,
      was: 'Daumen des Reglers „$kanal“ ($wert) links',
    );
    await erwarteFarbe(
      tester,
      daumenMitte + Offset(0.9 * radius, 0),
      BilderbuchFarben.karte,
      was: 'Daumen des Reglers „$kanal“ ($wert) rechts',
    );
    if (wert > 0.1) {
      final bahnLinks = await farbeAmPunkt(
        tester,
        daumenMitte + Offset(-1.1 * radius, 0),
      );
      expect(
        istFarbe(bahnLinks, BilderbuchFarben.lila),
        isTrue,
        reason:
            'Links der Daumen-Mitte „$kanal“ liegt wieder die Füllung '
            '(Lila): $bahnLinks',
      );
    }
    if (wert < 0.9) {
      final bahnRechts = await farbeAmPunkt(
        tester,
        daumenMitte + Offset(1.1 * radius, 0),
      );
      expect(
        istFarbe(bahnRechts, BilderbuchFarben.lilaHell),
        isTrue,
        reason:
            'Rechts der Daumen-Mitte „$kanal“ liegt wieder die Bahn '
            '(Lila-Hell): $bahnRechts',
      );
    }
  }

  /// Prüft das offene Sheet gegen den Entwurf 11_eltern im Standard-Zustand
  /// (Musik 80 %, Effekte 100 %, „Standard“ gewählt, Prinzessinnen mit
  /// Ring): Aufbau von oben nach unten, Texte, Schriften, Grafiken aus
  /// `assets/ui/` auf ihren Entwurfs-Plätzen, sichtbare Farben – nichts
  /// überlappt, alles vollständig auf dem Bildschirm, kein Überlauf.
  Future<void> pruefeElternbereich(
    WidgetTester tester,
    Size groesse, {
    required Color homeVorher,
    required Offset messpunktHome,
  }) async {
    final mass = '${groesse.width.toInt()}×${groesse.height.toInt()} dp';
    expect(
      tester.takeException(),
      isNull,
      reason: 'Bei $mass darf nichts überlaufen (RenderFlex-Overflow o. ä.).',
    );
    final skala = BilderbuchSkala.fuer(groesse);
    final breite = groesse.width;
    final hoehe = groesse.height;

    expect(
      sheet(),
      findsOneWidget,
      reason: 'Der Eltern-Bereich (11_eltern) ist als Sheet offen.',
    );
    expect(
      find.byType(HomeScreen),
      findsOneWidget,
      reason: 'Der Home-Screen bleibt hinter dem Sheet stehen.',
    );
    expect(
      find.byType(ModalBarrier),
      findsWidgets,
      reason: 'Das Sheet liegt als Route über dem Screen (Barriere).',
    );
    expect(find.byType(ElternBereichSheet), findsOneWidget);
    expect(
      find.byType(Slider),
      findsNothing,
      reason:
          'Die Regler sind die gezeichneten Bahnen des Entwurfs (Lila-Füllung, '
          'weißer Daumen), keine Material-Slider.',
    );
    expect(
      find.descendant(of: sheet(), matching: find.byType(CustomPaint)),
      findsNothing,
      reason: 'Keine gemalten Grafiken im Eltern-Bereich (Konvention)',
    );

    // Abgedunkelter Screen dahinter (Tinte 55 % über dem Home).
    final homeDanach = await farbeAmPunkt(tester, messpunktHome);
    final (hr, hg, hb, _) = kanaele(homeVorher);
    final erwartet = Color.fromARGB(
      255,
      (hr * 0.45 + 30 * 0.55).round(),
      (hg * 0.45 + 20 * 0.55).round(),
      (hb * 0.45 + 80 * 0.55).round(),
    );
    expect(
      farbAbstand(homeDanach, erwartet),
      lessThanOrEqualTo(16),
      reason:
          'Der Home-Screen hinter dem Sheet ist abgedunkelt (rgba(30,20,80,.55)): '
          '$homeVorher → $homeDanach, erwartet ~$erwartet',
    );

    // Sheet: unten bündig, volle Breite, weiß, Radius oben 48,
    // Innenabstand 20/44/54.
    final sRect = tester.getRect(sheet());
    expect(sRect.left, closeTo(0, 0.5));
    expect(sRect.right, closeTo(breite, 0.5));
    expect(sRect.bottom, closeTo(hoehe, 0.5));
    expect(sRect.top, greaterThanOrEqualTo(0));
    // Das Sheet lässt den Home-Screen sichtbar: Kopfleiste (Stufe, Sterne,
    // Münzen, Lautsprecher) und Wizzys Begrüßung stehen frei über ihm. Seit
    // AP5b (dritter Abschnitt „Rechen-Start“) ist es dafür höher als im
    // Entwurf 11_eltern (~55 %): rund 69 % (800×1280) bzw. rund 72 %
    // (600×960) der Bildschirmhöhe – und nie ein Vollbild-Sheet.
    final sprechblase = tester.getRect(find.byType(WizzySprechblase));
    expect(
      sRect.top,
      greaterThanOrEqualTo(sprechblase.bottom),
      reason:
          'Das Sheet beginnt unter Wizzys Begrüßung – Kopfleiste und Begrüßung '
          'des Home-Screens bleiben sichtbar (Sheet oben ${sRect.top}, '
          'Begrüßung unten ${sprechblase.bottom})',
    );
    expect(
      sRect.height,
      lessThan(hoehe * 0.8),
      reason: 'Das Sheet lässt den Home-Screen sichtbar (seit AP5b: ~69 % '
          'bzw. ~72 % der Höhe)',
    );
    final material = tester.widget<Material>(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Material),
      ),
    );
    expect(material.color, BilderbuchFarben.karte, reason: 'Sheet weiß');
    expect(
      material.shape,
      RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(48 * skala),
        ),
      ),
      reason: 'Sheet: Radius oben 48 (border-radius:48px 48px 0 0)',
    );

    // Griff 90 × 10, mittig, 20 unter der Oberkante, 26 darunter.
    expect(griff(), findsOneWidget, reason: 'Griff (eltern-griff)');
    final gRect = tester.getRect(griff());
    expect(gRect.size, Size(90 * skala, 10 * skala));
    expect(gRect.center.dx, closeTo(breite / 2, 0.5));
    expect(gRect.top, closeTo(sRect.top + 20 * skala, 1));
    final gKasten = tester.widget<Container>(griff());
    final gDeko = gKasten.decoration as BoxDecoration;
    expect(gDeko.color, BilderbuchFarben.elternGriff, reason: 'Griff #E3DDFB');
    expect(gDeko.borderRadius, BorderRadius.circular(5 * skala));
    await erwarteFarbe(
      tester,
      gRect.center,
      BilderbuchFarben.elternGriff,
      was: 'Griff',
    );

    // Titelzeile: „Für Eltern“ Fredoka 700/40 Tinte links (44), rechts die
    // Badge „langer Druck auf 🔊“ (52 hoch, #F4F1FF, Fredoka 600/22 Tinte 2,
    // Lautsprecher-Symbol), 26 unter dem Griff, 14 zwischen.
    expect(titel().hitTestable(), findsOneWidget);
    final tRect = tester.getRect(titel());
    expect(tester.widget<Text>(titel()).data, 'Für Eltern');
    pruefeSchrift(
      tester,
      titel(),
      was: 'Titel „Für Eltern“',
      familie: 'Fredoka',
      gewicht: FontWeight.w700,
      groesse: 40,
      skala: skala,
      farbe: BilderbuchFarben.ink,
    );
    expect(tRect.left, closeTo(44 * skala, 1));
    expect(tRect.top, closeTo(gRect.bottom + 26 * skala, 1.5));
    final badgeText = inSheet(find.text('langer Druck auf'));
    expect(badgeText, findsOneWidget);
    final badge = find.ancestor(
      of: badgeText,
      matching: find.byType(BilderbuchBadge),
    );
    expect(badge, findsOneWidget, reason: 'Badge „langer Druck auf 🔊“');
    final bKasten = tester
        .widget<Container>(
          find.descendant(of: badge, matching: find.byType(Container)).first,
        );
    final bDeko = bKasten.decoration as BoxDecoration;
    expect(bDeko.color, BilderbuchFarben.elternSegmentAus);
    expect(bDeko.borderRadius, BorderRadius.circular(26 * skala));
    final bRect = tester.getRect(badge);
    expect(bRect.height, closeTo(52 * skala, 1));
    expect(
      bRect.right,
      closeTo(breite - 44 * skala, 1),
      reason:
          'Badge „langer Druck auf 🔊“ schließt rechts bündig mit dem '
          'Sheet-Rand ab (Entwurf: Freiraum .sp zwischen Titel und Badge, '
          'padding 44) – liegt ${breite - 44 * skala - bRect.right} dp zu '
          'weit links',
    );
    expect(bRect.top, closeTo(tRect.top, 1.5), reason: 'Badge oben bündig');
    final symbol = find.descendant(of: badge, matching: find.byIcon(Icons.volume_up));
    expect(symbol, findsOneWidget, reason: 'Lautsprecher-Symbol der Badge');
    expect(tester.widget<Icon>(symbol).size, closeTo(26 * skala, 0.01));
    pruefeSchrift(
      tester,
      badgeText,
      was: 'Badge „langer Druck auf“',
      familie: 'Fredoka',
      gewicht: FontWeight.w600,
      groesse: 22,
      skala: skala,
      farbe: BilderbuchFarben.ink2,
    );
    expect(
      tester.getRect(badgeText).left -
          tester.getRect(symbol).right,
      closeTo(8 * skala, 1),
      reason: '8 zwischen Lautsprecher und Badge-Text (.badge gap:8px)',
    );
    expect(
      tester.getRect(badge).left - tRect.right,
      greaterThanOrEqualTo(14 * skala - 0.5),
      reason: 'Mindestens 14 zwischen Titel und Badge (gap:14px)',
    );
    await erwarteFarbe(
      tester,
      Offset(bRect.left + 8 * skala, bRect.center.dy),
      BilderbuchFarben.elternSegmentAus,
      was: 'Badge „langer Druck auf“ (#F4F1FF)',
    );
    await erwarteFarbe(
      tester,
      Offset(sRect.left + 20 * skala, sRect.top + 20 * skala),
      BilderbuchFarben.karte,
      was: 'Sheet (weiß) links neben dem Griff',
    );

    // „Lautstärke“ Nunito 800/24 Tinte 2, 30 unter der Titelzeile, 14
    // darüber den Segmenten.
    final label = inSheet(find.text('Lautstärke'));
    expect(label, findsOneWidget);
    pruefeSchrift(
      tester,
      label,
      was: '„Lautstärke“',
      familie: 'Nunito',
      gewicht: FontWeight.w800,
      groesse: 24,
      skala: skala,
      farbe: BilderbuchFarben.ink2,
    );
    final lRect = tester.getRect(label);
    expect(lRect.left, closeTo(44 * skala, 1));
    expect(
      lRect.top - math.max(tRect.bottom, bRect.bottom),
      closeTo(30 * skala, 1.5),
      reason: '„Lautstärke“ 30 unter der Titelzeile (margin:30px 0 14px)',
    );

    // Segmente „Standard“ (aktiv) und „Kindergarten“: 14 unter der
    // Überschrift, 18 Lücke, gleich breit, Radius 30, Innenabstand 24.
    final stdRect = tester.getRect(segmentTouch(AudioPreset.standard));
    final kgRect = tester.getRect(segmentTouch(AudioPreset.kindergarten));
    expect(stdRect.top, closeTo(lRect.bottom + 14 * skala, 1.5));
    expect(stdRect.left, closeTo(44 * skala, 1));
    expect(kgRect.right, closeTo(breite - 44 * skala, 1));
    expect(kgRect.left - stdRect.right, closeTo(18 * skala, 1));
    expect(stdRect.width, closeTo(kgRect.width, 1));
    expect(stdRect.height, closeTo(kgRect.height, 0.5));
    expect(
      stdRect.height,
      closeTo(118.3 * skala, 2),
      reason: 'Segment: 24 + 30·1,3 + 4 + 21·1,3 + 24',
    );
    final stdDeko =
        (tester.widget<Container>(segmentTouch(AudioPreset.standard)).decoration
            as BoxDecoration);
    expect(stdDeko.color, BilderbuchFarben.lila, reason: '„Standard“ aktiv');
    expect(stdDeko.borderRadius, BorderRadius.circular(30 * skala));
    expect(
      stdDeko.boxShadow,
      anyElement(
        isA<BoxShadow>()
            .having((s) => s.color, 'color', BilderbuchFarben.lilaDunkel)
            .having((s) => s.offset, 'offset', Offset(0, 6 * skala)),
      ),
      reason: 'Aktives Segment: Unterrand 6 in Lila-Dunkel (0 6px 0 var(--lila-d))',
    );
    final kgDeko =
        (tester.widget<Container>(segmentTouch(AudioPreset.kindergarten)).decoration
            as BoxDecoration);
    expect(kgDeko.color, BilderbuchFarben.elternSegmentAus);
    expect(kgDeko.borderRadius, BorderRadius.circular(30 * skala));
    for (final (preset, r, aktiv) in <(AudioPreset, Rect, bool)>[
      (AudioPreset.standard, stdRect, true),
      (AudioPreset.kindergarten, kgRect, false),
    ]) {
      final textFarbe = aktiv ? BilderbuchFarben.karte : BilderbuchFarben.ink;
      final name = inSheet(find.text(preset.titel));
      expect(name, findsOneWidget, reason: 'Segment „${preset.titel}“');
      pruefeSchrift(
        tester,
        name,
        was: 'Segment „${preset.titel}“',
        familie: 'Fredoka',
        gewicht: FontWeight.w700,
        groesse: 30,
        skala: skala,
        farbe: textFarbe,
      );
      final nRect = tester.getRect(name);
      expect(nRect.left, closeTo(r.left + 24 * skala, 1));
      expect(nRect.top, closeTo(r.top + 24 * skala, 1.5));
      final hinweis = inSheet(find.text(preset.hinweis));
      expect(hinweis, findsOneWidget, reason: 'Erklärung „${preset.hinweis}“');
      final hStil = stilVon(tester, hinweis);
      expect(
        hStil.fontFamily,
        'Nunito',
        reason: 'Erklärung „${preset.hinweis}“ in Nunito',
      );
      expect(hStil.fontWeight, FontWeight.w700);
      expect(hStil.fontSize, closeTo(21 * skala, 0.6));
      expect(
        hStil.color,
        textFarbe.withValues(alpha: 0.8),
        reason: 'Erklärung „${preset.hinweis}“ in 80 % der Textfarbe',
      );
      expect(
        tester.getRect(hinweis).top - nRect.bottom,
        closeTo(4 * skala, 1.5),
        reason: 'Erklärung 4 unter dem Segment-Titel',
      );
      // Gewählt/nicht gewählt für Bedienungshilfen.
      expect(
        tester
            .widget<Semantics>(segmentSemantics(preset))
            .properties
            .selected,
        aktiv,
        reason: 'Segment „${preset.titel}“ ist ${aktiv ? 'gewählt' : 'nicht gewählt'}',
      );
    }
    await erwarteFarbe(
      tester,
      Offset(stdRect.left + 8 * skala, stdRect.center.dy),
      BilderbuchFarben.lila,
      was: 'Segment „Standard“ (Lila)',
    );
    await erwarteFarbe(
      tester,
      Offset(stdRect.center.dx, stdRect.bottom + 3 * skala),
      BilderbuchFarben.lilaDunkel,
      was: 'Unterrand „Standard“ (Lila-Dunkel)',
    );
    await erwarteFarbe(
      tester,
      Offset(kgRect.left + 8 * skala, kgRect.center.dy),
      BilderbuchFarben.elternSegmentAus,
      was: 'Segment „Kindergarten“ (#F4F1FF)',
    );

    // Regler „Musik“ (80 %) und „Effekte“ (100 %): Zeilen 72 hoch (Touch),
    // Bahn 18 hoch mittig; Beschriftung 150 breit, 18 Lücke, Bahn bis 44
    // an den rechten Rand. Standard: Musik 80 %, Effekte 100 %.
    expect(
      inSheet(find.byType(ElternRegler)),
      findsNWidgets(2),
      reason: 'Getrennte Regler für Musik und Effekte',
    );
    final musikRect = tester.getRect(reglerTouch('musik'));
    final effRect = tester.getRect(reglerTouch('effekte'));
    expect(musikRect.top, closeTo(stdRect.bottom + 8 * skala, 1.5));
    expect(musikRect.height, closeTo(72, 0.5));
    expect(effRect.height, closeTo(72, 0.5));
    expect(
      effRect.top - musikRect.bottom,
      closeTo(4 * skala, 0.5),
      reason: '4 zwischen den Regler-Zeilen (zwei 72-dp-Flächen)',
    );
    expect(musikRect.left, closeTo(effRect.left, 0.5));
    expect(musikRect.right, closeTo(effRect.right, 0.5));
    for (final (kanal, r, wert) in <(String, Rect, double)>[
      ('musik', musikRect, 0.8),
      ('effekte', effRect, 1.0),
    ]) {
      final text = kanal == 'musik' ? 'Musik' : 'Effekte';
      final l = tester.getRect(inSheet(find.text(text)));
      pruefeSchrift(
        tester,
        inSheet(find.text(text)),
        was: 'Regler „$text“',
        familie: 'Nunito',
        gewicht: FontWeight.w800,
        groesse: 24,
        skala: skala,
        farbe: BilderbuchFarben.ink,
      );
      expect(l.left, closeTo(44 * skala, 1));
      expect(l.width, closeTo(150 * skala, 1), reason: 'Beschriftung 150 breit');
      expect(l.center.dy, closeTo(r.center.dy, 1.5));
      final bahn = bahnVon(tester, kanal, skala, breite);
      expect(
        bahn.left - l.right,
        closeTo(18 * skala, 1),
        reason: '18 zwischen Beschriftung und Bahn',
      );
      expect(bahn.height, closeTo(18 * skala, 0.5), reason: 'Bahn 18 hoch');
      expect(
        tester.widget<ElternRegler>(regler(kanal)).label,
        text,
        reason: 'Der Regler $kanal heißt „$text“',
      );
      expect(
        wertVon(tester, kanal),
        closeTo(wert, 1e-9),
        reason: 'Standard: „$text“ bei ${(wert * 100).round()} %',
      );
      expect(
        prozentText(tester, kanal),
        '${(wert * 100).round()} %',
        reason: 'Regler „$text“ liest den Wert vor',
      );
      await pruefeReglerSichtbar(
        tester,
        kanal,
        wert,
        skala: skala,
        breite: breite,
      );
    }

    // „Sticker-Welt“ Nunito 800/24 Tinte 2, 16,5 unter den Regler-Zeilen,
    // 14 darüber den Karten.
    final weltLabel = inSheet(find.text('Sticker-Welt'));
    expect(weltLabel, findsOneWidget);
    pruefeSchrift(
      tester,
      weltLabel,
      was: '„Sticker-Welt“',
      familie: 'Nunito',
      gewicht: FontWeight.w800,
      groesse: 24,
      skala: skala,
      farbe: BilderbuchFarben.ink2,
    );
    final wlRect = tester.getRect(weltLabel);
    expect(wlRect.left, closeTo(44 * skala, 1));
    expect(wlRect.top, closeTo(effRect.bottom + 16.5 * skala, 1.5));

    // Karten Prinzessinnen (Ring Pink) und Fahrzeuge: 14 unter der
    // Überschrift, 18 Lücke, Radius 30, Innenabstand 18, Sticker 80, 12 zum
    // Namen; 30 unter den Karten die Überschrift des dritten Abschnitts
    // (seit AP5b; im Entwurf 11_eltern liegen die Karten hier noch mit 54
    // am Sheet-Rand).
    final pKarte = weltKarte('Prinzessinnen');
    final fKarte = weltKarte('Fahrzeuge');
    expect(pKarte, findsOneWidget);
    expect(fKarte, findsOneWidget);
    final pRect = tester.getRect(pKarte);
    final fRect = tester.getRect(fKarte);
    expect(pRect.top, closeTo(wlRect.bottom + 14 * skala, 1.5));
    expect(fRect.top, closeTo(pRect.top, 0.5));
    expect(pRect.left, closeTo(44 * skala, 1));
    expect(fRect.right, closeTo(breite - 44 * skala, 1));
    expect(fRect.left - pRect.right, closeTo(18 * skala, 1));
    expect(pRect.width, closeTo(fRect.width, 1));
    expect(pRect.height, closeTo(116 * skala, 1.5));
    expect(fRect.height, closeTo(116 * skala, 1.5));
    final pDeko =
        (tester.widget<Container>(
                  find.descendant(of: pKarte, matching: find.byType(Container)).first,
                ).decoration
            as BoxDecoration);
    expect(pDeko.color, BilderbuchFarben.elternWeltPrinzessinnen);
    expect(pDeko.borderRadius, BorderRadius.circular(30 * skala));
    expect(
      pDeko.boxShadow,
      anyElement(
        isA<BoxShadow>()
            .having((s) => s.color, 'color', BilderbuchFarben.pink)
            .having((s) => s.spreadRadius, 'spread', 5 * skala)
            .having((s) => s.offset, 'offset', Offset.zero),
      ),
      reason: 'Prinzessinnen: Ring 5 Pink (box-shadow:0 0 0 5px var(--pink))',
    );
    final fDeko =
        (tester.widget<Container>(
                  find.descendant(of: fKarte, matching: find.byType(Container)).first,
                ).decoration
            as BoxDecoration);
    expect(fDeko.color, BilderbuchFarben.elternWeltFahrzeuge);
    expect(fDeko.borderRadius, BorderRadius.circular(30 * skala));
    expect(
      fDeko.boxShadow ?? const <BoxShadow>[],
      isEmpty,
      reason: 'Nur die gewählte Welt trägt den Ring',
    );
    for (final (karte, r, name, asset) in <(Finder, Rect, String, String)>[
      (pKarte, pRect, 'Prinzessinnen', BilderbuchAssets.stickerPrinzessin),
      (fKarte, fRect, 'Fahrzeuge', BilderbuchAssets.stickerPolizei),
    ]) {
      expect(
        tester.widget<ElternWeltKarte>(karte).ausgewaehlt,
        name == 'Prinzessinnen',
        reason: '„$name“ ${name == 'Prinzessinnen' ? 'ist gewählt (Ring)' : 'ist nicht gewählt'}',
      );
      final sticker = bilderIn(karte, asset);
      expect(
        sticker,
        findsOneWidget,
        reason: 'Karte „$name“ zeigt $asset aus assets/ui/',
      );
      final stRect = tester.getRect(sticker);
      expect(stRect.size, Size(80 * skala, 80 * skala), reason: 'Sticker 80');
      expect(stRect.left, closeTo(r.left + 18 * skala, 1));
      expect(stRect.center.dy, closeTo(r.center.dy, 1.5));
      expect(
        tester.widget<Image>(sticker).fit,
        BoxFit.contain,
        reason: 'Sticker nie verzerren (Konvention)',
      );
      final nameText = inSheet(find.text(name));
      pruefeSchrift(
        tester,
        nameText,
        was: '„$name“',
        familie: 'Fredoka',
        gewicht: FontWeight.w700,
        groesse: 28,
        skala: skala,
        farbe: BilderbuchFarben.ink,
      );
      expect(
        tester.getRect(nameText).left - stRect.right,
        closeTo(12 * skala, 1),
        reason: '12 zwischen Sticker und Name',
      );
      // Sichtbar: Der Sticker ist dekodiert und zu sehen – ein Raster über
      // seiner Fläche trifft Punkte, die klar (Abstand > 40) vom Karten-
      // Hintergrund abweichen (Prinzessin bzw. Polizeifahrzeug); ohne Sticker
      // gäbe es keine solchen Punkte.
      final raster = <Offset>[
        for (var ix = 1; ix <= 12; ix++)
          for (var iy = 1; iy <= 12; iy++)
            Offset(
              stRect.left + stRect.width * ix / 13,
              stRect.top + stRect.height * iy / 13,
            ),
      ];
      final farben = await farbenAnPunkten(tester, raster);
      final hintergrund = await farbeAmPunkt(
        tester,
        Offset(r.left + 6 * skala, r.center.dy),
      );
      final abweichend = farben.where((c) => farbAbstand(c, hintergrund) > 40);
      expect(
        abweichend.length,
        greaterThanOrEqualTo(5),
        reason:
            'Sticker „$name“ ist sichtbar (Farben des Vorschaustickers heben '
            'sich klar vom Karten-Hintergrund $hintergrund ab): nur '
            '${abweichend.length} von ${farben.length} Rasterpunkten klar '
            'abweichend',
      );
    }
    await erwarteFarbe(
      tester,
      Offset(pRect.left + 6 * skala, pRect.center.dy),
      BilderbuchFarben.elternWeltPrinzessinnen,
      was: 'Karte „Prinzessinnen“ (#FFF0F7)',
    );
    await erwarteFarbe(
      tester,
      Offset(fRect.left + 6 * skala, fRect.center.dy),
      BilderbuchFarben.elternWeltFahrzeuge,
      was: 'Karte „Fahrzeuge“ (#EEF7FF)',
    );
    await erwarteFarbe(
      tester,
      Offset(pRect.center.dx, pRect.top - 2.5 * skala),
      BilderbuchFarben.pink,
      was: 'Ring „Prinzessinnen“ (Pink) oben',
    );
    await erwarteFarbe(
      tester,
      Offset(pRect.left - 2.5 * skala, pRect.center.dy),
      BilderbuchFarben.pink,
      was: 'Ring „Prinzessinnen“ (Pink) links',
    );

    // Bestätigungszeile unter den Sticker-Welt-Karten (Issue #38 AP4):
    // 13 unter den Welt-Karten, 17 über „Rechen-Start“, Fließtext ≥ 16 sp.
    final bestaetigung = inSheet(find.byKey(ElternKeys.weltBestaetigung));
    expect(bestaetigung, findsOneWidget);
    final bestaetigungText = inSheet(
      find.text(ElternTexte.stickerBleibenErhalten),
    );
    expect(bestaetigungText, findsOneWidget);
    final bHinweisRect = tester.getRect(bestaetigung);
    expect(bHinweisRect.left, closeTo(44 * skala, 1));
    expect(
      bHinweisRect.top - pRect.bottom,
      closeTo(BilderbuchMasse.elternWeltHinweisOben * skala, 1.5),
      reason: 'Bestätigungszeile 13 unter den Sticker-Welt-Karten (AP4)',
    );
    final hinweisStil = stilVon(tester, bestaetigungText);
    expect(hinweisStil.fontFamily, 'Nunito');
    expect(hinweisStil.fontWeight, FontWeight.w700);
    expect(
      hinweisStil.fontSize,
      closeTo(
        math.max(
          BilderbuchMasse.elternFliesstextMin,
          BilderbuchSchrift.elternWeltHinweis.fontSize! * skala,
        ),
        0.6,
      ),
    );
    expect(hinweisStil.fontSize, greaterThanOrEqualTo(16));
    expect(hinweisStil.color, BilderbuchFarben.ink2);

    // „Rechen-Start“ (AP5b): Nunito 800/24 Tinte 2, 17 unter der
    // Bestätigungszeile, 14 darüber den Karten Vorschule/Grundschule –
    // dieselbe Bauart wie der Abschnitt darüber.
    final startLabel = inSheet(find.text('Rechen-Start'));
    expect(startLabel, findsOneWidget);
    pruefeSchrift(
      tester,
      startLabel,
      was: '„Rechen-Start“',
      familie: 'Nunito',
      gewicht: FontWeight.w800,
      groesse: 24,
      skala: skala,
      farbe: BilderbuchFarben.ink2,
    );
    final slRect = tester.getRect(startLabel);
    expect(slRect.left, closeTo(44 * skala, 1));
    expect(
      slRect.top - bHinweisRect.bottom,
      closeTo(BilderbuchMasse.elternWeltHinweisUnten * skala, 1.5),
      reason: '„Rechen-Start“ 17 unter der Bestätigungszeile (Issue #38 AP4)',
    );

    // Karten „Vorschule“ (Ring Gelb-Dunkel, wenn gewählt) und „Grundschule“:
    // 14 unter der Überschrift, 18 Lücke, Radius 30, Innenabstand 18,
    // Kachel 80, 12 zum Namen; gleiche Maße wie die Sticker-Welt-Karten.
    // Seit Issue #8 AP2 folgt unter den Karten die Stufen-Zeile (unten), der
    // Sheet-Rand (padding-bottom:54px) liegt unter ihr.
    final vKarte = startKarte('Vorschule');
    final gKarte = startKarte('Grundschule');
    expect(vKarte, findsOneWidget);
    expect(gKarte, findsOneWidget);
    expect(startKarteVon(RechenStart.vorschule), findsOneWidget);
    expect(startKarteVon(RechenStart.grundschule), findsOneWidget);
    final vRect = tester.getRect(vKarte);
    final gsRect = tester.getRect(gKarte);
    expect(vRect.top, closeTo(slRect.bottom + 14 * skala, 1.5));
    expect(gsRect.top, closeTo(vRect.top, 0.5));
    expect(vRect.left, closeTo(44 * skala, 1));
    expect(gsRect.right, closeTo(breite - 44 * skala, 1));
    expect(gsRect.left - vRect.right, closeTo(18 * skala, 1));
    expect(vRect.width, closeTo(gsRect.width, 1));
    expect(
      vRect.width,
      closeTo(pRect.width, 1),
      reason: 'Die Karten des Rechen-Starts sind so breit wie die Sticker-Welt-Karten',
    );
    expect(vRect.height, closeTo(116 * skala, 1.5));
    expect(gsRect.height, closeTo(116 * skala, 1.5));

    // Stufen-Zeile (Issue #8 AP2): Unter den Karten des Rechen-Starts – seit
    // diesem Paket nicht mehr die letzte Zeile – steht bei gewählter
    // „Grundschule“ die Zeile „Stufe“: Beschriftung links wie bei den
    // Reglerzeilen (150 breit, 18 Lücke), rechts vier gleich breite Knöpfe
    // „Stufe 1“ … „Stufe 4“ in einer 72 dp hohen Touch-Zeile (8 Lücke,
    // rechts bündig mit den Karten), die Zeile 13 unter den Karten; die
    // aktuelle Stufe trägt das Häkchen. Die Zeile ist der letzte Inhalt des
    // Sheets, der Sheet-Rand (padding-bottom:54px) liegt unter ihr.
    final stufeLabel = inSheet(find.text(ElternTexte.stufe));
    expect(stufeLabel, findsOneWidget, reason: 'Beschriftung „Stufe“');
    pruefeSchrift(
      tester,
      stufeLabel,
      was: '„Stufe“',
      familie: 'Nunito',
      gewicht: FontWeight.w800,
      groesse: 24,
      skala: skala,
      farbe: BilderbuchFarben.ink,
    );
    final stufeLabelRect = tester.getRect(stufeLabel);
    expect(stufeLabelRect.left, closeTo(44 * skala, 1));
    final stufenTouch = <Rect>[
      for (var stufe = Lernstand.startStufe; stufe <= Lernstand.maxKlasse; stufe++)
        tester.getRect(inSheet(find.byKey(ElternStufeKeys.touch(stufe)))),
    ];
    for (var stufe = Lernstand.maxKlasse; stufe >= Lernstand.startStufe; stufe--) {
      expect(
        inSheet(find.text('Stufe $stufe')),
        findsOneWidget,
        reason: 'Knopf „Stufe $stufe“ im Eltern-Bereich',
      );
    }
    final stufenZeile = Rect.fromLTRB(
      stufenTouch.first.left,
      stufenTouch.first.top,
      stufenTouch.last.right,
      stufenTouch.first.bottom,
    );
    expect(
      stufenZeile.top - gsRect.bottom,
      closeTo(BilderbuchMasse.elternStufeOben * skala, 1.5),
      reason: 'Stufen-Zeile 13 unter den Karten des Rechen-Starts',
    );
    expect(
      stufenZeile.height,
      closeTo(BilderbuchMasse.touchMin, 0.5),
      reason: 'Touch-Zeile der Stufen-Knöpfe 72 dp hoch',
    );
    expect(
      stufenZeile.right,
      closeTo(breite - 44 * skala, 1),
      reason: 'Stufen-Knöpfe rechts bündig mit den Karten',
    );
    expect(
      stufenZeile.left - stufeLabelRect.left,
      closeTo(
        (BilderbuchMasse.elternReglerLabel + BilderbuchMasse.elternReglerGap) *
            skala,
        1.5,
      ),
      reason: 'Beschriftung „Stufe“ 150 breit, 18 Lücke (wie die Reglerzeilen)',
    );
    // Die aktuelle Stufe des Kindes – die Stufen-Pille des Home dahinter
    // (frisch „Stufe 1“, Entwurfsstand „Stufe 4“) – ist die markierte.
    final pille = tester.widget<Text>(
      find.descendant(
        of: find.byType(Kopfleiste),
        matching: find.textContaining(RegExp(r'^Stufe \d$')),
      ),
    );
    final aktuelleStufe = int.parse(pille.data!.substring('Stufe '.length));
    for (var i = 0; i < stufenTouch.length; i++) {
      final r = stufenTouch[i];
      expect(r.width, closeTo(stufenTouch.first.width, 0.5),
          reason: 'Stufen-Knöpfe gleich breit (Knopf ${i + 1})');
      expect(r.width, greaterThanOrEqualTo(72),
          reason: 'Stufen-Knopf ${i + 1} mindestens 72 dp breit');
      expect(r.top, closeTo(stufenZeile.top, 0.01));
      expect(r.bottom, closeTo(stufenZeile.bottom, 0.01));
      if (i > 0) {
        expect(
          r.left - stufenTouch[i - 1].right,
          closeTo(BilderbuchMasse.elternStufeGap * skala, 1),
          reason: '8 zwischen „Stufe $i“ und „Stufe ${i + 1}“',
        );
      }
      // Fredoka 600/16 unskaliert (Erwachsenen-Bedienelement): weiß auf der
      // gewählten Stufe, Lila auf den übrigen.
      pruefeSchrift(
        tester,
        inSheet(find.text('Stufe ${i + 1}')),
        was: '„Stufe ${i + 1}“',
        familie: 'Fredoka',
        gewicht: FontWeight.w600,
        groesse: 16,
        skala: 1,
        farbe: i + 1 == aktuelleStufe
            ? BilderbuchFarben.elternStufeAktivText
            : BilderbuchFarben.elternStufeText,
      );
    }
    // Die Zeile ist der letzte Inhalt: Der Inhalt endet mit ihr, der
    // Sheet-Rand (54, padding-bottom:54px) liegt unter ihr.
    final inhaltRect = tester.getRect(inSheet(find.byType(ElternBereichInhalt)));
    expect(
      inhaltRect.bottom,
      closeTo(stufenZeile.bottom, 0.5),
      reason: 'Die Stufen-Zeile ist die letzte Zeile des Sheet-Inhalts',
    );
    expect(
      tester
          .widget<SingleChildScrollView>(inSheet(find.byKey(ElternKeys.sheet)))
          .padding,
      EdgeInsets.fromLTRB(
        BilderbuchMasse.elternPaddingHorizontal * skala,
        BilderbuchMasse.elternPaddingOben * skala,
        BilderbuchMasse.elternPaddingHorizontal * skala,
        BilderbuchMasse.elternPaddingUnten * skala,
      ),
      reason: 'Sheet-Innenabstand 20 oben / 44 seitlich / 54 unten '
          '(padding-bottom:54px unter der Stufen-Zeile)',
    );
    // Die aktuelle Stufe ist markiert: genau ein Häkchen im Sheet, auf ihrem
    // Knopf; die anderen drei ohne. Bedienungshilfen: „selected“ nur auf ihr.
    expect(
      inSheet(find.byIcon(Icons.check)),
      findsOneWidget,
      reason: 'Genau ein Häkchen im Eltern-Bereich (Markierung der Stufe)',
    );
    for (var stufe = Lernstand.startStufe; stufe <= Lernstand.maxKlasse; stufe++) {
      expect(
        inSheet(find.byKey(ElternStufeKeys.haekchen(stufe))),
        stufe == aktuelleStufe ? findsOneWidget : findsNothing,
        reason: stufe == aktuelleStufe
            ? 'Das Häkchen markiert die aktuelle Stufe $stufe'
            : '„Stufe $stufe“ ist nicht die aktuelle Stufe – kein Häkchen',
      );
      final semantik = tester.widget<Semantics>(
        inSheet(find.byKey(ElternStufeKeys.semantik(stufe))),
      );
      expect(semantik.properties.button, isTrue);
      expect(semantik.properties.label, 'Stufe $stufe');
      expect(semantik.properties.selected, stufe == aktuelleStufe);
    }
    // Sichtbar: Die gewählte Stufe in Lila, eine andere mit durchsichtigem
    // Grund auf dem weißen Sheet (Punkte in der Pille links neben dem Text;
    // bei 600×960 ohne Scrollen im sichtbaren Teil der Zeile).
    Offset pillePunkt(Rect r) => Offset(r.left + 8 * skala, r.top + 16);
    await erwarteFarbe(
      tester,
      pillePunkt(stufenTouch[aktuelleStufe - 1]),
      BilderbuchFarben.elternStufeAktiv,
      was: 'Knopf „Stufe $aktuelleStufe“ gewählt (Lila)',
    );
    final andere = aktuelleStufe == Lernstand.startStufe
        ? Lernstand.startStufe + 1
        : Lernstand.startStufe;
    await erwarteFarbe(
      tester,
      pillePunkt(stufenTouch[andere - 1]),
      BilderbuchFarben.karte,
      was: 'Knopf „Stufe $andere“ nicht gewählt (weißes Sheet)',
    );
    // Die ganze Karte ist das Touch-Ziel (Ink-Fläche füllt sie).
    for (final start in RechenStart.values) {
      final flaeche = tester.getRect(startKarteVon(start));
      final karte = tester.getRect(startKarte(ElternStartKarte.titel(start)));
      expect(flaeche.left, closeTo(karte.left, 0.01));
      expect(flaeche.top, closeTo(karte.top, 0.01));
      expect(flaeche.right, closeTo(karte.right, 0.01));
      expect(flaeche.bottom, closeTo(karte.bottom, 0.01),
          reason: 'Die Touch-Fläche „${ElternStartKarte.titel(start)}“ ist die ganze Karte');
    }
    final vDeko =
        (tester.widget<Container>(
                  find.descendant(of: vKarte, matching: find.byType(Container)).first,
                ).decoration
            as BoxDecoration);
    expect(vDeko.color, BilderbuchFarben.elternStartVorschule);
    expect(vDeko.borderRadius, BorderRadius.circular(30 * skala));
    final gsDeko =
        (tester.widget<Container>(
                  find.descendant(of: gKarte, matching: find.byType(Container)).first,
                ).decoration
            as BoxDecoration);
    expect(gsDeko.color, BilderbuchFarben.lilaHell);
    expect(gsDeko.borderRadius, BorderRadius.circular(30 * skala));

    // Inhalt beider Karten: runde Kachel 80 (links, Innenabstand 18, mittig)
    // mit der Zahl in Fredoka 700/30, 12 daneben der Name in Fredoka 700/28
    // Tinte, 4 darunter die Erklärung in Nunito 700/21 (80 % Tinte).
    for (final (start, r) in <(RechenStart, Rect)>[
      (RechenStart.vorschule, vRect),
      (RechenStart.grundschule, gsRect),
    ]) {
      final name = ElternStartKarte.titel(start);
      final karte = startKarte(name);
      final vorschule = start == RechenStart.vorschule;
      // Der Stand des Kindes (frisch: „Stufe 1“, Entwurfsstand: „Stufe 4“)
      // ist die Grundschule: nur „Grundschule“ ist gewählt und trägt den
      // Ring (Lila); „Vorschule“ hat keinen Ring.
      final gewaehlt = start == RechenStart.grundschule;
      expect(tester.widget<ElternStartKarte>(karte).start, start);
      expect(
        tester.widget<ElternStartKarte>(karte).ausgewaehlt,
        gewaehlt,
        reason: '„$name“ ist ${gewaehlt ? 'gewählt (Ring)' : 'nicht gewählt'} – '
            'das Kind rechnet ab Stufe 1',
      );
      final deko =
          (tester.widget<Container>(
                    find.descendant(of: karte, matching: find.byType(Container)).first,
                  ).decoration
              as BoxDecoration);
      expect(
        deko.boxShadow,
        gewaehlt
            ? anyElement(
                isA<BoxShadow>()
                    .having((s) => s.color, 'color', BilderbuchFarben.lila)
                    .having((s) => s.spreadRadius, 'spread', 5 * skala)
                    .having((s) => s.offset, 'offset', Offset.zero),
              )
            : anyOf(isNull, isEmpty),
        reason: gewaehlt
            ? '„$name“: Ring 5 Lila'
            : '„$name“: nur die gewählte Karte trägt den Ring',
      );
      // Bedienungshilfen: Karte als Taste mit Name, Erklärung und Wahl.
      final semantik = tester.widget<Semantics>(
        find.descendant(of: karte, matching: find.byType(Semantics)).first,
      );
      expect(semantik.properties.button, isTrue);
      expect(semantik.properties.label, 'Rechen-Start $name');
      expect(semantik.properties.hint, ElternStartKarte.hinweis(start));
      expect(semantik.properties.selected, gewaehlt);

      final kachel = Rect.fromLTWH(
        r.left + 18 * skala,
        r.center.dy - 40 * skala,
        80 * skala,
        80 * skala,
      );
      final zahl = inSheet(find.text(vorschule ? '10' : '1–4'));
      expect(zahl, findsOneWidget, reason: 'Kachel „${vorschule ? '10' : '1–4'}“');
      final zRect = tester.getRect(zahl);
      expect(zRect.center.dx, closeTo(kachel.center.dx, 1));
      expect(zRect.center.dy, closeTo(kachel.center.dy, 1.5));
      pruefeSchrift(
        tester,
        zahl,
        was: 'Kachel „${vorschule ? '10' : '1–4'}“',
        familie: 'Fredoka',
        gewicht: FontWeight.w700,
        groesse: 30,
        skala: skala,
        farbe: vorschule ? BilderbuchFarben.gelbText : BilderbuchFarben.karte,
      );
      final nameText = inSheet(find.text(name));
      pruefeSchrift(
        tester,
        nameText,
        was: '„$name“',
        familie: 'Fredoka',
        gewicht: FontWeight.w700,
        groesse: 28,
        skala: skala,
        farbe: BilderbuchFarben.ink,
      );
      expect(
        tester.getRect(nameText).left - kachel.right,
        closeTo(12 * skala, 1),
        reason: '12 zwischen Kachel und Name',
      );
      final hinweis = inSheet(find.text(ElternStartKarte.hinweis(start)));
      expect(hinweis, findsOneWidget);
      final hStil = stilVon(tester, hinweis);
      expect(hStil.fontFamily, 'Nunito', reason: 'Erklärung in Nunito');
      expect(hStil.fontWeight, FontWeight.w700);
      expect(hStil.fontSize, closeTo(21 * skala, 0.6));
      expect(
        hStil.color,
        BilderbuchFarben.ink.withValues(alpha: 0.8),
        reason: 'Erklärung in 80 % der Tinte',
      );
      expect(
        tester.getRect(hinweis).top - tester.getRect(nameText).bottom,
        closeTo(4 * skala, 1.5),
        reason: 'Erklärung 4 unter dem Namen',
      );
      expect(
        tester.getRect(hinweis).left,
        closeTo(tester.getRect(nameText).left, 0.5),
        reason: 'Erklärung und Name links bündig',
      );
      // Der Text (Name und Erklärung) steht neben der Kachel, beide mittig
      // in der Karte, alles innerhalb der Karte.
      final tRect = tester.getRect(hinweis);
      expect(
        (tester.getRect(nameText).top + tRect.bottom) / 2,
        closeTo(r.center.dy, 2),
        reason: '„$name“: Name und Erklärung liegen mittig in der Karte',
      );
      for (final box in <Rect>[kachel, tester.getRect(nameText), tRect]) {
        expect(box.left, greaterThanOrEqualTo(r.left), reason: '„$name“: Inhalt in der Karte');
        expect(box.right, lessThanOrEqualTo(r.right), reason: '„$name“: Inhalt in der Karte');
        expect(box.top, greaterThanOrEqualTo(r.top), reason: '„$name“: Inhalt in der Karte');
        expect(box.bottom, lessThanOrEqualTo(r.bottom), reason: '„$name“: Inhalt in der Karte');
      }
    }

    // Sichtbar: Karten in ihren Farben, die Kacheln in Gelb bzw. Lila (Punkt
    // in der Kachel links der Zahl), der Ring nur auf „Grundschule“.
    await erwarteFarbe(
      tester,
      Offset(vRect.left + 6 * skala, vRect.center.dy),
      BilderbuchFarben.elternStartVorschule,
      was: 'Karte „Vorschule“ (#FFF8DF)',
    );
    await erwarteFarbe(
      tester,
      Offset(gsRect.left + 6 * skala, gsRect.center.dy),
      BilderbuchFarben.lilaHell,
      was: 'Karte „Grundschule“ (Lila-Hell)',
    );
    await erwarteFarbe(
      tester,
      Offset(vRect.left + 26 * skala, vRect.center.dy),
      BilderbuchFarben.gelb,
      was: 'Kachel „10“ (Gelb)',
    );
    await erwarteFarbe(
      tester,
      Offset(gsRect.left + 26 * skala, gsRect.center.dy),
      BilderbuchFarben.lila,
      was: 'Kachel „1–4“ (Lila)',
    );
    await erwarteFarbe(
      tester,
      Offset(gsRect.center.dx, gsRect.top - 2.5 * skala),
      BilderbuchFarben.lila,
      was: 'Ring „Grundschule“ (Lila) oben',
    );
    await erwarteFarbe(
      tester,
      Offset(gsRect.left - 2.5 * skala, gsRect.center.dy),
      BilderbuchFarben.lila,
      was: 'Ring „Grundschule“ (Lila) links',
    );
    await erwarteFarbe(
      tester,
      Offset(vRect.center.dx, vRect.top - 2.5 * skala),
      BilderbuchFarben.karte,
      was: 'Über der Karte „Vorschule“ (kein Ring, weißes Sheet)',
    );
    await erwarteFarbe(
      tester,
      Offset(vRect.left - 2.5 * skala, vRect.center.dy),
      BilderbuchFarben.karte,
      was: 'Links neben der Karte „Vorschule“ (kein Ring, weißes Sheet)',
    );
    await erwarteFarbe(
      tester,
      Offset(breite - 20 * skala, hoehe - 20 * skala),
      BilderbuchFarben.karte,
      was: 'Sheet (weiß) am unteren Rand rechts',
    );

    // Aufbau von oben nach unten: nichts überlappt, alles vollständig auf
    // dem Bildschirm (der Daumen der Regler ragt 11 über bzw. unter die
    // Bahn, bleibt aber im Sheet). Die Stufen-Zeile (Issue #8 AP2) folgt
    // unten: Seit dem Paket bleibt das Sheet unter Wizzys Begrüßung und
    // scrollt innen, wenn der Inhalt in den Raum darunter nicht passt – auf
    // 800×1280 passt alles, auf 600×960 beginnt die Stufen-Zeile im
    // sichtbaren Bereich und ist durch Scrollen vollständig erreichbar.
    for (final (name, r) in <(String, Rect)>[
      ('Griff', gRect),
      ('Titel „Für Eltern“', tRect),
      ('Badge', bRect),
      ('„Lautstärke“', lRect),
      ('Segment „Standard“', stdRect),
      ('Segment „Kindergarten“', kgRect),
      ('Regler „Musik“', musikRect),
      ('Regler „Effekte“', effRect),
      ('„Sticker-Welt“', wlRect),
      ('Karte „Prinzessinnen“', pRect),
      ('Karte „Fahrzeuge“', fRect),
      ('Bestätigungszeile', bHinweisRect),
      ('„Rechen-Start“', slRect),
      ('Karte „Vorschule“', vRect),
      ('Karte „Grundschule“', gsRect),
    ]) {
      expect(r.left, greaterThanOrEqualTo(sRect.left - 0.5), reason: '$name im Sheet');
      expect(
        r.right,
        lessThanOrEqualTo(sRect.right + 0.5),
        reason: '$name im Sheet',
      );
      expect(r.top, greaterThanOrEqualTo(sRect.top - 0.5), reason: '$name im Sheet');
      expect(r.bottom, lessThanOrEqualTo(sRect.bottom + 0.5), reason: '$name im Sheet');
      expect(r.top, greaterThanOrEqualTo(-0.5), reason: '$name am Bildschirm');
      expect(r.bottom, lessThanOrEqualTo(hoehe + 0.5), reason: '$name am Bildschirm');
    }
    for (final (name, r) in <(String, Rect)>[
      ('Beschriftung „Stufe“', stufeLabelRect),
      ('Stufen-Zeile', stufenZeile),
      for (var i = 0; i < stufenTouch.length; i++)
        ('Knopf „Stufe ${i + 1}“', stufenTouch[i]),
    ]) {
      expect(r.left, greaterThanOrEqualTo(sRect.left - 0.5), reason: '$name im Sheet');
      expect(
        r.right,
        lessThanOrEqualTo(sRect.right + 0.5),
        reason: '$name im Sheet',
      );
      expect(r.top, greaterThanOrEqualTo(sRect.top - 0.5), reason: '$name im Sheet');
      // Die Zeile beginnt im sichtbaren Sheet (das Scrollen erschließt den
      // Rest, siehe unten); über den unteren Bildschirmrand reicht nichts.
      expect(r.top, greaterThanOrEqualTo(-0.5), reason: '$name am Bildschirm');
    }
    expect(
      stufenZeile.top,
      lessThan(sRect.bottom),
      reason: 'Die Stufen-Zeile beginnt im sichtbaren Teil des Sheets – ein '
          'Elternteil sieht, dass es dort weitergeht',
    );
    expect(bRect.left, greaterThanOrEqualTo(tRect.right), reason: 'Titel vor Badge');
    expect(lRect.top, greaterThanOrEqualTo(bRect.bottom - 1));
    expect(stdRect.top, greaterThanOrEqualTo(lRect.bottom - 1));
    expect(musikRect.top, greaterThanOrEqualTo(stdRect.bottom + 6 * skala - 1),
        reason: 'Regler „Musik“ unter dem Unterrand des Segments');
    expect(effRect.top, greaterThanOrEqualTo(musikRect.bottom - 0.5));
    expect(wlRect.top, greaterThanOrEqualTo(effRect.bottom - 1));
    expect(pRect.top, greaterThanOrEqualTo(wlRect.bottom - 1));
    expect(bHinweisRect.top, greaterThanOrEqualTo(pRect.bottom - 0.5),
        reason: 'Bestätigungszeile unter den Sticker-Welt-Karten');
    expect(slRect.top, greaterThanOrEqualTo(bHinweisRect.bottom - 0.5),
        reason: '„Rechen-Start“ unter der Bestätigungszeile');
    expect(vRect.top, greaterThanOrEqualTo(slRect.bottom - 1));
    expect(
      stufenZeile.top,
      greaterThanOrEqualTo(gsRect.bottom - 0.5),
      reason: 'Stufen-Zeile unter den Karten des Rechen-Starts',
    );
    expect(pRect.overlaps(fRect), isFalse);
    expect(musikRect.overlaps(effRect), isFalse);
    expect(stdRect.overlaps(kgRect), isFalse);
    expect(vRect.overlaps(gsRect), isFalse);
    for (final oben in <Rect>[pRect, fRect]) {
      for (final unten in <Rect>[vRect, gsRect]) {
        expect(oben.overlaps(unten), isFalse,
            reason: 'Die Karten des Rechen-Starts liegen unter den Sticker-Welt-Karten');
      }
    }
    for (final karte in <Rect>[vRect, gsRect, pRect, fRect]) {
      expect(karte.overlaps(stufenZeile), isFalse,
          reason: 'Die Stufen-Zeile überlappt keine Karte');
    }
    expect(stufeLabelRect.overlaps(stufenZeile), isFalse,
        reason: 'Beschriftung „Stufe“ neben der Knopfreihe');
    for (var i = 0; i < stufenTouch.length; i++) {
      for (var j = i + 1; j < stufenTouch.length; j++) {
        expect(stufenTouch[i].overlaps(stufenTouch[j]), isFalse,
            reason: 'Knopf „Stufe ${i + 1}“ überlappt „Stufe ${j + 1}“ nicht');
      }
    }

    // Sichtbarkeit der Stufen-Zeile: Auf 800×1280 steht sie ohne Scrollen
    // vollständig im Sheet. Passt der Inhalt nicht in den Raum unter der
    // Begrüßung (600×960: Die Zeile ragt ohne Scrollen über den unteren
    // Sheet-Rand hinaus), scrollt das Sheet innen: Ein Elternteil zieht den
    // Inhalt nach oben – danach ist die Zeile vollständig sichtbar, mit dem
    // Sheet-Rand (54, padding-bottom:54px) darunter, ohne Überlauf.
    if (groesse == grossGeraet) {
      expect(
        stufenZeile.bottom,
        lessThanOrEqualTo(sRect.bottom + 0.5),
        reason: 'Auf 800×1280 ist die Stufen-Zeile ohne Scrollen vollständig '
            'im Sheet (Sheet unten ${sRect.bottom}, Zeile unten '
            '${stufenZeile.bottom})',
      );
    }
    Rect zeile() => tester.getRect(
      inSheet(find.byKey(ElternStufeKeys.touch(Lernstand.maxKlasse))),
    );
    final scrollView = inSheet(find.byKey(ElternKeys.sheet));
    // Wie viel vom Inhalt-Ende (Zeile + 54 Rand) ohne Scrollen abgeschnitten
    // ist – so weit scrollt ein Elternteil (mindestens über die Tipp-Toleranz
    // hinaus, damit die Geste als Zug erkannt wird).
    final schnitt = stufenZeile.bottom + 54 * skala - sRect.bottom;
    if (schnitt > 0.5) {
      expect(
        stufenZeile.top,
        lessThan(sRect.bottom),
        reason: 'Ohne Scrollen beginnt die Stufen-Zeile schon im sichtbaren '
            'Sheet',
      );
      for (var i = 0; i < 8; i++) {
        final rest = zeile().bottom + 54 * skala - sRect.bottom;
        if (rest <= 0.5) break;
        await tester.drag(
          scrollView,
          Offset(0, -math.max(60.0, rest + 20)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
      final sichtbar = zeile();
      expect(
        sichtbar.bottom,
        lessThanOrEqualTo(sRect.bottom + 0.5),
        reason: 'Nach dem Scrollen ist die Stufen-Zeile vollständig im Sheet '
            '(vorher ${stufenZeile.bottom - sRect.bottom} dp abgeschnitten)',
      );
      expect(
        sichtbar.top,
        greaterThanOrEqualTo(sRect.top - 0.5),
        reason: 'Nach dem Scrollen bleibt die Stufen-Zeile im Sheet',
      );
      expect(sheet(), findsOneWidget,
          reason: 'Das Ziehen am Inhalt scrollt das Sheet, statt es zu '
              'schließen');
    }
    // Nach dem Scrollen (bzw. wenn nichts zu scrollen ist): 54 unter der
    // Stufen-Zeile bis zum Sheet-Rand – der Rand ist der Rest des Inhalts.
    final zeileDanach = zeile();
    expect(
      sRect.bottom - zeileDanach.bottom,
      closeTo(54 * skala, 1.5),
      reason: '54 unter der Stufen-Zeile (padding-bottom:54px) – nach dem '
          'Scrollen vollständig sichtbar',
    );

    // Keine Texte des früheren Ton-Panels (N9) mehr.
    expect(find.text('Kindergarten-Modus'), findsNothing);
    expect(find.textContaining('Wirkt sofort'), findsNothing);
    expect(find.textContaining('Ton-Einstellungen'), findsNothing);

    expect(
      tester.takeException(),
      isNull,
      reason: 'Bei $mass darf nichts überlaufen',
    );
  }

  /// Alle tappbaren Flächen des Sheets (InkWell, GestureDetector) mit Größe.
  List<(String, Size)> alleTouchFlaechen(WidgetTester tester) {
    final flaechen = <String, Size>{};
    for (final typ in <Type>[InkWell, GestureDetector, RawGestureDetector]) {
      for (final element in inSheet(find.byType(typ)).evaluate()) {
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

  void pruefeZiel(
    WidgetTester tester,
    Finder ziel,
    String wann,
    String name, {
    double breite = 800,
    double hoehe = 1280,
  }) {
    expect(
      ziel.hitTestable(),
      findsOneWidget,
      reason: '$wann: Touch-Ziel $name fehlt',
    );
    final size = tester.getSize(ziel);
    expect(size.width, greaterThanOrEqualTo(72), reason: '$wann: $name zu schmal: $size');
    expect(size.height, greaterThanOrEqualTo(72), reason: '$wann: $name zu klein: $size');
    final r = tester.getRect(ziel);
    expect(r.left, greaterThanOrEqualTo(0), reason: '$wann: $name am Bildschirm');
    expect(r.top, greaterThanOrEqualTo(0), reason: '$wann: $name am Bildschirm');
    expect(r.right, lessThanOrEqualTo(breite + 0.5), reason: '$wann: $name am Bildschirm');
    expect(r.bottom, lessThanOrEqualTo(hoehe + 0.5), reason: '$wann: $name am Bildschirm');
  }

  /// Auch die tatsächlich tappbare Fläche (InkWell) unter [ziel] füllt das
  /// Touch-Ziel – nicht nur sein Container.
  void pruefeInkFlaeche(WidgetTester tester, Finder ziel, String wann, String name) {
    final ink = find.descendant(of: ziel, matching: find.byType(InkWell));
    expect(ink, findsOneWidget, reason: '$wann: Ink-Fläche unter $name');
    final size = tester.getSize(ink);
    expect(size.width, greaterThanOrEqualTo(72),
        reason: '$wann: tappbare Fläche $name zu schmal: $size');
    expect(size.height, greaterThanOrEqualTo(72),
        reason: '$wann: tappbare Fläche $name zu klein: $size');
    final r = tester.getRect(ink);
    expect(r.top, closeTo(tester.getRect(ziel).top, 0.5),
        reason: '$wann: Ink-Fläche $name beginnt oben im Ziel');
    expect(r.bottom, closeTo(tester.getRect(ziel).bottom, 0.5),
        reason: '$wann: Ink-Fläche $name endet unten im Ziel');
  }

  /// Zieht den Daumen des Reglers [kanal] von [von] auf [nach] (Anteile der
  /// Bahn) mit echtem Touch: am Daumen ansetzen, horizontal ziehen, loslassen.
  Future<void> zieheRegler(
    WidgetTester tester,
    String kanal, {
    required double von,
    required double nach,
    required double skala,
    required double breite,
  }) async {
    final bahn = bahnVon(tester, kanal, skala, breite);
    // Am Daumen ansetzen (bei 100 % liegt seine Mitte auf dem rechten Rand
    // der Fläche – dort nimmt die Fläche keine Treffer mehr an, also 1 dp
    // davor).
    final from = Offset(
      math.min(bahn.left + bahn.width * von, bahn.right - 1),
      bahn.center.dy,
    );
    final to = Offset(bahn.left + bahn.width * nach, bahn.center.dy);
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveBy(to - from);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 150));
  }

  setUpAll(ladeBilderbuchSchriften);

  // ---- Kriterium 1: Öffnet sich gemäß Entwurf 11_eltern -------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP10-1a: App starten → Lautsprecher lange drücken → Eltern-Sheet 11 '
      'im Standard („Für Eltern“, Badge „langer Druck auf“, „Lautstärke“ mit '
      'Standard/Kindergarten, Regler Musik 80 % und Effekte 100 %, '
      '„Sticker-Welt“ Prinzessinnen/Fahrzeuge, seit AP5b „Rechen-Start“ mit '
      '„Grundschule“ gewählt) → Tipp neben das Sheet → '
      'geschlossen; Tipp (nicht langes Drücken) auf den Lautsprecher schaltet '
      'nur den Ton; im Stickerbuch → lange drücken → Sheet → Griff ziehen → '
      'geschlossen ($name dp, echte App)',
      (tester) async {
        final mass = '${groesse.width.toInt()}×${groesse.height.toInt()}';
        final dienst = await starteApp(tester, groesse);
        expect(sheet(), findsNothing);
        expect(dienst.ton, ToneSettings.standard);
        // Messpunkt auf dem Home oberhalb des Sheets (Himmel in der Lücke
        // zwischen Lautsprecher-Knopf und Sprechblase, rechts außen).
        final messpunktHome = homeMesspunkt(tester, groesse);
        final homeVorher = await farbeAmPunkt(tester, messpunktHome);

        await oeffneElternbereich(tester);
        // Bildschirmfoto für den Owner (kein Kriterium) – vor den Prüfungen,
        // damit das Bild auch bei einem abweichenden Stand entsteht.
        await bildschirmfoto(tester, 'ap10-eltern-standard-$name');
        await pruefeElternbereich(
          tester,
          groesse,
          homeVorher: homeVorher,
          messpunktHome: messpunktHome,
        );

        // Tipp neben das Sheet: zu, Home wieder hell und bedienbar.
        await schliesseMitTippNebenDemSheet(tester);
        final homeWieder = await farbeAmPunkt(tester, messpunktHome);
        expect(
          farbAbstand(homeWieder, homeVorher),
          lessThanOrEqualTo(8),
          reason: 'Nach dem Schließen ist der Home-Screen wieder unverdunkelt: '
              '$homeVorher → $homeWieder',
        );
        expect(find.byKey(homePuzzle).hitTestable(), findsOneWidget);
        expect(dienst.ton, ToneSettings.standard, reason: 'Nichts verändert');

        // Kurzer Tipp auf den Lautsprecher schaltet nur den Ton (kein Sheet).
        await tester.tap(find.byKey(tonKnopf).hitTestable());
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          sheet(),
          findsNothing,
          reason: 'Ein kurzer Tipp auf den Lautsprecher öffnet den Eltern-Bereich '
              'nicht (nur das lange Drücken, Entwurf-Badge)',
        );
        expect(
          find.descendant(
            of: find.byKey(tonKnopf),
            matching: find.byIcon(Icons.volume_off),
          ),
          findsOneWidget,
          reason: 'Der kurze Tipp schaltet den Ton aus',
        );
        await tester.tap(find.byKey(tonKnopf).hitTestable());
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.descendant(
            of: find.byKey(tonKnopf),
            matching: find.byIcon(Icons.volume_up),
          ),
          findsOneWidget,
          reason: 'Zweiter Tipp schaltet den Ton wieder ein',
        );

        // Auch aus dem Stickerbuch (Reiter „Stickerbuch“ der unteren
        // Navigation) öffnet der lange Druck dasselbe Sheet; der Griff
        // schließt es. (Seit Issue #38 AP2 zeigt die Prinzessinnen-Welt das
        // 15-Slot-Buch ohne Titel-Text „Mein Stickerbuch“.)
        expect(find.byKey(navBuch).hitTestable(), findsOneWidget);
        await tester.tap(find.byKey(navBuch).hitTestable());
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byKey(StickerbuchKeys.raster).hitTestable(), findsOneWidget);
        await oeffneElternbereich(tester);
        expect(
          find.byType(StickerbuchScreen),
          findsOneWidget,
          reason: 'Das Stickerbuch bleibt hinter dem Sheet stehen.',
        );
        expect(inSheet(find.text('Für Eltern')), findsOneWidget);
        expect(inSheet(find.byType(ElternRegler)), findsNWidgets(2));
        expect(tester.takeException(), isNull);
        await schliesseMitGriff(tester);
        expect(find.byKey(StickerbuchKeys.raster).hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Kein Überlauf bei $mass');
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP10-1b: Entwurfsstand (Home mit Stufe 4, 24 Sternen, 38 Münzen) → '
      'Lautsprecher lange drücken → Eltern-Sheet 11 wie im Entwurf über dem '
      'abgedunkelten Home ($name dp)',
      (tester) async {
        await starteApp(tester, groesse, fortschritt: standDerEntwurfs);
        expect(find.text('Stufe 4'), findsOneWidget);
        expect(find.text('24'), findsOneWidget);
        expect(find.text('38'), findsOneWidget);
        final messpunktHome = homeMesspunkt(tester, groesse);
        final homeVorher = await farbeAmPunkt(tester, messpunktHome);
        await oeffneElternbereich(tester);
        await bildschirmfoto(tester, 'ap10-eltern-entwurf-$name');
        await pruefeElternbereich(
          tester,
          groesse,
          homeVorher: homeVorher,
          messpunktHome: messpunktHome,
        );
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 2: Sheet mit getrennten Reglern für Musik und Effekte ----

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP10-2a: Sheet öffnen → Effekte von 100 % auf ~40 % ziehen: nur der '
      'Effekt-Regler wandert (sichtbar), Musik bleibt 80 %, kein Preset '
      'gewählt, nächster Klang leiser, gespeichert → Musik auf ~30 %: nur '
      'der Musik-Regler wandert, Musik leiser → „Standard“ setzt beide '
      'zurück → „Kindergarten“ setzt Musik 80 % / Effekte 45 % → Tipp neben '
      'das Sheet → App neu starten → lange drücken: Kindergarten mit 45 % '
      'wird angezeigt ($name dp)',
      (tester) async {
        final skala = BilderbuchSkala.fuer(groesse);
        final breite = groesse.width;
        var dienst = await starteApp(tester, groesse);
        await oeffneElternbereich(tester);
        expect(wertVon(tester, 'musik'), closeTo(0.8, 1e-9));
        expect(wertVon(tester, 'effekte'), closeTo(1.0, 1e-9));

        // Effekt-Regler am Daumen greifen (100 %) und auf ~40 % ziehen.
        await zieheRegler(
          tester,
          'effekte',
          von: 1.0,
          nach: 0.4,
          skala: skala,
          breite: breite,
        );
        expect(wertVon(tester, 'effekte'), closeTo(0.4, 0.03));
        expect(
          wertVon(tester, 'musik'),
          closeTo(0.8, 1e-9),
          reason: 'Der Musik-Regler ist getrennt: er bleibt bei 80 %',
        );
        expect(prozentText(tester, 'effekte'), '40 %');
        expect(prozentText(tester, 'musik'), '80 %');
        // Kein Preset mehr gewählt (eigene Einstellung).
        for (final preset in AudioPreset.values) {
          expect(
            tester.widget<Semantics>(segmentSemantics(preset)).properties.selected,
            isFalse,
            reason: 'Eigene Einstellung: „${preset.titel}“ ist nicht gewählt',
          );
        }
        // Sichtbar: Effekte ~40 %, Musik 80 %.
        await pruefeReglerSichtbar(tester, 'effekte', 0.4, skala: skala, breite: breite);
        await pruefeReglerSichtbar(tester, 'musik', 0.8, skala: skala, breite: breite);
        // Der nächste Klang kommt mit dem Effekt-Pegel, die Musik unverändert.
        dienst.snap();
        expect(backend.plays.last.volume, closeTo(0.4, 0.03));
        // Dauerhaft gespeichert.
        final gespeichert = await store.readSettings();
        expect(gespeichert.effekte, closeTo(0.4, 0.03));
        expect(gespeichert.musik, closeTo(0.8, 1e-9));
        expect(dienst.preset, isNull);

        // Musik-Regler am Daumen (80 %) auf ~30 % ziehen: nur Musik wandert.
        await zieheRegler(
          tester,
          'musik',
          von: 0.8,
          nach: 0.3,
          skala: skala,
          breite: breite,
        );
        expect(wertVon(tester, 'musik'), closeTo(0.3, 0.03));
        expect(
          wertVon(tester, 'effekte'),
          closeTo(0.4, 0.03),
          reason: 'Der Effekt-Regler ist getrennt: er bleibt bei ~40 %',
        );
        await pruefeReglerSichtbar(tester, 'musik', 0.3, skala: skala, breite: breite);
        // Die laufende Musik folgt dem Musik-Pegel (Basis 0,30 · 0,3).
        dienst.snap();
        expect(backend.plays.last.volume, closeTo(0.4, 0.03));
        final eigene = await store.readSettings();
        expect(eigene.musik, closeTo(0.3, 0.03));
        expect(eigene.effekte, closeTo(0.4, 0.03));
        await bildschirmfoto(tester, 'ap10-eltern-eigene-einstellung-$name');

        // Preset „Standard“: beide Regler zurück (80 % / 100 %), gewählt.
        await tester.tap(segmentTouch(AudioPreset.standard));
        await tester.pump(const Duration(milliseconds: 300));
        expect(wertVon(tester, 'musik'), closeTo(0.8, 1e-9));
        expect(wertVon(tester, 'effekte'), closeTo(1.0, 1e-9));
        expect(
          tester.widget<Semantics>(segmentSemantics(AudioPreset.standard)).properties.selected,
          isTrue,
        );
        expect(
          tester.widget<Semantics>(segmentSemantics(AudioPreset.kindergarten)).properties.selected,
          isFalse,
        );
        await pruefeReglerSichtbar(tester, 'effekte', 1.0, skala: skala, breite: breite);
        // Sichtbar: „Standard“ lila, „Kindergarten“ #F4F1FF.
        final stdRect = tester.getRect(segmentTouch(AudioPreset.standard));
        final kgRect = tester.getRect(segmentTouch(AudioPreset.kindergarten));
        await erwarteFarbe(
          tester,
          Offset(stdRect.left + 8 * skala, stdRect.center.dy),
          BilderbuchFarben.lila,
          was: '„Standard“ gewählt (Lila)',
        );
        await erwarteFarbe(
          tester,
          Offset(kgRect.left + 8 * skala, kgRect.center.dy),
          BilderbuchFarben.elternSegmentAus,
          was: '„Kindergarten“ nicht gewählt',
        );

        // Preset „Kindergarten“: Musik 80 %, Effekte 45 %, sichtbar gewählt.
        await tester.tap(segmentTouch(AudioPreset.kindergarten));
        await tester.pump(const Duration(milliseconds: 300));
        expect(dienst.ton, ToneSettings.kindergarten);
        expect(wertVon(tester, 'musik'), closeTo(0.8, 1e-9));
        expect(wertVon(tester, 'effekte'), closeTo(0.45, 1e-9));
        expect(prozentText(tester, 'effekte'), '45 %');
        expect(
          tester.widget<Semantics>(segmentSemantics(AudioPreset.kindergarten)).properties.selected,
          isTrue,
        );
        expect(
          tester.widget<Semantics>(segmentSemantics(AudioPreset.standard)).properties.selected,
          isFalse,
        );
        await pruefeReglerSichtbar(tester, 'effekte', 0.45, skala: skala, breite: breite);
        await erwarteFarbe(
          tester,
          Offset(kgRect.left + 8 * skala, kgRect.center.dy),
          BilderbuchFarben.lila,
          was: '„Kindergarten“ gewählt (Lila)',
        );
        await erwarteFarbe(
          tester,
          Offset(kgRect.center.dx, kgRect.bottom + 3 * skala),
          BilderbuchFarben.lilaDunkel,
          was: 'Unterrand „Kindergarten“ (Lila-Dunkel)',
        );
        await erwarteFarbe(
          tester,
          Offset(stdRect.left + 8 * skala, stdRect.center.dy),
          BilderbuchFarben.elternSegmentAus,
          was: '„Standard“ nicht gewählt',
        );
        expect(await store.readSettings(), ToneSettings.kindergarten);
        dienst.snap();
        expect(backend.plays.last.volume, closeTo(0.45, 1e-9));
        await bildschirmfoto(tester, 'ap10-eltern-kindergarten-$name');

        // Schließen, App neu starten (gleicher Speicher), wieder öffnen:
        // Kindergarten 80 % / 45 % steht noch.
        await schliesseMitTippNebenDemSheet(tester);
        dienst = await starteApp(
          tester,
          groesse,
          schluessel: const ValueKey<String>('app-neustart'),
        );
        await oeffneElternbereich(tester);
        expect(wertVon(tester, 'musik'), closeTo(0.8, 1e-9));
        expect(wertVon(tester, 'effekte'), closeTo(0.45, 1e-9));
        expect(
          tester.widget<Semantics>(segmentSemantics(AudioPreset.kindergarten)).properties.selected,
          isTrue,
          reason: 'Die Einstellung überlebt den Neustart',
        );
        await pruefeReglerSichtbar(tester, 'effekte', 0.45, skala: skala, breite: breite);
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 6)),
    );
  }

  // ---- Kriterium 3: Golden 11_eltern, beide Größen, kein Überlauf --------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP10-3a: Golden 11_eltern $name dp (Entwurfsstand über die echte App, '
      'Standard) – grün, kein Überlauf',
      (tester) async {
        await starteApp(tester, groesse, fortschritt: standDerEntwurfs);
        await oeffneElternbereich(tester);
        await tester.pump(const Duration(milliseconds: 600));
        expect(
          tester.takeException(),
          isNull,
          reason: 'Kein Überlauf bei $name dp',
        );
        expect(sheet().hitTestable(), findsOneWidget);
        await bildschirmfoto(tester, 'ap10-eltern-entwurf-$name');

        // Pixel-Golden (projektweiter Standard: läuft mit GOLDENS=1, Erzeugung
        // mit `flutter test --dart-define=GOLDENS=1 --update-goldens
        // test/abnahme/ap10_eltern_abnahme_test.dart`).
        if (goldensAn) {
          await expectLater(
            find.byType(LernolinoApp),
            matchesGoldenFile('goldens/ap10_eltern_$name.png'),
          );
        }
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP10-3b: Golden 11_eltern $name dp nach „Kindergarten“ (Effekte '
      '45 %, Kindergarten gewählt) – grün, kein Überlauf',
      (tester) async {
        await starteApp(tester, groesse, fortschritt: standDerEntwurfs);
        await oeffneElternbereich(tester);
        await tester.tap(
          find.byKey(ElternKeys.presetTouch(AudioPreset.kindergarten)),
        );
        await tester.pump(const Duration(milliseconds: 600));
        expect(wertVon(tester, 'effekte'), closeTo(0.45, 1e-9));
        expect(tester.takeException(), isNull, reason: 'Kein Überlauf bei $name dp');
        expect(sheet().hitTestable(), findsOneWidget);
        await bildschirmfoto(tester, 'ap10-eltern-kindergarten-entwurf-$name');

        if (goldensAn) {
          await expectLater(
            find.byType(LernolinoApp),
            matchesGoldenFile('goldens/ap10_eltern_kindergarten_$name.png'),
          );
        }
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 4: Touch-Ziele (Regler) ≥ 72 dp --------------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP10-4a: Regler „Musik“ und „Effekte“ (ganze Bahn, 72 dp hoch), '
      'Segmente „Standard“/„Kindergarten“ (Container und Ink-Fläche), Karten '
      '„Vorschule“/„Grundschule“ des Rechen-Starts und '
      'jede weitere Touch-Fläche des Sheets sind bei $name dp mindestens '
      '72 dp groß, überlappen nicht, und sind an jedem Rand antippbar: Tipp '
      '1 dp am oberen Rand von „Musik“ und am unteren Rand von „Effekte“ '
      'setzt den Wert, links außen ~0 %, rechts außen ~100 %, Tipp am '
      'linken Rand von „Kindergarten“ wählt es, Tipp am linken Rand von '
      '„Vorschule“ wählt den Rechen-Start – auch gedrückt bleibt die '
      'Fläche 72 dp',
      (tester) async {
        final dienst = await starteApp(tester, groesse);
        await oeffneElternbereich(tester);
        final wann = 'Standard ($name)';
        final skala = BilderbuchSkala.fuer(groesse);

        pruefeZiel(tester, reglerTouch('musik'), wann, 'touch-eltern-musik',
            breite: groesse.width, hoehe: groesse.height);
        pruefeZiel(tester, reglerTouch('effekte'), wann, 'touch-eltern-effekte',
            breite: groesse.width, hoehe: groesse.height);
        for (final preset in AudioPreset.values) {
          pruefeZiel(tester, segmentTouch(preset), wann, 'touch-eltern-preset-${preset.schluessel}',
              breite: groesse.width, hoehe: groesse.height);
          pruefeInkFlaeche(tester, segmentTouch(preset), wann, 'touch-eltern-preset-${preset.schluessel}');
        }
        // Karten der Sticker-Welt (Issue #38 AP4): ganze Karte ist Touch-Ziel.
        for (final welt in StickerWelt.values) {
          final weltName = 'touch-eltern-welt-${welt.schluessel}';
          final weltFinder = inSheet(find.byKey(ElternKeys.weltTouch(welt)));
          pruefeZiel(tester, weltFinder, wann, weltName,
              breite: groesse.width, hoehe: groesse.height);
          pruefeInkFlaeche(tester, weltFinder, wann, weltName);
        }
        // Karten des Rechen-Starts (seit AP5b): die ganze Karte ist das
        // Touch-Ziel, die Ink-Fläche füllt sie.
        for (final start in RechenStart.values) {
          final name = 'touch-eltern-start-${start.name}';
          pruefeZiel(tester, startKarteVon(start), wann, name,
              breite: groesse.width, hoehe: groesse.height);
          pruefeInkFlaeche(tester, startKarteVon(start), wann, name);
        }
        for (final (flaeche, size) in alleTouchFlaechen(tester)) {
          expect(size.width, greaterThanOrEqualTo(72),
              reason: '$wann: Touch-Fläche $flaeche zu schmal: $size');
          expect(size.height, greaterThanOrEqualTo(72),
              reason: '$wann: Touch-Fläche $flaeche zu klein: $size');
        }
        final musik = tester.getRect(reglerTouch('musik'));
        final effekte = tester.getRect(reglerTouch('effekte'));
        final std = tester.getRect(segmentTouch(AudioPreset.standard));
        final kg = tester.getRect(segmentTouch(AudioPreset.kindergarten));
        final prinzessinnen = tester.getRect(
          inSheet(find.byKey(ElternKeys.weltTouch(StickerWelt.prinzessinnen))),
        );
        final fahrzeuge = tester.getRect(
          inSheet(find.byKey(ElternKeys.weltTouch(StickerWelt.fahrzeuge))),
        );
        final vorschule = tester.getRect(startKarteVon(RechenStart.vorschule));
        final grundschule = tester.getRect(startKarteVon(RechenStart.grundschule));
        // Stufen-Knöpfe (Issue #8 AP2): die vier Touch-Zeilen überlappen
        // einander und die Karten nicht (auf 600×960 ragt die Zeile ohne
        // Scrollen über den Sheet-Rand – die Treffbarkeit nach dem Scrollen
        // prüft die Abnahme Issue #8 AP2).
        final stufen = <String, Rect>{
          for (var stufe = Lernstand.startStufe; stufe <= Lernstand.maxKlasse; stufe++)
            'Stufe $stufe': tester.getRect(
              inSheet(find.byKey(ElternStufeKeys.touch(stufe))),
            ),
        };
        final flaechen = <String, Rect>{
          'Musik': musik,
          'Effekte': effekte,
          'Standard': std,
          'Kindergarten': kg,
          'Prinzessinnen': prinzessinnen,
          'Fahrzeuge': fahrzeuge,
          'Vorschule': vorschule,
          'Grundschule': grundschule,
          ...stufen,
        };
        final liste = flaechen.values.toList();
        for (var i = 0; i < liste.length; i++) {
          for (var j = i + 1; j < liste.length; j++) {
            expect(liste[i].overlaps(liste[j]), isFalse,
                reason: '${flaechen.keys.elementAt(i)} überlappt ${flaechen.keys.elementAt(j)} ($name)');
          }
        }

        // Auch gedrückt (Daumen gefasst) bleibt die Fläche 72 dp.
        final gesture = await tester.startGesture(musik.center);
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.getSize(reglerTouch('musik')).height, closeTo(72, 0.5));
        await gesture.cancel();
        await tester.pump(const Duration(milliseconds: 200));

        // Tipp 1 dp unter dem oberen Rand von „Musik“ (auf 50 % der Bahn)
        // setzt Musik – Effekte bleibt.
        await tester.tapAt(Offset(musik.center.dx, musik.top + 1));
        await tester.pump(const Duration(milliseconds: 150));
        expect(wertVon(tester, 'musik'), closeTo(0.5, 0.03),
            reason: 'Tipp am oberen Rand der Regler-Zeile „Musik“ wirkt');
        expect(wertVon(tester, 'effekte'), closeTo(1.0, 1e-9));
        // Tipp 1 dp über dem unteren Rand von „Effekte“ (auf 60 % der Bahn).
        await tester.tapAt(
          Offset(effekte.left + effekte.width * 0.6, effekte.bottom - 1),
        );
        await tester.pump(const Duration(milliseconds: 150));
        expect(wertVon(tester, 'effekte'), closeTo(0.6, 0.03),
            reason: 'Tipp am unteren Rand der Regler-Zeile „Effekte“ wirkt');
        expect(wertVon(tester, 'musik'), closeTo(0.5, 0.03));
        // Links außen: ~0 %; rechts außen: ~100 %.
        await tester.tapAt(Offset(musik.right - 1, musik.center.dy));
        await tester.pump(const Duration(milliseconds: 150));
        expect(wertVon(tester, 'musik'), greaterThan(0.98),
            reason: 'Tipp am rechten Rand der Bahn „Musik“: volle Lautstärke');
        final bahnLinks = tester.getRect(
          find.descendant(of: reglerTouch('musik'), matching: find.byType(Stack)),
        ).left;
        await tester.tapAt(Offset(bahnLinks + 1, musik.center.dy));
        await tester.pump(const Duration(milliseconds: 150));
        expect(wertVon(tester, 'musik'), lessThan(0.02),
            reason: 'Tipp am linken Rand der Bahn „Musik“: stumm');
        expect(prozentText(tester, 'musik'), anyOf('0 %', '1 %'));
        // Tipp 1 dp innerhalb des linken Rands von „Kindergarten“ wählt es.
        await tester.tapAt(Offset(kg.left + 1, kg.center.dy));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          tester.widget<Semantics>(segmentSemantics(AudioPreset.kindergarten)).properties.selected,
          isTrue,
          reason: 'Tipp am linken Rand von „Kindergarten“ wählt das Preset',
        );
        expect(dienst.ton, ToneSettings.kindergarten);
        // Tipp 1 dp innerhalb des oberen Rands von „Standard“ wählt es.
        await tester.tapAt(Offset(std.center.dx, std.top + 1));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          tester.widget<Semantics>(segmentSemantics(AudioPreset.standard)).properties.selected,
          isTrue,
          reason: 'Tipp am oberen Rand von „Standard“ wählt das Preset',
        );
        // Tipp 1 dp innerhalb des linken Rands der Karte „Vorschule“ wählt
        // sie (seit AP5b): Der Ring wandert, „Grundschule“ verliert ihn, und
        // die Stufen-Pille des Home dahinter zeigt „Zählen bis 10“.
        expect(
          tester.widget<ElternStartKarte>(startKarte('Grundschule')).ausgewaehlt,
          isTrue,
          reason: 'Vor dem Tipp ist „Grundschule“ gewählt (frischer Start: Stufe 1)',
        );
        await tester.tapAt(Offset(vorschule.left + 1, vorschule.center.dy));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          tester.widget<ElternStartKarte>(startKarte('Vorschule')).ausgewaehlt,
          isTrue,
          reason: 'Tipp am linken Rand von „Vorschule“ wählt den Rechen-Start',
        );
        expect(
          tester.widget<ElternStartKarte>(startKarte('Grundschule')).ausgewaehlt,
          isFalse,
        );
        await erwarteFarbe(
          tester,
          Offset(vorschule.center.dx, vorschule.top - 2.5 * skala),
          BilderbuchFarben.gelbDunkel,
          was: 'Ring „Vorschule“ (Gelb-Dunkel) oben',
        );
        await erwarteFarbe(
          tester,
          Offset(grundschule.center.dx, grundschule.top - 2.5 * skala),
          BilderbuchFarben.karte,
          was: 'Über „Grundschule“ ist der Ring weg (weißes Sheet)',
        );
        expect(
          find.descendant(
            of: find.byType(Kopfleiste),
            matching: find.text('Zählen bis 10'),
          ),
          findsOneWidget,
          reason: 'Die Stufen-Pille auf dem Home hinter dem Sheet folgt sofort',
        );
        expect(sheet(), findsOneWidget, reason: 'Das Sheet bleibt offen');
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 6)),
    );
  }
}
