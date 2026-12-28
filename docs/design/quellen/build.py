#!/usr/bin/env python3
"""Erzeugt die Wizzydo-Entwürfe (hoch 800x1280) als HTML + PNG."""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'screens')
os.makedirs(OUT, exist_ok=True)
CSS = open(os.path.join(HERE, 'screens.css')).read()


def P(n, cls='', style=''):
    ext = '' if '.' in n else '.svg'
    return f'<img class="{cls}" src="parts/{n}{ext}" style="{style}">'


ICO_BACK = '<svg viewBox="0 0 24 24"><path d="M15 4.5 7.5 12l7.5 7.5" stroke="#5B3FE0" stroke-width="3.4" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>'
ICO_SPK = '<svg viewBox="0 0 24 24"><path d="M3.5 9v6h4l5.5 4.5v-15L7.5 9z" fill="#5B3FE0"/><path d="M16 8.5a5 5 0 0 1 0 7M18.6 6a8.5 8.5 0 0 1 0 12" stroke="#5B3FE0" stroke-width="2.2" fill="none" stroke-linecap="round"/></svg>'
ICO_SPK_L = ICO_SPK.replace('#5B3FE0', '#7B5CFF')
ICO_BUCH = '<svg viewBox="0 0 48 48"><path d="M6 10c6-3 12-3 18 1v29c-6-4-12-4-18-1z" fill="currentColor" opacity=".55"/><path d="M42 10c-6-3-12-3-18 1v29c6-4 12-4 18-1z" fill="currentColor"/></svg>'
ICO_SPIEL = '<svg viewBox="0 0 48 48"><path d="M8 16h11c-2-4 0-9 5-9s7 5 5 9h11v10c-4-2-9 0-9 5s5 7 9 5v6H8V32c4 2 9 0 9-5s-5-7-9-5z" fill="currentColor"/></svg>'
ICO_PFEIL = '<svg viewBox="0 0 24 24"><path d="M5 12h13M12.5 5.5 19 12l-6.5 6.5" stroke="#fff" stroke-width="3.4" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>'
ICO_NOCHMAL = '<svg viewBox="0 0 24 24"><path d="M5 12a7 7 0 1 0 2.2-5.1M5 4v4.5h4.5" stroke="#5B3FE0" stroke-width="3" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>'
ICO_KASSE = '<svg viewBox="0 0 24 24"><path d="M5 12.5l4.5 4.5L19 7.5" stroke="#fff" stroke-width="3.6" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>'
ICO_ZURUECK = '<svg viewBox="0 0 24 24"><path d="M9 7 4.5 11.5 9 16M5 11.5h9a5 5 0 0 1 0 10h-2" stroke="#5B3FE0" stroke-width="3" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>'


def top(links='', mitte='', rechts=True, sterne=24, muenzen='auto'):
    if muenzen == 'auto':
        muenzen = 38 if sterne is not None else None
    r = f'<div class="rund">{ICO_SPK}</div>' if rechts else ''
    z = (f'<div class="zaehler">{P("stern")}{sterne}</div>' if sterne is not None else '') + (f'<div class="zaehler">{P("muenze")}{muenzen}</div>' if muenzen is not None else '')
    return f'<div class="top">{links}{mitte}<div class="sp"></div>{z}{r}</div>'


BACK = f'<div class="rund">{ICO_BACK}</div>'


def nav(an='spielen'):
    a = 'class="an"'
    return (f'<div class="nav"><a {a if an == "spielen" else ""}>{ICO_SPIEL}Spielen</a>'
            f'<a {a if an == "buch" else ""}>{ICO_BUCH}Stickerbuch</a></div>')


def wizzy_blase(text, h=150, jubel=False):
    return (f'<div class="wizzy-zeile" style="padding:0 34px">{P("wizzy_jubel" if jubel else "wizzy", style=f"height:{h}px;flex:none")}'
            f'<div class="blase" style="margin-bottom:{int(h * .32)}px"><div>{text}</div><div class="laut">{ICO_SPK_L}</div></div></div>')


def sterne_reihe(n, von=3, gr=40):
    return '<div class="sterne">' + ''.join(P('stern' if i < n else 'stern_leer', style=f'width:{gr}px;height:{gr}px') for i in range(von)) + '</div>'


def page(name, body, bg='bg_wiese'):
    html = (f'<!doctype html><html><head><meta charset="utf-8"><style>{CSS}</style></head><body>'
            f'<div class="screen">{P(bg, "bg") if bg else ""}{body}</div></body></html>')
    with open(os.path.join(HERE, f'{name}.html'), 'w') as f:
        f.write(html)
    return name


