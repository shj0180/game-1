#!/usr/bin/env python3
"""生成语法保卫2D美术资源（兵种正/侧/背面、怪物、种族徽记、战场背景、设定图）。"""
import pathlib

OUT = pathlib.Path("data/sprites/grammar")
OUT.mkdir(parents=True, exist_ok=True)
DESIGN = pathlib.Path("docs/design")
DESIGN.mkdir(parents=True, exist_ok=True)

def wrap(w, h, body, defs=""):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
            f'<defs>{defs}</defs>{body}</svg>')

def write(path, text):
    pathlib.Path(path).write_text(text, encoding="utf-8")

# ============================ 单位基础部件 ============================
def legs_front(pants, boots, trim=None):
    s = f'''
    <rect x="44" y="102" width="12" height="32" rx="4" fill="{pants}"/>
    <rect x="64" y="102" width="12" height="32" rx="4" fill="{pants}"/>
    <rect x="41" y="128" width="18" height="14" rx="4" fill="{boots}"/>
    <rect x="61" y="128" width="18" height="14" rx="4" fill="{boots}"/>'''
    if trim:
        s += f'<rect x="43" y="106" width="14" height="5" rx="2" fill="{trim}"/><rect x="63" y="106" width="14" height="5" rx="2" fill="{trim}"/>'
    return s

def boots(girl=False):
    return ''

# ------------------------------------------------ 步兵 ------------------------------------------------
def swordsman(view):
    if view == "front":
        return f'''
        <path d="M38 54 Q26 92 30 132 L90 132 Q94 92 82 54 Z" fill="#7b2733"/>
        <path d="M38 54 Q26 92 30 132 L38 132 Q34 92 44 56 Z" fill="#591c26"/>
        {legs_front("#b9c4cf", "#4a3526", "#e6c15a")}
        <path d="M40 88 L80 88 L86 112 L34 112 Z" fill="#2f5a8f" stroke="#e6c15a" stroke-width="2"/>
        <path d="M52 90 L52 112 M68 90 L68 112" stroke="#21446b" stroke-width="2"/>
        <path d="M40 56 Q60 46 80 56 L84 90 Q60 98 36 90 Z" fill="url(#steel)" stroke="#e6c15a" stroke-width="1.5"/>
        <circle cx="60" cy="72" r="9" fill="#e6c15a"/><path d="M55 72 h10 M60 66 v12" stroke="#2f5a8f" stroke-width="2.5"/>
        <ellipse cx="34" cy="60" rx="12" ry="9" fill="#9fb8d0" stroke="#e6c15a" stroke-width="1.5"/>
        <ellipse cx="86" cy="60" rx="12" ry="9" fill="#9fb8d0" stroke="#e6c15a" stroke-width="1.5"/>
        <rect x="27" y="66" width="10" height="30" rx="4" fill="#3d566e"/>
        <rect x="83" y="66" width="10" height="30" rx="4" fill="#3d566e"/>
        <rect x="54" y="42" width="12" height="12" fill="#d9a87f"/>
        <ellipse cx="60" cy="30" rx="14" ry="13" fill="#f0c9a0"/>
        <path d="M45 30 Q60 10 75 30 L75 36 Q60 42 45 36 Z" fill="#a9c1d8" stroke="#e6c15a" stroke-width="1.2"/>
        <rect x="58" y="25" width="4" height="17" rx="2" fill="#d3e0ec"/>
        <path d="M45 32 Q42 44 46 50 L52 43 Z" fill="#8fa9c4"/>
        <path d="M75 32 Q78 44 74 50 L68 43 Z" fill="#8fa9c4"/>
        <circle cx="54" cy="32" r="1.6" fill="#22303a"/><circle cx="66" cy="32" r="1.6" fill="#22303a"/>
        <path d="M55 14 Q60 0 75 5 Q88 9 85 23 Q77 14 66 16 Z" fill="#c8433f"/>
        <path d="M18 68 Q34 61 48 70 L48 100 Q34 120 18 104 Z" fill="#2f5a8f" stroke="#e6c15a" stroke-width="2.5"/>
        <circle cx="33" cy="86" r="8" fill="#e6c15a"/><path d="M33 78 v16 M25 86 h16" stroke="#2f5a8f" stroke-width="2.5"/>
        <path d="M88 64 L93 20 L98 64 Z" fill="#d7e3ef" stroke="#8fa9c4" stroke-width="1"/>
        <rect x="82" y="62" width="22" height="5" rx="2.5" fill="#e6c15a"/>
        <rect x="90" y="64" width="6" height="16" fill="#5a4130"/>
        <circle cx="93" cy="82" r="4" fill="#e6c15a"/>'''
    if view == "back":
        return f'''
        {legs_front("#b9c4cf", "#4a3526", "#e6c15a")}
        <path d="M40 54 Q60 44 80 54 L87 126 Q60 136 33 126 Z" fill="url(#cape)" stroke="#e6c15a" stroke-width="2"/>
        <path d="M46 56 Q44 92 40 128 M74 56 Q76 92 80 128" stroke="#6a1f2a" stroke-width="2" fill="none"/>
        <circle cx="60" cy="84" r="12" fill="#e6c15a"/>
        <path d="M60 72 v24 M50 80 l10 4 l10 -4 M52 92 l8 -6 l8 6" stroke="#7b2733" stroke-width="2.4" fill="none"/>
        <ellipse cx="32" cy="60" rx="13" ry="10" fill="#9fb8d0" stroke="#e6c15a" stroke-width="1.5"/>
        <ellipse cx="88" cy="60" rx="13" ry="10" fill="#9fb8d0" stroke="#e6c15a" stroke-width="1.5"/>
        <path d="M42 26 Q60 6 78 26 L78 42 Q60 50 42 42 Z" fill="#a9c1d8" stroke="#e6c15a" stroke-width="1.2"/>
        <path d="M46 24 Q52 34 60 34 Q68 34 74 24" stroke="#6f8fae" stroke-width="2" fill="none"/>
        <path d="M58 10 Q64 -2 80 4 Q94 8 92 24 Q82 14 68 18 Z" fill="#c8433f"/>
        <path d="M14 68 Q12 60 22 60 L30 66 L30 104 Q22 108 16 100 Z" fill="#2f5a8f" stroke="#e6c15a" stroke-width="2"/>
        <path d="M86 62 L93 18 L98 62 Z" fill="#d7e3ef" stroke="#8fa9c4" stroke-width="1"/>
        <rect x="82" y="60" width="22" height="5" rx="2.5" fill="#e6c15a"/>
        <rect x="90" y="62" width="6" height="16" fill="#5a4130"/>
        <circle cx="93" cy="80" r="4" fill="#e6c15a"/>'''
    # side
    return f'''
    <path d="M40 54 Q18 84 22 128 Q34 134 48 126 Q40 92 50 58 Z" fill="#7b2733"/>
    {legs_front("#b9c4cf", "#4a3526", "#e6c15a")}
    <path d="M42 88 L78 88 L84 112 L40 112 Z" fill="#2f5a8f" stroke="#e6c15a" stroke-width="2"/>
    <path d="M42 56 Q58 48 76 56 L80 90 Q60 98 40 90 Z" fill="url(#steel)" stroke="#e6c15a" stroke-width="1.5"/>
    <ellipse cx="60" cy="58" rx="13" ry="9" fill="#9fb8d0" stroke="#e6c15a" stroke-width="1.5"/>
    <rect x="66" y="66" width="10" height="28" rx="4" fill="#3d566e"/>
    <ellipse cx="66" cy="30" rx="13" ry="13" fill="#f0c9a0"/>
    <path d="M50 28 Q66 8 80 28 L80 36 Q66 42 52 36 Z" fill="#a9c1d8" stroke="#e6c15a" stroke-width="1.2"/>
    <path d="M68 26 q8 2 7 10 l-6 8 l-4 -8 Z" fill="#8fa9c4"/>
    <circle cx="72" cy="31" r="1.6" fill="#22303a"/>
    <path d="M52 14 Q60 4 76 8 Q66 16 60 18 Z" fill="#c8433f"/>
    <path d="M58 68 Q78 60 92 72 L92 100 Q78 118 58 104 Z" fill="#2f5a8f" stroke="#e6c15a" stroke-width="2.5"/>
    <circle cx="75" cy="86" r="8" fill="#e6c15a"/><path d="M75 78 v16 M67 86 h16" stroke="#2f5a8f" stroke-width="2.5"/>
    <path d="M92 64 L98 18 L104 64 Z" fill="#d7e3ef" stroke="#8fa9c4" stroke-width="1"/>
    <rect x="86" y="62" width="22" height="5" rx="2.5" fill="#e6c15a"/>'''

