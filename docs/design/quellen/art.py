"""SVG-Grafiken für die Wizzydo-Entwürfe (Stil: verzaubertes Bilderbuch, weiche Verläufe)."""

import os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'parts')
os.makedirs(OUT, exist_ok=True)


def svg(vb, body, defs=''):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{vb}"><defs>{defs}</defs>{body}</svg>'


def lg(i, c1, c2, x1=0, y1=0, x2=0, y2=1):
    return f'<linearGradient id="{i}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="{c1}"/><stop offset="1" stop-color="{c2}"/></linearGradient>'


def rg(i, c1, c2, cx=.35, cy=.3, r=.8):
    return f'<radialGradient id="{i}" cx="{cx}" cy="{cy}" r="{r}"><stop offset="0" stop-color="{c1}"/><stop offset="1" stop-color="{c2}"/></radialGradient>'


def star_path(cx, cy, R, r=None, n=5, rot=-90):
    import math
    r = r or R * .48
    pts = []
    for i in range(n * 2):
        a = math.radians(rot + i * 180 / n)
        rr = R if i % 2 == 0 else r
        pts.append(f'{cx + rr * math.cos(a):.1f},{cy + rr * math.sin(a):.1f}')
    return 'M' + ' L'.join(pts) + 'Z'


def rstar(cx, cy, R, fill, sw=0, stroke='none', r=None):
    """Weicher Stern über stroke-linejoin round."""
    return f'<path d="{star_path(cx, cy, R, r)}" fill="{fill}" stroke="{stroke if sw else fill}" stroke-width="{sw or R * .28:.1f}" stroke-linejoin="round"/>'


# ---------------------------------------------------------------- Wizzy (Eule mit Zauberhut)
def wizzy(pose='normal', u='w'):
    d = (lg(f'{u}b', '#9C82FF', '#6A4BEB') + lg(f'{u}h', '#3B2C8F', '#22185E') + lg(f'{u}bel', '#FFF7E6', '#FFE3B8')
         + rg(f'{u}e', '#FFFFFF', '#E9E6FF', .4, .35, .7) + lg(f'{u}w', '#8063F5', '#5537D6'))
    wing_l = f'<path d="M48 120 C20 125 14 160 30 182 C42 170 52 150 56 132Z" fill="url(#{u}w)"/>'
    wing_r = f'<path d="M152 120 C180 125 186 160 170 182 C158 170 148 150 144 132Z" fill="url(#{u}w)"/>'
    if pose == 'jubel':
        wing_l = f'<path d="M50 122 C26 108 14 80 22 58 C40 66 54 92 60 116Z" fill="url(#{u}w)"/>'
        wing_r = f'<path d="M150 122 C174 108 186 80 178 58 C160 66 146 92 140 116Z" fill="url(#{u}w)"/>'
    eyes = ''
    for ex in (78, 122):
        eyes += (f'<circle cx="{ex}" cy="112" r="22" fill="url(#{u}e)"/>'
                 f'<circle cx="{ex}" cy="112" r="22" fill="none" stroke="#5537D6" stroke-width="2.5" opacity=".35"/>')
        if pose == 'jubel':
            eyes += f'<path d="M{ex - 11} 116 Q{ex} 102 {ex + 11} 116" stroke="#22185E" stroke-width="6" fill="none" stroke-linecap="round"/>'
        else:
            eyes += (f'<circle cx="{ex + 2}" cy="114" r="12" fill="#22185E"/>'
                     f'<circle cx="{ex + 6}" cy="109" r="4.5" fill="#fff"/><circle cx="{ex - 2}" cy="119" r="2" fill="#fff" opacity=".8"/>')
    body = f'''
<ellipse cx="100" cy="212" rx="52" ry="8" fill="#2A1E5C" opacity=".14"/>
{wing_l}{wing_r}
<path d="M100 72 C150 72 162 112 160 150 C158 188 134 208 100 208 C66 208 42 188 40 150 C38 112 50 72 100 72Z" fill="url(#{u}b)"/>
<path d="M100 120 C128 120 138 148 136 170 C134 192 120 202 100 202 C80 202 66 192 64 170 C62 148 72 120 100 120Z" fill="url(#{u}bel)"/>
<g fill="none" stroke="#F2C98A" stroke-width="3" stroke-linecap="round">
<path d="M84 160 q6 6 12 0"/><path d="M104 160 q6 6 12 0"/><path d="M74 176 q6 6 12 0"/><path d="M94 176 q6 6 12 0"/><path d="M114 176 q6 6 12 0"/><path d="M84 191 q6 6 12 0"/><path d="M104 191 q6 6 12 0"/></g>
<path d="M60 96 Q78 84 100 98 Q122 84 140 96" fill="none" stroke="#5537D6" stroke-width="4" stroke-linecap="round" opacity=".5"/>
{eyes}
<path d="M93 128 L107 128 L100 141Z" fill="#FFA62B" stroke="#FFA62B" stroke-width="4" stroke-linejoin="round"/>
<ellipse cx="62" cy="136" rx="8" ry="5" fill="#FF8FB1" opacity=".55"/><ellipse cx="138" cy="136" rx="8" ry="5" fill="#FF8FB1" opacity=".55"/>
<g fill="#FFA62B"><ellipse cx="84" cy="208" rx="10" ry="5"/><ellipse cx="116" cy="208" rx="10" ry="5"/></g>
<g transform="rotate(-10 100 60)">
<path d="M46 84 C70 92 130 92 154 84 C150 76 140 72 130 72 L70 72 C60 72 50 76 46 84Z" fill="#22185E"/>
<path d="M68 76 C78 46 96 18 116 4 C120 14 116 22 122 26 C128 30 136 24 138 30 C128 46 128 62 132 76 C110 80 88 80 68 76Z" fill="url(#{u}h)"/>
<path d="M70 70 C92 75 112 75 132 70 L133 78 C112 83 90 83 69 78Z" fill="#FFC93C"/>
{rstar(100, 50, 9, '#FFC93C')}{rstar(118, 32, 5, '#FFE48A')}<circle cx="86" cy="60" r="2.5" fill="#FFE48A"/>
<circle cx="138" cy="31" r="6" fill="#FFC93C"/></g>
'''
    return svg('0 -8 200 228', body, d)


