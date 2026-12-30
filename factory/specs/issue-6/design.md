**Entwurf – Mathe-Markt: Knopf-Texte und Pille „Kunde x von n“**

**1. Architektur**
Reine Präsentationsänderung ohne Strukturwechsel: Das Issue verlangt minimale Eingriffe, der Stack (Flutter/Flame) gibt hier nichts Besonderes vor. Knopf-Label und Pille sind abgeleitete Darstellungen des vorhandenen Spiel-Zustands; es kommt kein neuer Zustand, kein neues Paket und keine neue Produktionsdatei hinzu. Die Logik (Labelwahl, Pille) lebt in `stand_screen.dart`, alle Farben und Maße der Pille als additive Konstanten in `lib/app_theme.dart` – so laut Issue („Farben und Maße nur über lib/app_theme.dart“); `app_theme.dart` bekommt ausschließlich diese Konstanten, keine Logik.

**2. Module und Verzeichnisstruktur**
- `lib/ui/screens/market/markt_keys.dart`: `MarktTexte.zuruecklegen` entfernen; „Fertig“ als neue Textkonstante in `MarktTexte` (falls noch nicht vorhanden); „Bezahlen“ wie bisher. Alle Keys unverändert, insbesondere der Key des bisherigen Zurück-Knopfs (Name und Wert bleiben).
- `lib/games/markt/stand_screen.dart`: (a) Labelwahl für den grünen Knopf über eine reine Funktion `String gruenknopfText(MarktAuftragArt art)` („Fertig“ bei `verkaeufer`, sonst „Bezahlen“); (b) Zurück-Knopf mitsamt Einbindung entfernen; (c) neues zustandsloses Private-Widget `_KundenPille({required int x, required int n})` in der Kopfleiste.
- `lib/app_theme.dart`: neue Konstanten für die Pille (Fläche, Textfarbe, Radius, Abstände, Textstil), nach dem dortigen Muster.
- `test/abnahme/`: zwei neue Testdateien (AP1: Knopf-Texte, AP2: Pille/Zähler/Überlauf).

Zusammenhang: `stand_screen.dart` liest Auftragsart und Rundenfortschritt aus dem bestehenden Spiel-Zustand und rendert beides daraus; `markt_keys.dart` liefert unverändert Texte und Keys; `app_theme.dart` liefert die Werte.

**3. Datenmodell und Zustand**
Keine neuen Typen im Produktionscode. Genutzt werden `MarktAuftragArt` (bestimmt das Knopf-Label) und der vorhandene Rundenfortschritt: n = `auftraegeZahl` der laufenden Runde, x = Nummer des aktuellen Auftrags (1-basiert), beides nur lesend. Geändert wird der Zustand weiterhin allein von der bestehenden Spiel-Logik (Auftrag richtig abgeschlossen → nächster Kunde → x+1); nach dem letzten Auftrag verhält sich die Runde wie bisher. Erhält der Screen den 1-basierten Auftragsindex noch nicht, wählt Entwicklung den kleinsten Eingriff in `stand_screen.dart` (Annahme der Spezifikation) und meldet ihn im Bericht.

**4. Screens und Bedienung**
Nur der Screen „Marktstand“ ändert sich.
- **Kopfleiste**: neue Pille „Kunde x von n“ am rechten Ende; sitzt dort bereits ein Bedienelement (z. B. Schließen), steht die Pille links daneben. Bestehende Elemente bleiben an ihrem Platz; nur falls nötig, werden einzelne Kinder der Kopfleiste mit `Flexible` ummantelt, damit bei 600 logischer Breite nichts überläuft. Die Pille ist nicht interaktiv.
- **Knopfzeile**: nur noch der grüne Knopf, allein mittig, mit unveränderter Größe (Entwurfsentscheidung: kleinster Diff, Touchfläche bleibt groß); Text „Fertig“ bei Verkäufer-Aufträgen, sonst „Bezahlen“. Kein „Zurück“.
- **Rückmeldung**: Beim Kundenwechsel poppt die Zahl in der Pille kurz (siehe 5). Alle Übergänge (Auftragswechsel, Rundenende) bleiben unverändert. Zielgruppe Vorschule bis 4. Klasse auf Tablets: Pille groß und einzeilig, Knopffläche weiterhin ≥ 48 dp hoch.

**5. Gestaltung**
Pille – alle Werte als neue Konstanten in `app_theme.dart`, keine hartkodierten Werte in `stand_screen.dart`:
- Form: Kapsel, voll gerundet (Radius = halbe Höhe).
- Größe: Höhe 32, Padding horizontal 14 / vertikal 6 (logische Pixel). Groß genug für 16-sp-Text, klein genug, um die Kopfleiste bei 600 Breite nicht zu drängen.
- Schrift: vorhandene Marketschrift (Bildschirm-Familie), Gewicht 700, 16 sp, einzeilig, kein Umbruch (`maxLines: 1`, `softWrap: false`).
- Farbe: Fläche = vorhandene helle Hervorhebungsfarbe des Marktes (Preisschild/Angebot), Text = vorhandene dunkle Textfarbe, Kontrast ≥ 4,5:1. So bleibt der grüne Knopf die einzige grüne Fläche und die Handlung eindeutig. Gibt es keine passende helle Fläche, Notwerte in `app_theme.dart`: Fläche `0xFFFFE9A8`, Text `0xFF3E2723`.
- Bewegung: Beim Wechsel von x Pop der ganzen Pille, Skalierung 1,0 → 1,12 → 1,0 über 240 ms (`TweenAnimationBuilder` auf x, easeOut); sonst keine Bewegung. In Goldens nicht sichtbar (pumpAndSettle).

