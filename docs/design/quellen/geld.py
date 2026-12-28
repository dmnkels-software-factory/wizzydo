#!/usr/bin/env python3
"""Spielgeld des Mathe-Markts: sieben Scheine und fünf Münzen als SVG und PNG.

Eigene Fantasie-Entwürfe im Stil der App (art.py), ausdrücklich kein Abbild von echtem Geld: Echte Euro-Scheine und
-Münzen dürfen nur nach den Regeln der Zentralbank bzw. der EU-Kommission abgebildet werden (Aufdruck, Auflösung).
Deshalb gibt es hier keine Bauwerke, keine Karte, keine EU-Flagge, keinen Sternenkranz, keinen Schriftzug „EURO“,
keine Sicherheitsmerkmale und je Wert eine andere Farbe als beim echten Schein. Die Zahl ist der Nennwert, jeder
Schein trägt den Aufdruck „SPIELGELD“.

Aufruf (schreibt nach assets/ui/, danach test/bild_pruefwerte.json nachziehen):

    python3 docs/design/quellen/geld.py            # alle
    CHROME=chromium python3 docs/design/quellen/geld.py schein_5 muenze_e1

Die Pixelmaße bleiben fest: Die App liest daraus das Seitenverhältnis der Scheine und die Größen der Münzen
(lib/ui/muenz_groesse.dart).
"""
import math
import os
import re
import subprocess
import sys
import tempfile

import art

HIER = os.path.dirname(os.path.abspath(__file__))
WURZEL = os.path.abspath(os.path.join(HIER, '..', '..', '..'))
ZIEL = os.path.join(WURZEL, 'assets', 'ui')
SCHRIFT = "Fredoka, 'Fredoka 700', sans-serif"
TINTE = '#2A1E5C'

# Nennwert: Breite, Höhe (ohne Rand), helle, mittlere und dunkle Farbe, Motiv im Medaillon
SCHEINE = {
    5: (360, 186, '#B8F5E2', '#2FCB9F', '#0C6B52', 'stern'),
    10: (381, 201, '#D5C9FF', '#7B5CFF', '#37239B', 'ballon'),
    20: (399, 216, '#FFF0B5', '#FFC02E', '#8A5600', 'truhe'),
    50: (420, 231, '#FFD0E3', '#FF6FA5', '#96204F', 'krone'),
    100: (441, 231, '#C9EBFF', '#3FA9F5', '#0F5288', 'schloss'),
    200: (459, 231, '#FFD0C4', '#FF6B5B', '#94251A', 'drache'),
    500: (480, 246, '#8D7BEB', '#3B2C8F', '#170E45', 'wizzy'),
}

# Münze: Pixelbreite, Aufschrift, Rand (hell, mittel, dunkel), Mitte (hell, mittel, dunkel), Einheit, Zeichen
GOLD = ('#FFF4B8', '#FFC93C', '#B87608')
SILBER = ('#FFFFFF', '#C3CCE4', '#76829F')
LILA = ('#B7A4FF', '#7B5CFF', '#4329B5')
MINT = ('#C4F7E7', '#34D1A6', '#128061')
MUENZEN = {
    'c10': (345, '10', MINT, SILBER, 'CENT', 'mond'),
    'c20': (384, '20', MINT, SILBER, 'CENT', 'mond'),
    'c50': (415, '50', MINT, SILBER, 'CENT', 'mond'),
    'e1': (399, '1', GOLD, GOLD, '', 'stern'),
    'e2': (438, '2', LILA, GOLD, '', 'sterne'),
}


def _eindeutig(svg, vorsatz):
    """Kennungen (Verläufe, Filter) einer eingebetteten Grafik eindeutig machen."""
    for k in set(re.findall(r'id="([^"]+)"', svg)):
        svg = svg.replace(f'id="{k}"', f'id="{vorsatz}{k}"').replace(f'url(#{k})', f'url(#{vorsatz}{k})')
    return svg


def motiv(name, x, y, groesse, vorsatz):
    """Figur oder Gegenstand der App, eingepasst in ein Quadrat."""
    if name == 'wizzy':
        bild = art.wizzy(u='gw')
    elif name == 'drache':
        bild = art.drache('freut', 'gd')
    elif name == 'truhe':
        bild = art.truhe(True, 'gt')
    else:
        verlauf, gruppe = art._m(name)
        bild = art.svg('-6 -6 212 212', gruppe, verlauf)
    bild = _eindeutig(bild, vorsatz)
    return bild.replace('<svg ', f'<svg x="{x:.1f}" y="{y:.1f}" width="{groesse:.1f}" height="{groesse:.1f}" ', 1)