# ------------------------------------------------ 弓手 ------------------------------------------------
def archer(view):
    tunic = "#3f6b3a"; dark = "#274528"; leather = "#7a5634"; skin = "#f0c9a0"
    if view == "front":
        return f'''
        <path d="M36 56 Q24 86 28 128 L92 128 Q96 86 84 56 Z" fill="#223d27"/>
        {legs_front("#6b4a2f", "#3c2a1c")}
        <path d="M42 86 L78 86 L84 114 L36 114 Z" fill="{tunic}" stroke="#8fb06a" stroke-width="1.5"/>
        <path d="M44 56 Q60 48 76 56 L80 88 Q60 96 40 88 Z" fill="#4f7f45" stroke="#a9c98a" stroke-width="1.2"/>
        <path d="M46 56 L74 88" stroke="{leather}" stroke-width="5"/>
        <path d="M40 62 L70 96 M74 56 L44 90" stroke="#5d3d22" stroke-width="2" opacity="0.6"/>
        <ellipse cx="32" cy="60" rx="11" ry="9" fill="#4f7f45"/>
        <ellipse cx="88" cy="60" rx="11" ry="9" fill="#4f7f45"/>
        <rect x="86" y="64" width="10" height="30" rx="4" fill="{tunic}"/>
        <rect x="24" y="64" width="10" height="30" rx="4" fill="{tunic}"/>
        <rect x="54" y="42" width="12" height="12" fill="#d9a87f"/>
        <ellipse cx="60" cy="30" rx="13" ry="13" fill="{skin}"/>
        <path d="M44 30 Q60 6 76 30 L78 44 Q68 34 60 36 Q52 34 42 44 Z" fill="#3f6b3a"/>
        <path d="M46 26 Q60 10 74 26 Q60 20 46 26 Z" fill="#5d8f52"/>
        <circle cx="54" cy="32" r="1.7" fill="#22303a"/><circle cx="66" cy="32" r="1.7" fill="#22303a"/>
        <path d="M56 40 q4 2 8 0" stroke="#9c6b4b" stroke-width="1.5" fill="none"/>
        <path d="M18 46 Q8 86 20 120" stroke="#8a6438" stroke-width="4.5" fill="none"/>
        <path d="M18 46 Q8 86 20 120" stroke="#d9c08a" stroke-width="1" fill="none"/>
        <path d="M18 46 L20 120" stroke="#e8e2d0" stroke-width="1"/>
        <rect x="72" y="52" width="12" height="40" rx="4" fill="#6b4a2f" transform="rotate(16 78 72)"/>
        <path d="M84 48 l2 -12 M88 50 l2 -12 M92 54 l1 -11" stroke="#c9c1a8" stroke-width="2"/>
        <path d="M84 48 l4 4 M88 50 l4 4 M92 54 l4 4" stroke="#c8433f" stroke-width="2.5"/>'''
    if view == "back":
        return f'''
        {legs_front("#6b4a2f", "#3c2a1c")}
        <path d="M38 54 Q60 44 82 54 L88 128 Q60 136 32 128 Z" fill="url(#cloak)" stroke="#8fb06a" stroke-width="1.5"/>
        <path d="M48 56 Q44 92 40 128 M72 56 Q76 92 80 128" stroke="#1d3321" stroke-width="2" fill="none"/>
        <path d="M46 52 Q58 44 74 52 L78 78 Q60 86 42 78 Z" fill="#4f7f45"/>
        <ellipse cx="32" cy="60" rx="11" ry="9" fill="#4f7f45"/>
        <ellipse cx="88" cy="60" rx="11" ry="9" fill="#4f7f45"/>
        <path d="M44 28 Q60 8 76 28 L76 42 Q60 50 44 42 Z" fill="#3f6b3a"/>
        <path d="M50 40 Q60 48 70 40" stroke="#274528" stroke-width="3" fill="none"/>
        <path d="M56 10 Q62 2 76 6 Q66 14 58 20 Z" fill="#8fb06a"/>
        <rect x="68" y="46" width="13" height="46" rx="5" fill="#6b4a2f" transform="rotate(-22 74 68)"/>
        <path d="M80 42 l3 12 l4 -10 l2 12 l4 -9" stroke="#e8e2d0" stroke-width="2" fill="none"/>
        <path d="M80 43 l11 -4 M83 55 l11 -4 M85 49 l10 -3" stroke="#c8433f" stroke-width="2.5"/>
        <path d="M20 44 Q8 86 20 118" stroke="#8a6438" stroke-width="4.5" fill="none"/>
        <path d="M20 44 L20 118" stroke="#e8e2d0" stroke-width="1"/>'''
    return f'''
    <path d="M40 54 Q16 84 20 128 Q32 134 48 126 Q40 92 50 58 Z" fill="#2b4a2f"/>
    {legs_front("#6b4a2f", "#3c2a1c")}
    <path d="M42 86 L78 86 L84 114 L40 114 Z" fill="{tunic}" stroke="#8fb06a" stroke-width="1.5"/>
    <path d="M44 56 Q60 48 74 56 L78 88 Q60 96 42 88 Z" fill="#4f7f45" stroke="#a9c98a" stroke-width="1.2"/>
    <ellipse cx="60" cy="58" rx="12" ry="9" fill="#4f7f45"/>
    <rect x="64" y="64" width="10" height="28" rx="4" fill="{tunic}"/>
    <ellipse cx="66" cy="30" rx="13" ry="13" fill="{skin}"/>
    <path d="M48 30 Q64 6 82 30 L80 42 Q68 34 60 36 Q52 34 44 44 Z" fill="#3f6b3a"/>
    <circle cx="72" cy="32" r="1.7" fill="#22303a"/>
    <path d="M66 40 l6 2 l-2 4" stroke="#9c6b4b" stroke-width="1.5" fill="none"/>
    <path d="M86 40 Q100 84 86 122" stroke="#8a6438" stroke-width="4.5" fill="none"/>
    <path d="M86 40 L86 122" stroke="#e8e2d0" stroke-width="1"/>
    <rect x="40" y="50" width="12" height="42" rx="4" fill="#6b4a2f" transform="rotate(18 46 70)"/>
    <path d="M50 46 l4 -10 M54 50 l4 -10 M58 56 l3 -10" stroke="#c9c1a8" stroke-width="2"/>
    <path d="M50 46 l4 4 M54 50 l4 4 M58 56 l4 4" stroke="#c8433f" stroke-width="2.5"/>'''

