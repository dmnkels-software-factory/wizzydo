import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderIndexedStack, RenderOffstage;
import 'package:material_ui/material_ui.dart';

import '../../../app_theme.dart';
import '../../../audio/audio_scope.dart';
import '../../../audio/audio_service.dart';
import '../../../audio/presets.dart';
import '../../../audio/tone_settings.dart';
import '../../../core/pause/app_bottom_sheet.dart';
import '../../../core/pause/pausen_scope.dart';
import '../../../core/pause/pausen_steuerung.dart';
import '../../../fehlerberichte/sentry_optionen.dart' show WeltNeutraleRouten;
import '../../../mathe/lernstand.dart';
import '../../../progress/progress_controller.dart';
import '../../../progress/progress_scope.dart';
import '../../../sperre/sperre_dialog.dart';
import '../../../welten/sticker_katalog.dart' as welten;
import '../../sticker/sticker_welt.dart';
import '../../widgets/badge.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/ink_flaeche.dart';
import '../../widgets/skala.dart';
import '../../widgets/wizzy_sprechblase.dart';
import 'eltern_keys.dart';
import 'eltern_regler.dart';

/// Texte des Eltern-Bereichs (Entwurf 11_eltern; Issue #38 AP4).
class ElternTexte {
  ElternTexte._();

  static const String titel = 'Für Eltern';
  static const String zugang = 'langer Druck auf';
  static const String lautstaerke = 'Lautstärke';
  static const String stickerWelt = 'Sticker-Welt';
  static const String stickerBleibenErhalten =
      'Die Sticker deines Kindes bleiben erhalten.';
  static const String rechenStart = 'Rechen-Start';
  static const String musik = 'Musik';
  static const String effekte = 'Effekte';
  static const String stufe = 'Stufe';
}

/// Keys der Stufen-Knöpfe „Stufe 1“ bis „Stufe 4“ (Issue #8 AP2), in der
/// Bauart von [ElternKeys]: das Semantik-Widget `eltern-stufe-<n>`, seine
/// Touch-Fläche `touch-eltern-stufe-<n>` (Präfix `touch-`, damit die
/// 72-dp-Prüfung der Abnahme sie findet) und das Häkchen der gewählten Stufe
/// `eltern-stufe-haekchen-<n>`.
class ElternStufeKeys {
  ElternStufeKeys._();

  static Key semantik(int stufe) => ValueKey<String>('eltern-stufe-$stufe');
  static Key touch(int stufe) => touchKey('eltern-stufe-$stufe');
  static Key haekchen(int stufe) =>
      ValueKey<String>('eltern-stufe-haekchen-$stufe');
}

/// Kennungen der Regler für die Keys.
class ElternKanal {
  ElternKanal._();

  static const String musik = 'musik';
  static const String effekte = 'effekte';
}

/// Öffnet den Eltern-Bereich als Sheet über dem aktuellen Screen (Entwurf
/// 11_eltern: abgedunkelter Screen, weißes Sheet mit abgerundeter Oberkante
/// von unten). Zugang: langes Drücken auf den Lautsprecher-Knopf – seit
/// Issue #85 AP2 liegt die Erwachsenen-Sperre davor: Zuerst erscheint der
/// Sperren-Dialog (`zeigeErwachsenenSperre`, Hinweis
/// [SperreTexte.hinweisElternBereich]); erst nach bestandener Rechenaufgabe
/// öffnet das Sheet. Bei Abbruch (X, Zurück-Taste, drei falsche Antworten)
/// bleibt der Bildschirm unverändert. Die Sperre wird nicht gespeichert –
/// jeder Zugriff verlangt eine neue Aufgabe.
///
/// Der Ton-Dienst, die Sticker-Welt (seit AP11) und der Fortschritt (seit
/// AP5b: Lernstand für den Rechen-Start) werden am Aufrufer-Kontext
/// aufgelöst und an das Sheet weitergereicht (das Sheet hängt als Route am
/// Navigator); ohne Dienst zeigt das Sheet den Standard. Schließen
/// („Zurück“): Tipp neben das Sheet, Griff nach unten ziehen oder die
/// Zurück-Taste – die Regler wirken und speichern schon während der
/// Bedienung; ein Tipp auf eine Welt-Karte wählt und speichert die Welt.
///
/// Issue #88 AP1: Vom Aufruf bis zum Schließen des Sheets gilt der
/// Pausengrund [PausenGrund.elternbereich] an der [PausenSteuerung] des
/// Kontexts – schon während der Erwachsenen-Sperre, denn auch die gehört zum
/// Öffnen des Eltern-Bereichs: Das Spiel darunter (z. B. das Duell) steht
/// still, Funki kann nicht heimlich gewinnen; nach dem Schließen (auch bei
/// Abbruch der Sperre) läuft es an gleicher Stelle weiter. Ohne
/// [PausenScope] am Kontext gibt es nichts zu pausieren.
///
/// AP10: Über dem Home-Screen bleibt das Sheet unter Wizzys Begrüßung
/// (höchstens [ElternBereichSheet.freierRaumUnterBegruessung] hoch, siehe
/// dort); seit Issue #8 AP2 scrollt es dafür auf 600×960 innen – Griff und
/// Titelzeile bleiben dabei fest (siehe [ElternKopfZeile]).
Future<void> showElternBereich(
  BuildContext context, {
  AudioService? audioService,
  StickerWeltController? stickerWelt,
  ProgressController? fortschritt,
}) async {
  final pausen = PausenScope.maybeOf(context);
  pausen?.setzeGrund(PausenGrund.elternbereich, true);
  try {
    // Issue #85 AP2: Zuerst die Sperre – nur nach bestandener Aufgabe öffnet
    // das Sheet. Ist der Kontext inzwischen weg (Aufrufer unmontiert), gibt es
    // nichts zu öffnen.
    final bestanden = await zeigeErwachsenenSperre(
      context,
      hinweis: SperreTexte.hinweisElternBereich,
    );
    if (!bestanden || !context.mounted) return;
    final audio = audioService ?? AudioScope.maybeOf(context);
    // Gespeicherte Reglerwerte sofort laden, damit das Sheet sie zeigt.
    unawaited(audio?.ladeTon());
    final welt = stickerWelt ?? StickerWeltScope.maybeOf(context);
    final stand = fortschritt ?? ProgressScope.maybeOf(context);
    final skala = BilderbuchSkala.fuer(MediaQuery.sizeOf(context));
    final maxHoehe = ElternBereichSheet.freierRaumUnterBegruessung(context);
    // Issue #88 AP1: Über den gemeinsamen Sheet-Einstieg – das offene Sheet
    // meldet zusätzlich den Pausengrund Bottom-Sheet.
    // Mit `await`: Der `finally` (Grund Eltern-Bereich weg) läuft erst, wenn
    // das Sheet geschlossen ist.
    return await AppBottomSheet.zeigen<void>(
      context,
      routeSettings: const RouteSettings(
        name: WeltNeutraleRouten.elternbereich,
      ),
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: BilderbuchFarben.karte,
      barrierColor: BilderbuchFarben.overlayDim,
      elevation: 0,
      constraints: BoxConstraints(maxWidth: BilderbuchSkala.entwurf.width),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(BilderbuchRadien.overlay * skala),
        ),
      ),
      builder: (sheetContext) => ElternBereichSheet(
        audioService: audio,
        stickerWelt: welt,
        fortschritt: stand,
        maxHoehe: maxHoehe,
      ),
    );
  } finally {
    pausen?.setzeGrund(PausenGrund.elternbereich, false);
  }
}