def streu(b, h, farbe, frei):
    """Kleine Sterne und Punkte im Hintergrund; [frei] ist das Medaillon (Mitte, Radius)."""
    o = ''
    for i in range(46):
        x, y = (i * 61.7 + 23) % b, (i * 37.3 + 17) % h
        if math.hypot(x - frei[0], y - frei[1]) < frei[2] + 8:
            continue
        if i % 3 == 0:
            o += art.rstar(x, y, 4.2 + i % 4, farbe)
        else:
            o += f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{1.8 + i % 3 * .7:.1f}" fill="{farbe}"/>'
    return f'<g opacity=".32">{o}</g>'


def schein(wert):
    b, h, hell, mittel, dunkel, bild = SCHEINE[wert]
    v = f's{wert}'
    rund, kante = 26, 7
    r = h * .385
    mx, my = b - r - 20, (h - kante) / 2
    text = str(wert)
    platz = mx - r - 34
    groesse = min(h * .66, platz / (len(text) * .6))
    zx = 20 + platz / 2 + 2
    grund = my + groesse * .245
    d = (art.lg(f'{v}g', hell, mittel, 0, 0, 1, 1) + art.rg(f'{v}m', '#FFFFFF', hell, .42, .36, .75)
         + f'<clipPath id="{v}c"><rect width="{b}" height="{h - kante}" rx="{rund}"/></clipPath>')
    g = f'''<rect x="3" y="6" width="{b}" height="{h}" rx="{rund}" fill="#1E143C" opacity=".22"/>
<rect width="{b}" height="{h}" rx="{rund}" fill="{dunkel}"/>
<g clip-path="url(#{v}c)"><rect width="{b}" height="{h}" fill="url(#{v}g)"/>
<path d="M0 {h * .74:.1f}C{b * .18:.1f} {h * .58:.1f} {b * .32:.1f} {h * .86:.1f} {b * .52:.1f} {h * .72:.1f}S{b * .84:.1f} {h * .62:.1f} {b} {h * .78:.1f}V{h}H0Z" fill="{dunkel}" opacity=".16"/>
<path d="M0 {h * .88:.1f}C{b * .2:.1f} {h * .74:.1f} {b * .42:.1f} {h:.1f} {b * .64:.1f} {h * .86:.1f}S{b * .9:.1f} {h * .8:.1f} {b} {h * .9:.1f}V{h}H0Z" fill="{dunkel}" opacity=".2"/>
{streu(b, h, '#FFFFFF', (mx, my, r))}</g>
<rect x="9" y="9" width="{b - 18}" height="{h - kante - 18}" rx="{rund - 8}" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" stroke-dasharray=".1 9" opacity=".95"/>
<circle cx="{mx:.1f}" cy="{my + 4:.1f}" r="{r:.1f}" fill="{dunkel}" opacity=".45"/>
<circle cx="{mx:.1f}" cy="{my:.1f}" r="{r:.1f}" fill="#fff"/><circle cx="{mx:.1f}" cy="{my:.1f}" r="{r - 7:.1f}" fill="url(#{v}m)"/>
{motiv(bild, mx - r * .72, my - r * .74, r * 1.44, v)}
<text x="{zx:.1f}" y="{grund:.1f}" text-anchor="middle" font-family="{SCHRIFT}" font-weight="700" font-size="{groesse:.1f}" fill="#fff" stroke="{dunkel}" stroke-width="{groesse * .13:.1f}" stroke-linejoin="round" paint-order="stroke">{text}</text>
<g transform="translate({zx:.1f} {h * .795:.1f})"><rect x="{-h * .3:.1f}" y="{-h * .062:.1f}" width="{h * .6:.1f}" height="{h * .124:.1f}" rx="{h * .062:.1f}" fill="{dunkel}"/>
<text y="{h * .03:.1f}" text-anchor="middle" font-family="{SCHRIFT}" font-weight="700" font-size="{h * .083:.1f}" letter-spacing="{h * .008:.1f}" fill="#fff">SPIELGELD</text></g>'''
    # Rand wie bisher: 14/10 Einheiten links/oben, 20/18 rechts/unten (Platz für den Schatten), zwei Pixel je Einheit.
    vb, vh = b + 34, h + 28
    return vb * 2, vh * 2, f'<svg xmlns="http://www.w3.org/2000/svg" width="{vb * 2}" height="{vh * 2}" viewBox="0 0 {vb} {vh}"><defs>{d}</defs><g transform="translate(14 10)">{g}</g></svg>'


def zackenrand(cx, cy, r, n, hub):
    """Welliger Münzrand (Taler), geschlossen aus Bögen."""
    pts = []
    for i in range(n * 12):
        a = 2 * math.pi * i / (n * 12)
        rr = r - hub + hub * math.cos(a * n)
        pts.append(f'{cx + rr * math.sin(a):.2f},{cy - rr * math.cos(a):.2f}')
    return 'M' + 'L'.join(pts) + 'Z'


