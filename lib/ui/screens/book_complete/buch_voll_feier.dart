import 'dart:async' show Timer;
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons, Material;

import '../../../app_theme.dart';
import '../../../progress/progress_state.dart';
import '../../../stickerbuch/stickerbuch_design.dart';
import '../../../vorlesen/vorlese_meldung.dart';
import '../../../vorlesen/vorlese_steuerung.dart';
import '../../../vorlesen/vorlese_texte.dart';
import '../../../welten/sticker_katalog.dart' as welten;
import '../../../welten/sticker_welt.dart';
import '../../sticker/puzzle_buch_sticker.dart';
import '../../sticker/sticker_welt.dart' show StickerWeltScope;
import '../../widgets/bonbon_knopf.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/skala.dart';

/// Texte der Abschluss-Feier (Entwurf 10_buch_voll).
class BuchVollTexte {
  BuchVollTexte._();

  /// Titel: „Buch voll!“.
  static const String titel = 'Buch voll!';

  /// Zeile unter dem Titel: „Du hast alle 5 Sticker gesammelt.“ – [anzahl]
  /// ist die Zahl der Sticker des Puzzle-Buchs.
  static String zeile(int anzahl) => 'Du hast alle $anzahl Sticker gesammelt.';

  static const String stickerbuchAnsehen = 'Stickerbuch ansehen';
  static const String nochmalVonVorn = 'Nochmal von vorn';

  /// Semantik des Screens und der Sticker-Reihe.
  static const String semantics = 'Abschluss-Feier: Buch voll!';
  static String reiheSemantics(int anzahl) => 'Alle $anzahl Sticker gesammelt';

  /// Die Feier als gesprochener Satz (AP2): „Buch voll! Du hast alle 5
  /// Sticker gesammelt.“ – [anzahl] ist die Zahl der Sticker des Puzzle-Buchs.
  static String vorleseText(int anzahl) =>
      saetzeVerbinden(<String>[titel, zeile(anzahl)]);

  /// Gesprochene Feier-Ansage der 15-Sticker-Welt (Issue #38 AP2, Entwurf
  /// Abschnitt 4).
  static String weltVorleseText(int anzahl) => saetzeVerbinden(<String>[
    'Juhu! Dein Buch ist voll!',
    zeile(anzahl),
  ]);
}

/// Key-Endungen der Knöpfe ([touchKey]): `touch-stickerbuch-ansehen` und
/// `touch-nochmal-von-vorn`.
const String feierKnopfBuch = 'stickerbuch-ansehen';
const String feierKnopfNochmal = 'nochmal-von-vorn';

/// Ein Konfetti-Stückel des Entwurfs (dieselben zwölf wie in 03_puzzle_
/// geschafft): Position der linken oberen Ecke, Größe und Drehung in Grad im
/// Entwurfs-Rahmen 800 × 1280.
class KonfettiStueck {
  const KonfettiStueck(
    this.x,
    this.y,
    this.breite,
    this.hoehe,
    this.farbe,
    this.drehung,
  );

  final double x;
  final double y;
  final double breite;
  final double hoehe;
  final Color farbe;
  final double drehung;
}

/// Die zwölf Konfetti-Stückel der Feier nach Entwurf (`build.py`, 10_buch_
/// voll) – Farben aus den Tokens.
const List<KonfettiStueck> feierKonfetti = <KonfettiStueck>[
  KonfettiStueck(90, 120, 16, 28, BilderbuchFarben.gelb, 20),
  KonfettiStueck(220, 60, 14, 24, BilderbuchFarben.pink, -30),
  KonfettiStueck(640, 90, 16, 28, BilderbuchFarben.mint, 40),
  KonfettiStueck(700, 260, 14, 22, BilderbuchFarben.lila, -10),
  KonfettiStueck(60, 380, 14, 26, BilderbuchFarben.himmel, 60),
  KonfettiStueck(520, 40, 12, 20, BilderbuchFarben.koralle, 15),
  KonfettiStueck(380, 150, 12, 22, BilderbuchFarben.gelb, -50),
  KonfettiStueck(740, 460, 14, 24, BilderbuchFarben.pink, 30),
  KonfettiStueck(130, 640, 12, 20, BilderbuchFarben.mint, -20),
  KonfettiStueck(680, 700, 14, 24, BilderbuchFarben.gelb, 50),
  KonfettiStueck(40, 900, 14, 22, BilderbuchFarben.lila, 10),
  KonfettiStueck(720, 980, 12, 22, BilderbuchFarben.himmel, -40),
];

/// Vollbild-Abschluss-Feier bei vollem Stickerbuch (Entwurf 10_buch_voll):
/// lila radialer Hintergrund mit Konfetti, „Buch voll!“ mit der Zeile „Du
/// hast alle 5 Sticker gesammelt.“, die Krone auf Lichtschein mit dem
/// jubelnden Wizzy, die Reihe der fünf Puzzle-Buch-Sticker und unten die
/// Knöpfe „Stickerbuch ansehen“ ([onViewBook], Gelb) und „Nochmal von vorn“
/// ([onRestart], Weiß).
///
/// Die Feier füllt den ganzen Screen und hält die Eingaben vom Spiel dahinter
/// fern. Das Konfetti fällt beim Öffnen einmal an seine Stelle und ruht dann
/// (keine Loop-Animation); mit [animate] = `false` ruht alles sofort (Tests,
/// Goldens). Beides folgt zudem `MediaQuery.disableAnimations`. AP2: Titel
/// und Zeile werden beim Erscheinen vorgelesen ([BuchVollTexte.vorleseText]);
/// ohne VorleseScope (isolierte Tests) passiert nichts. Der Maßstab
/// folgt [BilderbuchSkala] aus der verfügbaren Fläche, Touch-Ziele nie unter
/// 72 dp.
class CelebrationScreen extends StatefulWidget {
  const CelebrationScreen({
    super.key,
    required this.onViewBook,
    required this.onRestart,
    this.animate = true,
    this.welt,
    this.autoSchliessen = false,
  });

  /// „Stickerbuch ansehen“ (überspringt die Feier sofort).
  final VoidCallback onViewBook;

  /// „Nochmal von vorn“ – setzt den Fortschritt zurück (Aufrufer).
  final VoidCallback onRestart;

  /// Einmaliges Einfallen/Funkeln und Aufpoppen der Bühne; in Tests und
  /// Goldens abschaltbar.
  final bool animate;

  /// Explizite Sticker-Welt statt [StickerWeltScope] (Tests/Goldens).
  final StickerWelt? welt;

  /// Schließt die Welt-Feier nach [autoSchliessDauer] (ca. 6 s) automatisch
  /// zurück zum Stickerbuch (Entwurf Abschnitt 4).
  final bool autoSchliessen;

  /// Dauer bis zum automatischen Schließen (Entwurf Abschnitt 4: ca. 6 s).
  static const Duration autoSchliessDauer = Duration(seconds: 6);