/// Inhalt des Eltern-Sheets (Entwurf 11_eltern): Griff, Titelzeile „Für
/// Eltern“ mit der Badge „langer Druck auf 🔊“, Abschnitt „Lautstärke“ mit
/// den Preset-Segmenten Standard/Kindergarten und den beiden Reglern Musik
/// und Effekte, Abschnitt „Sticker-Welt“ mit den Karten Prinzessinnen/
/// Fahrzeuge (seit AP11 wählbar) und – mit Fortschritt – Abschnitt
/// „Rechen-Start“ mit den Karten Vorschule/Grundschule (seit AP5b) und seit
/// Issue #8 AP2 darunter bei gewählter Grundschule die Knöpfe „Stufe 1“ bis
/// „Stufe 4“ ([ElternStufeKnopf]). Der Maßstab folgt der Bildschirmgröße
/// wie bei den Screens. Über dem Home-Screen bleibt das Sheet unter Wizzys
/// Begrüßung ([maxHoehe]); was nicht hineinpasst, scrollt innen – nur die
/// Abschnitte ([ElternBereichInhalt]), während Griff und Titelzeile als
/// fester Kopf ([ElternKopfZeile]) darüber stehen bleiben: Ein Zug am Griff
/// oder an der Titelzeile geht an das Bottom-Sheet und schließt es, ein Zug
/// am Inhalt scrollt (Review zu Issue #8 AP2).
class ElternBereichSheet extends StatefulWidget {
  const ElternBereichSheet({
    super.key,
    this.audioService,
    this.stickerWelt,
    this.fortschritt,
    this.maxHoehe,
  });

  /// Der Audio-Dienst der App; `null` = Darstellung mit dem Standard.
  final AudioService? audioService;

  /// Die gewählte Sticker-Welt der App (AP11 / Issue #38 AP4); `null` = Darstellung.
  final StickerWeltController? stickerWelt;

  /// Der Fortschritt der App (AP5b: Lernstand für den Rechen-Start);
  /// `null` = ohne Abschnitt „Rechen-Start“.
  final ProgressController? fortschritt;

  /// Höchstmaße des Sheets in logischen Pixeln (AP10: der Raum unter Wizzys
  /// Begrüßung des Home-Screens, siehe [freierRaumUnterBegruessung]); reicht
  /// der Inhalt nicht hinein, scrollt das Sheet innen. `null` = so hoch wie
  /// der Inhalt (ohne Begrüßung dahinter, etwa im Stickerbuch oder Spiel).
  final double? maxHoehe;

  /// Der Raum (in logischen Pixeln) zwischen Wizzys Begrüßung und dem
  /// unteren Bildschirmrand – dort bleibt das Sheet (AP10: „Das Sheet lässt
  /// den Home-Screen sichtbar – Kopfleiste und Wizzys Begrüßung stehen frei
  /// über ihm“). Seit Issue #8 AP2 (Stufen-Knöpfe) ist der Inhalt auf 600×960
  /// dafür zu hoch; das Sheet bleibt trotzdem unter der Begrüßung und
  /// scrollt innen, statt sie zur Hälfte zu verdecken.
  ///
  /// Gemessen wird die untere Kante der sichtbaren [WizzySprechblase] im
  /// Teilbaum von [kontext], wenn sie im Kopfbereich endet (bis
  /// [BilderbuchMasse.elternBegruessungBisAnteil] der Bildschirmhöhe) – das
  /// ist die Begrüßung des Home-Screens. Verdeckte Blasen zählen nicht (der
  /// Home-Screen liegt in der Shell hinter dem Stickerbuch in einem
  /// `IndexedStack`), Blasen weiter unten (Stickerbuch, Mathe-Markt, Ligen –
  /// sie stehen hinter dem Sheet sowieso) ebenso wenig: Dort bleibt das
  /// Sheet so hoch wie sein Inhalt. Ohne Begrüßung: `null`.
  ///
  /// Der Systemrand unten (Navigationsleiste) liegt im Sheet (SafeArea) und
  /// kommt dazu: Er verschiebt die Oberkante nicht über die Begrüßung
  /// hinaus, verkleinert aber auch nicht den scrollbaren Inhalt.
  static double? freierRaumUnterBegruessung(BuildContext kontext) {
    final hoehe = MediaQuery.sizeOf(kontext).height;
    final kopfBis = hoehe * BilderbuchMasse.elternBegruessungBisAnteil;
    double? unterkante;
    void besuche(Element element) {
      if (element.widget is WizzySprechblase) {
        final render = element.renderObject;
        if (render is RenderBox && render.hasSize && _istGemalt(render)) {
          final unten = render.localToGlobal(Offset(0, render.size.height)).dy;
          if (unten <= kopfBis && (unterkante == null || unten > unterkante!)) {
            unterkante = unten;
          }
        }
        return;
      }
      element.visitChildElements(besuche);
    }

    kontext.visitChildElements(besuche);
    if (unterkante == null) return null;
    return hoehe - unterkante! + MediaQuery.paddingOf(kontext).bottom;
  }

