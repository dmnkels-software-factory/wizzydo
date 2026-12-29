import 'sticker_welt.dart';

/// Einzelnes Sticker-Motiv in einer Sammelwelt (Issue #38, Entwurf Abschnitt 2).
class StickerMotiv {
  const StickerMotiv({
    required this.schluessel,
    required this.assetPfad,
    required this.name,
  });

  /// Eindeutiger Schlüssel des Motivs (z. B. `prinzessin`, `polizei`).
  final String schluessel;

  /// Asset-Pfad unter `assets/ui/` (z. B. `assets/ui/sticker_prinzessin.png`).
  final String assetPfad;

  /// Anzeigename des Motivs für Kinder („Glasschuh“, „Feuerwehrauto“) – je
  /// Welt seinem [schluessel] zugeordnet ([StickerKatalog.prinzessinnenNamen]
  /// bzw. [StickerKatalog.fahrzeugeNamen], Issue #4). Das Rundenende zeigt
  /// ihn neben der Grafik, damit Name, Vorlesetext und Bild dasselbe Motiv
  /// bezeichnen.
  final String name;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StickerMotiv &&
          other.schluessel == schluessel &&
          other.assetPfad == assetPfad &&
          other.name == name;

  @override
  int get hashCode => Object.hash(schluessel, assetPfad, name);

  @override
  String toString() => 'StickerMotiv($schluessel, $name, $assetPfad)';
}