# ---------------------------------------------------------------- Drache Funki
def drache(stimmung='normal', u='d'):
    d = lg(f'{u}b', '#6EE08F', '#2FB36A') + lg(f'{u}bel', '#FFF4C7', '#FFD97A') + lg(f'{u}f', '#FF9BC4', '#FF6A9E')
    mund = '<path d="M86 118 Q100 130 114 118" stroke="#1B4D33" stroke-width="5" fill="none" stroke-linecap="round"/>'
    augen = ''
    for ex in (82, 118):
        if stimmung == 'freut':
            augen += f'<path d="M{ex - 10} 98 Q{ex} 86 {ex + 10} 98" stroke="#1B4D33" stroke-width="6" fill="none" stroke-linecap="round"/>'
        else:
            augen += (f'<ellipse cx="{ex}" cy="96" rx="13" ry="15" fill="#fff"/><circle cx="{ex + 2}" cy="98" r="8" fill="#1B4D33"/>'
                      f'<circle cx="{ex + 5}" cy="94" r="3" fill="#fff"/>')
    if stimmung == 'freut':
        mund = '<path d="M84 114 Q100 136 116 114Z" fill="#B23A5E"/><path d="M92 124 Q100 130 108 124" fill="#FF8FB1"/>'
    if stimmung == 'denkt':
        mund = '<path d="M90 120 Q100 116 110 121" stroke="#1B4D33" stroke-width="5" fill="none" stroke-linecap="round"/>'
    body = f'''
<ellipse cx="100" cy="214" rx="64" ry="9" fill="#2A1E5C" opacity=".14"/>
<path d="M150 180 C182 182 196 164 190 142 C186 160 172 168 152 164Z" fill="url(#{u}b)"/>
<path d="M190 142 l10 -10 l-2 14z" fill="url(#{u}f)"/>
<path d="M58 118 C20 92 12 60 26 40 C34 62 50 70 66 74 C58 56 64 42 78 36 C76 60 84 84 92 104Z" fill="url(#{u}f)"/>
<path d="M142 118 C180 92 188 60 174 40 C166 62 150 70 134 74 C142 56 136 42 122 36 C124 60 116 84 108 104Z" fill="url(#{u}f)"/>
<path d="M100 120 C146 120 160 160 156 186 C152 206 132 212 100 212 C68 212 48 206 44 186 C40 160 54 120 100 120Z" fill="url(#{u}b)"/>
<path d="M100 136 C124 136 134 160 132 182 C130 200 118 206 100 206 C82 206 70 200 68 182 C66 160 76 136 100 136Z" fill="url(#{u}bel)"/>
<g stroke="#F0C255" stroke-width="3" fill="none" stroke-linecap="round"><path d="M76 160h48"/><path d="M72 176h56"/><path d="M74 192h52"/></g>
<ellipse cx="62" cy="206" rx="16" ry="8" fill="#2FB36A"/><ellipse cx="138" cy="206" rx="16" ry="8" fill="#2FB36A"/>
<path d="M100 50 C144 50 156 80 154 104 C152 130 130 142 100 142 C70 142 48 130 46 104 C44 80 56 50 100 50Z" fill="url(#{u}b)"/>
<path d="M76 54 l-8 -22 l18 14z M124 54 l8 -22 l-18 14z" fill="#FFC93C" stroke="#FFC93C" stroke-width="4" stroke-linejoin="round"/>
<path d="M88 52 l12 -14 l12 14z" fill="url(#{u}f)"/>
{augen}
<ellipse cx="66" cy="114" rx="9" ry="6" fill="#FF8FB1" opacity=".6"/><ellipse cx="134" cy="114" rx="9" ry="6" fill="#FF8FB1" opacity=".6"/>
<circle cx="93" cy="110" r="2.5" fill="#1B4D33"/><circle cx="107" cy="110" r="2.5" fill="#1B4D33"/>
{mund}
'''
    return svg('0 20 210 204', body, d)


