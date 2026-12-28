import 'dart:math' as math;

import 'package:flutter/rendering.dart' show PaintingContext, RenderProxyBox;
import 'package:material_ui/material_ui.dart';

import '../../../app_theme.dart';
import '../../sticker/sticker_katalog.dart';
import '../../sticker/sticker_welt.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/ink_flaeche.dart';
import '../../widgets/skala.dart';
import '../../widgets/wizzy_sprechblase.dart';
import 'sticker_welten_keys.dart';

/// Texte der Sticker-Welt-Auswahl (Entwurf 12_sticker_welten).
class StickerWeltenTexte {
  StickerWeltenTexte._();

  static const String frage = 'Welche Sticker möchtest du sammeln?';
  static const String hinweis = 'Später änderbar unter „Für Eltern“';
}

/// Auswahl der Sticker-Welt beim ersten Start (Entwurf 12_sticker_welten):
/// Wiese, Wizzy mit der Frage „Welche Sticker möchtest du sammeln?“, zwei
/// große Karten – Prinzessinnen (Rosa → Lila) und Fahrzeuge (Hellblau →
/// Blau) – jeweils mit vier Stickern der Welt, dem Titel und einem runden
/// weißen Pfeil-Knopf; darunter der Hinweis „Später änderbar unter „Für
/// Eltern““. Ein Tipp auf eine Karte wählt die Welt ([onWahl]) und speichert
/// sie dauerhaft; der Screen verschwindet mit der Wahl.
///
/// Die ganze Karte ist das Touch-Ziel (Key `touch-sticker-welt-<Schlüssel>`,
/// weit über 72 dp). Bei kleinerem als dem Entwurfsmaß scrollt der Inhalt.
class StickerWeltenScreen extends StatelessWidget {
  const StickerWeltenScreen({super.key, required this.onWahl, this.onSprechen});

  /// Wahl einer Welt (speichert und beendet die Auswahl).
  final ValueChanged<StickerWelt> onWahl;

  /// „Tippen wiederholt die Ansage“ der Sprechblase; `null` = ohne Echo.
  final VoidCallback? onSprechen;

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    return BilderbuchHintergrund(
      bild: BilderbuchAssets.bgWiese,
      child: Scaffold(
        key: StickerWeltenKeys.screen,
        backgroundColor: BilderbuchFarben.durchsichtig,
        body: SingleChildScrollView(
          padding: EdgeInsets.only(top: BilderbuchMasse.weltenOben * s),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Die Wizzy-Zeile bringt ihren seitlichen Innenabstand selbst
              // (34, wie im Entwurf `padding:0 34px`) – kein zweites Padding
              // drum herum, sonst beginnt Wizzy bei 68 und die Blase endet
              // 34 zu früh.
              WizzySprechblase(
                text: StickerWeltenTexte.frage,
                hoehe: BilderbuchMasse.weltenWizzyHoehe,
                id: 'sticker-welten',
                blaseKey: StickerWeltenKeys.frage,
                onSprechen: onSprechen,
              ),
              SizedBox(height: BilderbuchMasse.weltenKartenOben * s),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: BilderbuchMasse.weltenSeiten * s,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final welt in StickerWelt.values) ...[
                      _WeltKarte(welt: welt, onTap: () => onWahl(welt)),
                      if (welt != StickerWelt.values.last)
                        SizedBox(height: BilderbuchMasse.weltenKartenGap * s),
                    ],
                  ],
                ),
              ),
              SizedBox(height: BilderbuchMasse.weltHinweisOben * s),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24 * s),
                child: Text(
                  StickerWeltenTexte.hinweis,
                  key: StickerWeltenKeys.hinweis,
                  textAlign: TextAlign.center,
                  style: skaliertext(context, BilderbuchSchrift.weltHinweis),
                ),
              ),
              SizedBox(height: 24 * s),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sticker der Welt-Karte (140 × 140) mit der leichten Drehung des Entwurfs
/// (`transform:rotate(-8deg)` …). Die Drehung wird wie im Entwurf erst beim
/// Malen angewendet: Layout, Maß und gemessenes Rechteck des Bildes bleiben
/// 140 × 140 an seinem Platz in der Vier-Spalten-Reihe, gedreht wird nur die
/// Darstellung um die Bildmitte.
class _GedrehterSticker extends StatelessWidget {
  const _GedrehterSticker({
    required this.asset,
    required this.grad,
    required this.kante,
  });

  final String asset;
  final double grad;

