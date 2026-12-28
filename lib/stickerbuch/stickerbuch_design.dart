import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

import '../app_theme.dart';
import '../welten/sticker_welt.dart';

/// Rahmen-Stil um das 15-Slot-Sticker-Raster (Issue #38, Entwurf Abschnitt 5).
enum StickerBuchRahmenStil {
  /// Bisheriger einfacher Rahmen des Einheitsbuchs.
  einfach,

  /// Goldrahmen als Doppellinie (#E0A83A) der Prinzessinnen-Welt.
  goldDoppellinie,

  /// Rahmen mit gelben Diagonalstreifen der Fahrzeug-Welt (AP3).
  diagonalStreifen,
}

/// Art der Eck-Deko im Welt-Stickerbuch (Issue #38, Entwurf Abschnitt 5).
enum StickerBuchDekoStil {
  /// Keine Eck-Deko (bisheriges Einheitsbuch).
  keine,

  /// Vorhandene Sticker-Bilder an den Ecken (Prinzessinnen: Krone, Herz,
  /// Zauberstab).
  bilder,

  /// Gezeichnetes Zielfahnen-Karo an den Ecken (Fahrzeuge, AP3).
  zielfahnenKaro,
}

/// Stil der „Buch voll“-Feier je Welt (Issue #38, Entwurf Abschnitt 5).
enum StickerBuchFeierStil {
  /// Bisherige neutrale Einheits-Feier (lila Verlauf, Standard-Konfetti).
  einheit,

  /// Prinzessinnen-Welt: Rosa/Violett-Verlauf, Regenbogenbogen, Goldfunken und
  /// Herzen.
  prinzessinnen,

  /// Fahrzeug-Welt: blau/gelbe Konfetti und wehende Zielfahne (AP3).
  fahrzeuge,
}

/// Gestaltungs-Konfiguration für Stickerbuch und „Buch voll“-Feier je Welt
/// (Issue #38, Entwurf Abschnitt 1, 2 und 5).
///
/// Ein gemeinsames Stickerbuch- und Feier-Widget wird über diese Datenklasse
/// eingefärbt und dekoriert (ein Widget, weltabhängige Konfiguration statt
/// kopierter Screens). Alle Farbwerte stammen zentral aus [BilderbuchFarben]
/// in `lib/app_theme.dart` (Konvention: keine Hex-Werte in Screens).
class StickerBuchDesign {
  const StickerBuchDesign({
    required this.welt,
    required this.hintergrundVerlauf,
    required this.rahmenFarbe,
    required this.rahmenSekundaerFarbe,
    required this.rahmenStil,
    required this.slotOffenFarbe,
    required this.slotOffenRandFarbe,
    required this.slotZuFlaeche,
    required this.slotZuRand,
    required this.schlossFarbe,
    required this.sternAktivFarbe,
    required this.sternInaktivFarbe,
    required this.dekoStil,
    required this.dekoAssets,
    required this.dekoDeckkraft,
    required this.feierKey,
    required this.feierStil,
    required this.feierHintergrund,
    required this.feierTextFarbe,
    required this.feierKachelFarbe,
    required this.feierKachelRandFarbe,
    required this.feierScheinVon,
    required this.feierScheinBis,
    required this.feierHauptMotiv,
  });

  /// Zugehörige Sticker-Welt; `null` beim Referenz-Einheitsdesign.
  final StickerWelt? welt;

  /// Hintergrund-Verlauf des Stickerbuchs.
  final LinearGradient hintergrundVerlauf;

  /// Hauptfarbe des Rahmens um das 15-Slot-Raster.
  final Color rahmenFarbe;

  /// Zweite Rahmenfarbe (z. B. Innenakzent oder Diagonalstreifen).
  final Color rahmenSekundaerFarbe;

  /// Art der Rahmen-Zeichnung um das Raster.
  final StickerBuchRahmenStil rahmenStil;

  /// Kartenfarbe freigeschalteter Sticker-Slots.
  final Color slotOffenFarbe;

