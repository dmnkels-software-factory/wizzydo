import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../../app_theme.dart';
import '../../vorlesen/vorlese_meldung.dart';
import '../../vorlesen/vorlese_steuerung.dart';
import '../screens/book_complete/buch_voll_feier.dart' show KonfettiMalerei;
import '../sticker/spiel_sticker_bild.dart';
import '../sticker/sticker_welt.dart' show StickerWeltScope;
import '../widgets/badge.dart';
import '../widgets/bonbon_knopf.dart';
import '../widgets/hintergrund.dart';
import '../widgets/karte.dart';
import '../widgets/kopfleiste.dart';
import '../widgets/skala.dart';
import 'round_end_view_data.dart';

/// Gemeinsames Rundenende (Entwurf 09_rundenende, Konvention „Rundenende“)
/// für Schatzsuche, Mathe-Markt und Rechen-Duell: dasselbe Widget mit anderem
/// [RundenEndeViewData].
///
/// Aufbau: Hintergrund `bg_wiese`, die zwölf Konfetti-Stückel des Entwurfs
/// (fallen beim Öffnen einmal ein, dann ruhen sie), die Kopfleiste mit dem
/// runden Zurück-Knopf und dem Lautsprecher (keine Zähler), der jubelnde
/// Wizzy (300 hoch), die weiße Karte (Radius 48) mit Titel („Runde
/// geschafft!“), der Sternen-Reihe (Mitte 140, außen 110, unterkantig), den
/// Badges „+6 XP“ und „🪙 +5“ und der Karte „Neuer Sticker“ mit dem
/// Sticker-Bild des Stickerbuchs; unten die Bonbon-Knöpfe „Nochmal“ (Weiß,
/// Pfeil-Kreis davor) und „Fertig →“ (Mint, Pfeil danach).
///
/// Das Duell füllt dieselbe Karte anders: Titel „Duell gewonnen!“/„Knapp!“,
/// die Zeile mit dem Spielstand, die Detail-Zeile (Punkte, beste Serie,
/// Level) und nach drei Siegen die Aufstiegs-Karte mit der Urkunde; eine
/// Sternen-Reihe gibt es dort nicht (der Spielstand steht in der Zeile), bei
/// Niederlage auch kein XP-Badge – freundlich, ohne jede Strafe.
///
/// Das Widget füllt den ganzen Screen und hält die Eingaben vom Spiel dahinter
/// fern. Maßstab über [BilderbuchSkala], Touch-Ziele nie unter 72 dp; Wizzy
/// und Karte schrumpfen bei sehr kleinen Flächen (scaleDown), Knöpfe und
/// Kopfleiste nicht.
class RundenEndeScreen extends StatefulWidget {
  const RundenEndeScreen({
    super.key,
    required this.daten,
    required this.onNochmal,
    required this.onFertig,
    this.onZurueck,
    this.zurueckKey,
    this.onTon,
    this.onTonLang,
    this.tonAn = true,
    this.animate = true,
  });

  final RundenEndeViewData daten;

  /// „Nochmal“: frische Runde (Aufrufer).
  final VoidCallback onNochmal;

  /// „Fertig“: zurück zum Home-Screen (Aufrufer).
  final VoidCallback onFertig;

  /// Zurück-Knopf der Kopfleiste; `null` = wie „Fertig“ (Entwurf: der Pfeil
  /// führt aus dem Spiel zurück).
  final VoidCallback? onZurueck;

  /// Zusätzlicher Key um den Zurück-Knopf (der Key des Spiels, damit die
  /// Abnahme ihn im Rundenende weiter findet).
  final Key? zurueckKey;

  /// Lautsprecher-Knopf (Ton des Spiels); `null` blendet ihn aus.
  final VoidCallback? onTon;
  final VoidCallback? onTonLang;
  final bool tonAn;

  /// Einmaliges Konfetti-Einfallen; in Tests und Goldens abschaltbar.
  final bool animate;

  @override
  State<RundenEndeScreen> createState() => _RundenEndeScreenState();
}

