**[Spezifikation]** Truhe-Öffnung und Edelsteinflug (Variante B)

Keine Rückfragen: Der Auftrag ist vollständig festgelegt, die Umsetzung folgt genau den Vorgaben im Issue. Abweichungen vom Projektprofil: keine.

**1. Ziel**
Die Truhen-Öffnung in der Schatzsuche wird sichtbar: Nach einer richtigen Antwort wackelt die Truhe, der Deckel klappt auf und Münzen und Edelsteine kommen zum Vorschein. Ein Edelstein fliegt danach zur nächsten Flamme und entzündet sie, damit Kinder ihren Fortschritt klar sehen.

**2. Umfang**
- Fünf Truhen-Bilder als Assets und Konstanten in `BilderbuchAssets`
- Maße und Dauern in `BilderbuchMasse` (`lib/app_theme.dart`)
- Rendering der Truhe (`_Truhe` in `schatz_karte.dart`): Wackeln, Öffnen, Schatz, Strahlen, Größenwechsel
- Edelsteinflug (`welt.dart`, `schatzsuche_screen.dart`), Flammen in `fackel_pille.dart`, Konfetti-Zeitpunkt, Wizzy-Laufzeiten
- Abnahmetests `test/abnahme/truhe_oeffnen_abnahme_test.dart`, Anpassung betroffener Tests und Goldens