  /// Randfarbe freigeschalteter Sticker-Slots.
  final Color slotOffenRandFarbe;

  /// Flächenfarbe gesperrter Sticker-Slots.
  final Color slotZuFlaeche;

  /// Umrissfarbe gesperrter Sticker-Slots.
  final Color slotZuRand;

  /// Farbe des Schloss-Symbols in gesperrten Slots.
  final Color schlossFarbe;

  /// Farbe ausgefüllter Fortschritts-Sterne im Kopf.
  final Color sternAktivFarbe;

  /// Farbe leerer Fortschritts-Sterne im Kopf.
  final Color sternInaktivFarbe;

  /// Art der Eck-Deko (keine, Sticker-Bilder oder Zielfahnen-Karo).
  final StickerBuchDekoStil dekoStil;

  /// Vorhandene Deko-Grafiken aus `assets/ui/` an den Ecken (leer im
  /// bisherigen Einheitsdesign und bei gezeichnetem Zielfahnen-Karo).
  final List<String> dekoAssets;

  /// Deckkraft der Eck-Deko (15–20 % laut Entwurf Abschnitt 5).
  final double dekoDeckkraft;

  /// Stabiler Widget-Key der zugehörigen „Buch voll“-Feier (Entwurf Abschnitt
  /// 8, z. B. `ValueKey('feier_prinzessinnen')`, `ValueKey('feier_fahrzeuge')`).
  final Key feierKey;

  /// Partikel- und Bühnen-Stil der „Buch voll“-Feier.
  final StickerBuchFeierStil feierStil;

  /// Hintergrund-Verlauf der „Buch voll“-Feier.
  final Gradient feierHintergrund;

  /// Farbe der Unterzeile der Feier.
  final Color feierTextFarbe;

  /// Hintergrundfarbe der Sticker-Kacheln in der Feier.
  final Color feierKachelFarbe;

  /// Rahmenfarbe der Sticker-Kacheln in der Feier.
  final Color feierKachelRandFarbe;

  /// Innerer/äußerer Farbton des Lichtscheins hinter dem Bühnen-Motiv.
  final Color feierScheinVon;
  final Color feierScheinBis;

  /// Zentrales Bühnen-Motiv der Feier.
  final String feierHauptMotiv;

  /// Referenz-Konstante des bisherigen Einheitsdesigns (Entwurf Abschnitt 10):
  /// warme Sand-Töne ohne Eck-Deko und lila Einheits-Feier.
  static const StickerBuchDesign einheitsDesign = StickerBuchDesign(
    welt: null,
    hintergrundVerlauf: BilderbuchFarben.buchSeite,
    rahmenFarbe: BilderbuchFarben.buchSeiteRand,
    rahmenSekundaerFarbe: BilderbuchFarben.karte,
    rahmenStil: StickerBuchRahmenStil.einfach,
    slotOffenFarbe: BilderbuchFarben.slotVoll,
    slotOffenRandFarbe: BilderbuchFarben.kartenRand,
    slotZuFlaeche: BilderbuchFarben.slotZuFlaeche,
    slotZuRand: BilderbuchFarben.slotZuRand,
    schlossFarbe: BilderbuchFarben.schloss,
    sternAktivFarbe: BilderbuchFarben.gelb,
    sternInaktivFarbe: BilderbuchFarben.lilaHell,
    dekoStil: StickerBuchDekoStil.keine,
    dekoAssets: <String>[],
    dekoDeckkraft: 0.0,
    feierKey: ValueKey<String>('feier_einheit'),
    feierStil: StickerBuchFeierStil.einheit,
    feierHintergrund: BilderbuchFarben.feier,
    feierTextFarbe: BilderbuchFarben.feierText,
    feierKachelFarbe: BilderbuchFarben.feierKachel,
    feierKachelRandFarbe: BilderbuchFarben.durchsichtig,
    feierScheinVon: BilderbuchFarben.feierScheinVon,
    feierScheinBis: BilderbuchFarben.feierScheinBis,
    feierHauptMotiv: BilderbuchAssets.stickerKrone,
  );