# ---------------------------------------------------------------- Kleinteile
def truhe(offen=False, u='t'):
    d = lg(f'{u}h', '#C77B3E', '#8E4F22') + lg(f'{u}g', '#FFE27A', '#F5A623') + rg(f'{u}glow', '#FFF3B0', '#FFF3B000', .5, .6, .6)
    deckel = (f'<path d="M14 58 C14 26 34 14 70 14 C106 14 126 26 126 58Z" fill="url(#{u}h)"/>'
              f'<path d="M14 58 C14 26 34 14 70 14 C106 14 126 26 126 58" fill="none" stroke="#6B3815" stroke-width="3"/>'
              f'<rect x="30" y="16" width="12" height="42" fill="url(#{u}g)"/><rect x="98" y="16" width="12" height="42" fill="url(#{u}g)"/>')
    glow = ''
    glow = ''
    vorn = ''
    if offen:
        deckel = ''
        glow = (f'<ellipse cx="70" cy="40" rx="76" ry="52" fill="url(#{u}glow)"/>'
                f'<path d="M16 60 C14 30 30 8 70 6 C110 8 126 30 124 60Z" fill="#6B3815"/>'
                f'<path d="M22 58 C22 34 36 16 70 14 C104 16 118 34 118 58Z" fill="url(#{u}h)"/>'
                f'<rect x="32" y="16" width="10" height="42" fill="url(#{u}g)" opacity=".8"/><rect x="98" y="16" width="10" height="42" fill="url(#{u}g)" opacity=".8"/>')
        vorn = (f'<ellipse cx="70" cy="60" rx="54" ry="9" fill="#3E1F08"/>'
                f'<circle cx="50" cy="56" r="11" fill="url(#{u}g)"/><circle cx="72" cy="52" r="12" fill="url(#{u}g)"/><circle cx="92" cy="57" r="10" fill="url(#{u}g)"/>'
                + rstar(60, 44, 9, '#FFF3B0') + rstar(96, 40, 6, '#FFF3B0'))
    body = f'''<ellipse cx="70" cy="114" rx="58" ry="7" fill="#2A1E5C" opacity=".16"/>
{glow}{vorn}<rect x="14" y="56" width="112" height="56" rx="10" fill="url(#{u}h)" stroke="#6B3815" stroke-width="3"/>
<rect x="14" y="56" width="112" height="12" fill="#6B3815" opacity=".35"/>
<rect x="30" y="56" width="12" height="56" fill="url(#{u}g)"/><rect x="98" y="56" width="12" height="56" fill="url(#{u}g)"/>
{deckel}<rect x="58" y="50" width="24" height="26" rx="6" fill="url(#{u}g)" stroke="#B9741A" stroke-width="2"/>
<circle cx="70" cy="61" r="4" fill="#6B3815"/><path d="M68 62h4v8h-4z" fill="#6B3815"/>'''
    return svg('0 -12 140 132', body, d)


def kristall(farbe='lila', u='k'):
    c = {'lila': ('#C8B6FF', '#7B5CFF', '#5B3FE0'), 'mint': ('#B4F5E2', '#34D1A6', '#18A47E'),
         'gelb': ('#FFF0B0', '#FFC93C', '#E39B00'), 'pink': ('#FFD0E3', '#FF6FA5', '#D9407A')}[farbe]
    d = lg(f'{u}a', c[0], c[1]) + lg(f'{u}b', c[1], c[2])
    body = f'''<path d="M60 4 L104 34 L92 104 L28 104 L16 34Z" fill="url(#{u}b)"/>
<path d="M60 4 L104 34 L60 46 L16 34Z" fill="url(#{u}a)"/><path d="M60 46 L92 104 L28 104Z" fill="{c[1]}" opacity=".55"/>
<path d="M16 34 L60 46 L28 104Z" fill="{c[0]}" opacity=".35"/><path d="M60 8 L40 30" stroke="#fff" stroke-width="5" stroke-linecap="round" opacity=".7"/>'''
    return svg('0 0 120 110', body, d)


def muenze_gold(u='mg'):
    d = rg(f'{u}', '#FFF2A8', '#F2A81D', .35, .3, .8)
    return svg('0 0 100 100', f'<circle cx="50" cy="52" r="44" fill="#C77F0A"/><circle cx="50" cy="48" r="44" fill="url(#{u})"/>'
               f'<circle cx="50" cy="48" r="34" fill="none" stroke="#E39B00" stroke-width="3"/>{rstar(50, 48, 18, "#FFDF6B")}'
               f'<path d="M24 30 Q34 16 52 14" stroke="#fff" stroke-width="5" fill="none" stroke-linecap="round" opacity=".7"/>', d)


