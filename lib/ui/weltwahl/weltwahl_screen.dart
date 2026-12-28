import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app_theme.dart';
import '../../vorlesen/vorlese_scope.dart';
import '../../vorlesen/vorlese_steuerung.dart';
import '../../welten/sticker_katalog.dart';
import '../../welten/sticker_welt.dart';
import '../widgets/hintergrund.dart';
import '../widgets/ink_flaeche.dart';
import '../widgets/skala.dart';

/// Keys des Weltwahl-Screens beim ersten Start (Issue #38 AP1).
///
/// Alle interaktiven Touch-Ziele tragen das projektweite Präfix `touch-`.
class WeltwahlKeys {
  WeltwahlKeys._();

  /// Wurzel des Auswahlbildschirms (weltneutraler Name).
  static const Key screen = ValueKey<String>('weltwahl');

  /// Lautsprecher-Knopf oben rechts (wiederholt die gesprochene Frage).
  static final Key lautsprecher = touchKey('weltwahl-lautsprecher');

  /// Äußere Semantik-Klammer der Welt-Karte.
  static Key karte(StickerWelt welt) =>
      ValueKey<String>('weltwahl-karte-${welt.schluessel}');

  /// Antippbare Fläche der Welt-Karte (die gesamte Karte ist das Touch-Ziel).
  static Key karteTouch(StickerWelt welt) =>
      touchKey('weltwahl-${welt.schluessel}');
}

/// Gesprochene Sätze und Semantik-Beschriftungen des Weltwahl-Screens.
///
/// Auf dem Bildschirm selbst wird kein einziger dieser Sätze als `Text`-Widget
/// gerendert (Anforderung 1 & Kriterium 1: Auswahl ohne Lesetext, Führung
/// ausschließlich über die Sprachausgabe).
class WeltwahlTexte {
  WeltwahlTexte._();

  /// Eingangsfrage beim ersten Start (und bei Tipp auf den Lautsprecher).
  static const String frage =
      'Bist du ein Mädchen oder ein Junge? Tippe auf dein Bild!';

  /// Kurze Bestätigung unmittelbar nach dem Antippen eines Bildes.
  static String bestaetigung(StickerWelt welt) => switch (welt) {
    StickerWelt.prinzessinnen => 'Schön! Deine Prinzessinnen-Welt wartet!',
    StickerWelt.fahrzeuge => 'Schön! Deine Fahrzeug-Welt wartet!',
  };

  /// Semantik-Label der beiden Bildkarten (für Screenreader, kein sichtbarer
  /// Lesetext).
  static String kartenLabel(StickerWelt welt) => switch (welt) {
    StickerWelt.prinzessinnen => 'Mädchen – Prinzessinnen-Welt',
    StickerWelt.fahrzeuge => 'Junge – Fahrzeug-Welt',
  };

  static const String lautsprecherLabel = 'Frage nochmal vorlesen';
}

/// Auswahlbildschirm beim ersten Start (Issue #38 AP1, Entwurf Abschnitt 4):
///
/// - Vollflächiger Bilderbuch-Hintergrund (`bg_wiese`), **kein Lesetext**
///   (keinerlei `Text`-Widgets im Baum).
/// - Zwei große antippbare Bildkarten: Mädchen (`sticker_prinzessin.png`) und
///   Junge (`sticker_polizei.png`), nebeneinander im Querformat und
///   untereinander im Hochformat, jeweils mit weißem Rand, Radius 32, weichem
///   Schatten und sanftem Schwebe-Puls (±2 %, 2 s).
/// - Lautsprecher-Knopf oben rechts (≥ 72 × 72 dp) wiederholt die Frage.
/// - Beim Erscheinen spricht die Sprachausgabe automatisch die Frage.
/// - Beim Antippen wird die Wahl sofort über [onWahl] gespeichert, weitere
///   Taps werden ignoriert, die gewählte Karte skaliert auf 1,08 (180 ms)
///   während die übrige Fläche abdunkelt, die Sprachausgabe bestätigt die
///   Wahl, und nach insgesamt 1,1 s (Fade 400 ms, ≤ 1,2 s) ruft der Screen
///   [onFertig] auf, um die App freizugeben.
class WeltwahlScreen extends StatefulWidget {
  const WeltwahlScreen({
    super.key,
    required this.onWahl,
    this.onFertig,
    this.onSprechen,
    this.animieren = true,
  });

  /// Wird sofort beim Antippen einer Karte aufgerufen (lokales Speichern).
  final ValueChanged<StickerWelt> onWahl;

  /// Wird am Ende der kurzen Bestätigungs-Blende (≤ 1,2 s) aufgerufen,
  /// damit die Shell den Home-Screen freigibt.
  final VoidCallback? onFertig;

