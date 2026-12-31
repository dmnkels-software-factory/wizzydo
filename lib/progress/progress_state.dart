import 'dart:math' as math;

import '../games/duell/liga.dart';
import '../mathe/lernstand.dart';
import '../welten/sticker_katalog.dart';

/// Reine Fortschritts- und Belohnungslogik (AP2).
///
/// Die Klasse ist bewusst frei von Flutter-Imports (Anforderung 13:
/// UI-unabhängiger Dart-Code) und damit ohne Widget-Umgebung testbar.
///
/// Kreislauf laut Spezifikation (Anforderungen 5–6): Jedes gelöste Puzzle
/// schaltet genau 1 Sticker-Teil frei, [partsPerSticker] Teile ergeben einen
/// vollständigen Sticker, danach wird der nächste Sticker aktuell. Nach
/// [totalPuzzles] gelösten Puzzles ist das Buch voll – danach wird nichts
/// mehr vergeben.
///
/// N10: Drei weitere, app-weite Fortschrittsarten für die Mathe-Spiele – der
/// gemeinsame [lernstand] (Klasse 1–4, Entscheidung A), [xp] über alle
/// Spiele und die [schatzSticker] der Schatzsuche (1 je Runde).
///
/// N11: Der Mathe-Markt zahlt mit Münzen aus dem Belohnungsbestand
/// ([muenzen]) und schaltet [marktSticker] frei (1 Waren-Motiv je Runde).
///
/// N12: Das Blitz-Rechen-Duell trägt seine Liga-Progression hierher: Siege
/// in der aktuellen Liga ([duellSiege]), die aktuelle [duellLiga] und die
/// freigeschalteten Urkunden ([duellUrkunden], 1 je Aufstieg).
///
/// Invariante aller Übergänge: Ein Übergang ändert nur die Felder, die zu
/// seinem Spiel gehören, und übernimmt alle übrigen aus dem bisherigen
/// Zustand – erzeugt wird der neue Zustand deshalb ausschließlich über
/// [copyWith], nie über einen direkten Konstruktoraufruf (der nicht genannte
/// Felder auf die Startwerte zurücksetzte und so z. B. nach einem gelösten
/// Puzzle XP, Münzen, Liga und Klasse löschte). Einzige Ausnahme ist [reset],
/// der bewusst alles leert. Das eingebettete [Lernstand] folgt derselben Regel
/// (`Lernstand.copyWith` für jeden seiner Übergänge).
class ProgressState {
  /// Startzustand: leeres Stickerbuch, Klasse 1, keine XP, gefüllter
  /// Münz-Beutel für den Mathe-Markt.
  const ProgressState({
    this.solvedPuzzles = 0,
    this.xp = 0,
    this.schatzSticker = 0,
    this.marktSticker = 0,
    this.muenzen = startMuenzen,
    this.duellSiege = 0,
    this.duellLiga = 0,
    this.duellUrkunden = 0,
    this.lernstand = const Lernstand(),
    this.weltStickerSlots,
  }) : assert(solvedPuzzles >= 0, 'solvedPuzzles darf nicht negativ sein.'),
       assert(xp >= 0, 'xp darf nicht negativ sein.'),
       assert(
         schatzSticker >= 0 && schatzSticker <= schatzStickerCount,
         'schatzSticker ist auf $schatzStickerCount geklemmt.',
       ),
       assert(
         marktSticker >= 0 && marktSticker <= marktStickerCount,
         'marktSticker ist auf $marktStickerCount geklemmt.',
       ),
       assert(muenzen >= 0, 'muenzen darf nicht negativ sein.'),
       assert(
         duellSiege >= 0 && duellSiege <= DuellLiga.siegeBisAufstieg,
         'duellSiege ist auf ${DuellLiga.siegeBisAufstieg} geklemmt.',
       ),
       assert(
         duellLiga >= 0 && duellLiga <= DuellLiga.anzahl - 1,
         'duellLiga ist ein Liga-Index 0..${DuellLiga.anzahl - 1}.',
       ),
       assert(
         duellUrkunden >= 0 && duellUrkunden <= duellUrkundenCount,
         'duellUrkunden ist auf $duellUrkundenCount geklemmt.',
       ),
       assert(
         solvedPuzzles <= totalPuzzles,
         'solvedPuzzles ist auf $totalPuzzles geklemmt.',
       );