def stern(u='st', farbe=('#FFE97A', '#FFB300')):
    d = lg(u, farbe[0], farbe[1])
    return svg('0 0 100 100', f'<path d="{star_path(50, 54, 44)}" fill="#D98A00" stroke="#D98A00" stroke-width="12" stroke-linejoin="round"/>'
               f'<path d="{star_path(50, 50, 44)}" fill="url(#{u})" stroke="url(#{u})" stroke-width="12" stroke-linejoin="round"/>'
               f'<path d="M36 36 L46 30" stroke="#fff" stroke-width="6" stroke-linecap="round" opacity=".75"/>', d)


def stern_leer():
    return svg('0 0 100 100', f'<path d="{star_path(50, 52, 44)}" fill="#E3DDFB" stroke="#E3DDFB" stroke-width="12" stroke-linejoin="round"/>'
               f'<path d="{star_path(50, 50, 40)}" fill="#F1EEFF" stroke="#F1EEFF" stroke-width="8" stroke-linejoin="round"/>')


def flamme(u='fl'):
    d = lg(u, '#FFD34D', '#FF5A36')
    return svg('0 0 60 80', f'<path d="M30 4 C40 22 56 30 54 52 C52 70 40 78 30 78 C18 78 6 70 6 52 C6 38 16 32 18 18 C24 26 26 30 30 34 C32 22 30 12 30 4Z" fill="url(#{u})"/>'
               f'<path d="M30 40 C36 50 42 54 40 64 C38 72 34 74 30 74 C24 74 20 70 20 62 C20 54 28 50 30 40Z" fill="#FFF2A8"/>', d)


def puzzleteil(farbe='#7B5CFF'):
    return svg('0 0 110 100', f'<path d="M14 30 H38 C34 22 36 10 48 10 C60 10 62 22 58 30 H84 V54 C92 50 102 52 102 64 C102 76 92 78 84 74 V90 H14 V68 C22 72 32 70 32 60 C32 50 22 48 14 52Z" fill="{farbe}"/>'
               '<path d="M22 38 H34" stroke="#fff" stroke-width="5" stroke-linecap="round" opacity=".5"/>')


def schatzkarte(u='sk'):
    d = lg(u, '#FFF1CF', '#F5D79A')
    return svg('0 0 120 100', f'<path d="M10 14 L42 6 L78 14 L110 6 V86 L78 94 L42 86 L10 94Z" fill="url(#{u})" stroke="#D9A55B" stroke-width="3" stroke-linejoin="round"/>'
               '<path d="M42 6 V86 M78 14 V94" stroke="#D9A55B" stroke-width="2" opacity=".6"/>'
               '<path d="M22 70 C36 62 34 44 52 46 C70 48 66 30 84 26" stroke="#E8574A" stroke-width="4" fill="none" stroke-dasharray="2 8" stroke-linecap="round"/>'
               '<path d="M80 18 l12 12 M92 18 l-12 12" stroke="#E8574A" stroke-width="5" stroke-linecap="round"/>'
               '<path d="M18 78 q8 -10 16 0" stroke="#34D1A6" stroke-width="4" fill="none" stroke-linecap="round"/>', d)


def markise():
    stripes = ''.join(f'<path d="M{x} 0 h40 v34 a20 20 0 0 1 -40 0z" fill="{"#FF6B6B" if i % 2 == 0 else "#FFFFFF"}"/>' for i, x in enumerate(range(0, 800, 40)))
    return svg('0 0 800 56', stripes + '<rect width="800" height="6" fill="#E04F4F"/>')


def liga_medaille(stufe, u=None):
    u = u or f'lm{stufe}'
    farben = {'holz': ('#E3B07A', '#A0662E', '#7A4A1C'), 'bronze': ('#F7C08A', '#C8763A', '#8E4F22'),
              'silber': ('#FFFFFF', '#B9C2D6', '#7C879E'), 'gold': ('#FFF2A8', '#FFC93C', '#C98A00')}[stufe]
    d = rg(u, farben[0], farben[1], .35, .3, .85)
    return svg('0 0 120 150', f'<path d="M34 0 L54 52 L42 60 L18 10Z" fill="#7B5CFF"/><path d="M86 0 L66 52 L78 60 L102 10Z" fill="#5B3FE0"/>'
               f'<circle cx="60" cy="96" r="48" fill="{farben[2]}"/><circle cx="60" cy="92" r="48" fill="url(#{u})"/>'
               f'<circle cx="60" cy="92" r="36" fill="none" stroke="{farben[2]}" stroke-width="3" opacity=".5"/>'
               + rstar(60, 92, 20, farben[2]) +
               '<path d="M30 70 Q40 52 60 50" stroke="#fff" stroke-width="6" fill="none" stroke-linecap="round" opacity=".6"/>', d)


def schloss_silhouette():
    return svg('0 0 300 200', '<g fill="#B9A6FF" opacity=".55"><rect x="60" y="80" width="180" height="120"/>'
               '<rect x="40" y="50" width="44" height="150"/><path d="M34 52 L62 6 L90 52Z"/>'
               '<rect x="216" y="50" width="44" height="150"/><path d="M210 52 L238 6 L266 52Z"/>'
               '<rect x="126" y="30" width="48" height="60"/><path d="M118 32 L150 -16 L182 32Z"/></g>')