Grüner Knopf: Optik unverändert, nur der Text wechselt. „Zurück“-Knopf entfällt vollständig.

**6. Leistung**
Budget auf Fire HD 10 / Lenovo M10 Plus (Minimum): 60 fps stabil, Startzeit und Speicher unverändert zur Vorversion. Einhaltung: Die Pille ist ein zustandsloses Widget aus Container und Text, der Pop eine reine Transform-Skalierung ohne Layout; der Flame-Spiel-Loop wird nicht berührt. Keine Assets, keine Schriften, keine Pakete neu.

**7. Tests**
Alles in `test/abnahme/`, je AP zuerst der Test, der gegen den alten Stand fehlschlägt:
- AP1 `markt_knopftexte_test.dart`: Für jede `MarktAuftragArt` zeigt der grüne Knopf „Fertig“ (`verkaeufer`) bzw. „Bezahlen“; kein Widget mit Text „Zurück“; der Key des bisherigen Zurück-Knopfs existiert mit unverändertem Wert (Referenz und Vergleich).
- AP2 `markt_kundenpille_test.dart`: Bei Rundenbeginn „Kunde 1 von n“ mit n = `auftraegeZahl`; nach korrekt abgeschlossenem ersten Auftrag „Kunde 2 von n“; bei 600x960 kein Überlauf (`tester.view.physicalSize = Size(600, 960)`, `devicePixelRatio = 1.0`; der Flutter-Test scheitert bei Overflow-Exception von selbst). Falls Auftragszahlen ≥ 10 konfigurierbar sind, Überlauf-Test zusätzlich mit „Kunde 12 von 15“ (offener Punkt der Spezifikation).
- Goldens: betroffene Goldens des Marktstands neu erzeugen (FontLoader laut Abnahme-Anleitung, Tabletgröße) und ansehen.
- Bestehende Tests nur anpassen, wo sie das alte Verhalten festnageln („Zurück“, „Bezahlen“ bei Verkäufer); nie abschwächen.

**8. Prüfbarkeit**
1. [test] Knopf-Text je Auftragsart – Widget-Test steuert alle Auftragsarten an und prüft das Label. ✔
2. [test] „Zurück“ weg, Key unverändert – Abwesenheit des Texts plus Key-Referenz und Wertvergleich im selben Test. ✔
3. [schritt:flutter analyze, schritt:flutter test] – mit neuen Tests und neu erzeugten Goldens grün. ✔
4. [test] Pille „Kunde 1 von n“ bei Rundenbeginn – Widget-Test. ✔
5. [test] „Kunde 2 von n“ nach erstem Auftrag – Widget-Test über die bestehende Spiel-Logik. ✔
6. [test] 600x960 ohne Überlauf – Overflow-Exception lässt den Test automatisch scheitern. ✔
7. [schritt:flutter analyze, schritt:flutter test] – wie 3. ✔
Kein Kriterium braucht Gerät oder manuelle Prüfung.

**9. Zuordnung zu den Arbeitspaketen**
- **AP1 – Knopf-Texte** (Kriterien 1–3, keine Abhängigkeit): ändert `markt_keys.dart` (Text entfernen, „Fertig“ anlegen) und `stand_screen.dart` (Labelwahl, Zurück raus, Knopfzeile); legt `test/abnahme/markt_knopftexte_test.dart` an; passt bestehende Tests und Goldens an.
- **AP2 – Fortschritts-Pille** (Kriterien 4–7, braucht AP1 wegen gleicher Datei und Goldens): ändert `stand_screen.dart` (Private-Widget Pille, Einbau in die Kopfleiste) und `app_theme.dart` (additive Konstanten); legt `test/abnahme/markt_kundenpille_test.dart` an; erzeugt Goldens neu.

**10. Risiken**
- Aufbau der Kopfleiste unbekannt: Bei engem Platz kann die Pille Überlauf erzeugen – gegengesteuert durch `Flexible` und den 600x960-Test (Kriterium 6) in AP2.
- Der 1-basierte Auftragsindex ist möglicherweise nicht direkt im Screen verfügbar – kleinster Eingriff durch Entwicklung, Meldung im Bericht (Spezifikationsannahme).
- Ist der verbliebene Zurück-Key privat und ungenutzt, könnte eine Lint-Warnung entstehen; Name und Wert bleiben trotzdem unverändert (ggf. ignore-Kommentar).
- Wegfall der Korrekturmöglichkeit für falsch gelegtes Geld: laut Owner außerhalb dieses Issues, Folge-Issue empfohlen (offener Punkt der Spezifikation).
