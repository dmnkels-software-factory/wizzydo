import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app_theme.dart';
import '../../../games/duell/duell_sticker.dart';
import '../../../games/markt/markt_sticker.dart';
import '../../../games/schatzsuche/schatz_sticker.dart';
import '../../../progress/progress_scope.dart';
import '../../../progress/progress_state.dart';
import '../../../stickerbuch/stickerbuch_design.dart';
import '../../../stickerbuch/stickerbuch_keys.dart';
import '../../../vorlesen/vorlese_meldung.dart';
import '../../../vorlesen/vorlese_steuerung.dart';
import '../../../welten/sticker_katalog.dart' as welten;
import '../../../welten/sticker_welt.dart';
import '../../round_end/round_end_view_data.dart' show RundenEndeStickerArt;
import '../../sticker/puzzle_buch_sticker.dart';
import '../../sticker/spiel_sticker_bild.dart';
import '../../sticker/sticker_welt.dart' show StickerWeltScope;
import '../../widgets/bild_filter.dart';
import '../../widgets/buch_reiter.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/karte.dart';
import '../../widgets/kopfleiste.dart';
import '../../widgets/rahmen.dart';
import '../../widgets/skala.dart';
import '../../widgets/untere_navigation.dart';
import '../../widgets/welt_buch_kopfzeile.dart';
import '../../widgets/wizzy_sprechblase.dart';

export '../../../stickerbuch/stickerbuch_keys.dart' show StickerbuchKeys;

/// Texte des Stickerbuchs im Bilderbuch-Stil (Entwurf 04_stickerbuch).
class StickerbuchTexte {
  StickerbuchTexte._();

  /// Titel der Kopfleiste.
  static const String titel = 'Mein Stickerbuch';

  /// Titel der Buch-Seite je Reiter.
  static String seitenTitel(BuchReiter reiter) => switch (reiter) {
    BuchReiter.puzzle => 'Puzzle-Sticker',
    BuchReiter.schaetze => 'Schatz-Sticker',
    BuchReiter.markt => 'Markt-Sticker',
    BuchReiter.urkunden => 'Urkunden',
  };

  /// Zähler der Buch-Seite („2 / 5“).
  static String zaehler(int wert, int von) => '$wert / $von';

  /// Ansage der Sprechblase im Puzzle-Reiter: „Noch 2 Puzzles bis zur
  /// Blume!“ (noch [teile] Teile bis zum Sticker [stickerId]); bei vollem
  /// Buch der Jubel.
  static String wizzyPuzzle({required int teile, required int stickerId}) {
    final rest = ProgressState.partsPerSticker - teile;
    return 'Noch $rest Puzzle${rest == 1 ? '' : 's'} '
        'bis ${puzzleBuchStickerZiel(stickerId)}!';
  }

  static const String wizzyBuchVoll = 'Alle 5 Sticker sind komplett – super!';

  /// Gesprochene Ansage beim Öffnen des 15-Slot-Welt-Stickerbuchs (kein
  /// sichtbarer Lesetext auf dem Kinderscreen, Issue #38 AP2).
  static String weltAnsage(int freigeschaltet, int gesamt) {
    if (freigeschaltet >= gesamt) {
      return 'Juhu! Alle $gesamt Sticker sind komplett!';
    }
    if (freigeschaltet == 0) {
      return 'Dein Stickerbuch wartet auf deinen ersten Sticker!';
    }
    if (freigeschaltet == 1) {
      return 'Du hast schon 1 von $gesamt Stickern gesammelt!';
    }
    return 'Du hast schon $freigeschaltet von $gesamt Stickern gesammelt!';
  }

  /// Ansage der Sprechblase in den Reitern der Mathe-Spiele: wie viele
  /// Sticker dort noch fehlen („In der Schatzsuche warten noch 2 Schatz-
  /// Sticker auf dich!“); bei voller Reihe der Jubel.
  static String wizzySammel(
    BuchReiter reiter, {
    required int wert,
    required int von,
  }) {
    final (einzahl, mehrzahl, voll) = switch (reiter) {
      BuchReiter.schaetze => (
        'In der Schatzsuche wartet noch 1 Schatz-Sticker auf dich!',
        'Schatz-Sticker',
        'Alle Schatz-Sticker sind da!',
      ),
      BuchReiter.markt => (
        'Im Mathe-Markt wartet noch 1 Markt-Sticker auf dich!',
        'Markt-Sticker',
        'Alle Markt-Sticker sind da!',
      ),
      BuchReiter.urkunden => (
        'Im Duell gegen Funki wartet noch 1 Urkunde auf dich!',
        'Urkunden',
        'Alle Urkunden sind da!',
      ),
      BuchReiter.puzzle => ('', 'Sticker', ''),
    };
    if (wert >= von) return voll;
    final rest = von - wert;
    if (rest == 1) return einzahl;
    final ort = switch (reiter) {
      BuchReiter.schaetze => 'In der Schatzsuche',
      BuchReiter.markt => 'Im Mathe-Markt',
      BuchReiter.urkunden => 'Im Duell gegen Funki',
      BuchReiter.puzzle => 'Hier',
    };
    return '$ort warten noch $rest $mehrzahl auf dich!';
  }
}

/// Stickerbuch im Bilderbuch-Stil (Entwurf 04_stickerbuch): Kopfleiste mit
/// dem Titel „Mein Stickerbuch“, Stern-Pille und Lautsprecher (kein Zurück-
/// Knopf – zurück führt der Reiter „Spielen“), die Reiter-Leiste Puzzle /
/// Schätze / Markt / Urkunden, die Buch-Seite mit Titel, Zähler-Pille und
/// dem Sticker-Raster, Wizys Sprechblase und die untere Navigation mit
/// „Stickerbuch“ aktiv.
///
/// Der Puzzle-Reiter zeigt die fünf Sticker des Puzzle-Buchs in den drei
/// Slot-Zuständen: vollständig (Sticker farbig), aktuell (gelber Ring,
/// Sticker grau, drei Balken für die Teile, Play-Knopf zum Weiterspielen –
/// [onPlay]) und noch verborgen (gestrichelter Rahmen mit Schloss). Die
/// Reiter der Mathe-Spiele zeigen die Sticker-Motive der jeweiligen Spiele
/// (Schatzsuche, Mathe-Markt, Duell-Urkunden) vollständig oder verborgen.
/// Der Reiterwechsel ist ein reiner Zustandswechsel ohne Ladezeit.
///
/// Der Fortschritt kommt aus dem [ProgressScope]; für Tests und Goldens kann
/// er mit [stand] vorgegeben werden. Der Screen schreibt nie in den
/// Fortschritt: Drücken und Halten auf der Buch-Seite hat keinerlei Wirkung,
/// die „Buch voll“-Feier (`CelebrationScreen`) löst nur noch der „Weiter“-
/// Knopf des letzten Puzzles aus (siehe `HomeShell`).
class StickerbuchScreen extends StatefulWidget {
  const StickerbuchScreen({
    super.key,
    this.onPlay,
    this.onReiter,
    this.onZurueck,
    this.onFeier,
    this.onTon,
    this.onTonLang,
    this.tonAn = true,
    this.onSprechen,
    this.stand,
    this.welt,
  });