# ---------------------------------------------------------------- Sticker (gestanzte Glanz-Sticker)
def sticker(motiv, u=None):
    """Glanz-Sticker mit weißem Stanzrand; motiv = SVG-Gruppe in 0..200."""
    u = u or 'stk'
    d = (f'<filter id="{u}r" x="-20%" y="-20%" width="140%" height="140%"><feMorphology in="SourceAlpha" operator="dilate" radius="9" result="d"/>'
         f'<feFlood flood-color="#fff"/><feComposite in2="d" operator="in" result="w"/>'
         f'<feOffset in="d" dy="5" result="o"/><feGaussianBlur in="o" stdDeviation="4" result="ob"/><feFlood flood-color="#2A1E5C" flood-opacity=".22"/><feComposite in2="ob" operator="in" result="sh"/>'
         f'<feMerge><feMergeNode in="sh"/><feMergeNode in="w"/><feMergeNode in="SourceGraphic"/></feMerge></filter>')
    return svg('-20 -20 240 240', f'<g filter="url(#{u}r)">{motiv}</g>', d)


def _m(name):
    if name == 'stern':
        return (lg('s_stern', '#FFE97A', '#FFB300'),
                f'<path d="{star_path(100, 104, 86)}" fill="url(#s_stern)" stroke="url(#s_stern)" stroke-width="22" stroke-linejoin="round"/>'
                '<circle cx="78" cy="104" r="8" fill="#7A4A00"/><circle cx="122" cy="104" r="8" fill="#7A4A00"/>'
                '<path d="M86 124 Q100 138 114 124" stroke="#7A4A00" stroke-width="6" fill="none" stroke-linecap="round"/>'
                '<path d="M66 70 L82 60" stroke="#fff" stroke-width="10" stroke-linecap="round" opacity=".7"/>')
    if name == 'herz':
        return (lg('s_herz', '#FF9AA8', '#F0435E'),
                '<path d="M100 178 C40 136 12 104 18 66 C24 30 70 20 100 56 C130 20 176 30 182 66 C188 104 160 136 100 178Z" fill="url(#s_herz)"/>'
                '<path d="M46 60 Q56 42 78 46" stroke="#fff" stroke-width="12" fill="none" stroke-linecap="round" opacity=".65"/>')
    if name == 'blume':
        pet = ''.join(f'<ellipse cx="100" cy="52" rx="30" ry="42" fill="url(#s_bl)" transform="rotate({a} 100 100)"/>' for a in range(0, 360, 60))
        return (lg('s_bl', '#C9B8FF', '#7B5CFF'),
                pet + '<circle cx="100" cy="100" r="34" fill="#FFC93C"/><circle cx="90" cy="90" r="10" fill="#FFF0A8"/>')
    if name == 'krone':
        return (lg('s_kr', '#FFE97A', '#F2A400'),
                '<path d="M24 150 L14 58 L62 96 L100 34 L138 96 L186 58 L176 150Z" fill="url(#s_kr)" stroke="url(#s_kr)" stroke-width="12" stroke-linejoin="round"/>'
                '<rect x="22" y="146" width="156" height="26" rx="8" fill="#F2A400"/>'
                '<circle cx="100" cy="122" r="14" fill="#FF6FA5"/><circle cx="56" cy="128" r="10" fill="#34D1A6"/><circle cx="144" cy="128" r="10" fill="#7B5CFF"/>')
    if name == 'ballon':
        return (rg('s_ba', '#9FF3DC', '#18A47E'),
                '<path d="M100 174 Q96 190 108 200" stroke="#2A1E5C" stroke-width="5" fill="none" stroke-linecap="round"/>'
                '<ellipse cx="100" cy="86" rx="66" ry="80" fill="url(#s_ba)"/><path d="M92 164 h16 l-8 12z" fill="#18A47E"/>'
                '<ellipse cx="74" cy="56" rx="14" ry="22" fill="#fff" opacity=".5" transform="rotate(25 74 56)"/>')
    if name == 'einhorn':
        return (lg('s_eh', '#FFFFFF', '#F1E8FF') + lg('s_ehh', '#FFE97A', '#FF9F43'),
                '<path d="M60 70 C70 30 140 30 150 80 C156 118 140 150 112 160 L118 196 L70 196 L78 150 C48 140 44 100 60 70Z" fill="url(#s_eh)"/>'
                '<path d="M118 44 L148 0 L132 52Z" fill="url(#s_ehh)"/>'
                '<path d="M66 62 C40 70 34 110 50 140 C58 110 66 96 84 86 C74 104 76 120 86 132 C90 104 104 80 120 70Z" fill="#FF8FC8"/>'
                '<path d="M74 54 C64 40 80 30 96 40" fill="#B49CFF"/>'
                '<circle cx="126" cy="94" r="7" fill="#2A1E5C"/><ellipse cx="136" cy="120" rx="10" ry="6" fill="#FFB3CF"/>')
    if name == 'zauberstab':
        return (lg('s_zs', '#FFE97A', '#FFB300'),
                '<rect x="40" y="96" width="20" height="120" rx="10" fill="#7B5CFF" transform="rotate(-38 50 156)"/>'
                f'<path d="{star_path(128, 68, 56)}" fill="url(#s_zs)" stroke="url(#s_zs)" stroke-width="16" stroke-linejoin="round"/>'
                f'{rstar(40, 40, 12, "#FF8FC8")}{rstar(178, 150, 10, "#34D1A6")}<circle cx="170" cy="24" r="6" fill="#7B5CFF"/>')
    if name == 'schloss':
        return (lg('s_sl', '#FFE8F3', '#FFC2DD'),
                '<rect x="40" y="80" width="120" height="104" fill="url(#s_sl)"/><rect x="20" y="62" width="40" height="122" fill="#FFD3E7"/><rect x="140" y="62" width="40" height="122" fill="#FFD3E7"/>'
                '<path d="M14 66 L40 16 L66 66Z M134 66 L160 16 L186 66Z" fill="#7B5CFF"/><path d="M76 84 L100 32 L124 84Z" fill="#9C82FF"/>'
                '<path d="M84 184 V150 a16 16 0 0 1 32 0 V184Z" fill="#B94D84"/><circle cx="40" cy="100" r="8" fill="#FFC93C"/><circle cx="160" cy="100" r="8" fill="#FFC93C"/>')
    if name == 'rakete':
        return (lg('s_rk', '#FFFFFF', '#D7DDF0'),
                '<path d="M100 10 C140 40 148 100 136 150 H64 C52 100 60 40 100 10Z" fill="url(#s_rk)"/>'
                '<path d="M64 120 L34 168 L66 156Z M136 120 L166 168 L134 156Z" fill="#FF6B6B"/>'
                '<path d="M76 150 h48 l-10 40 h-28z" fill="#FFC93C"/><circle cx="100" cy="80" r="22" fill="#5B3FE0"/><circle cx="94" cy="74" r="7" fill="#9FE0FF"/>'
                '<path d="M80 30 Q100 18 120 30" fill="#FF6B6B"/>')
    if name == 'feuerwehr':
        return ('',
                '<rect x="10" y="80" width="180" height="80" rx="16" fill="#F0435E"/><rect x="118" y="52" width="66" height="60" rx="12" fill="#F0435E"/>'
                '<rect x="128" y="62" width="44" height="30" rx="6" fill="#BDEBFF"/><rect x="20" y="64" width="96" height="10" rx="5" fill="#B9C2D6"/>'
                '<path d="M28 64v-10 M52 64v-10 M76 64v-10 M100 64v-10" stroke="#B9C2D6" stroke-width="6"/><rect x="140" y="40" width="22" height="14" rx="5" fill="#4FA8FF"/>'
                '<circle cx="56" cy="164" r="24" fill="#2A1E5C"/><circle cx="56" cy="164" r="10" fill="#D7DDF0"/><circle cx="148" cy="164" r="24" fill="#2A1E5C"/><circle cx="148" cy="164" r="10" fill="#D7DDF0"/>'
                '<rect x="24" y="100" width="80" height="12" rx="6" fill="#FFC93C"/>')
    if name == 'bagger':
        return ('',
                '<rect x="20" y="146" width="130" height="34" rx="17" fill="#2A1E5C"/><circle cx="44" cy="163" r="10" fill="#7C879E"/><circle cx="85" cy="163" r="10" fill="#7C879E"/><circle cx="126" cy="163" r="10" fill="#7C879E"/>'
                '<rect x="30" y="96" width="112" height="52" rx="10" fill="#FFC93C"/><rect x="40" y="60" width="56" height="44" rx="8" fill="#FFB300"/><rect x="48" y="68" width="40" height="26" rx="5" fill="#BDEBFF"/>'
                '<path d="M132 108 L172 46 L188 56 L150 118Z" fill="#FFB300"/><path d="M172 46 L196 92 L170 110 L162 70Z" fill="#7C879E"/>')
    if name == 'rennauto':
        return ('',
                '<path d="M14 130 C14 104 40 96 64 94 L86 66 H132 L152 94 C176 96 190 108 190 130 V146 H14Z" fill="#34D1A6"/>'
                '<path d="M94 74 H126 L140 94 H82Z" fill="#BDEBFF"/><rect x="10" y="118" width="24" height="10" rx="5" fill="#FFC93C"/>'
                '<circle cx="56" cy="148" r="24" fill="#2A1E5C"/><circle cx="56" cy="148" r="10" fill="#D7DDF0"/><circle cx="150" cy="148" r="24" fill="#2A1E5C"/><circle cx="150" cy="148" r="10" fill="#D7DDF0"/>'
                '<circle cx="110" cy="116" r="14" fill="#fff"/><text x="110" y="122" font-family="Fredoka" font-weight="700" font-size="18" text-anchor="middle" fill="#2A1E5C">1</text>')
    if name == 'zug':
        return ('',
                '<rect x="20" y="70" width="100" height="90" rx="12" fill="#4FA8FF"/><rect x="34" y="84" width="44" height="34" rx="6" fill="#BDEBFF"/>'
                '<rect x="110" y="100" width="76" height="60" rx="12" fill="#7B5CFF"/><rect x="140" y="70" width="22" height="34" rx="4" fill="#2A1E5C"/>'
                '<path d="M134 64 h34 l-6 10 h-22z" fill="#2A1E5C"/><circle cx="186" cy="138" r="9" fill="#FFC93C"/>'
                '<circle cx="50" cy="166" r="18" fill="#2A1E5C"/><circle cx="96" cy="166" r="18" fill="#2A1E5C"/><circle cx="154" cy="166" r="18" fill="#2A1E5C"/>'
                '<circle cx="146" cy="40" r="12" fill="#E3DDFB"/><circle cx="168" cy="26" r="9" fill="#E3DDFB"/>')
    raise KeyError(name)


