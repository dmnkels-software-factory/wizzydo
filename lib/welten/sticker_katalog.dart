import 'sticker_welt.dart';

/// Einzelnes Sticker-Motiv in einer Sammelwelt (Issue #38, Entwurf Abschnitt 2).
class StickerMotiv {
  const StickerMotiv({required this.schluessel, required this.assetPfad});

  /// Eindeutiger Schlüssel des Motivs (z. B. `prinzessin`, `polizei`).
  final String schluessel;

  /// Asset-Pfad unter `assets/ui/` (z. B. `assets/ui/sticker_prinzessin.png`).
  final String assetPfad;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StickerMotiv &&
          other.schluessel == schluessel &&
          other.assetPfad == assetPfad;

  @override
  int get hashCode => Object.hash(schluessel, assetPfad);

  @override
  String toString() => 'StickerMotiv($schluessel, $assetPfad)';
}

/// Katalog der beiden Sticker-Welten mit je genau 15 Motiven in fester
/// Slot-Reihenfolge 0–14 (Spezifikation Anforderungen 5–7, Entwurf Abschnitt 2).
///
/// Der Freischaltstand liegt weltunabhängig in 15 Slots; beim Wechsel der Welt
/// bildet dieser Katalog jeden Slot 0..14 auf das entsprechende Motiv der
/// gewählten Welt ab.
class StickerKatalog {
  StickerKatalog._();

  /// Feste Anzahl weltunabhängiger Sticker-Slots.
  static const int anzahlSlots = 15;

  /// Die 15 Motive der Prinzessinnen-Welt in Slot-Reihenfolge (0–14).
  static const List<StickerMotiv> prinzessinnenMotive = <StickerMotiv>[
    StickerMotiv(
      schluessel: 'prinzessin',
      assetPfad: 'assets/ui/sticker_prinzessin.png',
    ),
    StickerMotiv(
      schluessel: 'kutsche',
      assetPfad: 'assets/ui/sticker_kutsche.png',
    ),
    StickerMotiv(
      schluessel: 'schuh',
      assetPfad: 'assets/ui/sticker_schuh.png',
    ),
    StickerMotiv(
      schluessel: 'spiegel',
      assetPfad: 'assets/ui/sticker_spiegel.png',
    ),
    StickerMotiv(
      schluessel: 'fee',
      assetPfad: 'assets/ui/sticker_fee.png',
    ),
    StickerMotiv(
      schluessel: 'frosch',
      assetPfad: 'assets/ui/sticker_frosch.png',
    ),
    StickerMotiv(
      schluessel: 'diadem',
      assetPfad: 'assets/ui/sticker_diadem.png',
    ),
    StickerMotiv(
      schluessel: 'schmuckkasten',
      assetPfad: 'assets/ui/sticker_schmuckkasten.png',
    ),
    StickerMotiv(
      schluessel: 'schwan',
      assetPfad: 'assets/ui/sticker_schwan.png',
    ),
    StickerMotiv(
      schluessel: 'teeparty',
      assetPfad: 'assets/ui/sticker_teeparty.png',
    ),
    StickerMotiv(
      schluessel: 'einhorn',
      assetPfad: 'assets/ui/sticker_einhorn.png',
    ),
    StickerMotiv(
      schluessel: 'krone',
      assetPfad: 'assets/ui/sticker_krone.png',
    ),
    StickerMotiv(
      schluessel: 'schloss',
      assetPfad: 'assets/ui/sticker_schloss.png',
    ),
    StickerMotiv(
      schluessel: 'zauberstab',
      assetPfad: 'assets/ui/sticker_zauberstab.png',
    ),
    StickerMotiv(
      schluessel: 'herz',
      assetPfad: 'assets/ui/sticker_herz.png',
    ),
  ];