  /// Play-Knopf des aktuellen Slots: Sprung zum Puzzeln.
  final VoidCallback? onPlay;

  /// Reiter der unteren Navigation („Spielen“ = Home).
  final ValueChanged<BilderbuchReiter>? onReiter;

  /// Zurück-Knopf in der Kopfzeile des Welt-Stickerbuchs (≥ 72×72 dp).
  final VoidCallback? onZurueck;

  /// Öffnet bei vollem Buch (15/15) die Welt-Feier.
  final VoidCallback? onFeier;

  /// Lautsprecher-Knopf: Tippen schaltet den Ton; `null` blendet ihn aus.
  final VoidCallback? onTon;

  /// Langes Drücken auf den Lautsprecher-Knopf (Ton-Einstellungen).
  final VoidCallback? onTonLang;

  /// Ton an (Lautsprecher mit Wellen) oder aus (durchgestrichen).
  final bool tonAn;

  /// Tippen auf die Sprechblase (wiederholt die Ansage, siehe Konvention).
  final VoidCallback? onSprechen;

  /// Fester Fortschritt statt [ProgressScope] (Tests/Goldens).
  final ProgressState? stand;

  /// Explizite Sticker-Welt statt [StickerWeltScope] (Tests/Goldens).
  final StickerWelt? welt;

  /// Key der Buch-Seite (Tests und Goldens).
  static const Key seiteKey = StickerbuchKeys.seite;

  @override
  State<StickerbuchScreen> createState() => _StickerbuchScreenState();
}

class _StickerbuchScreenState extends State<StickerbuchScreen> {
  BuchReiter _reiter = BuchReiter.puzzle;
  StickerWelt? _vorgecachteWelt;

  StickerWelt? _aktiveWelt(BuildContext context) =>
      widget.welt ?? StickerWeltScope.weltVon(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final welt = _aktiveWelt(context);
    if (welt != null && _vorgecachteWelt != welt) {
      _vorgecachteWelt = welt;
      _precacheWeltMotive(welt);
    }
  }

  /// Lädt alle 15 Sticker der gewählten Welt beim Öffnen des Buchs vor
  /// (Entwurf Abschnitt 6: `precacheImage` + `cacheWidth <= 512`).
  void _precacheWeltMotive(StickerWelt welt) {
    final motive = welten.StickerKatalog.motiveFuer(welt);
    for (final motiv in motive) {
      final provider = ResizeImage(
        AssetImage(motiv.assetPfad),
        width: 512,
      );
      // Das Future wird bewusst nicht abgewartet: Das Vorladen läuft im
      // Hintergrund, das Buch zeigt sich sofort.
      precacheImage(provider, context, onError: (_, _) {});
    }
  }

  void _waehleReiter(BuchReiter reiter) {
    if (reiter == _reiter) return;
    setState(() => _reiter = reiter);
  }

  @override
  Widget build(BuildContext context) {
    final controller =
        widget.stand == null ? ProgressScope.maybeOf(context) : null;
    final aktiveWelt = _aktiveWelt(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final skala = BilderbuchSkala.fuer(
          Size(constraints.maxWidth, constraints.maxHeight),
        );
        return BilderbuchSkala(
          faktor: skala,
          child: AnimatedBuilder(
            animation: controller ?? const _KeinListenable(),
            builder: (context, _) {
              final state =
                  widget.stand ?? controller?.state ?? const ProgressState();
              if (aktiveWelt != null) {
                return _WeltStickerbuchAnsicht(
                  welt: aktiveWelt,
                  design: StickerBuchDesign.designsFuer(aktiveWelt),
                  state: state,
                  constraints: constraints,
                  onZurueck:
                      widget.onZurueck ??
                      (widget.onReiter == null
                          ? null
                          : () => widget.onReiter!(BilderbuchReiter.spielen)),
                  onFeier: widget.onFeier,
                  onReiter: widget.onReiter,
                  onTon: widget.onTon,
                  onTonLang: widget.onTonLang,
                  tonAn: widget.tonAn,
                );
              }
              return Material(
                color: Colors.transparent,
                child: SafeArea(child: _inhalt(context, state)),
              );
            },
          ),
        );
      },
    );
  }

  Widget _inhalt(BuildContext context, ProgressState state) {
    final skala = BilderbuchSkala.of(context);
    final (wert, von) = _sammelstand(state);
    final voll = wert >= von;
    return Column(
      children: [
        Kopfleiste(
          titel: StickerbuchTexte.titel,
          sterne: state.xp,
          onTon: widget.onTon,
          onTonLang: widget.onTonLang,
          tonAn: widget.tonAn,
        ),
        SizedBox(height: BilderbuchMasse.buchReiterOben * skala),
        BuchReiterLeiste(aktiv: _reiter, onSelect: _waehleReiter),
        Expanded(
          child: SingleChildScrollView(
            primary: false,
            padding: EdgeInsets.fromLTRB(
              BilderbuchMasse.buchSeiteAussen * skala,
              BilderbuchMasse.buchSeiteOben * skala,
              BilderbuchMasse.buchSeiteAussen * skala,
              0,
            ),
            child: Column(
              children: [
                _BuchSeite(
                  reiter: _reiter,
                  state: state,
                  onPlay: widget.onPlay,
                ),
                SizedBox(height: BilderbuchMasse.buchBlaseAbstand * skala),
                WizzySprechblase(
                  text: _wizzyText(state, wert: wert, von: von),
                  hoehe: BilderbuchMasse.buchWizzyBlase,
                  onSprechen: widget.onSprechen,
                  jubel: voll,
                ),
              ],
            ),
          ),
        ),
        UntereNavigation(
          aktiv: BilderbuchReiter.buch,
          onSelect: widget.onReiter ?? (_) {},
        ),
      ],
    );
  }

  /// Zähler der Buch-Seite je Reiter (Wert, Maximum).
  (int, int) _sammelstand(ProgressState state) => switch (_reiter) {
    BuchReiter.puzzle => (state.completedStickers, ProgressState.stickerCount),
    BuchReiter.schaetze => (state.schatzSticker, ProgressState.schatzStickerCount),
    BuchReiter.markt => (state.marktSticker, ProgressState.marktStickerCount),
    BuchReiter.urkunden => (state.duellUrkunden, ProgressState.duellUrkundenCount),
  };

  String _wizzyText(ProgressState state, {required int wert, required int von}) {
    if (_reiter == BuchReiter.puzzle) {
      if (state.bookComplete) return StickerbuchTexte.wizzyBuchVoll;
      return StickerbuchTexte.wizzyPuzzle(
        teile: state.partsOfCurrent,
        stickerId: state.currentStickerIndex + 1,
      );
    }
    return StickerbuchTexte.wizzySammel(_reiter, wert: wert, von: von);
  }
}