  /// Ob [render] gerade gezeichnet wird: In der Shell liegen die Bereiche
  /// in einem `IndexedStack`, von dem nur der aktive sichtbar ist; ein
  /// `Offstage`-Zweig ist es ebenfalls nicht.
  static bool _istGemalt(RenderObject render) {
    var kind = render;
    for (var vater = render.parent; vater != null; vater = kind.parent) {
      if (vater is RenderIndexedStack) {
        var angezeigt = vater.firstChild;
        for (var i = 0; i < (vater.index ?? 0) && angezeigt != null; i++) {
          angezeigt = vater.childAfter(angezeigt);
        }
        if (!identical(angezeigt, kind)) return false;
      }
      if (vater is RenderOffstage && vater.offstage) return false;
      kind = vater;
    }
    return true;
  }

  @override
  State<ElternBereichSheet> createState() => _ElternBereichSheetState();
}

class _ElternBereichSheetState extends State<ElternBereichSheet> {
  bool _weltBestaetigt = false;

  void _waehleWelt(StickerWelt auswahl) {
    final welt = widget.stickerWelt;
    if (welt == null) return;
    unawaited(welt.waehle(auswahl));
    if (!_weltBestaetigt) {
      setState(() => _weltBestaetigt = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.audioService;
    final welt = widget.stickerWelt;
    final stand = widget.fortschritt;
    return BilderbuchSkala(
      faktor: BilderbuchSkala.fuer(MediaQuery.sizeOf(context)),
      child: Builder(
        builder: (context) {
          final s = BilderbuchSkala.of(context);
          final Widget inhalt;
          if (service == null && welt == null && stand == null) {
            inhalt = ElternBereichInhalt(ton: ToneSettings.standard);
          } else {
            inhalt = ListenableBuilder(
              listenable: Listenable.merge(<Listenable?>[service, welt, stand]),
              builder: (context, _) => ElternBereichInhalt(
                ton: service?.ton ?? ToneSettings.standard,
                onPreset: service?.setPreset,
                onRegler: service == null
                    ? null
                    : (kanal, wert) => kanal == ElternKanal.musik
                          ? service.setMusik(wert)
                          : service.setEffekte(wert),
                onReglerEnde: service?.tonSpeichern,
                stickerWelt: welt?.wert ?? StickerWelt.prinzessinnen,
                onStickerWelt: welt == null ? null : _waehleWelt,
                weltBestaetigt: _weltBestaetigt,
                rechenStart: stand?.rechenStart,
                onRechenStart: stand?.waehleRechenStart,
                klasse: stand?.klasse,
                onStufe: stand?.waehleStufe,
              ),
            );
          }
          // Review zu Issue #8 AP2: Griff und Titelzeile stehen fest
          // außerhalb der Scroll-Ansicht ([ElternKopfZeile]). Ein Zug am Kopf
          // geht damit an das Bottom-Sheet (enableDrag) und schließt es über
          // dem Home; ein Zug am Inhalt scrollt. Vorher gewann die
          // Scroll-Ansicht den Vertikal-Zug auch am Griff. Die Scroll-Ansicht
          // behält den Innenabstand des Sheets (20 oben, 44 seitlich, 54
          // unten + Systemrand, AP10-Vertrag): Der obere Rand 20 ist der
          // erste Teil des 30-Abstands unter der Titelzeile, der Rest steht
          // im Inhalt – unscrolt und gescrollt sieht das Ganze gleich aus
          // wie ein Rand am Kopf.
          final Widget abschnitte = SingleChildScrollView(
            key: ElternKeys.sheet,
            primary: false,
            padding: EdgeInsets.fromLTRB(
              BilderbuchMasse.elternPaddingHorizontal * s,
              BilderbuchMasse.elternPaddingOben * s,
              BilderbuchMasse.elternPaddingHorizontal * s,
              BilderbuchMasse.elternPaddingUnten * s +
                  MediaQuery.paddingOf(context).bottom,
            ),
            child: inhalt,
          );
          return SizedBox(
            width: double.infinity,
            // AP10: höchstens so hoch wie der Raum unter Wizzys Begrüßung
            // (Issue #8 AP2: auf 600×960 scrollt der Inhalt dafür innen).
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: widget.maxHoehe ?? double.infinity,
              ),
              child: SafeArea(
                top: false,
                child: LayoutBuilder(
                  builder: (context, box) {
                    // Hat die Spalte eine Höhe-Grenze – das Höchstmaß oder
                    // der Bildschirm, denn `showModalBottomSheet` begrenzt
                    // auch ohne `maxHoehe` (Stickerbuch, Spiele) auf die
                    // Bildschirmhöhe –, bekommt die Scroll-Ansicht den Rest
                    // (Flexible) und der Inhalt scrollt, statt überzulaufen.
                    // Wirklich unbegrenzte Höhe darf nicht flexen
                    // (RenderFlex-Fehler).
                    final begrenzt = box.maxHeight.isFinite;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            BilderbuchMasse.elternPaddingHorizontal * s,
                            BilderbuchMasse.elternPaddingOben * s,
                            BilderbuchMasse.elternPaddingHorizontal * s,
                            0,
                          ),
                          child: const RepaintBoundary(
                            child: ElternKopfZeile(),
                          ),
                        ),
                        if (begrenzt)
                          Flexible(child: abschnitte)
                        else
                          abschnitte,
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Fester Kopf des Eltern-Sheets (Entwurf 11_eltern): Griff und Titelzeile
/// „Für Eltern“ mit der Badge „langer Druck auf 🔊“ – seit dem Review zu
/// Issue #8 AP2 außerhalb der Scroll-Ansicht des Sheets: Ein Zug am Griff
/// oder an der Titelzeile schließt das Bottom-Sheet, nur die Abschnitte
/// darunter scrollen; der Titel bleibt beim Scrollen sichtbar.
class ElternKopfZeile extends StatelessWidget {
  const ElternKopfZeile({super.key});

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            key: ElternKeys.griff,
            width: BilderbuchMasse.elternGriffBreite * s,
            height: BilderbuchMasse.elternGriffHoehe * s,
            decoration: BoxDecoration(
              color: BilderbuchFarben.elternGriff,
              borderRadius: BorderRadius.circular(BilderbuchRadien.elternGriff * s),
            ),
          ),
        ),
        SizedBox(height: BilderbuchMasse.elternGriffUnten * s),
        // Titel in seiner Breite links, 14 Lücke, dann der Freiraum (`.sp`
        // im Entwurf), an dessen Ende die Badge rechts bündig mit dem
        // Sheet-Innenabstand steht. Die Badge bleibt in engen Zeilen
        // flexibel (Auslassung), statt den Titel zu verdrängen.
        Row(
          children: [
            Text(
              ElternTexte.titel,
              key: ElternKeys.titel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: skaliertext(context, BilderbuchSchrift.titel),
            ),
            SizedBox(width: BilderbuchMasse.elternTitelGap * s),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: BilderbuchBadge(
                  text: ElternTexte.zugang,
                  symbol: Icons.volume_up,
                  farbe: BadgeFarbe.weiss,
                  hintergrund: BilderbuchFarben.elternSegmentAus,
                  iconGroesse: BilderbuchMasse.elternBadgeIcon,
                  stil: BilderbuchSchrift.elternBadge,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Die Abschnitte des Eltern-Sheets unter dem festen Kopf ([ElternKopfZeile])
/// zu den Ton-Einstellungen [ton] (Entwurf 11_eltern; Issue #38 AP4):
/// „Lautstärke“ mit Preset-Segmenten und Reglern, „Sticker-Welt“ und – mit
/// Fortschritt – „Rechen-Start“ mit den Stufen-Knöpfen. Seit dem Review zu
/// Issue #8 AP2 ist dies der scrollbare Teil des Sheets. Ohne [onPreset] und
/// [onRegler] reine Darstellung (Tests, Goldens); die Karten der Sticker-Welt
/// sind ohne [onStickerWelt] ebenfalls reine Darstellung, die Karten des
/// Rechen-Starts ohne [onRechenStart], die Stufen-Knöpfe ohne [onStufe].
class ElternBereichInhalt extends StatelessWidget {
  const ElternBereichInhalt({
    super.key,
    required this.ton,
    this.onPreset,
    this.onRegler,
    this.onReglerEnde,
    this.stickerWelt = StickerWelt.prinzessinnen,
    this.onStickerWelt,
    this.weltBestaetigt = false,
    this.rechenStart,
    this.onRechenStart,
    this.klasse,
    this.onStufe,
  });

  final ToneSettings ton;

  /// Wahl eines Presets (setzt beide Regler); `null` = Darstellung.
  final ValueChanged<AudioPreset>? onPreset;

  /// Regler-Zwischenwert (Kanal `musik`/`effekte`, 0–1); `null` = Darstellung.
  final void Function(String kanal, double wert)? onRegler;

  /// Ende einer Regler-Bewegung (speichern); `null` = Darstellung.
  final VoidCallback? onReglerEnde;

  /// Gewählte Sticker-Welt (Entwurf: Prinzessinnen mit Ring).
  final StickerWelt stickerWelt;

  /// Wahl der Sticker-Welt (AP11 / Issue #38 AP4: speichert dauerhaft und
  /// bestimmt Stickerbuch, Feier und Spiel-Sticker); `null` = Darstellung.
  final ValueChanged<StickerWelt>? onStickerWelt;

  /// Ob die Eltern in diesem Sheet gerade eine Sticker-Welt gewählt haben:
  /// hebt die Bestätigungszeile „Die Sticker deines Kindes bleiben erhalten.“
  /// aktiv hervor.
  final bool weltBestaetigt;

  /// Gewählter Rechen-Start (AP5b): „Vorschule“ (Einstiegsstufe „Zählen
  /// bis 10“) oder „Grundschule“ (ab Klasse 1); `null` = kein Abschnitt
  /// (ohne Fortschritt, etwa in einer Darstellung ohne Controller).
  final RechenStart? rechenStart;

  /// Wahl des Rechen-Starts (AP5b: stellt den Lernstand um und speichert ihn
  /// dauerhaft); `null` = Darstellung.
  final ValueChanged<RechenStart>? onRechenStart;

  /// Aktuelle Klassenstufe des Kindes (1..4, Issue #8 AP2) – die Stufe, die
  /// unter den Karten des Rechen-Starts markiert ist, sobald „Grundschule“
  /// gewählt ist; `null` = keine Stufen-Knöpfe (ohne Fortschritt).
  final int? klasse;

  /// Wahl der Stufe 1 bis 4 (Issue #8 AP2: stellt den Lernstand um und
  /// speichert ihn dauerhaft); `null` = Darstellung.
  final ValueChanged<int>? onStufe;

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    Widget abstand(double dp) => SizedBox(height: dp * s);
    Widget label(String text) => Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: skaliertext(context, BilderbuchSchrift.elternLabel),
    );
    return RepaintBoundary(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 30 unter der (festen) Titelzeile des Kopfs: 20 trägt die
          // Scroll-Ansicht des Sheets als oberen Rand (Innenabstand, AP10),
          // die übrigen 10 stehen hier.
          abstand(
            BilderbuchMasse.elternLabelOben - BilderbuchMasse.elternPaddingOben,
          ),
          label(ElternTexte.lautstaerke),
          abstand(BilderbuchMasse.elternLabelUnten),
          // Beide Segmente gleich hoch (wie `align-items: stretch` im
          // Entwurf), auch wenn eine Erklärung unter der Ersatzschrift
          // umbricht; im ScrollgetView ist die Höhe sonst unbeschränkt.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final kandidat in AudioPreset.values) ...[
                  Expanded(
                    child: ElternSegment(
                      preset: kandidat,
                      ausgewaehlt: ton.ist(kandidat),
                      onTap: onPreset == null
                          ? null
                          : () => onPreset!(kandidat),
                    ),
                  ),
                  if (kandidat != AudioPreset.values.last)
                    SizedBox(width: BilderbuchMasse.elternSegmentGap * s),
                ],
              ],
            ),
          ),
          abstand(BilderbuchMasse.elternReglerOben),
          _regler(context, ElternKanal.musik, ElternTexte.musik, ton.musik),
          abstand(BilderbuchMasse.elternReglerZwischen),
          _regler(
            context,
            ElternKanal.effekte,
            ElternTexte.effekte,
            ton.effekte,
          ),
          abstand(BilderbuchMasse.elternReglerUnten),
          label(ElternTexte.stickerWelt),
          abstand(BilderbuchMasse.elternLabelUnten),
          Row(
            children: [
              Expanded(
                child: ElternWeltKarte(
                  id: StickerWelt.prinzessinnen.schluessel,
                  titel: StickerWelt.prinzessinnen.titel,
                  sticker: welten.StickerKatalog.wahlBildFuer(
                    StickerWelt.prinzessinnen,
                  ),
                  farbe: BilderbuchFarben.elternWeltPrinzessinnen,
                  ring: BilderbuchFarben.pink,
                  ausgewaehlt: stickerWelt == StickerWelt.prinzessinnen,
                  onTap: onStickerWelt == null
                      ? null
                      : () => onStickerWelt!(StickerWelt.prinzessinnen),
                ),
              ),
              SizedBox(width: BilderbuchMasse.elternWeltKartenGap * s),
              Expanded(
                child: ElternWeltKarte(
                  id: StickerWelt.fahrzeuge.schluessel,
                  titel: StickerWelt.fahrzeuge.titel,
                  sticker: welten.StickerKatalog.wahlBildFuer(
                    StickerWelt.fahrzeuge,
                  ),
                  farbe: BilderbuchFarben.elternWeltFahrzeuge,
                  ring: BilderbuchFarben.weltFahrzeugeUnten,
                  ausgewaehlt: stickerWelt == StickerWelt.fahrzeuge,
                  onTap: onStickerWelt == null
                      ? null
                      : () => onStickerWelt!(StickerWelt.fahrzeuge),
                ),
              ),
            ],
          ),
          abstand(BilderbuchMasse.elternWeltHinweisOben),
          _WeltBestaetigungsZeile(bestaetigt: weltBestaetigt),
          // Rechen-Start (AP5b): Wo beginnt das Kind im Rechnen? Vorschule
          // wählt die Einstiegsstufe („Zählen bis 10“), Grundschule die
          // bisherige Startstufe Klasse 1. Der Ring zeigt den aktuellen
          // Stand des Kindes – dieselben Karten, dieselben Maße wie die
          // Sticker-Welt darüber.
          if (rechenStart != null) ...[
            abstand(BilderbuchMasse.elternWeltHinweisUnten),
            label(ElternTexte.rechenStart),
            abstand(BilderbuchMasse.elternLabelUnten),
            Row(
              children: [
                for (final kandidat in RechenStart.values) ...[
                  Expanded(
                    child: ElternStartKarte(
                      start: kandidat,
                      ausgewaehlt: rechenStart == kandidat,
                      onTap: onRechenStart == null
                          ? null
                          : () => onRechenStart!(kandidat),
                    ),
                  ),
                  if (kandidat != RechenStart.values.last)
                    SizedBox(width: BilderbuchMasse.elternWeltKartenGap * s),
                ],
              ],
            ),
            // Stufe 1 bis 4 (Issue #8 AP2): Nur bei gewählter Grundschule –
            // Eltern stellen die Klasse direkt ein, die das Kind rechnet; die
            // aktuelle Stufe trägt das Häkchen. Ein Tipp wählt sofort
            // (`waehleStufe`), die Markierung folgt unmittelbar. In der
            // Vorschule (Einstiegsstufe) gibt es keine Klassenstufen: Die
            // Knopfreihe erscheint dann nicht, ihr Platz bleibt aber
            // reserviert, damit das Sheet beim Wechsel Vorschule/Grundschule
            // nicht springt. Die Beschriftung „Stufe“ steht wie bei den
            // Reglerzeilen links neben der Reihe (150 breit, 18 Lücke), damit
            // das Sheet nur um die 72-dp-Zeile wächst.
            if (klasse != null) ...[
              abstand(BilderbuchMasse.elternStufeOben),
              _stufeZeile(context, s, rechenStart!, klasse!, onStufe),
            ],
          ],
        ],
      ),
    );
  }

  Widget _regler(BuildContext context, String kanal, String text, double wert) {
    return ElternRegler(
      kanal: kanal,
      label: text,
      wert: wert,
      onChanged: (v) => onRegler?.call(kanal, v),
      onFertig: () => onReglerEnde?.call(),
    );
  }

  /// Die Stufen-Zeile (Issue #8 AP2): Beschriftung „Stufe“ und die vier
  /// Knöpfe – bei „Vorschule“ statt der Knöpfe ein leerer Platzhalter in
  /// Höhe der Touch-Zeile, damit das Sheet beim Wechsel nicht springt.
  ///
  /// Die Beschriftung steht wie bei den Reglerzeilen links neben der Reihe
  /// (Spalte [BilderbuchMasse.elternReglerLabel], Lücke
  /// [BilderbuchMasse.elternReglerGap]), solange die vier Knöpfe daneben
  /// mindestens [BilderbuchMasse.touchMin] breit bleiben (KONVENTIONEN:
  /// Touch-Ziele nicht unter 72 dp) – auf 800×1280 und 600×960 der Fall. Auf
  /// schmalen Bildschirmen (Phone-Breite, z. B. 412 dp) rückt die Beschriftung
  /// über die Reihe; die Knöpfe teilen sich dann die ganze Breite.
  Widget _stufeZeile(
    BuildContext context,
    double s,
    RechenStart rechenStart,
    int klasse,
    ValueChanged<int>? onStufe,
  ) {
    final grundschule = rechenStart == RechenStart.grundschule;
    Widget label(String text) => Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: skaliertext(context, BilderbuchSchrift.elternReglerLabel),
    );
    final Widget knopfreihe = grundschule
        ? Row(
            children: [
              for (
                var stufe = Lernstand.startStufe;
                stufe <= Lernstand.maxKlasse;
                stufe++
              ) ...[
                Expanded(
                  child: ElternStufeKnopf(
                    stufe: stufe,
                    ausgewaehlt: stufe == klasse,
                    onTap: onStufe == null ? null : () => onStufe(stufe),
                  ),
                ),
                if (stufe != Lernstand.maxKlasse)
                  SizedBox(width: BilderbuchMasse.elternStufeGap * s),
              ],
            ],
          )
        : const SizedBox(height: BilderbuchMasse.touchMin);
    return LayoutBuilder(
      builder: (context, box) {
        // Breite, die die vier Knöpfe (je 72) mit Lücken und Beschriftung
        // (Spalte 150, Lücke 18) nebeneinander brauchen.
        final nebenBraucht =
            Lernstand.maxKlasse * BilderbuchMasse.touchMin +
            (Lernstand.maxKlasse - 1) * BilderbuchMasse.elternStufeGap * s +
            (BilderbuchMasse.elternReglerLabel +
                    BilderbuchMasse.elternReglerGap) *
                s;
        final beschriftungLinks = box.maxWidth >= nebenBraucht;
        if (beschriftungLinks) {
          return Row(
            children: [
              if (grundschule) ...[
                SizedBox(
                  width: BilderbuchMasse.elternReglerLabel * s,
                  child: label(ElternTexte.stufe),
                ),
                SizedBox(width: BilderbuchMasse.elternReglerGap * s),
              ],
              Expanded(child: knopfreihe),
            ],
          );
        }
        // Schmal: Beschriftung über der Reihe (bei „Vorschule“ als leere
        // Zeile derselben Höhe – kein Sprung beim Wechsel).
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            label(grundschule ? ElternTexte.stufe : ''),
            SizedBox(height: BilderbuchMasse.elternLabelUnten * s),
            knopfreihe,
          ],
        );
      },
    );
  }
}