**Nicht im Umfang:** Rundenlogik, Sterne, XP, die 5 Sekunden (`wechselDauer`), Texte und Klänge; Zeitlimit (Issue #2); Bäume auf der Karte (Issue #10); Startseite (`home_screen.dart` bleibt bei `truhe_offen.png`); neue Pakete, eigenes Zeichnen, CustomPainter.

**3. Anforderungen**
1. Vorher `factory/KONVENTIONEN.md` lesen. Nur die im Issue genannten Stellen ändern, keine neuen Pakete; Maße, Dauern und Bildpfade nur in `lib/app_theme.dart`.
2. Bilder: `truhe_deckel_offen.png` (640x672), `truhe_schatz.png` (640x672), `truhe_koerper.png` (640x672), `truhe_strahlen.png` (720x720) und `edelstein.png` (256x256) unverändert aus `docs/design/quellen/truhe/` nach `assets/ui/` kopieren, Namen behalten, je eine Konstante in `BilderbuchAssets`. `truhe.png` bleibt die geschlossene Truhe, `truhe_offen.png` bleibt für die Startseite. Nichts selbst zeichnen, kein CustomPainter.
3. `BilderbuchMasse`: `truheOeffnenDauer` 450 → 800 ms; neu `truheOffenGross = 255` (`truheOffen = 200` bleibt für den Platz oben); neu `edelsteinFlugDauer = 700 ms`, `edelsteinStart = 48`, `edelsteinZiel = 24` (Breiten im Entwurf 800x1280); `wizzyLaufVon` 0,1 → 0,4 und `wizzyLaufBis` 0,7 → 0,9, damit Wizzy erst losläuft, wenn der Edelstein angekommen ist.
4. `_Truhe` bei `offen < 0,4` (Wackeln): nur `truhe.png` zeigen, Drehung `sin(offen / 0.4 * 4 * pi) * 5` Grad um die Mitte.
5. `_Truhe` bei `offen >= 0,4` mit `q = (offen - 0.4) / 0.6`, statt `truhe.png` von hinten nach vorne stapeln: `truhe_strahlen.png` (Mitte auf der Truhe, Breite 1,7 x Truhenbreite, Deckkraft `0.75 * q`), `truhe_deckel_offen.png` (`Transform.scale(scaleY: max(0.12, Curves.easeOutBack.transform(q)))`, Drehpunkt auf 58,3 % der Bildhöhe, `Alignment(0, 0.167)`), `truhe_schatz.png` (Deckkraft `min(1, q * 2)`, kommt von unten: Versatz nach unten `0.13 * Truhenbreite * (1 - Curves.easeOut.transform(q))`), `truhe_koerper.png`.
6. Lage der Ebenen 2 bis 4: Bei Truhenbreite `b` haben sie Breite `b * 160 / 140` und Höhe `b * 168 / 140`, gegenüber der linken oberen Ecke von `truhe.png` um `b * 10 / 140` weiter links und `b * 34 / 140` weiter oben. Der Stack braucht `clipBehavior: Clip.none`, so steht der Boden genau auf derselben Stelle.
7. Größe (`SchatzSlots.breite`): Beim Öffnen an Platz 0 von `truheAktuell` (180) mit `Curves.easeOut` über `q` auf `truheOffenGross` (255) wachsen; die Unterkante der Truhe bleibt stehen, sie wächst nach oben. Rückt die Karte weiter (r von 0 nach -1), weich auf `truheOffen` (200) schrumpfen.
8. Das Glühen bleibt wie bisher nur bei geschlossener Truhe. Bilder wie bisher in Anzeigegröße dekodieren (`BilderbuchBild`), kein Neu-Layout pro Frame.
9. `welt.dart`: `SchatzKarteAnsicht` bekommt `double edelstein` (0 bis 1, 1 = kein Flug). Bei einer neu geöffneten Truhe auf 0 setzen; er läuft erst los, wenn `offen` dieser Truhe 1 ist, und braucht `edelsteinFlugDauer`. In `aktualisieren` und im Vergleich dort aufnehmen, damit neu gezeichnet wird.
10. Das vorhandene Konfetti (`_konfetti.burst`) erst auslösen, wenn `offen` 0,4 erreicht, nicht schon beim Tippen.
11. `fackel_pille.dart`: neuer Parameter `brennend` (Zahl der brennenden Flammen). Der Screen übergibt `geoeffneteTruhen - 1`, solange der Edelstein noch nicht angekommen ist, sonst `geoeffneteTruhen`. Der Vorlesetext (Semantics) nutzt weiter `offen`. Jede Flamme bekommt den Key `schatz-fackel-<index>`. Die neu entzündete Flamme wird einmal kurz größer (1 auf 1,5 auf 1 in 350 ms).
12. `schatzsuche_screen.dart`: Der fliegende Edelstein (Key `schatz-edelstein`) liegt als oberste Ebene im Stack von `_inhalt`, in `IgnorePointer`, und ist nur bei laufendem Flug im Baum. Start: Mitte der offenen Truhe, etwas oberhalb. Ziel: Mitte der neuen Flamme, per `GlobalKey` und `RenderBox.localToGlobal`, in den Stack umgerechnet. Bahn mit `e = Curves.easeInOut.transform(t)`: `x = lerp(startX, zielX, e) + sin(e * pi) * 175`, `y = lerp(startY, zielY, e)`; Breite von `edelsteinStart` auf `edelsteinZiel`; alle Maße im Entwurf 800x1280, also mal Maßstab.
13. Pause (Eltern-Bereich): Alles hängt am Spiel-Loop der Welt; keinen eigenen `Timer` und keinen eigenen `AnimationController` für den Flug verwenden.
14. Bei abgeschalteten Animationen (`MediaQuery.disableAnimationsOf`): `offen` sofort 1, `edelstein` sofort 1 (kein Flug, `schatz-edelstein` nicht im Baum), Flamme brennt sofort.
15. Abnahmetests in `test/abnahme/truhe_oeffnen_abnahme_test.dart` mit den sieben Fällen aus dem Issue: (1) richtige Antwort, nach 1000 ms sind `truhe_deckel_offen.png` und `truhe_schatz.png` im Baum, der Deckel ist voll aufgeklappt; (2) nach 1200 ms ist `schatz-edelstein` da und die neue Flamme noch grau, nach 1600 ms ist er weg und die Flamme brennt; (3) falsche Antwort, nach 2 s kein Deckel und kein Edelstein; (4) Pause während des Flugs: Position bleibt gleich, danach geht es weiter; (5) `disableAnimations: true`: sofort offen, kein Edelstein, Flamme brennt; (6) letzte Truhe der Runde: Flug läuft fertig, danach erscheint das Rundenende; (7) kein Overflow bei den drei Größen.
16. Reihenfolge je Paket: erst Tests, die heute fehlschlagen, dann ändern, dann `flutter analyze` und `flutter test`, zuletzt betroffene Goldens neu erzeugen und ansehen. Bestehende Tests (`ap5_schatzsuche_abnahme_test.dart`, `test/ui/schatzsuche_bilderbuch_test.dart`, `test/ui/theme_bilderbuch_test.dart`) nur anpassen, wo sie das alte Verhalten festschreiben (450 ms, `truhe_offen.png` in der Karte), nie abschwächen.

**4. Akzeptanzkriterien**
Die sieben bestätigten Kriterien; 3, 5 und 7 sind für die Paketaufteilung inhaltlich unverändert geteilt.
- **1** Nach richtiger Antwort wackelt die Truhe, dann klappt der Deckel nach oben und man sieht Münzen und Edelsteine. [test]
- **2** Ein Edelstein fliegt von der Truhe zur nächsten Flamme. Die Flamme brennt erst, wenn er ankommt (1,5 s nach der Antwort). [test]
- **3a** Bei falscher Antwort bleibt die Truhe zu: kein Deckel und kein Schatz werden sichtbar. [test]
- **3b** Bei falscher Antwort fliegt kein Edelstein und keine Flamme brennt neu. [test]
- **4** Die Truhe bleibt offen und voll, wenn die Karte weiterrückt. [test]
- **5a** Bei abgeschalteten Animationen (`MediaQuery.disableAnimationsOf`) ist die Truhe sofort offen. [test]
- **5b** Bei abgeschalteten Animationen (`MediaQuery.disableAnimationsOf`) brennt die Flamme sofort, ohne Flug. [test]
- **6** Alles läuft innerhalb der heutigen 5 Sekunden bis zur nächsten Aufgabe, auch bei der letzten Truhe: Der Flug läuft fertig, danach erscheint das Rundenende. [test]
- **7a** Kein Overflow bei 800x1280, 600x960 und 411x891 durch die offene Truhe; die offene Truhe überdeckt weder Kopfleiste noch Wizzy. [test]
- **7b** Auch während des Edelsteinflugs gibt es bei 800x1280, 600x960 und 411x891 keinen Overflow. [test]

**5. Annahmen**
- Bei abgeschalteten Animationen entfällt auch das einmalige Größer-Werden der neu entzündeten Flamme (reduzierte Bewegung, passend zu „sofort“).
- Bei der letzten Truhe der Runde ist Flugziel die letzte Flamme der Fackel-Pille (Index `geoeffneteTruhen - 1`); das Rundenende erscheint nach Flugende innerhalb von `wechselDauer`. Ergibt sich aus Fall 6 der Tests.
- AP1 lässt Flammen-Logik und Wizzy-Zeiten unverändert (bisheriges Verhalten); erst AP2 führt `brennend`, den Edelsteinflug und die neuen Wizzy-Zeiten ein. So bleibt die App nach AP1 lauffähig.
- Die Umrechnung der Entwurfsmaße (800x1280) auf die Bildschirmgröße nutzt den vorhandenen Maßstab-Mechanismus von `BilderbuchMasse`.

**6. Offene Punkte (blockieren nicht)**
- Wie sich Öffnung und Flug auf Fire HD 10 / Lenovo M10 Plus anfühlen (Tempo, Edelsteingröße), prüft der Owner im Test auf dem Gerät.
- Die Startseite nutzt weiter `truhe_offen.png`; eine stilistische Vereinheitlichung mit den neuen Truhen-Bildern ist nicht Teil dieses Issues.

**7. Arbeitspakete**

**AP1 – Truhe wackelt und klappt bei richtiger Antwort sichtbar auf**
- Ziel: Nach richtiger Antwort wackelt die Truhe, klappt sichtbar auf und zeigt Münzen und Edelsteine; beim Weiterrücken bleibt sie offen und voll.
- Kriterien: 1, 3a, 4, 5a, 7a
- Anforderungen: 1–8, 10, 14 (nur `offen` sofort 1), 15, 16; Maße: `truheOeffnenDauer`, `truheOffenGross`
- Braucht: keine

**AP2 – Edelstein fliegt zur nächsten Flamme und entzündet sie**
- Ziel: Nach dem Öffnen fliegt ein Edelstein von der Truhe zur neu zu entzündenden Flamme und bringt sie zum Brennen, auch bei der letzten Truhe der Runde.
- Kriterien: 2, 3b, 5b, 6, 7b
- Anforderungen: 9, 11–15; Maße: `edelsteinFlugDauer`, `edelsteinStart`, `edelsteinZiel`, `wizzyLaufVon`, `wizzyLaufBis`
- Braucht: AP1
