import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../../../app_theme.dart';
import '../../../vorlesen/vorlese_meldung.dart';
import '../../../vorlesen/vorlese_steuerung.dart';
import '../../../vorlesen/vorlese_texte.dart';
import '../../sticker/puzzle_buch_sticker.dart';
import '../../sticker/sticker_katalog.dart';
import '../../sticker/sticker_welt.dart';
import '../../widgets/badge.dart';
import '../../widgets/bonbon_knopf.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/karte.dart';
import '../../widgets/skala.dart';
import '../../widgets/teile_balken.dart';

/// Texte der Belohnung (Entwurf 03_puzzle_geschafft).
class PuzzleBelohnungTexte {
  PuzzleBelohnungTexte._();

  static const String titel = 'Super gemacht!';
  static const String stickerKomplett = 'Sticker komplett!';
  static const String buchVollText = 'Alle Sticker gesammelt!';
  static const String weiter = 'Weiter';

  /// Zeile unter den Teile-Balken: „Sticker komplett!“ beim dritten Teil,
  /// sonst wie viele Puzzles noch bis zum Sticker fehlen.
  static String zeile(int teile, {required int von, required bool buchVoll}) {
    if (buchVoll) return buchVollText;
    if (teile >= von) return stickerKomplett;
    final rest = von - teile;
    return 'Noch $rest Puzzle${rest == 1 ? '' : 's'} bis zum Sticker!';
  }
}

/// Belohnung nach einem gelösten Puzzle (Entwurf 03_puzzle_geschafft): eine
/// weiße Karte (Radius 48, 80 dp von den Seiten, 250 dp von oben) mit
/// „Super gemacht!“, dem großen Sticker (300 dp) auf einem Lichtschein, drei
/// Teile-Balken, der Zeile darunter („Sticker komplett!“ bzw. „Noch N Puzzles
/// bis zum Sticker!“), dem Badge „+1“ (Stern) und dem Mint-Knopf „Weiter →“
/// (Pfeil hinter dem Text).
///
/// Das Badge „+10 Punkte“ des Entwurfs entfällt (Issue 5): Es gibt keine
/// Punkte-Anzeige, und die Belohnung verspricht nur, was es gibt – „+1“ ist
/// der Stern, den `registerSolvedPuzzle()` tatsächlich auf den Stern-Zähler
/// oben (`xp`) addiert.
///
/// Das Widget füllt den ganzen Screen: Es hält die Eingaben vom Spiel dahinter
/// fern und lässt Kopfleiste und Fortschritts-Karte sichtbar (Entwurf).
///
/// AP2 „Vorlesen“: Die Belohnung meldet beim Erscheinen ihren Satz („Super
/// gemacht! Noch 2 Puzzles bis zum Sticker!“) der Vorlese-Steuerung – als Lob,
/// es hat Vorrang vor der Fortschritts-Karte darunter. Ohne [VorleseScope]
/// (isolierte Tests) passiert nichts.
class PuzzleBelohnung extends StatelessWidget {
  const PuzzleBelohnung({
    super.key,
    required this.stickerId,
    required this.teile,
    required this.onWeiter,
    this.von = 3,
    this.buchVoll = false,
    this.animate = true,
  }) : assert(stickerId >= 1, 'stickerId ist 1-basiert.'),
       assert(teile >= 1 && teile <= von, 'teile muss 1..von sein.');

  /// Nummer des Stickers, der gerade das Teil bekommen hat (1-basiert).
  final int stickerId;

  /// Teile dieses Stickers nach dem Lösen: 1..[von].
  final int teile;

  /// Teile je Sticker.
  final int von;

  /// Ob das Buch damit voll ist (5/5) – die Zeile passt sich an.
  final bool buchVoll;

  final VoidCallback onWeiter;

  /// Kurzes Einblenden der Karte (Skalierung); in Tests abschaltbar.
  final bool animate;

  bool get stickerKomplett => teile >= von;

