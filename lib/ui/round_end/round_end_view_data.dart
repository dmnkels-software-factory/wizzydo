import 'package:flutter/foundation.dart';

import '../../games/duell/duell_sticker.dart';
import '../../games/duell/liga.dart';
import '../../games/duell/runde.dart' as duell;
import '../../games/markt/markt_sticker.dart';
import '../../games/markt/runde.dart' as markt;
import '../../games/schatzsuche/runde.dart' as schatz;
import '../../games/schatzsuche/schatz_sticker.dart';
import '../../vorlesen/vorlese_texte.dart';
import '../../welten/sticker_katalog.dart' as welten;
import '../../welten/sticker_welt.dart';
import '../sticker/sticker_katalog.dart';

/// Texte des gemeinsamen Rundenendes (Entwurf 09_rundenende).
class RundenEndeTexte {
  RundenEndeTexte._();

  /// Titel der Schatzsuche und des Mathe-Markts.
  static const String rundeGeschafft = 'Runde geschafft!';

  /// Titel des Rechen-Duells nach Sieg und Niederlage (N12).
  static const String duellGewonnen = 'Duell gewonnen!';
  static const String duellKnapp = 'Knapp!';

  static const String neuerSticker = 'Neuer Sticker';
  static const String nochmal = 'Nochmal';
  static const String fertig = 'Fertig';

  /// Sieger-Zeile des Duells: „5 : 2 gegen den Drachen“.
  static String duellSiegerZeile(int kindSterne, int dracheSterne) =>
      '$kindSterne : $dracheSterne gegen den Drachen';

  /// Niederlagen-Zeile des Duells – freundlich, ohne jede Strafe.
  static const String duellNiederlageZeile =
      'Der Drache war diesmal schneller – beim nächsten Duell klappt es!';

  static String punkte(int punkte) => '$punkte Punkte';
  static String besteSerie(int serie) => 'Beste Serie $serie';
  static String level(int level) => 'Level $level';
  static String aufstieg(String ligaName) => 'Aufstieg zur $ligaName!';
  static String neueUrkunde(String name) => 'Neue Urkunde: $name';
}

/// Art des Stickers im Rundenende – die drei Sammel-Reiter des Stickerbuchs.
/// Das Rundenende zeigt dasselbe Bild wie der Reiter (Schatz-Sticker, Markt-
/// Sticker, Urkunde des Duells).
enum RundenEndeStickerArt { schatz, markt, urkunde }

/// Der neue Sticker des Rundenendes: Katalog-Art, Index (0-basiert) und Name.
class RundenEndeSticker {
  const RundenEndeSticker({
    required this.art,
    required this.index,
    required this.name,
    this.slot,
  });

  final RundenEndeStickerArt art;
  final int index;
  final String name;

  /// Welt-Slot (0..14), den dieser Sticker in der gewählten Sammelwelt
  /// freigeschaltet hat – die Duell-Urkunden bringen ihn mit (Issue #89 AP1:
  /// bei Silber und Gold der nächste fehlende Slot statt der festen Motive
  /// 13/14); `null` = feste Zuordnung über [art] und [index] wie bisher.
  final int? slot;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RundenEndeSticker &&
          other.art == art &&
          other.index == index &&
          other.name == name &&
          other.slot == slot;

  @override
  int get hashCode => Object.hash(art, index, name, slot);

  @override
  String toString() =>
      'RundenEndeSticker($art, $index: $name${slot == null ? '' : ', Slot $slot'})';
}

/// Ein Eintrag der Detail-Zeile (Duell: „90 Punkte“, „Beste Serie 5“,
/// „Level 5“) mit dem Key, unter dem die Abnahme ihn liest.
class RundenEndeDetail {
  const RundenEndeDetail({required this.key, required this.text});

  final Key key;
  final String text;

  @override
  String toString() => 'RundenEndeDetail($text)';
}

/// Aufstieg des Duells nach drei Siegen (N12-3): die neue Liga und die
/// freigeschaltete Urkunde der geschafften Liga.
class RundenEndeAufstieg {
  RundenEndeAufstieg({required this.ligaName, required this.urkunde})
    : assert(urkunde.art == RundenEndeStickerArt.urkunde, 'Urkunde erwartet');

  /// Anzeige-Name der neuen Liga („Bronze-Liga“).
  final String ligaName;