S = []

# ------------------------------------------------------------ 01 Home / Spieleauswahl
SPIELE = [
    ('Puzzeln', 'linear-gradient(160deg,#9C82FF,#6A4BEB)', '#5B3FE0', f'{P("puzzleteil", style="width:118px;transform:rotate(-12deg);filter:brightness(1.6) saturate(.5)")}'
     f'{P("sticker_stern", style="width:96px;margin-left:-26px;margin-top:40px")}', 2, '7 / 15'),
    ('Schatzsuche', 'linear-gradient(160deg,#5FD0E8,#2E9EC9)', '#1F7FA8', f'{P("truhe_offen", style="width:150px")}{P("kristall_pink", style="width:64px;margin-left:-30px;margin-top:70px")}', 3, '2 / 4'),
    ('Mathe-Markt', 'linear-gradient(160deg,#FFB36B,#FF7A45)', '#D9572A', f'{P("geld/apfel.png", style="width:92px")}{P("geld/schein_10.png", style="width:120px;margin-left:-20px;margin-top:56px;transform:rotate(-8deg)")}', 1, '1 / 4'),
    ('Rechen-Duell', 'linear-gradient(160deg,#6EE08F,#22A85E)', '#178246', f'{P("drache", style="width:150px")}', 0, '0 / 4'),
]


def spielkarte(t, grad, rand, bild, st, txt):
    return (f'<div style="position:relative;height:360px;border-radius:40px;background:{grad};box-shadow:0 10px 0 {rand},0 18px 34px rgba(42,30,92,.25);overflow:hidden;padding:22px 24px">'
            f'<div style="position:absolute;right:-40px;top:-40px;width:200px;height:200px;border-radius:50%;background:rgba(255,255,255,.15)"></div>'
            f'<div style="height:214px;display:flex;align-items:center;justify-content:center">{bild}</div>'
            f'<div class="f" style="font-weight:700;font-size:36px;color:#fff;text-shadow:0 3px 0 rgba(0,0,0,.15)">{t}</div>'
            f'<div style="display:flex;align-items:center;gap:10px;margin-top:8px">{sterne_reihe(st, 3, 34)}'
            f'<span class="f" style="margin-left:auto;font-weight:600;font-size:24px;color:#fff;background:rgba(0,0,0,.16);padding:4px 14px;border-radius:16px">{txt}</span></div></div>')


home = (top(links=f'<div class="zaehler" style="padding-left:8px">{P("wizzy", style="width:52px;height:52px")}<span>Stufe 4</span></div>')
        + '<div style="height:30px"></div>' + wizzy_blase('Was spielen wir heute?', 170)
        + '<div style="display:grid;grid-template-columns:1fr 1fr;gap:28px;padding:26px 34px 0">'
        + ''.join(spielkarte(*s) for s in SPIELE) + '</div>' + nav('spielen'))
S.append(page('01_home', home))

# ------------------------------------------------------------ 02 Puzzle
def board(fehlt=(2, 5, 7), motiv='motive_05.png', size=600):
    z = size / 3
    cells = ''
    for i in range(9):
        x, y = i % 3, i // 3
        if i in fehlt:
            cells += (f'<div style="width:{z}px;height:{z}px;border-radius:14px;background:rgba(123,92,255,.10);border:4px dashed rgba(123,92,255,.45)"></div>')
        else:
            cells += (f'<div style="width:{z}px;height:{z}px;border-radius:14px;background:url(parts/{motiv}) -{x * z}px -{y * z}px/{size}px {size}px;'
                      f'box-shadow:inset 0 0 0 3px rgba(255,255,255,.6)"></div>')
    return (f'<div class="karte" style="padding:20px;margin:0 auto;width:{size + 52}px"><div style="display:grid;grid-template-columns:repeat(3,{z}px);gap:6px">{cells}</div></div>')


def teil(i, motiv='motive_05.png', size=600, rot=0, g=170):
    z = size / 3
    x, y = i % 3, i // 3
    k = g / z
    return (f'<div style="width:{g}px;height:{g}px;border-radius:16px;background:url(parts/{motiv}) -{x * z * k}px -{y * z * k}px/{size * k}px {size * k}px;'
            f'box-shadow:0 0 0 5px #fff,0 12px 20px rgba(42,30,92,.28);transform:rotate({rot}deg)"></div>')


