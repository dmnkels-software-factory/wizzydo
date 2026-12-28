import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../../app_theme.dart';
import '../../mathe/lernstand.dart';
import 'karte.dart';
import 'skala.dart';

/// Symbole der Kopfleiste (Material-Icons; Konvention: keine neuen Grafiken).
const IconData _iconZurueck = Icons.chevron_left;
const IconData _iconTonAn = Icons.volume_up;
const IconData _iconTonAus = Icons.volume_off;

/// Icon der Einstiegsstufe (AP5, Entwurf Gestaltung): 10 Punkte in
/// 2×5-Anordnung – fünf nebeneinander, zwei Reihen untereinander – in Lila,
/// in der Kante der Pillen-Grafik (44 dp). Gemalt aus Kreisen, kein Asset.
class _PunkteIcon extends StatelessWidget {
  const _PunkteIcon();

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final kante = BilderbuchMasse.zaehlerIcon * skala;
    const reihen = 2;
    const spalten = 5;
    const abstand = 2.0;
    final punkt = (kante - (spalten - 1) * abstand * skala) / spalten;
    final reihenAbstand = (kante - reihen * punkt) / (reihen + 1);
    final punktForm = BoxDecoration(
      color: BilderbuchFarben.lila,
      shape: BoxShape.circle,
    );
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var reihe = 0; reihe < reihen; reihe++) ...[
            if (reihe > 0) SizedBox(height: reihenAbstand),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var spalte = 0; spalte < spalten; spalte++) ...[
                  if (spalte > 0) SizedBox(width: abstand * skala),
                  Container(width: punkt, height: punkt, decoration: punktForm),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Zeile in Entwurfshöhe ([hoehe]), deren Inhalt unten herausragen darf und
/// dort antippbar bleibt.
///
/// Die Kopfleiste belegt im Entwurf 28 + 72 px (im Maßstab). Auf dem
/// Fire HD 10 (Maßstab 0,75) sind das 75 dp – ihre Touch-Knöpfe bleiben aber
/// 72 dp und reichen damit 18 dp unter die Leiste. `RenderBox.hitTest`
/// antwortet für Punkte außerhalb der eigenen Box mit falsch, der Inhalt
/// wäre dort nicht antippbar; diese Box reicht den Treffer an ihr Kind
/// weiter, solange das ihn selbst annimmt.
class _LeisteInEntwurfshoehe extends SingleChildRenderObjectWidget {
  const _LeisteInEntwurfshoehe({required this.hoehe, required super.child});

  /// Höhe der Leiste in dp – der Platz, den sie im Bildschirm belegt.
  final double hoehe;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLeisteInEntwurfshoehe(hoehe: hoehe);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderLeisteInEntwurfshoehe renderObject,
  ) {
    renderObject.hoehe = hoehe;
  }
}

class _RenderLeisteInEntwurfshoehe extends RenderProxyBox {
  _RenderLeisteInEntwurfshoehe({required this.hoehe, RenderBox? child})
    : super(child);

  /// Höhe der Leiste: der Platz, den sie belegt; der Inhalt darf höher sein.
  double hoehe;

  @override
  void performLayout() {
    final kind = child;
    if (kind == null) {
      size = constraints.constrain(Size(0, hoehe));
      return;
    }
    kind.layout(constraints, parentUsesSize: true);
    size = constraints.constrain(Size(kind.size.width, hoehe));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final kind = child;
    final breite = kind == null ? 0.0 : kind.getDryLayout(constraints).width;
    return constraints.constrain(Size(breite, hoehe));
  }

  @override
  double computeMinIntrinsicHeight(double width) => hoehe;

  @override
  double computeMaxIntrinsicHeight(double width) => hoehe;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    // Ohne die übliche Bounds-Kontrolle: das Kind ragt unten heraus.
    if (hitTestChildren(result, position: position) || hitTestSelf(position)) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
    return false;
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DoubleProperty('hoehe', hoehe));
  }
}