  /// Urkunde der geschafften Liga.
  final RundenEndeSticker urkunde;

  /// „Aufstieg zur Bronze-Liga!“.
  String get text => RundenEndeTexte.aufstieg(ligaName);

  /// „Neue Urkunde: Holz-Urkunde“.
  String get urkundenText => RundenEndeTexte.neueUrkunde(urkunde.name);
}

/// Anzeige-Modell des gemeinsamen Rundenendes (Design, Abschnitt 3): ein
/// reines Modell mit Titel, Sternen, XP, Münzen, Sticker und den Abweichungen
/// des Duells (Zeile, Detail, Aufstieg). Die drei Spiele füllen es über die
/// Fabriken [schatzsuche], [markt] und [duell]; der Screen
/// (`runden_ende_screen.dart`) liest nur. Die Keys der Abnahme leiten sich
/// aus der Spiel-[id] ab (`<id>-rundenende`, `<id>-nochmal`, `<id>-fertig`,
/// `<id>-xp` …) und bleiben damit stabil.
class RundenEndeViewData {
  const RundenEndeViewData({
    required this.id,
    required this.titel,
    this.zeile,
    this.sterne,
    this.xp,
    this.muenzen,
    this.sticker,
    this.details = const <RundenEndeDetail>[],
    this.aufstieg,
  }) : assert(sterne == null || (sterne >= 0 && sterne <= 3), 'sterne 0..3');

  /// Key-Präfix des Spiels (`schatz`, `markt`, `duell`).
  final String id;

  /// Titel der Karte („Runde geschafft!“, „Duell gewonnen!“, „Knapp!“).
  final String titel;

  /// Zeile unter dem Titel (Duell: Spielstand); `null` = keine.
  final String? zeile;

  /// Sterne 1–3 (Schatzsuche, Mathe-Markt); `null` = keine Sternen-Reihe
  /// (Duell – der Spielstand steht in [zeile]).
  final int? sterne;

  /// XP der Runde; `null` oder 0 = kein XP-Badge (Niederlage im Duell).
  final int? xp;

  /// Münz-Bonus der Runde (Mathe-Markt); `null` = kein Münz-Badge.
  final int? muenzen;

  /// Der neue Sticker; `null` = keine Sticker-Karte.
  final RundenEndeSticker? sticker;

  /// Detail-Zeile (Duell: Punkte, beste Serie, Level).
  final List<RundenEndeDetail> details;

  /// Aufstieg mit Urkunde (Duell nach drei Siegen); `null` = keiner.
  final RundenEndeAufstieg? aufstieg;

  /// „+6 XP“; `null` ohne XP.
  String? get xpText => xp == null || xp! <= 0 ? null : '+$xp XP';

  /// „+5“ (Münz-Badge mit Münz-Grafik); `null` ohne Münzen.
  String? get muenzenText =>
      muenzen == null || muenzen! <= 0 ? null : '+$muenzen';

  /// Der Inhalt der Karte als gesprochener Satz (AP2) – nur die Teile, die
  /// dastehen: „Runde geschafft! 3 von 3 Sternen. 6 XP. Neuer Sticker:
  /// Truhe.“ bzw. „Duell gewonnen! 5 zu 2 gegen den Drachen. 3 XP. 90 Punkte.
  /// Beste Serie 5. Level 5.“ Der Spielstand des Duells wird als „5 zu 2“
  /// gesprochen, das „+“ der Badges entfällt.
  String get vorleseText => saetzeVerbinden(<String>[
    titel,
    if (zeile != null) zeile!.replaceAll(' : ', ' zu '),
    if (sterne != null) '$sterne von 3 Sternen',
    if (xp != null && xp! > 0) '$xp XP',
    if (muenzen != null && muenzen! > 0) '$muenzen Münzen',
    for (final detail in details) detail.text,
    if (sticker != null) '${RundenEndeTexte.neuerSticker}: ${sticker!.name}',
    if (aufstieg != null) aufstieg!.text,
    if (aufstieg != null) aufstieg!.urkundenText,
  ]);

