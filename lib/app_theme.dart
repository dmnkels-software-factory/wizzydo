import 'package:material_ui/material_ui.dart';

/// Design-Tokens des Prototyps (Entwurf Abschnitt 5: „Candy“-Flachgrafik).
///
/// Alle Farben, Rundungen, Schatten und Bewegungen sind zentral hier
/// definiert, damit Screens konsprechend kindgerecht aussehen und
/// spätere Arbeitspakete (AP3/AP4) dieselben Werte wiederverwenden.
class AppColors {
  AppColors._();

  // Hintergrund-Verläufe.
  static const Color puzzleGradientTop = Color(0xFF79C4F5);
  static const Color puzzleGradientBottom = Color(0xFFE9F7FF);
  static const Color bookGradientTop = Color(0xFFFFE7C2);
  static const Color bookGradientBottom = Color(0xFFFFF6E8);

  /// Sonnengelb – Primärfarbe.
  static const Color primary = Color(0xFFFFC53D);

  /// Text/Symbol auf Sonnengelb.
  static const Color onPrimary = Color(0xFF3F2A10);

  static const Color success = Color(0xFF4CC15B);
  static const Color teal = Color(0xFF2FC4B2);
  static const Color coral = Color(0xFFFF7A5C);

  /// Buch-Violett – Akzent des Stickerbuchs.
  static const Color bookPurple = Color(0xFF8A6CFF);

  static const Color text = Color(0xFF3A3357);
  static const Color card = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFFFD479);

  /// Ungesammelte Slots.
  static const Color locked = Color(0xFFC7CBE0);
  static const Color lockedBorder = Color(0xFF9AA0BF);
}

/// Hintergrund-Verläufe der beiden Bereiche (Puzzeln / Stickerbuch).
class AppGradients {
  AppGradients._();

  static const LinearGradient puzzle = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.puzzleGradientTop, AppColors.puzzleGradientBottom],
  );

  static const LinearGradient book = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.bookGradientTop, AppColors.bookGradientBottom],
  );
}

class AppRadii {
  AppRadii._();

  /// Karten-Ecken.
  static const double card = 28.0;

  /// Pille für Buttons.
  static const double pill = 999.0;

  /// Dicke der Konturen.
  static const double border = 3.0;
}

/// Weiche, dicke Kartenschatten (Schwarz 12 %).
class AppShadows {
  AppShadows._();

  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x1F000000), offset: Offset(0, 6), blurRadius: 16),
  ];
}

/// Bewegungs-Tokens: Mikro-Interaktionen 120–200 ms mit easeOutBack.
class AppMotion {
  AppMotion._();

  static const Duration micro = Duration(milliseconds: 150);
  static const Duration tabSwitch = Duration(milliseconds: 300);
  static const Curve popIn = Curves.easeOutBack;
}

/// Schriftgrößen laut Entwurf (Fonts „Baloo 2“/„Nunito“ folgen in AP5).
class AppTextStyles {
  AppTextStyles._();

  static const TextStyle title = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w800,
    color: AppColors.text,
    height: 1.15,
  );

  static const TextStyle progress = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );

  static const TextStyle label = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );
}

/// Basis-Theme der App.
class AppTheme {
  AppTheme._();

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.teal,
      onSecondary: AppColors.onPrimary,
      tertiary: AppColors.bookPurple,
      error: AppColors.coral,
      surface: AppColors.card,
      onSurface: AppColors.text,
    ),
    scaffoldBackgroundColor: AppColors.puzzleGradientBottom,
    splashFactory: InkSparkle.splashFactory,
  );

  /// Theme des Bilderbuch-Stils für die neuen Screens (`lib/ui/screens/`).
  ///
  /// Fließtext läuft in Nunito, Überschriften/Titel/Knöpfe in Fredoka
  /// (Konvention „Schrift“). `fontFamily` gilt für Material-Komponenten,
  /// die Textstile legen die Familie explizit fest.
  static ThemeData get bilderbuch => ThemeData(
    useMaterial3: true,
    fontFamily: BilderbuchSchrift.nunito,
    colorScheme: const ColorScheme(
      brightness: Brightness.light,
      primary: BilderbuchFarben.lila,
      onPrimary: BilderbuchFarben.karte,
      secondary: BilderbuchFarben.mint,
      onSecondary: BilderbuchFarben.karte,
      tertiary: BilderbuchFarben.gelb,
      onTertiary: BilderbuchFarben.gelbText,
      error: BilderbuchFarben.koralle,
      onError: BilderbuchFarben.karte,
      surface: BilderbuchFarben.karte,
      onSurface: BilderbuchFarben.ink,
    ),
    scaffoldBackgroundColor: BilderbuchFarben.himmel,
    splashFactory: InkSparkle.splashFactory,
    textTheme: const TextTheme(
      displayLarge: BilderbuchSchrift.spruch,
      displayMedium: BilderbuchSchrift.frage,
      displaySmall: BilderbuchSchrift.antwort,
      headlineLarge: BilderbuchSchrift.titel,
      headlineMedium: BilderbuchSchrift.kartenTitelFlach,
      headlineSmall: BilderbuchSchrift.nav,
      titleLarge: BilderbuchSchrift.zaehler,
      titleMedium: BilderbuchSchrift.kartenZaehler,
      titleSmall: BilderbuchSchrift.badge,
      bodyLarge: BilderbuchSchrift.blase,
      bodyMedium: BilderbuchSchrift.text,
      bodySmall: BilderbuchSchrift.textKlein,
      labelLarge: BilderbuchSchrift.knopf,
      labelMedium: BilderbuchSchrift.kartenZaehler,
      labelSmall: BilderbuchSchrift.textKlein,
    ),
  );
}

// =============================================================================
// Bilderbuch-Stil (UI-Upgrade 2026-11, factory/KONVENTIONEN.md)
//
// Tokens des neuen, hell-verzauberten Bilderbuch-Looks. Sie stehen bewusst
// NEBEN den Candy-Tokens oben: Die neuen Bausteine (`lib/ui/widgets/`) und
// Screens (`lib/ui/screens/`) benutzen ausschließlich diese Werte, die
// bestehenden Screens bleiben bis zu ihrem Umbau beim alten Look. Farben,
// Radien, Schatten und Schriften werden nur hier definiert – in Screens
// stehen keine Hex-Werte (Konvention „Code“).
// =============================================================================

/// Farben des Bilderbuch-Stils (Quelle: `docs/design/quellen/screens.css`).
class BilderbuchFarben {
  BilderbuchFarben._();

  /// Text, Ziffern.
  static const Color ink = Color(0xFF2A1E5C);

  /// Nebentext (z. B. inaktiver Navigations-Reiter).
  static const Color ink2 = Color(0xFF6B6394);

  /// Primär: aktive Navigation, Unterrand, Flächen.
  static const Color lila = Color(0xFF7B5CFF);
  static const Color lilaDunkel = Color(0xFF5B3FE0);
  static const Color lilaHell = Color(0xFFEDE8FF);

  /// Haupt-Aktion („Weiter“, „Bezahlen“).
  static const Color mint = Color(0xFF2FCB9F);
  static const Color mintDunkel = Color(0xFF18A47E);

  /// Sterne, Hervorhebung des aktuellen Elements.
  static const Color gelb = Color(0xFFFFC93C);
  static const Color gelbDunkel = Color(0xFFE3A100);

  /// Text auf gelbem Knopf.
  static const Color gelbText = Color(0xFF5A3A00);

  /// Markise, Fortschritt Sticker.
  static const Color koralle = Color(0xFFFF6B6B);
  static const Color koralleDunkel = Color(0xFFE04F4F);

  /// Prinzessinnen-Welt.
  static const Color pink = Color(0xFFFF6FA5);

  /// Himmel (Hintergrund-Fallback, wenn kein Bild geladen ist).
  static const Color himmel = Color(0xFF4FB8FF);

  /// Creme (Papier-Ton).
  static const Color creme = Color(0xFFFFF8EE);

  /// Karten-Fläche.
  static const Color karte = Color(0xFFFFFFFF);

  /// Durchsichtig: lässt den Hintergrund durchscheinen (Hintergrund der
  /// Puzzle-Spielfläche, Eingabe-Fangfläche der Belohnung).
  static const Color durchsichtig = Color(0x00000000);

  /// Unterrand weißer Karten.
  static const Color kartenRand = Color(0xFFDCD5F7);

  /// Unterrand runder Knöpfe und Zähler-Pillen.
  static const Color zaehlerRand = Color(0xFFD9D2F5);

  /// Unterrand des Spruch-Bands und der Antwort-Blasen.
  static const Color spruchRand = Color(0xFFD2C8FA);

  /// Spruch-Band: Verlauf von oben nach unten.
  static const Color spruchVon = Color(0xFFFFFFFF);
  static const Color spruchBis = Color(0xFFF6F3FF);

  /// Fortschritts-Balken.
  static const Color balkenHintergrund = Color(0x8CFFFFFF);
  static const Color balkenVon = Color(0xFFFFD34D);
  static const Color balkenBis = Color(0xFFFFB300);

  /// Abdunkelung hinter Overlays (55 %).
  static const Color overlayDim = Color(0x8C1E1450);

  /// Freundliches Orange für das Wackeln einer Fehlablage (Konvention „kein
  /// Rot, kein X“; Verlauf der Duell-Flamme).
  static const Color orange = Color(0xFFFF8A3D);

  /// Hinweis-Banner der Mathe-Spiele (Issue 86, Entwurf Abschnitt 5): ein
  /// Hinweis, keine Fehlerreaktion – freundliches Hellgelb statt Orange.
  static const Color hinweisBanner = Color(0xFFFFF3C4);
  static const Color hinweisBannerText = Color(0xFF4E342E);
  static const Color hinweisBannerKreis = Color(0xFFFFB300);

  // –– Hinweis-Dialog beim Start nach fehlgeschlagener Migration (Issue #87
  //    AP2, Entwurf Abschnitt 5) ––

  /// Karte des Hinweis-Dialogs (warmes Creme-Weiß).
  static const Color hinweisKarte = Color(0xFFFFF9F2);

  /// Abdunkelung hinter dem Hinweis-Dialog (Schwarz 35 %).
  static const Color hinweisDeckel = Color(0x59000000);

  /// Titel „Oh, hoppla!“ und der tröstliche Satz: zwei Brauntöne.
  static const Color hinweisTitel = Color(0xFF5D4037);
  static const Color hinweisText = Color(0xFF6D4C41);

  /// Knopf „Weiter“ des Hinweis-Dialogs: Gelb-Fläche, Text in Dunkelbraun.
  static const Color hinweisKnopf = Color(0xFFFFB300);
  static const Color hinweisKnopfText = Color(0xFF4E342E);

  /// Schatztruhe der Illustration: Körper, Deckel, Schloss/Stern.
  static const Color hinweisTruheKorper = Color(0xFFFFB74D);
  static const Color hinweisTruheDeckel = Color(0xFF8D6E63);
  static const Color hinweisTruheSchloss = Color(0xFFFFD54F);

  /// Leeres Puzzle-Feld (02_puzzle): Lila 10 % Fläche, gestrichelter Rand
  /// aus Lila 45 %.
  static const Color brettLeer = Color(0x1A7B5CFF);
  static const Color brettLeerRand = Color(0x737B5CFF);

  /// Innenrand platzierter Puzzleteile und Zellen (Weiß 60 %).
  static const Color zelleRand = Color(0x99FFFFFF);

  /// Schatten der Ablage-Teile (Tinte 28 %).
  static const Color ablageSchatten = Color(0x472A1E5C);

  /// Weicher Schatten unter weißen Karten, runden Knöpfen, Zähler-Pillen und
  /// Sprechblasen (Tinte 12 %) – Flutter-Seite [BilderbuchSchatten], Flame-
  /// Seite die Brettkarte des Puzzles (`BoardCard`).
  static const Color schattenWeich = Color(0x1F2A1E5C);

  /// Fortschritts-Balken im Puzzlescreen: Lila-Hell als Fläche, Gelb-Verlauf
  /// als Füllung ([balkenVon]/[balkenBis]).
  static const Color fortschrittsBalken = lilaHell;

  /// Lichtschein hinter dem Sticker der Belohnung (03_puzzle_geschafft):
  /// radiales Verlauf von Warmgelb nach transparent.
  static const Color scheinVon = Color(0xFFFFF4C2);
  static const Color scheinBis = Color(0x00FFF4C2);

  /// Badge „+1“ (Gelb) und „Teil n von 3“ (Lila) der Belohnung.
  static const Color badgeGelb = Color(0xFFFFF4D1);
  static const Color badgeGelbText = Color(0xFF8A5A00);

  /// Noch fehlende Teile in der Teile-Anzeige der Belohnung (Koralle 25 %).
  static const Color teilLeer = Color(0x40FF6B6B);