# ------------------------------------------------ 牧师 ------------------------------------------------
def cleric(view):
    robe = "#e9e3d1"; shade = "#c7c0a8"; gold = "#d9b24a"; hair = "#e8d08a"; skin = "#f0c9a0"
    if view == "front":
        return f'''
        <path d="M40 54 Q26 90 28 134 L92 134 Q94 90 80 54 Z" fill="{shade}"/>
        <path d="M40 94 L80 94 L88 136 L32 136 Z" fill="{robe}" stroke="{gold}" stroke-width="1.5"/>
        <path d="M52 98 L52 136 M60 96 L60 136 M68 98 L68 136" stroke="#cfc8b2" stroke-width="1.6"/>
        <path d="M42 56 Q60 48 78 56 L82 94 Q60 102 38 94 Z" fill="{robe}" stroke="{gold}" stroke-width="1.4"/>
        <path d="M53 58 L60 90 L67 58 L63 56 L60 66 L57 56 Z" fill="{gold}"/>
        <ellipse cx="33" cy="60" rx="11" ry="9" fill="{robe}" stroke="{gold}" stroke-width="1.2"/>
        <ellipse cx="87" cy="60" rx="11" ry="9" fill="{robe}" stroke="{gold}" stroke-width="1.2"/>
        <rect x="84" y="64" width="10" height="32" rx="4" fill="{robe}"/>
        <rect x="26" y="64" width="10" height="32" rx="4" fill="{robe}"/>
        <rect x="54" y="42" width="12" height="12" fill="#d9a87f"/>
        <ellipse cx="60" cy="30" rx="13" ry="13" fill="{skin}"/>
        <path d="M46 30 Q60 12 74 30 L76 44 Q64 36 60 36 Q56 36 44 44 Z" fill="#e3dcc6"/>
        <path d="M46 28 Q60 14 74 28 Q60 22 46 28 Z" fill="#f2ecd8"/>
        <circle cx="54" cy="32" r="1.7" fill="#3a4a52"/><circle cx="66" cy="32" r="1.7" fill="#3a4a52"/>
        <path d="M57 40 q3 2 6 0" stroke="#b08060" stroke-width="1.4" fill="none"/>
        <ellipse cx="60" cy="14" rx="17" ry="4" fill="none" stroke="#f4e7a8" stroke-width="2.2" opacity="0.9"/>
        <rect x="88" y="30" width="5" height="96" rx="2" fill="#8a6a3a"/>
        <circle cx="90" cy="26" r="9" fill="#f7e9a0" opacity="0.45"/>
        <path d="M90 16 v20 M80 26 h20" stroke="{gold}" stroke-width="4" stroke-linecap="round"/>
        <circle cx="90" cy="26" r="4" fill="#fff4c2"/>'''
    if view == "back":
        return f'''
        <path d="M38 54 Q60 44 82 54 L88 134 Q60 142 32 134 Z" fill="url(#cape)" stroke="{gold}" stroke-width="2"/>
        <path d="M48 56 Q44 94 40 134 M72 56 Q76 94 80 134" stroke="#cfc8b2" stroke-width="2" fill="none"/>
        <circle cx="60" cy="84" r="11" fill="{gold}"/>
        <path d="M60 72 v24 M50 80 h20" stroke="#f6f0dd" stroke-width="3"/>
        <ellipse cx="32" cy="60" rx="11" ry="9" fill="{robe}" stroke="{gold}" stroke-width="1.2"/>
        <ellipse cx="88" cy="60" rx="11" ry="9" fill="{robe}" stroke="{gold}" stroke-width="1.2"/>
        <path d="M44 28 Q60 8 76 28 L78 42 Q60 50 42 42 Z" fill="#e3dcc6"/>
        <path d="M50 42 Q60 48 70 42" stroke="#cfc8b2" stroke-width="2.5" fill="none"/>
        <ellipse cx="60" cy="14" rx="17" ry="4" fill="none" stroke="#f4e7a8" stroke-width="2.2" opacity="0.9"/>
        <rect x="88" y="30" width="5" height="96" rx="2" fill="#8a6a3a"/>
        <circle cx="90" cy="26" r="9" fill="#f7e9a0" opacity="0.4"/>
        <path d="M90 16 v20 M80 26 h20" stroke="{gold}" stroke-width="4" stroke-linecap="round"/>'''
    return f'''
    <path d="M40 54 Q16 84 20 132 Q32 138 48 130 Q40 94 50 58 Z" fill="#d6cfb8"/>
    <path d="M42 94 L78 94 L84 134 L40 134 Z" fill="{robe}" stroke="{gold}" stroke-width="1.5"/>
    <path d="M48 56 Q60 48 74 56 L78 94 Q60 100 42 94 Z" fill="{robe}" stroke="{gold}" stroke-width="1.4"/>
    <ellipse cx="60" cy="58" rx="12" ry="9" fill="{robe}" stroke="{gold}" stroke-width="1.2"/>
    <rect x="64" y="64" width="10" height="30" rx="4" fill="{robe}"/>
    <ellipse cx="66" cy="30" rx="13" ry="13" fill="{skin}"/>
    <path d="M48 30 Q64 10 82 30 L80 44 Q66 36 60 36 Q54 36 44 44 Z" fill="#e3dcc6"/>
    <circle cx="73" cy="32" r="1.7" fill="#3a4a52"/>
    <path d="M70 40 l6 2" stroke="#b08060" stroke-width="1.4"/>
    <ellipse cx="66" cy="14" rx="15" ry="4" fill="none" stroke="#f4e7a8" stroke-width="2.2" opacity="0.9"/>
    <rect x="88" y="30" width="5" height="96" rx="2" fill="#8a6a3a"/>
    <path d="M90 16 v20 M80 26 h20" stroke="{gold}" stroke-width="4" stroke-linecap="round"/>
    <circle cx="90" cy="26" r="9" fill="#f7e9a0" opacity="0.4"/>'''

# ------------------------------------------------ 术士 ------------------------------------------------
def warlock(view):
    robe = "#4b3270"; dark = "#2a1b45"; light = "#6f4fa6"; gold = "#c9a24a"; glow = "#7ff0e0"
    if view == "front":
        return f'''
        <path d="M38 54 Q24 92 28 134 L92 134 Q96 92 82 54 Z" fill="{dark}"/>
        <path d="M40 92 L80 92 L88 136 L32 136 Z" fill="{robe}" stroke="{gold}" stroke-width="1.2"/>
        <path d="M40 56 Q60 46 80 56 L84 94 Q60 102 36 94 Z" fill="url(#robe)" stroke="{gold}" stroke-width="1.2"/>
        <path d="M50 66 l10 8 l10 -8 l-4 18 l-12 0 Z" fill="{gold}" opacity="0.8"/>
        <ellipse cx="32" cy="60" rx="12" ry="10" fill="#5a3d8a" stroke="{gold}" stroke-width="1.2"/>
        <ellipse cx="88" cy="60" rx="12" ry="10" fill="#5a3d8a" stroke="{gold}" stroke-width="1.2"/>
        <rect x="25" y="66" width="10" height="30" rx="4" fill="{robe}"/>
        <rect x="85" y="66" width="10" height="30" rx="4" fill="{robe}"/>
        <path d="M44 30 Q36 6 60 2 Q84 6 76 30 Q72 44 60 46 Q48 44 44 30 Z" fill="{dark}"/>
        <path d="M46 30 Q52 14 60 12 Q68 14 74 30 Q68 24 60 25 Q52 24 46 30 Z" fill="#3a2558"/>
        <ellipse cx="60" cy="32" rx="10" ry="9" fill="#0e0a18"/>
        <circle cx="55" cy="32" r="2.1" fill="{glow}"/><circle cx="65" cy="32" r="2.1" fill="{glow}"/>
        <path d="M52 42 Q60 46 68 42" stroke="{gold}" stroke-width="1.5" fill="none"/>
        <circle cx="92" cy="56" r="13" fill="{glow}" opacity="0.18"/>
        <circle cx="92" cy="56" r="7" fill="{glow}" opacity="0.85"/>
        <circle cx="92" cy="56" r="3" fill="#e8fffb"/>
        <path d="M92 70 v14" stroke="#8a6a3a" stroke-width="3"/>
        <rect x="66" y="70" width="8" height="28" rx="3" fill="#5a3d8a"/>'''
    if view == "back":
        return f'''
        <path d="M38 54 Q60 44 82 54 L88 134 Q60 142 32 134 Z" fill="url(#robe)" stroke="{gold}" stroke-width="1.5"/>
        <path d="M48 56 Q44 96 40 134 M72 56 Q76 96 80 134" stroke="#35235a" stroke-width="2" fill="none"/>
        <circle cx="60" cy="84" r="13" fill="none" stroke="{gold}" stroke-width="1.8"/>
        <path d="M60 71 l7 13 l-14 0 Z M60 97 l7 -13 l-14 0 Z" fill="{gold}" opacity="0.85"/>
        <circle cx="60" cy="84" r="4" fill="{glow}"/>
        <ellipse cx="32" cy="60" rx="12" ry="10" fill="#5a3d8a" stroke="{gold}" stroke-width="1.2"/>
        <ellipse cx="88" cy="60" rx="12" ry="10" fill="#5a3d8a" stroke="{gold}" stroke-width="1.2"/>
        <path d="M44 30 Q36 6 60 2 Q84 6 76 30 Q72 44 60 46 Q48 44 44 30 Z" fill="{dark}"/>
        <path d="M48 28 Q60 10 72 28 Q60 22 48 28 Z" fill="#3a2558"/>
        <circle cx="92" cy="56" r="13" fill="{glow}" opacity="0.18"/>
        <circle cx="92" cy="56" r="7" fill="{glow}" opacity="0.8"/>
        <path d="M92 70 v14" stroke="#8a6a3a" stroke-width="3"/>'''
    return f'''
    <path d="M40 54 Q14 86 20 134 Q34 140 50 132 Q40 94 50 58 Z" fill="#35235a"/>
    <path d="M42 92 L78 92 L84 136 L40 136 Z" fill="{robe}" stroke="{gold}" stroke-width="1.2"/>
    <path d="M48 56 Q60 48 74 56 L78 94 Q60 100 42 94 Z" fill="url(#robe)" stroke="{gold}" stroke-width="1.2"/>
    <ellipse cx="60" cy="58" rx="12" ry="10" fill="#5a3d8a" stroke="{gold}" stroke-width="1.2"/>
    <rect x="64" y="66" width="10" height="30" rx="4" fill="{robe}"/>
    <path d="M48 30 Q44 8 66 4 Q88 8 80 30 Q74 44 62 46 Q50 44 48 30 Z" fill="{dark}"/>
    <ellipse cx="70" cy="32" rx="8" ry="8" fill="#0e0a18"/>
    <circle cx="73" cy="32" r="2" fill="{glow}"/>
    <circle cx="94" cy="58" r="13" fill="{glow}" opacity="0.18"/>
    <circle cx="94" cy="58" r="7" fill="{glow}" opacity="0.85"/>
    <path d="M94 72 v12" stroke="#8a6a3a" stroke-width="3"/>'''