  /// Benannter leerer Startzustand für interne Fabriken.
  const ProgressState.leer() : this();

  /// Erzeugt einen Stand mit explizit freigeschalteten weltunabhängigen
  /// Sticker-Slots (0..14, Issue #38 AP2), normalisiert (sortiert, eindeutig).
  factory ProgressState.mitFreigeschaltetenSlots(
    Iterable<int> slots, {
    int solvedPuzzles = 0,
    int xp = 0,
    int schatzSticker = 0,
    int marktSticker = 0,
    int muenzen = startMuenzen,
    int duellSiege = 0,
    int duellLiga = 0,
    int duellUrkunden = 0,
    Lernstand lernstand = const Lernstand(),
  }) => const ProgressState.leer().copyWith(
    solvedPuzzles: solvedPuzzles,
    xp: xp,
    schatzSticker: schatzSticker,
    marktSticker: marktSticker,
    muenzen: muenzen,
    duellSiege: duellSiege,
    duellLiga: duellLiga,
    duellUrkunden: duellUrkunden,
    lernstand: lernstand,
    weltStickerSlots: _normalisiereSlots(slots),
  );

  /// Teile pro Sticker (Anforderung 5).
  static const int partsPerSticker = 3;

  /// Anzahl der Sticker-Slots im Buch (Anforderung 6).
  static const int stickerCount = 5;

  /// Gesamtzahl der Puzzles bis zum vollen Buch: 5 Sticker × 3 Teile.
  static const int totalPuzzles = stickerCount * partsPerSticker;

  /// Anzahl der Schatz-Sticker-Motive der Schatzsuche (N10).
  static const int schatzStickerCount = 4;

  /// Anzahl der Markt-Sticker-Motive (Waren) des Mathe-Markts (N11).
  static const int marktStickerCount = 4;

  /// Start-Bestand des Münz-Beutels (N11): Spielgeld des Belohnungssystems,
  /// mit dem im Mathe-Markt eingekauft wird.
  static const int startMuenzen = 20;

  /// Anzahl der Urkunden-Sticker des Blitz-Rechen-Duells (N12-3: 1 je
  /// Aufstieg, Holz/Bronze/Silber/Gold).
  static const int duellUrkundenCount = 4;

  /// Bisher gelöste Puzzles: 0..[totalPuzzles].
  final int solvedPuzzles;

  /// Gesammelte XP über alle Spiele (N10-4) – der Stern-Zähler oben; seit
  /// Issue 5 auch 1 je gelöstem Puzzle ([registerSolvedPuzzle]).
  final int xp;

  /// Freigeschaltete Schatz-Sticker: 0..[schatzStickerCount] (N10-4, ein
  /// Motiv je abgeschlossener Runde).
  final int schatzSticker;

  /// Freigeschaltete Markt-Sticker: 0..[marktStickerCount] (N11-4, ein
  /// Waren-Motiv je abgeschlossener Runde).
  final int marktSticker;

  /// Münz-Bestand des Belohnungssystems (N11-1): Der Mathe-Markt bezahlt aus
  /// diesem Beutel; jede Runde zahlt einen Bonus ein, sodass der Bestand im
  /// Schnitt steigt (Entwurf, Risiko „Münz-Ökonomie“) und nie leergeht.
  final int muenzen;

  /// Siege in der aktuellen Liga des Blitz-Rechen-Duells (N12-3):
  /// 0..[DuellLiga.siegeBisAufstieg]; nach dem Aufstieg wird von vorn
  /// gezählt.
  final int duellSiege;

  /// Aktuelle Liga des Blitz-Rechen-Duells als 0-basierter Index
  /// (0 = Holz … 3 = Gold, N12-3).
  final int duellLiga;

  /// Freigeschaltete Urkunden des Blitz-Rechen-Duells: 0..4, eine je
  /// geschaffter Liga (N12-3).
  final int duellUrkunden;

  /// Liga des Blitz-Rechen-Duells als Aufzählung (N12-3).
  DuellLiga get duellLigaWert => DuellLiga.fuerIndex(duellLiga);

