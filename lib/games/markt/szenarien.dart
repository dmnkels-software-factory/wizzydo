import 'dart:math' as math;

import '../../mathe/aufgabe.dart';
import '../../mathe/generator.dart';

/// Art eines Kundenauftrags im Mathe-Markt (N11, Entwurf Abschnitt 4).
enum MarktAuftragArt {
  /// Kind als Kunde: zwei Waren zusammenzählen und passend bezahlen
  /// (Familie `geldSumme`, z. B. „3 € + 4 €“).
  kunde,

  /// Kind als Verkäufer: der NPC zahlt mit einem Schein, das Kind gibt das
  /// Wechselgeld heraus (Familie `wechselgeld`).
  verkaeufer,

  /// Stapel-Vergleich: zweistufig (Issue #7) – erst wählt das Kind den
  /// größeren der beiden Apfel-Stapel („Welcher Stapel hat mehr Äpfel?“),
  /// dann tippt es die Zahl („Wie viele mehr?“, Antwort-Blasen; Familie
  /// `anzahlVergleich`). Siehe [VergleichsSchritt].
  vergleich,

  /// Vielfach-Kauf ab Klasse 3: „3 Tüten à 5 €“ (Familie `vielfache`).
  vielfach,

  /// Teilen ab Klasse 3: „18 Äpfel gerecht auf 3 Tüten – wie viele in jede
  /// Tüte?“ mit Antwort-Blasen (Familie `div`, N11-2 „Malnehmen/Teilen“).
  teilen,

  /// Zählen in der Einstiegsstufe für Vorschulkinder (AP5): „Wie viele Äpfel
  /// hat der Stapel?“ – ein Apfel-Stapel ohne Zahl auf dem Schild, dazu
  /// Antwort-Blasen (Familie `zaehlen`).
  zaehlen,
}

/// Schritt eines Auftrags der Art [MarktAuftragArt.vergleich] (Issue #7
/// „Mathe-Markt Vergleich: zwei Fragen, aber nur Antworten für eine“): Der
/// Auftrag stellt zuerst nur die Frage nach dem Stapel; die Zahl-Antworten
/// gibt es erst, nachdem das Kind den größeren Stapel gewählt hat. Der
/// Zustand liegt in der Runde (`MarktRunde.vergleichsSchritt`), der Screen
/// stellt ihn nur dar; die Frage je Schritt liefert [MarktAuftrag].
enum VergleichsSchritt {
  /// Schritt 1: „Welcher Stapel hat mehr Äpfel?“ – beide Stapel sind
  /// antippbar, Antwort-Blasen gibt es noch nicht. Ein falscher Stapel
  /// bleibt in diesem Schritt (kein Versuch, keine Meldung).
  stapelwahl,

  /// Schritt 2: „Wie viele mehr?“ – die Antwort-Blasen stehen; ab hier gilt
  /// das bisherige Verhalten (richtige Zahl löst den Auftrag).
  zahlenwahl,
}

/// Eine Ware auf dem Marktstand (Regal mit Preisschild).
class MarktWare {
  const MarktWare({
    required this.motiv,
    required this.name,
    required this.preis,
    this.artikel = 'den',
    String? plural,
  }) : assert(preis >= 0, 'Preise sind nie negativ.'),
       plural = plural ?? name;

  /// Motiv-Id der Ware – Name der Grafik in `assets/ui/` (apfel, ball, buch).
  final String motiv;

  /// Freundlicher Name der Ware.
  final String name;

  /// Bestimmter Artikel im Akkusativ für Wizzys Satz („Ich nehme den
  /// Apfel“, „… das Buch“).
  final String artikel;

  /// Mehrzahl („Äpfel“) für den Vielfach-Kauf („3 Bälle für je 5 €“).
  final String plural;

  /// Preis in € – steht auf dem Schild als Ziffer mit €.
  final int preis;
}

/// Ein Kundenauftrag: die Aufgabe des gemeinsamen Generators, eingekleidet
/// in eine Markt-Situation (Waren, Schein oder Stapel) – nie ein
/// Aufgabenblatt (Anforderung 4 der Spezifikation).
class MarktAuftrag {
  const MarktAuftrag({
    required this.art,
    required this.aufgabe,
    this.waren = const <MarktWare>[],
    this.dekoWare,
    this.schein,
    this.stapelA = 0,
    this.stapelB = 0,
  });

  /// Szenario des Auftrags.
  final MarktAuftragArt art;

  /// Aufgabe aus dem **gemeinsamen** Generator (Anforderung 2).
  final MatheAufgabe aufgabe;