  /// Key der Sticker-Reihe.
  static const Key reiheKey = ValueKey<String>('feier-sticker-reihe');

  /// Stabiler Key der Prinzessinnen-Feier (Entwurf Abschnitt 8, Kriterium 9).
  static const Key prinzessinnenKey = ValueKey<String>('feier_prinzessinnen');

  /// Stabiler Key der Fahrzeug-Feier (Entwurf Abschnitt 8, Kriterium 14).
  static const Key fahrzeugeKey = ValueKey<String>('feier_fahrzeuge');

  @override
  State<CelebrationScreen> createState() => _CelebrationScreenState();
}

class _CelebrationScreenState extends State<CelebrationScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _konfetti = AnimationController(
    vsync: this,
    duration: BilderbuchMasse.feierKonfettiDauer,
  );
  Timer? _autoTimer;

  /// Konfetti und Aufpoppen laufen nur, wenn animiert wird und das System
  /// Animationen erlaubt.
  bool get _animiert =>
      widget.animate && !MediaQuery.disableAnimationsOf(context);

  StickerWelt? _aktiveWelt(BuildContext context) =>
      widget.welt ?? StickerWeltScope.weltVon(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_animiert && !_konfetti.isAnimating && _konfetti.value != 1) {
      // Einmalig; der Controller bleibt am Ende stehen (kein Loop).
      _konfetti.forward();
    }
    if (widget.autoSchliessen && _autoTimer == null) {
      _autoTimer = Timer(CelebrationScreen.autoSchliessDauer, () {
        if (mounted) widget.onViewBook();
      });
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _konfetti.dispose();
    super.dispose();
  }

  void _handleViewBook() {
    _autoTimer?.cancel();
    widget.onViewBook();
  }

  void _handleRestart() {
    _autoTimer?.cancel();
    widget.onRestart();
  }

  @override
  Widget build(BuildContext context) {
    final aktiveWelt = _aktiveWelt(context);
    if (aktiveWelt != null) {
      return _buildWeltFeier(
        context,
        welt: aktiveWelt,
        design: StickerBuchDesign.designsFuer(aktiveWelt),
      );
    }
    return _buildEinheitsFeier(context);
  }

  Widget _buildWeltFeier(
    BuildContext context, {
    required StickerWelt welt,
    required StickerBuchDesign design,
  }) {
    final animiert = _animiert;
    final motive = welten.StickerKatalog.motiveFuer(welt);
    return LayoutBuilder(
      builder: (context, constraints) {
        final querformat = constraints.maxWidth >= constraints.maxHeight;
        final skala = BilderbuchSkala.fuer(
          Size(constraints.maxWidth, constraints.maxHeight),
        );
        return BilderbuchSkala(
          faktor: skala,
          child: Semantics(
            key: design.feierKey,
            container: true,
            explicitChildNodes: true,
            label: BuchVollTexte.semantics,
            child: Material(
              color: BilderbuchFarben.durchsichtig,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(gradient: design.feierHintergrund),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _konfetti,
                          builder: (context, _) {
                            final fortschritt = animiert
                                ? Curves.easeOutCubic.transform(_konfetti.value)
                                : 1.0;
                            final CustomPainter painter =
                                switch (design.feierStil) {
                              StickerBuchFeierStil.fahrzeuge =>
                                FahrzeugeFeierMalerei(
                                  fortschritt: fortschritt,
                                  skala: skala,
                                ),
                              StickerBuchFeierStil.prinzessinnen ||
                              StickerBuchFeierStil.einheit =>
                                PrinzessinnenFeierMalerei(
                                  fortschritt: fortschritt,
                                  skala: skala,
                                ),
                            };
                            return CustomPaint(painter: painter);
                          },
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Column(
                      children: [
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.center,
                            child: SizedBox(
                              width: constraints.maxWidth,
                              child: VorleseMeldung(
                                text: BuchVollTexte.weltVorleseText(
                                  motive.length,
                                ),
                                art: VorleseArt.hinweis,
                                child: _WeltFeierInhalt(
                                  design: design,
                                  motive: motive,
                                  animiert: animiert,
                                  querformat: querformat,
                                  verfuegbareGroesse: Size(
                                    constraints.maxWidth,
                                    constraints.maxHeight,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        _WeltFeierKnoepfe(
                          querformat: querformat,
                          onViewBook: _handleViewBook,
                          onRestart: _handleRestart,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEinheitsFeier(BuildContext context) {
    final animiert = _animiert;
    return LayoutBuilder(
      builder: (context, constraints) {
        final skala = BilderbuchSkala.fuer(
          Size(constraints.maxWidth, constraints.maxHeight),
        );
        return BilderbuchSkala(
          faktor: skala,
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: BuchVollTexte.semantics,
            // Material setzt den Text-Stil des Themes als Standard (sonst
            // erbte Text den Fehler-Stil der App-Wurzel: gelbe Unterstreichung,
            // falls die Feier ohne Scaffold gepumpt wird, etwa in Goldens).
            child: Material(
              color: BilderbuchFarben.durchsichtig,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const DecoratedBox(
                    decoration: BoxDecoration(gradient: BilderbuchFarben.feier),
                  ),
                  // Konfetti als eigene Ebene: die Animation malt nur diese
                  // Schicht neu, nicht den Inhalt. Ohne Animation ruht es
                  // sofort (fortschritt 1 = Entwurfs-Positionen).
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _konfetti,
                        builder: (context, _) => CustomPaint(
                          painter: KonfettiMalerei(
                            fortschritt: animiert
                                ? Curves.easeOutCubic.transform(_konfetti.value)
                                : 1,
                            skala: skala,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Column(
                      children: [
                        // Titel, Bühne und Sticker-Reihe: bei sehr kleinen
                        // Flächen greift scaleDown, statt zu überlaufen.
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.topCenter,
                            child: SizedBox(
                              width: constraints.maxWidth,
                              // AP2: Titel und Zeile der Feier werden beim
                              // Erscheinen vorgelesen.
                              child: VorleseMeldung(
                                text: BuchVollTexte.vorleseText(
                                  ProgressState.stickerCount,
                                ),
                                art: VorleseArt.hinweis,
                                child: _Inhalt(animiert: _animiert),
                              ),
                            ),
                          ),
                        ),
                        _Knoepfe(
                          onViewBook: _handleViewBook,
                          onRestart: _handleRestart,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Titel, Zeile, Bühne und Sticker-Reihe über den Knöpfen.
class _Inhalt extends StatelessWidget {
  const _Inhalt({required this.animiert});

  /// Ob die Bühne beim Öffnen aufpopppt.
  final bool animiert;

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: BilderbuchMasse.feierOben * s),
        Text(
          BuchVollTexte.titel,
          textAlign: TextAlign.center,
          style: skaliertext(context, BilderbuchSchrift.feierTitel),
        ),
        SizedBox(height: BilderbuchMasse.feierTitelAbstand * s),
        Text(
          BuchVollTexte.zeile(ProgressState.stickerCount),
          textAlign: TextAlign.center,
          style: skaliertext(context, BilderbuchSchrift.feierText),
        ),
        SizedBox(height: BilderbuchMasse.feierBuehneOben * s),
        _Buehne(animiert: animiert),
        SizedBox(height: BilderbuchMasse.feierReiheOben * s),
        const _StickerReihe(),
      ],
    );
  }
}

/// Bühne (430 hoch im Entwurfs-Rahmen 800 breit, mittig): Lichtschein, die
/// Krone (360) und der jubelnde Wizzy (200) rechts darunter. Beim Öffnen poppt
/// die Bühne einmal kurz auf (220 ms, fedrig).
class _Buehne extends StatelessWidget {
  const _Buehne({required this.animiert});

  final bool animiert;

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    final schein = BilderbuchMasse.feierScheinGroesse * s;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: animiert ? 0.86 : 1, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Transform.scale(scale: t, child: child),
      child: Center(
        child: SizedBox(
          width: BilderbuchSkala.entwurf.width * s,
          height: BilderbuchMasse.feierBuehneHoehe * s,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: BilderbuchMasse.feierScheinLinks * s,
                top: BilderbuchMasse.feierScheinOben * s,
                child: Container(
                  width: schein,
                  height: schein,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        BilderbuchFarben.feierScheinVon,
                        BilderbuchFarben.feierScheinBis,
                      ],
                      stops: [0, 0.65],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: BilderbuchMasse.feierKroneLinks * s,
                top: BilderbuchMasse.feierKroneOben * s,
                child: BilderbuchBild(
                  BilderbuchAssets.stickerKrone,
                  breite: BilderbuchMasse.feierKroneBreite * s,
                  hoehe: BilderbuchMasse.feierKroneBreite * s,
                ),
              ),
              Positioned(
                left: BilderbuchMasse.feierWizzyLinks * s,
                top: BilderbuchMasse.feierWizzyOben * s,
                child: BilderbuchBild(
                  BilderbuchAssets.wizzyJubel,
                  breite: BilderbuchMasse.feierWizzyBreite * s,
                  hoehe: BilderbuchMasse.feierWizzyBreite * s,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Die fünf Puzzle-Buch-Sticker (Stern, Herz, Blume, Krone, Ballon) je auf
/// einer halbtransparenten Kachel (118 breit, Radius 30, Innenabstand 8),
/// Abstand 16.
class _StickerReihe extends StatelessWidget {
  const _StickerReihe();

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    final kante = BilderbuchMasse.feierStickerBreite * s;
    final padding = BilderbuchMasse.feierStickerPadding * s;
    return Semantics(
      key: CelebrationScreen.reiheKey,
      container: true,
      image: true,
      label: BuchVollTexte.reiheSemantics(ProgressState.stickerCount),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < puzzleBuchSticker.length; i++) ...[
            if (i > 0) SizedBox(width: BilderbuchMasse.feierStickerGap * s),
            Semantics(
              image: true,
              label: 'Sticker ${i + 1}: ${puzzleBuchStickerNamen[i]}',
              child: Container(
                padding: EdgeInsets.all(padding),
                decoration: BoxDecoration(
                  color: BilderbuchFarben.feierKachel,
                  borderRadius: BorderRadius.circular(
                    BilderbuchRadien.feierKachel * s,
                  ),
                ),
                child: BilderbuchBild(
                  puzzleBuchSticker[i],
                  breite: kante,
                  hoehe: kante,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Die beiden Knöpfe unten: 90 von den Seiten, 70 von unten, Abstand 22 –
/// „Stickerbuch ansehen“ (Gelb, Buch-Symbol) und „Nochmal von vorn“ (Weiß,
/// Pfeil-Kreis).
class _Knoepfe extends StatelessWidget {
  const _Knoepfe({required this.onViewBook, required this.onRestart});

  final VoidCallback onViewBook;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        BilderbuchMasse.feierKnopfSeiten * s,
        0,
        BilderbuchMasse.feierKnopfSeiten * s,
        BilderbuchMasse.feierKnopfUnten * s,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BonbonKnopf(
            id: feierKnopfBuch,
            label: BuchVollTexte.stickerbuchAnsehen,
            icon: Icons.auto_stories,
            farbe: BonbonFarbe.gelb,
            onTap: onViewBook,
          ),
          SizedBox(height: BilderbuchMasse.feierKnopfGap * s),
          BonbonKnopf(
            id: feierKnopfNochmal,
            label: BuchVollTexte.nochmalVonVorn,
            icon: Icons.refresh,
            farbe: BonbonFarbe.weiss,
            onTap: onRestart,
          ),
        ],
      ),
    );
  }
}

/// Konfetti der Feier: die zwölf Stückel des Entwurfs. Bei [fortschritt] 1
/// (Ruhestand) liegen sie genau an den Entwurfs-Positionen; beim Öffnen fallen
/// sie von oben ein (versetzt, mit Drehung und leichtem Schwung) – ein
/// einzelner Maler, kein Rebuild des Inhalts.
class KonfettiMalerei extends CustomPainter {
  const KonfettiMalerei({required this.fortschritt, required this.skala})
    : assert(fortschritt >= 0 && fortschritt <= 1, 'fortschritt 0..1'),
      assert(skala > 0, 'skala muss positiv sein.');

  /// 0 = Beginn des Einfallens, 1 = Ruhestand (Entwurfs-Positionen).
  final double fortschritt;

  final double skala;

  /// Fallstrecke je Stück (versetzt, 260–460 im Entwurfs-Maß), Drehung beim
  /// Einfallen (Grad) und seitlicher Schwung – deterministisch je Index.
  static double _fallstrecke(int i) => 260.0 + 40 * (i % 6);
  static double _zusatzDrehung(int i) =>
      (i.isEven ? 1.0 : -1.0) * (120 + 20 * i);
  static double _schwung(int i) => (i.isEven ? 1.0 : -1.0) * 18;

  @override
  void paint(Canvas canvas, Size size) {
    final rahmen = Size(
      BilderbuchSkala.entwurf.width * skala,
      BilderbuchSkala.entwurf.height * skala,
    );
    if (rahmen.isEmpty || size.isEmpty) return;
    final ursprung = Offset(
      (size.width - rahmen.width) / 2,
      (size.height - rahmen.height) / 2,
    );
    final rest = 1 - fortschritt;
    final ecken = Radius.circular(BilderbuchRadien.konfetti * skala);
    final paint = Paint();
    for (var i = 0; i < feierKonfetti.length; i++) {
      final stueck = feierKonfetti[i];
      final x = stueck.x + _schwung(i) * rest;
      final y = stueck.y - _fallstrecke(i) * rest;
      final drehung =
          stueck.drehung * math.pi / 180 +
          _zusatzDrehung(i) * rest * math.pi / 180;
      paint.color = stueck.farbe;
      canvas.save();
      canvas.translate(ursprung.dx + x * skala, ursprung.dy + y * skala);
      canvas.rotate(drehung);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, stueck.breite * skala, stueck.hoehe * skala),
          ecken,
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(KonfettiMalerei oldDelegate) =>
      oldDelegate.fortschritt != fortschritt || oldDelegate.skala != skala;
}

// =============================================================================
// Welt-„Buch voll“-Feier (Issue #38 AP2/AP3, Entwurf Abschnitt 4–6)
// =============================================================================

/// Gemeinsamer Inhalt der Welt-Feiern (Prinzessinnen & Fahrzeuge): Titel,
/// Zeile („Du hast alle 15 Sticker gesammelt.“), Bühne mit Lichtschein,
/// Welt-Hauptmotiv und jubelndem Wizzy sowie alle 15 Sticker der Welt auf
/// gerahmten Kacheln.
class _WeltFeierInhalt extends StatelessWidget {
  const _WeltFeierInhalt({
    required this.design,
    required this.motive,
    required this.animiert,
    required this.querformat,
    required this.verfuegbareGroesse,
  });

  final StickerBuchDesign design;
  final List<welten.StickerMotiv> motive;
  final bool animiert;
  final bool querformat;
  final Size verfuegbareGroesse;

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    final double scheinGroesse;
    final double hauptGroesse;
    final double wizzyGroesse;
    final double kachelKante;
    final double kachelGap;
    if (querformat) {
      final nutzBreite = math.max(320.0, verfuegbareGroesse.width - 64.0);
      final nutzHoehe = math.max(240.0, verfuegbareGroesse.height - 220.0);
      final rasterBreite = nutzBreite * 0.58;
      kachelGap = (rasterBreite * 0.02).clamp(10.0, 16.0);
      final kanteAusBreite = (rasterBreite - 4 * kachelGap) / 5;
      final kanteAusHoehe = (nutzHoehe - 2 * kachelGap) / 3;
      kachelKante = math.min(kanteAusBreite, kanteAusHoehe).clamp(72.0, 140.0);
      final buehneBreite = nutzBreite * 0.36;
      scheinGroesse = math
          .min(buehneBreite * 0.88, nutzHoehe * 0.88)
          .clamp(220.0, 380.0);
      hauptGroesse = scheinGroesse * 0.74;
      wizzyGroesse = scheinGroesse * 0.46;
    } else {
      scheinGroesse = 340.0 * s;
      hauptGroesse = 250.0 * s;
      wizzyGroesse = 160.0 * s;
      kachelKante = 88.0 * s;
      kachelGap = 12.0 * s;
    }

    final buehne = TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: animiert ? 0.86 : 1.0, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Transform.scale(
        scale: t,
        child: child,
      ),
      child: SizedBox(
        width: scheinGroesse * 1.25,
        height: scheinGroesse * 0.86,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Container(
              width: scheinGroesse,
              height: scheinGroesse,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    design.feierScheinVon,
                    design.feierScheinBis,
                  ],
                  stops: const <double>[0, 0.68],
                ),
              ),
            ),
            Image.asset(
              design.feierHauptMotiv,
              width: hauptGroesse,
              height: hauptGroesse,
              fit: BoxFit.contain,
              cacheWidth: 512,
              filterQuality: FilterQuality.medium,
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Image.asset(
                BilderbuchAssets.wizzyJubel,
                width: wizzyGroesse,
                height: wizzyGroesse,
                fit: BoxFit.contain,
                cacheWidth: 512,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ],
        ),
      ),
    );

    final kachelSkala = querformat ? (kachelKante / 88.0) : s;
    final raster = Semantics(
      key: CelebrationScreen.reiheKey,
      container: true,
      image: true,
      label: BuchVollTexte.reiheSemantics(motive.length),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var reihe = 0; reihe < 3; reihe++) ...[
            if (reihe > 0) SizedBox(height: kachelGap),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var spalte = 0; spalte < 5; spalte++) ...[
                  if (spalte > 0) SizedBox(width: kachelGap),
                  _weltKachel(
                    motiv: motive[reihe * 5 + spalte],
                    index: reihe * 5 + spalte,
                    kante: kachelKante,
                    skala: kachelSkala,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24 * s, vertical: 16 * s),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            BuchVollTexte.titel,
            textAlign: TextAlign.center,
            style: skaliertext(context, BilderbuchSchrift.feierTitel),
          ),
          SizedBox(height: 6 * s),
          Text(
            BuchVollTexte.zeile(motive.length),
            textAlign: TextAlign.center,
            style: skaliertext(
              context,
              BilderbuchSchrift.feierText.copyWith(color: design.feierTextFarbe),
            ),
          ),
          SizedBox(height: (querformat ? 18 : 20) * s),
          if (querformat)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                buehne,
                SizedBox(width: 28 * s),
                raster,
              ],
            )
          else ...[
            buehne,
            SizedBox(height: 18 * s),
            raster,
          ],
        ],
      ),
    );
  }

  Widget _weltKachel({
    required welten.StickerMotiv motiv,
    required int index,
    required double kante,
    required double skala,
  }) => Semantics(
    image: true,
    label: 'Sticker ${index + 1}: ${motiv.schluessel}',
    child: Container(
      width: kante,
      height: kante,
      padding: EdgeInsets.all(6 * skala),
      decoration: BoxDecoration(
        color: design.feierKachelFarbe,
        borderRadius: BorderRadius.circular(
          BilderbuchRadien.weltFeierKachel * skala,
        ),
        border: Border.all(
          color: design.feierKachelRandFarbe,
          width: math.max(1.2, 2.0 * skala),
        ),
      ),
      child: Image.asset(
        motiv.assetPfad,
        fit: BoxFit.contain,
        cacheWidth: 256,
        filterQuality: FilterQuality.medium,
      ),
    ),
  );
}

/// Knöpfe unten in der Welt-Feier: im Hochformat untereinander, im Querformat
/// nebeneinander, alle Touch-Ziele ≥ 72 dp.
class _WeltFeierKnoepfe extends StatelessWidget {
  const _WeltFeierKnoepfe({
    required this.querformat,
    required this.onViewBook,
    required this.onRestart,
  });

  final bool querformat;
  final VoidCallback onViewBook;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    final buchKnopf = BonbonKnopf(
      id: feierKnopfBuch,
      label: BuchVollTexte.stickerbuchAnsehen,
      icon: Icons.auto_stories,
      farbe: BonbonFarbe.gelb,
      onTap: onViewBook,
    );
    final nochmalKnopf = BonbonKnopf(
      id: feierKnopfNochmal,
      label: BuchVollTexte.nochmalVonVorn,
      icon: Icons.refresh,
      farbe: BonbonFarbe.weiss,
      onTap: onRestart,
    );
    if (querformat) {
      return Padding(
        padding: EdgeInsets.fromLTRB(32 * s, 8 * s, 32 * s, 20 * s),
        child: Row(
          children: [
            Expanded(child: buchKnopf),
            SizedBox(width: 20 * s),
            Expanded(child: nochmalKnopf),
          ],
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(
        BilderbuchMasse.feierKnopfSeiten * s,
        8 * s,
        BilderbuchMasse.feierKnopfSeiten * s,
        36 * s,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          buchKnopf,
          SizedBox(height: BilderbuchMasse.feierKnopfGap * s),
          nochmalKnopf,
        ],
      ),
    );
  }
}

/// Ein Partikel der Prinzessinnen-Feier: Goldfunke (4-zackiger Stern) oder
/// Herz, deterministisch positioniert in normierten Koordinaten (0..1).
class PrinzessinnenFeierPartikel {
  const PrinzessinnenFeierPartikel({
    required this.x,
    required this.y,
    required this.groesse,
    required this.istHerz,
    required this.farbe,
    required this.drehung,
  });

  final double x;
  final double y;
  final double groesse;
  final bool istHerz;
  final Color farbe;
  final double drehung;
}

/// Feste 34 Partikel (≤ 40 Budget, Entwurf Abschnitt 6): 18 Goldfunken und
/// 16 Herzen, reine Canvas-Geometrie ohne Bildpartikel und ohne `saveLayer`.
const List<PrinzessinnenFeierPartikel> prinzessinnenFeierPartikel =
    <PrinzessinnenFeierPartikel>[
      // 18 Goldfunken
      PrinzessinnenFeierPartikel(x: 0.08, y: 0.10, groesse: 20, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenGold, drehung: 12),
      PrinzessinnenFeierPartikel(x: 0.22, y: 0.06, groesse: 16, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenWeiss, drehung: -18),
      PrinzessinnenFeierPartikel(x: 0.78, y: 0.08, groesse: 22, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenGold, drehung: 25),
      PrinzessinnenFeierPartikel(x: 0.91, y: 0.15, groesse: 18, istHerz: false, farbe: BilderbuchFarben.prinzessinGoldRahmen, drehung: -10),
      PrinzessinnenFeierPartikel(x: 0.12, y: 0.28, groesse: 16, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenWeiss, drehung: 30),
      PrinzessinnenFeierPartikel(x: 0.87, y: 0.30, groesse: 20, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenGold, drehung: -22),
      PrinzessinnenFeierPartikel(x: 0.06, y: 0.46, groesse: 18, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenGold, drehung: 15),
      PrinzessinnenFeierPartikel(x: 0.94, y: 0.48, groesse: 16, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenWeiss, drehung: -30),
      PrinzessinnenFeierPartikel(x: 0.16, y: 0.62, groesse: 20, istHerz: false, farbe: BilderbuchFarben.prinzessinGoldRahmen, drehung: 18),
      PrinzessinnenFeierPartikel(x: 0.84, y: 0.64, groesse: 18, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenGold, drehung: -12),
      PrinzessinnenFeierPartikel(x: 0.09, y: 0.78, groesse: 16, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenWeiss, drehung: 20),
      PrinzessinnenFeierPartikel(x: 0.91, y: 0.76, groesse: 20, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenGold, drehung: -16),
      PrinzessinnenFeierPartikel(x: 0.35, y: 0.14, groesse: 14, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenWeiss, drehung: 8),
      PrinzessinnenFeierPartikel(x: 0.65, y: 0.13, groesse: 16, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenGold, drehung: -24),
      PrinzessinnenFeierPartikel(x: 0.27, y: 0.36, groesse: 14, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenGold, drehung: 14),
      PrinzessinnenFeierPartikel(x: 0.73, y: 0.38, groesse: 15, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenWeiss, drehung: -14),
      PrinzessinnenFeierPartikel(x: 0.48, y: 0.05, groesse: 18, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenGold, drehung: 5),
      PrinzessinnenFeierPartikel(x: 0.54, y: 0.22, groesse: 14, istHerz: false, farbe: BilderbuchFarben.prinzessinFunkenWeiss, drehung: -8),
      // 16 Herzen
      PrinzessinnenFeierPartikel(x: 0.15, y: 0.17, groesse: 22, istHerz: true, farbe: BilderbuchFarben.prinzessinHerzRosa, drehung: -15),
      PrinzessinnenFeierPartikel(x: 0.84, y: 0.19, groesse: 20, istHerz: true, farbe: BilderbuchFarben.prinzessinHerzHell, drehung: 18),
      PrinzessinnenFeierPartikel(x: 0.07, y: 0.36, groesse: 18, istHerz: true, farbe: BilderbuchFarben.prinzessinHerzHell, drehung: 12),
      PrinzessinnenFeierPartikel(x: 0.92, y: 0.39, groesse: 22, istHerz: true, farbe: BilderbuchFarben.prinzessinHerzRosa, drehung: -20),
      PrinzessinnenFeierPartikel(x: 0.11, y: 0.54, groesse: 20, istHerz: true, farbe: BilderbuchFarben.karte, drehung: -10),
      PrinzessinnenFeierPartikel(x: 0.89, y: 0.56, groesse: 18, istHerz: true, farbe: BilderbuchFarben.prinzessinHerzHell, drehung: 14),
      PrinzessinnenFeierPartikel(x: 0.05, y: 0.69, groesse: 22, istHerz: true, farbe: BilderbuchFarben.prinzessinHerzRosa, drehung: 22),
      PrinzessinnenFeierPartikel(x: 0.94, y: 0.68, groesse: 20, istHerz: true, farbe: BilderbuchFarben.karte, drehung: -16),
      PrinzessinnenFeierPartikel(x: 0.28, y: 0.09, groesse: 16, istHerz: true, farbe: BilderbuchFarben.prinzessinHerzHell, drehung: -8),
      PrinzessinnenFeierPartikel(x: 0.72, y: 0.10, groesse: 18, istHerz: true, farbe: BilderbuchFarben.prinzessinHerzRosa, drehung: 16),
      PrinzessinnenFeierPartikel(x: 0.20, y: 0.45, groesse: 16, istHerz: true, farbe: BilderbuchFarben.prinzessinHerzRosa, drehung: -12),
      PrinzessinnenFeierPartikel(x: 0.80, y: 0.46, groesse: 16, istHerz: true, farbe: BilderbuchFarben.prinzessinHerzHell, drehung: 10),
      PrinzessinnenFeierPartikel(x: 0.14, y: 0.86, groesse: 18, istHerz: true, farbe: BilderbuchFarben.prinzessinHerzHell, drehung: 15),
      PrinzessinnenFeierPartikel(x: 0.86, y: 0.85, groesse: 18, istHerz: true, farbe: BilderbuchFarben.prinzessinHerzRosa, drehung: -18),
      PrinzessinnenFeierPartikel(x: 0.42, y: 0.19, groesse: 15, istHerz: true, farbe: BilderbuchFarben.karte, drehung: -6),
      PrinzessinnenFeierPartikel(x: 0.60, y: 0.18, groesse: 15, istHerz: true, farbe: BilderbuchFarben.prinzessinHerzHell, drehung: 9),
    ];

/// Maler der Prinzessinnen-Feier (Issue #38 AP2, Entwurf Abschnitt 5 & 6):
/// zeichnet einen weichen Regenbogenbogen in Rosa/Violett/Gold sowie 34
/// einfache Partikel (18 Goldfunken + 16 Herzen, ≤ 40 Budget) – ohne
/// Bildpartikel und ohne `saveLayer`.
class PrinzessinnenFeierMalerei extends CustomPainter {
  const PrinzessinnenFeierMalerei({
    required this.fortschritt,
    required this.skala,
  }) : assert(fortschritt >= 0 && fortschritt <= 1, 'fortschritt 0..1'),
       assert(skala > 0, 'skala muss positiv sein.');

  /// Anzahl der gezeichneten Partikel (für Unit-Tests des ≤-40-Budgets).
  static int get partikelAnzahl => prinzessinnenFeierPartikel.length;

  final double fortschritt;
  final double skala;

  static const List<Color> _regenbogenFarben = <Color>[
    BilderbuchFarben.prinzessinRegenbogenRosa,
    BilderbuchFarben.prinzessinRegenbogenHellrosa,
    BilderbuchFarben.prinzessinRegenbogenFlieder,
    BilderbuchFarben.prinzessinRegenbogenGold,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // 1. Weicher Regenbogenbogen in Rosa/Violett/Gold über der oberen Mitte.
    // Im Querformat begrenzt die Höhe den Radius, damit der Scheitel inklusive
    // halber Strichstärke ganz im Bild bleibt; im Hochformat greift wie bisher
    // `size.width * 0.56`.
    final bogenDicke = (18.0 * skala).clamp(10.0, 22.0);
    final basisRadius = math.min(
      size.width * 0.56,
      size.height * 0.36 - bogenDicke * 0.6,
    );
    final zentrum = Offset(size.width / 2, size.height * 0.36);
    final bogenWinkel = math.pi * (0.25 + 0.75 * fortschritt);
    final startWinkel = math.pi + (math.pi - bogenWinkel) / 2;

    for (var i = 0; i < _regenbogenFarben.length; i++) {
      final r = basisRadius - i * (bogenDicke * 0.92);
      if (r <= 12) continue;
      final paint = Paint()
        ..color = _regenbogenFarben[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = bogenDicke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: zentrum, radius: r),
        startWinkel,
        bogenWinkel,
        false,
        paint,
      );
    }

    // 2. Goldfunken und Herzen (34 Partikel, ohne saveLayer).
    final rest = 1.0 - fortschritt;
    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < prinzessinnenFeierPartikel.length; i++) {
      final p = prinzessinnenFeierPartikel[i];
      final fall = (120.0 + (i % 5) * 28.0) * skala * rest;
      final schwung = (i.isEven ? 1.0 : -1.0) * 14.0 * skala * rest;
      final cx = p.x * size.width + schwung;
      final cy = p.y * size.height - fall;
      final radius = (p.groesse * skala * 0.65).clamp(6.0, 22.0);
      final winkel = (p.drehung + (i.isEven ? 35 : -35) * rest) * math.pi / 180;

      paint.color = p.farbe;
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(winkel);
      if (p.istHerz) {
        _maleHerz(canvas, radius, paint);
      } else {
        _maleGoldfunke(canvas, radius, paint);
      }
      canvas.restore();
    }
  }

  /// 4-zackiger Goldfunke (reiner Pfad, keine Bildpartikel).
  void _maleGoldfunke(Canvas canvas, double r, Paint paint) {
    final innen = r * 0.30;
    final pfad = Path()
      ..moveTo(0, -r)
      ..lineTo(innen, -innen)
      ..lineTo(r, 0)
      ..lineTo(innen, innen)
      ..lineTo(0, r)
      ..lineTo(-innen, innen)
      ..lineTo(-r, 0)
      ..lineTo(-innen, -innen)
      ..close();
    canvas.drawPath(pfad, paint);
  }

  /// Sanftes Herz (reiner Pfad, keine Bildpartikel).
  void _maleHerz(Canvas canvas, double r, Paint paint) {
    final pfad = Path()
      ..moveTo(0, r * 0.82)
      ..cubicTo(-r * 1.15, r * 0.15, -r * 0.95, -r * 0.92, 0, -r * 0.30)
      ..cubicTo(r * 0.95, -r * 0.92, r * 1.15, r * 0.15, 0, r * 0.82)
      ..close();
    canvas.drawPath(pfad, paint);
  }

  @override
  bool shouldRepaint(PrinzessinnenFeierMalerei oldDelegate) =>
      oldDelegate.fortschritt != fortschritt || oldDelegate.skala != skala;
}

// =============================================================================
// Fahrzeug-Welt „Buch voll“-Feier: blau/gelbes Konfetti & wehende Zielfahne
// (Issue #38 AP3, Entwurf Abschnitt 5 & 6)
// =============================================================================

/// Ein Konfetti-Partikel der Fahrzeug-Feier in normierten Koordinaten (0..1).
class FahrzeugeFeierPartikel {
  const FahrzeugeFeierPartikel({
    required this.x,
    required this.y,
    required this.breite,
    required this.hoehe,
    required this.istKreis,
    required this.farbe,
    required this.drehung,
  });

  final double x;
  final double y;
  final double breite;
  final double hoehe;
  final bool istKreis;
  final Color farbe;
  final double drehung;
}

/// Feste 34 Konfetti-Partikel (≤ 40 Budget, Entwurf Abschnitt 6): blau/gelbe
/// Konfetti-Streifen und -Punkte, reine Canvas-Geometrie ohne Bildpartikel und
/// ohne `saveLayer`.
const List<FahrzeugeFeierPartikel> fahrzeugeFeierPartikel =
    <FahrzeugeFeierPartikel>[
      // Blau/gelbe Konfetti-Streifen (22)
      FahrzeugeFeierPartikel(x: 0.06, y: 0.08, breite: 14, hoehe: 26, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiGelb, drehung: 22),
      FahrzeugeFeierPartikel(x: 0.16, y: 0.05, breite: 12, hoehe: 22, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiBlau, drehung: -28),
      FahrzeugeFeierPartikel(x: 0.23, y: 0.07, breite: 14, hoehe: 24, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiHimmel, drehung: 16),
      FahrzeugeFeierPartikel(x: 0.42, y: 0.05, breite: 12, hoehe: 22, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiGelb, drehung: -18),
      FahrzeugeFeierPartikel(x: 0.58, y: 0.06, breite: 14, hoehe: 24, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiHellgelb, drehung: 32),
      FahrzeugeFeierPartikel(x: 0.69, y: 0.09, breite: 12, hoehe: 22, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiBlau, drehung: -14),
      FahrzeugeFeierPartikel(x: 0.09, y: 0.24, breite: 14, hoehe: 26, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiHimmel, drehung: -36),
      FahrzeugeFeierPartikel(x: 0.20, y: 0.29, breite: 12, hoehe: 22, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiGelb, drehung: 26),
      FahrzeugeFeierPartikel(x: 0.90, y: 0.27, breite: 14, hoehe: 24, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiGelb, drehung: -24),
      FahrzeugeFeierPartikel(x: 0.05, y: 0.42, breite: 14, hoehe: 24, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiHellgelb, drehung: 40),
      FahrzeugeFeierPartikel(x: 0.14, y: 0.49, breite: 12, hoehe: 20, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiBlau, drehung: -20),
      FahrzeugeFeierPartikel(x: 0.87, y: 0.44, breite: 14, hoehe: 26, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiHimmel, drehung: 28),
      FahrzeugeFeierPartikel(x: 0.94, y: 0.52, breite: 12, hoehe: 22, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiGelb, drehung: -32),
      FahrzeugeFeierPartikel(x: 0.08, y: 0.63, breite: 14, hoehe: 24, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiGelb, drehung: 18),
      FahrzeugeFeierPartikel(x: 0.92, y: 0.65, breite: 14, hoehe: 24, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiBlau, drehung: -16),
      FahrzeugeFeierPartikel(x: 0.06, y: 0.78, breite: 12, hoehe: 22, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiHimmel, drehung: 35),
      FahrzeugeFeierPartikel(x: 0.15, y: 0.85, breite: 14, hoehe: 24, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiHellgelb, drehung: -22),
      FahrzeugeFeierPartikel(x: 0.86, y: 0.79, breite: 14, hoehe: 24, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiGelb, drehung: 20),
      FahrzeugeFeierPartikel(x: 0.93, y: 0.88, breite: 12, hoehe: 20, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiBlau, drehung: -38),
      FahrzeugeFeierPartikel(x: 0.08, y: 0.18, breite: 12, hoehe: 20, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiWeiss, drehung: 12),
      FahrzeugeFeierPartikel(x: 0.76, y: 0.34, breite: 12, hoehe: 20, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiHellgelb, drehung: -15),
      FahrzeugeFeierPartikel(x: 0.24, y: 0.72, breite: 12, hoehe: 22, istKreis: false, farbe: BilderbuchFarben.fahrzeugKonfettiBlau, drehung: 24),
      // Blau/gelbe Konfetti-Punkte (12)
      FahrzeugeFeierPartikel(x: 0.12, y: 0.15, breite: 12, hoehe: 12, istKreis: true, farbe: BilderbuchFarben.fahrzeugKonfettiGelb, drehung: 0),
      FahrzeugeFeierPartikel(x: 0.34, y: 0.08, breite: 10, hoehe: 10, istKreis: true, farbe: BilderbuchFarben.fahrzeugKonfettiWeiss, drehung: 0),
      FahrzeugeFeierPartikel(x: 0.68, y: 0.12, breite: 12, hoehe: 12, istKreis: true, farbe: BilderbuchFarben.fahrzeugKonfettiGelb, drehung: 0),
      FahrzeugeFeierPartikel(x: 0.07, y: 0.33, breite: 10, hoehe: 10, istKreis: true, farbe: BilderbuchFarben.fahrzeugKonfettiBlau, drehung: 0),
      FahrzeugeFeierPartikel(x: 0.92, y: 0.36, breite: 12, hoehe: 12, istKreis: true, farbe: BilderbuchFarben.fahrzeugKonfettiHellgelb, drehung: 0),
      FahrzeugeFeierPartikel(x: 0.11, y: 0.56, breite: 10, hoehe: 10, istKreis: true, farbe: BilderbuchFarben.fahrzeugKonfettiWeiss, drehung: 0),
      FahrzeugeFeierPartikel(x: 0.89, y: 0.57, breite: 12, hoehe: 12, istKreis: true, farbe: BilderbuchFarben.fahrzeugKonfettiGelb, drehung: 0),
      FahrzeugeFeierPartikel(x: 0.09, y: 0.71, breite: 12, hoehe: 12, istKreis: true, farbe: BilderbuchFarben.fahrzeugKonfettiHellgelb, drehung: 0),
      FahrzeugeFeierPartikel(x: 0.91, y: 0.72, breite: 10, hoehe: 10, istKreis: true, farbe: BilderbuchFarben.fahrzeugKonfettiHimmel, drehung: 0),
      FahrzeugeFeierPartikel(x: 0.21, y: 0.39, breite: 10, hoehe: 10, istKreis: true, farbe: BilderbuchFarben.fahrzeugKonfettiGelb, drehung: 0),
      FahrzeugeFeierPartikel(x: 0.79, y: 0.25, breite: 10, hoehe: 10, istKreis: true, farbe: BilderbuchFarben.fahrzeugKonfettiBlau, drehung: 0),
      FahrzeugeFeierPartikel(x: 0.50, y: 0.04, breite: 11, hoehe: 11, istKreis: true, farbe: BilderbuchFarben.fahrzeugKonfettiGelb, drehung: 0),
    ];

/// Maler der Fahrzeug-Feier (Issue #38 AP3, Entwurf Abschnitt 5 & 6):
/// zeichnet blau/gelbes Konfetti (34 Partikel, ≤ 40 Budget) sowie eine stolz
/// wehende Zielfahne im oberen rechten Bereich – reine Canvas-Geometrie ohne
/// Bildpartikel und ohne `saveLayer`.
class FahrzeugeFeierMalerei extends CustomPainter {
  const FahrzeugeFeierMalerei({
    required this.fortschritt,
    required this.skala,
  }) : assert(fortschritt >= 0 && fortschritt <= 1, 'fortschritt 0..1'),
       assert(skala > 0, 'skala muss positiv sein.');

  /// Anzahl der gezeichneten Konfetti-Partikel (für Unit-Tests des ≤-40-Budgets).
  static int get partikelAnzahl => fahrzeugeFeierPartikel.length;

  final double fortschritt;
  final double skala;

  /// Sichtbarer Zielbereich der wehenden Zielfahne: liegt in Hoch- und
  /// Querformat (600×960, 800×1280, 960×600, 1280×800) vollständig im Bild,
  /// rechts neben dem Titel und über Bühne/Sticker-Raster.
  static Rect fahnenGrenzen(Size size) {
    final querformat = size.width >= size.height;
    if (querformat) {
      final left = size.width * 0.76;
      final right = math.max(left + 60.0, size.width - 20.0);
      final top = 16.0;
      final bottom = math.max(top + 60.0, size.height * 0.215);
      return Rect.fromLTRB(left, top, right, bottom);
    }
    final left = size.width * 0.72;
    final right = math.max(left + 60.0, size.width - 18.0);
    final top = 18.0;
    final bottom = math.max(top + 60.0, size.height * 0.165);
    return Rect.fromLTRB(left, top, right, bottom);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // 1. Blau/gelbes Konfetti (34 Partikel, ohne saveLayer).
    final rest = 1.0 - fortschritt;
    final paint = Paint()..style = PaintingStyle.fill;
    final eckRadius = Radius.circular(
      (BilderbuchRadien.konfetti * skala).clamp(2.0, 4.5),
    );
    for (var i = 0; i < fahrzeugeFeierPartikel.length; i++) {
      final p = fahrzeugeFeierPartikel[i];
      final fall = (130.0 + (i % 5) * 32.0) * skala * rest;
      final schwung = (i.isEven ? 1.0 : -1.0) * 16.0 * skala * rest;
      final cx = p.x * size.width + schwung;
      final cy = p.y * size.height - fall;
      final winkel = (p.drehung + (i.isEven ? 95 : -95) * rest) * math.pi / 180;

      paint.color = p.farbe;
      canvas.save();
      canvas.translate(cx, cy);
      if (p.istKreis) {
        final r = (p.breite * skala * 0.48).clamp(3.5, 9.0);
        canvas.drawCircle(Offset.zero, r, paint);
      } else {
        canvas.rotate(winkel);
        final w = (p.breite * skala * 0.95).clamp(6.0, 16.0);
        final h = (p.hoehe * skala * 0.95).clamp(10.0, 26.0);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: w, height: h),
            eckRadius,
          ),
          paint,
        );
      }
      canvas.restore();
    }

    // 2. Wehende Zielfahne im oberen rechten Bereich (vollständig im Bild).
    _maleWehendeZielfahne(canvas, fahnenGrenzen(size));
  }

  /// Zeichnet eine geschwungene, wehende 6×4-Zielfahne am goldgelben Mast
  /// vollständig innerhalb von [box] (ohne `saveLayer`).
  void _maleWehendeZielfahne(Canvas canvas, Rect box) {
    const spalten = 6;
    const reihen = 4;

    final kugelRadius = (5.5 * skala).clamp(3.5, 7.0);
    final mastDicke = (5.5 * skala).clamp(3.5, 7.0);
    final innen = box.deflate(kugelRadius + 3.0);
    if (innen.width <= 24 || innen.height <= 24) return;

    final tuchBreite = math.min(innen.width * 0.80, innen.height * 1.42);
    final tuchHoehe = math.min(tuchBreite * 0.62, innen.height * 0.62);
    final welleAmp = tuchHoehe * 0.11;
    final neigung = tuchHoehe * 0.08;
    final phase = (1.0 - fortschritt) * math.pi * 1.2 + 0.35;

    final mastObenX = innen.left + (innen.width - tuchBreite) * 0.55;
    final mastObenY = innen.top + welleAmp + neigung;
    final mastOben = Offset(mastObenX, mastObenY);
    final mastUnten = Offset(
      math.max(innen.left, mastObenX - tuchHoehe * 0.22),
      math.min(innen.bottom, mastObenY + tuchHoehe * 1.48),
    );

    // Hilfsfunktion: Punkt auf dem geschwungenen Tuch (u = 0..1 Breite, v = 0..1 Höhe).
    Offset tuchPunkt(double u, double v) {
      final welle = math.sin(u * math.pi * 2.0 - phase) * welleAmp * u;
      final anstieg = -neigung * u;
      // Leichte Versetzung nach links mit der Mast-Neigung entlang v.
      final mastVersatzX = (mastUnten.dx - mastOben.dx) * (tuchHoehe / (mastUnten.dy - mastOben.dy).clamp(1.0, 1000.0)) * v;
      final x = mastOben.dx + mastVersatzX + u * tuchBreite;
      final y = mastOben.dy + v * tuchHoehe + welle + anstieg;
      return Offset(x, y);
    }

    // 6×4 geschwungene Schachbrett-Karos (Marineblau #1F4E79 & Weiß #FFFFFF).
    final dunkelPaint = Paint()..color = BilderbuchFarben.fahrzeugKaroDunkel;
    final hellPaint = Paint()..color = BilderbuchFarben.fahrzeugKaroHell;

    for (var r = 0; r < reihen; r++) {
      final v0 = r / reihen;
      final v1 = (r + 1) / reihen;
      for (var s = 0; s < spalten; s++) {
        final u0 = s / spalten;
        final u1 = (s + 1) / spalten;
        final um = (u0 + u1) / 2;

        final p00 = tuchPunkt(u0, v0);
        final pm0 = tuchPunkt(um, v0);
        final p10 = tuchPunkt(u1, v0);
        final p11 = tuchPunkt(u1, v1);
        final pm1 = tuchPunkt(um, v1);
        final p01 = tuchPunkt(u0, v1);

        final feld = Path()
          ..moveTo(p00.dx, p00.dy)
          ..lineTo(pm0.dx, pm0.dy)
          ..lineTo(p10.dx, p10.dy)
          ..lineTo(p11.dx, p11.dy)
          ..lineTo(pm1.dx, pm1.dy)
          ..lineTo(p01.dx, p01.dy)
          ..close();
        canvas.drawPath(feld, (r + s).isEven ? dunkelPaint : hellPaint);
      }
    }

    // Saubere Außenkontur um das wehende Tuch.
    final konturPfad = Path()..moveTo(tuchPunkt(0, 0).dx, tuchPunkt(0, 0).dy);
    const schritte = 18;
    for (var i = 1; i <= schritte; i++) {
      final p = tuchPunkt(i / schritte, 0);
      konturPfad.lineTo(p.dx, p.dy);
    }
    for (var i = 1; i <= 4; i++) {
      final p = tuchPunkt(1, i / 4);
      konturPfad.lineTo(p.dx, p.dy);
    }
    for (var i = schritte - 1; i >= 0; i--) {
      final p = tuchPunkt(i / schritte, 1);
      konturPfad.lineTo(p.dx, p.dy);
    }
    konturPfad.close();
    canvas.drawPath(
      konturPfad,
      Paint()
        ..color = BilderbuchFarben.fahrzeugFahneRand
        ..style = PaintingStyle.stroke
        ..strokeWidth = (2.2 * skala).clamp(1.5, 2.8)
        ..strokeJoin = StrokeJoin.round,
    );

    // Goldgelber Fahnenmast mit sauberer dunkler Kontur und runder Mastkugel.
    final mastKontur = Paint()
      ..color = BilderbuchFarben.fahrzeugFahneRand
      ..style = PaintingStyle.stroke
      ..strokeWidth = mastDicke + 2.4
      ..strokeCap = StrokeCap.round;
    final mastFuellung = Paint()
      ..color = BilderbuchFarben.fahrzeugFahneMast
      ..style = PaintingStyle.stroke
      ..strokeWidth = mastDicke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(mastUnten, mastOben, mastKontur);
    canvas.drawLine(mastUnten, mastOben, mastFuellung);

    final kugelMitte = Offset(mastOben.dx, mastOben.dy - kugelRadius * 0.45);
    canvas.drawCircle(
      kugelMitte,
      kugelRadius + 1.2,
      Paint()..color = BilderbuchFarben.fahrzeugFahneRand,
    );
    canvas.drawCircle(
      kugelMitte,
      kugelRadius,
      Paint()..color = BilderbuchFarben.fahrzeugFahneMast,
    );
  }

  @override
  bool shouldRepaint(FahrzeugeFeierMalerei oldDelegate) =>
      oldDelegate.fortschritt != fortschritt || oldDelegate.skala != skala;
}
