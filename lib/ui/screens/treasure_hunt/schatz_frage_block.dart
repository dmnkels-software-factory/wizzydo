import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../../games/schatzsuche/runde.dart';
import '../../../vorlesen/vorlese_meldung.dart';
import '../../../vorlesen/vorlese_steuerung.dart';
import '../../../widgets/hinweis_banner.dart';
import '../../widgets/badge.dart';
import '../../widgets/skala.dart';
import '../../widgets/spruch_band.dart';
import 'antwort_kristall.dart';
import 'schatz_keys.dart';

/// Der Zauberspruch auf dem Spruch-Band (Entwurf 05_schatzsuche): „7 + 5 =“
/// mit dem Rechenzeichen in Lila, die Lücke „?“ setzt das [SpruchBand].
///
/// Der Aufgabentext selbst ist genau ein `Text` unter dem Key
/// [SchatzKeys.zauberspruch] (die Abnahme liest ihn und rechnet die Aufgabe
/// nach); das gefärbte Rechenzeichen liegt als zweites `Text` darüber,
/// gemessen an der Breite des Textteils davor – außerhalb des Keys. Das
/// Rechen-Duell (07_rechen_duell) nutzt denselben Baustein mit seinem Key
/// über [spruchKey].
class ZauberSpruchText extends StatelessWidget {
  const ZauberSpruchText({
    super.key,
    required this.text,
    this.spruchKey = SchatzKeys.zauberspruch,
  });

  final String text;

  /// Key um den Aufgabentext (Standard: der der Schatzsuche).
  final Key spruchKey;

  /// Rechenzeichen des Zauberspruchs (+, −, ×, ÷); `null` bei Sachtexten.
  static final RegExp _zeichen = RegExp(r'[+−×÷]');

  @override
  Widget build(BuildContext context) {
    final stil = DefaultTextStyle.of(context).style
        .merge(skaliertext(context, BilderbuchSchrift.spruch));
    final match = _zeichen.firstMatch(text);
    if (match == null) {
      return KeyedSubtree(
        key: spruchKey,
        child: Text(text, maxLines: 1, style: stil),
      );
    }
    // Breite des Textteils vor dem Rechenzeichen – mit demselben Stil und
    // derselben Skalierung wie der Text darunter, damit das Zeichen deckungsgleich
    // darüber liegt.
    final messer = TextPainter(
      text: TextSpan(text: text.substring(0, match.start), style: stil),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    )..layout();
    final vorRechenzeichen = messer.width;
    messer.dispose();
    return Stack(
      children: [
        KeyedSubtree(
          key: spruchKey,
          child: Text(text, maxLines: 1, style: stil),
        ),
        Positioned(
          left: vorRechenzeichen,
          top: 0,
          child: Text(
            match.group(0)!,
            maxLines: 1,
            style: stil.copyWith(color: BilderbuchFarben.lila),
          ),
        ),
      ],
    );
  }
}

/// Lob-Band während des Laufs zur nächsten Truhe: dieselbe Pille wie das
/// Spruch-Band (132 hoch, Verlauf, Unterrand 7), Text „Super! Die Truhe ist
/// offen!“ in Fredoka 700/52 Lila-Dunkel.
class LobBand extends StatelessWidget {
  const LobBand({
    super.key,
    this.text = SchatzTexte.lob,
    this.bandKey = SchatzKeys.lob,
  });

  final String text;