fortschritt = (f'<div class="karte" style="display:flex;align-items:center;gap:18px;padding:16px 24px;margin:22px 34px 0">'
               f'{P("sticker_herz", style="width:76px;filter:grayscale(.2)")}'
               f'<div style="flex:1"><div class="f" style="font-weight:600;font-size:28px">Sticker 2 · Teil 2 von 3</div>'
               f'<div class="balken" style="background:#EDE8FF;margin-top:10px"><i style="width:66%"></i></div></div></div>')
puzzle = (top(sterne=24, muenzen=38) + fortschritt + '<div style="height:28px"></div>' + board()
          + '<div style="display:flex;justify-content:center;gap:44px;margin-top:38px">' + teil(2, rot=-6) + teil(5, rot=5) + teil(7, rot=-3) + '</div>'
          + nav('spielen'))
S.append(page('02_puzzle', puzzle))

# ------------------------------------------------------------ 03 Puzzle gelöst (Sticker-Teil)
konfetti = ''.join(f'<i style="position:absolute;left:{x}px;top:{y}px;width:{w}px;height:{h}px;border-radius:4px;background:{c};transform:rotate({r}deg)"></i>'
                   for x, y, w, h, c, r in [(90, 120, 16, 28, '#FFC93C', 20), (220, 60, 14, 24, '#FF6FA5', -30), (640, 90, 16, 28, '#2FCB9F', 40),
                                            (700, 260, 14, 22, '#7B5CFF', -10), (60, 380, 14, 26, '#4FB8FF', 60), (520, 40, 12, 20, '#FF6B6B', 15),
                                            (380, 150, 12, 22, '#FFC93C', -50), (740, 460, 14, 24, '#FF6FA5', 30), (130, 640, 12, 20, '#2FCB9F', -20),
                                            (680, 700, 14, 24, '#FFC93C', 50), (40, 900, 14, 22, '#7B5CFF', 10), (720, 980, 12, 22, '#4FB8FF', -40)])
geloest = (top() + '<div style="height:28px"></div>' + fortschritt.replace('Teil 2 von 3', 'Teil 3 von 3').replace('66%', '100%') + '<div style="height:28px"></div>'
           + board(fehlt=()) + '<div class="dim"></div>'
           + f'<div class="ov" style="inset:0;pointer-events:none">{konfetti}</div>'
           + '<div class="ov karte" style="left:80px;right:80px;top:250px;padding:44px 40px 46px;text-align:center;border-radius:48px">'
           + '<div class="f" style="font-weight:700;font-size:52px;color:var(--lila-d)">Super gemacht!</div>'
           + '<div style="position:relative;width:340px;height:340px;margin:20px auto 10px">'
           + '<div style="position:absolute;inset:0;border-radius:50%;background:radial-gradient(circle,#FFF4C2 0,#FFF4C200 70%)"></div>'
           + P('sticker_herz', style='position:absolute;inset:20px;width:300px')
           + '</div>'
           + '<div style="display:flex;justify-content:center;gap:14px;margin-bottom:12px">'
           + ''.join(f'<div style="width:86px;height:26px;border-radius:13px;background:{c}"></div>' for c in ('#FF6B6B', '#FF6B6B', '#FF6B6B')) + '</div>'
           + '<div class="f" style="font-weight:600;font-size:30px;color:var(--ink2)">Sticker komplett!</div>'
           + f'<div style="display:flex;justify-content:center;gap:16px;margin:26px 0 34px"><span class="badge" style="background:#FFF4D1;color:#8A5A00">{P("stern", style="width:34px")}+1</span>'
           + f'<span class="badge" style="background:#EDE8FF;color:var(--lila-d)">+10 Punkte</span></div>'
           + f'<div class="btn" style="margin:0 40px">Weiter {ICO_PFEIL}</div></div>')
S.append(page('03_puzzle_geschafft', geloest))