/// Preset-Segment „Standard“ / „Kindergarten“ (Entwurf `segment`): Radius 30,
/// Innenabstand 24, Titel Fredoka 700/30, Erklärung Nunito 700/21 (80 %
/// Deckkraft), 4 dazwischen. Aktiv: Lila mit 6 dp Unterrand in Lila-Dunkel
/// und weißer Schrift, sonst Lila-Hell-Variante mit Tinte. Ganze Fläche
/// tappbar (Key `touch-eltern-preset-<Schlüssel>`; der bestehende Key
/// `sound-preset-<Schlüssel>` sitzt außen).
class ElternSegment extends StatelessWidget {
  const ElternSegment({
    super.key,
    required this.preset,
    required this.ausgewaehlt,
    this.onTap,
  });

  final AudioPreset preset;
  final bool ausgewaehlt;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    final radius = BorderRadius.circular(BilderbuchRadien.elternKachel * s);
    final textFarbe = ausgewaehlt
        ? BilderbuchFarben.karte
        : BilderbuchFarben.ink;
    return Semantics(
      key: ElternKeys.preset(preset),
      button: true,
      selected: ausgewaehlt,
      label: 'Lautstärke-Preset ${preset.titel}',
      hint: preset.hinweis,
      child: RepaintBoundary(
        child: Container(
          key: ElternKeys.presetTouch(preset),
          decoration: BoxDecoration(
            color: ausgewaehlt
                ? BilderbuchFarben.lila
                : BilderbuchFarben.elternSegmentAus,
            borderRadius: radius,
            boxShadow: ausgewaehlt
                ? BilderbuchSchatten.elternSegmentAktiv(s)
                : null,
          ),
          child: InkFlaeche(
            onTap: onTap,
            borderRadius: radius,
            splashColor: BilderbuchFarben.karte.withValues(alpha: 0.18),
            highlightColor: BilderbuchFarben.durchsichtig,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: BilderbuchMasse.touchMin,
              ),
              child: Padding(
                padding: EdgeInsets.all(
                  BilderbuchMasse.elternSegmentPadding * s,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      preset.titel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: skaliertext(
                        context,
                        BilderbuchSchrift.elternSegmentTitel.copyWith(
                          color: textFarbe,
                        ),
                      ),
                    ),
                    SizedBox(height: BilderbuchMasse.elternSegmentTextOben * s),
                    Text(
                      preset.hinweis,
                      style: skaliertext(
                        context,
                        BilderbuchSchrift.elternSegmentText.copyWith(
                          color: textFarbe.withValues(alpha: 0.8),
                        ),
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

/// Karte der Sticker-Welt (Entwurf: Sticker 80, Titel Fredoka 700/28): die
/// gewählte trägt einen Ring in [ring] (Pink). Seit AP11 wählt ein Tipp die
/// Welt ([onTap]; dann ist die Fläche das Touch-Ziel `touch-eltern-welt-<id>`
/// und speichert die Wahl dauerhaft); ohne `onTap` reine Darstellung.
class ElternWeltKarte extends StatelessWidget {
  const ElternWeltKarte({
    super.key,
    required this.id,
    required this.titel,
    required this.sticker,
    required this.farbe,
    this.ring,
    this.ausgewaehlt = false,
    this.onTap,
  });

  final String id;
  final String titel;
  final String sticker;
  final Color farbe;
  final Color? ring;
  final bool ausgewaehlt;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    final radius = BorderRadius.circular(BilderbuchRadien.elternKachel * s);
    final kante = BilderbuchMasse.elternWeltSticker * s;
    return Semantics(
      button: onTap != null,
      selected: ausgewaehlt,
      label: 'Sticker-Welt $titel',
      child: RepaintBoundary(
        child: Container(
          key: onTap == null ? null : touchKey('eltern-welt-$id'),
          decoration: BoxDecoration(
            color: farbe,
            borderRadius: radius,
            boxShadow: ausgewaehlt && ring != null
                ? BilderbuchSchatten.elternWeltRing(ring!, s)
                : null,
          ),
          child: InkFlaeche(
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: BilderbuchMasse.touchMin,
              ),
              child: Padding(
                padding: EdgeInsets.all(
                  BilderbuchMasse.elternWeltKartePadding * s,
                ),
                child: Row(
                  children: [
                    BilderbuchBild(sticker, breite: kante, hoehe: kante),
                    SizedBox(width: BilderbuchMasse.elternWeltGap * s),
                    Expanded(
                      child: Text(
                        titel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: skaliertext(
                          context,
                          BilderbuchSchrift.elternWelt,
                        ),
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

/// Karte des Rechen-Starts (AP5b): „Vorschule“ (Zahlen-Kachel „10“ auf
/// Gelb, Erklärung „Zählen bis 10“) und „Grundschule“ (Kachel „1–4“ auf
/// Lila, „Ab Stufe 1“). Gleiche Maße wie die Sticker-Welt-Karte (Radius 30,
/// Innenabstand 18, Kachel 80, 12 zum Text); die zum Stand des Kindes
/// passende Karte trägt den Ring (5 dp). Ein Tipp wählt den Start
/// ([onTap]; dann ist die Fläche das Touch-Ziel `touch-eltern-start-<name>`
/// und speichert dauerhaft); ohne `onTap` reine Darstellung.
class ElternStartKarte extends StatelessWidget {
  const ElternStartKarte({
    super.key,
    required this.start,
    required this.ausgewaehlt,
    this.onTap,
  });

  final RechenStart start;
  final bool ausgewaehlt;
  final VoidCallback? onTap;

  /// Name der Karte, wie ihn Eltern lesen.
  static String titel(RechenStart start) => switch (start) {
    RechenStart.vorschule => 'Vorschule',
    RechenStart.grundschule => 'Grundschule',
  };

  /// Erklärung unter dem Namen – die Stufe, in der das Kind beginnt, wie
  /// sie die Stufen-Pille auf dem Home zeigt.
  static String hinweis(RechenStart start) => switch (start) {
    RechenStart.vorschule => 'Zählen bis 10',
    RechenStart.grundschule => 'Ab Stufe 1',
  };

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    final radius = BorderRadius.circular(BilderbuchRadien.elternKachel * s);
    final kante = BilderbuchMasse.elternWeltSticker * s;
    final vorschule = start == RechenStart.vorschule;
    final kachelFarbe = vorschule
        ? BilderbuchFarben.gelb
        : BilderbuchFarben.lila;
    return Semantics(
      button: onTap != null,
      selected: ausgewaehlt,
      label: '${ElternTexte.rechenStart} ${titel(start)}',
      hint: hinweis(start),
      child: RepaintBoundary(
        child: Container(
          key: onTap == null ? null : ElternKeys.rechenStartTouch(start),
          decoration: BoxDecoration(
            color: vorschule
                ? BilderbuchFarben.elternStartVorschule
                : BilderbuchFarben.lilaHell,
            borderRadius: radius,
            boxShadow: ausgewaehlt
                ? BilderbuchSchatten.elternWeltRing(
                    vorschule
                        ? BilderbuchFarben.gelbDunkel
                        : BilderbuchFarben.lila,
                    s,
                  )
                : null,
          ),
          child: InkFlaeche(
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: BilderbuchMasse.touchMin,
              ),
              child: Padding(
                padding: EdgeInsets.all(
                  BilderbuchMasse.elternWeltKartePadding * s,
                ),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: kante,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: kachelFarbe,
                          // Runde Kachel („Pille“-Regel: halbe Höhe).
                          borderRadius: BorderRadius.circular(kante / 2),
                        ),
                        child: Center(
                          child: Text(
                            vorschule ? '10' : '1–4',
                            style: skaliertext(
                              context,
                              BilderbuchSchrift.elternSegmentTitel.copyWith(
                                color: vorschule
                                    ? BilderbuchFarben.gelbText
                                    : BilderbuchFarben.karte,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: BilderbuchMasse.elternWeltGap * s),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titel(start),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: skaliertext(
                              context,
                              BilderbuchSchrift.elternWelt,
                            ),
                          ),
                          SizedBox(
                            height: BilderbuchMasse.elternSegmentTextOben * s,
                          ),
                          Text(
                            hinweis(start),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: skaliertext(
                              context,
                              BilderbuchSchrift.elternSegmentText.copyWith(
                                color: BilderbuchFarben.ink.withValues(
                                  alpha: 0.8,
                                ),
                              ),
                            ),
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

/// Stufen-Knopf „Stufe 1“ … „Stufe 4“ (Issue #8 AP2, Entwurf Abschnitt 5):
/// Pille 56 hoch mit Radius 16 in einer 72 dp hohen Touch-Zeile (KONVENTIONEN:
/// Touch-Ziele mindestens 72 dp – wie die Reglerzeilen des Sheets; die Pille
/// sitzt mittig). Gewählt: Lila mit weißer Schrift (Fredoka 600/16) und
/// weißem Häkchen davor – vier nebeneinanderliegende Knöpfe sind sonst nur
/// farblich unterscheidbar, das Häkchen macht die Markierung eindeutig.
/// Ungewählt: durchsichtiger Grund, 2 dp Rand und Schrift in Lila. Ein Tipp
/// wählt sofort ([onTap]; dann ist die Zeile das Touch-Ziel
/// `touch-eltern-stufe-<n>` und speichert dauerhaft); ohne `onTap` reine
/// Darstellung.
class ElternStufeKnopf extends StatelessWidget {
  const ElternStufeKnopf({
    super.key,
    required this.stufe,
    required this.ausgewaehlt,
    this.onTap,
  });

  /// Die Klassenstufe dieses Knopfs, 1..[Lernstand.maxKlasse].
  final int stufe;

  /// Ob das Kind gerade in dieser Stufe rechnet (Häkchen, Lila).
  final bool ausgewaehlt;

  final VoidCallback? onTap;

  /// Beschriftung, wie Eltern sie lesen.
  static String titel(int stufe) => 'Stufe $stufe';

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(BilderbuchRadien.elternStufe);
    final textFarbe = ausgewaehlt
        ? BilderbuchFarben.elternStufeAktivText
        : BilderbuchFarben.elternStufeText;
    return Semantics(
      key: ElternStufeKeys.semantik(stufe),
      button: onTap != null,
      selected: ausgewaehlt,
      label: '${ElternTexte.stufe} $stufe',
      child: RepaintBoundary(
        child: SizedBox(
          key: onTap == null ? null : ElternStufeKeys.touch(stufe),
          height: BilderbuchMasse.touchMin,
          child: InkFlaeche(
            onTap: onTap,
            borderRadius: radius,
            splashColor: BilderbuchFarben.karte.withValues(alpha: 0.18),
            highlightColor: BilderbuchFarben.durchsichtig,
            child: Center(
              child: Container(
                height: BilderbuchMasse.elternStufeHoehe,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: ausgewaehlt
                      ? BilderbuchFarben.elternStufeAktiv
                      : BilderbuchFarben.elternStufeAus,
                  borderRadius: radius,
                  border: Border.all(
                    color: BilderbuchFarben.elternStufeRand,
                    width: BilderbuchMasse.elternStufeRand,
                  ),
                ),
                // Bei sehr schmalen Bildschirmen (Phone-Breite ab etwa
                // 360 dp) ist die Pille innen nur knapp breiter als Häkchen
                // und Beschriftung: `scaleDown` verkleinert den Inhalt dann
                // ein wenig, statt die Beschriftung abzuschneiden – auf den
                // Zielgrößen (800×1280, 600×960) und ab 412 dp bleibt alles
                // in Originalgröße.
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (ausgewaehlt) ...[
                          Icon(
                            Icons.check,
                            key: ElternStufeKeys.haekchen(stufe),
                            size: BilderbuchMasse.elternStufeIcon,
                            color: textFarbe,
                          ),
                          SizedBox(width: BilderbuchMasse.elternStufeIconGap),
                        ],
                        Text(
                          titel(stufe),
                          maxLines: 1,
                          softWrap: false,
                          style: BilderbuchSchrift.elternStufe.copyWith(
                            color: textFarbe,
                          ),
                        ),
                      ],
                    ),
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

/// Bestätigungszeile unter den Sticker-Welt-Karten (Issue #38 AP4, Entwurf
/// Abschnitt 4): zeigt Eltern jederzeit – und nach dem Umschalten aktiv
/// bestätigt –, dass bereits gesammelte Sticker beim Wechsel erhalten bleiben.
class _WeltBestaetigungsZeile extends StatelessWidget {
  const _WeltBestaetigungsZeile({required this.bestaetigt});

  final bool bestaetigt;

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    final farbe = bestaetigt
        ? BilderbuchFarben.mintDunkel
        : BilderbuchFarben.ink2;
    final schriftGroesse = math.max(
      BilderbuchMasse.elternFliesstextMin,
      BilderbuchSchrift.elternWeltHinweis.fontSize! * s,
    );
    final iconGroesse = math.max(
      BilderbuchMasse.elternFliesstextMin + 2,
      BilderbuchMasse.elternWeltHinweisIcon * s,
    );
    return Semantics(
      key: ElternKeys.weltBestaetigung,
      liveRegion: bestaetigt,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            bestaetigt
                ? Icons.check_circle_rounded
                : Icons.check_circle_outline_rounded,
            size: iconGroesse,
            color: farbe,
          ),
          SizedBox(width: BilderbuchMasse.elternWeltHinweisGap * s),
          Expanded(
            child: Text(
              ElternTexte.stickerBleibenErhalten,
              style: BilderbuchSchrift.elternWeltHinweis.copyWith(
                fontSize: schriftGroesse,
                color: farbe,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