  /// Das Rundenende in der gewählten Sticker-Welt [welt] (Issue #4): Name und
  /// Vorlesetext des neuen Stickers kommen aus dem Motiv, dessen Grafik
  /// `StickerKatalog.stickerFuer(art, index, welt)` in dieser Welt liefert –
  /// genau die Grafik, die `SpielStickerBild` zeigt (bei einem Sticker mit
  /// [RundenEndeSticker.slot] die dieses Slots). Name, Vorlesetext und Bild
  /// bezeichnen damit dasselbe Motiv („Froschkönig“ neben dem Frosch, nicht
  /// „Funkel-Juwel“).
  ///
  /// Die Duell-Urkunden des Aufstiegs bleiben, wie sie sind (Issue #89 AP1).
  /// Ohne Welt ([welt] `null`: noch nicht gewählt oder kein Scope) und ohne
  /// Sticker-Karte bleibt alles beim bisherigen Spiel-Katalog-Namen.
  RundenEndeViewData inWelt(StickerWelt? welt) {
    final sticker = this.sticker;
    if (welt == null || sticker == null) return this;
    final motiv = welten.StickerKatalog.motivFuerSlot(
      welt,
      sticker.slot ?? StickerKatalog.slotFuer(sticker.art, sticker.index),
    );
    return RundenEndeViewData(
      id: id,
      titel: titel,
      zeile: zeile,
      sterne: sterne,
      xp: xp,
      muenzen: muenzen,
      sticker: RundenEndeSticker(
        art: sticker.art,
        index: sticker.index,
        name: motiv.name,
        slot: sticker.slot,
      ),
      details: details,
      aufstieg: aufstieg,
    );
  }

  // –– Keys der Abnahme (bestehende Namen, aus der Spiel-id abgeleitet) –

  Key get key => ValueKey<String>('$id-rundenende');
  Key get nochmalKey => ValueKey<String>('$id-nochmal');
  Key get fertigKey => ValueKey<String>('$id-fertig');
  Key get xpKey => ValueKey<String>('$id-xp');
  Key get muenzenKey => ValueKey<String>('$id-muenzen');
  Key get stickerNameKey => ValueKey<String>('$id-sticker-name');
  Key get aufstiegKey => ValueKey<String>('$id-aufstieg');
  Key get urkundeKey => ValueKey<String>('$id-urkunde');
  Key get urkundenNameKey => ValueKey<String>('$id-urkunde-name');

  /// Rundenende der Zahlen-Schatzsuche: Sterne, XP (1 je Truhe + Bonus) und
  /// der soeben freigeschaltete Schatz-Sticker ([stickerIndex] 0-basiert).
  ///
  /// [neuerSticker] (Issue #89 AP2): `false`, wenn die Runde keinen neuen
  /// Sticker freigeschaltet hat (ab der 5. Runde sind alle vier Motive im
  /// Album) – dann gibt es keine Sticker-Karte und der Vorlese-Text nennt
  /// auch keinen; der Rest der Karte bleibt gleich.
  factory RundenEndeViewData.schatzsuche({
    required schatz.RundenErgebnis ergebnis,
    required int stickerIndex,
    bool neuerSticker = true,
  }) {
    final sticker = SchatzStickerKatalog.fuerIndex(
      stickerIndex.clamp(0, SchatzStickerKatalog.anzahl - 1),
    );
    return RundenEndeViewData(
      id: 'schatz',
      titel: RundenEndeTexte.rundeGeschafft,
      sterne: ergebnis.sterne,
      xp: ergebnis.xp,
      sticker: neuerSticker
          ? RundenEndeSticker(
              art: RundenEndeStickerArt.schatz,
              index: sticker.id - 1,
              name: sticker.name,
            )
          : null,
    );
  }

  /// Rundenende des Mathe-Markts: Sterne, XP (1 je Auftrag), Münz-Bonus und
  /// der soeben freigeschaltete Markt-Sticker ([stickerIndex] 0-basiert).
  ///
  /// [neuerSticker] (Issue #89 AP2): `false`, wenn die Runde keinen neuen
  /// Sticker freigeschaltet hat (ab der 5. Runde sind alle vier Motive im
  /// Album) – dann gibt es keine Sticker-Karte und der Vorlese-Text nennt
  /// auch keinen; Sterne, XP und Münzen bleiben gleich.
  factory RundenEndeViewData.markt({
    required markt.MarktErgebnis ergebnis,
    required int stickerIndex,
    bool neuerSticker = true,
  }) {
    final sticker = MarktStickerKatalog.fuerIndex(
      stickerIndex.clamp(0, MarktStickerKatalog.anzahl - 1),
    );
    return RundenEndeViewData(
      id: 'markt',
      titel: RundenEndeTexte.rundeGeschafft,
      sterne: ergebnis.sterne,
      xp: ergebnis.xp,
      muenzen: ergebnis.muenzBonus,
      sticker: neuerSticker
          ? RundenEndeSticker(
              art: RundenEndeStickerArt.markt,
              index: sticker.id - 1,
              name: sticker.name,
            )
          : null,
    );
  }