  /// Gemeinsamer Lernstand der Mathe-Spiele (Klasse 1–4, Entscheidung A).
  final Lernstand lernstand;

  /// Explizite weltunabhängige Sticker-Slots (0..14, Issue #38 AP2).
  ///
  /// Bei `null` werden die freigeschalteten Slots deterministisch aus den
  /// Spiel-Fortschritten ([completedStickers], [schatzSticker], [marktSticker],
  /// [duellUrkunden]) abgeleitet.
  final List<int>? weltStickerSlots;

  /// Anzahl der weltunabhängigen Sticker-Slots im Stickerbuch (Issue #38).
  static const int weltStickerAnzahl = StickerKatalog.anzahlSlots;

  /// Aktuelle Stufe der Schwierigkeitsgeraden: 0 = Einstiegsstufe für
  /// Vorschulkinder („Zählen und Plus bis 10“, AP5), sonst Klassenstufe
  /// 1..4.
  int get klasse => lernstand.klasse;

  /// Weltunabhängig freigeschaltete Sticker-Slots (0..14) in aufsteigender
  /// Reihenfolge (Issue #38, Spezifikation Anforderung 5).
  Set<int> get freigeschalteteSlots {
    final explizit = weltStickerSlots;
    if (explizit != null) {
      return Set<int>.unmodifiable(_normalisiereSlots(explizit));
    }
    return Set<int>.unmodifiable(
      StickerKatalog.abgeleiteteSlots(
        completedPuzzles: completedStickers,
        schatzSticker: schatzSticker,
        marktSticker: marktSticker,
        duellUrkunden: duellUrkunden,
      ),
    );
  }

  /// Anzahl der aktuell freigeschalteten weltunabhängigen Sticker-Slots (0..15).
  int get anzahlFreigeschalteteSlots => freigeschalteteSlots.length;

  /// Ob der weltunabhängige Slot [slotIndex] (0..14) freigeschaltet ist.
  bool istSlotFreigeschaltet(int slotIndex) =>
      freigeschalteteSlots.contains(slotIndex);

  /// Ob alle 15 weltunabhängigen Sticker-Slots gesammelt sind (Issue #38 K9).
  bool get weltBuchVoll => anzahlFreigeschalteteSlots >= weltStickerAnzahl;

  /// Buch voll (Anforderung 6): alle [stickerCount] Sticker komplett.
  bool get bookComplete => solvedPuzzles >= totalPuzzles;

  /// 0-basierter Index des Stickers, der gerade gesammelt wird (max. 4).
  /// Bei vollem Buch bleibt er auf dem letzten Sticker stehen.
  int get currentStickerIndex {
    final uncapped = solvedPuzzles ~/ partsPerSticker;
    return uncapped > stickerCount - 1 ? stickerCount - 1 : uncapped;
  }

  /// Teile des aktuellen Stickers: 0..[partsPerSticker].
  /// Bei vollem Buch genau [partsPerSticker].
  int get partsOfCurrent =>
      bookComplete ? partsPerSticker : solvedPuzzles % partsPerSticker;

  /// Anzahl bereits vollständiger Sticker: 0..[stickerCount].
  int get completedStickers {
    final uncapped = solvedPuzzles ~/ partsPerSticker;
    return uncapped > stickerCount ? stickerCount : uncapped;
  }

  /// Aufgedeckte Teile (0..3) des Stickers an Position [stickerIndex]
  /// (0-basiert). Grundlage für die drei Slot-Zustände des Stickerbuchs
  /// (Anforderung 7): 3 = vollständig, 1–2 = aktueller Sticker mit
  /// Teil-Fortschritt, 0 = unbegonnen.
  int partsOfSticker(int stickerIndex) {
    assert(
      stickerIndex >= 0 && stickerIndex < stickerCount,
      'stickerIndex muss zwischen 0 und ${stickerCount - 1} liegen.',
    );
    if (stickerIndex < completedStickers) return partsPerSticker;
    if (stickerIndex == currentStickerIndex) return partsOfCurrent;
    return 0;
  }