/// Platzhalter-Listenable ohne Ereignisse (kein Scope vorhanden).
class _KeinListenable implements Listenable {
  const _KeinListenable();

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}

/// Buch-Seite (Entwurf 04_stickerbuch): warmer Verlauf mit weißem Innenrand
/// (6), Radius 44, Unterrand 10 in Sand; im Kopf Titel (Fredoka 700/32) und
/// Zähler-Pille (52 hoch, Stern 34, Fredoka 600/24), darunter das 3-Spalten-
/// Raster der Slots (210 hoch, Abstand 24) mit Wizzy in der letzten Zelle.
class _BuchSeite extends StatelessWidget {
  const _BuchSeite({
    required this.reiter,
    required this.state,
    required this.onPlay,
  });

  final BuchReiter reiter;
  final ProgressState state;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final radius = BorderRadius.circular(BilderbuchRadien.buchSeite * skala);
    final (wert, von) = _zaehler;
    final zellen = _zellen(context);
    return Container(
      key: StickerbuchScreen.seiteKey,
      decoration: BoxDecoration(
        gradient: BilderbuchFarben.buchSeite,
        borderRadius: radius,
        border: Border.all(
          color: BilderbuchFarben.karte,
          width: BilderbuchMasse.buchSeiteInnenrand * skala,
        ),
        boxShadow: BilderbuchSchatten.buchSeite,
      ),
      padding: EdgeInsets.symmetric(
        vertical: BilderbuchMasse.buchSeitePaddingVertikal * skala,
        horizontal: BilderbuchMasse.buchSeitePaddingHorizontal * skala,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  StickerbuchTexte.seitenTitel(reiter),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: skaliertext(context, BilderbuchSchrift.buchTitel),
                ),
              ),
              SizedBox(width: BilderbuchMasse.buchSeiteKopfGap * skala),
              ZaehlerPille(
                bild: BilderbuchAssets.stern,
                text: StickerbuchTexte.zaehler(wert, von),
                hoehe: BilderbuchMasse.buchSeiteZaehlerHoehe,
                iconGroesse: BilderbuchMasse.buchSeiteZaehlerStern,
                stil: BilderbuchSchrift.buchZaehler,
                semantics: '$wert von $von ${StickerbuchTexte.seitenTitel(reiter)}',
              ),
            ],
          ),
          SizedBox(height: BilderbuchMasse.buchSeiteKopfUnten * skala),
          for (var reihe = 0; reihe < 2; reihe++) ...[
            if (reihe > 0) SizedBox(height: BilderbuchMasse.buchSlotGap * skala),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var spalte = 0; spalte < 3; spalte++) ...[
                  if (spalte > 0)
                    SizedBox(width: BilderbuchMasse.buchSlotGap * skala),
                  Expanded(child: zellen[reihe * 3 + spalte]),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Zähler der Seite je Reiter.
  (int, int) get _zaehler => switch (reiter) {
    BuchReiter.puzzle => (state.completedStickers, ProgressState.stickerCount),
    BuchReiter.schaetze => (state.schatzSticker, ProgressState.schatzStickerCount),
    BuchReiter.markt => (state.marktSticker, ProgressState.marktStickerCount),
    BuchReiter.urkunden => (state.duellUrkunden, ProgressState.duellUrkundenCount),
  };

  /// Die sechs Zellen des Rasters: Slots in den ersten Zellen, Wizzy in der
  /// letzten, dazwischen Leerraum.
  List<Widget> _zellen(BuildContext context) {
    final List<Widget> slots;
    switch (reiter) {
      case BuchReiter.puzzle:
        slots = <Widget>[
          for (var i = 0; i < ProgressState.stickerCount; i++)
            _PuzzleSlot(
              index: i,
              state: state,
              onPlay: onPlay,
            ),
        ];
      case BuchReiter.schaetze:
        slots = <Widget>[
          for (var i = 0; i < ProgressState.schatzStickerCount; i++)
            _SammelSlot(
              frei: i < state.schatzSticker,
              nummer: i + 1,
              name: SchatzStickerKatalog.fuerIndex(i).name,
              kind: 'Schatz-Sticker',
              verborgenLabel: 'Noch verborgener Schatz-Sticker',
              bild: SpielStickerBild(
                art: RundenEndeStickerArt.schatz,
                index: i,
                size: BilderbuchMasse.buchSlotSticker * BilderbuchSkala.of(context),
              ),
            ),
        ];
      case BuchReiter.markt:
        slots = <Widget>[
          for (var i = 0; i < ProgressState.marktStickerCount; i++)
            _SammelSlot(
              frei: i < state.marktSticker,
              nummer: i + 1,
              name: MarktStickerKatalog.fuerIndex(i).name,
              kind: 'Markt-Sticker',
              verborgenLabel: 'Noch verborgener Markt-Sticker',
              bild: SpielStickerBild(
                art: RundenEndeStickerArt.markt,
                index: i,
                size: BilderbuchMasse.buchSlotSticker * BilderbuchSkala.of(context),
              ),
            ),
        ];
      case BuchReiter.urkunden:
        slots = <Widget>[
          for (var i = 0; i < ProgressState.duellUrkundenCount; i++)
            _SammelSlot(
              frei: i < state.duellUrkunden,
              nummer: i + 1,
              name: UrkundenKatalog.fuerIndex(i).name,
              kind: 'Urkunden-Sticker',
              verborgenLabel: 'Noch verborgener Urkunden-Sticker',
              bild: SpielStickerBild(
                art: RundenEndeStickerArt.urkunde,
                index: i,
                size: BilderbuchMasse.buchSlotSticker * BilderbuchSkala.of(context),
              ),
            ),
        ];
    }
    while (slots.length < 5) {
      slots.add(const SizedBox.shrink());
    }
    slots.add(_WizzyZelle());
    return slots;
  }
}