  /// Gestaltung der Prinzessinnen-Welt (Issue #38 AP2, Entwurf Abschnitt 5):
  /// Verlauf #FFE0EE → #E5C9F5, Goldrahmen #E0A83A als Doppellinie, Eck-Deko
  /// aus Krone, Herz und Zauberstab (18 % Deckkraft) sowie eigene
  /// Prinzessinnen-Feier mit Goldfunken, Herzen und Regenbogenbogen in
  /// Rosa/Violett.
  static const StickerBuchDesign prinzessinnen = StickerBuchDesign(
    welt: StickerWelt.prinzessinnen,
    hintergrundVerlauf: BilderbuchFarben.prinzessinBuchVerlauf,
    rahmenFarbe: BilderbuchFarben.prinzessinGoldRahmen,
    rahmenSekundaerFarbe: BilderbuchFarben.prinzessinGoldRahmenHell,
    rahmenStil: StickerBuchRahmenStil.goldDoppellinie,
    slotOffenFarbe: BilderbuchFarben.prinzessinSlotOffen,
    slotOffenRandFarbe: BilderbuchFarben.prinzessinSlotOffenRand,
    slotZuFlaeche: BilderbuchFarben.prinzessinSlotZuFlaeche,
    slotZuRand: BilderbuchFarben.prinzessinSlotZuRand,
    schlossFarbe: BilderbuchFarben.prinzessinSchloss,
    sternAktivFarbe: BilderbuchFarben.prinzessinSternAktiv,
    sternInaktivFarbe: BilderbuchFarben.prinzessinSternInaktiv,
    dekoStil: StickerBuchDekoStil.bilder,
    dekoAssets: <String>[
      BilderbuchAssets.stickerKrone,
      BilderbuchAssets.stickerHerz,
      BilderbuchAssets.stickerZauberstab,
    ],
    dekoDeckkraft: 0.18,
    feierKey: ValueKey<String>('feier_prinzessinnen'),
    feierStil: StickerBuchFeierStil.prinzessinnen,
    feierHintergrund: BilderbuchFarben.prinzessinFeierVerlauf,
    feierTextFarbe: BilderbuchFarben.prinzessinFeierText,
    feierKachelFarbe: BilderbuchFarben.prinzessinFeierKachel,
    feierKachelRandFarbe: BilderbuchFarben.prinzessinFeierKachelRand,
    feierScheinVon: BilderbuchFarben.prinzessinFeierScheinVon,
    feierScheinBis: BilderbuchFarben.prinzessinFeierScheinBis,
    feierHauptMotiv: BilderbuchAssets.stickerPrinzessin,
  );

  /// Gestaltung der Fahrzeug-Welt (Issue #38 AP3, Entwurf Abschnitt 5):
  /// Verlauf #BEE3FA → #E8F4FF, Rahmen #1F4E79 mit gelben Diagonalstreifen
  /// #FFC72C, Zielfahnen-Karo an den Ecken (18 % Deckkraft) sowie eigene
  /// Fahrzeug-Feier mit blau/gelbem Konfetti und wehender Zielfahne.
  static const StickerBuchDesign fahrzeuge = StickerBuchDesign(
    welt: StickerWelt.fahrzeuge,
    hintergrundVerlauf: BilderbuchFarben.fahrzeugBuchVerlauf,
    rahmenFarbe: BilderbuchFarben.fahrzeugRahmen,
    rahmenSekundaerFarbe: BilderbuchFarben.fahrzeugStreifenGelb,
    rahmenStil: StickerBuchRahmenStil.diagonalStreifen,
    slotOffenFarbe: BilderbuchFarben.fahrzeugSlotOffen,
    slotOffenRandFarbe: BilderbuchFarben.fahrzeugSlotOffenRand,
    slotZuFlaeche: BilderbuchFarben.fahrzeugSlotZuFlaeche,
    slotZuRand: BilderbuchFarben.fahrzeugSlotZuRand,
    schlossFarbe: BilderbuchFarben.fahrzeugSchloss,
    sternAktivFarbe: BilderbuchFarben.fahrzeugSternAktiv,
    sternInaktivFarbe: BilderbuchFarben.fahrzeugSternInaktiv,
    dekoStil: StickerBuchDekoStil.zielfahnenKaro,
    dekoAssets: <String>[],
    dekoDeckkraft: 0.18,
    feierKey: ValueKey<String>('feier_fahrzeuge'),
    feierStil: StickerBuchFeierStil.fahrzeuge,
    feierHintergrund: BilderbuchFarben.fahrzeugFeierVerlauf,
    feierTextFarbe: BilderbuchFarben.fahrzeugFeierText,
    feierKachelFarbe: BilderbuchFarben.fahrzeugFeierKachel,
    feierKachelRandFarbe: BilderbuchFarben.fahrzeugFeierKachelRand,
    feierScheinVon: BilderbuchFarben.fahrzeugFeierScheinVon,
    feierScheinBis: BilderbuchFarben.fahrzeugFeierScheinBis,
    feierHauptMotiv: BilderbuchAssets.stickerPolizei,
  );