  /// Die 15 Motive der Fahrzeug-Welt in Slot-Reihenfolge (0–14).
  static const List<StickerMotiv> fahrzeugeMotive = <StickerMotiv>[
    StickerMotiv(
      schluessel: 'polizei',
      assetPfad: 'assets/ui/sticker_polizei.png',
    ),
    StickerMotiv(
      schluessel: 'krankenwagen',
      assetPfad: 'assets/ui/sticker_krankenwagen.png',
    ),
    StickerMotiv(
      schluessel: 'traktor',
      assetPfad: 'assets/ui/sticker_traktor.png',
    ),
    StickerMotiv(
      schluessel: 'muellauto',
      assetPfad: 'assets/ui/sticker_muellauto.png',
    ),
    StickerMotiv(
      schluessel: 'flugzeug',
      assetPfad: 'assets/ui/sticker_flugzeug.png',
    ),
    StickerMotiv(
      schluessel: 'hubschrauber',
      assetPfad: 'assets/ui/sticker_hubschrauber.png',
    ),
    StickerMotiv(
      schluessel: 'schiff',
      assetPfad: 'assets/ui/sticker_schiff.png',
    ),
    StickerMotiv(
      schluessel: 'motorrad',
      assetPfad: 'assets/ui/sticker_motorrad.png',
    ),
    StickerMotiv(
      schluessel: 'kran',
      assetPfad: 'assets/ui/sticker_kran.png',
    ),
    StickerMotiv(
      schluessel: 'lastwagen',
      assetPfad: 'assets/ui/sticker_lastwagen.png',
    ),
    StickerMotiv(
      schluessel: 'bagger',
      assetPfad: 'assets/ui/sticker_bagger.png',
    ),
    StickerMotiv(
      schluessel: 'feuerwehr',
      assetPfad: 'assets/ui/sticker_feuerwehr.png',
    ),
    StickerMotiv(
      schluessel: 'rennauto',
      assetPfad: 'assets/ui/sticker_rennauto.png',
    ),
    StickerMotiv(
      schluessel: 'zug',
      assetPfad: 'assets/ui/sticker_zug.png',
    ),
    StickerMotiv(
      schluessel: 'rakete',
      assetPfad: 'assets/ui/sticker_rakete.png',
    ),
  ];

  /// Liefert die 15 Motive der gewählten [welt] in Slot-Reihenfolge (0–14).
  static List<StickerMotiv> motiveFuer(StickerWelt welt) => switch (welt) {
    StickerWelt.prinzessinnen => prinzessinnenMotive,
    StickerWelt.fahrzeuge => fahrzeugeMotive,
  };

  /// Liefert das Motiv an Slot-Position [slot] (0..14) für [welt].
  static StickerMotiv motivFuerSlot(StickerWelt welt, int slot) {
    RangeError.checkValueInInterval(slot, 0, anzahlSlots - 1, 'slot');
    return motiveFuer(welt)[slot];
  }

  /// Vorschaubild für die Auswahl beim ersten Start und den Eltern-Bereich
  /// (Prinzessin für Mädchen, Polizeifahrzeug für Junge).
  static String wahlBildFuer(StickerWelt welt) => motiveFuer(welt).first.assetPfad;

  /// Feste Slot-Zuordnung (0..14) für Puzzle-Sticker (Slots 0..4, 0-basierter
  /// Sticker-Index).
  static int slotFuerPuzzleSticker(int stickerIndex) =>
      stickerIndex.clamp(0, 4);

  /// Feste Slot-Zuordnung (0..14) für Schatzsuche-Sticker (Slots 5..8).
  static int slotFuerSchatzSticker(int index) => 5 + index.clamp(0, 3);

  /// Feste Slot-Zuordnung (0..14) für Mathe-Markt-Sticker (Slots 9..12).
  static int slotFuerMarktSticker(int index) => 9 + index.clamp(0, 3);

  /// Feste Slot-Zuordnung (0..14) für Rechen-Duell-Urkunden (Slots 13..14).
  static int slotFuerDuellUrkunde(int index) {
    final geklemmt = index.clamp(0, 3);
    return geklemmt < 2 ? 13 + geklemmt : 13 + (geklemmt % 2);
  }

  /// Der Slot, den die Duell-Urkunde [index] (0-basiert: 0 = Holz … 3 = Gold)
  /// bei der Vergabe wirklich freischaltet, wenn bereits [freigeschaltet]
  /// frei sind – die eine Regel für Vergabe (`ProgressState.belohneDuellRunde`)
  /// und Anzeige im Rundenende (Issue #89 AP1, Entscheidung A: Das Buch bleibt
  /// bei 15 Slots): der feste Slot der Urkunde ([slotFuerDuellUrkunde]), solange
  /// der noch fehlt; sonst der nächste fehlende Slot in aufsteigender
  /// Reihenfolge – genau wie die Vergabe seit jeher umspringt. Ist alles frei
  /// (Buch voll), gibt es keinen neuen Sticker und es bleibt beim festen Slot.
  static int freigeschalteterSlotFuerDuellUrkunde(
    int index,
    Set<int> freigeschaltet,
  ) {
    final fest = slotFuerDuellUrkunde(index);
    if (!freigeschaltet.contains(fest)) return fest;
    for (var slot = 0; slot < anzahlSlots; slot++) {
      if (!freigeschaltet.contains(slot)) return slot;
    }
    return fest;
  }