class _RundenEndeScreenState extends State<RundenEndeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _konfetti = AnimationController(
    vsync: this,
    duration: BilderbuchMasse.feierKonfettiDauer,
  );

  bool get _animiert =>
      widget.animate && !MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_animiert && !_konfetti.isAnimating && _konfetti.value != 1) {
      // Einmalig; der Controller bleibt am Ende stehen (kein Loop).
      _konfetti.forward();
    }
  }

  @override
  void dispose() {
    _konfetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Issue #4: Ist eine Sticker-Welt gewählt, kommen Name und Vorlesetext
    // des neuen Stickers aus dem Motiv, das die Sticker-Karte zeigt – dieselbe
    // Welt, aus der `SpielStickerBild` die Grafik nimmt (über dem Navigator).
    final daten = widget.daten.inWelt(StickerWeltScope.weltVon(context));
    final animiert = _animiert;
    return LayoutBuilder(
      builder: (context, constraints) {
        final skala = BilderbuchSkala.fuer(
          Size(constraints.maxWidth, constraints.maxHeight),
        );
        return BilderbuchSkala(
          faktor: skala,
          child: Semantics(
            key: daten.key,
            container: true,
            explicitChildNodes: true,
            label: 'Rundenende: ${daten.titel}',
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Himmels-Farbe unter dem Hintergrund (bis das Bild dekodiert
                // ist) – fängt zudem jede Eingabe für das Spiel dahinter ab.
                const ColoredBox(color: BilderbuchFarben.himmel),
                Positioned.fill(
                  child: BilderbuchHintergrund(
                    bild: BilderbuchAssets.bgWiese,
                    child: const SizedBox.expand(),
                  ),
                ),
                // Konfetti als eigene Ebene: die Animation malt nur diese
                // Schicht neu, nicht den Inhalt.
                Positioned.fill(
                  child: IgnorePointer(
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
                ),
                Column(
                  children: [
                    Kopfleiste(
                      zurueckKey: widget.zurueckKey,
                      onZurueck: widget.onZurueck ?? widget.onFertig,
                      onTon: widget.onTon,
                      onTonLang: widget.onTonLang,
                      tonAn: widget.tonAn,
                    ),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: constraints.maxWidth,
                          child: _Mitte(daten: daten),
                        ),
                      ),
                    ),
                    _Knoepfe(
                      daten: daten,
                      onNochmal: widget.onNochmal,
                      onFertig: widget.onFertig,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Wizzy und Karte zwischen Kopfleiste und Knöpfen.
class _Mitte extends StatelessWidget {
  const _Mitte({required this.daten});

  final RundenEndeViewData daten;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final wizzyHoehe = BilderbuchMasse.rundenEndeWizzyHoehe * skala;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: BilderbuchMasse.rundenEndeWizzyOben * skala),
        BilderbuchBild(
          BilderbuchAssets.wizzyJubel,
          breite: wizzyHoehe * BilderbuchMasse.wizzyVerhaeltnis,
          hoehe: wizzyHoehe,
        ),
        SizedBox(height: BilderbuchMasse.rundenEndeKarteOben * skala),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: BilderbuchMasse.rundenEndeKarteSeiten * skala,
          ),
          // AP2: Die Karte des Rundenendes wird beim Erscheinen vorgelesen
          // (Titel, Sterne, XP, Münzen, neuer Sticker – [RundenEndeViewData.vorleseText]).
          child: VorleseMeldung(
            text: daten.vorleseText,
            art: VorleseArt.hinweis,
            child: _Karte(daten: daten),
          ),
        ),
      ],
    );
  }
}

/// Die weiße Karte mit Titel, Sternen, Badges, Detail-Zeile, Sticker- und
/// Aufstiegs-Karte – nur die Teile, die das Spiel liefert.
class _Karte extends StatelessWidget {
  const _Karte({required this.daten});

  final RundenEndeViewData daten;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final xpText = daten.xpText;
    final muenzenText = daten.muenzenText;
    final sticker = daten.sticker;
    final aufstieg = daten.aufstieg;
    // Die Blöcke der Karte mit ihren Rändern wie im Entwurf (CSS): Sterne
    // 22 oben / 10 unten, Badges 18 oben, Sticker-Karte 30 oben …
    final bloecke = <({double oben, double unten, Widget kind})>[
      (
        oben: 0,
        unten: 0,
        kind: Text(
          daten.titel,
          textAlign: TextAlign.center,
          style: skaliertext(context, BilderbuchSchrift.rundenEndeTitel),
        ),
      ),
      if (daten.zeile != null)
        (
          oben: BilderbuchMasse.rundenEndeZeileOben,
          unten: 0,
          kind: Text(
            daten.zeile!,
            textAlign: TextAlign.center,
            style: skaliertext(context, BilderbuchSchrift.rundenEndeZeile),
          ),
        ),
      if (daten.sterne != null)
        (
          oben: BilderbuchMasse.rundenEndeSterneOben,
          unten: BilderbuchMasse.rundenEndeSterneUnten,
          kind: _Sterne(sterne: daten.sterne!),
        ),
      if (xpText != null || muenzenText != null)
        (
          oben: BilderbuchMasse.rundenEndeBadgeOben,
          unten: 0,
          kind: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (xpText != null)
                BilderbuchBadge(
                  text: xpText,
                  textKey: daten.xpKey,
                  farbe: BadgeFarbe.lilaHell,
                ),
              if (xpText != null && muenzenText != null)
                SizedBox(width: BilderbuchMasse.rundenEndeBadgeGap * skala),
              if (muenzenText != null)
                BilderbuchBadge(
                  text: muenzenText,
                  textKey: daten.muenzenKey,
                  bild: BilderbuchAssets.muenze,
                  farbe: BadgeFarbe.gelb,
                  semantics: '$muenzenText Münzen',
                ),
            ],
          ),
        ),
      if (daten.details.isNotEmpty)
        (
          oben: BilderbuchMasse.rundenEndeDetailOben,
          unten: 0,
          kind: _Details(details: daten.details),
        ),
      if (sticker != null)
        (
          oben: BilderbuchMasse.rundenEndeStickerOben,
          unten: 0,
          kind: _StickerKarte(sticker: sticker, nameKey: daten.stickerNameKey),
        ),
      if (aufstieg != null)
        (
          oben: BilderbuchMasse.rundenEndeStickerOben,
          unten: 0,
          kind: _AufstiegKarte(
            aufstieg: aufstieg,
            aufstiegKey: daten.aufstiegKey,
            urkundeKey: daten.urkundeKey,
            urkundenNameKey: daten.urkundenNameKey,
          ),
        ),
    ];
    return BilderbuchKarte(
      radius: BilderbuchRadien.overlay,
      // Entwurfsgrößen: BilderbuchKarte skaliert den Innenabstand selbst
      // (einmal) – hier nicht zusätzlich multiplizieren.
      padding: const EdgeInsets.fromLTRB(
        BilderbuchMasse.rundenEndePaddingHorizontal,
        BilderbuchMasse.rundenEndePaddingOben,
        BilderbuchMasse.rundenEndePaddingHorizontal,
        BilderbuchMasse.rundenEndePaddingUnten,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < bloecke.length; i++) ...[
            // CSS-Ränder kollabieren: der Abstand zweier Blöcke ist das
            // Maximum aus unterem Rand des oberen und oberem Rand des
            // unteren Blocks (Sterne 10 unten, Badges 18 oben → 18).
            if (i > 0)
              SizedBox(
                height:
                    kollabierterRand(bloecke[i - 1].unten, bloecke[i].oben) *
                    skala,
              ),
            bloecke[i].kind,
          ],
        ],
      ),
    );
  }
}