  /// Registriert ein gelöstes Puzzle (Anforderung 5) und schaltet genau 1
  /// Teil des aktuellen Stickers frei. Bei vollem Buch (Anforderung 6) wird
  /// nichts mehr vergeben – der Zustand bleibt unverändert.
  ///
  /// Geändert werden nur [solvedPuzzles] (und damit der daraus abgeleitete
  /// Sticker-Fortschritt) und [xp]: Jedes gelöste Puzzle gibt genau 1 Stern
  /// (`xp + 1`), wie es die Belohnung „+1“ mit Stern verspricht – `xp` ist
  /// der Stern-Zähler oben (Issue 5). Münzen, Liga, Urkunden, Schatz- und
  /// Markt-Sticker sowie der Lernstand bleiben unverändert.
  ProgressState registerSolvedPuzzle() {
    if (bookComplete) return this;
    final neu = solvedPuzzles + 1;
    List<int>? neueSlots = weltStickerSlots;
    if (neueSlots != null && neu % partsPerSticker == 0) {
      final wunschSlot = StickerKatalog.slotFuerPuzzleSticker(
        (neu ~/ partsPerSticker) - 1,
      );
      neueSlots = _erweitereSlots(neueSlots, wunschSlot);
    }
    return copyWith(
      solvedPuzzles: neu,
      xp: xp + 1,
      weltStickerSlots: neueSlots,
    );
  }

  /// Meldet eine Mathe-Antwort an den gemeinsamen Lernstand (N10-3,
  /// Entscheidung A): Steigt die Klasse bei stabilen Erfolgen, gilt der neue
  /// Stand app-weit für alle drei Mathe-Spiele. Seit AP5 (Issue 37) sinkt der
  /// Stand nach drei Fehlern in Folge im selben [spiel] um eine Stufe; ein
  /// Wechsel des Spiels setzt den Fehlerzähler zurück.
  ProgressState erfasseMatheAntwort(bool richtig, {MatheSpiel? spiel}) =>
      copyWith(lernstand: lernstand.erfasse(richtig, spiel: spiel));

  /// Eltern-Bereich (AP5b, Anforderung 10 des Issue 37): Stellt den Lernstand
  /// für den gewählten Rechen-Start ein – „Vorschule“ beginnt in der
  /// Einstiegsstufe („Zählen und Plus bis 10“), „Grundschule“ in der
  /// bisherigen Startstufe Klasse 1. Geändert wird nur [lernstand]
  /// (`Lernstand.fuerRechenStart`); Stickerbuch, Ligen, Urkunden, XP und
  /// Münzen bleiben unverändert.
  ProgressState waehleRechenStart(RechenStart start) =>
      copyWith(lernstand: lernstand.fuerRechenStart(start));

  /// Eltern-Bereich (Issue #8 AP2): Eltern wählen die Stufe 1 bis 4 direkt –
  /// neben [waehleRechenStart] der zweite Übergang, den nicht eine Antwort
  /// des Kindes auslöst. Stufe n ist Klasse n: [lernstand] steht danach in
  /// dieser Klasse, das Antwortfenster ist leer (das Kind beginnt mit einem
  /// sauberen Blatt – nichts vom alten Stand zählt zum nächsten Auf- oder
  /// Abstieg) und [Lernstand.fehlerInFolge] steht auf 0. Alles andere –
  /// Stickerbuch, Ligen, Urkunden, XP, Münzen – bleibt unverändert; der
  /// Zustand des zugehörigen Spiels ([Lernstand.letztesSpiel]) bleibt, wie er
  /// ist. Stufen außerhalb 1..[Lernstand.maxKlasse] sind ein Fehler
  /// ([RangeError]).
  ProgressState waehleStufe(int stufe) {
    RangeError.checkValueInInterval(
      stufe,
      Lernstand.startStufe,
      Lernstand.maxKlasse,
      'stufe',
    );
    return copyWith(
      lernstand: lernstand.copyWith(
        klasse: stufe,
        fenster: const <bool>[],
        fehlerInFolge: 0,
      ),
    );
  }