# ------------------------------------------------ 咒术师 ------------------------------------------------
def curse(view):
    robe = "#24443f"; dark = "#122421"; cloth = "#31564f"; bone = "#e6ddc4"; glow = "#6dffb0"; gold = "#8fae7a"
    if view == "front":
        return f'''
        <path d="M40 54 Q22 94 26 134 L44 128 L50 136 L60 130 L70 136 L76 128 L94 134 Q98 94 80 54 Z" fill="{dark}"/>
        <path d="M42 88 L78 88 L86 132 L56 126 L50 136 L44 128 L34 132 Z" fill="{robe}" stroke="{gold}" stroke-width="1.2"/>
        <path d="M42 56 Q60 47 78 56 L82 92 Q60 100 38 92 Z" fill="{cloth}" stroke="{gold}" stroke-width="1.2"/>
        <path d="M52 62 l8 8 l8 -8 M52 74 l8 8 l8 -8" stroke="{glow}" stroke-width="1.4" fill="none" opacity="0.8"/>
        <ellipse cx="33" cy="60" rx="11" ry="9" fill="{robe}" stroke="{gold}" stroke-width="1.2"/>
        <ellipse cx="87" cy="60" rx="11" ry="9" fill="{robe}" stroke="{gold}" stroke-width="1.2"/>
        <rect x="26" y="66" width="10" height="30" rx="4" fill="{robe}"/>
        <rect x="84" y="66" width="10" height="30" rx="4" fill="{robe}"/>
        <path d="M44 32 Q38 8 60 4 Q82 8 76 32 Q72 46 60 48 Q48 46 44 32 Z" fill="{dark}"/>
        <ellipse cx="60" cy="32" rx="11" ry="11" fill="{bone}"/>
        <ellipse cx="60" cy="36" rx="7" ry="5" fill="#cdc3a9"/>
        <circle cx="55" cy="31" r="3.2" fill="#16241f"/><circle cx="65" cy="31" r="3.2" fill="#16241f"/>
        <circle cx="55" cy="31" r="1.5" fill="{glow}"/><circle cx="65" cy="31" r="1.5" fill="{glow}"/>
        <path d="M56 40 v3 M60 40 v4 M64 40 v3" stroke="#7a725c" stroke-width="1.4"/>
        <path d="M50 14 Q60 2 70 14" stroke="{bone}" stroke-width="3" fill="none"/>
        <rect x="90" y="40" width="4" height="72" rx="2" fill="#5a5140"/>
        <path d="M82 42 h20 l-4 14 h-12 Z" fill="#3a3a2e" stroke="{gold}" stroke-width="1.2"/>
        <circle cx="92" cy="48" r="9" fill="{glow}" opacity="0.22"/>
        <circle cx="92" cy="48" r="5" fill="{glow}" opacity="0.9"/><circle cx="92" cy="48" r="2" fill="#eafff2"/>
        <path d="M64 68 q6 18 0 34 M84 60 q8 26 2 54" stroke="#5a5140" stroke-width="2" fill="none" stroke-dasharray="3 4"/>'''
    if view == "back":
        return f'''
        <path d="M38 54 Q60 44 82 54 L90 132 L78 126 L68 136 L60 128 L52 136 L42 126 L30 132 Z" fill="url(#robe)" stroke="{gold}" stroke-width="1.5"/>
        <path d="M48 56 Q44 94 42 128 M72 56 Q76 94 78 128" stroke="#173029" stroke-width="2" fill="none"/>
        <ellipse cx="60" cy="82" rx="12" ry="14" fill="{bone}"/>
        <circle cx="56" cy="78" r="2.4" fill="{dark}"/><circle cx="64" cy="78" r="2.4" fill="{dark}"/>
        <path d="M56 88 v5 M60 88 v6 M64 88 v5" stroke="#8a8268" stroke-width="1.4"/>
        <ellipse cx="32" cy="60" rx="11" ry="9" fill="{robe}" stroke="{gold}" stroke-width="1.2"/>
        <ellipse cx="88" cy="60" rx="11" ry="9" fill="{robe}" stroke="{gold}" stroke-width="1.2"/>
        <path d="M44 32 Q38 8 60 4 Q82 8 76 32 Q72 46 60 48 Q48 46 44 32 Z" fill="{dark}"/>
        <path d="M50 16 Q60 6 70 16" stroke="{bone}" stroke-width="3" fill="none"/>
        <rect x="90" y="40" width="4" height="72" rx="2" fill="#5a5140"/>
        <path d="M82 42 h20 l-4 14 h-12 Z" fill="#3a3a2e" stroke="{gold}" stroke-width="1.2"/>
        <circle cx="92" cy="48" r="9" fill="{glow}" opacity="0.2"/>
        <circle cx="92" cy="48" r="5" fill="{glow}" opacity="0.9"/>'''
    return f'''
    <path d="M40 54 Q14 88 20 134 Q34 140 50 132 Q40 94 50 58 Z" fill="#173029"/>
    <path d="M42 92 L78 92 L84 134 L40 134 Z" fill="{robe}" stroke="{gold}" stroke-width="1.2"/>
    <path d="M48 56 Q60 48 74 56 L78 92 Q60 100 42 92 Z" fill="{cloth}" stroke="{gold}" stroke-width="1.2"/>
    <ellipse cx="60" cy="58" rx="11" ry="9" fill="{robe}" stroke="{gold}" stroke-width="1.2"/>
    <rect x="64" y="64" width="10" height="30" rx="4" fill="{robe}"/>
    <path d="M48 32 Q44 8 66 4 Q88 8 80 32 Q74 46 62 48 Q50 46 48 32 Z" fill="{dark}"/>
    <ellipse cx="72" cy="32" rx="9" ry="10" fill="{bone}"/>
    <circle cx="76" cy="31" r="2.2" fill="#16241f"/>
    <circle cx="76" cy="31" r="1.2" fill="{glow}"/>
    <rect x="90" y="40" width="4" height="72" rx="2" fill="#5a5140"/>
    <path d="M82 42 h20 l-4 14 h-12 Z" fill="#3a3a2e" stroke="{gold}" stroke-width="1.2"/>
    <circle cx="92" cy="48" r="9" fill="{glow}" opacity="0.2"/>
    <circle cx="92" cy="48" r="5" fill="{glow}" opacity="0.9"/>'''

UNIT_DEFS = {
    "swordsman": ('<linearGradient id="steel" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#c9d8e6"/><stop offset="0.5" stop-color="#8fa9c4"/><stop offset="1" stop-color="#5a7896"/></linearGradient>'
                  '<linearGradient id="cape" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#a33640"/><stop offset="1" stop-color="#5c1c26"/></linearGradient>', swordsman),
    "archer": ('<linearGradient id="cloak" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3f6b3a"/><stop offset="1" stop-color="#1c3320"/></linearGradient>', archer),
    "cleric": ('<linearGradient id="cape" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f2ecd9"/><stop offset="1" stop-color="#bdb59d"/></linearGradient>', cleric),
    "warlock": ('<linearGradient id="robe" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#5c3f92"/><stop offset="1" stop-color="#2a1b45"/></linearGradient>', warlock),
    "curse": ('<linearGradient id="robe" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#31564f"/><stop offset="1" stop-color="#122421"/></linearGradient>', curse),
}

