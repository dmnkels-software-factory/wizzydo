import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Die drei Mathe-Spiele, die Antworten an den gemeinsamen Lernstand melden
/// (AP5, Issue 37). Der Fehlerzähler des Lernstands gilt je Spiel: Ein
/// Wechsel des Spiels setzt ihn zurück.
enum MatheSpiel { schatzsuche, markt, duell }

/// Wo ein Kind im Rechnen beginnt (AP5b, Anforderung 10 des Issue 37).
///
/// Die App fragt weder Alter noch Klasse ab; Eltern wählen den Start im
/// Eltern-Bereich („Rechen-Start“). `vorschule`: Das Kind beginnt in der
/// Einstiegsstufe („Zählen und Plus bis 10“). `grundschule`: Das Kind
/// beginnt in der bisherigen Startstufe Klasse 1 – der Standard.
enum RechenStart { vorschule, grundschule }

/// Gemeinsamer Lernstand aller drei Mathe-Spiele (N10, Entscheidung A).
///
/// Die Stufenliste beginnt unterhalb der Klassen mit der **Einstiegsstufe**
/// für Vorschulkinder („Zählen und Plus bis 10“, [einstiegsStufe]); darüber
/// liegen die Klassenstufen 1 bis 4. Ein frischer Start beginnt wie bisher in
/// Klasse 1 ([startStufe]) – dort starten Grundschüler in der bisherigen
/// Startstufe. Die Einstiegsstufe wird auf zwei Wegen erreicht: über den
/// Abstieg oder – für Vorschulkinder von Anfang an – über die Wahl
/// „Vorschule“ im Eltern-Bereich ([RechenStart], [fuerRechenStart]).
///
/// **Aufstieg (Issue 8):** Die Klasse steigt, sobald mindestens 16 der
/// letzten 20 Antworten richtig waren – früher als nach 20 Antworten genau
/// dann, wenn schon 16 richtige im Fenster stehen („16 richtige der letzten
/// 20“); danach wird das Beobachtungsfenster geleert. Vorher waren es 8 von
/// 10 (Aufstiegsheuristik des Entwurfs, Abschnitt 3).
///
/// **Abstieg (AP5, Issue 37):** Drei Fehler in Folge im selben Spiel senken
/// den Stand um genau eine Stufe – nie unter die Einstiegsstufe; der
/// Fehlerzähler steht danach wieder auf 0. Eine richtige Antwort setzt den
/// Zähler zurück, ein Wechsel des Spiels ebenfalls. Der Abstieg wird wie der
/// Aufstieg behandelt: Das Fenster wird geleert, das Kind beginnt in der
/// leichteren Stufe mit einem sauberen Blatt.
///
/// Der Stand gilt app-weit für ein Kind – gehalten in `lib/progress` (Annahme
/// der Spezifikation: ein gemeinsamer Stand pro Kind, nicht pro Spiel).
/// Klasse und Fenster werden dauerhaft gespeichert; der Fehlerzähler und das
/// zugehörige Spiel sind Sitzungszustand (nach einem Neustart wieder 0).
///
/// Reine, unveränderliche Logik ohne UI-Abhängigkeit: `erfasse` gibt den
/// neuen Stand zurück, nichts wird verändert.
@immutable
class Lernstand {
  /// [fenster] wird von [erfasse] selbst auf [fensterLaenge] Einträge
  /// begrenzt (gleitend), daher braucht der Konstruktor keinen Längen-Assert
  /// (der in const Kontexten nicht auswertbar wäre).
  const Lernstand({
    this.klasse = startStufe,
    this.fenster = const <bool>[],
    this.fehlerInFolge = 0,
    this.letztesSpiel,
  }) : assert(
         klasse >= einstiegsStufe && klasse <= maxKlasse,
         'klasse muss $einstiegsStufe..$maxKlasse sein.',
       ),
       assert(
         fehlerInFolge >= 0 && fehlerInFolge < abstiegsSchwelle,
         'fehlerInFolge ist ein Zähler 0..$_abstiegMinusEins (nach dem '
         'Abstieg steht er wieder auf 0).',
       );

  /// Stufenwert der Einstiegsstufe für Vorschulkinder („Zählen und Plus bis
  /// 10“) – unterhalb der Klassenstufen 1..4.
  static const int einstiegsStufe = 0;

  /// Bisherige Startstufe (Klasse 1): Ein frischer Stand beginnt hier –
  /// Grundschüler starten in der bisherigen Startstufe (Anforderung 10).
  static const int startStufe = 1;

  /// Kleinste Stufe der Geraden (die Einstiegsstufe).
  static const int minStufe = einstiegsStufe;

