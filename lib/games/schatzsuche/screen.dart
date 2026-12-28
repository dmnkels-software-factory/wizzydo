/// Bisheriger Import-Pfad der Zahlen-Schatzsuche (N10). Seit AP5 (UI-Upgrade,
/// Entwurf 05_schatzsuche) lebt der Screen im Bilderbuch-Stil unter
/// `lib/ui/screens/treasure_hunt/schatzsuche_screen.dart` – Klassenname
/// (`SchatzsucheScreen`), Konstruktor (`klasse`, `rng`, `runde`) und Keys
/// sind unverändert; dieses File leitet nur weiter, damit Tests und die
/// Abnahme (Rolle Test) den alten Pfad weiter benutzen können.
///
/// Das Rundenende ist seit AP9 das gemeinsame `RundenEndeScreen`
/// (lib/ui/round_end, Entwurf 09_rundenende) mit den unveränderten Keys
/// (`schatz-rundenende`, `schatz-xp`, `schatz-sticker-name`, `schatz-nochmal`,
/// `schatz-fertig`).
library;

export 'package:lernolino/ui/screens/treasure_hunt/schatzsuche_screen.dart';
