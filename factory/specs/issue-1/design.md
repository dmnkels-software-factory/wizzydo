**[Design] Entwurf**

**1. Architektur**
Minimaler Eingriff in die bestehende Duell-Präsentation: kein neues Widget, keine Zustandserweiterung. Das Band entscheidet anhand eines abgeleiteten Flags (`duell.phase == DuellPhase.drache`), welcher Text gezeigt wird. Die Duell-Logik (Antwortzeit, Treffer, Punkte, Sterne) bleibt unangetastet – die Spezifikation gibt diesen Schnitt vor; ein separates Trost-Band oder eine neue Phase hätte Logik und Tests berührt, ohne Mehrwert.

**2. Module und Verzeichnisstruktur**
- `lib/ui/screens/duel/duell_keys.dart` – Texte und Keys des Duells. Neu: `DuellTexte.funkiSchneller` = „Funki war schneller! Gleich klappt’s.“ (typographischer Apostroph, wie im bestehenden Lob). Falls die Konvention einen Key je Band-Zustand vorsieht, wird er hier ergänzt, damit der Abnahmetest das Band gezielt findet (Annahme der Spezifikation).
- `lib/ui/screens/duel/duell_frage_block.dart` – `DuellFrageBlock` erhält `final bool drachePunkt` (Signatur: `const DuellFrageBlock({..., this.drachePunkt = false})`). `LobBand` rendert `drachePunkt ? DuellTexte.funkiSchneller : DuellTexte.lob`.
- `lib/games/duell/duell_screen.dart` – einzige Produktions-Aufrufstelle; übergibt `drachePunkt: duell.phase == DuellPhase.drache`.

**3. Datenmodell und Zustand**
Kein neuer Zustand. `drachePunkt` ist rein abgeleitet aus der bestehenden Phase (`DuellPhase.drache`) und wird zur Build-Zeit berechnet. Geändert wird nur die Textauswahl im Band; Phase, Punkte und Sterne bleiben, wie sie sind.

**4. Screens und Bedienung**
Nur der Duell-Screen, nur das Band unter der Aufgabe: Nach Drachen-Punkt steht „Funki war schneller! Gleich klappt’s.“, nach richtiger Antwort weiter „Super! Weiter geht’s!“. Keine Änderung an Ablauf, Interaktion oder Animation; das Band erscheint und verschwindet wie bisher. Zielgruppe (Vorschule bis 4. Klasse) und Zielgeräte (Fire HD 10, Lenovo M10 Plus, quer, viel Breite): Der neue Text ist deutlich länger als das Lob (37 vs. 20 Zeichen) und muss voll lesbar bleiben – das Band bekommt in `lib/app_theme.dart` nur dann eine Anpassung (Breite/Padding/Textgröße oder `maxLines` mit zentriertem Umbruch), wenn der Text auf den Zielgeräten nicht vollständig passt. Kein Abschneiden, kein Überlauf.

**5. Gestaltung**
Unverändert: Farbe, Form, Maß und Bewegung des Bands bleiben; es wechselt ausschließlich der Textinhalt (Annahme der Spezifikation). Die freundliche Ansprache („Gleich klappt’s.“) trifft den Troston für Kinder ohne Lob.

**6. Leistung**
Die Änderung ist ein String-Tausch in einem bestehenden stateless Band – kein Einfluss auf Bildrate, Startzeit oder Speicher auf Fire HD 10 / Lenovo M10 Plus; bestehende Budgets bleiben unverändert eingehalten. Kein neues Budget nötig.

**7. Tests**
- Abnahmetest (neu, `test/abnahme/`), zwei Fälle: (a) Drachenzeit deterministisch ablaufen lassen, Treffer des Drachen erzwingen (nach dem Muster, das bestehende Duell-Tests für den Drachen-Treffer nutzen) → `find.text('Funki war schneller! Gleich klappt’s.')` sichtbar, `find.text('Super! Weiter geht’s!')` fehlt; muss vor der Änderung fehlschlagen. (b) Richtige Antwort des Kindes → Lob sichtbar, neuer Text fehlt. Für beide Fälle Bildschirmfotos nach Anleitung in `build/abnahme-bilder` erzeugen (Schriften via `FontLoader` laden, Größe auf Tablet setzen).
- Bestehende Tests: nur anpassen, wo sie das alte Verhalten (Lob auch bei Drachen-Punkt) festschreiben; keine Prüfung entfernen, keine Erwartung aufweichen. Goldens, die das Band im Drachen-Punkt-Zustand zeigen, brechen erwartungsgemäß und werden neu erzeugt.
- `flutter analyze` und `flutter test` grün.

**8. Prüfbarkeit**
- A1 [test]: Widget-Test über den echten Duell-Screen, Phase `drache` – prüfbar. ✓
- A2 [test]: Widget-Test mit richtiger Antwort – prüfbar. ✓
- A3 [schritt:flutter analyze]: läuft in der Factory. ✓
- A4 [schritt:flutter test]: Goldens, die das Band zeigen, werden verglichen; ohne Neu-Erzeugung schlägt der Lauf fehl – prüfbar. ✓
- A5 [manuell]: Bildschirmfotos beider Fälle nach Anleitung in `build/abnahme-bilder`; nur von Hand sehbar, ob der längere Text vollständig im Band steht – prüfbar. ✓

**9. Zuordnung zu den Arbeitspaketen**
AP1 (alleine): legt den Abnahmetest in `test/abnahme/` an (vorher fehlschlagend), ändert `duell_keys.dart` (Text ggf. Key), `duell_frage_block.dart` (Parameter + Textwahl), `duell_screen.dart` (Übergabe), erzeugt betroffene Goldens neu. Schnitt und Reihenfolge (Test → Änderung → analyze/test → Goldens) wie in der Spezifikation.

**10. Risiken**
- Längerer Text: könnte auf schmalen Layouts umbrechen oder aus dem Band laufen – A5 fängt das manuell ab; Korrektur nur über `app_theme.dart`.
- `DuellTexte` liegt eventuell nicht in `duell_keys.dart`: laut Annahme zählt die tatsächliche Datei als benannte Stelle, Entwicklung nennt die Abweichung im Bericht.
- Default `false` für `drachePunkt`: bestehende direkte Instanziierungen in Tests bleiben ohne Anpassung kompilierbar und zeigen weiter das Lob (gewollt); ein vergessenes Übergeben an der Produktionsstelle würde A1 sofort fehlschlagen lassen.
- Prinzessinnen-Welt: Gegnername bleibt laut Spezifikation erst einmal „Funki“; eine weltabhängige Variante wäre ein eigener Auftrag.