  /// Karten-Verläufe der Home-Auswahl (Entwurf 01_home): [von, bis, Rand].
  static const LinearGradient kartePuzzle = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF9C82FF), Color(0xFF6A4BEB)],
  );
  static const Color kartePuzzleRand = Color(0xFF5B3FE0);

  static const LinearGradient karteSchatz = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF5FD0E8), Color(0xFF2E9EC9)],
  );
  static const Color karteSchatzRand = Color(0xFF1F7FA8);

  static const LinearGradient karteMarkt = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFB36B), Color(0xFFFF7A45)],
  );
  static const Color karteMarktRand = Color(0xFFD9572A);

  static const LinearGradient karteDuell = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6EE08F), Color(0xFF22A85E)],
  );
  static const Color karteDuellRand = Color(0xFF178246);

  // –– Stickerbuch (04_stickerbuch) ––

  /// Buch-Seite: warmer Verlauf von oben nach unten mit weißem Innenrand
  /// und Unterrand in Sand (`.karte` der Seite im Entwurf).
  static const Color buchSeiteVon = Color(0xFFFFF3DD);
  static const Color buchSeiteBis = Color(0xFFFFE6BF);
  static const LinearGradient buchSeite = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [buchSeiteVon, buchSeiteBis],
  );
  static const Color buchSeiteRand = Color(0xFFE9C58E);

  /// Slot mit vollständigem Sticker (fast weiß, warm).
  static const Color slotVoll = Color(0xFFFFFDF8);

  /// Balken des aktuellen Slots: gefüllt in Lila, leer in Lila-Hell.
  static const Color slotBalken = lila;
  static const Color slotBalkenLeer = Color(0xFFE3DDFB);

  /// Noch verborgener Slot: gestrichelter Rand, halbtransparentes Weiß,
  /// Schloss in Lila-Hell.
  static const Color slotZuRand = Color(0xFFC9BEF5);
  static const Color slotZuFlaeche = Color(0x73FFFFFF);
  static const Color schloss = Color(0xFFB9ADEB);

  /// Weicher Schatten des aktuellen Slots (Tinte 18 %).
  static const Color slotAktuellSchatten = Color(0x2E2A1E5C);

  /// Deko-Kreis oben rechts auf den Home-Karten (Weiß 15 %).
  static const Color karteDeko = Color(0x26FFFFFF);

  /// Zähler-Pille unten rechts auf den Home-Karten (Schwarz 16 %).
  static const Color karteZaehler = Color(0x29000000);

  /// Schatten-Tint auf bunten Karten (Ink 25 %).
  static const Color karteSchatten = Color(0x402A1E5C);

  // –– Abschluss-Feier (10_buch_voll) ––

  /// Hintergrund der Feier: radialer Verlauf um die Mitte oben (38 % der
  /// Höhe) von Lila-Hell über Lila-Dunkel nach Tinte-Dunkel; der Radius ist
  /// die Entfernung zur fernsten Ecke (CSS-Standard), im Verhältnis zur
  /// kurzen Seite 1,11 bei 800 × 1280.
  static const Color feierVon = Color(0xFF8F74FF);
  static const Color feierBis = Color(0xFF2E1F8C);
  static const RadialGradient feier = RadialGradient(
    center: Alignment(0, -0.24),
    radius: 1.11,
    colors: [feierVon, lilaDunkel, feierBis],
    stops: [0, 0.45, 1],
  );

  /// Textschatten des Titels „Buch voll!“ (Schwarz 18 %).
  static const Color feierTitelSchatten = Color(0x2E000000);

  /// Zeile unter dem Titel („Du hast alle 5 Sticker gesammelt.“).
  static const Color feierText = Color(0xFFE3DBFF);

  /// Kachel der Sticker-Reihe (Weiß 16 %).
  static const Color feierKachel = Color(0x29FFFFFF);

  /// Lichtschein hinter der Krone: Warmgelb (55 %) nach transparent bei
  /// 65 % des Radius.
  static const Color feierScheinVon = Color(0x8CFFEC96);
  static const Color feierScheinBis = Color(0x00FFEC96);

  // –– Rundenende (09_rundenende) ––

  /// Karte „Neuer Sticker“ im Rundenende (Entwurf `#FFF6E3`, warmes Sand).
  static const Color rundenEndeStickerKarte = Color(0xFFFFF6E3);

  // –– Schatzsuche (05_schatzsuche) ––

  /// Warmes Glühen der aktuellen, noch geschlossenen Truhe auf der Karte
  /// (Entwurf: `filter: drop-shadow(0 0 24px rgba(255,236,150,.9))`).
  static const Color truheGlow = Color(0xE6FFEC96);

  // –– Mathe-Markt (06_mathe_markt) ––

  /// Holzbalken unter der Waren-Reihe (`.karte`-Rand des Entwurfs `#C98B54`).
  static const Color marktBalken = Color(0xFFC98B54);

  /// Tische-Karte: fast weiß, warm wie der volle Slot des Stickerbuchs
  /// (`#FFFDF8` im Entwurf).
  static const Color marktTisch = slotVoll;

  /// Schatten der Geldstücke auf Tisch und Schlitten (Entwurf:
  /// `drop-shadow(0 6px 6px rgba(0,0,0,.25))`).
  static const Color geldSchatten = Color(0x40000000);

  /// Fallback-Scheine ab 50 € (Rückfall ohne Grafik): die Grundfarben des
  /// Spielgelds (`docs/design/quellen/geld.py`) – 50 pink, 100 blau, 200
  /// koralle, 500 mitternachtsblau.
  static const Color euro50 = Color(0xFFFF6FA5);
  static const Color euro100 = Color(0xFF3FA9F5);
  static const Color euro200 = Color(0xFFFF6B5B);
  static const Color euro500 = Color(0xFF3B2C8F);

  /// Lichtschein des Lobes auf dem Tisch (Mint 18 %), solange die Kasse
  /// klingelt.
  static const Color marktLobSchein = Color(0x2E2FCB9F);

  // –– Rechen-Duell (07_rechen_duell) ––

  /// Avatar-Kreis von Funki in der Spielerkarte (Entwurf `#E4FBEA`); der
  /// Kreis von „Du“ ist [lilaHell].
  static const Color duellFunkiAvatar = Color(0xFFE4FBEA);

  /// Serie-Badge „3 richtig · ×2“: Verlauf von links nach rechts und der
  /// Unterrand (Entwurf `linear-gradient(90deg,#FF8A3D,#FF5A36)`,
  /// `0 5px 0 #C9431F`).
  static const Color serieVon = Color(0xFFFF8A3D);
  static const Color serieBis = Color(0xFFFF5A36);
  static const Color serieRand = Color(0xFFC9431F);
  static const LinearGradient serie = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [serieVon, serieBis],
  );

  /// Punkte-Badge („240 Punkte“): Weiß mit 90 % Deckkraft über der Arena
  /// (Entwurf `rgba(255,255,255,.9)`), Schrift in Lila-Dunkel.
  static const Color punkteBadge = Color(0xE6FFFFFF);

  // –– Eltern-Bereich (11_eltern) ––

  /// Griff („Handle“) des Eltern-Sheets.
  static const Color elternGriff = Color(0xFFE3DDFB);

  /// Nicht gewähltes Preset-Segment und die Badge „langer Druck auf 🔊“.
  static const Color elternSegmentAus = Color(0xFFF4F1FF);

  /// Sticker-Welt-Karten: Prinzessinnen (Rosa) und Fahrzeuge (Hellblau).
  static const Color elternWeltPrinzessinnen = Color(0xFFFFF0F7);
  static const Color elternWeltFahrzeuge = Color(0xFFEEF7FF);

  /// Karte „Vorschule“ des Rechen-Starts im Eltern-Bereich (AP5b): sanftes
  /// Gelb, Ring in Gelb-Dunkel, Zahlen-Kachel in Gelb. Die Karte
  /// „Grundschule“ daneben nutzt Lila-Hell mit Lila-Ring und Lila-Kachel.
  static const Color elternStartVorschule = Color(0xFFFFF8DF);

  /// Stufen-Knöpfe „Stufe 1“ bis „Stufe 4“ unter den Karten des Rechen-Starts
  /// (Issue #8 AP2, nur bei gewählter Grundschule): Die gewählte Stufe steht
  /// in Lila mit weißer Schrift und weißem Häkchen, die übrigen mit
  /// durchsichtigem Grund, Rand und Schrift in Lila – dieselbe Farbe, die
  /// auch die gewählte Karte „Grundschule“ trägt.
  static const Color elternStufeAktiv = lila;
  static const Color elternStufeAktivText = karte;
  static const Color elternStufeRand = lila;
  static const Color elternStufeText = lila;
  static const Color elternStufeAus = durchsichtig;

  /// Sticker-Welten (12_sticker_welten): Farbverläufe der beiden Karten
  /// (Prinzessinnen Rosa → Lila, Fahrzeuge Hellblau → Blau) und ihre
  /// Unterränder; der Pfeil-Knopf trägt die Unterrand-Farbe.
  static const Color weltPrinzessinnenOben = Color(0xFFFF9AC9);
  static const Color weltPrinzessinnenUnten = Color(0xFFB76BFF);
  static const Color weltPrinzessinnenRand = Color(0xFF9446D9);
  static const Color weltFahrzeugeOben = Color(0xFF5FC4FF);
  static const Color weltFahrzeugeUnten = Color(0xFF3A7BFF);
  static const Color weltFahrzeugeRand = Color(0xFF2557D6);

  /// Sanfter Schatten unter den Welt-Karten (Tinte 20 %) und unter dem
  /// runden Pfeil-Knopf (Schwarz 15 %); Textschatten des Kartentitels.
  static const Color weltKartenSchatten = Color(0x332A1E5C);
  static const Color weltKnopfSchatten = Color(0x26000000);
  static const Color weltTitelSchatten = Color(0x26000000);

  /// Schatten unter dem Daumen der Regler (Tinte 30 %).
  static const Color reglerDaumenSchatten = Color(0x4D2A1E5C);

  // –– Weltwahl beim ersten Start (Issue #38 AP1, Entwurf Abschnitt 4 & 5) ––

  /// Sanfter Verlauf der Prinzessinnen-Karte (Mädchen): Rosa → Flieder.
  static const Color weltwahlPrinzessinVon = Color(0xFFFFE0EE);
  static const Color weltwahlPrinzessinBis = Color(0xFFE5C9F5);
  static const LinearGradient weltwahlPrinzessin = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [weltwahlPrinzessinVon, weltwahlPrinzessinBis],
  );
  static const Color weltwahlPrinzessinRand = Color(0xFFD5A6E8);

  /// Sanfter Verlauf der Fahrzeug-Karte (Junge): Himmelblau → Hellblau.
  static const Color weltwahlPolizeiVon = Color(0xFFBEE3FA);
  static const Color weltwahlPolizeiBis = Color(0xFFE8F4FF);
  static const LinearGradient weltwahlPolizei = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [weltwahlPolizeiVon, weltwahlPolizeiBis],
  );
  static const Color weltwahlPolizeiRand = Color(0xFF8EC5EE);

  // –– Prinzessinnen-Welt: Stickerbuch & Buch-voll-Feier (Issue #38 AP2) ––

  /// Hintergrund-Verlauf des Prinzessinnen-Stickerbuchs (#FFE0EE → #E5C9F5).
  static const Color prinzessinBuchVon = Color(0xFFFFE0EE);
  static const Color prinzessinBuchBis = Color(0xFFE5C9F5);
  static const LinearGradient prinzessinBuchVerlauf = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [prinzessinBuchVon, prinzessinBuchBis],
  );

  /// Goldrahmen (Doppellinie, #E0A83A) und heller Innenakzent um das Raster.
  static const Color prinzessinGoldRahmen = Color(0xFFE0A83A);
  static const Color prinzessinGoldRahmenHell = Color(0xFFF6D98B);

  /// Slots im Prinzessinnen-Stickerbuch: freigeschaltet und gesperrt.
  static const Color prinzessinSlotOffen = Color(0xFFFFFBFD);
  static const Color prinzessinSlotOffenRand = Color(0xFFF0C6DE);
  static const Color prinzessinSlotZuFlaeche = Color(0x8CFFFFFF);
  static const Color prinzessinSlotZuRand = Color(0xB3E0A83A);
  static const Color prinzessinSchloss = Color(0xFFC88F28);

  /// 15-Sterne-Fortschritt im Kopf des Prinzessinnen-Stickerbuchs.
  static const Color prinzessinSternAktiv = Color(0xFFE0A83A);
  static const Color prinzessinSternInaktiv = Color(0x4DE0A83A);

  /// Eigene „Buch voll“-Feier der Prinzessinnen-Welt: Rosa/Violett-Verlauf,
  /// Regenbogenbogen, Goldfunken und Herzen.
  static const Color prinzessinFeierVon = Color(0xFFFFB8DB);
  static const Color prinzessinFeierMitte = Color(0xFFD68AEF);
  static const Color prinzessinFeierBis = Color(0xFF8348C6);
  static const RadialGradient prinzessinFeierVerlauf = RadialGradient(
    center: Alignment(0, -0.25),
    radius: 1.15,
    colors: [prinzessinFeierVon, prinzessinFeierMitte, prinzessinFeierBis],
    stops: [0, 0.48, 1],
  );
  static const Color prinzessinFeierText = Color(0xFFFFF4FA);
  static const Color prinzessinFeierKachel = Color(0x38FFFFFF);
  static const Color prinzessinFeierKachelRand = Color(0xB3E0A83A);
  static const Color prinzessinFeierScheinVon = Color(0x99FFF0B8);
  static const Color prinzessinFeierScheinBis = Color(0x00FFF0B8);
  static const Color prinzessinRegenbogenRosa = Color(0x88FF6FA5);
  static const Color prinzessinRegenbogenHellrosa = Color(0x88FFB8DB);
  static const Color prinzessinRegenbogenFlieder = Color(0x88E5C9F5);
  static const Color prinzessinRegenbogenGold = Color(0x88FFD866);
  static const Color prinzessinFunkenGold = Color(0xFFFFD866);
  static const Color prinzessinFunkenWeiss = Color(0xFFFFF9E3);
  static const Color prinzessinHerzRosa = Color(0xFFFF6FA5);
  static const Color prinzessinHerzHell = Color(0xFFFFB8DB);

  // –– Fahrzeug-Welt: Stickerbuch & Buch-voll-Feier (Issue #38 AP3) ––

  /// Hintergrund-Verlauf des Fahrzeug-Stickerbuchs (#BEE3FA → #E8F4FF).
  static const Color fahrzeugBuchVon = Color(0xFFBEE3FA);
  static const Color fahrzeugBuchBis = Color(0xFFE8F4FF);
  static const LinearGradient fahrzeugBuchVerlauf = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [fahrzeugBuchVon, fahrzeugBuchBis],
  );

  /// Rahmen (#1F4E79) mit gelben Diagonalstreifen (#FFC72C) um das Raster.
  static const Color fahrzeugRahmen = Color(0xFF1F4E79);
  static const Color fahrzeugStreifenGelb = Color(0xFFFFC72C);

  /// Slots im Fahrzeug-Stickerbuch: freigeschaltet und gesperrt.
  static const Color fahrzeugSlotOffen = Color(0xFFFAFDFF);
  static const Color fahrzeugSlotOffenRand = Color(0xFF8EC5EE);
  static const Color fahrzeugSlotZuFlaeche = Color(0x99FFFFFF);
  static const Color fahrzeugSlotZuRand = Color(0xB31F4E79);
  static const Color fahrzeugSchloss = Color(0xFF1F4E79);

  /// 15-Sterne-Fortschritt im Kopf des Fahrzeug-Stickerbuchs.
  static const Color fahrzeugSternAktiv = Color(0xFFF0AD00);
  static const Color fahrzeugSternInaktiv = Color(0x451F4E79);

  /// Zielfahnen-Karo-Deko an den Ecken und wehende Zielfahne der Feier.
  static const Color fahrzeugKaroDunkel = Color(0xFF1F4E79);
  static const Color fahrzeugKaroHell = Color(0xFFFFFFFF);
  static const Color fahrzeugFahneMast = Color(0xFFFFC72C);
  static const Color fahrzeugFahneRand = Color(0xFF133352);

  /// Eigene „Buch voll“-Feier der Fahrzeug-Welt: Blau-Verlauf, blau/gelbes
  /// Konfetti und wehende Zielfahne.
  static const Color fahrzeugFeierVon = Color(0xFF4CA8EB);
  static const Color fahrzeugFeierMitte = Color(0xFF286EAE);
  static const Color fahrzeugFeierBis = Color(0xFF153B63);
  static const RadialGradient fahrzeugFeierVerlauf = RadialGradient(
    center: Alignment(0, -0.25),
    radius: 1.15,
    colors: [fahrzeugFeierVon, fahrzeugFeierMitte, fahrzeugFeierBis],
    stops: [0, 0.48, 1],
  );
  static const Color fahrzeugFeierText = Color(0xFFE8F4FF);
  static const Color fahrzeugFeierKachel = Color(0x38FFFFFF);
  static const Color fahrzeugFeierKachelRand = Color(0xCCFFC72C);
  static const Color fahrzeugFeierScheinVon = Color(0xAAFFE484);
  static const Color fahrzeugFeierScheinBis = Color(0x00FFE484);
  static const Color fahrzeugKonfettiGelb = Color(0xFFFFC72C);
  static const Color fahrzeugKonfettiHellgelb = Color(0xFFFFE57F);
  static const Color fahrzeugKonfettiBlau = Color(0xFFBEE3FA);
  static const Color fahrzeugKonfettiHimmel = Color(0xFF56B8FF);
  static const Color fahrzeugKonfettiWeiss = Color(0xFFFFFFFF);
}

