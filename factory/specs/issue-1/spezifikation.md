**Spezifikation – Rechen-Duell: eigenes Band bei Drachen-Punkt**

Keine Abweichung vom Projektprofil; der Auftrag passt zum Stack (Flutter, flutter_test, Goldens).

**1. Ziel**
Im Rechen-Duell steht unter der Aufgabe auch dann „Super! Weiter geht’s!“, wenn Funki (der Drache) den Punkt geholt hat. Künftig zeigt das Band in diesem Fall „Funki war schneller! Gleich klappt’s.“; bei richtiger Antwort des Kindes bleibt das Lob unverändert.

**2. Umfang**
- Neuer Text `DuellTexte.funkiSchneller` = „Funki war schneller! Gleich klappt’s.“
- `DuellFrageBlock` erhält `final bool drachePunkt`; `duell_screen.dart` übergibt `duell.phase == DuellPhase.drache`.
- `LobBand` zeigt `drachePunkt ? funkiSchneller : lob`.
- Neuer Abnahmetest in `test/abnahme/` für den Drachen-Punkt; Anpassung nur der bestehenden Tests, die das alte Verhalten festschreiben; Neu-Erzeugung der betroffenen Goldens.
- Geänderte Dateien: `lib/ui/screens/duel/duell_frage_block.dart`, `duell_keys.dart`, `lib/games/duell/duell_screen.dart`.

**Nicht im Umfang:** neue Pakete; Farb- und Maßänderungen außerhalb von `lib/app_theme.dart`; Duell-Logik (Antwortzeit des Drachen, Treffer, Punkte, Sterne); Funkis Sprechblase („Ich hab’s! 6“); andere Duell-Texte; Gestalt des Bands.

**3. Anforderungen**
1. `DuellTexte.funkiSchneller` hat exakt den Wert „Funki war schneller! Gleich klappt’s.“ (typographischer Apostroph wie in „Super! Weiter geht’s!“).
2. `DuellFrageBlock` hat eine neue, finale Eigenschaft `final bool drachePunkt`; `duell_screen.dart` übergibt dafür `duell.phase == DuellPhase.drache`.
3. `LobBand` zeigt `drachePunkt ? funkiSchneller : lob`. Bei `drachePunkt == true` steht im Band kein Lob-Text („Super! Weiter geht’s!“ fehlt).
4. Bei `drachePunkt == false` (richtige Antwort des Kindes) bleibt das bisherige Lob unverändert.
5. Das Band behält Gestalt, Farbe und Maß; nur der Text wechselt (Annahme).
6. Vor der Änderung entsteht ein Abnahmetest in `test/abnahme/`, der den Drachen-Punkt abbildet (Drachenzeit läuft ab, Treffer erzwungen, neuer Text erwartet, Lob erwartet fehlend) und gegen den aktuellen Stand fehlschlägt; nach der Änderung ist er grün.
7. Bestehende Tests werden nur dort angepasst, wo sie das alte Verhalten (Lob auch bei Drachen-Punkt) festschreiben; keine Abschwächung (kein Entfernen von Prüfungen, kein Aufweichen von Erwartungen).
8. Alle Goldens, die das Band im Duell zeigen, werden neu erzeugt und vor der Fertigmeldung angesehen.
9. Keine neuen Pakete in `pubspec.yaml`; Farben und Maße, falls nötig, nur über `lib/app_theme.dart`.
10. Vor der Umsetzung `factory/KONVENTIONEN.md` lesen; Reihenfolge Test → Änderung → `flutter analyze`/`flutter test` → Goldens.

**4. Akzeptanzkriterien**
- A1: Läuft im Duell die Zeit des Drachen ab (Treffer erzwungen), zeigt das Band „Funki war schneller! Gleich klappt’s.“; das Lob „Super! Weiter geht’s!“ fehlt. [test]
- A2: Beantwortet das Kind die Aufgabe richtig, zeigt das Band weiter „Super! Weiter geht’s!“. [test]
- A3: `flutter analyze` läuft ohne Befunde. [schritt:flutter analyze]
- A4: `flutter test` ist grün; die Goldens, die das Duell-Band zeigen, sind neu erzeugt und passen zur geänderten Oberfläche. [schritt:flutter test]
- A5: Die neu erzeugten Bildschirmfotos des Bands zeigen in beiden Fällen (Drachen-Punkt, richtige Antwort) den vollständigen Text, ohne abgeschnitten zu werden oder aus dem Band zu laufen; das Band ist sonst unverändert. [manuell]

**5. Annahmen**
- Wortlaut und typographischer Apostroph stammen wörtlich aus dem Auftrag und entsprechen dem bestehenden Lob-Text.
- `DuellTexte` und die Keys liegen in `lib/ui/screens/duel/duell_keys.dart` (vom Owner ohne Pfad direkt neben `duell_frage_block.dart` genannt). Liegt `DuellTexte` in einer anderen Datei, zählt diese als benannte Stelle; die Entwicklung nennt die Abweichung im Bericht.
- In `duell_keys.dart` wird ein Key für den neuen Band-Zustand ergänzt, damit der Abnahmetest das Band gezielt findet; der Name folgt den Konventionen.
- Der neue Text ist länger als das Lob; passt er nicht ins Band, wird die Breite nur über `lib/app_theme.dart` angepasst.
- Der Gegner heißt in beiden Sammelwelten Funki; der Text gilt dort unverändert, weil der Owner ihn exakt so vorgegeben hat.

**6. Offene Punkte** (blockieren die Umsetzung nicht)
- Sollte die Prinzessinnen-Welt den Gegner anders nennen, bleibt der Text zunächst mit „Funki“; eine weltabhängige Variante wäre ein eigener Auftrag.

**7. Arbeitspakete**
**AP1 – Punkt an Funki verlieren und freundlichen Trost statt Lob sehen**
- Ziel: Holt der Drache im Rechen-Duell den Punkt, zeigt das Band „Funki war schneller! Gleich klappt’s.“ statt des Lobs; bei richtiger Antwort des Kindes bleibt das Lob.
- Kriterien: A1, A2, A3, A4, A5
- braucht: keine