/// Wizzy in der letzten Zelle der Buch-Seite (170 hoch, 90 % Deckkraft).
class _WizzyZelle extends StatelessWidget {
  const _WizzyZelle();

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    return SizedBox(
      height: BilderbuchMasse.buchSlotHoehe * skala,
      child: Center(
        child: Opacity(
          opacity: BilderbuchMasse.buchWizzyDeckkraft,
          child: BilderbuchBild(
            BilderbuchAssets.wizzy,
            hoehe: BilderbuchMasse.buchWizzy * skala,
          ),
        ),
      ),
    );
  }
}

/// Slot der Puzzle-Buch-Seite: vollständig, aktuell oder verborgen – nach
/// dem Fortschritt des Stickers an Position [index].
class _PuzzleSlot extends StatelessWidget {
  const _PuzzleSlot({
    required this.index,
    required this.state,
    required this.onPlay,
  });

  final int index;
  final ProgressState state;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final teile = state.partsOfSticker(index);
    final aktuell =
        !state.bookComplete && index == state.currentStickerIndex;
    if (teile >= ProgressState.partsPerSticker) {
      return _SlotVoll(
        nummer: index + 1,
        name: puzzleBuchStickerNamen[index],
        kind: 'Sticker',
        bild: BilderbuchBild(
          puzzleBuchStickerAnIndex(index),
          breite: BilderbuchMasse.buchSlotSticker * BilderbuchSkala.of(context),
          hoehe: BilderbuchMasse.buchSlotSticker * BilderbuchSkala.of(context),
        ),
      );
    }
    if (aktuell) {
      return _SlotAktuell(
        nummer: index + 1,
        teile: teile,
        von: ProgressState.partsPerSticker,
        asset: puzzleBuchStickerAnIndex(index),
        onPlay: onPlay,
      );
    }
    return _SlotZu(label: 'Noch verborgener Sticker ${index + 1}');
  }
}

/// Slot eines Sticker-Katalogs der Mathe-Spiele: frei (Motiv sichtbar) oder
/// verborgen.
class _SammelSlot extends StatelessWidget {
  const _SammelSlot({
    required this.frei,
    required this.nummer,
    required this.name,
    required this.kind,
    required this.verborgenLabel,
    required this.bild,
  });

  final bool frei;
  final int nummer;
  final String name;
  final String kind;

  /// Semantik-Label im verborgenen Zustand ohne Nummer („Noch verborgener
  /// Schatz-Sticker“). Alle drei Mathe-Reiter benennen ihre Motive einheitlich
  /// als `<Spiel>-Sticker`, damit verborgene Slots überall am Präfix
  /// „Noch verborgener“ zu erkennen sind (Abnahme, 72-dp-Messung).
  final String verborgenLabel;
  final Widget bild;

  @override
  Widget build(BuildContext context) {
    if (frei) {
      return _SlotVoll(
        nummer: nummer,
        name: name,
        kind: kind,
        bild: bild,
        zeigeName: true,
      );
    }
    return _SlotZu(label: '$verborgenLabel $nummer');
  }
}

/// Vollständiger Slot: fast weiße Karte (Radius 32, Unterrand 6) mit dem
/// Sticker 170 breit. Die Mathe-Reiter nennen den Sticker zusätzlich sichtbar
/// unter dem Bild ([zeigeName], „Funkel-Juwel“); der Puzzle-Reiter zeigt wie
/// im Entwurf 04 nur das Bild.
class _SlotVoll extends StatelessWidget {
  const _SlotVoll({
    required this.nummer,
    required this.name,
    required this.kind,
    required this.bild,
    this.zeigeName = false,
  });

  final int nummer;
  final String name;
  final String kind;
  final Widget bild;
  final bool zeigeName;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final Widget inhalt;
    if (!zeigeName) {
      inhalt = Center(child: bild);
    } else {
      // Sticker 170 hoch oben, 6 darunter der Name (22): 202 von 210.
      inhalt = Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: BilderbuchMasse.buchSlotSticker * skala,
            child: Center(child: bild),
          ),
          SizedBox(height: BilderbuchMasse.buchSlotNameOben * skala),
          // Der Name steht schon im Label des Slots; der Text dient dem Auge.
          ExcludeSemantics(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: skaliertext(context, BilderbuchSchrift.buchSlotName),
            ),
          ),
        ],
      );
    }
    return Semantics(
      container: true,
      label: kind == 'Sticker' ? 'Sticker $nummer komplett' : '$kind $nummer: $name',
      image: true,
      child: BilderbuchKarte(
        farbe: BilderbuchFarben.slotVoll,
        child: SizedBox(
          height: BilderbuchMasse.buchSlotHoehe * skala,
          width: double.infinity,
          child: inhalt,
        ),
      ),
    );
  }
}

/// Aktueller Slot (Entwurf): gelber Ring (6) mit Gelb-Dunkel-Unterrand, der
/// Sticker grau und halbtransparent 26 nach oben versetzt, unten drei
/// Balken ([teile] davon in Lila), oben rechts der Play-Knopf (Mint, 72 dp
/// Touch-Ziel, Key `touch-buch-play`, „Weiter puzzeln“).
class _SlotAktuell extends StatelessWidget {
  const _SlotAktuell({
    required this.nummer,
    required this.teile,
    required this.von,
    required this.asset,
    required this.onPlay,
  });

