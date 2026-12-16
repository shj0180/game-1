#!/usr/bin/env python3
"""生成游戏路线的世界地图与五大区域背景（原创 SVG 幻想地图风格）。"""
import math
import os
import random

OUT = "data/sprites/route"
os.makedirs(OUT, exist_ok=True)


def waves(rng, w, h, n, x0=0, y0=0):
    parts = []
    for _ in range(n):
        x = x0 + rng.uniform(20, w - 20)
        y = y0 + rng.uniform(14, h - 14)
        s = rng.uniform(8, 18)
        parts.append(
            f'<path d="M{x:.0f} {y:.0f} q{s*0.5:.1f} {-s*0.35:.1f} {s:.1f} 0 q{s*0.5:.1f} {s*0.35:.1f} {s*1.0:.1f} 0" '
            f'fill="none" stroke="#3a6b7a" stroke-opacity="0.35" stroke-width="1.2"/>'
        )
    return "".join(parts)


def tree(x, y, s=1.0, dark="#123a2a", mid="#1c5338", light="#2a6b48"):
    return (
        f'<g transform="translate({x:.0f},{y:.0f}) scale({s:.2f})">'
        f'<rect x="-2" y="6" width="4" height="9" fill="#3b2b1a"/>'
        f'<polygon points="0,-24 -12,0 12,0" fill="{dark}"/>'
        f'<polygon points="0,-18 -10,4 10,4" fill="{mid}"/>'
        f'<polygon points="0,-26 -6,-12 6,-12" fill="{light}" opacity="0.7"/>'
        f'</g>'
    )


def mountain(x, y, w, h, c1="#3a4a63", c2="#1e2b3e", snow="#dbe7f2"):
    return (
        f'<g transform="translate({x:.0f},{y:.0f})">'
        f'<polygon points="{-w/2:.0f},0 0,{-h:.0f} {w/2:.0f},0" fill="{c1}"/>'
        f'<polygon points="0,{-h:.0f} {w/2:.0f},0 {w*0.12:.0f},0" fill="{c2}"/>'
        f'<polygon points="{-w*0.11:.0f},{-h*0.72:.0f} 0,{-h:.0f} {w*0.12:.0f},{-h*0.72:.0f} {w*0.03:.0f},{-h*0.62:.0f} {-w*0.02:.0f},{-h*0.68:.0f}" fill="{snow}" opacity="0.85"/>'
        f'</g>'
    )


def cloud(x, y, s=1.0, op=0.18):
    return (
        f'<g transform="translate({x:.0f},{y:.0f}) scale({s:.2f})" opacity="{op}">'
        f'<ellipse cx="0" cy="0" rx="46" ry="12" fill="#dfe9f5"/>'
        f'<ellipse cx="-26" cy="-7" rx="24" ry="10" fill="#dfe9f5"/>'
        f'<ellipse cx="18" cy="-9" rx="28" ry="11" fill="#dfe9f5"/>'
        f'</g>'
    )