/// Radien des Bilderbuch-Stils (Konvention: Karte 32, große Karte 40–48,
/// Knopf/Pille = halbe Höhe – beides rechnen die Bausteine aus ihrer Höhe).
class BilderbuchRadien {
  BilderbuchRadien._();

  /// Weiße Karte.
  static const double karte = 32;

  /// Große Karte (Home-Spielkarte, Overlay-Karte).
  static const double karteGross = 40;

  /// Wizzy-Sprechblase.
  static const double blase = 28;

  /// Spruch-Band.
  static const double spruch = 36;

  /// Lücke (gestricheltes Kästchen) im Spruch-Band.
  static const double frage = 24;

  /// Zähler-Pille unten rechts auf Home-Karten.
  static const double kartenZaehler = 16;

  /// Reiter der unteren Navigation.
  static const double navReiter = 30;

  /// Obere Ecken des weißen Navigations-Panels.
  static const double navPanel = 40;

  /// Halbtransparenter Zähler der Runden („3 / 6“).
  static const double badge = 26;

  /// Antwort-Blase (Pille).
  static const double antwortBlase = 64;

  /// Zellen des Puzzle-Bretts.
  static const double brettZelle = 14;

  /// Teil in der Ablage unter dem Brett (etwas runder als die Zelle).
  static const double ablageTeil = 16;

  /// Karte der Belohnung und des Rundenendes (03, 09).
  static const double overlay = 48;

  /// Sticker-Welt-Karte (12_sticker_welten): Radius 48.
  static const double weltKarte = 48;

  /// Runder Pfeil-Knopf der Welt-Karte: Radius 40 (80 dp Kreis).
  static const double weltKnopf = 40;

  /// Abstand zwischen Brett-Zellen (6 px Lücke im 3×3-Raster, `build.py`).
  static const double brettZellGap = 6;

  /// Konfetti-Stückel der Belohnung.
  static const double konfetti = 4;

  /// Buch-Seite im Stickerbuch (04_stickerbuch).
  static const double buchSeite = 44;

  /// Slot der Buch-Seite (vollständig, aktuell, verborgen).
  static const double buchSlot = 32;

  /// Balken des aktuellen Slots (Pille).
  static const double buchSlotBalken = 7;

  /// Sticker-Kachel der Reihe auf der Abschluss-Feier (10_buch_voll).
  static const double feierKachel = 30;

  /// Karte „Neuer Sticker“ im Rundenende (09_rundenende).
  static const double rundenEndeStickerKarte = 30;

  /// Eltern-Bereich (11_eltern): Preset-Segmente und Sticker-Welt-Karten
  /// (30), Griff des Sheets (5), Bahn der Regler (9).
  static const double elternKachel = 30;
  static const double elternGriff = 5;
  static const double elternReglerBahn = 9;

  /// Stufen-Knöpfe „Stufe 1“ bis „Stufe 4“ (Issue #8 AP2): Pille mit Radius
  /// 16 (Entwurf: Erwachsenen-Knopf, kleiner als die Karten mit 30).
  static const double elternStufe = 16;

  /// Erwachsenen-Sperre (Issue #85): Dialog (20), Aufgabenkarte,
  /// Anzeigefeld und Zifferntasten (12).
  static const double sperreDialog = 20;
  static const double sperreKarte = 12;

  /// Hinweis-Dialog beim Start (Issue #87 AP2): Karte 28, Knopf „Weiter“ 18.
  static const double hinweisKarte = 28;
  static const double hinweisKnopf = 18;

  /// Welt-Stickerbuch & Welt-Feier (Issue #38 AP2).
  static const double weltBuchFortschritt = 28;
  static const double weltBuchSeite = 28;
  static const double weltFeierKachel = 18;
}

/// Maße des Bilderbuch-Stils in dp bei 800 × 1280 (Entwurfsgröße). Die
/// Bausteine skalieren sie über [BilderbuchSkala] auf kleinere Bildschirme,
/// Touch-Ziele nie unter [touchMin].
class BilderbuchMasse {
  BilderbuchMasse._();

  /// Mindestgröße jedes Touch-Ziels (Akzeptanzkriterium).
  static const double touchMin = 72;

  /// Hauptknöpfe („Weiter“, „Bezahlen“) – Konvention.
  static const double hauptknopf = 80;

  /// Bonbon-Knopf: Höhe, Unterrand, Symbol, Schrift siehe [BilderbuchSchrift].
  static const double knopfHoehe = 96;
  static const double knopfRand = 8;
  static const double knopfIcon = 38;

  /// Unterrand weißer Karten.
  static const double kartenRand = 6;

  /// Kopfleiste: Außenabstand, Abstand, runder Knopf, Symbol darin.
  static const double kopfPadding = 28;
  static const double kopfGap = 14;
  static const double rund = 72;
  static const double rundIcon = 34;

  /// Schloss-Hinweis auf dem Lautsprecher-Knopf (Issue #85 AP2, Entwurf
  /// Abschnitt 4): 16 dp groß, 8 dp von Ober- und rechter Kante des Knopfes
  /// entfernt in der Ecke oben rechts, 50 % Deckkraft – Eltern entdecken den
  /// Einstieg zum Eltern-Bereich, für Kinder bleibt er unscheinbar.
  static const double kopfSchloss = 16;
  static const double kopfSchlossRand = 8;
  static const double kopfSchlossDeckkraft = 0.5;

  /// Zähler-Pille (Stern, Münze) und Stufen-Pille.
  static const double zaehlerHoehe = 60;
  static const double zaehlerIcon = 44;
  static const double zaehlerPaddingLinks = 10;
  static const double zaehlerPaddingRechts = 20;
  static const double zaehlerRand = 4;
  static const double stufenWizzy = 52;

  /// Wizzy-Sprechblase: Wizzy 170 hoch (Bild 512 × 584), die Blase endet
  /// 32 % der Wizzy-Höhe über der Unterkante der Zeile.
  static const double wizzyHoehe = 170;
  static const double wizzyVerhaeltnis = 512 / 584;
  static const double blaseUeberBoden = 0.32;
  static const double wizzyZeilePadding = 34;
  static const double blaseRand = 5;
  static const double blasePaddingVertikal = 20;
  static const double blasePaddingHorizontal = 26;
  static const double blaseGap = 14;
  static const double lautKreis = 56;
  static const double lautIcon = 30;

  /// Untere Navigation.
  static const double navReiterHoehe = 104;
  static const double navIcon = 58;
  static const double navGap = 16;
  static const double navPaddingHorizontal = 28;
  static const double navPaddingOben = 18;
  static const double navPaddingUnten = 30;

  /// Spruch-Band.
  static const double spruchHoehe = 132;
  static const double spruchAussen = 40;
  static const double spruchInnen = 28;
  static const double spruchGap = 22;
  static const double spruchRand = 7;
  static const double frageBreite = 108;
  static const double frageHoehe = 96;
  static const double frageDicke = 5;

  /// Antworten: Kristalle (Bild) und Blasen.
  static const double antwortHoehe = 150;
  static const double antwortBlasenHoehe = 128;
  static const double antwortGap = 18;

  /// Zahl auf dem Antwort-Kristall: 6 unter der Mitte (CSS `margin-top: 6px`);
  /// Drücken schrumpft ihn auf 94 %.
  static const double antwortZahlVersatz = 6;
  static const double antwortDruckSkala = 0.94;

  /// Seitlicher Rand der Zahl auf dem Antwort-Kristall (Entwurfsgröße
  /// 800 × 1280; Zelle 162 breit, bleiben 108 für die Zahl). Das Pentagit
  /// (`kristall_*.png`) ist nur an seinen Schultern rund 74 % der Zelle breit
  /// und zur unteren Kante hin schmaler – mit diesem Rand bleibt eine lange
  /// Zahl (Klasse 4: sechs Stellen) vollständig innerhalb der sichtbaren
  /// Kristallfläche. Die breiteste Zahl der Klassen 1–3 („1000“, rund 108 in
  /// Fredoka 700/52) passt noch unverändert: Nur was nicht passt, wird
  /// kleiner.
  static const double antwortZahlRand = 27;

  /// Freundliches Wackeln eines falsch getippten Kristalls (0,48 s, zwei
  /// Schwingungen, bis 6 dp zur Seite, ausklingend).
  static const Duration antwortWobbleDauer = Duration(milliseconds: 480);
  static const double antwortWobbleSchwingungen = 2;
  static const double antwortWobbleAmplitude = 6;

  /// Hinweis-Banner (Issue 86, Entwurf Abschnitt 5): abgerundetes Rechteck,
  /// links ein Kreis mit Glühbirne, 24 Seitenrand und 24 über dem Knopf
  /// bzw. der Optionsreihe; Innenabstand 16 × 24. Einblenden 200 ms (Fade +
  /// Scale 0,92 → 1,0), von selbst aus nach 3 s (200 ms Fade).
  static const double hinweisBannerRadius = 24;
  static const double hinweisBannerSeiten = 24;
  static const double hinweisBannerUeber = 24;
  static const double hinweisBannerPaddingVertikal = 16;
  static const double hinweisBannerPaddingHorizontal = 24;
  static const double hinweisBannerKreis = 52;
  static const double hinweisBannerIcon = 30;
  static const double hinweisBannerGap = 16;
  static const Duration hinweisBannerEinblenden = Duration(milliseconds: 200);
  static const Duration hinweisBannerDauer = Duration(seconds: 3);
  static const Duration hinweisBannerAusblenden = Duration(milliseconds: 200);
  static const double hinweisBannerSkalaVon = 0.92;

  /// Kurzes Wackeln des „Bezahlen“-Knopfs bei einem Hinweis (kein Fehler):
  /// zwei horizontale Ausschläge à 6 dp in 350 ms.
  static const Duration hinweisWobbleDauer = Duration(milliseconds: 350);
  static const double hinweisWobbleSchwingungen = 2;
  static const double hinweisWobbleAmplitude = 6;

  /// Sanftes Wackeln eines Antwort-Kristalls bei einem wiederholten Tipp auf
  /// eine bereits gezählte falsche Option (Issue 86, Entwurf Abschnitt 5,
  /// „Options-Wackler“): 6 dp, 300 ms, ohne Orange – die sichtbare Reaktion
  /// auf den Tipp (Anforderung 6), aber keine Fehlerreaktion.
  static const Duration hinweisOptionWobbleDauer = Duration(milliseconds: 300);
  static const double hinweisOptionWobbleAmplitude = 6;

  /// Sterne und Fortschritts-Balken.
  static const double stern = 40;
  static const double sternKarte = 34;
  static const double balkenHoehe = 22;

  /// Home-Spielkarte.
  static const double spielkarteHoehe = 360;
  static const double spielkarteRand = 10;
  static const double spielkartePaddingVertikal = 22;
  static const double spielkartePaddingHorizontal = 24;
  static const double spielkarteIllustration = 214;
  static const double spielkarteDeko = 200;
  static const double spielkarteGap = 28;
  static const double spielkarteAussen = 34;
  static const double spielkarteOben = 26;

  // –– Puzzle (02_puzzle) ––

  /// Fortschritts-Karte über dem Brett: Außenabstand, Innenabstand, Abstand
  /// zwischen Sticker und Text, Sticker-Kante.
  static const double fortschrittAussen = 34;
  static const double fortschrittOben = 22;
  static const double fortschrittPaddingVertikal = 16;
  static const double fortschrittPaddingHorizontal = 24;
  static const double fortschrittGap = 18;
  static const double fortschrittSticker = 76;
  static const double fortschrittTextGap = 10;

  /// Abstand zwischen Fortschritts-Karte und Brett.
  static const double brettAbstand = 28;

  /// Brett: weiße Karte mit Innenabstand, 3×3-Zellen mit Lücken, Zellenkante
  /// des Entwurfs (600 px Brett bei 800 px Breite).
  static const double brettKartePadding = 20;
  static const double brettZellGap = 6;
  static const double brettZelle = 200;
  static const double brettRandDicke = 4;
  static const double brettZellenRand = 3;

  /// Ablage unter dem Brett: bis zu zwei Reihen à höchstens fünf Teile, Teil
  /// = 0,85 der Zellenkante, Abstand zum Brett, zwischen den Reihen und zum
  /// Rand; Teile leicht gedreht mit weißem Stanzrand.
  static const int ablageProReihe = 5;
  static const double ablageTeilFaktor = 0.85;
  static const double ablageAbstand = 38;
  static const double ablageZeilenGap = 12;
  static const double ablageAussen = 20;
  static const double ablageStanzRand = 5;

  // –– Belohnung (03_puzzle_geschafft) ––

  /// Karte: 80 dp von links/rechts, 250 dp von oben (Bildschirm), Innenabstand.
  static const double belohnungSeiten = 80;
  static const double belohnungOben = 250;
  static const double belohnungPaddingOben = 44;
  static const double belohnungPaddingHorizontal = 40;
  static const double belohnungPaddingUnten = 46;

  /// Abstand zwischen den beiden Badges („+1“, „+10 Punkte“).
  static const double belohnungBadgeGap = 16;