/// Kopfleiste (Konvention „Kopfleiste“): runder weißer Zurück-Knopf (72 dp)
/// links, daneben optional der Screen-Titel (Fredoka 700/40), rechts die
/// Zähler-Pillen Stern und Münze sowie der Lautsprecher-Knopf.
///
/// Auf dem Home ersetzt die Stufen-Pille (Wizzy + „Stufe N“) den Zurück-
/// Knopf. In der Einstiegsstufe für Vorschulkinder (Stufe 0, AP5) zeigt die
/// Pille „Zählen bis 10“ mit 10 Punkten in 2×5-Anordnung statt Wizzys –
/// gleiche Form und Farbe wie die Stufen-Pille. Ohne Zurück-Aktion und ohne
/// Stufe (Puzzeln, 02_puzzle) bleibt links
/// Platz frei – der Weg zurück führt dort über die untere Navigation.
/// Zähler, deren Wert `null` ist, erscheinen nicht.
///
/// Die Schatzsuche (05_schatzsuche) setzt statt Titels und Zählern die
/// Fackel-Pille als [mitte] zwischen Zurück-Knopf und Lautsprecher; über
/// [zurueckKey] bekommt der Zurück-Knopf einen zusätzlichen Key des Aufrufers
/// (bestehende Tests bleiben stabil). Über [titelFarbe] färbt ein Screen auf
/// dunklem Grund den Titel um (Ligen, 08_ligen: weiß auf der Arena). Über
/// [entwurfsHoehe] belegt die Leiste nur die Entwurfshöhe (Außenabstand +
/// Knopf im Maßstab): Die Knöpfe behalten 72 dp und ragen auf kleinen
/// Geräten unten heraus – in den freien Rand neben der Grafik darunter –,
/// bleiben dort aber antippbar.
class Kopfleiste extends StatelessWidget {
  const Kopfleiste({
    super.key,
    this.titel,
    this.onZurueck,
    this.stufe,
    this.sterne,
    this.muenzen,
    this.onTon,
    this.onTonLang,
    this.tonAn = true,
    this.unten = 0,
    this.mitte,
    this.zurueckKey,
    this.titelFarbe,
    this.entwurfsHoehe = false,
  });

  /// Screen-Titel neben dem Zurück-Knopf.
  final String? titel;

  /// Zurück-Aktion; `null` auf dem Home (dort zeigt die Stufen-Pille) und im
  /// Puzzeln (dort nichts).
  final VoidCallback? onZurueck;

  /// Eigener Baustein zwischen Zurück-Knopf/Titel und dem freien Platz (z. B.
  /// die Fackel-Pille der Schatzsuche).
  final Widget? mitte;

  /// Zusätzlicher Key um den Zurück-Knopf (derselbe Platz wie der Knopf).
  final Key? zurueckKey;

  /// Farbe des Titels (Standard: Tinte); `null` lässt [BilderbuchSchrift.titel].
  final Color? titelFarbe;

  /// Stufe für die Stufen-Pille („Stufe N“; 0 = Einstiegsstufe für
  /// Vorschulkinder, „Zählen bis 10“).
  final int? stufe;

  /// Stern-Zähler (XP); `null` blendet die Pille aus.
  final int? sterne;

  /// Münz-Zähler; `null` blendet die Pille aus.
  final int? muenzen;

  /// Lautsprecher-Knopf: Tippen schaltet den Ton; `null` blendet ihn aus.
  final VoidCallback? onTon;

  /// Langes Drücken auf den Lautsprecher-Knopf: öffnet die Erwachsenen-Sperre
  /// und hinter ihr den Eltern-Bereich (Issue #85 AP2); der Knopf trägt dann
  /// den Schloss-Hinweis.
  final VoidCallback? onTonLang;

  /// Ton an (Lautsprecher mit Wellen) oder aus (durchgestrichen).
  final bool tonAn;

  /// Zusätzlicher Abstand unter der Leiste in dp (wird skaliert).
  final double unten;

