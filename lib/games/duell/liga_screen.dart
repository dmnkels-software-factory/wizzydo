import 'package:material_ui/material_ui.dart';

import '../../app_theme.dart';
import '../../audio/audio_scope.dart';
import '../../audio/audio_service.dart';
import '../../progress/progress_controller.dart';
import '../../progress/progress_scope.dart';
import '../../ui/screens/duel/liga_karte.dart';
import '../../ui/screens/duel/liga_keys.dart';
import '../../ui/widgets/hintergrund.dart';
import '../../ui/widgets/kopfleiste.dart';
import '../../ui/widgets/skala.dart';
import '../../ui/widgets/wizzy_sprechblase.dart';
import '../../widgets/sound_settings.dart';
import 'liga.dart';

/// Liga-Übersicht des Blitz-Rechen-Duells (N12-3) im Bilderbuch-Stil (AP8,
/// Entwurf 08_ligen): auf der Arena (`bg_arena`) die Kopfleiste mit dem
/// runden Zurück-Knopf, dem Titel „Ligen“ in Weiß und dem Lautsprecher;
/// darunter Funki (`drache_freut`, 220 hoch, mittig); dann die vier
/// Liga-Karten von Gold oben bis Holz unten – die aktuelle Liga mit Gelb-Ring,
/// ihren Sieg-Kreisen (3 Siege bis zum Aufstieg) und dem Bonbon-Knopf
/// „Spielen“, geschaffte Ligen mit „Urkunde geschafft!“, gesperrte grau und
/// halb durchsichtig mit „Noch gesperrt“ – und unten Wizzys Sprechblase
/// („Noch 1 Sieg bis zur Silber-Urkunde!“).
///
/// Der Fortschritt kommt aus `lib/progress` (ProgressScope); ohne Scope
/// (Tests/Goldens ohne App-Wurzel) zeigt der Screen den Startzustand.
/// „Spielen“ führt über [onSpielen] zurück ins Duell (Standard: Zurück).
class LigaScreen extends StatefulWidget {
  const LigaScreen({super.key, this.onSpielen});

  /// Aktion des Knopfs „Spielen“ der aktuellen Liga; `null` = zurück
  /// (`Navigator.maybePop`), also zurück ins Duell, aus dem die Übersicht
  /// über das Liga-Badge geöffnet wurde.
  final VoidCallback? onSpielen;

  @override
  State<LigaScreen> createState() => _LigaScreenState();
}

class _LigaScreenState extends State<LigaScreen> {
  ProgressController? _scopedController;
  ProgressController? _ownController;
  AudioService? _audio;

  ProgressController get _controller =>
      _scopedController ?? (_ownController ??= ProgressController());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scopedController = ProgressScope.maybeOf(context);
    // Mit Abhängigkeit: Der Lautsprecher-Knopf folgt dem Schalterzustand.
    _audio = context.dependOnInheritedWidgetOfExactType<AudioScope>()?.notifier;
  }

  @override
  void dispose() {
    _ownController?.dispose();
    super.dispose();
  }

  void _zurueck() => Navigator.of(context).maybePop();

  void _spielen() {
    final aktion = widget.onSpielen;
    if (aktion != null) {
      aktion();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final liga = _controller.duellLiga;
    final siege = _controller.duellSiege;
    final urkunden = _controller.duellUrkunden;
    return LayoutBuilder(
      builder: (context, constraints) {
        final skala = BilderbuchSkala.fuer(
          Size(constraints.maxWidth, constraints.maxHeight),
        );
        return BilderbuchSkala(
          faktor: skala,
          child: BilderbuchHintergrund(
            bild: BilderbuchAssets.bgArena,
            child: Scaffold(
              backgroundColor: BilderbuchFarben.durchsichtig,
              // Der Builder liegt unter der BilderbuchSkala: Der Inhalt liest
              // den Maßstab über seinen Kontext (nicht den der LayoutBuilder-
              // Ebene, dort gilt 1,0).
              body: SafeArea(
                child: Builder(
                  builder: (context) =>
                      _inhalt(context, liga, siege, urkunden),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _inhalt(
    BuildContext context,
    int liga,
    int siege,
    int urkunden,
  ) {
    final skala = BilderbuchSkala.of(context);
    final audio = _audio;
    return Column(
      children: [
        Kopfleiste(
          titel: LigaTexte.titel,
          titelFarbe: BilderbuchFarben.karte,
          zurueckKey: LigaKeys.zurueck,
          onZurueck: _zurueck,
          onTon: audio?.toggle,
          onTonLang: audio == null
              ? null
              : () => showSoundSettings(context),
          tonAn: audio?.isOn ?? true,
          // Der Entwurf lässt unter den Karten nur 20 px frei: Die Leiste
          // belegt deshalb auch auf dem Fire HD 10 (Maßstab 0,75) nur ihre
          // Entwurfshöhe; die 72-dp-Knöpfe ragen in den freien Rand neben
          // Funki, statt die Karten 18 dp in Wizzys Sprechblase zu drängen.
          entwurfsHoehe: true,
        ),
        SizedBox(height: BilderbuchMasse.ligenDracheOben * skala),
        BilderbuchBild(
          BilderbuchAssets.dracheFreut,
          key: LigaKeys.drache,
          hoehe: BilderbuchMasse.ligenDracheHoehe * skala,
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              BilderbuchMasse.ligenKartenAussen * skala,
              BilderbuchMasse.ligenKartenOben * skala,
              BilderbuchMasse.ligenKartenAussen * skala,
              0,
            ),
            // Die vier Karten passen auf beiden Zielgrößen ohne Scrollen;
            // die Liste fängt nur kleinere Flächen ab, ohne zu überlaufen.
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: DuellLiga.anzahl,
              separatorBuilder: (_, _) =>
                  SizedBox(height: BilderbuchMasse.ligenKarteGap * skala),
              // Der Entwurf zeigt die höchste Liga oben (Gold → Holz).
              itemBuilder: (context, position) {
                final index = DuellLiga.anzahl - 1 - position;
                // Die aktuelle Liga bleibt auch mit allen Urkunden die
                // aktuelle (Knopf „Spielen“, Sieg-Kreise); darunter liegende
                // Ligen sind geschafft, darüber liegende gesperrt.
                final zustand = index == liga
                    ? LigaKarteZustand.aktuell
                    : index < liga || urkunden > index
                    ? LigaKarteZustand.geschafft
                    : LigaKarteZustand.gesperrt;
                return LigaKarte(
                  key: LigaKeys.karte(index),
                  liga: DuellLiga.fuerIndex(index),
                  zustand: zustand,
                  siege: index == liga ? siege : 0,
                  medailleKey: LigaKeys.urkunde(index),
                  statusKey: LigaKeys.status,
                  spielenKey: LigaKeys.spielen,
                  onSpielen: _spielen,
                );
              },
            ),
          ),
        ),
        WizzySprechblase(
          text: LigaTexte.wizzyText(
            siegeBisAufstieg: DuellLiga.siegeBisAufstieg - siege,
            liga: DuellLiga.fuerIndex(liga),
            alleUrkunden: urkunden >= DuellLiga.anzahl,
          ),
          hoehe: BilderbuchMasse.ligenWizzyHoehe,
          onSprechen: audio?.snap,
          blaseKey: LigaKeys.sprechblase,
        ),
        SizedBox(height: BilderbuchMasse.ligenUnten * skala),
      ],
    );
  }
}