for uid, (defs, fn) in UNIT_DEFS.items():
    for view in ("front", "side", "back"):
        body = fn(view)
        write(OUT / f"unit_{uid}_{view}.svg", wrap(120, 150, body, defs))
    # 战斗用背影
    write(OUT / f"unit_{uid}_back.svg", wrap(120, 150, fn("back"), defs))

# ============================ 怪物（正面） ============================
def monster_orc():
    return '''
    <ellipse cx="60" cy="112" rx="34" ry="6" fill="#000" opacity="0.35"/>
    <rect x="44" y="92" width="14" height="22" rx="5" fill="#4f7a3a"/>
    <rect x="64" y="92" width="14" height="22" rx="5" fill="#4f7a3a"/>
    <rect x="40" y="108" width="20" height="10" rx="3" fill="#3a2a1a"/>
    <rect x="62" y="108" width="20" height="10" rx="3" fill="#3a2a1a"/>
    <path d="M34 50 Q60 36 86 50 L90 86 Q60 100 30 86 Z" fill="#5f8a42" stroke="#3d5c28" stroke-width="2"/>
    <path d="M34 52 L22 44 L28 64 L38 62 Z" fill="#7a5634"/>
    <path d="M86 52 L98 46 L94 68 L86 62 Z" fill="#7a5634"/>
    <path d="M86 60 L104 26 L108 30 L96 68 Z" fill="#8a8a94"/>
    <path d="M98 30 Q112 22 112 40 Q106 36 102 34 Z" fill="#b0b0b8"/>
    <rect x="52" y="52" width="16" height="36" rx="4" fill="#4a3520" opacity="0.8"/>
    <circle cx="60" cy="34" r="19" fill="#6c9a4a"/>
    <path d="M42 28 L34 16 L48 20 Z" fill="#6c9a4a"/>
    <path d="M78 28 L86 16 L72 20 Z" fill="#6c9a4a"/>
    <ellipse cx="52" cy="32" rx="4" ry="3.5" fill="#f0e6c8"/><circle cx="53" cy="32" r="2" fill="#b32222"/>
    <ellipse cx="68" cy="32" rx="4" ry="3.5" fill="#f0e6c8"/><circle cx="67" cy="32" r="2" fill="#b32222"/>
    <path d="M46 38 Q60 44 74 38 L70 50 Q60 58 50 50 Z" fill="#4a5a2e"/>
    <path d="M48 46 L44 58 L52 50 Z" fill="#f0e6c8"/>
    <path d="M72 46 L76 58 L68 50 Z" fill="#f0e6c8"/>
    <path d="M52 54 Q60 58 68 54" stroke="#2d3a1c" stroke-width="2" fill="none"/>'''

def monster_troll():
    return '''
    <ellipse cx="60" cy="112" rx="30" ry="6" fill="#000" opacity="0.35"/>
    <rect x="46" y="86" width="10" height="26" rx="4" fill="#4f7f8a"/>
    <rect x="64" y="86" width="10" height="26" rx="4" fill="#4f7f8a"/>
    <rect x="42" y="106" width="18" height="9" rx="3" fill="#3a2a1a"/>
    <rect x="60" y="106" width="18" height="9" rx="3" fill="#3a2a1a"/>
    <path d="M40 48 Q60 38 80 48 L84 84 Q60 96 36 84 Z" fill="#4f7f8a" stroke="#335a63" stroke-width="2"/>
    <path d="M40 78 L80 78 L74 94 L46 94 Z" fill="#6b4a2f"/>
    <path d="M44 48 L28 62 L34 74 L48 60 Z" fill="#4f7f8a"/>
    <path d="M76 48 L90 40 L86 60 L78 62 Z" fill="#4f7f8a"/>
    <rect x="94" y="4" width="4" height="108" rx="2" fill="#7a5634"/>
    <path d="M96 4 L84 22 L96 34 Z" fill="#b8c2c8" stroke="#6a7880" stroke-width="1.5"/>
    <circle cx="60" cy="32" r="18" fill="#5c8c96"/>
    <path d="M42 30 L24 18 L40 22 Z" fill="#5c8c96"/>
    <path d="M78 30 L96 18 L80 22 Z" fill="#5c8c96"/>
    <path d="M56 26 L52 48 L60 44 L64 48 L62 24 Z" fill="#3f6a72"/>
    <circle cx="51" cy="31" r="2.5" fill="#ffe680"/><circle cx="69" cy="31" r="2.5" fill="#ffe680"/>
    <path d="M50 40 L46 50 L54 44 Z" fill="#e8e0c8"/><path d="M70 40 L74 50 L66 44 Z" fill="#e8e0c8"/>
    <path d="M46 22 Q60 14 74 22" stroke="#335a63" stroke-width="3" fill="none"/>
    <path d="M38 62 Q28 78 40 92" stroke="#335a63" stroke-width="3" fill="none"/>'''

def monster_ghoul():
    return '''
    <ellipse cx="60" cy="112" rx="32" ry="6" fill="#000" opacity="0.35"/>
    <path d="M36 62 Q60 50 84 62 L88 102 Q60 112 32 102 Z" fill="#8f8672" stroke="#5c5646" stroke-width="2"/>
    <path d="M40 92 L34 118 L48 106 Z" fill="#7a7260"/>
    <path d="M80 92 L86 118 L72 106 Z" fill="#7a7260"/>
    <path d="M36 64 L14 74 L20 82 L42 76 Z" fill="#9c9380"/>
    <path d="M84 64 L106 74 L100 82 L78 76 Z" fill="#9c9380"/>
    <path d="M14 74 L6 86 M12 78 L8 92 M18 80 L16 94" stroke="#d8d2be" stroke-width="2.5" stroke-linecap="round"/>
    <path d="M106 74 L114 86 M108 78 L112 92 M102 80 L104 94" stroke="#d8d2be" stroke-width="2.5" stroke-linecap="round"/>
    <path d="M44 42 Q60 30 76 42 L74 62 Q60 68 46 62 Z" fill="#a39a84" stroke="#5c5646" stroke-width="1.5"/>
    <circle cx="52" cy="44" r="3.4" fill="#2a1a1a"/><circle cx="68" cy="44" r="3.4" fill="#2a1a1a"/>
    <circle cx="52" cy="44" r="1.4" fill="#d63a3a"/><circle cx="68" cy="44" r="1.4" fill="#d63a3a"/>
    <path d="M46 54 L54 58 L50 64 L44 58 Z" fill="#3a2c26"/>
    <path d="M74 54 L66 58 L70 64 L76 58 Z" fill="#3a2c26"/>
    <path d="M52 60 v4 M58 60 v5 M64 60 v4 M68 60 v3" stroke="#5c5646" stroke-width="1.4"/>
    <path d="M38 74 L52 84 M82 74 L68 84" stroke="#5c5646" stroke-width="2"/>'''

def monster_gargoyle():
    return '''
    <ellipse cx="60" cy="112" rx="30" ry="5" fill="#000" opacity="0.3"/>
    <path d="M14 36 Q20 68 44 74 Q36 50 24 34 Z" fill="#5c6270" stroke="#3d424e" stroke-width="2"/>
    <path d="M106 36 Q100 68 76 74 Q84 50 96 34 Z" fill="#5c6270" stroke="#3d424e" stroke-width="2"/>
    <path d="M18 40 L30 58 M22 54 L34 68 M102 40 L90 58 M98 54 L86 68" stroke="#3d424e" stroke-width="2"/>
    <path d="M46 60 Q60 50 74 60 L78 88 Q60 96 42 88 Z" fill="#6d7280" stroke="#3d424e" stroke-width="2"/>
    <path d="M44 86 L38 104 L50 98 Z" fill="#6d7280"/><path d="M76 86 L82 104 L70 98 Z" fill="#6d7280"/>
    <path d="M44 64 L26 72 L32 82 L48 76 Z" fill="#6d7280"/>
    <path d="M76 64 L94 72 L88 82 L72 76 Z" fill="#6d7280"/>
    <path d="M26 72 L22 82 M30 76 L28 88 M94 72 L98 82 M90 76 L92 88" stroke="#3d424e" stroke-width="2.5"/>
    <circle cx="60" cy="40" r="17" fill="#7a8090" stroke="#3d424e" stroke-width="2"/>
    <path d="M46 28 L40 10 L54 22 Z" fill="#5c6270"/><path d="M74 28 L80 10 L66 22 Z" fill="#5c6270"/>
    <path d="M48 38 L56 40 L52 45 Z" fill="#c07aff"/><path d="M72 38 L64 40 L68 45 Z" fill="#c07aff"/>
    <path d="M50 48 Q60 54 70 48 L64 56 L60 52 L56 56 Z" fill="#3d424e"/>
    <path d="M52 52 L50 58 M60 54 L60 60 M68 52 L70 58" stroke="#c9cdd6" stroke-width="1.5"/>
    <circle cx="60" cy="66" r="4" fill="#9355e0" opacity="0.7"/>'''