# ------------------------------------------------------------ 04 Stickerbuch
def slot(inhalt, zustand='voll', teile=3):
    if zustand == 'voll':
        return f'<div class="karte" style="height:210px;display:grid;place-items:center;background:#FFFDF8">{P(inhalt, style="width:170px")}</div>'
    if zustand == 'aktuell':
        balken = ''.join(f'<div style="flex:1;height:14px;border-radius:7px;background:{"#7B5CFF" if i < teile else "#E3DDFB"}"></div>' for i in range(3))
        return (f'<div class="karte" style="height:210px;position:relative;display:grid;place-items:center;box-shadow:0 0 0 6px var(--gelb),0 6px 0 6px var(--gelb-d),0 14px 30px rgba(42,30,92,.18)">'
                f'{P(inhalt, style="width:130px;filter:grayscale(1) opacity(.35);margin-top:-26px")}'
                f'<div style="position:absolute;left:22px;right:22px;bottom:20px;display:flex;gap:6px">{balken}</div>'
                f'<div style="position:absolute;right:-12px;top:-12px;width:64px;height:64px;border-radius:50%;background:var(--mint);box-shadow:0 5px 0 var(--mint-d);display:grid;place-items:center">'
                f'<svg width="30" height="30" viewBox="0 0 24 24"><path d="M8 5v14l11-7z" fill="#fff"/></svg></div></div>')
    return (f'<div style="height:210px;border-radius:32px;border:4px dashed #C9BEF5;background:rgba(255,255,255,.45);display:grid;place-items:center">'
            f'<svg width="54" height="54" viewBox="0 0 24 24"><rect x="5" y="10.5" width="14" height="10" rx="3" fill="#B9ADEB"/><path d="M8 10.5V8a4 4 0 0 1 8 0v2.5" stroke="#B9ADEB" stroke-width="2.6" fill="none"/></svg></div>')


reiter = ''.join(f'<div class="badge" style="height:64px;font-size:26px;{"background:var(--lila);color:#fff;box-shadow:0 5px 0 var(--lila-d)" if i == 0 else "background:#fff;color:var(--ink2);box-shadow:0 5px 0 #DCD5F7"}">{P(ic, style="width:40px")}{t}</div>'
                for i, (t, ic) in enumerate([('Puzzle', 'sticker_stern'), ('Schätze', 'truhe'), ('Markt', 'muenze'), ('Urkunden', 'liga_gold')]))
buch = (top(links='<div class="titel">Mein Stickerbuch</div>', sterne=24, muenzen=None)
        + f'<div style="display:flex;gap:12px;padding:24px 34px 0">{reiter}</div>'
        + '<div style="margin:26px 34px 0;padding:34px 30px;border-radius:44px;background:linear-gradient(180deg,#FFF3DD,#FFE6BF);box-shadow:inset 0 0 0 6px #fff,0 10px 0 #E9C58E,0 20px 40px rgba(42,30,92,.18)">'
        + '<div style="display:flex;align-items:center;gap:16px;margin-bottom:24px"><div class="f" style="font-weight:700;font-size:32px">Puzzle-Sticker</div><div class="sp"></div>'
        + f'<div class="zaehler" style="height:52px;font-size:24px">{P("stern", style="width:34px;height:34px")}2 / 5</div></div>'
        + '<div style="display:grid;grid-template-columns:repeat(3,1fr);gap:24px">'
        + slot('sticker_stern') + slot('sticker_herz') + slot('sticker_blume', 'aktuell', 1) + slot('', 'zu') + slot('', 'zu')
        + '<div style="height:210px;border-radius:32px;display:grid;place-items:center">' + P('wizzy', style='height:170px;opacity:.9') + '</div>'
        + '</div></div>'
        + '<div style="height:24px"></div>' + wizzy_blase('Noch 2 Puzzles bis zur Blume!', 120)
        + nav('buch'))
S.append(page('04_stickerbuch', buch))

# ------------------------------------------------------------ 05 Schatzsuche
fackeln = ''.join(P('flamme' if i < 4 else 'flamme', style=f'width:34px;{"" if i < 4 else "filter:grayscale(1) opacity(.4)"}') for i in range(6))
schatz = (top(links=BACK, mitte=f'<div class="zaehler" style="gap:4px;padding:0 18px">{fackeln}</div>', sterne=None)
          + P('truhe_offen', style='position:absolute;left:300px;top:200px;width:200px')
          + P('truhe', style='position:absolute;left:220px;top:440px;width:180px;filter:drop-shadow(0 0 24px rgba(255,236,150,.9))')
          + P('wizzy', style='position:absolute;left:400px;top:470px;width:120px')
          + P('truhe', style='position:absolute;left:290px;top:650px;width:150px;opacity:.85')
          + '<div style="flex:1"></div>'
          + '<div style="position:relative;margin:0 40px 8px;display:flex;justify-content:center"><div class="badge" style="background:var(--lila);color:#fff;box-shadow:0 5px 0 var(--lila-d)">Zauberspruch</div></div>'
          + '<div class="spruch">7 <span style="color:var(--lila)">+</span> 5 = <div class="frage">?</div></div>'
          + '<div style="height:34px"></div><div class="antworten">'
          + ''.join(f'<div class="antwort">{P("kristall_" + c)}<span>{n}</span></div>' for c, n in [('lila', 11), ('mint', 12), ('gelb', 13), ('pink', 10)])
          + '</div><div style="height:46px"></div>')