  /// Winkel der Ablage-Teile in Grad („Teile leicht gedreht“, 02_puzzle:
  /// −6°, 5°, −3° …), nach Position in der Ablage-Reihenfolge.
  static const List<double> ablageWinkel = <double>[
    -6,
    5,
    -3,
    4,
    -5,
    6,
    -4,
    3,
    -2,
  ];

  /// Sticker-Bühne mit Lichtschein, Sticker selbst, Abstände.
  static const double belohnungBuehne = 340;
  static const double belohnungSticker = 300;
  static const double belohnungBuehneOben = 20;
  static const double belohnungBuehneUnten = 10;

  /// Teile-Balken (Koralle), Abstand darunter zum Text.
  static const double teilBreite = 86;
  static const double teilHoehe = 26;
  static const double teilGap = 14;
  static const double belohnungTextGap = 12;

  /// Badges („+1“, „Teil n von 3“): Höhe 52, Icon 34, Abstände.
  static const double badgeHoehe = 52;
  static const double badgeIcon = 34;
  static const double badgeGap = 8;
  static const double badgePadding = 20;
  static const double belohnungBadgeOben = 26;
  static const double belohnungBadgeUnten = 34;

  /// „Weiter“-Knopf: 40 dp innerhalb der Karte.
  static const double belohnungKnopfInnen = 40;

  // –– Stickerbuch (04_stickerbuch) ––

  /// Reiter-Leiste (Puzzle/Schätze/Markt/Urkunden): 64 dp hoch im Entwurf
  /// (Touch-Ziel nie unter 72), Symbol 40, 8 zwischen Symbol und Text,
  /// Abstand 12; 24 über der Leiste, 34 außen, Unterrand 5.
  static const double buchReiterHoehe = 64;
  static const double buchReiterIcon = 40;
  static const double buchReiterIconGap = 8;
  static const double buchReiterGap = 12;
  static const double buchReiterOben = 24;
  static const double buchReiterAussen = 34;
  static const double buchReiterRand = 5;

  /// Buch-Seite: 26 dp über der Seite, 34 außen, weißer Innenrand 6,
  /// Unterrand 10, Innenabstand 34/30; Kopf mit Titel und Zähler-Pille
  /// (52 hoch, Stern 34), 16 Abstand, 24 darunter.
  static const double buchSeiteOben = 26;
  static const double buchSeiteAussen = 34;
  static const double buchSeiteInnenrand = 6;
  static const double buchSeiteRand = 10;
  static const double buchSeitePaddingVertikal = 34;
  static const double buchSeitePaddingHorizontal = 30;
  static const double buchSeiteKopfGap = 16;
  static const double buchSeiteKopfUnten = 24;
  static const double buchSeiteZaehlerHoehe = 52;
  static const double buchSeiteZaehlerStern = 34;

  /// Slots der Buch-Seite im 3-Spalten-Raster: 210 hoch, Abstand 24. Der
  /// vollständige Slot zeigt den Sticker 170 breit; der aktuelle den Sticker
  /// 130 breit, grau und 26 nach oben versetzt, drei Balken (14 hoch,
  /// Abstand 6, 22 von den Seiten, 20 von unten) und den Play-Knopf (64,
  /// Symbol 30, 12 dp über die rechte obere Ecke, Unterrand 5). Der
  /// verborgene Slot trägt einen gestrichelten Rand (4) und das Schloss (54).
  static const double buchSlotHoehe = 210;
  static const double buchSlotGap = 24;
  static const double buchSlotSticker = 170;

  /// Abstand zwischen dem Sticker und seinem Namen im vollständigen Slot der
  /// Mathe-Reiter (Schätze, Markt, Urkunden): Fredoka 700/22 in Tinte.
  static const double buchSlotNameOben = 6;
  static const double buchSlotAktuellSticker = 130;
  static const double buchSlotAktuellStickerOben = 26;
  static const double buchSlotBalkenHoehe = 14;
  static const double buchSlotBalkenGap = 6;
  static const double buchSlotBalkenSeiten = 22;
  static const double buchSlotBalkenUnten = 20;
  static const double buchSlotPlay = 64;
  static const double buchSlotPlayIcon = 30;
  static const double buchSlotPlayEcke = 12;
  static const double buchSlotPlayRand = 5;
  static const double buchSlotRandDicke = 4;
  static const double buchSlotRandStrich = 12;
  static const double buchSlotRandPause = 9;
  static const double buchSchloss = 54;

  /// Wizzy in der sechsten Zelle der Buch-Seite (170 hoch, 90 % Deckkraft).
  static const double buchWizzy = 170;
  static const double buchWizzyDeckkraft = 0.9;

  /// Abstand zwischen Buch-Seite und Sprechblase; Wizzy der Blase 120 hoch.
  static const double buchBlaseAbstand = 24;
  static const double buchWizzyBlase = 120;

  // –– Abschluss-Feier (10_buch_voll) ––

  /// Abstand oben, Abstand Titel → Zeile, Zeile → Bühne.
  static const double feierOben = 90;
  static const double feierTitelAbstand = 6;
  static const double feierBuehneOben = 20;

  /// Bühne: Höhe, Lichtschein (Position und Größe), Krone (Position,
  /// Breite), jubelnder Wizzy (Position, Breite) – Positionen im
  /// Entwurfs-Rahmen 800 breit, von dessen linkem Rand.
  static const double feierBuehneHoehe = 430;
  static const double feierScheinLinks = 150;
  static const double feierScheinOben = 10;
  static const double feierScheinGroesse = 500;
  static const double feierKroneLinks = 220;
  static const double feierKroneOben = 30;
  static const double feierKroneBreite = 360;
  static const double feierWizzyLinks = 520;
  static const double feierWizzyOben = 230;
  static const double feierWizzyBreite = 200;

  /// Sticker-Reihe: Abstand zur Bühne, Bildbreite, Innenabstand der Kachel,
  /// Abstand zwischen den Kacheln.
  static const double feierReiheOben = 10;
  static const double feierStickerBreite = 118;
  static const double feierStickerPadding = 8;
  static const double feierStickerGap = 16;

  /// Knöpfe: Abstand zwischen den beiden, 90 von den Seiten, 70 von unten.
  static const double feierKnopfGap = 22;
  static const double feierKnopfSeiten = 90;
  static const double feierKnopfUnten = 70;

  /// Dauer des einmaligen Konfetti-Einfallens der Feier (Ecken der Stückel:
  /// [BilderbuchRadien.konfetti]).
  static const Duration feierKonfettiDauer = Duration(milliseconds: 900);

  // –– Rundenende (09_rundenende) ––

  /// Jubelnder Wizzy über der Karte: 20 unter der Kopfleiste, 300 hoch
  /// (Bild 512 × 584), mittig.
  static const double rundenEndeWizzyOben = 20;
  static const double rundenEndeWizzyHoehe = 300;

  /// Karte: 50 von den Seiten, 10 unter Wizzy, Radius 48
  /// ([BilderbuchRadien.overlay]), Innenabstand 40 oben/seitlich, 44 unten.
  static const double rundenEndeKarteSeiten = 50;
  static const double rundenEndeKarteOben = 10;
  static const double rundenEndePaddingOben = 40;
  static const double rundenEndePaddingHorizontal = 40;
  static const double rundenEndePaddingUnten = 44;

  /// Zeile unter dem Titel (Duell: „5 : 2 gegen den Drachen“): 6 Abstand.
  static const double rundenEndeZeileOben = 6;

  /// Sterne: 22 unter dem Titel (bzw. der Zeile), 10 Rand darunter, 12 Lücke;
  /// außen 110 breit und 30 von oben (unterkantig), Mitte 140. Die Ränder
  /// kollabieren wie im Entwurf (CSS): zu den Badges (18 oben) werden 18.
  static const double rundenEndeSterneOben = 22;
  static const double rundenEndeSterneUnten = 10;
  static const double rundenEndeSterneGap = 12;
  static const double rundenEndeSternAussen = 110;
  static const double rundenEndeSternMitte = 140;
  static const double rundenEndeSternAussenOben = 30;

  /// Badges („+6 XP“, „🪙 +5“): 18 unter den Sternen (bzw. der Zeile), 16
  /// zwischen ihnen.
  static const double rundenEndeBadgeOben = 18;
  static const double rundenEndeBadgeGap = 16;

  /// Sticker-Karte („Neuer Sticker“): 30 unter den Badges, 420 breit, Radius
  /// 30, Innenabstand 20, 18 zwischen Bild (110) und Text; die Aufstiegs-
  /// Karte des Duells („Aufstieg zur …-Liga!“) steht 20 darunter.
  static const double rundenEndeStickerOben = 30;
  static const double rundenEndeStickerKarteBreite = 420;
  static const double rundenEndeStickerKartePadding = 20;
  static const double rundenEndeStickerGap = 18;
  static const double rundenEndeStickerBreite = 110;
  static const double rundenEndeAufstiegOben = 20;

  /// Detail-Zeile des Duells („90 Punkte · Beste Serie 5 · Level 5“): 14
  /// unter der Zeile, 12 zwischen den Einträgen.
  static const double rundenEndeDetailOben = 14;
  static const double rundenEndeDetailGap = 12;

  /// Knöpfe „Nochmal“ / „Fertig →“: 20 zwischen ihnen, 50 außen, 50 unten.
  static const double rundenEndeKnopfGap = 20;
  static const double rundenEndeKnopfSeiten = 50;
  static const double rundenEndeKnopfUnten = 50;

  // –– Schatzsuche (05_schatzsuche) ––

  /// Fackel-Pille der Kopfleiste: Flamme 34 breit (Bild 512 × 683), Abstand 4,
  /// Innenabstand 18, Pille so hoch wie die Zähler (60); verloschene Flammen
  /// grau mit 40 % Deckkraft (Entwurf `grayscale(1) opacity(.4)`).
  static const double fackelBreite = 34;
  static const double fackelGap = 4;
  static const double fackelPillePadding = 18;
  static const double fackelAusDeckkraft = 0.4;

  /// Fragen-Block unten: Abstand der Badge-Zeile zum Band (8), Band →
  /// Kristalle (34), Kristalle → unterer Rand (46); Außenabstand wie beim
  /// Band ([spruchAussen]).
  static const double schatzBadgeUnten = 8;
  static const double schatzBandAbstand = 34;
  static const double schatzUnten = 46;

  /// Truhe auf der Karte (Bild 512 × 483): Breite offen 200 (oben), aktuell
  /// 180, entfernt 150 mit 85 % Deckkraft.
  static const double truheOffen = 200;
  static const double truheAktuell = 180;
  static const double truheEntfernt = 150;
  static const double truheEntferntDeckkraft = 0.85;

  /// Plätze der Truhen im Entwurfs-Rahmen 800 × 1280 (Mitte der Truhe):
  /// oberste sichtbare (offen), aktuelle, nächste – alle auf dem Pfad der
  /// Karte `bg_karte`. Weiter oben liegt je Platz 225 höher (ausblendend
  /// hinter der Kopfleiste), weiter unten 75 nach rechts und 210 je Platz
  /// (hinter dem Spruch-Band, ausblendend).
  static const Offset truhePlatzOben = Offset(400, 300);
  static const Offset truhePlatzAktuell = Offset(310, 525);
  static const Offset truhePlatzNaechste = Offset(365, 720);
  static const Offset truheSchrittOben = Offset(0, -225);
  static const Offset truheSchrittUnten = Offset(75, 210);

  /// Wizzy neben der aktuellen Truhe: 120 breit (Bild 512 × 584), Oberkante
  /// 30 unter der Oberkante der Truhe, direkt an ihrer rechten Kante; beim
  /// Lauf zur nächsten Truhe hüpft er bis 10 hoch.
  static const double wizzyKarte = 120;
  static const double wizzyTruheAbstand = 30;
  static const double wizzyHuepfHoehe = 10;

  /// Glühen der aktuellen Truhe: Weichzeichner 12 (CSS `blur(24px)`), Deckkraft
  /// von 25 % bei abgelaufenem Zeitfenster bis 100 % am Anfang.
  static const double truheGlowSigma = 12;
  static const double truheGlowMinDeckkraft = 0.25;

  /// Öffnen der Truhe (0,8 s; Issue #11 AP1): Bis [truheWackelnBis] wackelt
  /// nur die geschlossene Truhe, dann klappt der Deckel auf (Deckel-Stapel
  /// aus `assets/ui/truhe_*.png`), der Schatz kommt von unten und die Truhe
  /// wächst an Ort und Stelle von 180 auf [truheOffenGross] – die Unterkante
  /// bleibt stehen. Rückt die Karte weiter, schrumpft sie weich auf
  /// [truheOffen]. Nachrücken der Karte nach dem Lauf (0,3 s); Wizzy läuft
  /// zwischen 40 % und 90 % des Stationswechsels (Issue #11 AP2: erst nach
  /// der Ankunft des Edelsteins).
  static const Duration truheOeffnenDauer = Duration(milliseconds: 800);
  static const double truheWackelnBis = 0.4;
  static const double truheOffenGross = 255;

  /// Wackeln der geschlossenen Truhe (zwei Schwingungen um ihre Mitte, ±5°).
  static const double truheWackelnGrad = 5;

  /// Aufklappen (Issue #11 AP1): Lichtstrahlen hinter der Truhe, 1,7 ×
  /// Truhenbreite, mit bis zu 75 % Deckkraft; der Deckel klappt mit
  /// Nachfedern (`Curves.easeOutBack`); der Schatz kommt von unten – Versatz
  /// 0,13 × Truhenbreite zu Beginn – und ist ab der Hälfte des Aufklappens
  /// voll sichtbar.
  static const double truheStrahlenFaktor = 1.7;
  static const double truheStrahlenDeckkraft = 0.75;
  static const double truheSchatzVersatz = 0.13;
  static const double truheDeckelMinScale = 0.12;

  /// Edelsteinflug (Issue #11 AP2): Ist die Truhe offen (800 ms), fliegt ein
  /// Edelstein (`edelstein.png`, 256 × 256) in [edelsteinFlugDauer] von der
  /// offenen Truhe zur Flamme der neuen Truhe in der Fackel-Pille und
  /// entzündet sie dort – auf einem Bogen nach rechts ([edelsteinBogen] im
  /// Entwurf 800 × 1280, `sin(e · π)`), die Breite geht von [edelsteinStart]
  /// auf [edelsteinZiel]. Er startet [edelsteinStartUeber] × Breite der
  /// offenen Truhe ([truheOffenGross]) über ihrer Mitte, also über dem
  /// Schatz. Die neu entzündete Flamme wird einmal kurz größer: 1 → 1,5 → 1
  /// in [fackelPulsDauer] ([fackelPulsSkala]).
  static const Duration edelsteinFlugDauer = Duration(milliseconds: 700);
  static const double edelsteinStart = 48;
  static const double edelsteinZiel = 24;
  static const double edelsteinBogen = 175;
  static const double edelsteinStartUeber = 0.12;
  static const Duration fackelPulsDauer = Duration(milliseconds: 350);
  static const double fackelPulsSkala = 1.5;

