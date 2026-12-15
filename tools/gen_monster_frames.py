#!/usr/bin/env python3
"""从 data/sprites 下的单张妖魔 SVG 生成行走/攻击序列帧到 data/sprites/frames/。

行走帧：把腿/脚元素单独抽出来做左右交替踏步，身体只做轻微起伏，不再整体摇摆；
幽灵没有腿，用轻微悬浮起伏。攻击帧保留整体蓄力/扑击变换与爪击弧光。
纯标准库，无第三方依赖。
"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPRITES = os.path.join(ROOT, "data", "sprites")
FRAMES = os.path.join(SPRITES, "frames")

KINDS = {
    "alien": "#b7ff6a",
    "demon": "#ff9a5c",
    "ghost": "#aef6ff",
    "skeleton": "#f5e6a8",
}

ELEMENT_RE = re.compile(r'<(?:path|ellipse|circle)\b[^>]*?/>')


def split_svg(text):
    m = re.match(r"(<svg[^>]*>)(.*?)(</svg>)\s*$", text, re.S)
    assert m, "unexpected svg layout"
    head, body, tail = m.group(1), m.group(2), m.group(3)
    defs_end = body.rfind("</defs>")
    defs = ""
    if defs_end != -1:
        defs = body[:defs_end + len("</defs>")]
        body = body[defs_end + len("</defs>"):]
    shadow = ""
    sm = re.search(r"\s*<ellipse\b[^>]*?/>", body)
    if sm:
        shadow = sm.group(0)
        body = body[:sm.start()] + body[sm.end():]
    return head, defs, shadow, body, tail


def _bounds(el):
    d = re.search(r'\bd="([^"]*)"', el)
    if d:
        nums = [float(x) for x in re.findall(r"-?\d+(?:\.\d+)?", d.group(1))]
        if len(nums) < 4:
            return None
        xs, ys = nums[0::2], nums[1::2]
        return min(xs), max(xs), min(ys), max(ys)
    cm = re.search(r'\bcx="([-\d.]+)"', el)
    cy = re.search(r'\bcy="([-\d.]+)"', el)
    rr = re.search(r'\br="([-\d.]+)"', el)
    if cm and cy and rr:
        cx, cyy, r = float(cm.group(1)), float(cy.group(1)), float(rr.group(1))
        return cx - r, cx + r, cyy - r, cyy + r
    return None


def _split_multi(el):
    dm = re.search(r'\bd="([^"]*)"', el)
    if not dm:
        return [el]
    parts = re.findall(r"M[^M]+", dm.group(1))
    if len(parts) <= 1:
        return [el]
    out = []
    for part in parts:
        out.append(el[:dm.start(1)] + part.strip() + el[dm.end(1):])
    return out


def classify_body(body):
    others, left, right = [], [], []
    for raw in ELEMENT_RE.findall(body):
        for el in _split_multi(raw):
            b = _bounds(el)
            if b and b[2] >= 180 and b[3] >= 215:
                cx = (b[0] + b[1]) * 0.5
                (left if cx < 128 else right).append(el)
            else:
                others.append(el)
    return "".join(others), "".join(left), "".join(right)


def _wrap(items, transform):
    if not items:
        return ""
    return f'  <g transform="{transform}">\n{items}\n  </g>\n'


def make_parts_frame(head, defs, shadow, inner, tail, extra=""):
    return f"""{head}
{defs}{shadow}
{inner}{extra}
{tail}
"""


def make_frame(head, defs, shadow, body, tail, transform, extra=""):
    return f"""{head}
{defs}{shadow}
  <g transform="{transform}">
{body}
  </g>
{extra}
{tail}
"""


def walk_frames(kind, head, defs, shadow, body, tail, accent):
    if kind == "ghost":
        bobs = ["translate(0,-3)", "", "translate(0,-2)", ""]
        return [(f"walk_{i}.svg",
                 make_frame(head, defs, shadow, body, tail, tr, ""))
                for i, tr in enumerate(bobs)]
    others, left, right = classify_body(body)
    bob_up = "translate(0,-1.5)"
    squash = "translate(0,1) translate(128 244) scale(1.015 0.98) translate(-128 -244)"
    specs = [
        (bob_up, "translate(-1,-6)", 0),      # 左脚抬起前迈
        (squash, "", 0),                       # 落地
        (bob_up, "", 0),                       # 右脚抬起前迈
        (squash, "", 0),                       # 落地
    ]
    out = []
    for i, (body_t, first_leg, _) in enumerate(specs):
        if i == 0:
            left_t, right_t = first_leg, ""
        elif i == 2:
            left_t, right_t = "", "translate(1,-6)"
        else:
            left_t, right_t = "", ""
        inner = _wrap(others, body_t) + _wrap(left, left_t if left_t else "translate(0,0)") + _wrap(right, right_t if right_t else "translate(0,0)")
        out.append((f"walk_{i}.svg", make_parts_frame(head, defs, shadow, inner, tail)))
    return out


def attack_frames(head, defs, shadow, body, tail, accent):
    slashes_big = (
        f'<path d="M 150 34 C 236 70 252 168 190 228" fill="none" stroke="{accent}" '
        'stroke-width="12" opacity="0.85" stroke-linecap="round"/>'
        '<path d="M 168 74 C 222 102 230 156 196 198" fill="none" stroke="#ffffff" '
        'stroke-width="5" opacity="0.9" stroke-linecap="round"/>'
        '<path d="M 158 60 L 178 44 L 180 70 Z" fill="#fff6c8" opacity="0.85"/>'
        '<path d="M 150 196 L 132 214 L 164 214 Z" fill="#fff6c8" opacity="0.7"/>'
    )
    slashes_fade = (
        f'<path d="M 150 34 C 236 70 252 168 190 228" fill="none" stroke="{accent}" '
        'stroke-width="8" opacity="0.32" stroke-linecap="round"/>'
    )
    frames = [
        ("translate(0,2) translate(128 244) scale(1.035 0.955) rotate(-8 128 244) translate(-128 -244)", ""),
        ("translate(10,-2) rotate(7 128 244)", slashes_big),
        ("translate(4,0) rotate(3 128 244)", slashes_fade),
    ]
    out = []
    for i, (tr, extra) in enumerate(frames):
        out.append((f"attack_{i}.svg", make_frame(head, defs, shadow, body, tail, tr, extra)))
    return out


def main():
    os.makedirs(FRAMES, exist_ok=True)
    for kind, accent in KINDS.items():
        src = os.path.join(SPRITES, f"{kind}.svg")
        with open(src, encoding="utf-8") as f:
            head, defs, shadow, body, tail = split_svg(f.read())
        for name, content in walk_frames(kind, head, defs, shadow, body, tail, accent) + attack_frames(head, defs, shadow, body, tail, accent):
            dst = os.path.join(FRAMES, f"{kind}_{name}")
            with open(dst, "w", encoding="utf-8") as f:
                f.write(content)
        print(f"{kind}: 4 walk + 3 attack frames")


if __name__ == "__main__":
    main()