/// Sternen-Reihe des Rundenendes: drei Sterne aus `assets/ui/`, der mittlere
/// 140 breit, die äußeren 110 und 30 von oben (unterkantig), 12 Lücke.
class _Sterne extends StatelessWidget {
  const _Sterne({required this.sterne});

  final int sterne;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    return Semantics(
      label: '$sterne von 3 Sternen',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0)
              SizedBox(width: BilderbuchMasse.rundenEndeSterneGap * skala),
            if (i != 1)
              Padding(
                padding: EdgeInsets.only(
                  top: BilderbuchMasse.rundenEndeSternAussenOben * skala,
                ),
                child: BilderbuchBild(
                  i < sterne
                      ? BilderbuchAssets.stern
                      : BilderbuchAssets.sternLeer,
                  breite: BilderbuchMasse.rundenEndeSternAussen * skala,
                  hoehe: BilderbuchMasse.rundenEndeSternAussen * skala,
                ),
              )
            else
              BilderbuchBild(
                i < sterne
                    ? BilderbuchAssets.stern
                    : BilderbuchAssets.sternLeer,
                breite: BilderbuchMasse.rundenEndeSternMitte * skala,
                hoehe: BilderbuchMasse.rundenEndeSternMitte * skala,
              ),
          ],
        ],
      ),
    );
  }
}