  final int nummer;
  final int teile;
  final int von;
  final String asset;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final radius = BorderRadius.circular(BilderbuchRadien.buchSlot * skala);
    final kante = BilderbuchMasse.buchSlotAktuellSticker * skala;
    return Semantics(
      container: true,
      label: 'Aktueller Sticker $nummer, Teil $teile von $von',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: BilderbuchMasse.buchSlotHoehe * skala,
            decoration: BoxDecoration(
              color: BilderbuchFarben.karte,
              borderRadius: radius,
              boxShadow: BilderbuchSchatten.buchSlotAktuell(skala),
            ),
            child: Stack(
              children: [
                Center(
                  child: Transform.translate(
                    offset: Offset(0, -BilderbuchMasse.buchSlotAktuellStickerOben * skala),
                    child: Opacity(
                      opacity: 0.35,
                      child: ColorFiltered(
                        colorFilter: sattigungsFilter(1),
                        child: BilderbuchBild(asset, breite: kante, hoehe: kante),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: BilderbuchMasse.buchSlotBalkenSeiten * skala,
                  right: BilderbuchMasse.buchSlotBalkenSeiten * skala,
                  bottom: BilderbuchMasse.buchSlotBalkenUnten * skala,
                  child: Row(
                    children: [
                      for (var i = 0; i < von; i++) ...[
                        if (i > 0) SizedBox(width: BilderbuchMasse.buchSlotBalkenGap * skala),
                        Expanded(
                          child: Container(
                            height: BilderbuchMasse.buchSlotBalkenHoehe * skala,
                            decoration: BoxDecoration(
                              color: i < teile
                                  ? BilderbuchFarben.slotBalken
                                  : BilderbuchFarben.slotBalkenLeer,
                              borderRadius: BorderRadius.circular(
                                BilderbuchRadien.buchSlotBalken * skala,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: -BilderbuchMasse.buchSlotPlayEcke * skala,
            top: -BilderbuchMasse.buchSlotPlayEcke * skala,
            child: _PlayKnopf(onTap: onPlay),
          ),
        ],
      ),
    );
  }
}

/// Play-Knopf des aktuellen Slots: mintfarbener Kreis (64 im Entwurf, Touch-
/// Ziel nie unter 72) mit weißem Pfeil und 5 dp Unterrand in Mint-Dunkel.
class _PlayKnopf extends StatefulWidget {
  const _PlayKnopf({required this.onTap});

  final VoidCallback? onTap;

  @override
  State<_PlayKnopf> createState() => _PlayKnopfState();
}

class _PlayKnopfState extends State<_PlayKnopf> {
  bool _gedrueckt = false;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final groesse = BilderbuchSkala.touchFuer(context, BilderbuchMasse.buchSlotPlay);
    final rand = BilderbuchMasse.buchSlotPlayRand * skala;
    return Semantics(
      container: true,
      button: true,
      label: 'Weiter puzzeln',
      child: Transform.translate(
        offset: Offset(0, _gedrueckt ? rand : 0),
        child: Container(
          key: touchKey('buch-play'),
          width: groesse,
          height: groesse,
          decoration: const BoxDecoration(
            color: BilderbuchFarben.mint,
            shape: BoxShape.circle,
            boxShadow: BilderbuchSchatten.buchPlay,
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: widget.onTap,
              customBorder: const CircleBorder(),
              onHighlightChanged: (aktiv) {
                if (mounted) setState(() => _gedrueckt = aktiv);
              },
              child: Center(
                child: Icon(
                  Icons.play_arrow,
                  size: BilderbuchMasse.buchSlotPlayIcon * skala,
                  color: BilderbuchFarben.karte,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Noch verborgener Slot: halbtransparentes Weiß (45 %) mit gestricheltem
/// Lila-Hell-Rand (4 dp, Radius 32) und Schloss (54).
class _SlotZu extends StatelessWidget {
  const _SlotZu({required this.label});

  /// Semantik-Label („Noch verborgener Sticker 2“).
  final String label;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final radius = BorderRadius.circular(BilderbuchRadien.buchSlot * skala);
    return Semantics(
      container: true,
      label: label,
      image: true,
      child: CustomPaint(
        foregroundPainter: _GestrichelterSlotRand(
          radius: radius,
          farbe: BilderbuchFarben.slotZuRand,
          dicke: BilderbuchMasse.buchSlotRandDicke * skala,
          strich: BilderbuchMasse.buchSlotRandStrich * skala,
          pause: BilderbuchMasse.buchSlotRandPause * skala,
        ),
        child: Container(
          height: BilderbuchMasse.buchSlotHoehe * skala,
          decoration: BoxDecoration(
            color: BilderbuchFarben.slotZuFlaeche,
            borderRadius: radius,
          ),
          child: Center(
            child: Icon(
              Icons.lock,
              size: BilderbuchMasse.buchSchloss * skala,
              color: BilderbuchFarben.schloss,
            ),
          ),
        ),
      ),
    );
  }
}

/// Gestrichelter Rand des verborgenen Slots (geteilt mit dem Spruch-Band und
/// dem Puzzle-Brett, damit Strich und Pause überall gleich aussehen).
class _GestrichelterSlotRand extends CustomPainter {
  const _GestrichelterSlotRand({
    required this.radius,
    required this.farbe,
    required this.dicke,
    required this.strich,
    required this.pause,
  });

  final BorderRadius radius;
  final Color farbe;
  final double dicke;
  final double strich;
  final double pause;

  @override
  void paint(Canvas canvas, Size size) {
    maleGestricheltenRahmen(
      canvas,
      radius.toRRect(Offset.zero & size),
      farbe: farbe,
      dicke: dicke,
      strich: strich,
      pause: pause,
    );
  }

  @override
  bool shouldRepaint(_GestrichelterSlotRand oldWidget) =>
      oldWidget.farbe != farbe ||
      oldWidget.dicke != dicke ||
      oldWidget.strich != strich ||
      oldWidget.pause != pause ||
      oldWidget.radius != radius;
}

// =============================================================================
// Welt-Stickerbuch (Issue #38 AP2: 15 Slots, StickerBuchDesign, Goldrahmen,
// Eck-Deko, 15-Sterne-Fortschritt ohne Ziffern, Hoch- & Querformat)
// =============================================================================

/// Gemeinsames Welt-Stickerbuch-Widget (Entwurf Abschnitt 1, 4, 5 und 6):
/// färbt Hintergrund, Rahmen, Deko und Slots vollständig aus [design] ein und
/// zeigt alle 15 Motive der gewählten [welt] aus `StickerKatalog.motiveFuer`.
class _WeltStickerbuchAnsicht extends StatelessWidget {
  const _WeltStickerbuchAnsicht({
    required this.welt,
    required this.design,
    required this.state,
    required this.constraints,
    required this.onZurueck,
    required this.onFeier,
    required this.onReiter,
    required this.onTon,
    required this.onTonLang,
    required this.tonAn,
  });

  final StickerWelt welt;
  final StickerBuchDesign design;
  final ProgressState state;
  final BoxConstraints constraints;
  final VoidCallback? onZurueck;
  final VoidCallback? onFeier;
  final ValueChanged<BilderbuchReiter>? onReiter;
  final VoidCallback? onTon;
  final VoidCallback? onTonLang;
  final bool tonAn;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final querformat = constraints.maxWidth >= constraints.maxHeight;
    final aussen = math.max(16.0, 24.0 * skala);
    final motive = welten.StickerKatalog.motiveFuer(welt);

    return VorleseMeldung(
      text: StickerbuchTexte.weltAnsage(
        state.anzahlFreigeschalteteSlots,
        welten.StickerKatalog.anzahlSlots,
      ),
      art: VorleseArt.sprechblase,
      child: Material(
        color: BilderbuchFarben.durchsichtig,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(gradient: design.hintergrundVerlauf),
            ),
            if (design.dekoStil == StickerBuchDekoStil.bilder &&
                design.dekoAssets.isNotEmpty)
              Positioned.fill(
                child: _WeltDekoEbene(design: design, skala: skala),
              )
            else if (design.dekoStil == StickerBuchDekoStil.zielfahnenKaro)
              Positioned.fill(
                child: _ZielfahnenKaroDekoEbene(design: design, skala: skala),
              ),
            SafeArea(
              child: Column(
                children: [
                  WeltBuchKopfzeile(
                    design: design,
                    freigeschaltet: state.anzahlFreigeschalteteSlots,
                    gesamt: welten.StickerKatalog.anzahlSlots,
                    buchVoll: state.weltBuchVoll,
                    onZurueck: onZurueck,
                    onFeier: onFeier,
                    onTon: onTon,
                    onTonLang: onTonLang,
                    tonAn: tonAn,
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        aussen,
                        math.max(4.0, 12.0 * skala),
                        aussen,
                        math.max(12.0, 20.0 * skala),
                      ),
                      child: _WeltStickerRasterKarte(
                        design: design,
                        motive: motive,
                        state: state,
                        querformat: querformat,
                      ),
                    ),
                  ),
                  if (onReiter != null)
                    UntereNavigation(
                      aktiv: BilderbuchReiter.buch,
                      onSelect: onReiter!,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dezente Eck-Deko (15–20 % Deckkraft, Entwurf Abschnitt 5): Kronen, Herzen
/// und Zauberstab an den vier Ecken – rein dekorativ (`IgnorePointer` +
/// `ExcludeSemantics`), dekodiert mit `cacheWidth: 256`.
class _WeltDekoEbene extends StatelessWidget {
  const _WeltDekoEbene({required this.design, required this.skala});

  final StickerBuchDesign design;
  final double skala;

  @override
  Widget build(BuildContext context) {
    final assets = design.dekoAssets;
    if (assets.isEmpty) return const SizedBox.shrink();
    final groesse = (116 * skala).clamp(64.0, 140.0);
    String assetAn(int i) => assets[i % assets.length];

    return IgnorePointer(
      child: ExcludeSemantics(
        child: KeyedSubtree(
          key: StickerbuchKeys.deko,
          child: Opacity(
            opacity: design.dekoDeckkraft,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  left: 12 * skala,
                  top: 64 * skala,
                  child: Transform.rotate(
                    angle: -0.20,
                    child: _dekoBild(assetAn(0), groesse),
                  ),
                ),
                Positioned(
                  right: 14 * skala,
                  top: 72 * skala,
                  child: Transform.rotate(
                    angle: 0.18,
                    child: _dekoBild(assetAn(1), groesse * 0.92),
                  ),
                ),
                Positioned(
                  left: 16 * skala,
                  bottom: 96 * skala,
                  child: Transform.rotate(
                    angle: -0.14,
                    child: _dekoBild(assetAn(2), groesse),
                  ),
                ),
                Positioned(
                  right: 14 * skala,
                  bottom: 92 * skala,
                  child: Transform.rotate(
                    angle: 0.22,
                    child: _dekoBild(assetAn(0), groesse * 0.88),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dekoBild(String asset, double groesse) => Image.asset(
    asset,
    width: groesse,
    height: groesse,
    fit: BoxFit.contain,
    cacheWidth: 256,
    filterQuality: FilterQuality.medium,
  );
}

/// Dezente Zielfahnen-Karo-Deko an den vier Ecken der Fahrzeug-Welt (Entwurf
/// Abschnitt 5, 15–20 % Deckkraft, rein dekorativ, ohne `saveLayer`).
class _ZielfahnenKaroDekoEbene extends StatelessWidget {
  const _ZielfahnenKaroDekoEbene({required this.design, required this.skala});

  final StickerBuchDesign design;
  final double skala;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: KeyedSubtree(
          key: StickerbuchKeys.deko,
          child: Opacity(
            opacity: design.dekoDeckkraft,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: ZielfahnenKaroDekoMalerei(skala: skala),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Zeichnet abgerundete, leicht geneigte Zielfahnen-Karo-Embleme an den vier
/// Ecken des Fahrzeug-Stickerbuchs (ohne `saveLayer`).
class ZielfahnenKaroDekoMalerei extends CustomPainter {
  const ZielfahnenKaroDekoMalerei({required this.skala});

  final double skala;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final breite = (122.0 * skala).clamp(72.0, 144.0);
    final hoehe = breite * 0.70;

    final untenAbstand = math.max(96.0, 102.0 * skala);
    final ecken = <(Offset, double)>[
      (Offset(14 * skala + breite / 2, 74 * skala + hoehe / 2), -0.20),
      (
        Offset(size.width - 14 * skala - breite / 2, 78 * skala + hoehe / 2),
        0.18,
      ),
      (
        Offset(18 * skala + breite / 2, size.height - untenAbstand - hoehe / 2),
        -0.14,
      ),
      (
        Offset(
          size.width - 18 * skala - breite / 2,
          size.height - (untenAbstand - 4) - hoehe / 2,
        ),
        0.20,
      ),
    ];

    for (final (mitte, winkel) in ecken) {
      canvas.save();
      canvas.translate(mitte.dx, mitte.dy);
      canvas.rotate(winkel);
      _maleKaroEmblem(canvas, breite, hoehe);
      canvas.restore();
    }
  }

  void _maleKaroEmblem(Canvas canvas, double breite, double hoehe) {
    const spalten = 4;
    const reihen = 3;
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: breite,
      height: hoehe,
    );
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(
        (BilderbuchRadien.weltFeierKachel * 0.65 * skala).clamp(6.0, 14.0),
      ),
    );

    canvas.save();
    canvas.clipRRect(rrect);
    final zellBreite = breite / spalten;
    final zellHoehe = hoehe / reihen;
    final dunkelPaint = Paint()..color = BilderbuchFarben.fahrzeugKaroDunkel;
    final hellPaint = Paint()..color = BilderbuchFarben.fahrzeugKaroHell;

    for (var r = 0; r < reihen; r++) {
      for (var s = 0; s < spalten; s++) {
        final zelle = Rect.fromLTWH(
          rect.left + s * zellBreite,
          rect.top + r * zellHoehe,
          zellBreite + 0.5,
          zellHoehe + 0.5,
        );
        canvas.drawRect(zelle, (r + s).isEven ? dunkelPaint : hellPaint);
      }
    }
    canvas.restore();

    final randPaint = Paint()
      ..color = BilderbuchFarben.fahrzeugKaroDunkel
      ..style = PaintingStyle.stroke
      ..strokeWidth = (2.2 * skala).clamp(1.5, 2.8);
    canvas.drawRRect(rrect, randPaint);
  }

  @override
  bool shouldRepaint(ZielfahnenKaroDekoMalerei oldDelegate) =>
      oldDelegate.skala != skala;
}

/// Die gerahmte 15-Slot-Buchseite: weltabhängiger Rahmen (Gold-Doppellinie
/// oder marineblauer Rahmen mit gelben Diagonalstreifen) um das 3×5- bzw.
/// 5×3-Raster quadratischer Sticker-Zellen (`RepaintBoundary` je Slot).
class _WeltStickerRasterKarte extends StatelessWidget {
  const _WeltStickerRasterKarte({
    required this.design,
    required this.motive,
    required this.state,
    required this.querformat,
  });

  final StickerBuchDesign design;
  final List<welten.StickerMotiv> motive;
  final ProgressState state;
  final bool querformat;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final spalten = querformat ? 5 : 3;
    final reihen = querformat ? 3 : 5;
    final istStreifen =
        design.rahmenStil == StickerBuchRahmenStil.diagonalStreifen;
    final rahmenPadding = istStreifen
        ? math.max(18.0, 26.0 * skala)
        : math.max(14.0, 22.0 * skala);

    final seitenRadius = (BilderbuchRadien.weltBuchSeite * skala).clamp(
      18.0,
      32.0,
    );
    final CustomPainter rahmenPainter = switch (design.rahmenStil) {
      StickerBuchRahmenStil.goldDoppellinie => _GoldDoppelRahmenPainter(
        farbe: design.rahmenFarbe,
        sekundaerFarbe: design.rahmenSekundaerFarbe,
        radius: seitenRadius,
        aussenDicke: (4.0 * skala).clamp(2.5, 4.5),
        innenDicke: (2.0 * skala).clamp(1.2, 2.5),
        abstand: (6.0 * skala).clamp(4.0, 7.0),
      ),
      StickerBuchRahmenStil.diagonalStreifen => DiagonalStreifenRahmenMalerei(
        grundFarbe: design.rahmenFarbe,
        streifenFarbe: design.rahmenSekundaerFarbe,
        radius: seitenRadius,
        dicke: (10.0 * skala).clamp(7.0, 11.5),
        streifenBreite: (13.0 * skala).clamp(9.0, 15.0),
      ),
      StickerBuchRahmenStil.einfach => _GoldDoppelRahmenPainter(
        farbe: design.rahmenFarbe,
        sekundaerFarbe: design.rahmenSekundaerFarbe,
        radius: seitenRadius,
        aussenDicke: (3.0 * skala).clamp(2.0, 4.0),
        innenDicke: 0,
        abstand: 0,
      ),
    };
    return CustomPaint(
      key: StickerbuchKeys.seite,
      foregroundPainter: rahmenPainter,
      child: Container(
        decoration: BoxDecoration(
          color: design.slotOffenFarbe.withValues(alpha: 0.42),
          borderRadius: BorderRadius.circular(seitenRadius),
        ),
        padding: EdgeInsets.all(rahmenPadding),
        child: LayoutBuilder(
          builder: (context, box) {
            final gap = (16.0 * skala).clamp(8.0, 18.0);
            final maxZelleBreite = (box.maxWidth - gap * (spalten - 1)) / spalten;
            final maxZelleHoehe = (box.maxHeight - gap * (reihen - 1)) / reihen;
            final kante = math.max(
              32.0,
              math.min(maxZelleBreite, maxZelleHoehe).floorToDouble(),
            );
            final rasterBreite = kante * spalten + gap * (spalten - 1);
            final rasterHoehe = kante * reihen + gap * (reihen - 1);

            return Center(
              child: SizedBox(
                key: StickerbuchKeys.raster,
                width: rasterBreite,
                height: rasterHoehe,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var reihe = 0; reihe < reihen; reihe++) ...[
                      if (reihe > 0) SizedBox(height: gap),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var spalte = 0; spalte < spalten; spalte++) ...[
                            if (spalte > 0) SizedBox(width: gap),
                            _buildSlot(
                              slotIndex: reihe * spalten + spalte,
                              kante: kante,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSlot({required int slotIndex, required double kante}) {
    final motiv = motive[slotIndex];
    final frei = state.istSlotFreigeschaltet(slotIndex);
    return RepaintBoundary(
      child: _WeltStickerSlot(
        key: StickerbuchKeys.slot(slotIndex),
        slotIndex: slotIndex,
        motiv: motiv,
        frei: frei,
        kante: kante,
        design: design,
      ),
    );
  }
}

/// Einzelner Slot (0..14) im Welt-Stickerbuch: quadratisch, freigeschaltet
/// zeigt den Sticker (contain, ca. 80 % der Zelle, `cacheWidth: 512`),
/// gesperrt einen hellen gestrichelten Umriss in Rahmenfarbe mit Schloss.
class _WeltStickerSlot extends StatelessWidget {
  const _WeltStickerSlot({
    super.key,
    required this.slotIndex,
    required this.motiv,
    required this.frei,
    required this.kante,
    required this.design,
  });

  final int slotIndex;
  final welten.StickerMotiv motiv;
  final bool frei;
  final double kante;
  final StickerBuchDesign design;

  @override
  Widget build(BuildContext context) {
    final radiusWert = (kante * 0.2).clamp(14.0, 26.0);
    final radius = BorderRadius.circular(radiusWert);
    if (frei) {
      final bildKante = kante * 0.80;
      return Semantics(
        container: true,
        image: true,
        label: 'Sticker ${slotIndex + 1} freigeschaltet: ${motiv.schluessel}',
        child: Container(
          width: kante,
          height: kante,
          decoration: BoxDecoration(
            color: design.slotOffenFarbe,
            borderRadius: radius,
            border: Border.all(color: design.slotOffenRandFarbe, width: 2.0),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: BilderbuchFarben.schattenWeich,
                offset: Offset(0, 4),
                blurRadius: 10,
              ),
            ],
          ),
          child: Center(
            child: Image.asset(
              motiv.assetPfad,
              width: bildKante,
              height: bildKante,
              fit: BoxFit.contain,
              cacheWidth: 512,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      );
    }
    return Semantics(
      container: true,
      image: true,
      label: 'Sticker ${slotIndex + 1} noch gesperrt',
      child: CustomPaint(
        foregroundPainter: _GestrichelterSlotRand(
          radius: radius,
          farbe: design.slotZuRand,
          dicke: 2.5,
          strich: 8.0,
          pause: 6.0,
        ),
        child: Container(
          width: kante,
          height: kante,
          decoration: BoxDecoration(
            color: design.slotZuFlaeche,
            borderRadius: radius,
          ),
          child: Center(
            child: Icon(
              Icons.lock_rounded,
              size: (kante * 0.34).clamp(20.0, 46.0),
              color: design.schlossFarbe,
            ),
          ),
        ),
      ),
    );
  }
}

/// Doppelliniger Goldrahmen (#E0A83A) um das Prinzessinnen-Sticker-Raster
/// (Entwurf Abschnitt 5, ohne `saveLayer`).
class _GoldDoppelRahmenPainter extends CustomPainter {
  const _GoldDoppelRahmenPainter({
    required this.farbe,
    required this.sekundaerFarbe,
    required this.radius,
    required this.aussenDicke,
    required this.innenDicke,
    required this.abstand,
  });

  final Color farbe;
  final Color sekundaerFarbe;
  final double radius;
  final double aussenDicke;
  final double innenDicke;
  final double abstand;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final aussenRect = Rect.fromLTWH(
      aussenDicke / 2,
      aussenDicke / 2,
      size.width - aussenDicke,
      size.height - aussenDicke,
    );
    final aussenPaint = Paint()
      ..color = farbe
      ..style = PaintingStyle.stroke
      ..strokeWidth = aussenDicke;
    canvas.drawRRect(
      RRect.fromRectAndRadius(aussenRect, Radius.circular(radius)),
      aussenPaint,
    );

    final inset = aussenDicke + abstand;
    if (size.width > inset * 2 && size.height > inset * 2) {
      final innenRect = Rect.fromLTWH(
        inset,
        inset,
        size.width - inset * 2,
        size.height - inset * 2,
      );
      final innenPaint = Paint()
        ..color = farbe.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = innenDicke;
      final innenRadius = math.max(4.0, radius - abstand);
      canvas.drawRRect(
        RRect.fromRectAndRadius(innenRect, Radius.circular(innenRadius)),
        innenPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_GoldDoppelRahmenPainter oldDelegate) =>
      oldDelegate.farbe != farbe ||
      oldDelegate.sekundaerFarbe != sekundaerFarbe ||
      oldDelegate.radius != radius ||
      oldDelegate.aussenDicke != aussenDicke ||
      oldDelegate.innenDicke != innenDicke ||
      oldDelegate.abstand != abstand;
}

/// Marineblauer Rahmen (#1F4E79) mit gelben Diagonalstreifen (#FFC72C) um das
/// Fahrzeug-Sticker-Raster (Entwurf Abschnitt 5, ohne `saveLayer`).
class DiagonalStreifenRahmenMalerei extends CustomPainter {
  const DiagonalStreifenRahmenMalerei({
    required this.grundFarbe,
    required this.streifenFarbe,
    required this.radius,
    required this.dicke,
    required this.streifenBreite,
  });

  final Color grundFarbe;
  final Color streifenFarbe;
  final double radius;
  final double dicke;
  final double streifenBreite;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final aussenRect = Offset.zero & size;
    final aussenRRect = RRect.fromRectAndRadius(
      aussenRect,
      Radius.circular(radius),
    );
    final innenInset = math.min(
      dicke,
      math.min(size.width, size.height) * 0.25,
    );
    final innenRect = Rect.fromLTWH(
      innenInset,
      innenInset,
      math.max(0, size.width - innenInset * 2),
      math.max(0, size.height - innenInset * 2),
    );
    final innenRRect = RRect.fromRectAndRadius(
      innenRect,
      Radius.circular(math.max(4.0, radius - innenInset)),
    );

    final ringPfad = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(aussenRRect)
      ..addRRect(innenRRect);

    // 1. Marineblauer Rahmen-Ring + 45°-Diagonalstreifen in Gelb (#FFC72C).
    canvas.save();
    canvas.clipPath(ringPfad);
    canvas.drawRect(aussenRect, Paint()..color = grundFarbe);

    final schritt = streifenBreite * 2.15;
    final streifenPaint = Paint()
      ..color = streifenFarbe
      ..style = PaintingStyle.stroke
      ..strokeWidth = streifenBreite * 0.72;
    final diagSpanne = size.width + size.height;
    for (var start = -size.height; start <= diagSpanne; start += schritt) {
      canvas.drawLine(
        Offset(start, 0),
        Offset(start - size.height, size.height),
        streifenPaint,
      );
    }
    canvas.restore();

    // 2. Saubere Außen- und Innenkontur in Rahmenfarbe für klare Bilderbuch-Kanten.
    final kontur = Paint()
      ..color = grundFarbe
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        aussenRect.deflate(0.9),
        Radius.circular(radius),
      ),
      kontur,
    );
    canvas.drawRRect(innenRRect, kontur..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(DiagonalStreifenRahmenMalerei oldDelegate) =>
      oldDelegate.grundFarbe != grundFarbe ||
      oldDelegate.streifenFarbe != streifenFarbe ||
      oldDelegate.radius != radius ||
      oldDelegate.dicke != dicke ||
      oldDelegate.streifenBreite != streifenBreite;
}