def sticker_svg(name):
    d, g = _m(name)
    s = sticker(g, u=f'f_{name}')
    return s.replace('<defs>', '<defs>' + d, 1)


STICKER = ['stern', 'herz', 'blume', 'krone', 'ballon', 'einhorn', 'zauberstab', 'schloss',
           'rakete', 'feuerwehr', 'bagger', 'rennauto', 'zug']


def alle():
    out = {
        'wizzy': wizzy(), 'wizzy_jubel': wizzy('jubel', 'wj'),
        'drache': drache(), 'drache_freut': drache('freut', 'df'), 'drache_denkt': drache('denkt', 'dd'),
        'truhe': truhe(), 'truhe_offen': truhe(True, 'to'),
        'kristall_lila': kristall('lila', 'k1'), 'kristall_mint': kristall('mint', 'k2'),
        'kristall_gelb': kristall('gelb', 'k3'), 'kristall_pink': kristall('pink', 'k4'),
        'muenze': muenze_gold(), 'stern': stern(), 'stern_leer': stern_leer(), 'flamme': flamme(),
        'puzzleteil': puzzleteil(), 'schatzkarte': schatzkarte(), 'markise': markise(),
        'schloss_bg': schloss_silhouette(),
    }
    for s in ('holz', 'bronze', 'silber', 'gold'):
        out[f'liga_{s}'] = liga_medaille(s)
    for n in STICKER:
        out[f'sticker_{n}'] = sticker_svg(n)
    for k, v in out.items():
        with open(os.path.join(OUT, k + '.svg'), 'w') as f:
            f.write(v)
    return list(out)