  /// Waren des Auftrags mit Preisschildern: Kunde die beiden gekauften,
  /// Verkäufer die verkaufte, Vielfach-Kauf die n gleichen. Wizzys Satz nennt
  /// genau diese Waren; der Zielbetrag ergibt sich aus ihnen. Beim Stapel-
  /// Vergleich und Teilen leer.
  final List<MarktWare> waren;

  /// Dritte Ware im Regal (Entwurf 06: der Apfel neben Ball und Buch) –
  /// steht nur zur Auswahl: Sie wird nicht genannt und nicht mitgerechnet,
  /// das Kind sucht die beiden Waren des Satzes heraus. Nur beim Kunden-
  /// Auftrag gesetzt, sonst `null`.
  final MarktWare? dekoWare;

  /// Alles, was im Regal steht, in Reihenfolge der Waren-Reihe: die Waren
  /// des Auftrags, bei Bedarf gefolgt von der [dekoWare].
  List<MarktWare> get regal =>
      dekoWare == null ? waren : <MarktWare>[...waren, dekoWare!];

  /// Gezahlter Schein des NPC beim Verkäufer-Szenario, sonst `null`.
  final int? schein;

  /// Größe des ersten Apfel-Stapels (Stapel-Vergleich) bzw. des zu zählenden
  /// Stapels (Zählen), sonst 0.
  final int stapelA;

  /// Größe des zweiten Apfel-Stapels (Stapel-Vergleich), sonst 0.
  final int stapelB;

  /// Zielbetrag, der auf den Tisch gelegt werden muss (bei `vergleich` und
  /// `teilen` ohne Bedeutung – dort wird eine Antwort-Blase getippt).
  int get zielBetrag => aufgabe.antwort;

  /// Ob dieser Auftrag durch Münzen/Scheine bezahlt wird (Kasse aktiv).
  bool get istKassenAuftrag =>
      art == MarktAuftragArt.kunde ||
      art == MarktAuftragArt.verkaeufer ||
      art == MarktAuftragArt.vielfach;

  /// Gesamte Äpfel des Teilen-Szenarios (aus `MatheAufgabe.zahlen`,
  /// Operanden des gemeinsamen Generators), sonst 0.
  int get teilenAepfel =>
      art == MarktAuftragArt.teilen && aufgabe.zahlen.isNotEmpty
      ? aufgabe.zahlen.first
      : 0;

  /// Tüten des Teilen-Szenarios (aus `MatheAufgabe.zahlen`), sonst 0.
  int get teilenTueten =>
      art == MarktAuftragArt.teilen && aufgabe.zahlen.length > 1
      ? aufgabe.zahlen.last
      : 0;

  // ---- Stapel-Vergleich (Issue #7) -------------------------------------------

  /// Ob Stapel [stapel] (0 = A, 1 = B) im Stapel-Vergleich der größere ist.
  /// Der Generator stellt immer `stapelA > stapelB` („a − b“); verglichen
  /// wird trotzdem allgemein, damit die Runde nicht von der Reihenfolge
  /// abhängt.
  bool istGroessererStapel(int stapel) {
    assert(art == MarktAuftragArt.vergleich, 'nur beim Stapel-Vergleich.');
    assert(stapel == 0 || stapel == 1, 'Stapel 0 (A) oder 1 (B).');
    return stapel == 0 ? stapelA > stapelB : stapelB > stapelA;
  }

  /// Wizzys Frage in Schritt 1 ([VergleichsSchritt.stapelwahl]): nur die
  /// Frage nach dem Stapel. Die Stapel-Karte zeigt immer Äpfel (`StapelKarte`
  /// mit `assets/ui/apfel.png`), der Vergleich kennt keine andere Ware –
  /// der Text nennt deshalb „Äpfel“.
  String get frageStapelwahl => 'Welcher Stapel hat mehr Äpfel?';

  /// Wizzys Frage in Schritt 2 ([VergleichsSchritt.zahlenwahl]): die
  /// bisherige Zahl-Frage des Vergleichs.
  String get frageZahlenwahl => 'Wie viele mehr?';

  /// Kurze, kindgerechte Anweisung (Piktogramm-Stil, wenig Text).
  String get anweisung {
    switch (art) {
      case MarktAuftragArt.kunde:
        return 'Kaufe beides! Lege den passenden Betrag hin.';
      case MarktAuftragArt.verkaeufer:
        return 'Der Kunde zahlt mit dem Schein. Gib das Wechselgeld!';
      case MarktAuftragArt.vergleich:
        return 'Welcher Stapel hat mehr Äpfel? Wie viele mehr?';
      case MarktAuftragArt.vielfach:
        return '${aufgabe.zahlen.isNotEmpty ? aufgabe.zahlen.first : ''} Tüten '
            'à ${aufgabe.zahlen.length > 1 ? aufgabe.zahlen.last : ''} € – '
            'lege den passenden Betrag hin!';
      case MarktAuftragArt.teilen:
        return '$teilenAepfel Äpfel gerecht auf $teilenTueten Tüten – '
            'wie viele in jede Tüte?';
      case MarktAuftragArt.zaehlen:
        return 'Wie viele Äpfel hat der Stapel? Zähl sie!';
    }
  }
}