  /// Maximale Klassenstufe der Geraden (Klasse 4: Zahlenraum 1.000.000).
  static const int maxKlasse = 4;

  /// Antworten pro Beobachtungsfenster (Issue 8: vorher 10).
  static const int fensterLaenge = 20;

  /// Richtige Antworten im Fenster, die zum Aufstieg führen (Issue 8:
  /// 16 der letzten 20 – vorher 8 von 10).
  static const int aufstiegsSchwelle = 16;

  /// Fehler in Folge im selben Spiel, die zum Abstieg führen (AP5).
  static const int abstiegsSchwelle = 3;

  /// Höchster Stand des Fehlerzählers vor dem Abstieg (nur für den Assert).
  static const int _abstiegMinusEins = abstiegsSchwelle - 1;

  /// Stufe auf der Geraden: [einstiegsStufe] (Vorschule) oder Klassenstufe
  /// 1..4. Standard ist [startStufe] (Klasse 1), die bisherige Startstufe.
  final int klasse;

  /// Die letzten (höchstens [fensterLaenge]) Antworten: `true` = richtig.
  final List<bool> fenster;

  /// Fehler in Folge im selben Spiel (Sitzungszustand, AP5): 0, 1 oder 2 –
  /// beim dritten in Folge steigt der Stand eine Stufe hinunter und der
  /// Zähler steht wieder auf 0.
  final int fehlerInFolge;

  /// Spiel, aus dem die letzte Antwort stammte (Sitzungszustand, AP5).
  /// Meldet ein anderes Spiel die nächste Antwort, beginnt der Fehlerzähler
  /// von vorn. `null`, solange in dieser Sitzung noch kein Spiel gemeldet hat.
  final MatheSpiel? letztesSpiel;

  /// Ob der Stand in der Einstiegsstufe für Vorschulkinder steht – weiter
  /// hinunter geht es nicht.
  bool get istEinstiegsstufe => klasse <= einstiegsStufe;

  /// Ob bereits die höchste Klasse erreicht ist.
  bool get istAmMaximum => klasse >= maxKlasse;

  /// Wo das Kind nach dem aktuellen Stand rechnet – so zeigt der
  /// Eltern-Bereich die Wahl an ([RechenStart]): In der Einstiegsstufe ist
  /// „Vorschule“ gewählt, ab Klasse 1 „Grundschule“ (auch nach einem
  /// Aufstieg aus der Einstiegsstufe heraus).
  RechenStart get rechenStart =>
      istEinstiegsstufe ? RechenStart.vorschule : RechenStart.grundschule;

  /// Anzahl richtiger Antworten im aktuellen Fenster.
  int get richtigeImFenster => fenster.where((richtig) => richtig).length;

  /// Name der Stufe, wie das Kind ihn auf dem Home liest: „Zählen bis 10“
  /// für die Einstiegsstufe, sonst „Stufe N“.
  static String stufenName(int klasse) =>
      klasse <= einstiegsStufe ? 'Zählen bis 10' : 'Stufe $klasse';

  /// Registriert eine Antwort (Entscheid A: Anstieg bei stabilen Erfolgen;
  /// AP5: Abstieg nach drei Fehlern in Folge im selben Spiel).
  ///
  /// **Richtig:** Stehen danach ≥ [aufstiegsSchwelle] richtige Antworten im
  /// Fenster (16 der letzten [fensterLaenge], auch wenn das Fenster noch
  /// keine 20 Einträge hat), steigt die Klasse um 1 (maximal 4) und das
  /// Fenster wird geleert – das Kind beginnt in der neuen Klasse mit einem
  /// sauberen Blatt. Sonst gleitet das Fenster mit (älteste Antwort fällt
  /// heraus). Der Fehlerzähler steht danach auf 0.
  ///
  /// **Falsch:** Der Fehlerzähler steigt um 1. Beim dritten Fehler in Folge
  /// sinkt die Klasse um 1 (nie unter die Einstiegsstufe), das Fenster wird
  /// geleert und der Zähler steht auf 0; vorher gleitet das Fenster mit.
  ///
  /// **Spiel ([spiel]):** Kommt die Antwort aus einem anderen Spiel als die
  /// letzte, beginnt der Fehlerzähler vor der Antwort von vorn (der Zähler
  /// gilt je Spiel). Ohne Angabe zählt die Antwort zum bisherigen Spiel.
  Lernstand erfasse(bool richtig, {MatheSpiel? spiel}) {
    final spielStand = spiel ?? letztesSpiel;
    var fehler = spiel != null && spiel != letztesSpiel ? 0 : fehlerInFolge;
    final fensterNeu = _gleitend(<bool>[...fenster, richtig]);
    if (!richtig) {
      fehler++;
      if (fehler >= abstiegsSchwelle) {
        return copyWith(
          klasse: math.max(einstiegsStufe, klasse - 1),
          fenster: const <bool>[],
          fehlerInFolge: 0,
          letztesSpiel: spielStand,
        );
      }
    } else {
      fehler = 0;
    }
    // Aufstieg (Issue 8): Sobald 16 richtige Antworten im Fenster stehen –
    // auch wenn es noch keine 20 Einträge hat, „16 richtige der letzten 20“.
    // Die 16. richtige Antwort löst den Aufstieg also direkt aus, die 15.
    // noch nicht.
    if (!istAmMaximum &&
        fensterNeu.where((eintrag) => eintrag).length >= aufstiegsSchwelle) {
      return copyWith(
        klasse: math.min(maxKlasse, klasse + 1),
        fenster: const <bool>[],
        fehlerInFolge: fehler,
        letztesSpiel: spielStand,
      );
    }
    return copyWith(
      fenster: fensterNeu,
      fehlerInFolge: fehler,
      letztesSpiel: spielStand,
    );
  }

