import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;
import '../app_theme.dart';
import 'duell/duell_sticker.dart';
import 'markt/markt_sticker.dart';
import 'schatzsuche/schatz_sticker.dart';

/// Sprachvariante, für die die Home-Spieleauswahl Spiele anbietet (Entwurf
/// N13, Abschnitt 4: „DE zeigt 4 Spiele, RU bleibt unverändert nur Puzzle“).
///
/// Diese Codebasis enthält ausschließlich die deutsche Variante – eine
/// russische Variante existiert hier nicht und bleibt deshalb unangetastet
/// (Nicht-Ziel der Spezifikation, Kriterium N13-2). Das Feld existiert trotzdem,
/// damit der Filter nicht dreifach implizit in den Aufrufstellen steht: Sollte
/// eine RU-Variante je hinzukommen, zeigt deren Auswahl automatisch nur das
/// Puzzle und keins der drei deutschen Mathe-Spiele.
enum SpielVariante { de, ru }

/// Identifiziert die Spiele der Home-Auswahl (Puzzle + die drei Mathe-Spiele).
enum SpielId { puzzle, schatzsuche, markt, duell }

/// Art des animierten Vorschau-Motivs einer Auswahl-Karte (4-Frame-Loop,
/// gemalt – kein Asset, kein APK-Zuwachs; siehe `lib/home/spiele_auswahl.dart`).
enum SpielVorschau { puzzlestueck, truhe, muenzstapel, drachenflamme }

/// Ein Eintrag der zentralen Spieleregistrierung (Entwurf N13, Abschnitt 2:
/// „GameRegistry-Modul listet die vier Spiele, jede Spielumbaust als eigenes
/// Modul mit eigener Route“).
///
/// Die drei Mathe-Spiele haben eigene Routen (`MaterialPageRoute` in der
/// `HomeShell`); das Puzzle ist kein eigener Screen, sondern der erste Reiter
/// der Shell – seine Karte wählt deshalb nur den Reiter. Die Definition ist
/// bewusst reine Daten (kein Navigator-Zugriff), damit Registrierung und
/// Varianten-Filter ohne Widget-Umgebung testbar sind.
class GameDefinition {
  const GameDefinition({
    required this.id,
    required this.titel,
    required this.icon,
    required this.farbe,
    required this.vorschau,
    required this.varianten,
  });

  /// Stabile Identität; das Home-Screen-Widget leitet daraus seinen Key ab
  /// (`home-<id>`) und die Sterne-Zähler ihren Fortschrittswert.
  final SpielId id;

  /// Titel auf der Karte (deutsch).
  final String titel;

  /// Piktogramm der Karte (neben der animierte Vorschau).
  final IconData icon;

  /// Akzentfarbe der Karte (Farbcode des Spiels, Entwurf Abschnitt 5).
  final Color farbe;

  /// Motiv der 4-Frame-Vorschau-Animation.
  final SpielVorschau vorschau;

  /// Varianten, in denen das Spiel angeboten wird: das Puzzle in beiden, die
  /// drei Mathe-Spiele nur deutsch (RU unangetastet, Kriterium N13-2).
  final Set<SpielVariante> varianten;

  /// Alle vier Spiele in Anzeige-Reihenfolge der 2×2-Auswahl
  /// (Puzzle oben links, dann die drei Mathe-Spiele im Auslieferungsturnus
  /// N10 → N11 → N12).
  static const List<GameDefinition> alle = <GameDefinition>[
    GameDefinition(
      id: SpielId.puzzle,
      // Bewusst „Puzzle“ statt „Puzzeln“: Der Reiter der unteren Navigation
      // heißt „Puzzeln“ – gleiche Texte würden Tester/Bedienung mehrdeutig
      // machen (find/tap auf eindeutige Ziele).
      titel: 'Puzzle',
      icon: Icons.extension,
      farbe: AppColors.primary,
      vorschau: SpielVorschau.puzzlestueck,
      varianten: <SpielVariante>{SpielVariante.de, SpielVariante.ru},
    ),
    GameDefinition(
      id: SpielId.schatzsuche,
      titel: 'Zahlen-Schatzsuche',
      icon: Icons.diamond,
      farbe: SchatzFarben.nacht,
      vorschau: SpielVorschau.truhe,
      varianten: <SpielVariante>{SpielVariante.de},
    ),
    GameDefinition(
      id: SpielId.markt,
      titel: 'Mathe-Markt',
      icon: Icons.storefront,
      farbe: MarktFarben.orangeDunkel,
      vorschau: SpielVorschau.muenzstapel,
      varianten: <SpielVariante>{SpielVariante.de},
    ),
    GameDefinition(
      id: SpielId.duell,
      titel: 'Blitz-Rechen-Duell',
      icon: Icons.bolt,
      farbe: DuellFarben.arena,
      vorschau: SpielVorschau.drachenflamme,
      varianten: <SpielVariante>{SpielVariante.de},
    ),
  ];

  /// Spiele einer Sprachvariante (Entwurf N13: DE → alle vier, RU → nur das
  /// Puzzle, das keinerlei deutsche Inhalte benötigt).
  static List<GameDefinition> fuerVariante(SpielVariante variante) =>
      alle.where((spiel) => spiel.varianten.contains(variante)).toList();
}