/// Rotierende Szenarien und Warenkatalog (N11, Entwurf Abschnitt 4).
///
/// Die Auftragsfolge ist fest verdrahtet (kein Zufall in der Reihenfolge):
/// Der Einstieg ist immer das **Kunden**-Szenario – das Zusammenzählen
/// kleiner Beträge ist der leichteste Einstieg für jüngere Kinder – danach
/// rotieren Verkäufer und Stapel-Vergleich; ab Klasse 3 kommen an Position 4
/// der Vielfach-Kauf („3 Tüten à 5 €“) und an Position 5 das Teilen („18
/// Äpfel gerecht auf 3 Tüten“) dazu – Malnehmen **und** Teilen, Kriterium
/// N11-2.
abstract final class MarktSzenarien {
  /// Warenkatalog des Standes: Apfel, Ball und Buch – die drei Waren mit
  /// Grafik in `assets/ui/` (Entwurf 06_mathe_markt; der Bilderbuch-Screen
  /// zeigt keine gemalten Motive mehr). Je Motiv der Name, der bestimmte
  /// Artikel im Akkusativ für Wizzys Satz („Ich nehme den Apfel und das
  /// Buch“) und die Mehrzahl für den Vielfach-Kauf („3 Bälle für je 5 €“).
  static const List<MarktWareTemplate> katalog = <MarktWareTemplate>[
    MarktWareTemplate(motiv: 'apfel', name: 'Apfel', artikel: 'den', plural: 'Äpfel'),
    MarktWareTemplate(motiv: 'ball', name: 'Ball', artikel: 'den', plural: 'Bälle'),
    MarktWareTemplate(motiv: 'buch', name: 'Buch', artikel: 'das', plural: 'Bücher'),
  ];

  /// Familienzuordnung der Szenarien (gemeinsamer Generator, N11-2).
  static Set<Aufgabenfamilie> familieFuerArt(MarktAuftragArt art) {
    switch (art) {
      case MarktAuftragArt.kunde:
        return const {Aufgabenfamilie.geldSumme};
      case MarktAuftragArt.verkaeufer:
        return const {Aufgabenfamilie.wechselgeld};
      case MarktAuftragArt.vergleich:
        return const {Aufgabenfamilie.anzahlVergleich};
      case MarktAuftragArt.vielfach:
        return const {Aufgabenfamilie.vielfache};
      case MarktAuftragArt.teilen:
        return const {Aufgabenfamilie.div};
      case MarktAuftragArt.zaehlen:
        return const {Aufgabenfamilie.zaehlen};
    }
  }

  /// Auftragstyp an Position [index] (0-basiert) für eine Stufe.
  ///
  /// Einstiegsstufe (Vorschule, AP5): Kunde, Zählen, Kunde, Zählen, Kunde –
  /// Zählen und Plus bis 10 (zwei Preise zusammenzählen und mit Münzen bis
  /// 10 € bezahlen); Verkäufer und Stapel-Vergleich sind Minusaufgaben und
  /// kommen erst mit Klasse 1.
  ///
  /// Klasse 1–2: Kunde, Verkäufer, Vergleich, Kunde, Verkäufer. Ab Klasse 3
  /// ersetzen Vielfach-Kauf (Malnehmen) und Teilen die Wiederholungen an
  /// Position 4 und 5 – jede Runde deckt damit alle fünf Szenarien ab.
  static MarktAuftragArt artFuerIndex(int index, int klasse) {
    const einstieg = <MarktAuftragArt>[
      MarktAuftragArt.kunde,
      MarktAuftragArt.zaehlen,
    ];
    const folge = <MarktAuftragArt>[
      MarktAuftragArt.kunde,
      MarktAuftragArt.verkaeufer,
      MarktAuftragArt.vergleich,
      MarktAuftragArt.kunde,
      MarktAuftragArt.verkaeufer,
    ];
    final position = index % folge.length;
    if (klasse <= MatheGenerator.einstiegsStufe) {
      return einstieg[position % einstieg.length];
    }
    if (klasse < 3) return folge[position];
    if (position == 3) return MarktAuftragArt.vielfach;
    if (position == 4) return MarktAuftragArt.teilen;
    return folge[position];
  }