  /// Die Leiste belegt nur die Entwurfshöhe (Außenabstand + runder Knopf im
  /// Maßstab, Standard `false` = Höhe des Inhalts). Für Screens, deren
  /// Entwurf keinen freien Raum unter dem Inhalt lässt (Ligen, 08_ligen):
  /// Dort drängten die 72-dp-Knöpfe auf dem Fire HD 10 den Inhalt 18 dp in
  /// Wizzys Sprechblase.
  final bool entwurfsHoehe;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final Widget? links = onZurueck != null
        ? KeyedSubtree(
            key: zurueckKey,
            child: RunderKnopf(
              id: 'zurueck',
              icon: _iconZurueck,
              semantics: 'Zurück',
              onTap: onZurueck,
            ),
          )
        : stufe == null
        ? null
        : stufe! <= Lernstand.einstiegsStufe
        ? ZaehlerPille(
            icon: const _PunkteIcon(),
            text: Lernstand.stufenName(stufe!),
            paddingLinks: 8,
            semantics: Lernstand.stufenName(stufe!),
          )
        : ZaehlerPille(
            bild: BilderbuchAssets.wizzy,
            text: 'Stufe $stufe',
            paddingLinks: 8,
            semantics: 'Stufe $stufe',
          );
    final iconTon = tonAn ? _iconTonAn : _iconTonAus;
    // Steht die Stufen-Pille allein links (Home), füllt sie den Platz bis zu
    // den Zählern und schrumpft als Ganzes, wenn die Reihe sonst überliefe
    // („Zählen bis 10“ ist breiter als „Stufe N“) – die Knöpfe und Zähler
    // rechts behalten ihre Größe.
    final bool stufenPilleAllein =
        onZurueck == null && stufe != null && titel == null && mitte == null;
    final Widget leiste = Padding(
      padding: EdgeInsets.fromLTRB(
        BilderbuchMasse.kopfPadding * skala,
        BilderbuchMasse.kopfPadding * skala,
        BilderbuchMasse.kopfPadding * skala,
        unten * skala,
      ),
      child: Row(
        children: [
          if (stufenPilleAllein)
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: links!,
                ),
              ),
            )
          else ...[
            ?links,
            if (mitte != null) ...[
              SizedBox(width: BilderbuchMasse.kopfGap * skala),
              mitte!,
            ],
            if (titel != null) ...[
              SizedBox(width: BilderbuchMasse.kopfGap * skala),
              // Der Titel füllt den Platz bis zu den Zählern (wie im Entwurf
              // 04_stickerbuch „Mein Stickerbuch“ links, Pillen rechts); nur
              // wenn er dort nicht passt, kürzt er mit Auslassung.
              Expanded(
                child: Text(
                  titel!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: skaliertext(
                    context,
                    titelFarbe == null
                        ? BilderbuchSchrift.titel
                        : BilderbuchSchrift.titel.copyWith(color: titelFarbe),
                  ),
                ),
              ),
            ] else
              const Spacer(),
          ],
          if (sterne != null) ...[
            ZaehlerPille(
              bild: BilderbuchAssets.stern,
              text: '$sterne',
              semantics: '$sterne Sterne',
            ),
            SizedBox(width: BilderbuchMasse.kopfGap * skala),
          ],
          if (muenzen != null) ...[
            ZaehlerPille(
              bild: BilderbuchAssets.muenze,
              text: '$muenzen',
              semantics: '$muenzen Münzen',
            ),
            SizedBox(width: BilderbuchMasse.kopfGap * skala),
          ],
          if (onTon != null)
            RunderKnopf(
              id: 'ton',
              icon: iconTon,
              semantics: tonAn ? 'Ton ausschalten' : 'Ton einschalten',
              onTap: onTon,
              onLongPress: onTonLang,
              // Issue #85 AP2: dezentes Schloss als Hinweis auf den
              // Eltern-Einstieg hinter der Sperre (Entwurf Abschnitt 4).
              schlossHinweis: onTonLang != null,
            ),
        ],
      ),
    );
    if (!entwurfsHoehe) return leiste;
    return _LeisteInEntwurfshoehe(
      hoehe:
          (BilderbuchMasse.kopfPadding + BilderbuchMasse.rund + unten) * skala,
      child: leiste,
    );
  }
}