S.append(page('05_schatzsuche', schatz, 'bg_karte'))

# ------------------------------------------------------------ 06 Mathe-Markt
ware = lambda img, preis: (f'<div style="display:flex;flex-direction:column;align-items:center;gap:10px">{P(img, style="height:150px")}'
                           f'<div class="f" style="background:#fff;border-radius:16px;padding:4px 16px;font-weight:700;font-size:30px;box-shadow:0 4px 0 #E9C58E;'
                           f'position:relative">{preis} €</div></div>')
geld = lambda img, w, rot=0: P(f'geld/{img}.png', style=f'width:{w}px;transform:rotate({rot}deg);filter:drop-shadow(0 6px 6px rgba(0,0,0,.25))')
markt = (top(links=BACK, sterne=None, muenzen=None) + P('markise', style='width:800px;margin-top:20px')
         + '<div style="display:flex;justify-content:space-around;align-items:flex-end;padding:40px 60px 0;height:290px">'
         + ware('geld/apfel.png', 2) + ware('geld/ball.png', 5) + ware('geld/buch.png', 8) + '</div>'
         + '<div style="height:14px;margin:6px 40px 0;border-radius:7px;background:#C98B54"></div>'
         + '<div style="height:40px"></div>' + wizzy_blase('Ich nehme den <b style="color:var(--lila-d)">Ball</b> und das <b style="color:var(--lila-d)">Buch</b>. Wie viel kostet das?', 160)
         + '<div class="karte" style="margin:24px 34px 0;padding:22px 26px;display:flex;align-items:center;gap:18px;background:#FFFDF8">'
         + '<div style="flex:1;display:flex;gap:12px;align-items:center;min-height:150px">' + geld('schein_10', 190, -4) + geld('muenze_e2', 88) + geld('muenze_e1', 80) + '</div>'
         + '<div style="text-align:right"><div style="font-weight:800;font-size:22px;color:var(--ink2)">Auf dem Tisch</div><div class="f" style="font-weight:700;font-size:76px;color:var(--mint-d)">13 €</div></div></div>'
         + '<div style="display:flex;gap:18px;align-items:center;justify-content:center;padding:40px 30px 0">'
         + geld('muenze_e1', 100) + geld('muenze_e2', 110) + geld('schein_5', 200) + '</div><div style="display:flex;gap:24px;justify-content:center;padding-top:18px">' + geld('schein_10', 206) + geld('schein_20', 212) + '</div>'
         + f'<div style="display:flex;gap:20px;padding:30px 34px 40px;margin-top:auto"><div class="btn weiss" style="flex:1">{ICO_ZURUECK}Zurück</div>'
         + f'<div class="btn" style="flex:1.6">{ICO_KASSE}Bezahlen</div></div>')
S.append(page('06_mathe_markt', markt, 'bg_markt'))

# ------------------------------------------------------------ 07 Rechen-Duell
def spieler(name, bild, n, rechts=False):
    return (f'<div class="karte" style="flex:1;padding:14px 18px;display:flex;align-items:center;gap:12px;{"flex-direction:row-reverse;text-align:right" if rechts else ""}">'
            f'<div style="width:66px;height:66px;border-radius:50%;background:{"#E4FBEA" if rechts else "#EDE8FF"};display:grid;place-items:center;overflow:hidden">{bild}</div>'
            f'<div style="flex:1"><div class="f" style="font-weight:700;font-size:26px">{name}</div>'
            f'<div class="sterne" style="margin-top:4px;{"justify-content:flex-end" if rechts else ""}">'
            + ''.join(P('stern' if i < n else 'stern_leer', style='width:28px;height:28px') for i in range(5)) + '</div></div></div>')