def monster_necromancer():
    return '''
    <ellipse cx="60" cy="112" rx="30" ry="5" fill="#000" opacity="0.3"/>
    <path d="M36 54 Q60 42 84 54 L94 116 L74 108 L60 118 L46 108 L26 116 Z" fill="#232033" stroke="#4a3f6a" stroke-width="2"/>
    <path d="M46 70 L74 70 L70 96 L50 96 Z" fill="#2e2a44"/>
    <path d="M46 76 l6 6 l6 -6 l6 6 l6 -6" stroke="#6dffb0" stroke-width="1.4" fill="none" opacity="0.7"/>
    <path d="M44 32 Q60 6 76 32 Q74 48 60 52 Q46 48 44 32 Z" fill="#2a2640"/>
    <ellipse cx="60" cy="38" rx="16" ry="15" fill="#d9d2bc"/>
    <ellipse cx="54" cy="38" rx="4" ry="5" fill="#1a1826"/><ellipse cx="66" cy="38" rx="4" ry="5" fill="#1a1826"/>
    <circle cx="54" cy="38" r="1.8" fill="#6dffb0"/><circle cx="66" cy="38" r="1.8" fill="#6dffb0"/>
    <path d="M56 48 v4 M60 48 v5 M64 48 v4" stroke="#8a8268" stroke-width="1.5"/>
    <path d="M48 24 L44 12 L54 20 Z" fill="#e6ddc4"/><path d="M72 24 L76 12 L66 20 Z" fill="#e6ddc4"/>
    <rect x="92" y="20" width="4" height="88" rx="2" fill="#4a4436"/>
    <circle cx="94" cy="18" r="9" fill="#d9d2bc"/>
    <circle cx="90" cy="17" r="2" fill="#1a1826"/><circle cx="98" cy="17" r="2" fill="#1a1826"/>
    <circle cx="94" cy="18" r="14" fill="#6dffb0" opacity="0.14"/>
    <path d="M40 58 L24 72 L28 78 L44 66 Z" fill="#2e2a44"/>
    <path d="M80 58 L96 66 L92 74 L76 66 Z" fill="#2e2a44"/>'''

def monster_ogre():
    return '''
    <ellipse cx="60" cy="112" rx="40" ry="7" fill="#000" opacity="0.35"/>
    <rect x="38" y="88" width="16" height="24" rx="6" fill="#8a6a4a"/>
    <rect x="66" y="88" width="16" height="24" rx="6" fill="#8a6a4a"/>
    <rect x="34" y="106" width="22" height="10" rx="4" fill="#3a2a1a"/>
    <rect x="64" y="106" width="22" height="10" rx="4" fill="#3a2a1a"/>
    <ellipse cx="60" cy="74" rx="36" ry="26" fill="#a07a52" stroke="#6a4a2e" stroke-width="2"/>
    <ellipse cx="60" cy="80" rx="22" ry="16" fill="#c9a06e" opacity="0.7"/>
    <path d="M32 52 L14 44 L22 66 L38 62 Z" fill="#a07a52"/>
    <path d="M24 42 L40 20 L46 26 L32 48 Z" fill="#7a5634"/>
    <path d="M88 52 L106 44 L98 66 L82 62 Z" fill="#a07a52"/>
    <path d="M96 46 L112 34 L116 42 L100 60 Z" fill="#6b4a2f"/>
    <path d="M106 30 Q122 24 120 44 Q114 40 108 38 Z" fill="#9c9c9c"/>
    <circle cx="60" cy="32" r="20" fill="#a07a52" stroke="#6a4a2e" stroke-width="2"/>
    <path d="M44 26 L40 14 L50 22 Z" fill="#a07a52"/><path d="M76 26 L80 14 L70 22 Z" fill="#a07a52"/>
    <circle cx="52" cy="31" r="2.8" fill="#2a1a1a"/><circle cx="68" cy="31" r="2.8" fill="#2a1a1a"/>
    <circle cx="52" cy="31" r="1.2" fill="#ffcf4a"/><circle cx="68" cy="31" r="1.2" fill="#ffcf4a"/>
    <path d="M46 40 Q60 48 74 40 L72 52 Q60 60 48 52 Z" fill="#5a3a26"/>
    <path d="M48 48 L44 60 L52 52 Z" fill="#f0e6c8"/><path d="M72 48 L76 60 L68 52 Z" fill="#f0e6c8"/>
    <path d="M40 70 Q30 74 28 86 M80 70 Q90 74 92 86" stroke="#6a4a2e" stroke-width="3" fill="none"/>'''

MONSTERS = {"grunt": monster_orc, "troll": monster_troll, "ghoul": monster_ghoul,
            "gargoyle": monster_gargoyle, "necromancer": monster_necromancer, "ogre": monster_ogre}
for mid, fn in MONSTERS.items():
    write(OUT / f"mon_{mid}.svg", wrap(120, 120, fn()))

# ============================ 种族徽记 ============================
def emblem(inner, bg1, bg2, stroke):
    return f'''
    <defs><linearGradient id="eg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{bg1}"/><stop offset="1" stop-color="{bg2}"/></linearGradient></defs>
    <path d="M60 6 L104 20 L104 62 Q104 96 60 114 Q16 96 16 62 L16 20 Z" fill="url(#eg)" stroke="{stroke}" stroke-width="4"/>
    {inner}'''

write(OUT / "race_human.svg", wrap(120, 120, emblem(
    '<path d="M60 30 L72 52 L96 52 L76 66 L84 90 L60 76 L36 90 L44 66 L24 52 L48 52 Z" fill="#e6c15a"/>'
    '<circle cx="60" cy="26" r="7" fill="#e6c15a"/><path d="M60 14 v6 M48 20 l5 5 M72 20 l-5 5" stroke="#e6c15a" stroke-width="3"/>',
    "#2f5a8f", "#16304f", "#e6c15a")))
write(OUT / "race_orc.svg", wrap(120, 120, emblem(
    '<path d="M60 22 L92 38 L84 78 L60 100 L36 78 L28 38 Z" fill="#7a2a22" stroke="#3a1512" stroke-width="3"/>'
    '<path d="M38 44 L86 60 M86 44 L38 60" stroke="#d8d2c0" stroke-width="6" stroke-linecap="round"/>'
    '<path d="M44 66 L48 84 L54 70 Z M76 66 L72 84 L66 70 Z" fill="#f0e6c8"/>',
    "#8a3a2a", "#3d1812", "#c9a24a")))
write(OUT / "race_undead.svg", wrap(120, 120, emblem(
    '<ellipse cx="60" cy="56" rx="20" ry="22" fill="#d9d2bc"/>'
    '<circle cx="52" cy="52" r="5" fill="#14121c"/><circle cx="68" cy="52" r="5" fill="#14121c"/>'
    '<circle cx="52" cy="52" r="2" fill="#6dffb0"/><circle cx="68" cy="52" r="2" fill="#6dffb0"/>'
    '<path d="M52 68 v6 M58 68 v8 M64 68 v6 M70 68 v5" stroke="#8a8268" stroke-width="2"/>'
    '<path d="M60 22 Q60 8 70 10 Q66 18 66 24 Z" fill="#6dffb0" opacity="0.8"/>',
    "#2a2640", "#14121c", "#6dffb0")))