  /// Abstand (im 800-Rahmen) zwischen der Unterkante der Kopfleiste und dem
  /// Deckel der offenen Truhe am oberen Platz: Auf dem Entwurf steht sie
  /// frei; auf kleinen Bildschirmen ist die Kopfleiste (Touch-Ziel 72 dp)
  /// relativ höher, dort rückt die offene Truhe nach unten, bis der Deckel
  /// diesen Abstand hat (`SchatzSlots.platz`).
  static const double truheKopfAbstand = 8;

  static const Duration karteAnschlussDauer = Duration(milliseconds: 300);

  /// Lauf von Wizzy zur nächsten Truhe zwischen 40 % und 90 % des
  /// Stationswechsels (Issue #11 AP2): Der Edelstein ist nach 1,5 s
  /// angekommen (Flamme brennt), Wizzy läuft erst danach los.
  static const double wizzyLaufVon = 0.4;
  static const double wizzyLaufBis = 0.9;

  // –– Mathe-Markt (06_mathe_markt) ––

  /// Markise über dem Stand: 20 unter der Kopfleiste, volle Breite, Höhe
  /// 56 im 800-Rahmen (Bild 1600 × 112); die obere Kante ist ein 6 dp
  /// dunkler Streifen (Koralle-Dunkel), darunter die Bögen.
  static const double markiseOben = 20;
  static const double markiseHoehe = 56;
  static const double markiseBreite = 800;

  /// Waren-Reihe: 40 oben, 60 außen, gleichmäßig verteilt (`space-around`);
  /// eine Ware ist Bild (150 hoch) + 10 Abstand + Preisschild.
  static const double warenOben = 40;
  static const double warenAussen = 60;
  static const double wareBild = 150;
  static const double wareGap = 10;
  static const double warenReihenMin = 204;

  /// Preisschild: weiß, Radius 16, Innenabstand 4/16, Fredoka 700/30 Tinte,
  /// Unterrand 4 in Sand (wie die Buch-Seite).
  static const double preisSchildRadius = 16;
  static const double preisSchildPaddingVertikal = 4;
  static const double preisSchildPaddingHorizontal = 16;
  static const double preisSchildRand = 4;

  /// Holzbalken unter der Waren-Reihe: 6 darunter, 14 hoch, 40 außen; danach
  /// im Entwurf 40 bis zur Sprechblase (flexibel: Der Abstand teilt sich den
  /// Rest mit dem Abstand vor den Knöpfen im Verhältnis 4 : 3, höchstens 40).
  static const double marktBalkenOben = 6;
  static const double marktBalkenHoehe = 14;
  static const double marktBalkenAussen = 40;
  static const double marktBlaseOben = 8;
  static const double marktBlaseAbstand = 40;

  /// Wizzy der Sprechblase 160 hoch (Blase 51 über der Unterkante der Zeile).
  static const double marktWizzyHoehe = 160;

  /// Tisch-Karte: 24 oben, 34 außen, Radius 32, Innenabstand 22/26, Inhalt
  /// mindestens 150 hoch, 18 zwischen Geld und Summe.
  static const double tischOben = 24;
  static const double tischAussen = 34;
  static const double tischPaddingVertikal = 22;
  static const double tischPaddingHorizontal = 26;
  static const double tischInhaltMin = 150;
  static const double tischGap = 18;

  /// Geld auf dem Tisch: Münzen im echten Größenverhältnis ihrer PNGs
  /// (Issue #44 AP3, Regel `muenzGroesse` in lib/ui/muenz_groesse.dart) –
  /// Basisgröße der größten Münze (2 €) 88, die 1-€-Münze liegt damit bei
  /// rund 80 wie im Entwurf 80/88; Schein 190 breit und −4° gedreht,
  /// Abstand 12, Zeilen-Abstand 8; falls nötig rückt das Geld in zwei Reihen.
  static const double tischMuenze = 88;
  static const double tischSchein = 190;
  static const double tischGeldGap = 12;
  static const double tischGeldZeilenGap = 8;
  static const double tischScheinDrehung = -4;

  /// Geld-Schlitten: bis zu drei Stücke je Reihe (Reihenfolge des Entwurfs:
  /// Münzen, dann Scheine, Nennwert aufsteigend), 40 über der ersten Reihe,
  /// 18 zwischen den Reihen; in einer Münz-Reihe 18 und in einer Schein-Reihe
  /// 24 zwischen den Stücken (Entwurf). Münzen wie am Tisch nach der zentralen
  /// Regel: Basisgröße der größten Münze (2 €) 110, die 1-€-Münze damit rund
  /// 100; Schein 206 breit; die Stücke schrumpfen mit dem Platz, nie unter
  /// 72 dp.
  static const double schlittenOben = 40;
  static const double schlittenReihenGap = 18;
  static const double schlittenMuenzGap = 18;
  static const double schlittenScheinGap = 24;
  static const double schlittenMuenze = 110;
  static const double schlittenSchein = 206;
  static const double schlittenProReihe = 3;

  /// Knöpfe „Zurück“ (weiß, 1 Teil) und „Bezahlen“ (Mint, 1,6 Teile): 20
  /// zwischen ihnen, 30 oben, 34 außen, 40 unten.
  static const double marktKnopfGap = 20;
  static const double marktKnopfOben = 30;
  static const double marktKnopfAussen = 34;
  static const double marktKnopfUnten = 40;
  static const double marktKnopfVerhaeltnis = 1.6;

  /// Antwort-Blasen (Stapel-Vergleich, Teilen): 24 über der Sprechblase, 40
  /// außen, sonst wie im Duell (128 hoch, Abstand 18).
  static const double marktBlasenOben = 24;

  /// Stapel-Karten (Vergleich/Teilen) in der Waren-Reihe: bis zu 12 kleine
  /// Äpfel (höchstens 44 breit, Abstand 4) in der Bildfläche, Zahl auf dem
  /// Preisschild; das Raster (`StapelRaster.planen`) verkleinert die Kante,
  /// wenn die Äpfel sonst nicht in die Fläche passen.
  static const double stapelApfel = 44;
  static const double stapelApfelGap = 4;
  static const int stapelAepfelMax = 12;

  /// Tap-Fläche der Stapel-Karten im Stapel-Vergleich (Issue #7: erst den
  /// größeren Stapel antippen, dann die Zahl): Der unsichtbare Rahmen um
  /// die Karte ist mindestens so breit und hoch wie das Touch-Minimum
  /// [touchMin], damit auch ein kleiner Stapel (3 Äpfel) sicher zu treffen
  /// ist; am sichtbaren Layout ändert die Fläche nichts.
  static const double marktStapelTrefferflaecheMin = touchMin;

  /// Bildverhältnis (Breite / Höhe) der Stapel-Karten in der Waren-Reihe des
  /// Stapel-Vergleichs – derselbe Wert, mit dem `WarenRegal` die Karten
  /// des Teilens und Zählens plant.
  static const double marktStapelVerhaeltnis = 1.2;

  /// Wackeln der Tisch-Karte nach einem falschen Betrag (0,48 s, wie die
  /// Kristalle der Schatzsuche).
  static const Duration marktWobbleDauer = Duration(milliseconds: 480);

  // –– Rechen-Duell (07_rechen_duell) ––

  /// Liga-Badge in der Kopfleiste: so hoch wie die Zähler-Pille (60), Medaille
  /// 40 breit (Bild 512 × 640); die Touch-Fläche ist der runde Knopf (72).
  static const double ligaBadgeHoehe = 60;
  static const double ligaBadgeMedaille = 40;

  /// Spielerkarten („Du“, „Funki“): 24 über der Kopfleiste, 34 außen, 16
  /// zwischen den Karten und dem „VS“; Karte mit Innenabstand 14/18, Avatar-
  /// Kreis 66 (Wizzy 60 breit, 10 nach unten; Drache 66 breit, 12 nach unten),
  /// 12 zum Text; Name → Sterne 4, fünf Sterne à 28 (Abstand 4).
  static const double duellKartenOben = 24;
  static const double duellKartenAussen = 34;
  static const double duellKartenGap = 16;
  static const double duellKartePaddingVertikal = 14;
  static const double duellKartePaddingHorizontal = 18;
  static const double duellKarteGap = 12;
  static const double duellAvatar = 66;
  static const double duellAvatarWizzy = 60;
  static const double duellAvatarWizzyOben = 10;
  static const double duellAvatarDrache = 66;
  static const double duellAvatarDracheOben = 12;
  static const double duellNameSterneGap = 4;
  static const double duellSterne = 28;

  /// Serie- und Punkte-Badges unter den Karten: 20 darunter, 14 zwischen
  /// ihnen (Höhe 52 wie jede Badge, Flamme 28 breit).
  static const double duellBadgesOben = 20;
  static const double duellBadgesGap = 14;
  static const double duellSerieFlamme = 28;
  static const double duellSerieRand = 5;

  /// Arena (nimmt den Rest zwischen Badges und Spruch-Band): Funki 340 breit
  /// (Bild 512 × 498) bei 230 von links, 120 von oben; seine Sprechblase
  /// (Radius 26, Innenabstand 12/20, Unterrand 5) bei 520 von links, 80 von
  /// oben, höchstens 8 vom rechten Rand. Der Hinweis nach einer falschen
  /// Antwort steht mittig über der Arena.
  static const double duellDracheLinks = 230;
  static const double duellDracheOben = 120;
  static const double duellDracheBreite = 340;
  static const double duellBlaseLinks = 520;
  static const double duellBlaseOben = 80;
  static const double duellBlaseRechts = 8;
  static const double duellBlaseRadius = 26;
  static const double duellBlasePaddingVertikal = 12;
  static const double duellBlasePaddingHorizontal = 20;
  static const double duellBlaseRand = 5;
  static const double duellHinweisOben = 16;

  /// Spruch-Band → Antwort-Blasen 36, Blasen → unterer Rand 64; die Blasen
  /// (128 hoch, Abstand 18, 40 außen) wie im Mathe-Markt.
  static const double duellBandAbstand = 36;
  static const double duellUnten = 64;

  // –– Ligen (08_ligen) ––

  /// Funki über den Liga-Karten (`drache_freut`, Bild 512 × 498): 10 unter
  /// der Kopfleiste, 220 hoch, mittig.
  static const double ligenDracheOben = 10;
  static const double ligenDracheHoehe = 220;

  /// Liga-Karten unter Funki (Gold → Silber → Bronze → Holz): 10 darüber,
  /// 40 außen, 22 zwischen den Karten; Karte mit Innenabstand 22/30 und 24
  /// zwischen Medaille, Text und Knopf.
  static const double ligenKartenOben = 10;
  static const double ligenKartenAussen = 40;
  static const double ligenKarteGap = 22;
  static const double ligenKartePaddingVertikal = 22;
  static const double ligenKartePaddingHorizontal = 30;
  static const double ligenKarteInhaltGap = 24;

  /// Medaille (`liga_*.png`, 512 × 640): 110 breit in der aktuellen Liga,
  /// 90 in den anderen; gesperrte Karten (und ihre Medaille) mit 60 % Deckkraft.
  static const double ligenMedaille = 90;
  static const double ligenMedailleAktuell = 110;
  static const double ligenGesperrtDeckkraft = 0.6;

  /// Gelb-Ring der aktuellen Karte: 6 dp Ring, 6 dp Gelb-Dunkel-Unterrand mit
  /// 6 dp Ausdehnung, weicher Schatten (18 / 34, Tinte 25 %).
  static const double ligenKarteRing = 6;

  /// Sieg-Kreise der aktuellen Liga (3 Siege bis zum Aufstieg): 10 unter dem
  /// Namen, Kreise 44 mit 8 Lücke, Haken 24; „Siege“ 8 daneben.
  static const double ligenSiegeOben = 10;
  static const double ligenSiegKreis = 44;
  static const double ligenSiegKreisGap = 8;
  static const double ligenSiegHaken = 24;
  static const double ligenSiegeTextGap = 8;

  /// Status unter dem Namen der übrigen Ligen („Noch gesperrt“,
  /// „Urkunde geschafft!“): 6 dp Abstand.
  static const double ligenStatusOben = 6;

  /// Knopf „Spielen“ der aktuellen Liga: 84 hoch (Touch-Ziel nie unter 72),
  /// 30 Innenabstand, Fredoka 700/30.
  static const double ligenKnopfHoehe = 84;
  static const double ligenKnopfInnen = 30;

  /// Wizzy-Sprechblase unten: Wizzy 140 hoch, 50 vom unteren Rand.
  static const double ligenWizzyHoehe = 140;
  static const double ligenUnten = 50;

  // –– Eltern-Bereich (11_eltern) ––

  /// Sheet: Radius oben 48 ([BilderbuchRadien.overlay]), Innenabstand
  /// 20 oben, 44 seitlich, 54 unten (plus Systemrand unten).
  static const double elternPaddingOben = 20;
  static const double elternPaddingHorizontal = 44;
  static const double elternPaddingUnten = 54;

  /// Griff: 90 breit, 10 hoch, 26 darunter; Titelzeile 52 hoch (Badge),
  /// 14 zwischen Titel und Badge.
  static const double elternGriffBreite = 90;
  static const double elternGriffHoehe = 10;
  static const double elternGriffUnten = 26;
  static const double elternTitelGap = 14;

  /// Badge „langer Druck auf 🔊“ (52 hoch wie jede Badge): Lautsprecher 26.
  static const double elternBadgeIcon = 26;

  /// Abschnitts-Überschriften („Lautstärke“, „Sticker-Welt“): Nunito 800/24
  /// in Tinte 2.
  static const double elternLabelOben = 30;
  static const double elternLabelUnten = 14;

  /// Preset-Segmente: Innenabstand 24, 18 zwischen den beiden, 6 dp
  /// Unterrand in Lila-Dunkel (aktiv); Titel → Erklärung 4.
  static const double elternSegmentGap = 18;
  static const double elternSegmentPadding = 24;
  static const double elternSegmentRand = 6;
  static const double elternSegmentTextOben = 4;

