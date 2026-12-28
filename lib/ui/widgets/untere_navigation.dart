import 'package:material_ui/material_ui.dart';

import '../../app_theme.dart';
import 'skala.dart';

/// Reiter der unteren Navigation: Spielen (Home) und Stickerbuch.
enum BilderbuchReiter { spielen, buch }

/// Untere Navigation (Konvention „Untere Navigation“): weißes Panel (92 %
/// Deckkraft), oben gerundet (40), Reiter 104 dp hoch, Radius 30, Fredoka
/// 600/30, Symbol 58 dp. Der aktive Reiter ist Lila gefüllt mit 7 dp
/// Unterrand in Lila-Dunkel, der inaktive zeigt Tinte-2.
///
/// Keys der Touch-Ziele: `touch-nav-spielen`, `touch-nav-buch`; mindestens
/// 72 dp hoch, auch auf kleinen Bildschirmen.
class UntereNavigation extends StatelessWidget {
  const UntereNavigation({
    super.key,
    required this.aktiv,
    required this.onSelect,
  });

  final BilderbuchReiter aktiv;
  final ValueChanged<BilderbuchReiter> onSelect;

  /// Höhe des Panels im Maßstab des Kontexts – für Platzhalter, die den
  /// Layoutfluss halten, wenn das Panel ausgeblendet ist (Belohnung 03).
  static double hoehe(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    return (BilderbuchMasse.navPaddingOben + BilderbuchMasse.navPaddingUnten) *
            skala +
        BilderbuchSkala.touchFuer(context, BilderbuchMasse.navReiterHoehe);
  }

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    return Container(
      decoration: BoxDecoration(
        color: BilderbuchFarben.karte.withValues(alpha: 0.92),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(BilderbuchRadien.navPanel * skala),
        ),
        boxShadow: BilderbuchSchatten.navPanel,
      ),
      padding: EdgeInsets.fromLTRB(
        BilderbuchMasse.navPaddingHorizontal * skala,
        BilderbuchMasse.navPaddingOben * skala,
        BilderbuchMasse.navPaddingHorizontal * skala,
        BilderbuchMasse.navPaddingUnten * skala,
      ),
      child: Row(
        children: [
          Expanded(
            child: _Reiter(
              reiter: BilderbuchReiter.spielen,
              aktiv: aktiv == BilderbuchReiter.spielen,
              onSelect: onSelect,
            ),
          ),
          SizedBox(width: BilderbuchMasse.navGap * skala),
          Expanded(
            child: _Reiter(
              reiter: BilderbuchReiter.buch,
              aktiv: aktiv == BilderbuchReiter.buch,
              onSelect: onSelect,
            ),
          ),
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

  final BilderbuchReiter reiter;
  final bool aktiv;
  final ValueChanged<BilderbuchReiter> onSelect;

  String get _id => switch (reiter) {
    BilderbuchReiter.spielen => 'nav-spielen',
    BilderbuchReiter.buch => 'nav-buch',
  };

  String get _label => switch (reiter) {
    BilderbuchReiter.spielen => 'Spielen',
    BilderbuchReiter.buch => 'Stickerbuch',
  };

  IconData get _icon => switch (reiter) {
    BilderbuchReiter.spielen => Icons.extension,
    BilderbuchReiter.buch => Icons.auto_stories,
  };

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final hoehe = BilderbuchSkala.touchFuer(
      context,
      BilderbuchMasse.navReiterHoehe,
    );
    final radius = BorderRadius.circular(BilderbuchRadien.navReiter * skala);
    final farbe = aktiv ? BilderbuchFarben.karte : BilderbuchFarben.ink2;
    final stil = skaliertext(
      context,
      aktiv ? BilderbuchSchrift.navAktiv : BilderbuchSchrift.nav,
    );
    return Semantics(
      button: true,
      selected: aktiv,
      label: _label,
      child: Container(
        key: touchKey(_id),
        height: hoehe,
        decoration: BoxDecoration(
          color: aktiv ? BilderbuchFarben.lila : Colors.transparent,
          borderRadius: radius,
          boxShadow: aktiv ? BilderbuchSchatten.navAktiv : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: () => onSelect(reiter),
            borderRadius: radius,
            splashColor: Colors.white.withValues(alpha: 0.18),
            highlightColor: Colors.transparent,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(_icon, size: BilderbuchMasse.navIcon * skala, color: farbe),
                SizedBox(width: 14 * skala),
                Flexible(
                  child: Text(
                    _label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: stil,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