write(OUT / "race_nightelf.svg", wrap(120, 120, emblem(
    '<path d="M70 24 Q40 40 48 74 Q56 98 84 92 Q64 84 62 62 Q60 40 78 30 Z" fill="#7fe0c9"/>'
    '<path d="M52 84 Q76 82 88 60 Q74 64 64 74 Q58 78 52 84 Z" fill="#c9a24a"/>'
    '<circle cx="76" cy="40" r="4" fill="#eafff2"/>',
    "#24443f", "#122421", "#7fe0c9")))

print("units, monsters, emblems written")

# ============================ 战场背景 ============================
def battle_bg():
    stars = ""
    import random
    random.seed(7)
    for _ in range(90):
        x = random.randint(0, 1200); y = random.randint(4, 150)
        r = random.choice([0.7, 0.9, 1.1, 1.4]); o = random.uniform(0.25, 0.8)
        stars += f'<circle cx="{x}" cy="{y}" r="{r}" fill="#ffffff" opacity="{o:.2f}"/>'
    trees_l = ""
    for i, (x, h, w) in enumerate([(20, 70, 10), (50, 96, 12), (90, 60, 8), (140, 110, 13), (190, 74, 9), (230, 54, 7)]):
        trees_l += f'<path d="M{x} {300} L{x+w/2} {300-h} L{x+w} {300} Z" fill="#070c12"/><path d="M{x+2} {300-h*0.45} L{x-h*0.25} {300-h*0.2} L{x+w*0.2} {300-h*0.42} Z" fill="#070c12"/>'
    trees_r = ""
    for i, (x, h, w) in enumerate([(980, 80, 9), (1020, 66, 8), (1060, 100, 12), (1105, 54, 7), (1150, 88, 10), (1185, 64, 8)]):
        trees_r += f'<path d="M{x} {300} L{x+w/2} {300-h} L{x+w} {300} Z" fill="#070c12"/><path d="M{x+w/2} {300-h*0.3} L{x-w*0.3} {300-h*0.12} L{x+w*0.9} {300-h*0.28} Z" fill="#070c12"/>'
    flags = ""
    for i, (x, y, col) in enumerate([(560, 110, "#7b2733"), (640, 104, "#2f5a8f"), (760, 112, "#7b2733"), (830, 106, "#2f5a8f")]):
        flags += f'<path d="M{x} {y} v34" stroke="#1a1a20" stroke-width="2"/><path d="M{x} {y} l18 6 l-18 7 Z" fill="{col}"/>'
    return f'''
    <defs>
      <linearGradient id="bgsky" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#060a18"/><stop offset="0.4" stop-color="#141c3a"/>
        <stop offset="0.72" stop-color="#3a2a4e"/><stop offset="1" stop-color="#6b3f4a"/>
      </linearGradient>
      <radialGradient id="bgglow" cx="0.5" cy="0.5" r="0.5">
        <stop offset="0" stop-color="#ffe6b0" stop-opacity="0.55"/><stop offset="0.4" stop-color="#e0a060" stop-opacity="0.18"/><stop offset="1" stop-color="#e0a060" stop-opacity="0"/>
      </radialGradient>
      <radialGradient id="bgmoon" cx="0.42" cy="0.35" r="0.75">
        <stop offset="0" stop-color="#fff6d8"/><stop offset="0.65" stop-color="#d6c9a4"/><stop offset="1" stop-color="#9a8e72"/>
      </radialGradient>
      <linearGradient id="bgmtn" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#1a2240"/><stop offset="1" stop-color="#0b1020"/>
      </linearGradient>
      <linearGradient id="bgmtn2" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#141b2e"/><stop offset="1" stop-color="#080c16"/>
      </linearGradient>
      <linearGradient id="bgground" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#3a3c2c"/><stop offset="0.3" stop-color="#242a1c"/><stop offset="1" stop-color="#10160e"/>
      </linearGradient>
      <linearGradient id="bgroad" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#4a4334"/><stop offset="1" stop-color="#2a261c"/>
      </linearGradient>
      <linearGradient id="bgmist" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#8fa6c9" stop-opacity="0"/><stop offset="0.5" stop-color="#8fa6c9" stop-opacity="0.22"/><stop offset="1" stop-color="#8fa6c9" stop-opacity="0"/>
      </linearGradient>
      <linearGradient id="bgwall" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#4a5568"/><stop offset="1" stop-color="#202634"/>
      </linearGradient>
    </defs>
    <rect width="1200" height="510" fill="url(#bgsky)"/>
    {stars}
    <circle cx="960" cy="96" r="92" fill="url(#bgglow)"/>
    <circle cx="960" cy="96" r="44" fill="url(#bgmoon)"/>
    <g fill="#9a8e72" opacity="0.35"><ellipse cx="946" cy="86" rx="10" ry="7"/><ellipse cx="974" cy="106" rx="13" ry="9"/><ellipse cx="962" cy="118" rx="6" ry="4"/></g>
    <path d="M0 150 Q120 128 250 144 Q360 128 470 148 Q520 138 600 148 L600 160 L0 160 Z" fill="#1c2440" opacity="0.55"/>
    <path d="M600 144 Q760 126 900 142 Q1040 128 1200 146 L1200 168 L600 168 Z" fill="#1c2440" opacity="0.5"/>
    <path d="M0 210 L110 140 L210 196 L330 126 L470 210 L560 168 L700 214 L820 150 L960 208 L1080 156 L1200 206 L1200 320 L0 320 Z" fill="url(#bgmtn)"/>
    <path d="M0 250 L150 200 L280 248 L420 190 L560 252 L700 206 L860 258 L1010 204 L1200 250 L1200 330 L0 330 Z" fill="url(#bgmtn2)"/>
    <g fill="#0a0e18">
      <rect x="560" y="118" width="58" height="104"/>
      <path d="M550 118 L589 70 L628 118 Z"/>
      <rect x="630" y="96" width="34" height="126"/>
      <path d="M622 96 L647 52 L672 96 Z"/>
      <rect x="676" y="128" width="88" height="94"/>
      <rect x="700" y="78" width="30" height="56"/>
      <path d="M692 78 L715 40 L738 78 Z"/>
      <rect x="700" y="170" width="40" height="52" fill="#05070c"/>
      <rect x="780" y="120" width="26" height="102"/>
      <path d="M774 120 L793 82 L812 120 Z"/>
    </g>
    <g fill="#ffb347">
      <rect x="575" y="132" width="6" height="10"/><rect x="590" y="150" width="6" height="10"/>
      <rect x="640" y="120" width="5" height="9"/><rect x="648" y="150" width="5" height="9"/>
      <rect x="700" y="140" width="6" height="10"/><rect x="724" y="140" width="6" height="10"/>
      <rect x="786" y="136" width="5" height="8"/>
    </g>
    {flags}
    {trees_l}{trees_r}
    <ellipse cx="620" cy="236" rx="90" ry="16" fill="#ff8a3c" opacity="0.16"/>
    <rect x="0" y="280" width="1200" height="230" fill="url(#bgground)"/>
    <path d="M480 280 L720 280 L940 510 L260 510 Z" fill="url(#bgroad)"/>
    <path d="M540 280 L660 280 L760 510 L440 510 Z" fill="#3d3728" opacity="0.55"/>
    <g stroke="#000" stroke-opacity="0.25" stroke-width="2" fill="none">
      <path d="M300 510 L520 280"/><path d="M900 510 L680 280"/>
      <path d="M420 510 L560 280"/><path d="M780 510 L640 280"/>
    </g>
    <g fill="#1a1e12">
      <path d="M60 430 Q90 410 130 430 Q160 420 190 440 L190 470 L60 470 Z"/>
      <path d="M1000 430 Q1040 412 1080 430 Q1120 420 1160 442 L1160 470 L1000 470 Z"/>
      <ellipse cx="240" cy="400" rx="18" ry="7"/><ellipse cx="970" cy="396" rx="22" ry="8"/>
    </g>
    <g stroke="#5c5a4a" stroke-width="2" opacity="0.7">
      <path d="M220 470 l10 -22 M236 468 l4 -18 M950 472 l-8 -20 M966 470 l-2 -16"/>
    </g>
    <g fill="#b9b2a0" opacity="0.5">
      <ellipse cx="360" cy="470" rx="9" ry="3"/><ellipse cx="850" cy="482" rx="11" ry="3"/>
      <circle cx="540" cy="492" r="3"/><circle cx="680" cy="470" r="2.5"/>
    </g>
    <rect x="0" y="330" width="1200" height="70" fill="url(#bgmist)" opacity="0.7"/>
    <path d="M0 478 L1200 478 L1200 510 L0 510 Z" fill="url(#bgwall)"/>
    <g fill="#5a6578">
      <rect x="0" y="464" width="60" height="14"/><rect x="80" y="464" width="60" height="14"/><rect x="160" y="464" width="60" height="14"/>
      <rect x="240" y="464" width="60" height="14"/><rect x="900" y="464" width="60" height="14"/>
      <rect x="980" y="464" width="60" height="14"/><rect x="1060" y="464" width="60" height="14"/><rect x="1140" y="464" width="60" height="14"/>
    </g>
    <g opacity="0.45" stroke="#2a3244" stroke-width="1.5">
      <path d="M0 492 H1200"/><path d="M40 478 V510 M140 478 V510 M240 478 V510 M960 478 V510 M1060 478 V510 M1160 478 V510"/>
    </g>
    <g>
      <rect x="46" y="386" width="4" height="76" fill="#2a2a2a"/>
      <path d="M48 386 Q90 396 48 420 Z" fill="#2f5a8f" stroke="#e6c15a" stroke-width="1.5"/>
      <rect x="1150" y="386" width="4" height="76" fill="#2a2a2a"/>
      <path d="M1148 386 Q1106 396 1148 420 Z" fill="#2f5a8f" stroke="#e6c15a" stroke-width="1.5"/>
    </g>
    <g>
      <circle cx="330" cy="452" r="26" fill="#ff9a3c" opacity="0.16"/><rect x="328" y="440" width="4" height="28" fill="#3a2a1a"/>
      <path d="M330 430 Q340 440 330 452 Q320 440 330 430 Z" fill="#ffb347"/>
      <circle cx="870" cy="452" r="26" fill="#ff9a3c" opacity="0.16"/><rect x="868" y="440" width="4" height="28" fill="#3a2a1a"/>
      <path d="M870 430 Q880 440 870 452 Q860 440 870 430 Z" fill="#ffb347"/>
    </g>
    <rect width="1200" height="510" fill="url(#bgvignette)" opacity="0"/>
    '''

