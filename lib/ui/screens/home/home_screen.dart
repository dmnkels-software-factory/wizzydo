import 'package:material_ui/material_ui.dart';

import '../../../app_theme.dart';
import '../../../games/game_registry.dart';
import '../../../progress/progress_scope.dart';
import '../../../progress/progress_state.dart';
import '../../widgets/bild_filter.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/kopfleiste.dart';
import '../../widgets/skala.dart';
import '../../widgets/sterne_reihe.dart';
import '../../widgets/untere_navigation.dart';
import '../../widgets/wizzy_sprechblase.dart';

/// Texte des Home-Screens (Entwurf 01_home).
class HomeTexte {
  HomeTexte._();

  static const String begruessung = 'Was spielen wir heute?';
}

/// Home-Screen im Bilderbuch-Stil (Entwurf 01_home): Kopfleiste mit Stufen-,
/// Stern- und Münz-Pille sowie Lautsprecher, Wizzy-Sprechblase, 2×2-Spiel-
/// Karten mit Illustration, Sternen und Fortschritts-Zähler, unten die
/// Navigation. Tap auf eine Karte öffnet das Spiel ([onSpiel]), die Reiter
/// melden sich über [onReiter].
///
/// Zähler-Bindung (Design-Hinweis): Stern-Pille = XP, Münze = Münzbestand,
/// Stufe = Klassenstufe; Sterne je Karte = Fortschrittsdrittel, der Zähler
/// rechts = Spiel-Fortschritt (Puzzle 0..15 Teile, sonst 0..4 Sticker bzw.
/// Urkunden). Der Zustand kommt aus dem [ProgressScope] der App; für Tests
/// und Goldens kann er mit [stand] vorgegeben werden.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onSpiel,
    required this.onReiter,
    this.onTon,
    this.onTonLang,
    this.tonAn = true,
    this.onSprechen,
    this.stand,
  });

  final ValueChanged<SpielId> onSpiel;
  final ValueChanged<BilderbuchReiter> onReiter;

  /// Lautsprecher-Knopf: Tippen schaltet den Ton; `null` blendet ihn aus.
  final VoidCallback? onTon;

  /// Langes Drücken auf den Lautsprecher-Knopf (Ton-Einstellungen).
  final VoidCallback? onTonLang;
  final bool tonAn;

  /// Tippen auf die Sprechblase (wiederholt die Ansage, siehe Konvention).
  final VoidCallback? onSprechen;

  /// Fester Fortschritt statt [ProgressScope] (Tests/Goldens).
  final ProgressState? stand;

  @override
  Widget build(BuildContext context) {
    final controller = stand == null ? ProgressScope.maybeOf(context) : null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final skala = BilderbuchSkala.fuer(
          Size(constraints.maxWidth, constraints.maxHeight),
        );
        return BilderbuchSkala(
          faktor: skala,
          child: BilderbuchHintergrund(
            bild: BilderbuchAssets.bgWiese,
            child: Material(
              color: Colors.transparent,
              child: SafeArea(
                child: AnimatedBuilder(
                  animation: controller ?? const _KeinListenable(),
                  builder: (context, _) => _inhalt(
                    context,
                    stand ?? controller?.state ?? const ProgressState(),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _inhalt(BuildContext context, ProgressState state) {
    final skala = BilderbuchSkala.of(context);
    return Column(
      children: [
        Kopfleiste(
          stufe: state.klasse,
          sterne: state.xp,
          muenzen: state.muenzen,
          onTon: onTon,
          onTonLang: onTonLang,
          tonAn: tonAn,
        ),
        SizedBox(height: 30 * skala),
        WizzySprechblase(
          text: HomeTexte.begruessung,
          onSprechen: onSprechen,
        ),
        Expanded(
          child: SingleChildScrollView(
            primary: false,
            padding: EdgeInsets.fromLTRB(
              BilderbuchMasse.spielkarteAussen * skala,
              BilderbuchMasse.spielkarteOben * skala,
              BilderbuchMasse.spielkarteAussen * skala,
              BilderbuchMasse.spielkarteRand * skala,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _SpielKarte(
                        daten: _SpielKarten.puzzle,
                        state: state,
                        onTap: () => onSpiel(SpielId.puzzle),
                      ),
                    ),
                    SizedBox(width: BilderbuchMasse.spielkarteGap * skala),
                    Expanded(
                      child: _SpielKarte(
                        daten: _SpielKarten.schatzsuche,
                        state: state,
                        onTap: () => onSpiel(SpielId.schatzsuche),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: BilderbuchMasse.spielkarteGap * skala),
                Row(
                  children: [
                    Expanded(
                      child: _SpielKarte(
                        daten: _SpielKarten.markt,
                        state: state,
                        onTap: () => onSpiel(SpielId.markt),
                      ),
                    ),
                    SizedBox(width: BilderbuchMasse.spielkarteGap * skala),
                    Expanded(
                      child: _SpielKarte(
                        daten: _SpielKarten.duell,
                        state: state,
                        onTap: () => onSpiel(SpielId.duell),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        UntereNavigation(
          aktiv: BilderbuchReiter.spielen,
          onSelect: onReiter,
        ),
      ],
    );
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

/// Daten einer Spielkarte (Entwurf 01_home, `build.py` SPIELE).
class _SpielKartenDaten {
  const _SpielKartenDaten({
    required this.id,
    required this.titel,
    required this.verlauf,
    required this.rand,
  });

  final SpielId id;
  final String titel;
  final LinearGradient verlauf;
  final Color rand;

  int wert(ProgressState state) => switch (id) {
    SpielId.puzzle => state.solvedPuzzles,
    SpielId.schatzsuche => state.schatzSticker,
    SpielId.markt => state.marktSticker,
    SpielId.duell => state.duellUrkunden,
  };

  int maximum(ProgressState state) => switch (id) {
    SpielId.puzzle => ProgressState.totalPuzzles,
    SpielId.schatzsuche => ProgressState.schatzStickerCount,
    SpielId.markt => ProgressState.marktStickerCount,
    SpielId.duell => ProgressState.duellUrkundenCount,
  };
}

class _SpielKarten {
  _SpielKarten._();

  static const puzzle = _SpielKartenDaten(
    id: SpielId.puzzle,
    titel: 'Puzzeln',
    verlauf: BilderbuchFarben.kartePuzzle,
    rand: BilderbuchFarben.kartePuzzleRand,
  );
  static const schatzsuche = _SpielKartenDaten(
    id: SpielId.schatzsuche,
    titel: 'Schatzsuche',
    verlauf: BilderbuchFarben.karteSchatz,
    rand: BilderbuchFarben.karteSchatzRand,
  );
  static const markt = _SpielKartenDaten(
    id: SpielId.markt,
    titel: 'Mathe-Markt',
    verlauf: BilderbuchFarben.karteMarkt,
    rand: BilderbuchFarben.karteMarktRand,
  );
  static const duell = _SpielKartenDaten(
    id: SpielId.duell,
    titel: 'Rechen-Duell',
    verlauf: BilderbuchFarben.karteDuell,
    rand: BilderbuchFarben.karteDuellRand,
  );
}

/// Spielkarte: Verlauf 160°, Radius 40, 10 dp Unterrand, Deko-Kreis oben
/// rechts (Weiß 15 %), Illustration (214 dp), Titel Fredoka 700/36 Weiß,
/// Sterne 34 dp und Zähler-Pille (Schwarz 16 %). Ganze Fläche tappbar, Key
/// `home-<id>` (bestehender Key, bleibt stabil).
class _SpielKarte extends StatelessWidget {
  const _SpielKarte({
    required this.daten,
    required this.state,
    required this.onTap,
  });

  final _SpielKartenDaten daten;
  final ProgressState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final radius = BorderRadius.circular(BilderbuchRadien.karteGross * skala);
    final wert = daten.wert(state);
    final maximum = daten.maximum(state);
    return RepaintBoundary(
      child: Semantics(
        button: true,
        label: '${daten.titel} starten',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: ValueKey<String>('home-${daten.id.name}'),
            onTap: onTap,
            borderRadius: radius,
            splashColor: Colors.white.withValues(alpha: 0.18),
            highlightColor: Colors.transparent,
            child: Container(
              height: BilderbuchMasse.spielkarteHoehe * skala,
              decoration: BoxDecoration(
                gradient: daten.verlauf,
                borderRadius: radius,
                boxShadow: BilderbuchSchatten.spielkarte(daten.rand),
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: Stack(
                  children: [
                    Positioned(
                      right: -40 * skala,
                      top: -40 * skala,
                      child: Container(
                        width: BilderbuchMasse.spielkarteDeko * skala,
                        height: BilderbuchMasse.spielkarteDeko * skala,
                        decoration: const BoxDecoration(
                          color: BilderbuchFarben.karteDeko,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: BilderbuchMasse.spielkartePaddingVertikal * skala,
                        horizontal:
                            BilderbuchMasse.spielkartePaddingHorizontal * skala,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            height: BilderbuchMasse.spielkarteIllustration * skala,
                            child: _Illustration(id: daten.id),
                          ),
                          Text(
                            daten.titel,
                            maxLines: 1,
                            style: skaliertext(
                              context,
                              BilderbuchSchrift.kartenTitel,
                            ),
                          ),
                          SizedBox(height: 8 * skala),
                          Row(
                            children: [
                              SterneReihe(
                                anzahl: SterneReihe.fuerFortschritt(
                                  wert,
                                  maximum,
                                ),
                                groesse: BilderbuchMasse.sternKarte,
                              ),
                              SizedBox(width: 8 * skala),
                              // Zähler-Pille rechts; wird sie unter breiten
                              // Ersatzschriften (Tests) zu breit, schrumpft
                              // sie als Ganzes, statt die Reihe zu überladen.
                              Flexible(
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Container(
                                      padding: EdgeInsets.fromLTRB(
                                        14 * skala,
                                        4 * skala,
                                        14 * skala,
                                        4 * skala,
                                      ),
                                      decoration: BoxDecoration(
                                        color: BilderbuchFarben.karteZaehler,
                                        borderRadius: BorderRadius.circular(
                                          BilderbuchRadien.kartenZaehler * skala,
                                        ),
                                      ),
                                      child: Text(
                                        '$wert / $maximum',
                                        maxLines: 1,
                                        style: skaliertext(
                                          context,
                                          BilderbuchSchrift.kartenZaehler,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Illustrationen der vier Karten aus `assets/ui/` (Maße und Stellungen aus
/// `build.py`): Puzzleteil (118, −12°, aufgehellt) + Sticker-Stern (96),
/// offene Truhe (150) + rosa Kristall (64), Apfel (92) + 10-€-Schein (120,
/// −8°), Funki (150).
class _Illustration extends StatelessWidget {
  const _Illustration({required this.id});

  final SpielId id;

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    Widget bild(String asset, double breite) =>
        BilderbuchBild(asset, breite: breite * s);
    switch (id) {
      case SpielId.puzzle:
        return Stack(
          alignment: Alignment.center,
          children: [
            Transform.translate(
              offset: Offset(-35 * s, -14 * s),
              child: Transform.rotate(
                angle: -0.2094,
                child: ColorFiltered(
                  colorFilter: puzzleteilFilter,
                  child: bild(BilderbuchAssets.puzzleteil, 118),
                ),
              ),
            ),
            Transform.translate(
              offset: Offset(46 * s, 20 * s),
              child: bild(BilderbuchAssets.stickerStern, 96),
            ),
          ],
        );
      case SpielId.schatzsuche:
        return Stack(
          alignment: Alignment.center,
          children: [
            Transform.translate(
              offset: Offset(-17 * s, 0),
              child: bild(BilderbuchAssets.truheOffen, 150),
            ),
            Transform.translate(
              offset: Offset(60 * s, 29 * s),
              child: bild(BilderbuchAssets.kristallPink, 64),
            ),
          ],
        );
      case SpielId.markt:
        return Stack(
          alignment: Alignment.center,
          children: [
            Transform.translate(
              offset: Offset(-50 * s, -13 * s),
              child: bild(BilderbuchAssets.apfel, 92),
            ),
            Transform.translate(
              offset: Offset(36 * s, 28 * s),
              child: Transform.rotate(
                angle: -0.1396,
                child: bild(BilderbuchAssets.schein10, 120),
              ),
            ),
          ],
        );
      case SpielId.duell:
        return bild(BilderbuchAssets.drache, 150);
    }
  }
}