  /// Berechnet die weltunabhängigen freigeschalteten Slot-Indizes (0..14)
  /// deterministisch aus den Spiel-Fortschritten (Puzzle 0..4, Schatzsuche
  /// 5..8, Mathe-Markt 9..12, Rechen-Duell 13..14).
  ///
  /// Bei mehr als zwei Duell-Urkunden (Urkunden 3 und 4) werden eventuell noch
  /// freie Slots in aufsteigender Reihenfolge freigeschaltet, damit kein
  /// verdienter Sticker aus bestehenden Spielständen verloren geht.
  static List<int> abgeleiteteSlots({
    required int completedPuzzles,
    required int schatzSticker,
    required int marktSticker,
    required int duellUrkunden,
  }) {
    final slots = <int>{};
    final puzzleAnzahl = completedPuzzles.clamp(0, 5);
    for (var i = 0; i < puzzleAnzahl; i++) {
      slots.add(slotFuerPuzzleSticker(i));
    }
    final schatzAnzahl = schatzSticker.clamp(0, 4);
    for (var i = 0; i < schatzAnzahl; i++) {
      slots.add(slotFuerSchatzSticker(i));
    }
    final marktAnzahl = marktSticker.clamp(0, 4);
    for (var i = 0; i < marktAnzahl; i++) {
      slots.add(slotFuerMarktSticker(i));
    }
    final urkundenAnzahl = duellUrkunden.clamp(0, 4);
    var ueberhang = 0;
    for (var i = 0; i < urkundenAnzahl; i++) {
      if (i < 2) {
        slots.add(13 + i);
      } else {
        ueberhang++;
      }
    }
    for (var slot = 0; slot < anzahlSlots && ueberhang > 0; slot++) {
      if (slots.add(slot)) {
        ueberhang--;
      }
    }
    final sortiert = slots.toList()..sort();
    return List<int>.unmodifiable(sortiert);
  }

  /// Bildet einen früheren Motiv-Schlüssel (z. B. `motive_01`..`motive_15`,
  /// `sticker_01`..`sticker_05`, alte Einheitsmotive `stern`/`herz`/`blume`/
  /// `krone`/`ballon` oder einen Welt-Motivschlüssel) auf seinen Slot-Index
  /// 0..14 ab; `null`, wenn der Schlüssel unbekannt ist.
  static int? migriereMotivSchluesselZuSlot(String schluessel) {
    final norm = schluessel.trim().toLowerCase();
    if (norm.isEmpty) return null;

    // 1. Direkte Zuordnung alter Einheitsmotive (`motive_01`..`motive_15`).
    final motivTreffer = RegExp(r'^motive_(\d{1,2})$').firstMatch(norm);
    if (motivTreffer != null) {
      final nr = int.tryParse(motivTreffer.group(1)!);
      if (nr != null && nr >= 1 && nr <= anzahlSlots) return nr - 1;
    }

    // 2. Alte Prototyp-Sticker (`sticker_01`..`sticker_05`).
    final stickerTreffer = RegExp(r'^sticker_(\d{1,2})$').firstMatch(norm);
    if (stickerTreffer != null) {
      final nr = int.tryParse(stickerTreffer.group(1)!);
      if (nr != null && nr >= 1 && nr <= anzahlSlots) return nr - 1;
    }

    // 3. Alte Puzzle-Einheitsliste nach Position (0..4).
    const alteEinheitsNamen = <String>[
      'stern',
      'herz',
      'blume',
      'krone',
      'ballon',
    ];
    final einheitsIndex = alteEinheitsNamen.indexOf(norm);
    if (einheitsIndex >= 0) return einheitsIndex;

    // 4. Schlüssel aus einer der beiden Welten.
    for (var i = 0; i < prinzessinnenMotive.length; i++) {
      if (prinzessinnenMotive[i].schluessel == norm ||
          fahrzeugeMotive[i].schluessel == norm) {
        return i;
      }
    }
    return null;
  }
}