def muenze(name):
    px, text, rand, mitte, einheit, zeichen = MUENZEN[name]
    v = f'm{name}'
    c, cy, r = 50, 48.9, 46.9
    d = (art.lg(f'{v}r', rand[0], rand[1], 0, 0, 1, 1) + art.rg(f'{v}i', mitte[0], mitte[1], .36, .3, .85)
         + f'<filter id="{v}s" x="-10%" y="-10%" width="120%" height="120%"><feGaussianBlur stdDeviation=".7"/></filter>')
    if zeichen == 'mond':
        oben = f'<path d="M53.6 20.4a7.4 7.4 0 1 0 3.2 11.4a6 6 0 1 1 -3.2 -11.4Z" fill="{mitte[2]}" opacity=".8" transform="translate(-.6 -1.4)"/>'
    elif zeichen == 'stern':
        oben = art.rstar(50, 23.4, 5.2, mitte[2])
    else:
        oben = art.rstar(43, 23.8, 4.3, mitte[2]) + art.rstar(57, 23.8, 4.3, mitte[2])
    zahl = 40 if einheit else 50
    grund = 63.2 if einheit else 71.4
    unten = (f'<text x="50" y="76.4" text-anchor="middle" font-family="{SCHRIFT}" font-weight="700" font-size="10.5" letter-spacing="1" fill="{TINTE}">{einheit}</text>'
             if einheit else '')
    g = f'''<path d="{zackenrand(c, cy + 1.6, r, 20, 1.1)}" fill="#1E143C" opacity=".3" filter="url(#{v}s)"/>
<path d="{zackenrand(c, cy, r, 20, 1.1)}" fill="{rand[2]}"/>
<path d="{zackenrand(c, cy - 1.7, r - 1.2, 20, 1.1)}" fill="url(#{v}r)"/>
<circle cx="{c}" cy="{cy - .9}" r="36.2" fill="{mitte[2]}"/><circle cx="{c}" cy="{cy - 1.7}" r="35.4" fill="url(#{v}i)"/>
<circle cx="{c}" cy="{cy - 1.7}" r="31.6" fill="none" stroke="{mitte[2]}" stroke-width="1.3" stroke-linecap="round" stroke-dasharray=".1 4.02" opacity=".75"/>
{oben}<text x="50" y="{grund}" text-anchor="middle" font-family="{SCHRIFT}" font-weight="700" font-size="{zahl}" fill="{TINTE}">{text}</text>{unten}
<path d="M17.5 36C20.5 26.5 26 20 34 15.6" stroke="#fff" stroke-width="4" fill="none" stroke-linecap="round" opacity=".8"/>'''
    return px, px, f'<svg xmlns="http://www.w3.org/2000/svg" width="{px}" height="{px}" viewBox="0 0 100 100"><defs>{d}</defs>{g}</svg>'


def alle():
    out = {f'schein_{w}': schein(w) for w in SCHEINE}
    out.update({f'muenze_{n}': muenze(n) for n in MUENZEN})
    return out


def render(name, breite, hoehe, svg, ziel):
    """PNG mit durchsichtigem Hintergrund über Chrome, Schrift aus assets/fonts/."""
    schrift = os.path.join(WURZEL, 'assets', 'fonts', 'Fredoka-700.ttf')
    seite = (f'<!doctype html><meta charset="utf-8"><style>@font-face{{font-family:Fredoka;font-weight:700;src:url("file://{schrift}")}}'
             f'html,body{{margin:0;background:transparent}}svg{{display:block}}</style>{svg}')
    with tempfile.TemporaryDirectory() as tmp:
        html = os.path.join(tmp, f'{name}.html')
        with open(html, 'w', encoding='utf-8') as f:
            f.write(seite)
        subprocess.run([os.environ.get('CHROME', 'google-chrome'), '--headless=new', '--no-sandbox', '--hide-scrollbars',
                        '--allow-file-access-from-files', '--force-device-scale-factor=1', '--default-background-color=00000000',
                        f'--window-size={breite},{hoehe}', '--virtual-time-budget=2000',
                        f'--screenshot={os.path.join(ziel, name + ".png")}', f'file://{html}'],
                       stderr=subprocess.DEVNULL, stdout=subprocess.DEVNULL, check=True)


if __name__ == '__main__':
    gewaehlt = sys.argv[1:]
    ziel = os.environ.get('ZIEL', ZIEL)
    n = 0
    for name, (breite, hoehe, svg) in alle().items():
        if gewaehlt and name not in gewaehlt:
            continue
        render(name, breite, hoehe, svg, ziel)
        n += 1
    print(n, 'Bilder nach', ziel)
