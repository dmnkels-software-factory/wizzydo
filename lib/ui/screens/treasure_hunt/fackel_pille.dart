import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../widgets/bild_filter.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/skala.dart';
import 'schatz_keys.dart';
import 'schatz_slots.dart';

/// Fackel-Pille der Kopfleiste (Entwurf 05_schatzsuche): weiße Pille wie die
/// Zähler (60 hoch) mit einer Flamme je Truhe der Runde – 34 breit, Abstand 4,
/// Innenabstand 18; geöffnete Truhen brennen (Farbe), die restlichen sind grau
/// mit 40 % Deckkraft. Sie zeigt den Truhen-Fortschritt („Truhe 5 von 6“),
/// keine Uhr.
///
/// Issue #11 AP2: Brennen tut eine Flamme erst, wenn der Edelstein der neuen
/// Truhe angekommen ist – [brennend] ist die Zahl der brennenden Flammen und
/// liegt während des Flugs um 1 hinter [offen] (das Semantik-Label liest weiter
/// [offen]). Jede Flamme trägt den Key `SchatzKeys.fackel(index)` und, für
/// die Zielmessung des Edelsteins, den GlobalKey [fackelKeys]`[index]`. Die
/// neu entzündete Flamme ([pulsIndex]) wird einmal kurz größer
/// (`SchatzSlots.fackelPuls(puls)`, 1 → 1,5 → 1).
class FackelPille extends StatelessWidget {
  const FackelPille({
    super.key,
    required this.anzahl,
    required this.offen,
    int? brennend,
    this.fackelKeys = const <GlobalKey>[],
    this.pulsIndex,
    this.puls = 1,
  }) : assert(offen >= 0, 'offen ist nie negativ.'),
       assert(
         brennend == null || (brennend >= 0 && brennend <= offen),
         'brennend liegt zwischen 0 und offen.',
       ),
       brennend = brennend ?? offen;

  /// Zahl der Truhen der Runde.
  final int anzahl;

  /// Bereits geöffnete Truhen (für das Semantik-Label).
  final int offen;

  /// Zahl der brennenden Flammen (Standard: [offen]); während des
  /// Edelsteinflugs eine weniger.
  final int brennend;

  /// GlobalKeys je Flamme (Index = Truhe) – der Screen misst damit die Mitte
  /// der neuen Flamme als Ziel des Edelsteins; leer oder kürzer: ohne Key.
  final List<GlobalKey> fackelKeys;

  /// Index der Flamme, die gerade pulsiert (`null` = keine).
  final int? pulsIndex;

  /// Fortschritt des Puls (0 = eben entzündet, 1 = zu Ende).
  final double puls;

  /// Bildverhältnis der Flamme (`flamme.png`, 512 × 683).
  static const double fackelVerhaeltnis = 683 / 512;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final h = BilderbuchMasse.zaehlerHoehe * skala;
    final breite = BilderbuchMasse.fackelBreite * skala;
    Widget flamme(int i) {
      final bild = BilderbuchBild(
        BilderbuchAssets.flamme,
        breite: breite,
        hoehe: breite * fackelVerhaeltnis,
      );
      // Verloschen: grau (Sättigung 0) und blass (40 % Deckkraft).
      final verloschen = Opacity(
        opacity: BilderbuchMasse.fackelAusDeckkraft,
        child: ColorFiltered(colorFilter: sattigungsFilter(0), child: bild),
      );
      return Transform.scale(
        key: SchatzKeys.fackel(i),
        scale: i == pulsIndex ? SchatzSlots.fackelPuls(puls) : 1,
        child: KeyedSubtree(
          key: i < fackelKeys.length ? fackelKeys[i] : null,
          child: i < brennend ? bild : verloschen,
        ),
      );
    }

    return Semantics(
      label: 'Truhe ${offen < anzahl ? offen + 1 : anzahl} von $anzahl',
      child: Container(
        key: const ValueKey<String>('schatz-fackeln'),
        height: h,
        padding: EdgeInsets.symmetric(
          horizontal: BilderbuchMasse.fackelPillePadding * skala,
        ),
        decoration: BoxDecoration(
          color: BilderbuchFarben.karte,
          borderRadius: BorderRadius.circular(h / 2),
          boxShadow: BilderbuchSchatten.zaehler,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < anzahl; i++) ...[
              if (i > 0) SizedBox(width: BilderbuchMasse.fackelGap * skala),
              flamme(i),
            ],
          ],
        ),
      ),
    );
  }
}