  /// Die Belohnung als gesprochener Satz: Titel und Zeile, z. B. „Super
  /// gemacht! Noch 2 Puzzles bis zum Sticker!“.
  String get vorleseText => saetzeVerbinden(<String>[
    PuzzleBelohnungTexte.titel,
    PuzzleBelohnungTexte.zeile(teile, von: von, buchVoll: buchVoll),
  ]);

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    return VorleseMeldung(
      text: vorleseText,
      art: VorleseArt.lob,
      child: Semantics(
        container: true,
        label:
            'Belohnung: Sticker $stickerId, Teil $teile von $von'
            '${stickerKomplett ? ', Sticker komplett' : ''}',
        child: LayoutBuilder(
          builder: (context, constraints) {
            final breite =
                constraints.maxWidth -
                2 * BilderbuchMasse.belohnungSeiten * skala;
            return Stack(
              children: [
                // Fläche des Screens: nimmt die Eingaben an, damit das Spiel
                // dahinter während der Belohnung nicht mehr reagiert.
                const Positioned.fill(
                  child: ColoredBox(color: BilderbuchFarben.durchsichtig),
                ),
                Positioned.fill(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: breite,
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: BilderbuchMasse.belohnungOben * skala,
                        ),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            begin: animate ? 0.86 : 1,
                            end: 1,
                          ),
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutBack,
                          builder: (context, t, child) =>
                              Transform.scale(scale: t, child: child),
                          child: _karte(context),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _karte(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final buehne = BilderbuchMasse.belohnungBuehne * skala;
    return BilderbuchKarte(
      radius: BilderbuchRadien.overlay,
      padding: EdgeInsets.fromLTRB(
        BilderbuchMasse.belohnungPaddingHorizontal * skala,
        BilderbuchMasse.belohnungPaddingOben * skala,
        BilderbuchMasse.belohnungPaddingHorizontal * skala,
        BilderbuchMasse.belohnungPaddingUnten * skala,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            PuzzleBelohnungTexte.titel,
            textAlign: TextAlign.center,
            style: skaliertext(context, BilderbuchSchrift.belohnungTitel),
          ),
          SizedBox(height: BilderbuchMasse.belohnungBuehneOben * skala),
          SizedBox(
            width: buehne,
            height: buehne,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Lichtschein hinter dem Sticker: radial von Warmgelb nach
                // transparent (Entwurf `.ov` Sticker-Bühne).
                Container(
                  width: buehne,
                  height: buehne,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        BilderbuchFarben.scheinVon,
                        BilderbuchFarben.scheinBis,
                      ],
                      stops: [0, 0.7],
                    ),
                  ),
                ),
                BilderbuchBild(
                  _stickerAsset(context),
                  breite: BilderbuchMasse.belohnungSticker * skala,
                  hoehe: BilderbuchMasse.belohnungSticker * skala,
                ),
              ],
            ),
          ),
          SizedBox(height: BilderbuchMasse.belohnungBuehneUnten * skala),
          TeileBalken(teile: teile, von: von),
          SizedBox(height: BilderbuchMasse.belohnungTextGap * skala),
          Text(
            PuzzleBelohnungTexte.zeile(teile, von: von, buchVoll: buchVoll),
            textAlign: TextAlign.center,
            style: skaliertext(context, BilderbuchSchrift.belohnungText),
          ),
          SizedBox(height: BilderbuchMasse.belohnungBadgeOben * skala),
          // Nur „+1“ mit Stern – genau das, was der Zähler oben bekommt. Ein
          // „+10 Punkte“-Badge gab es nicht zur Anzeige (Issue 5).
          const BilderbuchBadge(
            text: '+1',
            bild: BilderbuchAssets.stern,
            farbe: BadgeFarbe.gelb,
          ),
          SizedBox(height: BilderbuchMasse.belohnungBadgeUnten * skala),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: BilderbuchMasse.belohnungKnopfInnen * skala,
            ),
            child: BonbonKnopf(
              id: 'weiter',
              label: PuzzleBelohnungTexte.weiter,
              // Entwurf 03: „Weiter →“ – der Pfeil steht hinter dem Text.
              iconHinten: Icons.arrow_forward,
              farbe: BonbonFarbe.mint,
              onTap: onWeiter,
            ),
          ),
        ],
      ),
    );
  }

  /// Asset-Pfad des belohnten Stickers: folgt der gewählten Sticker-Welt im
  /// 15-Slot-Katalog (Slots 0..4, Kriterien 6 & 11); ohne Scope bleibt das
  /// bisherige Puzzle-Buch-Motiv.
  String _stickerAsset(BuildContext context) {
    final welt = StickerWeltScope.weltVon(context);
    if (welt != null) {
      return StickerKatalog.puzzleStickerFuer(stickerId, welt);
    }
    return puzzleBuchStickerAsset(stickerId);
  }
}
