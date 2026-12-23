"""Generates the vector assets of هم‌پرده (brand mark, illustrations, preset avatars).
Run: python3 tool/gen_assets.py  (then tool/gen_icons.sh renders PNG launcher icons)."""
import math, os, random

ROOT = os.path.join(os.path.dirname(__file__), '..', 'assets')
os.makedirs(f'{ROOT}/brand', exist_ok=True)
os.makedirs(f'{ROOT}/illustrations', exist_ok=True)
os.makedirs(f'{ROOT}/avatars', exist_ok=True)

RED, DEEP, EMBER, GOLD, BG, SURF = '#C23E26', '#8E2515', '#E0703A', '#D9A55A', '#09080A', '#1E1B1F'

def w(path, s):
    with open(path, 'w') as f: f.write(s.strip() + '\n')

GRAD = f'''<linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
  <stop offset="0" stop-color="{DEEP}"/><stop offset=".45" stop-color="{RED}"/><stop offset=".75" stop-color="{EMBER}"/><stop offset="1" stop-color="{GOLD}"/></linearGradient>'''

# Brand mark: two overlapping screens (two viewers, one shared frame) + a play wedge in the shared area.
def mark(size=512, bg=True, pad=0.0):
    s = size
    p = s * pad
    k = (s - 2 * p) / 512
    def X(v): return round(p + v * k, 2)
    def S(v): return round(v * k, 2)
    body = f'''
  <rect x="{X(80)}" y="{X(128)}" width="{S(240)}" height="{S(190)}" rx="{S(36)}" fill="none" stroke="url(#g)" stroke-width="{S(30)}"/>
  <rect x="{X(192)}" y="{X(186)}" width="{S(240)}" height="{S(190)}" rx="{S(36)}" fill="none" stroke="{GOLD}" stroke-opacity=".95" stroke-width="{S(30)}"/>
  <path d="M{X(232)} {X(226)} L{X(292)} {X(258)} L{X(232)} {X(290)} Z" fill="url(#g)" stroke="url(#g)" stroke-width="{S(14)}" stroke-linejoin="round"/>'''
    back = f'<rect width="{s}" height="{s}" rx="{s*0.22}" fill="{BG}"/>' if bg else ''
    glow = f'<radialGradient id="r" cx=".5" cy=".5" r=".6"><stop offset="0" stop-color="{RED}" stop-opacity=".30"/><stop offset="1" stop-color="{BG}" stop-opacity="0"/></radialGradient>'
    glowrect = f'<rect width="{s}" height="{s}" rx="{s*0.22}" fill="url(#r)"/>' if bg else ''
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {s} {s}" width="{s}" height="{s}"><defs>{GRAD}{glow}</defs>{back}{glowrect}{body}</svg>'

w(f'{ROOT}/brand/mark.svg', mark(512, bg=False))
w(f'{ROOT}/brand/app_icon.svg', mark(1024, bg=True, pad=0.06))
w(f'{ROOT}/brand/app_icon_square.svg', mark(1024, bg=True, pad=0.06).replace('rx="225.28"', 'rx="0"'))
w(f'{ROOT}/brand/adaptive_foreground.svg', mark(432, bg=False, pad=0.17))