  /// Schreibt eine abgeschlossene Schatzsuche-Runde ein (N10-4): XP dazu,
  /// 1 Schatz-Sticker-Motiv frei (max. [schatzStickerCount]). Die Sterne
  /// fließen in die Rundenanzeige, nicht in den Zustand.
  ProgressState belohneSchatzRunde({required int xp}) {
    final naechster = schatzSticker + 1 > schatzStickerCount
        ? schatzStickerCount
        : schatzSticker + 1;
    List<int>? neueSlots = weltStickerSlots;
    if (neueSlots != null && naechster > schatzSticker) {
      final wunschSlot = StickerKatalog.slotFuerSchatzSticker(
        schatzSticker.clamp(0, schatzStickerCount - 1),
      );
      neueSlots = _erweitereSlots(neueSlots, wunschSlot);
    }
    return copyWith(
      xp: this.xp + xp,
      schatzSticker: naechster,
      weltStickerSlots: neueSlots,
    );
  }

  /// Schreibt eine abgeschlossene Mathe-Markt-Runde ein (N11-4): XP dazu
  /// (1 je Kundenauftrag), Münz-Bonus in den Beutel und 1 Markt-Sticker-
  /// Motiv frei (max. [marktStickerCount]).
  ProgressState belohneMarktRunde({required int xp, required int muenzen}) {
    final naechster = marktSticker + 1 > marktStickerCount
        ? marktStickerCount
        : marktSticker + 1;
    List<int>? neueSlots = weltStickerSlots;
    if (neueSlots != null && naechster > marktSticker) {
      final wunschSlot = StickerKatalog.slotFuerMarktSticker(
        marktSticker.clamp(0, marktStickerCount - 1),
      );
      neueSlots = _erweitereSlots(neueSlots, wunschSlot);
    }
    return copyWith(
      xp: this.xp + xp,
      muenzen: this.muenzen + muenzen,
      marktSticker: naechster,
      weltStickerSlots: neueSlots,
    );
  }

  /// Schreibt ein abgeschlossenes Duell ein (N12-3): Bei einem Sieg gibt es
  /// 3 XP (Entwurf: „Duell 3 je Sieg“) und den Sieg für die Liga-Progression
  /// – nach [DuellLiga.siegeBisAufstieg] Siegen steigt die Liga und die
  /// Urkunde der geschafften Liga wird frei (max. [duellUrkundenCount]; in
  /// Gold bleibt die Liga, die Gold-Urkunde gibt es einmal). Eine Niederlage
  /// gegen den freundlichen Drachen ändert nichts (keine Bestrafung).
  ///
  /// Der Welt-Slot der Urkunde folgt der Katalogregel
  /// [StickerKatalog.freigeschalteterSlotFuerDuellUrkunde] (Issue #89 AP1):
  /// fester Slot, sonst der nächste fehlende – dieselbe Regel, nach der das
  /// Rundenende den Sticker anzeigt.
  ProgressState belohneDuellRunde({required bool sieg}) {
    if (!sieg) return this;
    var siege = duellSiege + 1;
    var liga = duellLiga;
    var urkunden = duellUrkunden;
    List<int>? neueSlots = weltStickerSlots;
    if (siege >= DuellLiga.siegeBisAufstieg) {
      siege = 0;
      liga = math.min(DuellLiga.anzahl - 1, liga + 1);
      if (neueSlots != null && urkunden < duellUrkundenCount) {
        final wunschSlot = StickerKatalog.freigeschalteterSlotFuerDuellUrkunde(
          duellUrkunden.clamp(0, duellUrkundenCount - 1),
          _normalisiereSlots(neueSlots).toSet(),
        );
        neueSlots = _erweitereSlots(neueSlots, wunschSlot);
      }
      urkunden = math.min(duellUrkundenCount, urkunden + 1);
    }
    return copyWith(
      xp: xp + duellXpFuerSieg,
      duellSiege: siege,
      duellLiga: liga,
      duellUrkunden: urkunden,
      weltStickerSlots: neueSlots,
    );
  }

  /// Schaltet den weltunabhängigen Slot [slotIndex] (0..14) explizit frei
  /// (Issue #38 AP2). Ist der Slot bereits frei, bleibt der Zustand unverändert.
  ProgressState schalteWeltSlotFrei(int slotIndex) {
    RangeError.checkValueInInterval(
      slotIndex,
      0,
      weltStickerAnzahl - 1,
      'slotIndex',
    );
    final aktuell = freigeschalteteSlots;
    if (aktuell.contains(slotIndex)) return this;
    return copyWith(
      weltStickerSlots: _normalisiereSlots(<int>[...aktuell, slotIndex]),
    );
  }