  /// Regler („Musik“, „Effekte“): Beschriftung 150 breit, 18 Lücke, Bahn
  /// 18 hoch, Daumen 40. Die Zeile ist ein Touch-Ziel von 72 dp Höhe mit
  /// mittiger Bahn – im Entwurf sind die Zeilen 33 hoch (der Daumen ragt
  /// heraus), zwei 72-dp-Flächen brauchen dort aber Platz: 8 unter den
  /// Segmenten, 4 zwischen den Reglern, 16,5 bis zur nächsten Überschrift
  /// (das Bild hält den Abstand Daumen → Nachbar wie im Entwurf).
  static const double elternReglerLabel = 150;
  static const double elternReglerGap = 18;
  static const double elternReglerBahnHoehe = 18;
  static const double elternReglerDaumen = 40;
  static const double elternReglerOben = 8;
  static const double elternReglerZwischen = 4;
  static const double elternReglerUnten = 16.5;
  static const double elternReglerDaumenSchatten = 3;
  static const double elternReglerDaumenWeich = 8;

  /// Sticker-Welt-Karten: Innenabstand 18, Sticker 80 breit, 12 zum Text,
  /// 18 zwischen den Karten; die gewählte trägt einen 5-dp-Ring in Pink.
  /// Darunter steht die Bestätigungszeile „Die Sticker deines Kindes bleiben
  /// erhalten.“ (Issue #38 AP4, Fließtext ≥ 16 sp).
  static const double elternWeltLabelOben = 36;
  static const double elternWeltKartePadding = 18;
  static const double elternWeltSticker = 80;
  static const double elternWeltGap = 12;
  static const double elternWeltKartenGap = 18;
  static const double elternWeltRing = 5;
  static const double elternWeltHinweisOben = 13;
  static const double elternWeltHinweisUnten = 17;
  static const double elternWeltHinweisIcon = 22;
  static const double elternWeltHinweisGap = 8;
  static const double elternFliesstextMin = 16;

  /// Stufen-Knöpfe „Stufe 1“ bis „Stufe 4“ unter den Karten des Rechen-Starts
  /// (Issue #8 AP2), nur bei gewählter Grundschule: Zeile 13 unter den Karten
  /// (wie die Bestätigungszeile unter den Sticker-Welt-Karten) – links die
  /// Beschriftung „Stufe“ (150 breit, 18 Lücke, wie die Reglerzeilen
  /// [elternReglerLabel]/[elternReglerGap]), rechts vier gleich breite Knöpfe
  /// mit 8 zwischeneinander. Die Pille ist 56 hoch mit Rand 2, das Häkchen 18
  /// und 6 davor zum Text. Eltern bedienen sie: Wie die 72-dp-Reglerzeilen
  /// skalieren Pille, Rand und Häkchen nicht (Schrift mindestens 16 sp), und
  /// die Touch-Zeile ist [touchMin] hoch mit mittiger Pille – so bleibt das
  /// Touch-Ziel nie unter 72 dp.
  static const double elternStufeOben = 13;
  static const double elternStufeHoehe = 56;
  static const double elternStufeRand = 2;
  static const double elternStufeGap = 8;
  static const double elternStufeIcon = 18;
  static const double elternStufeIconGap = 6;

  /// Höchstmaße des Sheets (AP10: „Das Sheet lässt den Home-Screen sichtbar –
  /// Kopfleiste und Wizzys Begrüßung stehen frei über ihm“): Das Sheet reicht
  /// höchstens bis zur Unterkante einer sichtbaren Wizzy-Begrüßung, die
  /// innerhalb dieses Anteils der Bildschirmhöhe endet (Kopfbereich des
  /// Home-Screens). Seit Issue #8 AP2 (Stufen-Knöpfe) ist der Inhalt auf
  /// 600×960 dafür zu hoch – das Sheet scrollt dann innen, statt die Begrüßung
  /// zu verdecken. Begrüßungen weiter unten (Stickerbuch, Mathe-Markt,
  /// Ligen) begrenzen das Sheet nicht.
  static const double elternBegruessungBisAnteil = 0.4;

  /// Schritt der Bedienung ohne Regler (Bedienungshilfen: lauter/leiser).
  static const double elternReglerSchritt = 0.05;

  /// Sticker-Welt-Auswahl beim ersten Start (12_sticker_welten): 70 frei
  /// oben, Wizzy 190 hoch (die Wizzy-Zeile bringt ihren 34 seitlichen
  /// Innenabstand selbst, siehe [wizzyZeilePadding]); die Karten 40
  /// auseinander, 34 oben und 40 seitlich; innen 30/30/34, Radius 48.
  static const double weltenOben = 70;
  static const double weltenWizzyHoehe = 190;
  static const double weltenSeiten = 40;
  static const double weltenKartenOben = 34;
  static const double weltenKartenGap = 40;
  static const double weltKartePaddingOben = 30;
  static const double weltKartePaddingSeiten = 30;
  static const double weltKartePaddingUnten = 34;
  static const double weltSticker = 140;
  static const double weltStickerGap = 4;
  static const double weltTitelOben = 18;
  static const double weltKnopfGroesse = 80;
  static const double weltKnopfIcon = 38;
  static const double weltHinweisOben = 30;
  static const double weltKarteRand = 10;

  /// Weltwahl-Screen beim ersten Start (Issue #38 AP1, ohne Lesetext):
  /// Außenabstand ≥ 24, Kartenabstand ≥ 24, weißer Rahmen 6, Lautsprecher-Knopf
  /// oben rechts ≥ 72 dp, maximale Sticker-Dekodierbreite 512 px.
  static const double weltwahlAussen = 32;
  static const double weltwahlAbstand = 28;
  static const double weltwahlAbstandMin = 24;
  static const double weltwahlRahmen = 6;
  static const double weltwahlKartenPadding = 24;
  static const double weltwahlLautsprecher = 76;
  static const double weltwahlLautsprecherIcon = 38;
  static const double weltwahlKopfUnten = 20;
  static const double weltwahlMaxKartenBreiteHoch = 560;
  static const double weltwahlMaxKartenHoeheHoch = 420;
  static const double weltwahlQuerBreitenAnteil = 0.40;
  static const double weltwahlQuerHoehenAnteil = 0.58;
  static const int weltwahlStickerCacheMax = 512;

  /// Erwachsenen-Sperre (Issue #85, Entwurf Abschnitt 4–6): Der Dialog ist
  /// an Erwachsene gerichtet und folgt seinen eigenen, kleineren Maßen statt
  /// der 72-dp-Konvention der Kinder-Screens – unspektakulär, keine
  /// Spielanreize. Höchstens 400 breit, Inhalt scrollbar; Schloss 24,
  /// Schließen und Löschen je 48 × 48, Zifferntasten 72 hoch, Bestätigen 56.
  static const double sperreBreite = 400;
  static const double sperreAussen = 24;
  static const double sperreInnen = 20;
  static const double sperreLuecke = 12;
  static const double sperreSchloss = 24;
  static const double sperreIkonKnopf = 48;
  static const double sperreZifferHoehe = 72;
  static const double sperreZifferGap = 8;
  static const double sperreKnopfHoehe = 56;
  static const double sperreRand = 2;

  /// Schütteln des Anzeigefelds nach einer falschen Antwort: einmal, kurz.
  static const Duration sperreShakeDauer = Duration(milliseconds: 250);
  static const double sperreShakeAmplitude = 8;
  static const double sperreShakeSchwingungen = 2;

  /// Hinweis-Dialog beim Start (Issue #87 AP2, Entwurf Abschnitt 4–5): Karte
  /// min(70 % der Bildschirmbreite, 480) breit, Innenabstand 24, Radius 28,
  /// weicher Schatten; Illustration (Schatztruhe) 120; Abstände Illustration →
  /// Titel 20, Titel → Satz 12, Satz → Knopf 24. Der Knopf „Weiter“ ist 64
  /// hoch (Radius 18) über die volle Kartenbreite – seine Touch-Fläche ist
  /// konventionsgemäß [touchMin] hoch, der sichtbare Knopf sitzt darin mittig.
  /// Bewegung: Einblenden 250 ms (Karte Fade + Skala 0,92 → 1,0, Deckel
  /// 200 ms), Ausblenden 150 ms, Druck-Rückmeldung 0,97 in 100 ms. Wie der
  /// Sperren-Dialog in Entwurfsgröße (dp/sp), ohne Bilderbuch-Maßstab.
  static const double hinweisBreiteMax = 480;
  static const double hinweisBreitenAnteil = 0.70;
  static const double hinweisAussen = 24;
  static const double hinweisInnen = 24;
  static const double hinweisIllustration = 120;
  static const double hinweisTitelAbstand = 20;
  static const double hinweisTextAbstand = 12;
  static const double hinweisKnopfAbstand = 24;
  static const double hinweisKnopfHoehe = 64;
  static const Duration hinweisEinblenden = Duration(milliseconds: 250);
  static const Duration hinweisDeckelEinblenden = Duration(milliseconds: 200);
  static const Duration hinweisAusblenden = Duration(milliseconds: 150);
  static const double hinweisSkalaVon = 0.92;
  static const double hinweisDruckSkala = 0.97;
  static const Duration hinweisDruckDauer = Duration(milliseconds: 100);
}

/// Hartgeschaltete farbige Unterränder plus weiche Schatten – der
/// „Bonbon“-Look (kein Material-Schatten).
class BilderbuchSchatten {
  BilderbuchSchatten._();

  static const List<BoxShadow> karte = [
    BoxShadow(color: BilderbuchFarben.kartenRand, offset: Offset(0, 6)),
    BoxShadow(
      color: BilderbuchFarben.schattenWeich,
      offset: Offset(0, 14),
      blurRadius: 30,
    ),
  ];

  static const List<BoxShadow> rund = [
    BoxShadow(color: BilderbuchFarben.zaehlerRand, offset: Offset(0, 5)),
    BoxShadow(
      color: BilderbuchFarben.schattenWeich,
      offset: Offset(0, 10),
      blurRadius: 20,
    ),
  ];

  static const List<BoxShadow> zaehler = [
    BoxShadow(color: BilderbuchFarben.zaehlerRand, offset: Offset(0, 4)),
    BoxShadow(color: Color(0x1A2A1E5C), offset: Offset(0, 8), blurRadius: 18),
  ];

  static const List<BoxShadow> blase = [
    BoxShadow(color: BilderbuchFarben.kartenRand, offset: Offset(0, 5)),
    BoxShadow(
      color: BilderbuchFarben.schattenWeich,
      offset: Offset(0, 10),
      blurRadius: 24,
    ),
  ];

  static const List<BoxShadow> spruch = [
    BoxShadow(color: BilderbuchFarben.spruchRand, offset: Offset(0, 7)),
    BoxShadow(color: Color(0x332A1E5C), offset: Offset(0, 16), blurRadius: 34),
  ];