duell = (top(links=BACK, mitte=f'<div class="badge" style="background:#fff;color:var(--ink);height:60px;box-shadow:0 4px 0 #D9D2F5">{P("liga_silber", style="width:40px")}Silber-Liga</div>', sterne=None)
         + '<div style="display:flex;gap:16px;align-items:center;padding:24px 34px 0">' + spieler('Du', P('wizzy', style='width:60px;margin-top:10px'), 3)
         + '<div class="f" style="font-weight:700;font-size:30px;color:#fff">VS</div>' + spieler('Funki', P('drache', style='width:66px;margin-top:12px'), 2, True) + '</div>'
         + '<div style="display:flex;justify-content:center;gap:14px;margin-top:20px">'
         + f'<span class="badge" style="background:linear-gradient(90deg,#FF8A3D,#FF5A36);color:#fff;box-shadow:0 5px 0 #C9431F">{P("flamme", style="width:28px")}3 richtig · ×2</span>'
         + '<span class="badge" style="background:rgba(255,255,255,.9);color:var(--lila-d)">240 Punkte</span></div>'
         + '<div style="position:relative;flex:1">' + P('drache_denkt', style='position:absolute;left:230px;top:120px;width:340px')
         + '<div style="position:absolute;left:520px;top:80px;background:#fff;border-radius:26px;padding:12px 20px;font-weight:800;font-size:24px;box-shadow:0 5px 0 #DCD5F7">Hmm … 6 mal 4 …</div></div>'
         + '<div class="spruch">6 <span style="color:var(--lila)">×</span> 4 = <div class="frage">?</div></div>'
         + '<div style="height:36px"></div><div class="antworten blasen">'
         + ''.join(f'<div class="antwort"><span>{n}</span></div>' for n in (20, 24, 28, 18)) + '</div>'
         + '<div style="height:64px"></div>')
S.append(page('07_rechen_duell', duell, 'bg_arena'))

# ------------------------------------------------------------ 08 Liga
def liga(stufe, name, zustand, siege=0):
    an = zustand == 'aktuell'
    zu = zustand == 'zu'
    inhalt = (f'<div style="display:flex;gap:8px;margin-top:10px">' + ''.join(
        f'<div style="width:44px;height:44px;border-radius:50%;background:{"var(--mint)" if i < siege else "#EDE8FF"};display:grid;place-items:center">'
        f'{"<svg width=24 height=24 viewBox=&quot;0 0 24 24&quot;><path d=&quot;M5 12.5l4.5 4.5L19 7.5&quot; stroke=&quot;#fff&quot; stroke-width=&quot;3.4&quot; fill=&quot;none&quot; stroke-linecap=&quot;round&quot;/></svg>" if i < siege else ""}</div>'
        for i in range(3)) + '<span style="margin-left:8px;align-self:center;font-weight:800;font-size:22px;color:var(--ink2)">Siege</span></div>') if an else (
        '<div style="font-weight:800;font-size:22px;color:var(--mint-d);margin-top:6px">Urkunde geschafft!</div>' if not zu else
        '<div style="font-weight:800;font-size:22px;color:var(--ink2);margin-top:6px">Noch gesperrt</div>')
    rahmen = 'box-shadow:0 0 0 6px var(--gelb),0 6px 0 6px var(--gelb-d),0 18px 34px rgba(42,30,92,.25);' if an else ''
    return (f'<div class="karte" style="display:flex;align-items:center;gap:24px;padding:22px 30px;{rahmen}{"opacity:.6" if zu else ""}">'
            f'{P("liga_" + stufe, style=f"width:{110 if an else 90}px;{"filter:grayscale(1)" if zu else ""}")}'
            f'<div style="flex:1"><div class="f" style="font-weight:700;font-size:{38 if an else 32}px">{name}</div>{inhalt}</div>'
            + (f'<div class="btn" style="height:84px;padding:0 30px;font-size:30px">Spielen</div>' if an else '') + '</div>')


ligaseite = (top(links=BACK + '<div class="titel" style="color:#fff">Ligen</div>', sterne=None)
             + '<div style="display:flex;justify-content:center;margin-top:10px">' + P('drache_freut', style='height:220px') + '</div>'
             + '<div style="display:flex;flex-direction:column;gap:22px;padding:10px 40px 0">'
             + liga('gold', 'Gold-Liga', 'zu') + liga('silber', 'Silber-Liga', 'aktuell', 2) + liga('bronze', 'Bronze-Liga', 'fertig') + liga('holz', 'Holz-Liga', 'fertig')
             + '</div><div style="flex:1"></div>' + wizzy_blase('Noch <b>1 Sieg</b> bis zur Silber-Urkunde!', 140) + '<div style="height:50px"></div>')
S.append(page('08_ligen', ligaseite, 'bg_arena'))

