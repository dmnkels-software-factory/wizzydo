import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../../vorlesen/vorlese_meldung.dart';
import '../../../vorlesen/vorlese_steuerung.dart';
import '../../sticker/puzzle_buch_sticker.dart';
import '../../sticker/sticker_katalog.dart';
import '../../sticker/sticker_welt.dart';
import '../../widgets/bild_filter.dart';
import '../../widgets/fortschritts_balken.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/karte.dart';
import '../../widgets/skala.dart';

/// Texte der Fortschritts-Karte (Entwurf 02_puzzle: „Sticker 2 · Teil 2 von
/// 3“); bei vollem Buch der Hinweis aus der bisherigen Anzeige.
class PuzzleFortschrittsTexte {
  PuzzleFortschrittsTexte._();

  static String fuer(int sticker, int teile, {required int von}) =>
      'Sticker $sticker · Teil $teile von $von';

  static const String buchVoll = 'Stickerbuch voll: 5/5';

  /// Der Text gesprochen (AP2): „Sticker 2, Teil 2 von 3“ – der Mittelpunkt
  /// wird zu einer Pause, der Schrägstrich zu „von“.
  static String gesprochen(String text) =>
      text.replaceAll(' · ', ', ').replaceAll('/', ' von ');
}

/// Fortschritts-Karte über dem Brett (Entwurf 02_puzzle): weiße Karte mit
/// dem Sticker des Buchs (76 dp, leicht entsättigt), dem Text „Sticker N ·
/// Teil T von 3“ (Fredoka 600/28) und dem Fortschritts-Balken (Lila-Hell,
/// Gelb-Verlauf) darunter. Rein anzeigend – der Zustand kommt vom Screen.
///
/// AP2 „Vorlesen“: Ihr Text wird beim Erscheinen und bei Änderung gemeldet –
/// als reine Information mit dem niedrigsten Vorrang: Erscheint zugleich die
/// Belohnung („Super gemacht!“), gewinnt deren Lob. Ohne [VorleseScope]
/// (isolierte Tests) passiert nichts.
class PuzzleFortschrittsKarte extends StatelessWidget {
  const PuzzleFortschrittsKarte({
    super.key,
    required this.stickerId,
    required this.teile,
    this.von = 3,
    this.buchVoll = false,
    this.vorlesen = true,
  }) : assert(stickerId >= 1, 'stickerId ist 1-basiert.'),
       assert(teile >= 0 && teile <= von, 'teile muss 0..von sein.');

  /// Nummer des Stickers (1-basiert, wie `StickerSpec.id`).
  final int stickerId;

  /// Teile dieses Stickers 0..[von].
  final int teile;

  /// Teile je Sticker.
  final int von;

  /// Buch vollständig: Text „Stickerbuch voll: 5/5“, Balken voll.
  final bool buchVoll;

  /// Ob die Karte ihren Text der Vorlese-Steuerung meldet (AP2). `false`
  /// meldet nichts – das Puzzle schaltet die Karte stumm, solange die
  /// Belohnung erscheint: Die Karte ändert sich genau beim Lösen, 600 ms
  /// später sagt das Lob der Belohnung den Fortschritt schon selbst
  /// („Super gemacht! Noch 2 Puzzles bis zum Sticker!“).
  final bool vorlesen;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final text = buchVoll
        ? PuzzleFortschrittsTexte.buchVoll
        : PuzzleFortschrittsTexte.fuer(stickerId, teile, von: von);
    final karte = BilderbuchKarte(
      padding: EdgeInsets.symmetric(
        vertical: BilderbuchMasse.fortschrittPaddingVertikal * skala,
        horizontal: BilderbuchMasse.fortschrittPaddingHorizontal * skala,
      ),
      child: Row(
        children: [
          ColorFiltered(
            colorFilter: sattigungsFilter(0.8),
            child: BilderbuchBild(
              _stickerAsset(context),
              breite: BilderbuchMasse.fortschrittSticker * skala,
              hoehe: BilderbuchMasse.fortschrittSticker * skala,
            ),
          ),
          SizedBox(width: BilderbuchMasse.fortschrittGap * skala),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: skaliertext(context, BilderbuchSchrift.fortschritt),
                ),
                SizedBox(height: BilderbuchMasse.fortschrittTextGap * skala),
                FortschrittsBalken(
                  wert: buchVoll ? 1 : teile / von,
                  flaeche: BilderbuchFarben.fortschrittsBalken,
                  semantics: 'Fortschritt Teil $teile von $von',
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: BilderbuchMasse.fortschrittAussen * skala,
      ),
      child: vorlesen
          ? VorleseMeldung(
              text: PuzzleFortschrittsTexte.gesprochen(text),
              art: VorleseArt.info,
              child: karte,
            )
          : karte,
    );
  }

  /// Asset-Pfad des aktuellen Puzzle-Stickers: folgt der gewählten Sticker-Welt
  /// im 15-Slot-Katalog (Slots 0..4, Kriterien 6 & 11); ohne Scope bleibt das
  /// bisherige Puzzle-Buch-Motiv.
  String _stickerAsset(BuildContext context) {
    final welt = StickerWeltScope.weltVon(context);
    if (welt != null) {
      return StickerKatalog.puzzleStickerFuer(stickerId, welt);
    }
    return puzzleBuchStickerAsset(stickerId);
  }
}