if __name__ == '__main__':
    print(len(alle()))


# ---------------------------------------------------------------- Hintergründe (800 x 1280)
def bg_wiese():
    d = (lg('bw_s', '#8FD3FF', '#E6DEFF') + lg('bw_h1', '#9BE3B8', '#5CCB8E') + lg('bw_h2', '#7ED9A3', '#3FB677')
         + rg('bw_sun', '#FFF7C2', '#FFF7C200', .5, .5, .5))
    wolke = lambda x, y, s: (f'<g transform="translate({x} {y}) scale({s})" fill="#fff" opacity=".9"><ellipse cx="0" cy="0" rx="60" ry="26"/>'
                            f'<ellipse cx="-34" cy="6" rx="36" ry="20"/><ellipse cx="38" cy="8" rx="40" ry="20"/><ellipse cx="6" cy="-18" rx="36" ry="26"/></g>')
    funkeln = ''.join(f'<path d="{star_path(x, y, r, r * .3, 4, -90)}" fill="#fff" opacity="{o}"/>' for x, y, r, o in
                      [(120, 300, 9, .9), (690, 220, 7, .8), (560, 380, 6, .7), (80, 520, 5, .6), (740, 520, 8, .8), (380, 160, 5, .7)])
    body = f'''<rect width="800" height="1280" fill="url(#bw_s)"/>
<circle cx="660" cy="150" r="220" fill="url(#bw_sun)"/>
{wolke(150, 170, 1.1)}{wolke(620, 330, .8)}{wolke(420, 90, .6)}
{funkeln}
<g transform="translate(470 820) scale(1.1)" opacity=".9">{schloss_silhouette().split('</defs>')[1].replace('</svg>', '')}</g>
<path d="M0 1000 C160 930 320 940 460 990 C600 1040 700 1000 800 960 V1280 H0Z" fill="url(#bw_h1)"/>
<path d="M0 1080 C200 1030 380 1060 520 1100 C640 1134 720 1110 800 1090 V1280 H0Z" fill="url(#bw_h2)"/>
<g fill="#fff" opacity=".7"><circle cx="120" cy="1060" r="5"/><circle cx="300" cy="1120" r="4"/><circle cx="640" cy="1150" r="5"/></g>'''
    return svg('0 0 800 1280', body, d)


