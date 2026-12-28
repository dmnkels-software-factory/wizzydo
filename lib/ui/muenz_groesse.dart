/// Zentrale Münz-Größenregel (Issue #44 AP3): Die fünf Münzen des
/// Mathe-Markts (10, 20, 50 Cent sowie 1 € und 2 €) sind eigenes Spielgeld in
/// `assets/ui/` (Quelle: `docs/design/quellen/geld.py`), und ihre
/// **Pixelbreiten** zeigen sie im Größenverhältnis der echten Münzen
/// (10 Cent 345 px … 2 € 438 px, rund 17 px je Millimeter). Diese Regel liest
/// daraus die Anzeigegröße: [muenzGroesse] skaliert eine Basisgröße linear mit
/// der Pixelbreite, die größte Münze (2 €) bekommt die Basisgröße. Jede
/// Renderstelle (Geld-Schlitten, Tisch-Karte, `EuroMuenze`) bezieht ihre
/// Münzgröße ausschließlich hieraus – so entsteht das Verhältnis auf jedem
/// Screen aus derselben Quelle und bleibt maschinell prüfbar.
///
/// Reine Dart-Datei ohne Flutter-Importe (direkt unit-testbar); die
/// eingetragenen Pixelbreiten prüft `test/ui/muenz_groesse_test.dart` gegen
/// die IHDR-Header der PNGs.
library;

import '../app_theme.dart';

/// Die fünf Münzen nach Nennwert.
enum Muenzwert { c10, c20, c50, e1, e2 }

/// Eine Münze: Asset-Pfad und Pixelbreite ihrer PNG (quadratisch).
class MuenzBildDaten {
  const MuenzBildDaten({required this.asset, required this.pixelBreite});

  /// Pfad der Grafik unter `assets/ui/` (siehe [BilderbuchAssets]).
  final String asset;

  /// Breite der PNG in Pixeln (IHDR, Byte 16–19) – gleich der Höhe.
  final int pixelBreite;
}

/// Die fünf Münzen: Asset und Pixelbreite (Breiten aus den PNG-IHDR-Headern
/// der Dateien).
const muenzBild = <Muenzwert, MuenzBildDaten>{
  Muenzwert.c10: MuenzBildDaten(
    asset: BilderbuchAssets.muenzeC10,
    pixelBreite: 345,
  ),
  Muenzwert.c20: MuenzBildDaten(
    asset: BilderbuchAssets.muenzeC20,
    pixelBreite: 384,
  ),
  Muenzwert.c50: MuenzBildDaten(
    asset: BilderbuchAssets.muenzeC50,
    pixelBreite: 415,
  ),
  Muenzwert.e1: MuenzBildDaten(
    asset: BilderbuchAssets.muenzeE1,
    pixelBreite: 399,
  ),
  Muenzwert.e2: MuenzBildDaten(
    asset: BilderbuchAssets.muenzeE2,
    pixelBreite: 438,
  ),
};

/// Die größte Münze (nach Pixelbreite) – sie erhält die Basisgröße.
const Muenzwert groessteMuenze = Muenzwert.e2;

/// Die kleinste Münze (nach Pixelbreite).
const Muenzwert kleinsteMuenze = Muenzwert.c10;

/// Pixelbreite der Münze [w] (Breite und Höhe ihrer PNG).
int pixelBreite(Muenzwert w) => muenzBild[w]!.pixelBreite;

/// Durchmesser der Münze [w] in dp für die Basisgröße [basis]: linear in der
/// Pixelbreite, die größte Münze ([groessteMuenze]) misst genau [basis].
///
/// Mit `basis` = 110 (Geld-Schlitten, Entwurf 06: 2 € 110 breit) entstehen
/// 10 Cent 86,6 · 20 Cent 96,3 · 50 Cent 104,1 · 1 € 100,2 · 2 € 110 –
/// die 1-€-Münze liegt damit weiter bei den 100 dp des Entwurfs.
double muenzGroesse(Muenzwert w, double basis) =>
    basis * pixelBreite(w) / pixelBreite(groessteMuenze);

/// Asset-Pfad der Münze [w].
String muenzAsset(Muenzwert w) => muenzBild[w]!.asset;