# ------------------------------------------------------------ 09 Rundenende (gemeinsam für alle Spiele)
ende = (top(links=BACK, sterne=None) + f'<div class="ov" style="inset:0">{konfetti}</div>'
        + '<div style="display:flex;justify-content:center;margin-top:20px">' + P('wizzy_jubel', style='height:300px') + '</div>'
        + '<div class="karte" style="margin:10px 50px 0;padding:40px 40px 44px;text-align:center;border-radius:48px">'
        + '<div class="f" style="font-weight:700;font-size:54px;color:var(--lila-d)">Runde geschafft!</div>'
        + '<div style="display:flex;justify-content:center;gap:12px;margin:22px 0 10px">'
        + P('stern', style='width:110px;margin-top:30px') + P('stern', style='width:140px') + P('stern_leer', style='width:110px;margin-top:30px') + '</div>'
        + '<div style="display:flex;justify-content:center;gap:16px;margin-top:18px">'
        + '<span class="badge" style="background:#EDE8FF;color:var(--lila-d)">+6 XP</span>'
        + f'<span class="badge" style="background:#FFF4D1;color:#8A5A00">{P("muenze", style="width:34px")}+5</span></div>'
        + '<div style="margin:30px auto 0;width:420px;padding:20px;border-radius:30px;background:#FFF6E3;display:flex;align-items:center;gap:18px">'
        + P('sticker_krone', style='width:110px') + '<div style="text-align:left"><div style="font-weight:800;font-size:22px;color:var(--ink2)">Neuer Sticker</div>'
        + '<div class="f" style="font-weight:700;font-size:32px">Schatz-Krone</div></div></div></div>'
        + f'<div style="display:flex;gap:20px;padding:0 50px 50px;margin-top:auto"><div class="btn weiss" style="flex:1">{ICO_NOCHMAL}Nochmal</div>'
        + f'<div class="btn" style="flex:1">Fertig {ICO_PFEIL}</div></div>')
S.append(page('09_rundenende', ende))

# ------------------------------------------------------------ 10 Abschluss-Feier (Buch voll)
feier = ('<div style="position:absolute;inset:0;background:radial-gradient(circle at 50% 38%,#8F74FF 0,#5B3FE0 45%,#2E1F8C 100%)"></div>'
         + f'<div class="ov" style="inset:0">{konfetti}</div>'
         + '<div style="height:90px"></div><div class="f" style="text-align:center;font-weight:700;font-size:64px;color:#fff;text-shadow:0 5px 0 rgba(0,0,0,.18)">Buch voll!</div>'
         + '<div style="text-align:center;font-weight:800;font-size:28px;color:#E3DBFF;margin-top:6px">Du hast alle 5 Sticker gesammelt.</div>'
         + '<div style="position:relative;height:430px;margin-top:20px">'
         + '<div style="position:absolute;left:150px;top:10px;width:500px;height:500px;border-radius:50%;background:radial-gradient(circle,rgba(255,236,150,.55) 0,rgba(255,236,150,0) 65%)"></div>'
         + P('sticker_krone', style='position:absolute;left:220px;top:30px;width:360px')
         + P('wizzy_jubel', style='position:absolute;left:520px;top:230px;width:200px')
         + '</div>'
         + '<div style="display:flex;justify-content:center;gap:16px;margin-top:10px">'
         + ''.join(P(f'sticker_{n}', style='width:118px;background:rgba(255,255,255,.16);border-radius:30px;padding:8px') for n in ('stern', 'herz', 'blume', 'krone', 'ballon')) + '</div>'
         + f'<div style="display:flex;flex-direction:column;gap:22px;padding:0 90px 70px;margin-top:auto"><div class="btn gelb">{ICO_BUCH.replace("currentColor", "#5A3A00")}Stickerbuch ansehen</div>'
         + f'<div class="btn weiss">{ICO_NOCHMAL}Nochmal von vorn</div></div>')
S.append(page('10_buch_voll', feier, None))

# ------------------------------------------------------------ 11 Eltern: Ton-Einstellungen
def segment(t, sub, an):
    return (f'<div style="flex:1;border-radius:30px;padding:24px 24px;{"background:var(--lila);color:#fff;box-shadow:0 6px 0 var(--lila-d)" if an else "background:#F4F1FF;color:var(--ink)"}">'
            f'<div class="f" style="font-weight:700;font-size:30px">{t}</div><div style="font-weight:700;font-size:21px;opacity:.8;margin-top:4px">{sub}</div></div>')


regler = lambda t, w: (f'<div style="display:flex;align-items:center;gap:18px;margin-top:22px"><div style="width:150px;font-weight:800;font-size:24px">{t}</div>'
                       f'<div style="flex:1;height:18px;border-radius:9px;background:#EDE8FF;position:relative"><i style="position:absolute;left:0;top:0;bottom:0;width:{w}%;border-radius:9px;background:var(--lila)"></i>'
                       f'<i style="position:absolute;left:calc({w}% - 20px);top:-11px;width:40px;height:40px;border-radius:50%;background:#fff;box-shadow:0 3px 8px rgba(42,30,92,.3)"></i></div></div>')