  /// Optionales kurzes Audio-Echo beim Tippen auf den Lautsprecher.
  final VoidCallback? onSprechen;

  /// Schaltet den Schwebe-Puls ein/aus (respektiert zusätzlich
  /// `MediaQuery.disableAnimations`).
  final bool animieren;

  /// Gesamtdauer der Bestätigung inkl. 400-ms-Ausblenden (≤ 1,2 s).
  static const Duration bestaetigungsDauer = Duration(milliseconds: 1100);

  /// Dauer des Hochskalierens (1,0 → 1,08) und Abdunkelns nach dem Tap.
  static const Duration skalierungsDauer = Duration(milliseconds: 180);

  /// Zeitpunkt, ab dem die 400-ms-Blende startet (700 ms .. 1100 ms).
  static const Duration blendeStart = Duration(milliseconds: 700);

  /// Periode des sanften Schwebe-Pulses (±2 %).
  static const Duration pulsDauer = Duration(milliseconds: 2000);

  @override
  State<WeltwahlScreen> createState() => _WeltwahlScreenState();
}

class _WeltwahlScreenState extends State<WeltwahlScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pulsController = AnimationController(
    vsync: this,
    duration: WeltwahlScreen.pulsDauer,
  );

  late final Animation<double> _pulsSkala = Tween<double>(
    begin: 0.98,
    end: 1.02,
  ).animate(
    CurvedAnimation(parent: _pulsController, curve: Curves.easeInOutSine),
  );

  late final AnimationController _bestaetigungController = AnimationController(
    vsync: this,
    duration: WeltwahlScreen.bestaetigungsDauer,
  );

  late final Animation<double> _wahlSkala = Tween<double>(
    begin: 1.0,
    end: 1.08,
  ).animate(
    CurvedAnimation(
      parent: _bestaetigungController,
      curve: Interval(
        0.0,
        WeltwahlScreen.skalierungsDauer.inMilliseconds /
            WeltwahlScreen.bestaetigungsDauer.inMilliseconds,
        curve: Curves.easeOutCubic,
      ),
    ),
  );

  late final Animation<double> _dimDeckkraft = Tween<double>(
    begin: 1.0,
    end: 0.35,
  ).animate(
    CurvedAnimation(
      parent: _bestaetigungController,
      curve: Interval(
        0.0,
        WeltwahlScreen.skalierungsDauer.inMilliseconds /
            WeltwahlScreen.bestaetigungsDauer.inMilliseconds,
        curve: Curves.easeOutCubic,
      ),
    ),
  );

  late final Animation<double> _gesamtDeckkraft = Tween<double>(
    begin: 1.0,
    end: 0.0,
  ).animate(
    CurvedAnimation(
      parent: _bestaetigungController,
      curve: Interval(
        WeltwahlScreen.blendeStart.inMilliseconds /
            WeltwahlScreen.bestaetigungsDauer.inMilliseconds,
        1.0,
        curve: Curves.easeOutCubic,
      ),
    ),
  );

  StickerWelt? _gewaehlt;
  bool _frageGemeldet = false;
  bool _fertigGemeldet = false;
  VorleseSteuerung? _vorlesen;

  @override
  void initState() {
    super.initState();
    _bestaetigungController.addStatusListener(_onBestaetigungStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _vorlesen = VorleseScope.maybeOf(context);
    final sichtbar = vorleseSichtbar(context);
    if (sichtbar && !_frageGemeldet && _gewaehlt == null) {
      _frageGemeldet = true;
      _vorlesen?.melden(WeltwahlTexte.frage, art: VorleseArt.sprechblase);
    }
    _aktualisierePuls();
  }

  @override
  void didUpdateWidget(WeltwahlScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animieren != widget.animieren) {
      _aktualisierePuls();
    }
  }

  void _aktualisierePuls() {
    final reduziert = MediaQuery.disableAnimationsOf(context);
    final sollLaufen = widget.animieren && !reduziert && _gewaehlt == null;
    if (sollLaufen) {
      if (!_pulsController.isAnimating) {
        _pulsController.repeat(reverse: true);
      }
    } else {
      if (_pulsController.isAnimating) {
        _pulsController.stop();
      }
      _pulsController.value = 0.5;
    }
  }

  void _onBestaetigungStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_fertigGemeldet) {
      _fertigGemeldet = true;
      widget.onFertig?.call();
    }
  }

  void _frageWiederholen() {
    if (_gewaehlt != null) return;
    widget.onSprechen?.call();
    _vorlesen?.melden(
      WeltwahlTexte.frage,
      art: VorleseArt.sprechblase,
      erzwingen: true,
    );
  }

  void _waehle(StickerWelt welt) {
    // Taps während der Bestätigung ignorieren.
    if (_gewaehlt != null) return;
    setState(() => _gewaehlt = welt);
    _pulsController.stop();
    // Wahl sofort lokal speichern.
    widget.onWahl(welt);
    // Kurze Bestätigung per Sprachausgabe.
    _vorlesen?.melden(
      WeltwahlTexte.bestaetigung(welt),
      art: VorleseArt.sprechblase,
      erzwingen: true,
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      _bestaetigungController.value = 1.0;
      _onBestaetigungStatus(AnimationStatus.completed);
    } else {
      _bestaetigungController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _bestaetigungController
      ..removeStatusListener(_onBestaetigungStatus)
      ..dispose();
    _pulsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _gesamtDeckkraft,
      child: BilderbuchHintergrund(
        bild: BilderbuchAssets.bgWiese,
        child: Scaffold(
          key: WeltwahlKeys.screen,
          backgroundColor: BilderbuchFarben.durchsichtig,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final flaeche = Size(
                  constraints.maxWidth,
                  constraints.maxHeight,
                );
                final skala = BilderbuchSkala.fuer(flaeche);
                return BilderbuchSkala(
                  faktor: skala,
                  child: _Inhalt(
                    flaeche: flaeche,
                    gewaehlt: _gewaehlt,
                    pulsSkala: _pulsSkala,
                    wahlSkala: _wahlSkala,
                    dimDeckkraft: _dimDeckkraft,
                    onWahl: _waehle,
                    onLautsprecher: _frageWiederholen,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Inhalt extends StatelessWidget {
  const _Inhalt({
    required this.flaeche,
    required this.gewaehlt,
    required this.pulsSkala,
    required this.wahlSkala,
    required this.dimDeckkraft,
    required this.onWahl,
    required this.onLautsprecher,
  });

  final Size flaeche;
  final StickerWelt? gewaehlt;
  final Animation<double> pulsSkala;
  final Animation<double> wahlSkala;
  final Animation<double> dimDeckkraft;
  final ValueChanged<StickerWelt> onWahl;
  final VoidCallback onLautsprecher;

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    final aussen = math.max(
      BilderbuchMasse.weltwahlAbstandMin,
      BilderbuchMasse.weltwahlAussen * s,
    );
    final abstand = math.max(
      BilderbuchMasse.weltwahlAbstandMin,
      BilderbuchMasse.weltwahlAbstand * s,
    );
    final knopfGroesse = BilderbuchSkala.touchFuer(
      context,
      BilderbuchMasse.weltwahlLautsprecher,
    );
    final kopfUnten = BilderbuchMasse.weltwahlKopfUnten * s;
    final querformat = flaeche.width > flaeche.height;

    final verfuegbareBreite = math.max(0.0, flaeche.width - 2 * aussen);
    final verfuegbareHoehe = math.max(
      0.0,
      flaeche.height - 2 * aussen - knopfGroesse - kopfUnten,
    );

    final double kartenBreite;
    final double kartenHoehe;
    if (querformat) {
      kartenBreite = math.min(
        flaeche.width * BilderbuchMasse.weltwahlQuerBreitenAnteil,
        math.max(BilderbuchMasse.touchMin, (verfuegbareBreite - abstand) / 2),
      );
      kartenHoehe = math.min(
        flaeche.height * BilderbuchMasse.weltwahlQuerHoehenAnteil,
        math.max(BilderbuchMasse.touchMin, verfuegbareHoehe),
      );
    } else {
      kartenBreite = math.min(
        verfuegbareBreite,
        BilderbuchMasse.weltwahlMaxKartenBreiteHoch * s,
      );
      kartenHoehe = math.min(
        math.max(BilderbuchMasse.touchMin, (verfuegbareHoehe - abstand) / 2),
        BilderbuchMasse.weltwahlMaxKartenHoeheHoch * s,
      );
    }

    Widget baueKarte(StickerWelt welt) => _WeltwahlKarte(
      welt: welt,
      breite: kartenBreite,
      hoehe: kartenHoehe,
      gewaehlt: gewaehlt,
      pulsSkala: pulsSkala,
      wahlSkala: wahlSkala,
      dimDeckkraft: dimDeckkraft,
      onTap: () => onWahl(welt),
    );

    final karten = querformat
        ? Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              baueKarte(StickerWelt.prinzessinnen),
              SizedBox(width: abstand),
              baueKarte(StickerWelt.fahrzeuge),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              baueKarte(StickerWelt.prinzessinnen),
              SizedBox(height: abstand),
              baueKarte(StickerWelt.fahrzeuge),
            ],
          );

    return Padding(
      padding: EdgeInsets.all(aussen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: FadeTransition(
              opacity: gewaehlt == null
                  ? const AlwaysStoppedAnimation<double>(1.0)
                  : dimDeckkraft,
              child: _LautsprecherKnopf(
                groesse: knopfGroesse,
                onTap: onLautsprecher,
              ),
            ),
          ),
          SizedBox(height: kopfUnten),
          Expanded(child: Center(child: karten)),
        ],
      ),
    );
  }
}

/// Runder weißer Lautsprecher-Knopf oben rechts (≥ 72 × 72 dp, ohne Text).
class _LautsprecherKnopf extends StatelessWidget {
  const _LautsprecherKnopf({required this.groesse, required this.onTap});

  final double groesse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    return Semantics(
      button: true,
      label: WeltwahlTexte.lautsprecherLabel,
      child: Container(
        width: groesse,
        height: groesse,
        decoration: const BoxDecoration(
          color: BilderbuchFarben.karte,
          shape: BoxShape.circle,
          boxShadow: BilderbuchSchatten.rund,
        ),
        child: Material(
          color: BilderbuchFarben.durchsichtig,
          shape: const CircleBorder(),
          child: InkWell(
            key: WeltwahlKeys.lautsprecher,
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Center(
              child: Icon(
                Icons.volume_up,
                size: BilderbuchMasse.weltwahlLautsprecherIcon * s,
                color: BilderbuchFarben.lila,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Einzelne Bildkarte des Weltwahl-Screens: weißer Rahmen, Radius 32, weicher
/// Schatten, zentrierter Sticker (`cacheWidth <= 512`) mit Schwebe-Puls.
class _WeltwahlKarte extends StatelessWidget {
  const _WeltwahlKarte({
    required this.welt,
    required this.breite,
    required this.hoehe,
    required this.gewaehlt,
    required this.pulsSkala,
    required this.wahlSkala,
    required this.dimDeckkraft,
    required this.onTap,
  });

  final StickerWelt welt;
  final double breite;
  final double hoehe;
  final StickerWelt? gewaehlt;
  final Animation<double> pulsSkala;
  final Animation<double> wahlSkala;
  final Animation<double> dimDeckkraft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final radius = BorderRadius.circular(BilderbuchRadien.karte * s);
    final rahmen = BilderbuchMasse.weltwahlRahmen * s;
    final innen = BilderbuchMasse.weltwahlKartenPadding * s;

    final stickerKante = math.max(
      BilderbuchMasse.touchMin,
      math.min(breite, hoehe) - 2 * (innen + rahmen),
    );
    final cacheBreite = math.min(
      BilderbuchMasse.weltwahlStickerCacheMax,
      math.max(1, (stickerKante * dpr).round()),
    );

    final verlauf = switch (welt) {
      StickerWelt.prinzessinnen => BilderbuchFarben.weltwahlPrinzessin,
      StickerWelt.fahrzeuge => BilderbuchFarben.weltwahlPolizei,
    };
    final randFarbe = switch (welt) {
      StickerWelt.prinzessinnen => BilderbuchFarben.weltwahlPrinzessinRand,
      StickerWelt.fahrzeuge => BilderbuchFarben.weltwahlPolizeiRand,
    };

    final istAusgewaehlt = gewaehlt == welt;
    final istAbgedunkelt = gewaehlt != null && gewaehlt != welt;

    Widget karte = Container(
      width: breite,
      height: hoehe,
      decoration: BoxDecoration(
        gradient: verlauf,
        borderRadius: radius,
        border: Border.all(color: BilderbuchFarben.karte, width: rahmen),
        boxShadow: BilderbuchSchatten.weltKarte(randFarbe, s),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          color: BilderbuchFarben.durchsichtig,
          child: InkFlaeche(
            key: WeltwahlKeys.karteTouch(welt),
            onTap: gewaehlt == null ? onTap : null,
            borderRadius: radius,
            splashColor: BilderbuchFarben.karte.withValues(alpha: 0.25),
            highlightColor: BilderbuchFarben.durchsichtig,
            child: Padding(
              padding: EdgeInsets.all(innen),
              child: Center(
                child: ScaleTransition(
                  scale: gewaehlt == null
                      ? pulsSkala
                      : const AlwaysStoppedAnimation<double>(1.0),
                  child: Image.asset(
                    StickerKatalog.wahlBildFuer(welt),
                    width: stickerKante,
                    height: stickerKante,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                    cacheWidth: cacheBreite,
                    excludeFromSemantics: true,
                    gaplessPlayback: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (istAusgewaehlt) {
      karte = ScaleTransition(scale: wahlSkala, child: karte);
    } else if (istAbgedunkelt) {
      karte = FadeTransition(opacity: dimDeckkraft, child: karte);
    }

    return RepaintBoundary(
      child: Semantics(
        key: WeltwahlKeys.karte(welt),
        button: true,
        selected: istAusgewaehlt,
        label: WeltwahlTexte.kartenLabel(welt),
        child: karte,
      ),
    );
  }
}