  /// Key um das Band (Standard: das der Schatzsuche; das Rechen-Duell setzt
  /// sein eigenes).
  final Key bandKey;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    return Semantics(
      container: true,
      label: text,
      // AP2: Das Lob wird vorgelesen, sobald es erscheint.
      child: VorleseMeldung(
        text: text,
        art: VorleseArt.lob,
        child: Container(
          key: bandKey,
          margin: EdgeInsets.symmetric(
            horizontal: BilderbuchMasse.spruchAussen * skala,
          ),
          height: BilderbuchMasse.spruchHoehe * skala,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [BilderbuchFarben.spruchVon, BilderbuchFarben.spruchBis],
            ),
            borderRadius: BorderRadius.circular(
              BilderbuchRadien.spruch * skala,
            ),
            boxShadow: BilderbuchSchatten.spruch,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: BilderbuchMasse.spruchInnen * skala,
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                maxLines: 1,
                style: skaliertext(context, BilderbuchSchrift.lob),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fragen-Block der Schatzsuche unten (Entwurf 05_schatzsuche): die Badge-
/// Zeile („Zauberspruch“, nach einem Fehler der Hinweis), das Spruch-Band mit
/// dem Zauberspruch und der Lücke, darunter die Antwort-Kristalle (150 hoch,
/// Abstand 18, 40 außen) und 46 zum Rand. Während des Laufs zur nächsten
/// Truhe stehen Lob-Band statt Spruch-Band und keine Kristalle – die Höhen
/// bleiben erhalten, nichts springt.
///
/// Passt die breiteste Antwort nicht auf ihren Kristall (Klasse 4: sechs
/// Stellen), bekommen alle Kristalle der Aufgabe denselben
/// Verkleinerungs-Faktor ([AntwortKristall.gemeinsameZahlSkala]) – die
/// Zahlen bleiben einzeilig und gleich groß, keine sticht hervor.
///
/// Mehrfach-Tipps zählen nicht als Fehler (Issue 86): Bei einem wiederholten
/// Tipp auf eine bereits gezählte falsche Option zeigt der Block über dem
/// Spruch-Band das gemeinsame [HinweisBanner] ([banner], Text
/// `SchatzTexte.hinweisWiederholt`) – der getippte Kristall wackelt sanft
/// ([hinweisZaehler], [hinweisGetippt]). Das Banner liegt dabei über der
/// Badge-Zeile („Zauberspruch“ bzw. dem Hinweis „Fast! Probier es nochmal.“),
/// die es für seine 3 s verdeckt, und endet 8 dp über dem Spruch-Band: Der
/// Zauberspruch – die Aufgabe, die das Kind neu rechnen soll – bleibt frei;
/// 24 dp über der Optionsreihe (Entwurf) läge es auf dem Spruch-Band. Es
/// blockiert nichts (`IgnorePointer`), die Kristalle bleiben bedienbar.
class SchatzFrageBlock extends StatelessWidget {
  const SchatzFrageBlock({
    super.key,
    required this.runde,
    required this.falsch,
    required this.fehlZaehler,
    required this.letzteFalsche,
    required this.onAntwort,
    this.banner,
    this.hinweisZaehler = 0,
    this.hinweisGetippt,
  });

  final SchatzRunde runde;

  /// Ob seit dem letzten Erfolg falsch getippt wurde (Hinweis in der
  /// Badge-Zeile). Ein abgelaufenes Zeitfenster zählt nicht (Issue #2).
  final bool falsch;

  /// Anzahl falscher Antworten der laufenden Aufgabe – treibt das Wobble.
  final int fehlZaehler;

  /// Zuletzt falsch getippte Zahl (welcher Kristall wackelt).
  final int? letzteFalsche;

  final void Function(int wahl) onAntwort;

  /// Steuerung des Hinweis-Banners (Issue 86): Der Screen besitzt sie, der
  /// Block baut das Banner, solange es sichtbar ist; `null` in isolierten
  /// Tests – dann zeigt der Block kein Banner.
  final HinweisBannerSteuerung? banner;

  /// Zahl der Hinweise bei wiederholtem Tipp der laufenden Aufgabe – treibt
  /// das sanfte Wackeln.
  final int hinweisZaehler;

  /// Zuletzt wiederholt getippte Zahl (welcher Kristall sanft wackelt).
  final int? hinweisGetippt;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final frage = runde.aufgabe;
    final stelltFrage = runde.phase == SchatzRundenPhase.frage && frage != null;
    final aussen = BilderbuchMasse.spruchAussen * skala;
    final kristallHoehe = BilderbuchSkala.touchFuer(
      context,
      BilderbuchMasse.antwortHoehe,
    );
    // Hinweis-Banner (Issue 86): über der Badge-Zeile, 24 dp Seitenrand; die
    // Unterkante liegt an der Unterkante der Badge-Zeile (8 dp über dem
    // Spruch-Band), die Höhe wächst nach oben in die freie Fläche der Karte.
    // Ein nicht positioniertes Kind bestimmt die Größe des Stacks – das
    // Banner ändert das Layout nicht (kein Springen der Karte).
    final bannerUnten =
        BilderbuchMasse.schatzUnten * skala +
        kristallHoehe +
        BilderbuchMasse.schatzBandAbstand * skala +
        BilderbuchMasse.spruchHoehe * skala +
        BilderbuchMasse.schatzBadgeUnten * skala;
    final steuerung = banner;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                aussen,
                0,
                aussen,
                BilderbuchMasse.schatzBadgeUnten * skala,
              ),
              child: SizedBox(
                height: BilderbuchMasse.badgeHoehe * skala,
                child: Center(
                  child: switch (runde.phase) {
                    // AP2: Der Hinweis nach einem Fehler wird vorgelesen.
                    SchatzRundenPhase.frage when falsch => VorleseMeldung(
                      text: SchatzTexte.hinweis,
                      child: BilderbuchBadge(
                        key: SchatzKeys.hinweis,
                        text: SchatzTexte.hinweis,
                        farbe: BadgeFarbe.weiss,
                        stil: BilderbuchSchrift.hinweis,
                      ),
                    ),
                    SchatzRundenPhase.frage => const BilderbuchBadge(
                      text: SchatzTexte.zauberspruch,
                      farbe: BadgeFarbe.lila,
                      schatten: true,
                    ),
                    _ => null,
                  },
                ),
              ),
            ),
            if (stelltFrage)
              SpruchBand(
                text: '${frage.zauberspruch} =',
                lueckeText: SchatzTexte.frage,
                inhalt: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ZauberSpruchText(text: frage.zauberspruch),
                    Text(
                      ' =',
                      maxLines: 1,
                      style: skaliertext(context, BilderbuchSchrift.spruch),
                    ),
                  ],
                ),
              )
            else
              const LobBand(),
            SizedBox(height: BilderbuchMasse.schatzBandAbstand * skala),
            if (stelltFrage)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: aussen),
                child: SizedBox(
                  height: kristallHoehe,
                  child: LayoutBuilder(
                    builder: (context, mass) {
                      // Breite einer Kristall-Zelle: Die Zeile teilt ihre Breite
                      // gleichmäßig auf die Zellen auf, links und rechts je der
                      // halbe Kristall-Abstand.
                      final zellen = frage.optionen.isEmpty
                          ? 1
                          : frage.optionen.length;
                      final zellBreite = mass.maxWidth.isFinite
                          ? mass.maxWidth / zellen -
                                BilderbuchMasse.antwortGap * skala
                          : double.infinity;
                      // Passt die breiteste Zahl nicht auf den Kristall (Klasse 4:
                      // sechsstellig), werden alle Kristalle der Aufgabe gleich
                      // viel kleiner – keine Zahl bricht um, keine sticht durch
                      // ihre Größe hervor.
                      final zahlSkala = AntwortKristall.gemeinsameZahlSkala(
                        context,
                        frage.optionen,
                        zellBreite: zellBreite,
                      );
                      return Row(
                        children: [
                          for (var i = 0; i < frage.optionen.length; i++)
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal:
                                      BilderbuchMasse.antwortGap / 2 * skala,
                                ),
                                child: KeyedSubtree(
                                  key: SchatzKeys.antwort(i),
                                  child: AntwortKristall(
                                    id: '$i',
                                    zahl: frage.optionen[i],
                                    farbe:
                                        KristallFarbe.values[i %
                                            KristallFarbe.values.length],
                                    fehlZaehler: fehlZaehler,
                                    falschGetippt:
                                        frage.optionen[i] == letzteFalsche,
                                    zahlSkala: zahlSkala,
                                    hinweisZaehler: hinweisZaehler,
                                    hinweisGetippt:
                                        frage.optionen[i] == hinweisGetippt,
                                    onTap: () => onAntwort(frage.optionen[i]),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              )
            else
              SizedBox(height: kristallHoehe),
            SizedBox(height: BilderbuchMasse.schatzUnten * skala),
          ],
        ),
        // Hinweis-Banner (Issue 86): nur solange ein Hinweis läuft; jede neue
        // Eingabe ersetzt oder beendet es (der Screen steuert das).
        if (steuerung != null && steuerung.sichtbar)
          Positioned(
            left: BilderbuchMasse.hinweisBannerSeiten * skala,
            right: BilderbuchMasse.hinweisBannerSeiten * skala,
            bottom: bannerUnten,
            child: HinweisBanner(
              text: steuerung.text!,
              deckkraft: steuerung.deckkraft,
              groesse: steuerung.groesse,
            ),
          ),
      ],
    );
  }
}