  static const List<BoxShadow> antwortBlase = [
    BoxShadow(color: BilderbuchFarben.spruchRand, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x332A1E5C), offset: Offset(0, 14), blurRadius: 26),
  ];

  /// Hinweis-Banner: weicher Schatten (Elevation 6) ohne Unterrand.
  static const List<BoxShadow> hinweisBanner = [
    BoxShadow(
      color: BilderbuchFarben.schattenWeich,
      offset: Offset(0, 6),
      blurRadius: 18,
    ),
  ];

  /// Karte des Hinweis-Dialogs beim Start (Issue #87 AP2): weicher Schatten
  /// (Schwarz 18 %, 24 weich) ohne Unterrand.
  static const List<BoxShadow> hinweisKarte = [
    BoxShadow(color: Color(0x2E000000), offset: Offset(0, 8), blurRadius: 24),
  ];

  static const List<BoxShadow> navPanel = [
    BoxShadow(color: Color(0x1A2A1E5C), offset: Offset(0, -10), blurRadius: 30),
  ];

  static const List<BoxShadow> navAktiv = [
    BoxShadow(color: BilderbuchFarben.lilaDunkel, offset: Offset(0, 7)),
  ];

  /// Bonbon-Knopf: farbiger Unterrand (8 dp) plus weicher Farbschatten.
  static List<BoxShadow> knopf(Color flaeche, Color rand) => [
    BoxShadow(color: rand, offset: const Offset(0, BilderbuchMasse.knopfRand)),
    BoxShadow(
      color: flaeche.withValues(alpha: 0.3),
      offset: const Offset(0, 14),
      blurRadius: 24,
    ),
  ];

  /// Home-Spielkarte: 10 dp Rand in der dunklen Karten-Farbe plus weicher
  /// Tint.
  static List<BoxShadow> spielkarte(Color rand) => [
    BoxShadow(color: rand, offset: const Offset(0, 10)),
    const BoxShadow(
      color: BilderbuchFarben.karteSchatten,
      offset: Offset(0, 18),
      blurRadius: 34,
    ),
  ];

  /// Buch-Seite (04_stickerbuch): 10 dp Unterrand in Sand plus weicher
  /// Schatten (Tinte 18 %).
  static const List<BoxShadow> buchSeite = [
    BoxShadow(
      color: BilderbuchFarben.buchSeiteRand,
      offset: Offset(0, BilderbuchMasse.buchSeiteRand),
    ),
    BoxShadow(
      color: BilderbuchFarben.slotAktuellSchatten,
      offset: Offset(0, 20),
      blurRadius: 40,
    ),
  ];

  /// Aktueller Slot: 6 dp Gelb-Ring, 6 dp Gelb-Dunkel-Unterrand mit 6 dp
  /// Ausdehnung, weicher Schatten (Tinte 18 %) – im Maßstab [skala].
  ///
  /// Flutter malt die Schatten in Listen-Reihenfolge (der erste ganz hinten),
  /// CSS umgekehrt (der erste ganz vorn). Die Liste ist daher gegenüber dem
  /// Entwurf (`0 0 0 6px Gelb, 0 6px 0 6px Gelb-Dunkel, 0 14px 30px …`)
  /// gedreht: weicher Schatten, Gelb-Dunkel, Gelb-Ring zuoberst – sonst liegt
  /// Gelb-Dunkel über dem ganzen Ring und nur die Unterkante bleibt Gelb.
  static List<BoxShadow> buchSlotAktuell(double skala) => [
    BoxShadow(
      color: BilderbuchFarben.slotAktuellSchatten,
      offset: Offset(0, 14 * skala),
      blurRadius: 30 * skala,
    ),
    BoxShadow(
      color: BilderbuchFarben.gelbDunkel,
      offset: Offset(0, 6 * skala),
      spreadRadius: 6 * skala,
    ),
    BoxShadow(color: BilderbuchFarben.gelb, spreadRadius: 6 * skala),
  ];

  /// Reiter der Buch-Reiter-Leiste: 5 dp Unterrand in Lila-Dunkel (aktiv)
  /// bzw. Kartenrand (inaktiv).
  static const List<BoxShadow> buchReiterAktiv = [
    BoxShadow(
      color: BilderbuchFarben.lilaDunkel,
      offset: Offset(0, BilderbuchMasse.buchReiterRand),
    ),
  ];
  static const List<BoxShadow> buchReiter = [
    BoxShadow(
      color: BilderbuchFarben.kartenRand,
      offset: Offset(0, BilderbuchMasse.buchReiterRand),
    ),
  ];

  /// Play-Knopf des aktuellen Slots: 5 dp Unterrand in Mint-Dunkel.
  static const List<BoxShadow> buchPlay = [
    BoxShadow(
      color: BilderbuchFarben.mintDunkel,
      offset: Offset(0, BilderbuchMasse.buchSlotPlayRand),
    ),
  ];

  /// Liga-Badge der Kopfleiste (07_rechen_duell): 4 dp Unterrand wie die
  /// Zähler-Pille, ohne weichen Schatten.
  static const List<BoxShadow> ligaBadge = [
    BoxShadow(
      color: BilderbuchFarben.zaehlerRand,
      offset: Offset(0, BilderbuchMasse.zaehlerRand),
    ),
  ];

  /// Serie-Badge („3 richtig · ×2“): 5 dp Unterrand in Serie-Dunkel – im
  /// Maßstab [skala].
  static List<BoxShadow> serieBadge(double skala) => [
    BoxShadow(
      color: BilderbuchFarben.serieRand,
      offset: Offset(0, BilderbuchMasse.duellSerieRand * skala),
    ),
  ];

  /// Funkis Sprechblase: 5 dp Unterrand in Kartenrand – im Maßstab [skala].
  static List<BoxShadow> dracheBlase(double skala) => [
    BoxShadow(
      color: BilderbuchFarben.kartenRand,
      offset: Offset(0, BilderbuchMasse.duellBlaseRand * skala),
    ),
  ];

  /// Liga-Karte der aktuellen Liga (08_ligen): 6 dp Gelb-Ring, 6 dp
  /// Gelb-Dunkel-Unterrand mit 6 dp Ausdehnung, weicher Schatten (Tinte
  /// 25 %) – im Maßstab [skala]. Wie bei [buchSlotAktuell] ist die Liste
  /// gegenüber dem Entwurf gedreht (weicher Schatten, Gelb-Dunkel, Ring
  /// zuoberst), damit Flutter den Ring nicht unter Gelb-Dunkel legt.
  static List<BoxShadow> ligenAktuell(double skala) => [
    BoxShadow(
      color: BilderbuchFarben.karteSchatten,
      offset: Offset(0, 18 * skala),
      blurRadius: 34 * skala,
    ),
    BoxShadow(
      color: BilderbuchFarben.gelbDunkel,
      offset: Offset(0, 6 * skala),
      spreadRadius: 6 * skala,
    ),
    BoxShadow(
      color: BilderbuchFarben.gelb,
      spreadRadius: BilderbuchMasse.ligenKarteRing * skala,
    ),
  ];

  /// Eltern-Bereich (11_eltern): aktives Preset-Segment mit 6 dp Unterrand in
  /// Lila-Dunkel; Daumen der Regler mit weichem Schatten (Tinte 30 %, 3 dp
  /// versetzt, 8 weich); die gewählte Sticker-Welt-Karte mit 5-dp-Ring in
  /// [ring] – jeweils im Maßstab [skala].
  static List<BoxShadow> elternSegmentAktiv(double skala) => [
    BoxShadow(
      color: BilderbuchFarben.lilaDunkel,
      offset: Offset(0, BilderbuchMasse.elternSegmentRand * skala),
    ),
  ];

  static List<BoxShadow> reglerDaumen(double skala) => [
    BoxShadow(
      color: BilderbuchFarben.reglerDaumenSchatten,
      offset: Offset(0, BilderbuchMasse.elternReglerDaumenSchatten * skala),
      blurRadius: BilderbuchMasse.elternReglerDaumenWeich * skala,
    ),
  ];

  static List<BoxShadow> elternWeltRing(Color ring, double skala) => [
    BoxShadow(
      color: ring,
      spreadRadius: BilderbuchMasse.elternWeltRing * skala,
    ),
  ];

  /// Welt-Karte (12_sticker_welten): 10 dp Unterrand in [rand] plus weicher
  /// Schatten (Tinte 20 %, 20 versetzt, 40 weich).
  static List<BoxShadow> weltKarte(Color rand, double skala) => [
    BoxShadow(
      color: rand,
      offset: Offset(0, BilderbuchMasse.weltKarteRand * skala),
    ),
    BoxShadow(
      color: BilderbuchFarben.weltKartenSchatten,
      offset: Offset(0, 20 * skala),
      blurRadius: 40 * skala,
    ),
  ];

  /// Runder Pfeil-Knopf der Welt-Karte: 6 dp Unterrand (Schwarz 15 %).
  static List<BoxShadow> weltKnopf(double skala) => [
    BoxShadow(
      color: BilderbuchFarben.weltKnopfSchatten,
      offset: Offset(0, 6 * skala),
    ),
  ];
}

/// Schriften: Fredoka für Überschriften, Zahlen und Knöpfe (500/600/700),
/// Nunito für Fließtext und Sprechblasen (600/700/800). Die Familien sind in
/// `pubspec.yaml` eingebunden.
///
/// Jeder Stil legt Zeilenhöhe und Laufweite ausdrücklich fest: Die Bausteine
/// mischen ihre Stile mit dem Standard-Textstil des jeweils gesetzten Theme
/// (`Text` erbt), damit bleiben Maße wie Kartenhöhen unabhängig davon, ob die
/// App mit [AppTheme.bilderbuch] oder (in Tests) mit einem anderen Theme
/// läuft – nichts läuft nur wegen der Ersatzschrift-Metriken über.
class BilderbuchSchrift {
  BilderbuchSchrift._();

  static const String fredoka = 'Fredoka';
  static const String nunito = 'Nunito';

  /// Zeilenhöhe aller einzeiligen Stile (Pillen, Knöpfe, Titel).
  static const double _zeile = 1.3;

  /// Screen-Titel in der Kopfleiste.
  static const TextStyle titel = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 40,
    letterSpacing: 0.2,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );

  /// Zähler- und Stufen-Pille.
  static const TextStyle zaehler = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 28,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );

  /// Titel einer Home-Spielkarte (ohne Schatten, z. B. als Theme-Headline).
  static const TextStyle kartenTitelFlach = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 36,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.karte,
  );

  /// Titel einer Home-Spielkarte (mit weichem Textschatten).
  static const TextStyle kartenTitel = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 36,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.karte,
    shadows: [Shadow(color: Color(0x26000000), offset: Offset(0, 3))],
  );

  /// Fortschritts-Zähler der Home-Spielkarte.
  static const TextStyle kartenZaehler = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 24,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.karte,
  );

  /// Bonbon-Knopf.
  static const TextStyle knopf = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 34,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.karte,
  );

  /// Text auf gelbem Knopf.
  static const TextStyle knopfGelb = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 34,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.gelbText,
  );

  /// Text auf weißem Knopf.
  static const TextStyle knopfWeiss = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 34,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.lilaDunkel,
  );

  /// Wizzy-Sprechblase.
  static const TextStyle blase = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w800,
    fontSize: 26,
    letterSpacing: 0,
    height: 1.25,
    color: BilderbuchFarben.ink,
  );

  /// Spruch-Band.
  static const TextStyle spruch = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 76,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );

  /// Lücke im Spruch-Band.
  static const TextStyle frage = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 60,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.lila,
  );

  /// Antwort auf Kristallen (Weiß mit Schatten) und auf Blasen.
  static const TextStyle antwort = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 52,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.karte,
    shadows: [Shadow(color: Color(0x38000000), offset: Offset(0, 3))],
  );
  static const TextStyle antwortBlase = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 52,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );

  /// Reiter der unteren Navigation (inaktiv/aktiv).
  static const TextStyle nav = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 30,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink2,
  );
  static const TextStyle navAktiv = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 30,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.karte,
  );

  /// Kleine Badge-Pille („3 / 6“).
  static const TextStyle badge = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 26,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );

  /// Badge auf Gelb („+1“) und auf Lila-Hell („Teil n von 3“).
  static const TextStyle badgeGelb = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 26,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.badgeGelbText,
  );
  static const TextStyle badgeLila = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 26,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.lilaDunkel,
  );

  /// Fortschritts-Karte des Puzzles („Sticker 2 · Teil 2 von 3“).
  static const TextStyle fortschritt = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 28,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );

  /// Belohnung (03_puzzle_geschafft): Titel in Lila-Dunkel, Text in Tinte-2.
  static const TextStyle belohnungTitel = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 52,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.lilaDunkel,
  );
  static const TextStyle belohnungText = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 30,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink2,
  );

  /// Fließtext.
  static const TextStyle text = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w700,
    fontSize: 20,
    letterSpacing: 0,
    height: 1.3,
    color: BilderbuchFarben.ink,
  );
  static const TextStyle textKlein = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w600,
    fontSize: 16,
    letterSpacing: 0,
    height: 1.3,
    color: BilderbuchFarben.ink2,
  );

  /// Stickerbuch (04_stickerbuch): Titel der Buch-Seite („Puzzle-Sticker“),
  /// Zähler der Seite („2 / 5“) und die Reiter (inaktiv/aktiv).
  static const TextStyle buchTitel = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 32,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );
  static const TextStyle buchZaehler = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 24,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );
  static const TextStyle buchReiter = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 26,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink2,
  );
  static const TextStyle buchReiterAktiv = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 26,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.karte,
  );

  /// Abschluss-Feier (10_buch_voll): Titel „Buch voll!“ in Weiß mit weichem
  /// Schatten (Fredoka 700/64), Zeile darunter in Lila-Hell (Nunito 800/28).
  static const TextStyle feierTitel = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 64,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.karte,
    shadows: [
      Shadow(color: BilderbuchFarben.feierTitelSchatten, offset: Offset(0, 5)),
    ],
  );
  static const TextStyle feierText = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w800,
    fontSize: 28,
    letterSpacing: 0,
    height: 1.36,
    color: BilderbuchFarben.feierText,
  );

  /// Lob-Band der Schatzsuche („Super! Die Truhe ist offen!“) anstelle des
  /// Spruch-Bands, Fredoka 700/52 in Lila-Dunkel.
  static const TextStyle lob = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 52,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.lilaDunkel,
  );

  /// Hinweis unter einer falschen Antwort („Fast! Probier es nochmal.“) in
  /// der Badge-Zeile: Badge-Schrift in Orange.
  static const TextStyle hinweis = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 26,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.orange,
  );

  /// Mathe-Markt (06_mathe_markt): Preisschild unter einer Ware – Fredoka
  /// 700/30 Tinte, Zeilenhöhe 1,2 (Schild 44 hoch: 36 Zeile + 8 Innenabstand).
  static const TextStyle preisSchild = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 30,
    letterSpacing: 0,
    height: 1.2,
    color: BilderbuchFarben.ink,
  );

  /// Summe auf dem Tisch („13 €“): Fredoka 700/76 in Mint-Dunkel.
  static const TextStyle tischSumme = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 76,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.mintDunkel,
  );

  /// Zeile über der Summe („Auf dem Tisch“, „Wechselgeld“): Nunito 800/22
  /// in Tinte-2; nach einem falschen Betrag steht dort der Hinweis in Orange.
  static const TextStyle tischZeile = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w800,
    fontSize: 22,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink2,
  );
  static const TextStyle tischHinweis = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w800,
    fontSize: 22,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.orange,
  );

  /// Hinweis-Banner der Mathe-Spiele (Issue 86): Fredoka 600/22 in Braun,
  /// zentriert, höchstens zwei Zeilen – ein kurzer Satz neben der
  /// Glühbirne, damit ihn auch Nichtleser einordnen.
  static const TextStyle hinweisBanner = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 22,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.hinweisBannerText,
  );

  /// Wort in der Bildfläche einer Stapel-Karte ohne Grafik („Tüten“):
  /// Fredoka 600/40 in Tinte-2.
  static const TextStyle stapelWort = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 40,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink2,
  );

  /// Wert auf den Fallback-Scheinen ab 50 € (kein Asset): Fredoka 700/40,
  /// weiß auf dem dunklen 500er, sonst Tinte (`euroScheinText`).
  static const TextStyle euroSchein = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 40,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.karte,
  );
  static const TextStyle euroScheinText = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 40,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );

  /// Rechen-Duell (07_rechen_duell): Name in der Spielerkarte („Du“,
  /// „Funki“) in Fredoka 700/26 Tinte, „VS“ zwischen den Karten in Fredoka
  /// 700/30 Weiß, Funkis Sprechblase („Hmm … 6 mal 4 …“) in Nunito 800/24
  /// Tinte.
  static const TextStyle duellName = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 26,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );
  static const TextStyle duellVs = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 30,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.karte,
  );
  static const TextStyle dracheBlase = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w800,
    fontSize: 24,
    letterSpacing: 0,
    height: 1.25,
    color: BilderbuchFarben.ink,
  );

  /// Ligen (08_ligen): Name der Liga – Fredoka 700/32 Tinte, in der
  /// aktuellen Liga 38.
  static const TextStyle ligaName = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 32,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );
  static const TextStyle ligaNameAktuell = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 38,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );

  /// Status der Liga-Karten („Noch gesperrt“, „Siege“) – Nunito 800/22 in
  /// Tinte 2; „Urkunde geschafft!“ in Mint-Dunkel.
  static const TextStyle ligaStatus = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w800,
    fontSize: 22,
    letterSpacing: 0,
    height: 1.3,
    color: BilderbuchFarben.ink2,
  );
  static const TextStyle ligaStatusGeschafft = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w800,
    fontSize: 22,
    letterSpacing: 0,
    height: 1.3,
    color: BilderbuchFarben.mintDunkel,
  );

  /// Knopf „Spielen“ der aktuellen Liga – Fredoka 700/30 wie der Bonbon-Knopf,
  /// nur kleiner.
  static const TextStyle ligaKnopf = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 30,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.karte,
  );

  /// Rundenende (09_rundenende): Titel „Runde geschafft!“ in Lila-Dunkel
  /// (Fredoka 700/54), die Zeile darunter (Duell: „5 : 2 gegen den
  /// Drachen“) in Nunito 800/26 Tinte, „Neuer Sticker“ in Nunito 800/22
  /// Tinte-2, der Sticker-Name in Fredoka 700/28 Tinte.
  static const TextStyle rundenEndeTitel = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 54,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.lilaDunkel,
  );
  static const TextStyle rundenEndeZeile = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w800,
    fontSize: 26,
    letterSpacing: 0,
    height: 1.25,
    color: BilderbuchFarben.ink,
  );
  static const TextStyle rundenEndeStickerLabel = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w800,
    fontSize: 22,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink2,
  );

  /// Name des neuen Stickers. Fredoka 700/28 (statt 32, Issue #4): Seit die
  /// Motiv-Namen der Welten neben der Grafik stehen („Schmuckkästchen“,
  /// „Feuerwehrauto“), muss der längste Name rechts neben dem 110 breiten
  /// Bild in der 420 breiten Sticker-Karte einzeilig passen – 252 dp Raum
  /// bei Fredoka 700/28: „Schmuckkästchen“ ist 225 breit, bei 32 wären es
  /// 257 (Umbruch). Keine Ellipse, kein Umbruch (Entwurf Issue #4, Abschnitt 5).
  static const TextStyle rundenEndeStickerName = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 28,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );

  /// Aufstieg des Duells („Aufstieg zur Bronze-Liga!“, „Neue Urkunde: …“)
  /// und die Detail-Zeile („90 Punkte“) – Fredoka 700/28 Lila-Dunkel,
  /// Fredoka 600/24 bzw. Nunito 800/22 in Tinte-2.
  static const TextStyle rundenEndeAufstieg = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 28,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.lilaDunkel,
  );
  static const TextStyle rundenEndeUrkunde = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 24,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );
  static const TextStyle rundenEndeDetail = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w800,
    fontSize: 22,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink2,
  );

  /// Eltern-Bereich (11_eltern): Abschnitts-Überschriften („Lautstärke“,
  /// „Sticker-Welt“) in Nunito 800/24 Tinte 2; Regler-Beschriftung („Musik“,
  /// „Effekte“) ebenso in Tinte; Segment-Titel („Standard“) Fredoka 700/30,
  /// Segment-Erklärung Nunito 700/21 – beide in Weiß (aktiv) bzw. Tinte;
  /// Sticker-Welt („Prinzessinnen“) Fredoka 700/28 Tinte; Badge „langer
  /// Druck auf 🔊“ Fredoka 600/22 Tinte 2. Zeilenhöhe 1,3 wie die übrigen
  /// Zeilen des Stils.
  static const TextStyle elternLabel = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w800,
    fontSize: 24,
    letterSpacing: 0,
    height: 1.3,
    color: BilderbuchFarben.ink2,
  );
  static const TextStyle elternReglerLabel = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w800,
    fontSize: 24,
    letterSpacing: 0,
    height: 1.3,
    color: BilderbuchFarben.ink,
  );
  static const TextStyle elternSegmentTitel = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 30,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.karte,
  );
  static const TextStyle elternSegmentText = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w700,
    fontSize: 21,
    letterSpacing: 0,
    height: 1.3,
    color: BilderbuchFarben.karte,
  );
  static const TextStyle elternWelt = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 28,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );
  static const TextStyle elternWeltHinweis = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w700,
    fontSize: 21,
    letterSpacing: 0,
    height: 1.25,
    color: BilderbuchFarben.ink2,
  );
  static const TextStyle elternBadge = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 22,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink2,
  );

  /// Stufen-Knöpfe „Stufe 1“ … „Stufe 4“ (Issue #8 AP2): Fredoka 600/16 –
  /// halbfett wie die Badge des Sheets, unskaliert (Erwachsenen-Bedienelement,
  /// nie unter 16 sp). Die Farbe setzt der Knopf (weiß gewählt, Lila sonst).
  static const TextStyle elternStufe = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 16,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.karte,
  );

  /// Erwachsenen-Sperre (Issue #85, Entwurf Abschnitt 5): Titel Fredoka
  /// 600/22 in Tinte, Hinweis Nunito 700/15 in Tinte 2, Aufgabe Fredoka
  /// 700/36, Antwort Fredoka 600/32, Ziffern Fredoka 600/26, „Bestätigen“
  /// Fredoka 700/17 – alles in Entwurfsgröße (sp), ohne Skalierung durch den
  /// Bilderbuch-Maßstab: Der Dialog richtet sich an Erwachsene.
  static const TextStyle sperreTitel = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 22,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );
  static const TextStyle sperreHinweis = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w700,
    fontSize: 15,
    letterSpacing: 0,
    height: 1.35,
    color: BilderbuchFarben.ink2,
  );
  static const TextStyle sperreAufgabe = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 36,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );
  static const TextStyle sperreAntwort = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 32,
    letterSpacing: 2,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );
  static const TextStyle sperreZiffer = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w600,
    fontSize: 26,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );
  static const TextStyle sperreKnopf = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 17,
    letterSpacing: 0,
    height: _zeile,
  );

  /// Hinweis-Dialog beim Start (Issue #87 AP2, Entwurf Abschnitt 5): Titel
  /// „Oh, hoppla!“ Fredoka 700/30 in Braun, der Satz Nunito 700/20 mit
  /// Zeilenhöhe 1,4 in Braun 2, Knopf „Weiter“ Fredoka 700/24 in
  /// Dunkelbraun – in Entwurfsgröße (sp), zentriert.
  static const TextStyle hinweisTitel = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 30,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.hinweisTitel,
  );
  static const TextStyle hinweisText = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w700,
    fontSize: 20,
    letterSpacing: 0,
    height: 1.4,
    color: BilderbuchFarben.hinweisText,
  );
  static const TextStyle hinweisKnopf = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 24,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.hinweisKnopfText,
  );

  /// Titel der Sticker-Welt-Karte (12_sticker_welten): Fredoka 700/44, weiß,
  /// mit weichem Textschatten wie die Home-Karten.
  static const TextStyle weltTitel = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 44,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.karte,
    shadows: [
      Shadow(color: BilderbuchFarben.weltTitelSchatten, offset: Offset(0, 3)),
    ],
  );

  /// Hinweis unter den Welt-Karten („Später änderbar unter „Für Eltern““):
  /// Nunito 800/24 in Tinte 2.
  static const TextStyle weltHinweis = TextStyle(
    fontFamily: nunito,
    fontWeight: FontWeight.w800,
    fontSize: 24,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink2,
  );

  /// Name des Stickers im vollständigen Slot der Mathe-Reiter des
  /// Stickerbuchs („Funkel-Juwel“, „Sternen-Krone“ …): Fredoka 700/22 in
  /// Tinte, wie der Sticker-Name des Rundenendes in klein.
  static const TextStyle buchSlotName = TextStyle(
    fontFamily: fredoka,
    fontWeight: FontWeight.w700,
    fontSize: 22,
    letterSpacing: 0,
    height: _zeile,
    color: BilderbuchFarben.ink,
  );
}