write(OUT / "grammar_bg.svg", wrap(1200, 510, battle_bg()))

# ============================ 设定图 ============================
NAME_CN = {"swordsman": ("步兵", "近战 · 词法基础 · 选择题", "重甲前排，贴身肉搏"),
           "archer": ("弓手", "远程 · 时态与语态 · 选择题", "远程射击，箭矢点杀"),
           "cleric": ("牧师", "治疗 · 句型与句子 · 填空题", "为附近受伤友军恢复生命"),
           "warlock": ("术士", "削弱 · 从句 · 选择题", "奥术弹削弱敌人攻击力"),
           "curse": ("咒术师", "诅咒 · 非谓语与特殊结构 · 填空题", "诅咒敌人持续掉血")}
VIEW_CN = {"front": "正面", "side": "侧面", "back": "背面"}

def strip_svg(svg):
    return svg[svg.index(">", svg.index("<svg")) + 1: svg.rindex("</svg>")]

def design_sheet(uid, w, h, cols, scale, cell_w, cell_h, label=True):
    defs, fn = UNIT_DEFS[uid]
    parts = [f'<rect width="{w}" height="{h}" fill="#0e1a15"/>']
    return defs, parts

# 兵种总设定图
W, H = 1560, 1660
parts = [f'<rect width="{W}" height="{H}" fill="#0e1a15"/>',
         f'<rect x="0" y="0" width="{W}" height="96" fill="#16261f"/>',
         f'<rect x="0" y="94" width="{W}" height="2" fill="#2c4a38"/>',
         f'<text x="48" y="52" font-family="Noto Sans SC, PingFang SC, sans-serif" font-size="30" fill="#eaf4e6" font-weight="bold">语法保卫 · 人族兵种设定图</text>',
         f'<text x="48" y="80" font-family="Noto Sans SC, PingFang SC, sans-serif" font-size="15" fill="#9db3a4">五兵种 · 全身正面 / 侧面 / 背面三视图 · 战斗中我方以背面视角由下向上推进</text>']
row_h = 300
for i, uid in enumerate(["swordsman", "archer", "cleric", "warlock", "curse"]):
    defs, fn = UNIT_DEFS[uid]
    name, spec, desc = NAME_CN[uid]
    y0 = 110 + i * row_h
    parts.append(f'<rect x="24" y="{y0}" width="{W-48}" height="{row_h-16}" rx="14" fill="#16261f" stroke="#2c4a38" stroke-width="1.5"/>')
    parts.append(f'<text x="52" y="{y0+46}" font-family="Noto Sans SC, PingFang SC, sans-serif" font-size="26" fill="#9be564" font-weight="bold">{name}</text>')
    parts.append(f'<text x="52" y="{y0+74}" font-family="Noto Sans SC, PingFang SC, sans-serif" font-size="14" fill="#eaf4e6">{spec}</text>')
    parts.append(f'<text x="52" y="{y0+98}" font-family="Noto Sans SC, PingFang SC, sans-serif" font-size="14" fill="#9db3a4">{desc}</text>')
    # 小色块显示属性
    parts.append(f'<text x="52" y="{y0+132}" font-family="Noto Sans SC, PingFang SC, sans-serif" font-size="12" fill="#6f8a78">兵种设定 · 人族守城军团</text>')
    for j, view in enumerate(["front", "side", "back"]):
        cx = 330 + j * 400
        parts.append(f'<rect x="{cx}" y="{y0+10}" width="380" height="266" rx="10" fill="#1a2d24" stroke="#2c4a38" stroke-width="1"/>')
        parts.append(f'<text x="{cx+190}" y="{y0+36}" text-anchor="middle" font-family="Noto Sans SC, PingFang SC, sans-serif" font-size="15" fill="#9db3a4">{VIEW_CN[view]}</text>')
        # 单位内容使用 viewBox 缩放
        body = fn(view)
        parts.append(f'<g transform="translate({cx + 70}, {y0 + 22}) scale(2.0)">{body}</g>')
        # defs 内的渐变需要在全局声明（这里每个单元格内联一份 defs）
        parts[-1] = f'<g transform="translate({cx + 70}, {y0 + 22}) scale(2.0)"><defs>{defs}</defs>{body}</g>'
parts.append(f'<text x="48" y="{H-18}" font-family="Noto Sans SC, PingFang SC, sans-serif" font-size="13" fill="#6f8a78">原始设定文件：tools/gen_grammar_art.py · Godot 工程：game-1</text>')
write(DESIGN / "grammar_units_lineup.svg", wrap(W, H, "".join(parts)))

# 单兵种设定图
for uid in UNIT_DEFS:
    defs, fn = UNIT_DEFS[uid]
    name, spec, desc = NAME_CN[uid]
    W2, H2 = 1200, 560
    p = [f'<rect width="{W2}" height="{H2}" fill="#0e1a15"/>',
         f'<rect x="0" y="0" width="{W2}" height="84" fill="#16261f"/>',
         f'<text x="44" y="46" font-family="Noto Sans SC, PingFang SC, sans-serif" font-size="28" fill="#eaf4e6" font-weight="bold">{name} · 兵种设定图</text>',
         f'<text x="44" y="70" font-family="Noto Sans SC, PingFang SC, sans-serif" font-size="15" fill="#9db3a4">{spec} · {desc}</text>']
    for j, view in enumerate(["front", "side", "back"]):
        cx = 50 + j * 380
        p.append(f'<rect x="{cx}" y="108" width="340" height="380" rx="12" fill="#16261f" stroke="#2c4a38" stroke-width="1.5"/>')
        p.append(f'<text x="{cx+170}" y="142" text-anchor="middle" font-family="Noto Sans SC, PingFang SC, sans-serif" font-size="17" fill="#9db3a4">{VIEW_CN[view]}</text>')
        p.append(f'<g transform="translate({cx + 50}, 156) scale(2.0)"><defs>{defs}</defs>{fn(view)}</g>')
    p.append(f'<text x="44" y="{H2-16}" font-family="Noto Sans SC, PingFang SC, sans-serif" font-size="13" fill="#6f8a78">game-1 · 语法保卫</text>')
    write(DESIGN / f"unit_{uid}_sheet.svg", wrap(W2, H2, "".join(p)))

print("background + design sheets written")