def illu(name, inner, accent=RED):
    w(f'{ROOT}/illustrations/{name}.svg', f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 240 240"><defs>{GRAD}
<radialGradient id="halo" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="{accent}" stop-opacity=".30"/><stop offset="1" stop-color="{accent}" stop-opacity="0"/></radialGradient></defs>
<circle cx="120" cy="120" r="112" fill="url(#halo)"/>
<ellipse cx="120" cy="206" rx="70" ry="8" fill="#000" opacity=".18"/>
{inner}</svg>''')

screen = lambda x, y, ww, hh, stroke='url(#g)': f'<rect x="{x}" y="{y}" width="{ww}" height="{hh}" rx="14" fill="{SURF}" stroke="{stroke}" stroke-width="6"/>'

illu('empty_rooms', screen(52, 70, 136, 96) + f'<circle cx="96" cy="118" r="10" fill="{GOLD}"/><circle cx="144" cy="118" r="10" fill="{RED}"/><path d="M84 146 Q120 128 156 146" stroke="{GOLD}" stroke-width="5" fill="none" stroke-linecap="round" opacity=".7"/><rect x="100" y="172" width="40" height="10" rx="5" fill="url(#g)"/>')
illu('no_results', f'<circle cx="106" cy="104" r="46" fill="{SURF}" stroke="url(#g)" stroke-width="8"/><path d="M140 138 L176 174" stroke="{GOLD}" stroke-width="12" stroke-linecap="round"/><path d="M90 104 h32" stroke="{RED}" stroke-width="6" stroke-linecap="round"/>')
illu('offline', f'<path d="M54 110 Q120 50 186 110" stroke="{SURF}" stroke-width="14" fill="none" stroke-linecap="round"/><path d="M76 132 Q120 94 164 132" stroke="url(#g)" stroke-width="12" fill="none" stroke-linecap="round"/><circle cx="120" cy="160" r="10" fill="{GOLD}"/><path d="M64 70 L176 182" stroke="{RED}" stroke-width="9" stroke-linecap="round"/>', accent=EMBER)
illu('room_expired', screen(56, 64, 128, 92) + f'<circle cx="120" cy="110" r="26" fill="none" stroke="{GOLD}" stroke-width="6"/><path d="M120 96 v16 l10 8" stroke="{GOLD}" stroke-width="6" fill="none" stroke-linecap="round"/><rect x="92" y="170" width="56" height="10" rx="5" fill="{SURF}"/>')
illu('create_room', screen(40, 78, 110, 80) + screen(92, 100, 110, 80, GOLD) + f'<path d="M136 126 l22 14 l-22 14 Z" fill="url(#g)"/><circle cx="184" cy="64" r="18" fill="url(#g)"/><path d="M184 56 v16 M176 64 h16" stroke="#fff" stroke-width="4" stroke-linecap="round"/>')
illu('premium', f'<path d="M60 150 L72 86 L102 116 L120 72 L138 116 L168 86 L180 150 Z" fill="url(#g)"/><rect x="60" y="156" width="120" height="16" rx="8" fill="{GOLD}"/><circle cx="120" cy="66" r="8" fill="{GOLD}"/>', accent=GOLD)
illu('error', f'<path d="M120 52 L192 180 H48 Z" fill="{SURF}" stroke="url(#g)" stroke-width="8" stroke-linejoin="round"/><path d="M120 100 v40" stroke="{GOLD}" stroke-width="10" stroke-linecap="round"/><circle cx="120" cy="158" r="6" fill="{GOLD}"/>')
illu('favorites', f'<path d="M120 182 C60 140 52 112 60 92 C70 66 104 62 120 88 C136 62 170 66 180 92 C188 112 180 140 120 182 Z" fill="url(#g)"/><path d="M92 100 q8 -14 22 -8" stroke="#fff" stroke-opacity=".5" stroke-width="6" fill="none" stroke-linecap="round"/>')
illu('chat', f'<rect x="44" y="64" width="112" height="72" rx="20" fill="{SURF}" stroke="url(#g)" stroke-width="6"/><path d="M70 136 l-6 22 l26 -22" fill="{SURF}"/><rect x="96" y="104" width="100" height="62" rx="18" fill="url(#g)"/><circle cx="126" cy="135" r="5" fill="#fff"/><circle cx="146" cy="135" r="5" fill="#fff"/><circle cx="166" cy="135" r="5" fill="#fff"/>')

# 16 preset avatars: abstract cinematic portraits (head + shoulders) over distinct gradients.
palettes = [
  ('#8E2515', '#E0703A'), ('#3B1F4A', '#C23E26'), ('#1F3A4A', '#4FA3BF'), ('#2D4A1F', '#9FBF4F'),
  ('#4A3B1F', '#D9A55A'), ('#4A1F33', '#E05A8A'), ('#1F2A4A', '#6F7FE0'), ('#1F4A44', '#4FBFA8'),
  ('#2A2A2A', '#8F898F'), ('#5A2A10', '#F0A040'), ('#36204A', '#9F6FE0'), ('#103A5A', '#40B0F0'),
  ('#4A2020', '#F07060'), ('#203A20', '#60C080'), ('#3A3A10', '#D0C040'), ('#101820', '#C23E26'),
]
skins = ['#F2D0B8', '#E3B897', '#C98E6B', '#A8704E', '#7E4E35', '#F6DCC8']
hairs = ['#1B1412', '#3A2418', '#6B3E22', '#B07A3A', '#2A2A2A', '#7A1E12']
random.seed(7)
for i, (a, b) in enumerate(palettes, 1):
    skin = skins[i % len(skins)]; hair = hairs[(i * 3) % len(hairs)]
    style = i % 4
    hair_svg = [
      f'<path d="M64 92 Q64 52 100 50 Q138 50 138 92 Q130 70 100 70 Q72 70 64 92Z" fill="{hair}"/>',
      f'<path d="M60 100 Q58 46 100 46 Q144 46 140 100 L136 120 Q132 76 100 74 Q70 76 64 120Z" fill="{hair}"/>',
      f'<circle cx="100" cy="66" r="34" fill="{hair}"/><circle cx="100" cy="88" r="30" fill="{skin}"/>',
      f'<path d="M66 84 Q70 54 100 54 Q132 54 134 84 Z" fill="{hair}"/><rect x="62" y="80" width="76" height="8" rx="4" fill="{b}"/>',
    ][style]
    w(f'{ROOT}/avatars/preset-{i:02d}.svg', f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200">
<defs><linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient></defs>
<rect width="200" height="200" fill="url(#bg)"/>
<circle cx="160" cy="40" r="46" fill="#fff" opacity=".06"/>
<path d="M36 200 Q40 140 100 136 Q160 140 164 200 Z" fill="{b}" opacity=".9"/>
<path d="M50 200 Q56 150 100 148 Q144 150 150 200 Z" fill="#000" opacity=".18"/>
<rect x="88" y="112" width="24" height="30" rx="10" fill="{skin}"/>
<circle cx="100" cy="90" r="32" fill="{skin}"/>
{hair_svg}
<circle cx="89" cy="94" r="3.2" fill="#2A1A14"/><circle cx="111" cy="94" r="3.2" fill="#2A1A14"/>
<path d="M92 108 Q100 114 108 108" stroke="#7A3A2A" stroke-width="3" fill="none" stroke-linecap="round"/>
</svg>''')
print('assets generated')