  /// Stellt den Stand für den im Eltern-Bereich gewählten [start] ein
  /// (AP5b, Anforderung 10) – der einzige Übergang, den nicht eine Antwort
  /// des Kindes auslöst:
  ///
  /// **Vorschule:** Der Stand beginnt in der [einstiegsStufe]. Steht er
  /// dort schon, ändert sich nichts; sonst werden Klasse, Antwortfenster und
  /// Fehlerzähler neu angesetzt – das Kind beginnt mit einem sauberen Blatt.
  ///
  /// **Grundschule:** Der Stand beginnt in der bisherigen Startstufe
  /// ([startStufe], Klasse 1). Steht das Kind schon in einer Klasse, ändert
  /// sich nichts (sein Fortschritt bleibt); aus der Einstiegsstufe heraus
  /// geht es in Klasse 1, ebenfalls mit leerem Fenster.
  Lernstand fuerRechenStart(RechenStart start) => switch (start) {
    RechenStart.vorschule =>
      istEinstiegsstufe
          ? this
          : copyWith(
              klasse: einstiegsStufe,
              fenster: const <bool>[],
              fehlerInFolge: 0,
            ),
    RechenStart.grundschule =>
      klasse >= startStufe
          ? this
          : copyWith(
              klasse: startStufe,
              fenster: const <bool>[],
              fehlerInFolge: 0,
            ),
  };

  /// Hängt [neu] an das Fenster an und hält es auf die letzten
  /// [fensterLaenge] Einträge.
  static List<bool> _gleitend(List<bool> neu) =>
      neu.length <= fensterLaenge ? neu : neu.sublist(neu.length - fensterLaenge);

  /// Kopie mit den genannten Änderungen; nicht genannte Felder werden aus
  /// diesem Stand übernommen. [erfasse] erzeugt den neuen Stand ausschließlich
  /// hierüber und nennt nur die Felder, die er wirklich ändert – so fällt ein
  /// künftiges Feld nicht auf seinen Startwert zurück (gleiche Regel wie bei
  /// `ProgressState.copyWith`, dem Fix für „Puzzle löscht Fortschritt“).
  Lernstand copyWith({
    int? klasse,
    List<bool>? fenster,
    int? fehlerInFolge,
    MatheSpiel? letztesSpiel,
  }) => Lernstand(
    klasse: klasse ?? this.klasse,
    fenster: fenster ?? this.fenster,
    fehlerInFolge: fehlerInFolge ?? this.fehlerInFolge,
    letztesSpiel: letztesSpiel ?? this.letztesSpiel,
  );

  /// Zwei Stände sind gleich, wenn Stufe und Fenster gleich sind – das ist
  /// der dauerhaft gespeicherte Fortschritt. Der Fehlerzähler und das
  /// zugehörige Spiel sind Sitzungszustand (nach einem Neustart wieder 0)
  /// und gehören deshalb nicht zur Gleichheit: Ein wieder geladener Stand
  /// ist gleich dem Stand vor dem Neustart.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Lernstand &&
          other.klasse == klasse &&
          listEquals(other.fenster, fenster);

  @override
  int get hashCode => Object.hash(klasse, Object.hashAll(fenster));

  @override
  String toString() =>
      'Lernstand(${stufenName(klasse)}, Fenster $richtigeImFenster/'
      '${fenster.length} richtig, $fehlerInFolge Fehler in Folge)';
}