/// Detail-Zeile des Duells: die Einträge mit ihren Keys, „·“ dazwischen.
class _Details extends StatelessWidget {
  const _Details({required this.details});

  final List<RundenEndeDetail> details;

  @override
  Widget build(BuildContext context) {
    final stil = skaliertext(context, BilderbuchSchrift.rundenEndeDetail);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing:
          BilderbuchMasse.rundenEndeDetailGap * BilderbuchSkala.of(context),
      runSpacing: 4,
      children: [
        for (var i = 0; i < details.length; i++) ...[
          if (i > 0) Text('·', style: stil),
          Text(details[i].text, key: details[i].key, style: stil),
        ],
      ],
    );
  }
}

/// Karte „Neuer Sticker“ (420 breit, Radius 30, warmes Sand): das Sticker-
/// Bild des Stickerbuchs (110) und linksbündig „Neuer Sticker“ über dem
/// Namen.
class _StickerKarte extends StatelessWidget {
  const _StickerKarte({required this.sticker, required this.nameKey});

  final RundenEndeSticker sticker;
  final Key nameKey;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    return Container(
      width: BilderbuchMasse.rundenEndeStickerKarteBreite * skala,
      padding: EdgeInsets.all(
        BilderbuchMasse.rundenEndeStickerKartePadding * skala,
      ),
      decoration: BoxDecoration(
        color: BilderbuchFarben.rundenEndeStickerKarte,
        borderRadius: BorderRadius.circular(
          BilderbuchRadien.rundenEndeStickerKarte * skala,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: BilderbuchMasse.rundenEndeStickerBreite * skala,
            child: Center(child: RundenEndeStickerBild(sticker: sticker)),
          ),
          SizedBox(width: BilderbuchMasse.rundenEndeStickerGap * skala),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  RundenEndeTexte.neuerSticker,
                  style: skaliertext(
                    context,
                    BilderbuchSchrift.rundenEndeStickerLabel,
                  ),
                ),
                Text(
                  sticker.name,
                  key: nameKey,
                  style: skaliertext(
                    context,
                    BilderbuchSchrift.rundenEndeStickerName,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Aufstiegs-Karte des Duells: die Urkunde der geschafften Liga (110) und
/// linksbündig „Aufstieg zur Bronze-Liga!“ über „Neue Urkunde: …“.
class _AufstiegKarte extends StatelessWidget {
  const _AufstiegKarte({
    required this.aufstieg,
    required this.aufstiegKey,
    required this.urkundeKey,
    required this.urkundenNameKey,
  });

  final RundenEndeAufstieg aufstieg;
  final Key aufstiegKey;
  final Key urkundeKey;
  final Key urkundenNameKey;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    return Container(
      padding: EdgeInsets.all(
        BilderbuchMasse.rundenEndeStickerKartePadding * skala,
      ),
      decoration: BoxDecoration(
        color: BilderbuchFarben.rundenEndeStickerKarte,
        borderRadius: BorderRadius.circular(
          BilderbuchRadien.rundenEndeStickerKarte * skala,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: BilderbuchMasse.rundenEndeStickerBreite * skala,
            child: Center(
              child: SpielStickerBild(
                key: urkundeKey,
                art: RundenEndeStickerArt.urkunde,
                index: aufstieg.urkunde.index,
                slot: aufstieg.urkunde.slot,
                size: BilderbuchMasse.rundenEndeStickerBreite * skala,
              ),
            ),
          ),
          SizedBox(width: BilderbuchMasse.rundenEndeStickerGap * skala),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  aufstieg.text,
                  key: aufstiegKey,
                  style: skaliertext(
                    context,
                    BilderbuchSchrift.rundenEndeAufstieg,
                  ),
                ),
                Text(
                  aufstieg.urkundenText,
                  key: urkundenNameKey,
                  style: skaliertext(
                    context,
                    BilderbuchSchrift.rundenEndeUrkunde,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Das Sticker-Bild wie im Stickerbuch: der Laufzeit-Maler des jeweiligen
/// Katalogs (Schatz-Sticker, Markt-Sticker, Urkunde) in der Kantenlänge
/// [BilderbuchMasse.rundenEndeStickerBreite].
class RundenEndeStickerBild extends StatelessWidget {
  const RundenEndeStickerBild({super.key, required this.sticker});

  final RundenEndeSticker sticker;

  @override
  Widget build(BuildContext context) {
    final size =
        BilderbuchMasse.rundenEndeStickerBreite * BilderbuchSkala.of(context);
    // Folgt der gewählten Sticker-Welt (AP11) – mit dem Slot, den der Sticker
    // wirklich freigeschaltet hat (Issue #89 AP1); ohne Welt das bisherige
    // gemalte Emblem.
    return SpielStickerBild(
      art: sticker.art,
      index: sticker.index,
      slot: sticker.slot,
      size: size,
    );
  }
}

/// Abstand zweier aufeinanderfolgender Blöcke der Karte wie im Entwurf
/// (CSS): Ränder kollabieren, es gilt das Maximum aus dem unteren Rand des
/// oberen und dem oberen Rand des unteren Blocks – Sterne (10 unten) und
/// Badges (18 oben) stehen damit 18 auseinander, nicht 28.
double kollabierterRand(double unten, double oben) =>
    unten > oben ? unten : oben;

/// Die beiden Knöpfe unten („Nochmal“ Weiß mit Pfeil-Kreis, „Fertig →“
/// Mint mit Pfeil): 20 zwischen ihnen, 50 außen, 50 unten. Die Keys der
/// Abnahme liegen auf den Knöpfen (`<id>-nochmal`, `<id>-fertig`).
class _Knoepfe extends StatelessWidget {
  const _Knoepfe({
    required this.daten,
    required this.onNochmal,
    required this.onFertig,
  });

  final RundenEndeViewData daten;
  final VoidCallback onNochmal;
  final VoidCallback onFertig;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        BilderbuchMasse.rundenEndeKnopfSeiten * skala,
        0,
        BilderbuchMasse.rundenEndeKnopfSeiten * skala,
        BilderbuchMasse.rundenEndeKnopfUnten * skala,
      ),
      child: Row(
        children: [
          Expanded(
            child: BonbonKnopf(
              key: daten.nochmalKey,
              id: '${daten.id}-nochmal',
              label: RundenEndeTexte.nochmal,
              icon: Icons.refresh,
              farbe: BonbonFarbe.weiss,
              onTap: onNochmal,
            ),
          ),
          SizedBox(width: BilderbuchMasse.rundenEndeKnopfGap * skala),
          Expanded(
            child: BonbonKnopf(
              key: daten.fertigKey,
              id: '${daten.id}-fertig',
              label: RundenEndeTexte.fertig,
              iconHinten: Icons.arrow_forward,
              farbe: BonbonFarbe.mint,
              onTap: onFertig,
            ),
          ),
        ],
      ),
    );
  }
}