  /// XP je Duell-Sieg (N12, Entwurf Abschnitt 3: „Duell 3 je Sieg“).
  static const int duellXpFuerSieg = 3;

  /// Leert das Stickerbuch (Neustart-Verhalten des Prototyps,
  /// Anforderung 11: Fortschritt nur im Speicher) – seit N10 auch Lernstand,
  /// XP und Schatz-Sticker, seit N11 Markt-Sticker und Münz-Beutel, seit N12
  /// Liga, Siege und Urkunden des Duells.
  ProgressState reset() => const ProgressState();

  /// Kopie mit den genannten Änderungen; nicht genannte Felder werden aus
  /// diesem Zustand übernommen. Jeder Übergang erzeugt den neuen Zustand
  /// ausschließlich hierüber und nennt nur die Felder, die er wirklich
  /// ändert – so bleibt der übrige Fortschritt (auch künftige Felder) erhalten.
  ProgressState copyWith({
    int? solvedPuzzles,
    int? xp,
    int? schatzSticker,
    int? marktSticker,
    int? muenzen,
    int? duellSiege,
    int? duellLiga,
    int? duellUrkunden,
    Lernstand? lernstand,
    List<int>? weltStickerSlots,
  }) => ProgressState(
    solvedPuzzles: solvedPuzzles ?? this.solvedPuzzles,
    xp: xp ?? this.xp,
    schatzSticker: schatzSticker ?? this.schatzSticker,
    marktSticker: marktSticker ?? this.marktSticker,
    muenzen: muenzen ?? this.muenzen,
    duellSiege: duellSiege ?? this.duellSiege,
    duellLiga: duellLiga ?? this.duellLiga,
    duellUrkunden: duellUrkunden ?? this.duellUrkunden,
    lernstand: lernstand ?? this.lernstand,
    weltStickerSlots: weltStickerSlots ?? this.weltStickerSlots,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProgressState &&
          other.solvedPuzzles == solvedPuzzles &&
          other.xp == xp &&
          other.schatzSticker == schatzSticker &&
          other.marktSticker == marktSticker &&
          other.muenzen == muenzen &&
          other.duellSiege == duellSiege &&
          other.duellLiga == duellLiga &&
          other.duellUrkunden == duellUrkunden &&
          other.lernstand == lernstand &&
          _gleicheIntListe(other.weltStickerSlots, weltStickerSlots);

  @override
  int get hashCode => Object.hash(
    solvedPuzzles,
    xp,
    schatzSticker,
    marktSticker,
    muenzen,
    duellSiege,
    duellLiga,
    duellUrkunden,
    lernstand,
    weltStickerSlots == null ? null : Object.hashAll(weltStickerSlots!),
  );

  static List<int> _normalisiereSlots(Iterable<int> roh) {
    final menge = <int>{};
    for (final slot in roh) {
      if (slot >= 0 && slot < weltStickerAnzahl) {
        menge.add(slot);
      }
    }
    final sortiert = menge.toList()..sort();
    return List<int>.unmodifiable(sortiert);
  }

  static List<int> _erweitereSlots(List<int> bisher, int wunschSlot) {
    final menge = <int>{..._normalisiereSlots(bisher)};
    if (!menge.add(wunschSlot)) {
      for (var i = 0; i < weltStickerAnzahl; i++) {
        if (menge.add(i)) break;
      }
    }
    final sortiert = menge.toList()..sort();
    return List<int>.unmodifiable(sortiert);
  }

  static bool _gleicheIntListe(List<int>? a, List<int>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  String toString() =>
      'ProgressState(solvedPuzzles: $solvedPuzzles, sticker: '
      '${currentStickerIndex + 1}, parts: $partsOfCurrent/$partsPerSticker, '
      'xp: $xp, schatzSticker: $schatzSticker, marktSticker: $marktSticker, '
      'muenzen: $muenzen, duell: ${duellLigaWert.anzeigeName}, '
      '$duellSiege Siege, $duellUrkunden Urkunden, klasse: $klasse)';
}