  /// Erzeugt den Kundenauftrag an Position [index] aus dem gemeinsamen
  /// Generator. Die Operanden der Aufgabe (`MatheAufgabe.zahlen`) werden auf
  /// die Preisschilder, den Schein und die Stapel gemalt – der Spruch des
  /// Generators steht zusätzlich auf dem Einkaufszettel. Beim Kunden stehen
  /// drei verschiedene Waren im Regal ([MarktAuftrag.regal]), von denen der
  /// Satz zwei nennt (Entwurf 06).
  static MarktAuftrag auftragFuerIndex({
    required int index,
    required int klasse,
    required MatheGenerator generator,
    required math.Random rng,
  }) {
    final art = artFuerIndex(index, klasse);
    final aufgabe = generator.erzeuge(
      klasse: klasse,
      familien: familieFuerArt(art),
      rng: rng,
    );
    final zahlen = aufgabe.zahlen;
    final shift = index + rng.nextInt(katalog.length);

    switch (art) {
      case MarktAuftragArt.kunde:
        final a = zahlen.isNotEmpty ? zahlen.first : aufgabe.antwort;
        final b = zahlen.length > 1 ? zahlen.last : 0;
        // Entwurf 06: Drei verschiedene Waren im Regal, zwei davon im Satz
        // („Ich nehme den Ball und das Buch“). Die dritte Ware hat ihren
        // eigenen Preis – zufällig zwischen 1 € und dem teureren Auftragspreis,
        // also im Zahlenraum der Klasse und in der Größenordnung der anderen
        // Waren; sie gehört nicht zum Auftrag und wird nie mitgerechnet.
        final dekoPreis = 1 + rng.nextInt(math.max(1, math.max(a, b)));
        return MarktAuftrag(
          art: art,
          aufgabe: aufgabe,
          waren: [_ware(shift, a), _ware(shift + 1, b)],
          dekoWare: _ware(shift + 2, dekoPreis),
        );
      case MarktAuftragArt.verkaeufer:
        final schein = zahlen.isNotEmpty ? zahlen.first : aufgabe.antwort;
        final preis = zahlen.length > 1 ? zahlen.last : 0;
        return MarktAuftrag(
          art: art,
          aufgabe: aufgabe,
          waren: [_ware(shift, preis)],
          schein: schein,
        );
      case MarktAuftragArt.vergleich:
        final a = zahlen.isNotEmpty ? zahlen.first : aufgabe.antwort;
        final b = zahlen.length > 1 ? zahlen.last : 0;
        return MarktAuftrag(art: art, aufgabe: aufgabe, stapelA: a, stapelB: b);
      case MarktAuftragArt.vielfach:
        final n = zahlen.isNotEmpty ? zahlen.first : 1;
        final p = zahlen.length > 1 ? zahlen.last : 0;
        return MarktAuftrag(
          art: art,
          aufgabe: aufgabe,
          waren: [for (var i = 0; i < n.clamp(1, 6); i++) _ware(shift, p)],
        );
      case MarktAuftragArt.teilen:
        // Äpfel-Haufen und Tüten werden im Screen direkt aus den Operanden
        // der Aufgabe gemalt (`MarktAuftrag.teilenAepfel`/`teilenTueten`);
        // beantwortet wird über Antwort-Blasen wie beim Stapel-Vergleich.
        return MarktAuftrag(art: art, aufgabe: aufgabe);
      case MarktAuftragArt.zaehlen:
        // Der Apfel-Stapel wird im Screen aus dem Operanden gemalt; die
        // Anzahl steht nicht auf dem Schild – das Kind zählt die Äpfel.
        final anzahl = zahlen.isNotEmpty ? zahlen.first : aufgabe.antwort;
        return MarktAuftrag(art: art, aufgabe: aufgabe, stapelA: anzahl);
    }
  }

  /// Ware aus dem Katalog (rotierend, deterministisch über [shift]).
  static MarktWare _ware(int shift, int preis) {
    final eintrag = katalog[shift % katalog.length];
    return MarktWare(
      motiv: eintrag.motiv,
      name: eintrag.name,
      artikel: eintrag.artikel,
      plural: eintrag.plural,
      preis: preis,
    );
  }
}

/// Eintrag des Warenkatalogs ([MarktSzenarien.katalog]): Motiv-Id (Grafik in
/// `assets/ui/`), Name, bestimmter Artikel im Akkusativ und Mehrzahl.
class MarktWareTemplate {
  const MarktWareTemplate({
    required this.motiv,
    required this.name,
    required this.artikel,
    required this.plural,
  });

  final String motiv;
  final String name;
  final String artikel;
  final String plural;
}