  /// Kantenlänge des Stickers in dp.
  final double kante;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: kante,
      child: _GedrehtMalen(
        grad: grad,
        child: BilderbuchBild(asset, breite: kante, hoehe: kante),
      ),
    );
  }
}

/// Malt sein Kind um die eigene Mitte gedreht, ohne das Layout des Kindes zu
/// berühren (wie `transform:rotate` im Entwurf): Das Kind behält Maß und
/// Position, die Drehung betrifft nur das Bild.
class _GedrehtMalen extends SingleChildRenderObjectWidget {
  const _GedrehtMalen({required this.grad, required super.child});

  /// Drehung in Grad (im Uhrzeigersinn positiv).
  final double grad;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _GedrehtMalenRender(grad);

  @override
  void updateRenderObject(
    BuildContext context,
    _GedrehtMalenRender renderObject,
  ) {
    renderObject.grad = grad;
  }
}

class _GedrehtMalenRender extends RenderProxyBox {
  _GedrehtMalenRender(this._grad);

  double get grad => _grad;
  double _grad;

  set grad(double value) {
    if (value == _grad) return;
    _grad = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final mitte = size.center(Offset.zero);
    final drehung = Matrix4.identity()
      ..translateByDouble(mitte.dx, mitte.dy, 0, 1)
      ..rotateZ(_grad * math.pi / 180)
      ..translateByDouble(-mitte.dx, -mitte.dy, 0, 1);
    context.pushTransform(needsCompositing, offset, drehung, super.paint);
  }
}

/// Welt-Karte (Entwurf `welt`): Radius 48, Farbverlauf, 10 dp Unterrand in
/// der Rand-Farbe plus weicher Schatten; innen 30/30/34. Oben vier Sticker
/// (140, leicht gedreht) in vier Spalten, 18 darunter Titel (Fredoka 700/44,
/// weiß) und rechts der runde weiße Pfeil-Knopf (80, Pfeil in der
/// Rand-Farbe).
class _WeltKarte extends StatelessWidget {
  const _WeltKarte({required this.welt, required this.onTap});

  final StickerWelt welt;
  final VoidCallback onTap;

  /// Drehung der vier Sticker (Grad, aus `build.py`).
  static const List<double> _drehung = <double>[-8, 4, -3, 7];

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    final radius = BorderRadius.circular(BilderbuchRadien.weltKarte * s);
    final sticker = welt.sticker.take(4).toList();
    return RepaintBoundary(
      child: Semantics(
        key: StickerWeltenKeys.karte(welt),
        button: true,
        label: 'Sticker-Welt ${welt.titel} wählen',
        child: Material(
          color: BilderbuchFarben.durchsichtig,
          child: InkFlaeche(
            key: StickerWeltenKeys.karteTouch(welt),
            onTap: onTap,
            borderRadius: radius,
            splashColor: BilderbuchFarben.karte.withValues(alpha: 0.18),
            highlightColor: BilderbuchFarben.durchsichtig,
            child: Container(
              decoration: BoxDecoration(
                gradient: welt.verlauf,
                borderRadius: radius,
                boxShadow: BilderbuchSchatten.weltKarte(welt.rand, s),
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    BilderbuchMasse.weltKartePaddingSeiten * s,
                    BilderbuchMasse.weltKartePaddingOben * s,
                    BilderbuchMasse.weltKartePaddingSeiten * s,
                    BilderbuchMasse.weltKartePaddingUnten * s,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          for (var i = 0; i < sticker.length; i++) ...[
                            if (i > 0)
                              SizedBox(width: BilderbuchMasse.weltStickerGap * s),
                            Expanded(
                              child: Center(
                                child: _GedrehterSticker(
                                  asset: sticker[i],
                                  grad: _drehung[i],
                                  kante: BilderbuchMasse.weltSticker * s,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: BilderbuchMasse.weltTitelOben * s),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              welt.titel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: skaliertext(
                                context,
                                BilderbuchSchrift.weltTitel,
                              ),
                            ),
                          ),
                          SizedBox(width: 12 * s),
                          Container(
                            width: BilderbuchMasse.weltKnopfGroesse * s,
                            height: BilderbuchMasse.weltKnopfGroesse * s,
                            decoration: BoxDecoration(
                              color: BilderbuchFarben.karte,
                              shape: BoxShape.circle,
                              boxShadow: BilderbuchSchatten.weltKnopf(s),
                            ),
                            child: Center(
                              child: Icon(
                                Icons.play_arrow,
                                size: BilderbuchMasse.weltKnopfIcon * s,
                                color: welt.rand,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