  /// Liefert das [StickerBuchDesign] für [welt] (Entwurf Abschnitt 2).
  static StickerBuchDesign designsFuer(StickerWelt? welt) => switch (welt) {
    StickerWelt.prinzessinnen => prinzessinnen,
    StickerWelt.fahrzeuge => fahrzeuge,
    null => einheitsDesign,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StickerBuchDesign &&
          other.welt == welt &&
          other.hintergrundVerlauf == hintergrundVerlauf &&
          other.rahmenFarbe == rahmenFarbe &&
          other.rahmenSekundaerFarbe == rahmenSekundaerFarbe &&
          other.rahmenStil == rahmenStil &&
          other.slotOffenFarbe == slotOffenFarbe &&
          other.slotOffenRandFarbe == slotOffenRandFarbe &&
          other.slotZuFlaeche == slotZuFlaeche &&
          other.slotZuRand == slotZuRand &&
          other.schlossFarbe == schlossFarbe &&
          other.sternAktivFarbe == sternAktivFarbe &&
          other.sternInaktivFarbe == sternInaktivFarbe &&
          other.dekoStil == dekoStil &&
          listEquals(other.dekoAssets, dekoAssets) &&
          other.dekoDeckkraft == dekoDeckkraft &&
          other.feierKey == feierKey &&
          other.feierStil == feierStil &&
          other.feierHintergrund == feierHintergrund &&
          other.feierTextFarbe == feierTextFarbe &&
          other.feierKachelFarbe == feierKachelFarbe &&
          other.feierKachelRandFarbe == feierKachelRandFarbe &&
          other.feierScheinVon == feierScheinVon &&
          other.feierScheinBis == feierScheinBis &&
          other.feierHauptMotiv == feierHauptMotiv;

  @override
  int get hashCode => Object.hashAll(<Object?>[
    welt,
    hintergrundVerlauf,
    rahmenFarbe,
    rahmenSekundaerFarbe,
    rahmenStil,
    slotOffenFarbe,
    slotOffenRandFarbe,
    slotZuFlaeche,
    slotZuRand,
    schlossFarbe,
    sternAktivFarbe,
    sternInaktivFarbe,
    dekoStil,
    Object.hashAll(dekoAssets),
    dekoDeckkraft,
    feierKey,
    feierStil,
    feierHintergrund,
    feierTextFarbe,
    feierKachelFarbe,
    feierKachelRandFarbe,
    feierScheinVon,
    feierScheinBis,
    feierHauptMotiv,
  ]);
}

/// Top-Level-Helfer gemäß Entwurf Abschnitt 2 (`designsFuer(welt)`).
StickerBuchDesign designsFuer(StickerWelt? welt) =>
    StickerBuchDesign.designsFuer(welt);