/// Pfade der Grafiken in `assets/ui/` (Konvention „Grafiken“) – zentral, damit
/// Screens keine Dateinamen wiederholen.
class BilderbuchAssets {
  BilderbuchAssets._();

  static const String wizzy = 'assets/ui/wizzy.png';
  static const String wizzyJubel = 'assets/ui/wizzy_jubel.png';
  static const String drache = 'assets/ui/drache.png';
  static const String dracheDenkt = 'assets/ui/drache_denkt.png';
  static const String dracheFreut = 'assets/ui/drache_freut.png';

  static const String bgWiese = 'assets/ui/bg_wiese.png';
  static const String bgKarte = 'assets/ui/bg_karte.png';
  static const String bgArena = 'assets/ui/bg_arena.png';
  static const String bgMarkt = 'assets/ui/bg_markt.png';

  /// Geschlossene Truhe der Schatzkarte; `truheOffen` nur noch für die
  /// Startseite. Die offene Truhe der Karte stapelt seit Issue #11 AP1 vier
  /// Ebenen (Quellen `docs/design/quellen/truhe/`, 640 × 672 bzw. 720 × 720):
  /// Lichtstrahlen hinter der Truhe, offener Deckel, Schatz (Münzen und
  /// Edelsteine), Kiste vorne; `edelstein` (256 × 256) ist der fliegende
  /// Edelstein des Edelsteinflugs (Issue #11 AP2).
  static const String truhe = 'assets/ui/truhe.png';
  static const String truheOffen = 'assets/ui/truhe_offen.png';
  static const String truheStrahlen = 'assets/ui/truhe_strahlen.png';
  static const String truheDeckelOffen = 'assets/ui/truhe_deckel_offen.png';
  static const String truheSchatz = 'assets/ui/truhe_schatz.png';
  static const String truheKoerper = 'assets/ui/truhe_koerper.png';
  static const String edelstein = 'assets/ui/edelstein.png';
  static const String ligaHolz = 'assets/ui/liga_holz.png';
  static const String ligaBronze = 'assets/ui/liga_bronze.png';
  static const String ligaSilber = 'assets/ui/liga_silber.png';
  static const String ligaGold = 'assets/ui/liga_gold.png';
  static const String kristallLila = 'assets/ui/kristall_lila.png';
  static const String kristallMint = 'assets/ui/kristall_mint.png';
  static const String kristallGelb = 'assets/ui/kristall_gelb.png';
  static const String kristallPink = 'assets/ui/kristall_pink.png';
  static const String stern = 'assets/ui/stern.png';
  static const String sternLeer = 'assets/ui/stern_leer.png';
  static const String flamme = 'assets/ui/flamme.png';
  static const String muenze = 'assets/ui/muenze.png';
  static const String markise = 'assets/ui/markise.png';
  static const String puzzleteil = 'assets/ui/puzzleteil.png';
  static const String apfel = 'assets/ui/apfel.png';
  static const String ball = 'assets/ui/ball.png';
  static const String buch = 'assets/ui/buch.png';
  static const String schatzkarte = 'assets/ui/schatzkarte.png';
  static const String stickerStern = 'assets/ui/sticker_stern.png';
  static const String stickerHerz = 'assets/ui/sticker_herz.png';
  static const String stickerBlume = 'assets/ui/sticker_blume.png';
  static const String stickerKrone = 'assets/ui/sticker_krone.png';
  static const String stickerBallon = 'assets/ui/sticker_ballon.png';
  static const String schein5 = 'assets/ui/schein_5.png';
  static const String schein10 = 'assets/ui/schein_10.png';
  static const String schein20 = 'assets/ui/schein_20.png';
  static const String schein50 = 'assets/ui/schein_50.png';
  static const String schein100 = 'assets/ui/schein_100.png';
  static const String schein200 = 'assets/ui/schein_200.png';
  static const String schein500 = 'assets/ui/schein_500.png';
  static const String stickerEinhorn = 'assets/ui/sticker_einhorn.png';
  static const String stickerFeuerwehr = 'assets/ui/sticker_feuerwehr.png';

  /// Vorschaubilder der Weltwahl beim ersten Start (Issue #38 AP1):
  /// Mädchen (Prinzessin) und Junge (Polizeifahrzeug).
  static const String stickerPrinzessin = 'assets/ui/sticker_prinzessin.png';
  static const String stickerPolizei = 'assets/ui/sticker_polizei.png';

  /// Zehn neue Prinzessinnen-Sticker (Issue #38 AP2, ergänzt um
  /// `stickerPrinzessin` oben und Ersatz-Einhorn `stickerEinhorn`).
  static const String stickerKutsche = 'assets/ui/sticker_kutsche.png';
  static const String stickerSchuh = 'assets/ui/sticker_schuh.png';
  static const String stickerSpiegel = 'assets/ui/sticker_spiegel.png';
  static const String stickerFee = 'assets/ui/sticker_fee.png';
  static const String stickerFrosch = 'assets/ui/sticker_frosch.png';
  static const String stickerDiadem = 'assets/ui/sticker_diadem.png';
  static const String stickerSchmuckkasten =
      'assets/ui/sticker_schmuckkasten.png';
  static const String stickerSchwan = 'assets/ui/sticker_schwan.png';
  static const String stickerTeeparty = 'assets/ui/sticker_teeparty.png';

  /// Zehn neue Fahrzeug-Sticker (Issue #38 AP3, ergänzt um `stickerPolizei`
  /// oben).
  static const String stickerKrankenwagen =
      'assets/ui/sticker_krankenwagen.png';
  static const String stickerTraktor = 'assets/ui/sticker_traktor.png';
  static const String stickerMuellauto = 'assets/ui/sticker_muellauto.png';
  static const String stickerFlugzeug = 'assets/ui/sticker_flugzeug.png';
  static const String stickerHubschrauber =
      'assets/ui/sticker_hubschrauber.png';
  static const String stickerSchiff = 'assets/ui/sticker_schiff.png';
  static const String stickerMotorrad = 'assets/ui/sticker_motorrad.png';
  static const String stickerKran = 'assets/ui/sticker_kran.png';
  static const String stickerLastwagen = 'assets/ui/sticker_lastwagen.png';

  /// Übrige Sticker der Sammelwelten (Konvention „Grafiken“): Prinzessinnen
  /// Einhorn, Krone, Schloss, Zauberstab; Fahrzeuge Feuerwehr, Rennauto,
  /// Bagger, Zug, Rakete.
  static const String stickerSchloss = 'assets/ui/sticker_schloss.png';
  static const String stickerZauberstab = 'assets/ui/sticker_zauberstab.png';
  static const String stickerRennauto = 'assets/ui/sticker_rennauto.png';
  static const String stickerBagger = 'assets/ui/sticker_bagger.png';
  static const String stickerZug = 'assets/ui/sticker_zug.png';
  static const String stickerRakete = 'assets/ui/sticker_rakete.png';

  /// Münzen des Spielgelds: 1 €, 2 € sowie 10, 20, 50 Cent (Konvention
  /// „Geld“, Quelle docs/design/quellen/geld.py), im Größenverhältnis der
  /// echten Münzen (Pixelmaße und Anzeigegröße: lib/ui/muenz_groesse.dart).
  static const String muenzeE1 = 'assets/ui/muenze_e1.png';
  static const String muenzeE2 = 'assets/ui/muenze_e2.png';
  static const String muenzeC10 = 'assets/ui/muenze_c10.png';
  static const String muenzeC20 = 'assets/ui/muenze_c20.png';
  static const String muenzeC50 = 'assets/ui/muenze_c50.png';
}