def world_map():
    rng = random.Random(7)
    w, h = 1080, 430
    p = []
    p.append(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">')
    p.append('''<defs>
<linearGradient id="sea" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#0d2a3a"/><stop offset="0.55" stop-color="#0a2130"/><stop offset="1" stop-color="#06141f"/>
</linearGradient>
<linearGradient id="land" x1="0" y1="0" x2="1" y2="1">
  <stop offset="0" stop-color="#35533f"/><stop offset="0.5" stop-color="#2a4638"/><stop offset="1" stop-color="#1d332c"/>
</linearGradient>
<linearGradient id="plain" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#5e6e3a"/><stop offset="1" stop-color="#3c4d2f"/>
</linearGradient>
<linearGradient id="forest" x1="0" y1="0" x2="1" y2="1">
  <stop offset="0" stop-color="#1f4a34"/><stop offset="1" stop-color="#123124"/>
</linearGradient>
<linearGradient id="rock" x1="0" y1="0" x2="1" y2="1">
  <stop offset="0" stop-color="#3b3d5c"/><stop offset="1" stop-color="#1f2038"/>
</linearGradient>
<linearGradient id="waste" x1="0" y1="0" x2="1" y2="1">
  <stop offset="0" stop-color="#4a3346"/><stop offset="1" stop-color="#2a1d2c"/>
</linearGradient>
<radialGradient id="holy" cx="0.5" cy="0.5" r="0.5">
  <stop offset="0" stop-color="#f7e9a0" stop-opacity="0.55"/><stop offset="1" stop-color="#f7e9a0" stop-opacity="0"/>
</radialGradient>
<radialGradient id="arcane" cx="0.5" cy="0.5" r="0.5">
  <stop offset="0" stop-color="#9a7de0" stop-opacity="0.5"/><stop offset="1" stop-color="#9a7de0" stop-opacity="0"/>
</radialGradient>
<radialGradient id="curseGlow" cx="0.5" cy="0.5" r="0.5">
  <stop offset="0" stop-color="#d17a8c" stop-opacity="0.4"/><stop offset="1" stop-color="#d17a8c" stop-opacity="0"/>
</radialGradient>
<filter id="glow"><feGaussianBlur stdDeviation="3" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<radialGradient id="vignette" cx="0.5" cy="0.5" r="0.72"><stop offset="0.5" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.6"/></radialGradient>
</defs>''')
    # sea
    p.append(f'<rect x="0" y="0" width="{w}" height="{h}" rx="18" fill="url(#sea)"/>')
    p.append(waves(rng, w, h, 46, 0, 0))
    # continent base
    p.append('<path d="M62 352 C40 300 70 232 108 208 C140 150 196 118 262 116 C300 70 388 44 470 62 C540 40 626 48 688 78 C760 44 850 42 924 70 C1012 74 1060 130 1044 200 C1050 270 1016 332 952 366 C880 400 800 404 726 392 C640 420 540 418 470 396 C380 420 272 412 206 390 C140 386 88 378 62 352 Z" fill="url(#land)" stroke="#0a1a22" stroke-width="7" stroke-opacity="0.55"/>')
    p.append('<path d="M66 350 C46 298 76 234 112 210 C146 152 200 122 264 120 C302 74 388 48 470 66 C540 44 624 52 686 82 C758 48 848 46 922 74 C1006 78 1054 132 1040 200 C1046 268 1012 328 950 362 C878 396 800 400 726 388 C640 416 540 414 470 392 C380 416 272 408 206 386 C140 382 92 374 66 350 Z" fill="none" stroke="#6fb0a0" stroke-opacity="0.45" stroke-width="2.5" stroke-dasharray="2 5"/>')
    # biome overlays
    p.append('<ellipse cx="190" cy="110" rx="150" ry="82" fill="url(#forest)" opacity="0.95"/>')
    p.append('<ellipse cx="180" cy="300" rx="160" ry="86" fill="url(#plain)" opacity="0.9"/>')
    p.append('<ellipse cx="530" cy="230" rx="120" ry="74" fill="#314a3c"/>')
    p.append(f'<ellipse cx="530" cy="230" rx="150" ry="96" fill="url(#holy)"/>')
    p.append('<ellipse cx="912" cy="110" rx="130" ry="74" fill="url(#rock)" opacity="0.92"/>')
    p.append(f'<ellipse cx="900" cy="150" rx="120" ry="70" fill="url(#arcane)"/>')
    p.append('<ellipse cx="910" cy="340" rx="140" ry="72" fill="url(#waste)" opacity="0.95"/>')
    p.append(f'<ellipse cx="880" cy="340" rx="130" ry="72" fill="url(#curseGlow)"/>')
    # coast foam dots
    for _ in range(40):
        ang = rng.uniform(0, math.tau)
        px = 540 + math.cos(ang) * rng.uniform(430, 500)
        py = 215 + math.sin(ang) * rng.uniform(140, 190)
        p.append(f'<circle cx="{px:.0f}" cy="{py:.0f}" r="{rng.uniform(0.8,1.8):.1f}" fill="#bfe5e0" opacity="0.4"/>')
    # forests (top-left)
    for i in range(64):
        x = rng.uniform(70, 310)
        y = rng.uniform(52, 178)
        p.append(tree(x, y, rng.uniform(0.55, 1.05)))
    # plains grass & fields (left-bottom)
    for i in range(26):
        x = rng.uniform(60, 300)
        y = rng.uniform(232, 372)
        s = rng.uniform(10, 18)
        p.append(f'<path d="M{x:.0f} {y:.0f} q{s*0.3:.0f} {-s*0.5:.0f} {s*0.6:.0f} 0 q{-s*0.2:.0f} {-s*0.2:.0f} {-s*0.6:.0f} 0" fill="none" stroke="#9fb658" stroke-opacity="0.35" stroke-width="1.4"/>')
    # little fields grid
    for i in range(4):
        p.append(f'<rect x="{80+i*36}" y="{330+i*6}" width="70" height="12" rx="3" fill="#8a9a4a" opacity="0.28" transform="rotate({-8+i*4} {80+i*36} 336)"/>')
    # mountains ring around cleric & between regions
    for (mx, my, mw, mh) in [(360, 150, 70, 46), (386, 190, 86, 56), (330, 250, 74, 48), (650, 160, 70, 44), (690, 210, 80, 54), (640, 300, 78, 50), (700, 340, 86, 52), (500, 360, 76, 48), (460, 120, 66, 42)]:
        p.append(mountain(mx, my, mw, mh))
    # temple at center
    p.append('<g transform="translate(530,282)">'
             '<rect x="-36" y="-8" width="72" height="18" fill="#55627a"/>'
             '<rect x="-26" y="-30" width="52" height="24" fill="#6b7891"/>'
             '<polygon points="-30,-30 0,-52 30,-30" fill="#8e9bb4"/>'
             '<rect x="-4" y="-16" width="8" height="14" fill="#1a2333"/>'
             '<circle cx="0" cy="-56" r="4" fill="#f7e9a0" filter="url(#glow)"/>'
             '</g>')
    # tower at top-right mountain
    p.append(mountain(900, 150, 120, 76, "#4a4668", "#2a2744"))
    p.append('<g transform="translate(910,132)">'
             '<rect x="-14" y="-58" width="28" height="60" fill="#3a3557"/>'
             '<rect x="-20" y="-66" width="40" height="10" fill="#554d7a"/>'
             '<polygon points="-22,-66 0,-96 22,-66" fill="#6a5f96"/>'
             '<rect x="-4" y="-48" width="8" height="12" fill="#d8b8ff" filter="url(#glow)"/>'
             '<circle cx="0" cy="-98" r="4" fill="#c7aaff" filter="url(#glow)"/>'
             '</g>')
    # pagoda icon for curse waste
    p.append('<g transform="translate(900,352)">'
             '<polygon points="-34,4 0,-14 34,4" fill="#4a2d3a"/>'
             '<rect x="-24" y="-14" width="48" height="16" fill="#5c3a4a"/>'
             '<polygon points="-28,-14 0,-32 28,-14" fill="#6d4456"/>'
             '<rect x="-6" y="-12" width="12" height="14" fill="#1c1018"/>'
             '<circle cx="0" cy="-40" r="3.5" fill="#f2a0b4" filter="url(#glow)"/>'
             '</g>')
    # dead trees in waste
    for _ in range(9):
        x = rng.uniform(790, 1030)
        y = rng.uniform(300, 388)
        p.append(f'<path d="M{x:.0f} {y:.0f} l0 -14 m0 6 l-6 -6 m6 2 l6 -7" stroke="#7a5a68" stroke-width="2" fill="none" opacity="0.7"/>')
    # archer watchtowers posts
    for (tx, ty) in [(120, 140), (270, 68), (240, 182)]:
        p.append(f'<g transform="translate({tx},{ty})"><rect x="-3" y="-16" width="6" height="20" fill="#2d241a"/><polygon points="-8,-16 0,-26 8,-16" fill="#5c4a33"/></g>')
    # river from top bay through to bottom bay
    p.append('<path d="M470 64 C450 110 500 140 520 172 C540 205 500 236 520 270 C540 304 500 330 470 396" fill="none" stroke="#2f6f86" stroke-width="9" stroke-linecap="round" opacity="0.75"/>')
    p.append('<path d="M470 64 C450 110 500 140 520 172 C540 205 500 236 520 270 C540 304 500 330 470 396" fill="none" stroke="#8ad4e0" stroke-width="2.5" stroke-linecap="round" opacity="0.5" stroke-dasharray="10 14"/>')
    # dotted road connecting regions
    route = [(170, 330), (170, 110), (400, 130), (540, 214), (760, 150), (910, 100), (930, 250), (920, 344)]
    pts = " ".join(f"{x},{y}" for x, y in route)
    p.append(f'<polyline points="{pts}" fill="none" stroke="#e3c98a" stroke-opacity="0.55" stroke-width="3" stroke-dasharray="4 9" stroke-linecap="round"/>')
    # castle on plains
    p.append('<g transform="translate(250,300)">'
             '<rect x="-26" y="-20" width="52" height="22" fill="#6d6657"/>'
             '<rect x="-34" y="-34" width="14" height="36" fill="#7b7463"/>'
             '<rect x="20" y="-34" width="14" height="36" fill="#7b7463"/>'
             '<polygon points="-36,-34 -27,-48 -18,-34" fill="#8f5a4a"/>'
             '<polygon points="18,-34 27,-48 36,-34" fill="#8f5a4a"/>'
             '<rect x="-5" y="-12" width="10" height="14" fill="#2a241b"/>'
             '<circle cx="-27" cy="-40" r="2" fill="#ffd27a"/>'
             '<circle cx="27" cy="-40" r="2" fill="#ffd27a"/>'
             '</g>')
    # clouds & compass
    for (cx, cy, s) in [(600, 40, 0.9), (820, 390, 0.8), (330, 400, 0.7), (1000, 220, 0.8), (40, 60, 0.6)]:
        p.append(cloud(cx, cy, s))
    # compass rose bottom center-left
    cx, cy = 600, 382
    p.append(f'<g transform="translate({cx},{cy})" opacity="0.85">'
             f'<circle r="26" fill="#0b1d28" stroke="#c9b36a" stroke-width="2"/>'
             f'<polygon points="0,-22 6,-4 0,0 -6,-4" fill="#e3c98a"/>'
             f'<polygon points="0,22 6,4 0,0 -6,4" fill="#6d7f8c"/>'
             f'<polygon points="-22,0 -4,-6 0,0 -4,6" fill="#6d7f8c"/>'
             f'<polygon points="22,0 4,-6 0,0 4,6" fill="#e3c98a"/>'
             f'<circle r="3" fill="#ffffff"/>'
             f'</g>')
    # vignette & gold frame
    p.append('''<rect x="0" y="0" width="1080" height="430" rx="18" fill="none" stroke="#8a7a44" stroke-width="3"/>
<rect x="6" y="6" width="1068" height="418" rx="14" fill="none" stroke="#e3c98a" stroke-opacity="0.28" stroke-width="1.5"/>
<rect x="0" y="0" width="1080" height="430" rx="18" fill="url(#vignette)" opacity="0.5"/>''')
    p.append('</svg>')
    return "".join(p)


REGION_BG = {
    "infantry": ("#0b1a1a", "#1c3a2c", "#c9b36a", "castle"),
    "archer": ("#08160f", "#163326", "#5fae6b", "forest"),
    "cleric": ("#0d1626", "#2b2f45", "#e8d27a", "temple"),
    "warlock": ("#0d0b1f", "#241d44", "#9a7de0", "tower"),
    "curse": ("#170d14", "#3a2130", "#d17a8c", "waste"),
}


def region_bg(rid):
    sky, land, accent, motif = REGION_BG[rid]
    rng = random.Random(rid)
    w, h = 1200, 760
    p = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">']
    p.append(f'''<defs>
<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{sky}"/><stop offset="0.62" stop-color="{land}"/><stop offset="1" stop-color="#0a1210"/></linearGradient>
<linearGradient id="fog" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{accent}" stop-opacity="0"/><stop offset="0.5" stop-color="{accent}" stop-opacity="0.16"/><stop offset="1" stop-color="{accent}" stop-opacity="0"/></linearGradient>
<radialGradient id="moon" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#fff6d8"/><stop offset="0.7" stop-color="#f0e2b4"/><stop offset="1" stop-color="#cfc095"/></radialGradient>
<radialGradient id="glow" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="{accent}" stop-opacity="0.5"/><stop offset="1" stop-color="{accent}" stop-opacity="0"/></radialGradient>
<radialGradient id="vig" cx="0.5" cy="0.5" r="0.72"><stop offset="0.45" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.72"/></radialGradient>
</defs>''')
    p.append(f'<rect width="{w}" height="{h}" fill="url(#sky)"/>')
    # stars
    for _ in range(90):
        x = rng.uniform(0, w); y = rng.uniform(0, h * 0.55)
        p.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{rng.uniform(0.6,1.8):.1f}" fill="#e8f0ff" opacity="{rng.uniform(0.25,0.8):.2f}"/>')
    # moon
    p.append(f'<circle cx="1010" cy="150" r="150" fill="url(#glow)" opacity="0.55"/>')
    p.append(f'<circle cx="1010" cy="150" r="46" fill="url(#moon)"/>')
    p.append(f'<circle cx="995" cy="135" r="8" fill="#cfc095" opacity="0.5"/>')
    p.append(f'<circle cx="1030" cy="165" r="11" fill="#cfc095" opacity="0.45"/>')
    # far mountains
    for i in range(10):
        mx = rng.uniform(0, w); mh = rng.uniform(120, 260); mw = rng.uniform(170, 320)
        p.append(mountain(mx, 470, mw, mh, "#1a2a35", "#101b24", "#c9d8e2"))
    # mid hills
    p.append(f'<path d="M0 470 C140 410 280 440 420 450 C560 460 700 410 840 440 C960 464 1080 430 1200 452 L1200 760 L0 760 Z" fill="#132019"/>')
    p.append(f'<path d="M0 470 C140 410 280 440 420 450 C560 460 700 410 840 440 C960 464 1080 430 1200 452" fill="none" stroke="{accent}" stroke-opacity="0.3" stroke-width="3"/>')
    # motif silhouettes
    if motif == "castle":
        p.append('<g transform="translate(930,430) scale(2.2)">'
                 '<rect x="-120" y="-60" width="240" height="70" fill="#0f1713"/>'
                 '<rect x="-140" y="-100" width="46" height="110" fill="#121c17"/>'
                 '<rect x="94" y="-100" width="46" height="110" fill="#121c17"/>'
                 '<rect x="-28" y="-140" width="56" height="150" fill="#151f19"/>'
                 '<polygon points="-148,-100 -117,-140 -86,-100" fill="#4a3a2c"/>'
                 '<polygon points="86,-100 117,-140 148,-100" fill="#4a3a2c"/>'
                 '<polygon points="-36,-140 0,-188 36,-140" fill="#4a3a2c"/>'
                 '<rect x="-10" y="-44" width="20" height="30" fill="#0a0f0c"/>'
                 f'<rect x="-128" y="-84" width="12" height="16" fill="{accent}" opacity="0.6"/>'
                 f'<rect x="116" y="-84" width="12" height="16" fill="{accent}" opacity="0.6"/>'
                 '</g>')
        for _ in range(40):
            p.append(tree(rng.uniform(40, 360), rng.uniform(470, 650), rng.uniform(1.4, 2.4), "#0d231a", "#143525", "#1e4a31"))
    elif motif == "forest":
        for _ in range(80):
            p.append(tree(rng.uniform(0, 1200), rng.uniform(470, 740), rng.uniform(1.5, 3.2), "#0b2116", "#12341f", "#1c4a2c"))
        p.append(f'<circle cx="900" cy="530" r="180" fill="url(#glow)" opacity="0.3"/>')
    elif motif == "temple":
        p.append('<g transform="translate(930,430) scale(2.4)">'
                 '<rect x="-150" y="-30" width="300" height="40" fill="#101621"/>'
                 '<rect x="-110" y="-72" width="220" height="46" fill="#151d2b"/>'
                 '<rect x="-70" y="-118" width="140" height="50" fill="#1a2333"/>'
                 '<polygon points="-130,-72 -70,-118 70,-118 130,-72" fill="#232e44"/>'
                 '<polygon points="-84,-118 0,-182 84,-118" fill="#26324a"/>'
                 '<rect x="-16" y="-56" width="32" height="36" fill="#0a1019"/>'
                 f'<circle cx="0" cy="-196" r="10" fill="{accent}" opacity="0.9"/>'
                 f'<rect x="-110" y="-58" width="10" height="24" fill="{accent}" opacity="0.55"/>'
                 f'<rect x="100" y="-58" width="10" height="24" fill="{accent}" opacity="0.55"/>'
                 '</g>')
    elif motif == "tower":
        p.append('<g transform="translate(930,440) scale(2.4)">'
                 '<polygon points="-150,0 -90,-120 90,-120 150,0" fill="#14122b"/>'
                 '<rect x="-34" y="-260" width="68" height="150" fill="#1b1838"/>'
                 '<rect x="-46" y="-280" width="92" height="26" fill="#262150"/>'
                 '<polygon points="-60,-280 0,-360 60,-280" fill="#302a61"/>'
                 f'<rect x="-10" y="-224" width="20" height="34" fill="{accent}" opacity="0.8"/>'
                 f'<circle cx="0" cy="-372" r="12" fill="{accent}" opacity="0.9"/>'
                 '</g>')
        for k in range(3):
            p.append(f'<path d="M870 {250-k*30} l40 -26 l-16 40 l36 12 l-40 8" stroke="{accent}" stroke-opacity="0.4" stroke-width="2" fill="none"/>')
    else:
        p.append('<g transform="translate(940,440) scale(2.2)">'
                 '<polygon points="-170,0 0,-70 170,0" fill="#1c1118"/>'
                 '<rect x="-100" y="-86" width="200" height="30" fill="#24141e" transform="rotate(-4)"/>'
                 '<rect x="-36" y="-150" width="72" height="90" fill="#1f1219"/>'
                 '<polygon points="-54,-150 0,-204 54,-150" fill="#2a1722"/>'
                 f'<rect x="-10" y="-108" width="20" height="28" fill="{accent}" opacity="0.7"/>'
                 '</g>')
        for _ in range(24):
            x = rng.uniform(100, 620); y = rng.uniform(470, 720)
            p.append(f'<path d="M{x:.0f} {y:.0f} l0 -26 m0 10 l-12 -12 m12 4 l12 -14" stroke="#4a2b39" stroke-width="3" fill="none" opacity="0.7"/>')
    # ground
    p.append('<path d="M0 560 C200 520 400 580 600 560 C800 540 1000 580 1200 548 L1200 760 L0 760 Z" fill="#0a120f" opacity="0.92"/>')
    # fog band
    p.append('<rect x="0" y="360" width="1200" height="260" fill="url(#fog)"/>')
    # foreground ground mist strokes
    for _ in range(18):
        x = rng.uniform(0, 1200); y = rng.uniform(600, 740)
        s = rng.uniform(30, 80)
        p.append(f'<path d="M{x:.0f} {y:.0f} q{s*0.5:.0f} {-10:.0f} {s:.0f} 0" stroke="{accent}" stroke-opacity="0.12" stroke-width="3" fill="none"/>')
    p.append(f'<rect width="{w}" height="{h}" fill="url(#vig)"/>')
    p.append(f'<rect x="0.75" y="0.75" width="{w-1.5}" height="{h-1.5}" fill="none" stroke="{accent}" stroke-opacity="0.22" stroke-width="1.5"/>')
    p.append('</svg>')
    return "".join(p)


if __name__ == "__main__":
    open(os.path.join(OUT, "world_map.svg"), "w", encoding="utf-8").write(world_map())
    for rid in REGION_BG:
        open(os.path.join(OUT, f"region_{rid}.svg"), "w", encoding="utf-8").write(region_bg(rid))
    print("route art generated")
