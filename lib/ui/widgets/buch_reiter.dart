import 'package:material_ui/material_ui.dart';

import '../../app_theme.dart';
import 'hintergrund.dart';
import 'skala.dart';

/// Reiter der Buch-Reiter-Leiste im Stickerbuch (Entwurf 04_stickerbuch):
/// Puzzle, Schätze, Markt, Urkunden.
enum BuchReiter { puzzle, schaetze, markt, urkunden }

/// Buch-Reiter-Leiste (Entwurf 04_stickerbuch): vier Pille-Reiter mit Grafik
/// aus `assets/ui/` (40 dp) und Text in Fredoka 600/26, 64 dp hoch im Entwurf
/// – das Touch-Ziel bleibt nie unter 72 dp. Der aktive Reiter ist Lila gefüllt
/// mit 5 dp Unterrand in Lila-Dunkel, die inaktiven weiß mit Unterrand in
/// Kartenrand und Text in Tinte-2.
///
/// Keys der Touch-Ziele: `touch-buch-puzzle`, `touch-buch-schaetze`,
/// `touch-buch-markt`, `touch-buch-urkunden`.
class BuchReiterLeiste extends StatelessWidget {
  const BuchReiterLeiste({
    super.key,
    required this.aktiv,
    required this.onSelect,
  });

  final BuchReiter aktiv;
  final ValueChanged<BuchReiter> onSelect;

  /// Key-Endung eines Reiters (`touch-<id>`).
  static String idVon(BuchReiter reiter) => switch (reiter) {
    BuchReiter.puzzle => 'buch-puzzle',
    BuchReiter.schaetze => 'buch-schaetze',
    BuchReiter.markt => 'buch-markt',
    BuchReiter.urkunden => 'buch-urkunden',
  };

  /// Text eines Reiters.
  static String textVon(BuchReiter reiter) => switch (reiter) {
    BuchReiter.puzzle => 'Puzzle',
    BuchReiter.schaetze => 'Schätze',
    BuchReiter.markt => 'Markt',
    BuchReiter.urkunden => 'Urkunden',
  };

  /// Grafik eines Reiters (`assets/ui/`): Sticker-Stern, Truhe, Münze,
  /// Gold-Medaille.
  static String bildVon(BuchReiter reiter) => switch (reiter) {
    BuchReiter.puzzle => BilderbuchAssets.stickerStern,
    BuchReiter.schaetze => BilderbuchAssets.truhe,
    BuchReiter.markt => BilderbuchAssets.muenze,
    BuchReiter.urkunden => BilderbuchAssets.ligaGold,
  };

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: BilderbuchMasse.buchReiterAussen * skala,
      ),
      child: Row(
        children: [
          for (final reiter in BuchReiter.values) ...[
            if (reiter != BuchReiter.values.first)
              SizedBox(width: BilderbuchMasse.buchReiterGap * skala),
            Expanded(
              child: _Reiter(
                reiter: reiter,
                aktiv: reiter == aktiv,
                onSelect: onSelect,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Reiter extends StatelessWidget {
  const _Reiter({
    required this.reiter,
    required this.aktiv,
    required this.onSelect,
  });

  final BuchReiter reiter;
  final bool aktiv;
  final ValueChanged<BuchReiter> onSelect;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final hoehe = BilderbuchSkala.touchFuer(
      context,
      BilderbuchMasse.buchReiterHoehe,
    );
    final radius = BorderRadius.circular(hoehe / 2);
    final label = BuchReiterLeiste.textVon(reiter);
    return Semantics(
      button: true,
      selected: aktiv,
      label: label,
      child: Container(
        key: touchKey(BuchReiterLeiste.idVon(reiter)),
        height: hoehe,
        decoration: BoxDecoration(
          color: aktiv ? BilderbuchFarben.lila : BilderbuchFarben.karte,
          borderRadius: radius,
          boxShadow: aktiv ? BilderbuchSchatten.buchReiterAktiv : BilderbuchSchatten.buchReiter,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: () => onSelect(reiter),
            borderRadius: radius,
            splashColor: Colors.white.withValues(alpha: 0.18),
            highlightColor: Colors.transparent,
            child: Padding(
              // Innenabstand 20 wie die Badge-Pille; der Text schrumpft über
              // die FittedBox, wenn der Reiter auf schmalen Bildschirmen
              // nicht für Symbol und Wort reicht.
              padding: EdgeInsets.symmetric(
                horizontal: BilderbuchMasse.badgePadding * skala,
              ),
              child: Row(
                children: [
                  BilderbuchBild(
                    BuchReiterLeiste.bildVon(reiter),
                    breite: BilderbuchMasse.buchReiterIcon * skala,
                    hoehe: BilderbuchMasse.buchReiterIcon * skala,
                  ),
                  SizedBox(width: BilderbuchMasse.buchReiterIconGap * skala),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: skaliertext(
                          context,
                          aktiv
                              ? BilderbuchSchrift.buchReiterAktiv
                              : BilderbuchSchrift.buchReiter,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