eltern = (home + '<div class="dim"></div>'
          + '<div class="ov" style="left:0;right:0;bottom:0;background:#fff;border-radius:48px 48px 0 0;padding:20px 44px 54px">'
          + '<div style="width:90px;height:10px;border-radius:5px;background:#E3DDFB;margin:0 auto 26px"></div>'
          + '<div style="display:flex;align-items:center;gap:14px"><div class="titel">Für Eltern</div><div class="sp"></div>'
          + '<span class="badge" style="background:#F4F1FF;color:var(--ink2);font-size:22px">langer Druck auf 🔊</span></div>'
          + '<div style="font-weight:800;font-size:24px;color:var(--ink2);margin:30px 0 14px">Lautstärke</div>'
          + '<div style="display:flex;gap:18px">' + segment('Standard', 'Musik und Effekte normal', True) + segment('Kindergarten', 'Effekte leiser', False) + '</div>'
          + regler('Musik', 45) + regler('Effekte', 70)
          + '<div style="font-weight:800;font-size:24px;color:var(--ink2);margin:36px 0 14px">Sticker-Welt</div>'
          + '<div style="display:flex;gap:18px">'
          + f'<div style="flex:1;border-radius:30px;padding:18px;background:#FFF0F7;box-shadow:0 0 0 5px var(--pink);display:flex;align-items:center;gap:12px">{P("sticker_einhorn", style="width:80px")}<div class="f" style="font-weight:700;font-size:28px">Prinzessinnen</div></div>'
          + f'<div style="flex:1;border-radius:30px;padding:18px;background:#EEF7FF;display:flex;align-items:center;gap:12px">{P("sticker_feuerwehr", style="width:80px")}<div class="f" style="font-weight:700;font-size:28px">Fahrzeuge</div></div>'
          + '</div></div>')
S.append(page('11_eltern', eltern))

# ------------------------------------------------------------ 12 Sticker-Welten (Auswahl beim ersten Start)
def welt(titel, grad, rand, sticker):
    st = ''.join(P(f'sticker_{n}', style=f'width:140px;transform:rotate({r}deg)') for n, r in zip(sticker, (-8, 4, -3, 7)))
    return (f'<div style="border-radius:48px;padding:30px 30px 34px;background:{grad};box-shadow:0 10px 0 {rand},0 20px 40px rgba(42,30,92,.2)">'
            f'<div style="display:grid;grid-template-columns:repeat(4,1fr);gap:4px;justify-items:center">{st}</div>'
            f'<div style="display:flex;align-items:center;margin-top:18px"><div class="f" style="font-weight:700;font-size:44px;color:#fff;text-shadow:0 3px 0 rgba(0,0,0,.15)">{titel}</div>'
            f'<div class="sp"></div><div style="width:80px;height:80px;border-radius:50%;background:#fff;display:grid;place-items:center;box-shadow:0 6px 0 rgba(0,0,0,.15)">'
            f'<svg width="38" height="38" viewBox="0 0 24 24"><path d="M8 5v14l11-7z" fill="{rand}"/></svg></div></div></div>')


welten = ('<div style="height:70px"></div>' + wizzy_blase('Welche Sticker möchtest du sammeln?', 190)
          + '<div style="display:flex;flex-direction:column;gap:40px;padding:34px 40px 0">'
          + welt('Prinzessinnen', 'linear-gradient(160deg,#FF9AC9,#B76BFF)', '#9446D9', ('einhorn', 'krone', 'schloss', 'zauberstab'))
          + welt('Fahrzeuge', 'linear-gradient(160deg,#5FC4FF,#3A7BFF)', '#2557D6', ('feuerwehr', 'rennauto', 'bagger', 'zug'))
          + '</div><div style="text-align:center;font-weight:800;font-size:24px;color:var(--ink2);margin-top:30px">Später änderbar unter „Für Eltern“</div>')
S.append(page('12_sticker_welten', welten))


def render(names):
    for n in names:
        subprocess.run(['google-chrome', '--headless=new', '--no-sandbox', '--hide-scrollbars', '--force-device-scale-factor=1',
                        '--window-size=800,1280', f'--screenshot={OUT}/{n}.png', f'file://{HERE}/{n}.html'],
                       stderr=subprocess.DEVNULL, stdout=subprocess.DEVNULL, check=True)


if __name__ == '__main__':
    render([a for a in S if len(sys.argv) < 2 or any(x in a for x in sys.argv[1:])])
    print(len(S), 'Screens')