/// Schlüssel und Grafik eines Sticker-Slots – die Rohliste einer Welt, aus
/// der [StickerKatalog] die Motive mit ihren Namen baut.
typedef _Slot = ({String schluessel, String assetPfad});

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

  /// Anzeigenamen der 15 Prinzessinnen-Motive, je [StickerMotiv.schluessel]
  /// (Issue #4) – die Paarung läuft über den Schlüssel, nicht über die
  /// Position in der Namensliste.
  static const Map<String, String> prinzessinnenNamen = <String, String>{
    'prinzessin': 'Prinzessin',
    'kutsche': 'Kutsche',
    'schuh': 'Glasschuh',
    'spiegel': 'Zauberspiegel',
    'fee': 'Fee',
    'frosch': 'Froschkönig',
    'diadem': 'Diadem',
    'schmuckkasten': 'Schmuckkästchen',
    'schwan': 'Schwan',
    'teeparty': 'Teeparty',
    'einhorn': 'Einhorn',
    'krone': 'Krone',
    'schloss': 'Schloss',
    'zauberstab': 'Zauberstab',
    'herz': 'Herz',
  };

  /// Anzeigenamen der 15 Fahrzeug-Motive, je [StickerMotiv.schluessel]
  /// (Issue #4).
  static const Map<String, String> fahrzeugeNamen = <String, String>{
    'polizei': 'Polizeiauto',
    'krankenwagen': 'Krankenwagen',
    'traktor': 'Traktor',
    'muellauto': 'Müllauto',
    'flugzeug': 'Flugzeug',
    'hubschrauber': 'Hubschrauber',
    'schiff': 'Schiff',
    'motorrad': 'Motorrad',
    'kran': 'Kran',
    'lastwagen': 'Lastwagen',
    'bagger': 'Bagger',
    'feuerwehr': 'Feuerwehrauto',
    'rennauto': 'Rennauto',
    'zug': 'Zug',
    'rakete': 'Rakete',
  };

  /// Schlüssel und Grafik der 15 Prinzessinnen-Slots in Slot-Reihenfolge
  /// (0–14).
  static const List<_Slot> _prinzessinnenSlots = <_Slot>[
    (schluessel: 'prinzessin', assetPfad: 'assets/ui/sticker_prinzessin.png'),
    (schluessel: 'kutsche', assetPfad: 'assets/ui/sticker_kutsche.png'),
    (schluessel: 'schuh', assetPfad: 'assets/ui/sticker_schuh.png'),
    (schluessel: 'spiegel', assetPfad: 'assets/ui/sticker_spiegel.png'),
    (schluessel: 'fee', assetPfad: 'assets/ui/sticker_fee.png'),
    (schluessel: 'frosch', assetPfad: 'assets/ui/sticker_frosch.png'),
    (schluessel: 'diadem', assetPfad: 'assets/ui/sticker_diadem.png'),
    (
      schluessel: 'schmuckkasten',
      assetPfad: 'assets/ui/sticker_schmuckkasten.png',
    ),
    (schluessel: 'schwan', assetPfad: 'assets/ui/sticker_schwan.png'),
    (schluessel: 'teeparty', assetPfad: 'assets/ui/sticker_teeparty.png'),
    (schluessel: 'einhorn', assetPfad: 'assets/ui/sticker_einhorn.png'),
    (schluessel: 'krone', assetPfad: 'assets/ui/sticker_krone.png'),
    (schluessel: 'schloss', assetPfad: 'assets/ui/sticker_schloss.png'),
    (schluessel: 'zauberstab', assetPfad: 'assets/ui/sticker_zauberstab.png'),
    (schluessel: 'herz', assetPfad: 'assets/ui/sticker_herz.png'),
  ];

  /// Schlüssel und Grafik der 15 Fahrzeug-Slots in Slot-Reihenfolge (0–14).
  static const List<_Slot> _fahrzeugeSlots = <_Slot>[
    (schluessel: 'polizei', assetPfad: 'assets/ui/sticker_polizei.png'),
    (
      schluessel: 'krankenwagen',
      assetPfad: 'assets/ui/sticker_krankenwagen.png',
    ),
    (schluessel: 'traktor', assetPfad: 'assets/ui/sticker_traktor.png'),
    (schluessel: 'muellauto', assetPfad: 'assets/ui/sticker_muellauto.png'),
    (schluessel: 'flugzeug', assetPfad: 'assets/ui/sticker_flugzeug.png'),
    (
      schluessel: 'hubschrauber',
      assetPfad: 'assets/ui/sticker_hubschrauber.png',
    ),
    (schluessel: 'schiff', assetPfad: 'assets/ui/sticker_schiff.png'),
    (schluessel: 'motorrad', assetPfad: 'assets/ui/sticker_motorrad.png'),
    (schluessel: 'kran', assetPfad: 'assets/ui/sticker_kran.png'),
    (schluessel: 'lastwagen', assetPfad: 'assets/ui/sticker_lastwagen.png'),
    (schluessel: 'bagger', assetPfad: 'assets/ui/sticker_bagger.png'),
    (schluessel: 'feuerwehr', assetPfad: 'assets/ui/sticker_feuerwehr.png'),
    (schluessel: 'rennauto', assetPfad: 'assets/ui/sticker_rennauto.png'),
    (schluessel: 'zug', assetPfad: 'assets/ui/sticker_zug.png'),
    (schluessel: 'rakete', assetPfad: 'assets/ui/sticker_rakete.png'),
  ];

  /// Die 15 Motive der Prinzessinnen-Welt in Slot-Reihenfolge (0–14):
  /// Schlüssel und Grafik aus [_prinzessinnenSlots], der Name je Schlüssel
  /// aus [prinzessinnenNamen].
  static final List<StickerMotiv> prinzessinnenMotive = _benannt(
    _prinzessinnenSlots,
    prinzessinnenNamen,
  );

  /// Die 15 Motive der Fahrzeug-Welt in Slot-Reihenfolge (0–14): Schlüssel
  /// und Grafik aus [_fahrzeugeSlots], der Name je Schlüssel aus
  /// [fahrzeugeNamen].
  static final List<StickerMotiv> fahrzeugeMotive = _benannt(
    _fahrzeugeSlots,
    fahrzeugeNamen,
  );

  /// Baut die Motive einer Welt: Schlüssel und Grafik aus [slots], der Name
  /// aus [namen] je Schlüssel. Fehlt ein Name, steht der Schlüssel da – die
  /// Abnahme (Issue #4, K2) verlangt alle 15 Paare, sodass es im App-Lauf
  /// nicht dazu kommt; stürzen soll die App darüber nie.
  static List<StickerMotiv> _benannt(
    List<_Slot> slots,
    Map<String, String> namen,
  ) => List<StickerMotiv>.unmodifiable(<StickerMotiv>[
    for (final slot in slots)
      StickerMotiv(
        schluessel: slot.schluessel,
        assetPfad: slot.assetPfad,
        name: namen[slot.schluessel] ?? slot.schluessel,
      ),
  ]);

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
  static String wahlBildFuer(StickerWelt welt) =>
      motiveFuer(welt).first.assetPfad;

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