def bg_karte():
    d = lg('bk_m', '#4B3BB0', '#2B1F72') + lg('bk_i', '#FFE9B8', '#F3CB82') + lg('bk_w', '#5FD0E8', '#2E9EC9')
    pfad = 'M400 1180 C300 1100 260 1020 380 950 C520 870 560 780 420 720 C280 660 250 560 380 500 C510 440 540 340 400 270'
    body = f'''<rect width="800" height="1280" fill="url(#bk_w)"/>
<g stroke="#fff" stroke-width="4" fill="none" opacity=".35" stroke-linecap="round">
<path d="M40 200 q20 -12 40 0 t40 0"/><path d="M640 420 q20 -12 40 0 t40 0"/><path d="M60 880 q20 -12 40 0 t40 0"/><path d="M660 1060 q20 -12 40 0 t40 0"/></g>
<path d="M140 240 C220 140 600 130 680 260 C760 380 700 520 720 640 C740 780 760 960 640 1100 C520 1230 260 1230 160 1100 C60 980 100 820 90 680 C80 520 60 340 140 240Z" fill="#E8C27A"/>
<path d="M150 250 C230 156 590 146 666 266 C742 380 686 520 706 640 C726 780 744 954 628 1088 C512 1212 268 1212 172 1090 C76 976 116 820 106 680 C96 524 78 346 150 250Z" fill="url(#bk_i)"/>
<g fill="#5CBF6E"><path d="M200 446 h22 v48 h-22z" fill="#A0662E"/><path d="M610 866 h20 v46 h-20z" fill="#A0662E"/></g>
<g fill="#7FD98C"><circle cx="210" cy="420" r="34"/><circle cx="240" cy="400" r="26"/><circle cx="620" cy="840" r="34"/><circle cx="590" cy="866" r="24"/><circle cx="600" cy="360" r="22"/></g>
<path d="{pfad}" stroke="#C98A3F" stroke-width="16" fill="none" stroke-linecap="round" opacity=".35"/>
<path d="{pfad}" stroke="#E8574A" stroke-width="6" fill="none" stroke-dasharray="4 18" stroke-linecap="round"/>
<g opacity=".25" fill="#8E4F22"><circle cx="200" cy="760" r="10"/><circle cx="560" cy="560" r="8"/><circle cx="300" cy="1080" r="9"/></g>'''
    return svg('0 0 800 1280', body, d)


def bg_arena():
    d = lg('ba_s', '#5B3FE0', '#9C82FF') + rg('ba_l', '#FFF1B8', '#FFF1B800', .5, .5, .5) + lg('ba_b', '#FFE3B8', '#F5C783')
    body = f'''<rect width="800" height="1280" fill="url(#ba_s)"/>
<circle cx="400" cy="520" r="420" fill="url(#ba_l)" opacity=".5"/>
<g fill="#fff" opacity=".18">{''.join(f'<circle cx="{x}" cy="{y}" r="{r}"/>' for x, y, r in [(80, 300, 4), (720, 260, 5), (640, 140, 3), (140, 160, 3), (400, 120, 4), (740, 600, 3), (60, 620, 4)])}</g>
<g fill="#4A30C2" opacity=".6"><path d="M0 760 Q200 700 400 720 Q600 700 800 760 V1280 H0Z"/></g>
<ellipse cx="400" cy="780" rx="330" ry="70" fill="url(#ba_b)"/><ellipse cx="400" cy="770" rx="300" ry="52" fill="#FFF0D4"/>
<g stroke="#F5C783" stroke-width="5" fill="none" opacity=".8"><ellipse cx="400" cy="770" rx="230" ry="36"/></g>'''
    return svg('0 0 800 1280', body, d)


def bg_markt():
    d = lg('bm_s', '#FFD6A8', '#FFF1DE') + lg('bm_w', '#C98B54', '#9A5F2E')
    body = f'''<rect width="800" height="1280" fill="url(#bm_s)"/>
<g fill="#FFF8EE" opacity=".8"><rect x="40" y="260" width="140" height="420" rx="10"/><rect x="620" y="300" width="140" height="380" rx="10"/></g>
<g fill="#F7C28E"><rect x="60" y="300" width="40" height="50" rx="6"/><rect x="120" y="300" width="40" height="50" rx="6"/><rect x="640" y="340" width="40" height="50" rx="6"/><rect x="700" y="340" width="40" height="50" rx="6"/></g>
<rect y="700" width="800" height="580" fill="url(#bm_w)"/>
<g stroke="#8A5226" stroke-width="3" opacity=".5"><path d="M0 800h800M0 920h800M0 1040h800M0 1160h800"/></g>'''
    return svg('0 0 800 1280', body, d)


def hintergruende():
    for k, f in {'bg_wiese': bg_wiese, 'bg_karte': bg_karte, 'bg_arena': bg_arena, 'bg_markt': bg_markt}.items():
        with open(os.path.join(OUT, k + '.svg'), 'w') as fh:
            fh.write(f())


if __name__ == '__main__':
    hintergruende()