  /// Rundenende des Rechen-Duells: Sieg (XP, Spielstand) oder freundliche
  /// Niederlage ohne XP, die Detail-Zeile (Punkte, beste Serie, Level) und
  /// nach drei Siegen den Aufstieg mit der Urkunde der geschafften Liga
  /// ([urkundenIndex] 0-basiert, [neueLiga] Liga nach dem Aufstieg).
  ///
  /// [freigeschaltetVor] sind die Welt-Slots, die vor dem Duell frei waren:
  /// Zusammen mit [urkundenIndex] ergibt die Katalogregel
  /// (`StickerKatalog.freigeschalteterSlotFuerDuellUrkunde`) den Slot, den
  /// die Urkunde wirklich freischaltet – die Urkunden-Karte zeigt genau diesen
  /// Sticker, damit das Kind nie einen anderen sieht, als es bekommt (Issue
  /// #89 AP1). Ohne Angabe gilt der feste Slot der Urkunde (wie bisher).
  factory RundenEndeViewData.duell({
    required duell.DuellErgebnis ergebnis,
    bool aufstieg = false,
    DuellLiga neueLiga = DuellLiga.bronze,
    int urkundenIndex = 0,
    Set<int> freigeschaltetVor = const <int>{},
  }) {
    final urkunde = UrkundenKatalog.fuerIndex(
      urkundenIndex.clamp(0, UrkundenKatalog.anzahl - 1),
    );
    final urkundenSlot =
        welten.StickerKatalog.freigeschalteterSlotFuerDuellUrkunde(
          urkunde.id - 1,
          freigeschaltetVor,
        );
    return RundenEndeViewData(
      id: 'duell',
      titel: ergebnis.sieg
          ? RundenEndeTexte.duellGewonnen
          : RundenEndeTexte.duellKnapp,
      zeile: ergebnis.sieg
          ? RundenEndeTexte.duellSiegerZeile(
              ergebnis.kindSterne,
              ergebnis.dracheSterne,
            )
          : RundenEndeTexte.duellNiederlageZeile,
      xp: ergebnis.sieg ? ergebnis.xp : null,
      details: <RundenEndeDetail>[
        RundenEndeDetail(
          key: const ValueKey<String>('duell-punkte-endergebnis'),
          text: RundenEndeTexte.punkte(ergebnis.punkte),
        ),
        RundenEndeDetail(
          key: const ValueKey<String>('duell-beste-serie'),
          text: RundenEndeTexte.besteSerie(ergebnis.besteSerie),
        ),
        RundenEndeDetail(
          key: const ValueKey<String>('duell-level-endergebnis'),
          text: RundenEndeTexte.level(ergebnis.level),
        ),
      ],
      aufstieg: aufstieg
          ? RundenEndeAufstieg(
              ligaName: neueLiga.anzeigeName,
              urkunde: RundenEndeSticker(
                art: RundenEndeStickerArt.urkunde,
                index: urkunde.id - 1,
                name: urkunde.name,
                slot: urkundenSlot,
              ),
            )
          : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RundenEndeViewData &&
          other.id == id &&
          other.titel == titel &&
          other.zeile == zeile &&
          other.sterne == sterne &&
          other.xp == xp &&
          other.muenzen == muenzen &&
          other.sticker == sticker &&
          other.aufstieg == aufstieg &&
          listEquals(other.details, details);

  @override
  int get hashCode => Object.hash(
    id,
    titel,
    zeile,
    sterne,
    xp,
    muenzen,
    sticker,
    aufstieg,
    details.length,
  );

  @override
  String toString() =>
      'RundenEndeViewData($id: $titel, $xpText, '
      '${sticker?.name ?? aufstieg?.urkundenText ?? 'ohne Sticker'})';
}
