import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons, InkWell, Material;

import '../../app_theme.dart';
import '../../stickerbuch/stickerbuch_design.dart';
import '../../stickerbuch/stickerbuch_keys.dart';
import 'karte.dart';
import 'skala.dart';

/// Kopfzeile des Welt-Stickerbuchs (Issue #38 AP2, Entwurf Abschnitt 4):
/// Zurück-Knopf (≥ 72 × 72 dp), der Fortschritt als 15 Sterne ohne Ziffern,
/// bei vollem Buch (15/15) der Gold-Knopf zum erneuten Ansehen der „Buch
/// voll“-Feier und der Lautsprecher-Knopf (Tippen schaltet den Ton, langes
/// Drücken öffnet die Erwachsenen-Sperre und hinter ihr den Eltern-Bereich,
/// Issue #85 AP2).
///
/// Außenabstand und Knopfgröße entsprechen der [Kopfleiste] der anderen
/// Bereiche, damit der Lautsprecher an derselben Stelle liegt wie auf dem
/// Home-Screen und im Puzzle.
class WeltBuchKopfzeile extends StatelessWidget {
  const WeltBuchKopfzeile({
    super.key,
    required this.design,
    required this.freigeschaltet,
    required this.gesamt,
    required this.buchVoll,
    required this.onZurueck,
    required this.onFeier,
    required this.onTon,
    required this.onTonLang,
    required this.tonAn,
  });

  final StickerBuchDesign design;
  final int freigeschaltet;
  final int gesamt;
  final bool buchVoll;
  final VoidCallback? onZurueck;
  final VoidCallback? onFeier;
  final VoidCallback? onTon;
  final VoidCallback? onTonLang;
  final bool tonAn;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final rand = BilderbuchMasse.kopfPadding * skala;
    final abstand = math.max(10.0, BilderbuchMasse.kopfGap * skala);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        rand,
        rand,
        rand,
        math.max(4.0, 8.0 * skala),
      ),
      child: Row(
        children: [
          if (onZurueck != null) ...[
            RunderKnopf(
              id: 'zurueck',
              icon: Icons.arrow_back_rounded,
              semantics: 'Zurück',
              onTap: onZurueck,
            ),
            SizedBox(width: abstand),
          ],
          Expanded(
            child: _WeltFortschrittsSterne(
              design: design,
              freigeschaltet: freigeschaltet,
              gesamt: gesamt,
            ),
          ),
          if (buchVoll && onFeier != null) ...[
            SizedBox(width: abstand),
            _FeierWiederholenKnopf(design: design, onTap: onFeier!),
          ],
          if (onTon != null) ...[
            SizedBox(width: abstand),
            RunderKnopf(
              id: 'ton',
              icon: tonAn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              semantics: tonAn ? 'Ton ausschalten' : 'Ton einschalten',
              onTap: onTon,
              onLongPress: onTonLang,
              // Issue #85 AP2: dezentes Schloss als Hinweis auf den
              // Eltern-Einstieg hinter der Sperre (Entwurf Abschnitt 4).
              schlossHinweis: onTonLang != null,
            ),
          ],
        ],
      ),
    );
  }
}

/// Fortschritts-Pille als 15 Sterne/Punkte ohne Ziffern (Entwurf Abschnitt 4).
class _WeltFortschrittsSterne extends StatelessWidget {
  const _WeltFortschrittsSterne({
    required this.design,
    required this.freigeschaltet,
    required this.gesamt,
  });

  final StickerBuchDesign design;
  final int freigeschaltet;
  final int gesamt;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final sternGroesse = (26.0 * skala).clamp(16.0, 28.0);
    return Semantics(
      key: StickerbuchKeys.fortschrittSterne,
      container: true,
      label: '$freigeschaltet von $gesamt Stickern',
      child: ExcludeSemantics(
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: math.max(10.0, 16.0 * skala),
            vertical: math.max(8.0, 12.0 * skala),
          ),
          decoration: BoxDecoration(
            color: design.slotOffenFarbe.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(
              BilderbuchRadien.weltBuchFortschritt * skala,
            ),
            border: Border.all(
              color: design.rahmenFarbe.withValues(alpha: 0.7),
              width: math.max(1.5, 2.0 * skala),
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < gesamt; i++) ...[
                  if (i > 0) SizedBox(width: (4.0 * skala).clamp(2.0, 5.0)),
                  Icon(
                    i < freigeschaltet
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: sternGroesse,
                    color: i < freigeschaltet
                        ? design.sternAktivFarbe
                        : design.sternInaktivFarbe,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Runder Gold-Knopf (≥ 72 × 72 dp) zum erneuten Ansehen der „Buch voll“-Feier.
class _FeierWiederholenKnopf extends StatelessWidget {
  const _FeierWiederholenKnopf({required this.design, required this.onTap});

  final StickerBuchDesign design;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final groesse = BilderbuchSkala.touchFuer(context, BilderbuchMasse.rund);
    return Semantics(
      container: true,
      button: true,
      label: 'Buch-voll-Feier ansehen',
      child: Container(
        key: StickerbuchKeys.feierKnopf,
        width: groesse,
        height: groesse,
        decoration: BoxDecoration(
          color: design.rahmenFarbe,
          shape: BoxShape.circle,
          boxShadow: BilderbuchSchatten.rund,
        ),
        child: Material(
          color: BilderbuchFarben.durchsichtig,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Center(
              child: Icon(
                Icons.celebration_rounded,
                size: BilderbuchMasse.rundIcon * skala,
                color: BilderbuchFarben.karte,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
