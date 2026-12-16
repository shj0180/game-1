# -*- coding: utf-8 -*-
"""生成游戏路线/知识地图的精细地图 SVG：世界总图、5 张区域地图、13 张章节地图。
全部为程序生成的原创幻想地图（羊皮卷/俯视 RPG 风格），不使用任何第三方地图素材。"""
import math, random, pathlib

OUT = pathlib.Path("data/sprites/route")
OUT.mkdir(parents=True, exist_ok=True)

def rnd(seed):
    return random.Random(seed)

def smooth_path(pts, closed=False, tension=0.5):
    """Catmull-Rom -> cubic bezier path d"""
    n = len(pts)
    if n < 2:
        return ""
    def P(i):
        if closed:
            return pts[i % n]
        return pts[max(0, min(n - 1, i))]
    d = [f"M {pts[0][0]:.1f} {pts[0][1]:.1f}"]
    segs = n if closed else n - 1
    for i in range(segs):
        p0, p1, p2, p3 = P(i - 1), P(i), P(i + 1), P(i + 2)
        c1 = (p1[0] + (p2[0] - p0[0]) * tension / 3.0, p1[1] + (p2[1] - p0[1]) * tension / 3.0)
        c2 = (p2[0] - (p3[0] - p1[0]) * tension / 3.0, p2[1] - (p3[1] - p1[1]) * tension / 3.0)
        d.append(f"C {c1[0]:.1f} {c1[1]:.1f} {c2[0]:.1f} {c2[1]:.1f} {p2[0]:.1f} {p2[1]:.1f}")
    if closed:
        d.append("Z")
    return " ".join(d)

def blob_pts(cx, cy, rx, ry, r, n=14, jitter=0.18):
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        k = 1.0 + r.uniform(-jitter, jitter)
        pts.append((cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k))
    return pts

def blob(cx, cy, rx, ry, r, fill, opacity=1.0, n=14, jitter=0.18, stroke=None, sw=0):
    pts = blob_pts(cx, cy, rx, ry, r, n, jitter)
    st = f' stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"' if stroke else ""
    return f'<path d="{smooth_path(pts, True)}" fill="{fill}" opacity="{opacity:.2f}"{st}/>'

def strip_path(pts, width, color, opacity=1.0, dash=None, cap="round"):
    d = smooth_path(pts)
    da = f' stroke-dasharray="{dash}"' if dash else ""
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width}" stroke-linecap="{cap}" stroke-linejoin="round" opacity="{opacity:.2f}"{da}/>'

class Map:
    def __init__(self, w, h, seed):
        self.w, self.h, self.r = w, h, random.Random(seed)
        self.defs, self.parts = [], []
        self._gid = 0

    def uid(self):
        self._gid += 1
        return f"g{self._gid}"

    def lin(self, stops, x1=0, y1=0, x2=0, y2=1):
        gid = self.uid()
        st = "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops)
        self.defs.append(f'<linearGradient id="{gid}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{st}</linearGradient>')
        return f"url(#{gid})"

    def rad(self, stops, cx=0.5, cy=0.5, rr=0.6):
        gid = self.uid()
        st = "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops)
        self.defs.append(f'<radialGradient id="{gid}" cx="{cx}" cy="{cy}" r="{rr}">{st}</radialGradient>')
        return f"url(#{gid})"

    def add(self, s):
        self.parts.append(s)

    def rect(self, x, y, w, h, fill, opacity=1.0, rx=0):
        self.add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}" opacity="{opacity}"/>')

    def base_terrain(self, c1, c2, c3):
        g = self.lin([(0, c1), (0.55, c2), (1, c3)])
        self.rect(0, 0, self.w, self.h, g)
        # 大块明暗地形色斑
        for i in range(26):
            x = self.r.uniform(-60, self.w + 60)
            y = self.r.uniform(-40, self.h + 40)
            rx = self.r.uniform(90, 260)
            ry = self.r.uniform(50, 150)
            cols = [c1, c2, c3]
            col = self.r.choice(cols)
            self.add(blob(x, y, rx, ry, self.r, col, self.r.uniform(0.16, 0.34), 12, 0.22))
        # 细微纹理点
        for i in range(260):
            x, y = self.r.uniform(0, self.w), self.r.uniform(0, self.h)
            s = self.r.uniform(1.0, 3.2)
            col = "#ffffff" if self.r.random() < 0.5 else "#000000"
            self.add(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{s:.1f}" fill="{col}" opacity="{self.r.uniform(0.03,0.08):.2f}"/>')

    def contours(self, col, count=12, ymin=0.1, ymax=0.9, op=0.18):
        for i in range(count):
            y0 = self.h * (ymin + (ymax - ymin) * (i + self.r.random() * 0.4) / count)
            amp = self.r.uniform(16, 48)
            pts = []
            for k in range(7):
                x = self.w * k / 6.0
                y = y0 + math.sin(k * 1.3 + self.r.uniform(0, 2)) * amp + self.r.uniform(-10, 10)
                pts.append((x, y))
            self.add(strip_path(pts, self.r.uniform(1.0, 2.2), col, op))

    def ridge_row(self, base_y, col, dark, count=7, hmin=60, hmax=130, snow=None, x0=0, x1=None, y_jit=26):
        x1 = self.w if x1 is None else x1
        for i in range(count):
            cx = x0 + (x1 - x0) * (i + 0.5) / count + self.r.uniform(-30, 30)
            h = self.r.uniform(hmin, hmax)
            w = h * self.r.uniform(1.3, 2.1)
            self.mountain(cx, base_y + self.r.uniform(-y_jit, y_jit), w, h, col, dark, snow)

    def mountain(self, cx, by, w, h, col, dark, snow=None):
        l = (cx - w * 0.5, by)
        pk = (cx + self.r.uniform(-w * 0.08, w * 0.08), by - h)
        rr = (cx + w * 0.5, by)
        self.add(f'<polygon points="{l[0]:.1f},{l[1]:.1f} {pk[0]:.1f},{pk[1]:.1f} {rr[0]:.1f},{rr[1]:.1f}" fill="{dark}"/>')
        # 受光面
        mid = (cx + w * 0.08, by)
        self.add(f'<polygon points="{l[0]:.1f},{l[1]:.1f} {pk[0]:.1f},{pk[1]:.1f} {mid[0]:.1f},{mid[1]:.1f} {cx - w*0.18:.1f},{by - h*0.34:.1f}" fill="{col}"/>')
        # 山脊线
        self.add(strip_path([(cx - w*0.12, by - h*0.85), (cx - w*0.02, by - h*0.45), (cx + w*0.05, by - h*0.08)], max(1.2, w*0.02), dark, 0.55))
        if snow:
            sp = [(pk[0], pk[1]), (pk[0] + w*0.16, pk[1] + h*0.24), (pk[0] + w*0.05, pk[1] + h*0.16), (pk[0] - w*0.03, pk[1] + h*0.27), (pk[0] - w*0.15, pk[1] + h*0.22)]
            self.add(f'<polygon points="{" ".join(f"{x:.1f},{y:.1f}" for x,y in sp)}" fill="{snow}" opacity="0.92"/>')

    def tree(self, x, y, s, leaf="#2f6b3a", leaf2="#3f8a4c", dark="#1d3f2a", trunk="#5a3b22", r=None, kind="round"):
        if kind == "pine":
            self.add(f'<rect x="{x-2*s:.1f}" y="{y-6*s:.1f}" width="{4*s:.1f}" height="{7*s:.1f}" fill="{trunk}"/>')
            for k in range(3):
                yy = y - 5*s - k*7*s
                ww = (10 - k*2.2) * s
                self.add(f'<polygon points="{x-ww:.1f},{yy:.1f} {x:.1f},{yy-12*s:.1f} {x+ww:.1f},{yy:.1f}" fill="{dark if k==0 else (leaf if k==1 else leaf2)}"/>')
            self.add(f'<polygon points="{x:.1f},{y-40*s:.1f} {x+3*s:.1f},{y-29*s:.1f} {x:.1f},{y-24*s:.1f}" fill="{leaf2}" opacity="0.5"/>')
            return
        self.add(f'<rect x="{x-2.4*s:.1f}" y="{y-8*s:.1f}" width="{4.8*s:.1f}" height="{9*s:.1f}" fill="{trunk}"/>')
        self.add(f'<ellipse cx="{x:.1f}" cy="{y+1.5*s:.1f}" rx="{11*s:.1f}" ry="{3.4*s:.1f}" fill="#000" opacity="0.22"/>')
        for dx, dy, rr, c in [(-7, -16, 10, dark), (7, -16, 10, dark), (0, -22, 11, leaf), (-4, -24, 7, leaf2), (5, -26, 6, leaf2)]:
            self.add(f'<circle cx="{x+dx*s:.1f}" cy="{y+dy*s:.1f}" r="{rr*s:.1f}" fill="{c}"/>')
        self.add(f'<circle cx="{x-3*s:.1f}" cy="{y-29*s:.1f}" r="{4.5*s:.1f}" fill="#ffffff" opacity="0.10"/>')

    def forest(self, x0, y0, x1, y1, n, leaf, leaf2, dark, trunk, kinds=("round", "pine"), smin=0.7, smax=1.3):
        items = []
        for i in range(n):
            x = self.r.uniform(x0, x1); y = self.r.uniform(y0, y1)
            item = (y, x)
            items.append(item)
        items.sort()
        for y, x in items:
            s = self.r.uniform(smin, smax)
            self.tree(x, y, s, leaf, leaf2, dark, trunk, kind=self.r.choice(kinds))

    def rock(self, x, y, s, col="#7d8288", dark="#4a4f56", light="#aeb4bb"):
        pts = [(x-18*s, y), (x-12*s, y-14*s), (x-2*s, y-22*s), (x+11*s, y-16*s), (x+19*s, y-2*s), (x+8*s, y+4*s), (x-10*s, y+4*s)]
        self.add(f'<polygon points="{" ".join(f"{px:.1f},{py:.1f}" for px,py in pts)}" fill="{dark}"/>')
        self.add(f'<polygon points="{x-4*s:.1f},{y-21*s:.1f} {x+10*s:.1f},{y-16*s:.1f} {x+4*s:.1f},{y-4*s:.1f} {x-8*s:.1f},{y-10*s:.1f}" fill="{col}"/>')
        self.add(f'<polygon points="{x-2*s:.1f},{y-19*s:.1f} {x+7*s:.1f},{y-15*s:.1f} {x+2*s:.1f},{y-9*s:.1f}" fill="{light}" opacity="0.6"/>')

    def river(self, pts, width=26, c1="#3f7f9e", c2="#69b3c4", c3="#bfe9ef"):
        self.add(strip_path(pts, width + 10, "#20384a", 0.45))
        self.add(strip_path(pts, width, c1))
        self.add(strip_path(pts, width * 0.62, c2, 0.9))
        self.add(strip_path(pts, width * 0.22, c3, 0.55, dash="4 14"))
        # 波纹
        for i in range(len(pts) - 1):
            mx = (pts[i][0] + pts[i+1][0]) / 2
            my = (pts[i][1] + pts[i+1][1]) / 2
            for k in range(2):
                self.add(strip_path([(mx-12+self.r.uniform(-8,8), my+self.r.uniform(-6,6)), (mx+self.r.uniform(-4,4), my-3+self.r.uniform(-4,4)), (mx+12+self.r.uniform(-8,8), my+self.r.uniform(-5,5))], 1.6, c3, 0.55))

    def lake(self, cx, cy, rx, ry, c1="#2f6f8e", c2="#6fb7cf", c3="#d3f1f5"):
        self.add(blob(cx, cy + ry*0.16, rx * 1.03, ry * 0.9, self.r, "#1a2c33", 0.45, 18, 0.12))
        self.add(blob(cx, cy, rx, ry, self.r, c1, 1.0, 18, 0.14, stroke="#d8eef2", sw=2))
        self.add(blob(cx, cy - ry*0.1, rx * 0.72, ry * 0.6, self.r, c2, 0.85, 14, 0.18))
        self.add(blob(cx - rx*0.2, cy - ry*0.25, rx * 0.34, ry * 0.22, self.r, c3, 0.5, 10, 0.25))
        for i in range(4):
            y = cy - ry*0.4 + i * ry*0.26
            self.add(strip_path([(cx - rx*0.4 + self.r.uniform(-14,14), y), (cx, y + self.r.uniform(-5,5)), (cx + rx*0.4 + self.r.uniform(-14,14), y)], 2.0, c3, 0.5, dash="10 12"))

    def cloud(self, x, y, s, col="#ffffff", op=0.35):
        self.add(f'<g opacity="{op}">')
        for dx, dy, rr in [(-34, 6, 22), (-10, -4, 28), (18, 2, 24), (40, 8, 16), (0, 12, 30)]:
            self.add(f'<ellipse cx="{x+dx*s:.1f}" cy="{y+dy*s:.1f}" rx="{rr*s:.1f}" ry="{rr*0.55*s:.1f}" fill="{col}"/>')
        self.add('</g>')

    def smoke(self, x, y, s=1.0, col="#d9d4cc", op=0.3):
        for i in range(5):
            self.add(f'<circle cx="{x + self.r.uniform(-12,12)*s:.1f}" cy="{y - i*16*s:.1f}" r="{(10 + i*6)*s:.1f}" fill="{col}" opacity="{op*(1-i*0.14):.2f}"/>')

    def embers(self, x0, y0, x1, y1, n, col="#ffb46b"):
        for i in range(n):
            x = self.r.uniform(x0, x1); y = self.r.uniform(y0, y1)
            self.add(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{self.r.uniform(1.4,3.4):.1f}" fill="{col}" opacity="{self.r.uniform(0.35,0.85):.2f}"/>')

    def stars(self, x0, y0, x1, y1, n, col="#f6f1d8"):
        for i in range(n):
            x = self.r.uniform(x0, x1); y = self.r.uniform(y0, y1)
            rr = self.r.uniform(0.8, 2.0)
            self.add(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{rr:.1f}" fill="{col}" opacity="{self.r.uniform(0.4,0.95):.2f}"/>')

    # ---- 建筑 ----
    def house(self, x, y, s, wall="#c9b08a", roof="#8f4a35", window="#ffd98a", shadow="#000"):
        self.add(f'<ellipse cx="{x:.1f}" cy="{y+10*s:.1f}" rx="{42*s:.1f}" ry="{12*s:.1f}" fill="{shadow}" opacity="0.28"/>')
        self.add(f'<rect x="{x-26*s:.1f}" y="{y-34*s:.1f}" width="{52*s:.1f}" height="{44*s:.1f}" fill="{wall}" stroke="#4a3a2c" stroke-width="{2*s:.1f}"/>')
        self.add(f'<rect x="{x-26*s:.1f}" y="{y-34*s:.1f}" width="{16*s:.1f}" height="{44*s:.1f}" fill="#000" opacity="0.16"/>')
        self.add(f'<polygon points="{x-36*s:.1f},{y-34*s:.1f} {x:.1f},{y-64*s:.1f} {x+36*s:.1f},{y-34*s:.1f}" fill="{roof}" stroke="#3a2620" stroke-width="{2*s:.1f}"/>')
        self.add(f'<polygon points="{x-36*s:.1f},{y-34*s:.1f} {x:.1f},{y-64*s:.1f} {x-2*s:.1f},{y-36*s:.1f}" fill="#ffffff" opacity="0.10"/>')
        self.add(f'<rect x="{x-6*s:.1f}" y="{y-16*s:.1f}" width="{12*s:.1f}" height="{26*s:.1f}" fill="#3c2a1c"/>')
        for wx in (-18, 10):
            self.add(f'<rect x="{x+wx*s:.1f}" y="{y-28*s:.1f}" width="{8*s:.1f}" height="{9*s:.1f}" fill="{window}" stroke="#3a2a1c" stroke-width="{1.4*s:.1f}"/>')

    def tower(self, x, y, s, wall="#8e97a8", wall_d="#5a6474", roof="#6b3f7a", glow="#ffd77a", flag="#d94b4b", top_glow=None):
        self.add(f'<ellipse cx="{x:.1f}" cy="{y+6*s:.1f}" rx="{40*s:.1f}" ry="{12*s:.1f}" fill="#000" opacity="0.3"/>')
        self.add(f'<rect x="{x-24*s:.1f}" y="{y-96*s:.1f}" width="{48*s:.1f}" height="{102*s:.1f}" fill="{wall}" stroke="#2e343f" stroke-width="{2*s:.1f}"/>')
        self.add(f'<rect x="{x-24*s:.1f}" y="{y-96*s:.1f}" width="{16*s:.1f}" height="{102*s:.1f}" fill="{wall_d}" opacity="0.75"/>')
        for yy in (-84, -66, -48, -30):
            self.add(f'<path d="M {x-24*s:.1f} {y+(yy-4)*s:.1f} Q {x:.1f} {y+(yy+6)*s:.1f} {x+24*s:.1f} {y+(yy-4)*s:.1f}" fill="none" stroke="#2e343f" stroke-width="{1.4*s:.1f}" opacity="0.6"/>')
        for wy in (-78, -54):
            self.add(f'<rect x="{x-6*s:.1f}" y="{y+wy*s:.1f}" width="{12*s:.1f}" height="{16*s:.1f}" rx="{5*s:.1f}" fill="{glow}" stroke="#3a2a1c" stroke-width="{1.4*s:.1f}"/>')
        self.add(f'<polygon points="{x-32*s:.1f},{y-96*s:.1f} {x:.1f},{y-142*s:.1f} {x+32*s:.1f},{y-96*s:.1f}" fill="{roof}" stroke="#2a1e33" stroke-width="{2*s:.1f}"/>')
        self.add(f'<polygon points="{x-32*s:.1f},{y-96*s:.1f} {x:.1f},{y-142*s:.1f} {x-6*s:.1f},{y-96*s:.1f}" fill="#ffffff" opacity="0.12"/>')
        self.add(f'<rect x="{x-1.5*s:.1f}" y="{y-170*s:.1f}" width="{3*s:.1f}" height="{28*s:.1f}" fill="#2e2a26"/>')
        self.add(f'<polygon points="{x+1.5*s:.1f},{y-170*s:.1f} {x+24*s:.1f},{y-162*s:.1f} {x+1.5*s:.1f},{y-152*s:.1f}" fill="{flag}"/>')
        if top_glow:
            self.add(f'<circle cx="{x:.1f}" cy="{y-112*s:.1f}" r="{26*s:.1f}" fill="{top_glow}" opacity="0.35"/>')

    def castle(self, x, y, s, wall="#c8c0ad", dark="#7d7666", roof="#33506f", flag="#c94b4b", glow="#ffd98a"):
        self.add(f'<ellipse cx="{x:.1f}" cy="{y+10*s:.1f}" rx="{112*s:.1f}" ry="{26*s:.1f}" fill="#000" opacity="0.3"/>')
        # 城墙
        self.add(f'<rect x="{x-96*s:.1f}" y="{y-52*s:.1f}" width="{192*s:.1f}" height="{58*s:.1f}" fill="{dark}" stroke="#2b2b2b" stroke-width="{2*s:.1f}"/>')
        self.add(f'<rect x="{x-96*s:.1f}" y="{y-52*s:.1f}" width="{192*s:.1f}" height="{16*s:.1f}" fill="{wall}"/>')
        for i in range(11):
            tx = x - 96*s + i * 18.2*s
            self.add(f'<rect x="{tx:.1f}" y="{y-64*s:.1f}" width="{10*s:.1f}" height="{12*s:.1f}" fill="{wall}" stroke="#2b2b2b" stroke-width="{1.4*s:.1f}"/>')
        # 城门
        self.add(f'<path d="M {x-22*s:.1f} {y+4*s:.1f} L {x-22*s:.1f} {y-26*s:.1f} Q {x:.1f} {y-50*s:.1f} {x+22*s:.1f} {y-26*s:.1f} L {x+22*s:.1f} {y+4*s:.1f} Z" fill="#2a2118" stroke="#3a2f22" stroke-width="{3*s:.1f}"/>')
        self.add(f'<rect x="{x-2.5*s:.1f}" y="{y-30*s:.1f}" width="{5*s:.1f}" height="{34*s:.1f}" fill="#8a6a3a" opacity="0.6"/>')
        for i in range(3):
            self.add(f'<rect x="{x-12*s:.1f}" y="{y+(-20+i*9)*s:.1f}" width="{24*s:.1f}" height="{3*s:.1f}" fill="#6b522e" opacity="0.6"/>')
        # 塔楼
        for dx, hh, rr in [(-96, 96, "#33415f"), (96, 96, "#33415f"), (-40, 132, "#3b4a6b"), (40, 132, "#3b4a6b")]:
            tx = x + dx * s
            w = 26 * s
            self.add(f'<rect x="{tx-w/2:.1f}" y="{y-hh*s:.1f}" width="{w:.1f}" height="{hh*s+8*s:.1f}" fill="{wall}" stroke="#2b2b2b" stroke-width="{2*s:.1f}"/>')
            self.add(f'<rect x="{tx-w/2:.1f}" y="{y-hh*s:.1f}" width="{w*0.35:.1f}" height="{hh*s+8*s:.1f}" fill="{dark}" opacity="0.55"/>')
            self.add(f'<polygon points="{tx-w*0.7:.1f},{y-hh*s:.1f} {tx:.1f},{y-(hh+34)*s:.1f} {tx+w*0.7:.1f},{y-hh*s:.1f}" fill="{rr}" stroke="#1f2533" stroke-width="{2*s:.1f}"/>')
            for wy in (0.42, 0.62, 0.8):
                self.add(f'<rect x="{tx-4*s:.1f}" y="{y-hh*s*wy:.1f}" width="{8*s:.1f}" height="{11*s:.1f}" rx="{4*s:.1f}" fill="{glow}" stroke="#3a2a1c" stroke-width="{1.2*s:.1f}"/>')
            self.add(f'<rect x="{tx-1.2*s:.1f}" y="{y-(hh+58)*s:.1f}" width="{2.4*s:.1f}" height="{26*s:.1f}" fill="#2e2a26"/>')
            self.add(f'<polygon points="{tx+1.2*s:.1f},{y-(hh+58)*s:.1f} {tx+20*s:.1f},{y-(hh+51)*s:.1f} {tx+1.2*s:.1f},{y-(hh+42)*s:.1f}" fill="{flag}"/>')
        # 窗口
        for wx in (-66, -20, 20, 66):
            self.add(f'<rect x="{x+wx*s-4*s:.1f}" y="{y-30*s:.1f}" width="{8*s:.1f}" height="{12*s:.1f}" fill="{glow}" stroke="#3a2a1c" stroke-width="{1.2*s:.1f}"/>')

    def temple(self, x, y, s, stone="#e8e2d2", dark="#b8b09c", roof="#cdb26a", glow="#fff2c4"):
        self.add(f'<ellipse cx="{x:.1f}" cy="{y+8*s:.1f}" rx="{105*s:.1f}" ry="{24*s:.1f}" fill="#000" opacity="0.25"/>')
        for k in range(3):
            self.add(f'<rect x="{x-(96-k*8)*s:.1f}" y="{y+(-4+k*7)*s:.1f}" width="{(192-k*16)*s:.1f}" height="{10*s:.1f}" fill="{stone if k%2==0 else dark}" stroke="#6a6352" stroke-width="{1.4*s:.1f}"/>')
        for i in range(6):
            cx = x - 72 * s + i * 28.8 * s
            self.add(f'<rect x="{cx-7*s:.1f}" y="{y-66*s:.1f}" width="{14*s:.1f}" height="{62*s:.1f}" fill="{stone}" stroke="#6a6352" stroke-width="{1.6*s:.1f}"/>')
            self.add(f'<rect x="{cx-7*s:.1f}" y="{y-66*s:.1f}" width="{5*s:.1f}" height="{62*s:.1f}" fill="{dark}" opacity="0.5"/>')
            self.add(f'<rect x="{cx-9*s:.1f}" y="{y-70*s:.1f}" width="{18*s:.1f}" height="{7*s:.1f}" fill="{dark}"/>')
        self.add(f'<polygon points="{x-88*s:.1f},{y-70*s:.1f} {x:.1f},{y-120*s:.1f} {x+88*s:.1f},{y-70*s:.1f}" fill="{stone}" stroke="#6a6352" stroke-width="{2*s:.1f}"/>')
        self.add(f'<polygon points="{x-88*s:.1f},{y-70*s:.1f} {x:.1f},{y-120*s:.1f} {x-8*s:.1f},{y-70*s:.1f}" fill="#ffffff" opacity="0.25"/>')
        self.add(f'<rect x="{x-70*s:.1f}" y="{y-78*s:.1f}" width="{140*s:.1f}" height="{10*s:.1f}" fill="{roof}" stroke="#6a5a2a" stroke-width="{1.6*s:.1f}"/>')
        self.add(f'<circle cx="{x:.1f}" cy="{y-100*s:.1f}" r="{12*s:.1f}" fill="{glow}" opacity="0.8"/>')
        for i in range(10):
            a = math.pi * (i / 9.0)
            self.add(strip_path([(x - math.cos(a)*130*s, y-96*s + math.sin(a)*20*s), (x - math.cos(a)*170*s, y-96*s + math.sin(a)*34*s)], 2.4, glow, 0.20))

    def ruins(self, x, y, s, stone="#9aa39a", dark="#5e665f", moss="#5a7a4a", glow=None):
        self.add(f'<ellipse cx="{x:.1f}" cy="{y+6*s:.1f}" rx="{90*s:.1f}" ry="{20*s:.1f}" fill="#000" opacity="0.28"/>')
        self.add(f'<rect x="{x-84*s:.1f}" y="{y-8*s:.1f}" width="{168*s:.1f}" height="{16*s:.1f}" rx="{4*s:.1f}" fill="{dark}" stroke="#3a403a" stroke-width="{1.6*s:.1f}"/>')
        for dx, hh in [(-64, 74), (-18, 112), (34, 56), (72, 88)]:
            cw = 15 * s
            yy = y - hh * s
            self.add(f'<rect x="{x+dx*s-cw/2:.1f}" y="{yy:.1f}" width="{cw:.1f}" height="{hh*s:.1f}" fill="{stone}" stroke="#3a403a" stroke-width="{1.6*s:.1f}"/>')
            self.add(f'<rect x="{x+dx*s-cw/2:.1f}" y="{yy:.1f}" width="{cw*0.32:.1f}" height="{hh*s:.1f}" fill="{dark}" opacity="0.55"/>')
            if dx in (-64, 72):
                self.add(f'<path d="M {x+dx*s-cw*0.7:.1f} {yy+4*s:.1f} L {x+dx*s+cw*0.8:.1f} {yy+12*s:.1f} L {x+dx*s+cw*0.5:.1f} {yy:.1f} Z" fill="{dark}"/>')
            self.add(f'<ellipse cx="{x+dx*s:.1f}" cy="{yy+14*s:.1f}" rx="{cw*0.55:.1f}" ry="{5*s:.1f}" fill="{moss}" opacity="0.6"/>')
        # 断拱
        self.add(f'<path d="M {x-42*s:.1f} {y-112*s:.1f} Q {x-8*s:.1f} {y-160*s:.1f} {x+22*s:.1f} {y-122*s:.1f}" fill="none" stroke="{stone}" stroke-width="{15*s:.1f}" stroke-linecap="round"/>')
        self.add(f'<path d="M {x-42*s:.1f} {y-112*s:.1f} Q {x-8*s:.1f} {y-160*s:.1f} {x+22*s:.1f} {y-122*s:.1f}" fill="none" stroke="{dark}" stroke-width="{4*s:.1f}" opacity="0.5"/>')
        if glow:
            self.add(f'<circle cx="{x+10*s:.1f}" cy="{y-96*s:.1f}" r="{18*s:.1f}" fill="{glow}" opacity="0.5"/>')

    def stone_circle(self, x, y, s, stone="#8f9a91", dark="#4c5550", glow="#7bdcb5"):
        self.add(f'<ellipse cx="{x:.1f}" cy="{y+6*s:.1f}" rx="{120*s:.1f}" ry="{28*s:.1f}" fill="#000" opacity="0.25"/>')
        for i in range(9):
            a = 2*math.pi*i/9
            px = x + math.cos(a)*92*s
            py = y + math.sin(a)*30*s - 8*s
            hh = (52 + (i % 3) * 14) * s
            self.add(f'<polygon points="{px-9*s:.1f},{py:.1f} {px-6*s:.1f},{py-hh:.1f} {px+6*s:.1f},{py-hh:.1f} {px+9*s:.1f},{py:.1f}" fill="{stone}" stroke="#2f3934" stroke-width="{1.4*s:.1f}"/>')
            self.add(f'<polygon points="{px-9*s:.1f},{py:.1f} {px-6*s:.1f},{py-hh:.1f} {px-2*s:.1f},{py-hh:.1f} {px-3*s:.1f},{py:.1f}" fill="{dark}" opacity="0.6"/>')
            if i % 2 == 0:
                self.add(f'<circle cx="{px:.1f}" cy="{py-hh*0.6:.1f}" r="{4*s:.1f}" fill="{glow}" opacity="0.85"/>')
        self.add(blob(x, y, 52*s, 16*s, self.r, glow, 0.28, 12, 0.2))

    def volcano(self, x, y, s, dark="#3a2c2c", lava="#e8642c", glow="#ffb36b"):
        self.add(f'<polygon points="{x-120*s:.1f},{y:.1f} {x-22*s:.1f},{y-140*s:.1f} {x+26*s:.1f},{y-146*s:.1f} {x+124*s:.1f},{y:.1f}" fill="{dark}"/>')
        self.add(f'<polygon points="{x-22*s:.1f},{y-140*s:.1f} {x+26*s:.1f},{y-146*s:.1f} {x+70*s:.1f},{y-30*s:.1f} {x-6*s:.1f},{y-70*s:.1f}" fill="#5b4038" opacity="0.7"/>')
        self.add(f'<ellipse cx="{x+2*s:.1f}" cy="{y-142*s:.1f}" rx="{30*s:.1f}" ry="{10*s:.1f}" fill="{lava}"/>')
        for dx in (-18, 4, 26, -40):
            pts = [(x+dx*s, y-138*s), (x+(dx*1.5+12)*s, y-88*s), (x+(dx*2+30)*s, y-34*s), (x+(dx*2.5+40)*s, y+2*s)]
            self.add(strip_path(pts, 7*s, lava, 0.9))
            self.add(strip_path(pts, 2*s, glow, 0.8))
        self.add(f'<ellipse cx="{x:.1f}" cy="{y-180*s:.1f}" rx="{60*s:.1f}" ry="{30*s:.1f}" fill="{glow}" opacity="0.3"/>')

    def lodge(self, x, y, s, wall="#8b6a45", roof="#3f6b4a", glow="#ffd98a"):
        self.add(f'<ellipse cx="{x:.1f}" cy="{y+8*s:.1f}" rx="{70*s:.1f}" ry="{16*s:.1f}" fill="#000" opacity="0.28"/>')
        self.add(f'<rect x="{x-46*s:.1f}" y="{y-40*s:.1f}" width="{92*s:.1f}" height="{48*s:.1f}" fill="{wall}" stroke="#3a2b1c" stroke-width="{2*s:.1f}"/>')
        for k in range(4):
            self.add(f'<rect x="{x-46*s:.1f}" y="{y+(-36+k*11)*s:.1f}" width="{92*s:.1f}" height="{3*s:.1f}" fill="#3a2b1c" opacity="0.35"/>')
        self.add(f'<polygon points="{x-56*s:.1f},{y-40*s:.1f} {x-20*s:.1f},{y-76*s:.1f} {x+20*s:.1f},{y-76*s:.1f} {x+56*s:.1f},{y-40*s:.1f}" fill="{roof}" stroke="#233325" stroke-width="{2*s:.1f}"/>')
        self.add(f'<rect x="{x-8*s:.1f}" y="{y-22*s:.1f}" width="{16*s:.1f}" height="{30*s:.1f}" fill="#3a2a1c"/>')
        self.add(f'<rect x="{x-34*s:.1f}" y="{y-28*s:.1f}" width="{12*s:.1f}" height="{14*s:.1f}" fill="{glow}" stroke="#3a2a1c" stroke-width="{1.4*s:.1f}"/>')
        self.add(f'<rect x="{x+22*s:.1f}" y="{y-28*s:.1f}" width="{12*s:.1f}" height="{14*s:.1f}" fill="{glow}" stroke="#3a2a1c" stroke-width="{1.4*s:.1f}"/>')
        self.add(f'<rect x="{x+34*s:.1f}" y="{y-86*s:.1f}" width="{10*s:.1f}" height="{26*s:.1f}" fill="#6d6a62" stroke="#3a3a36" stroke-width="{1.4*s:.1f}"/>')
        self.smoke(x + 39 * s, y - 92 * s, s * 0.55)

    def ship(self, x, y, s, hull="#5a3a22", sail="#e8ddc4"):
        self.add(f'<path d="M {x-40*s:.1f} {y:.1f} Q {x:.1f} {y+18*s:.1f} {x+46*s:.1f} {y-4*s:.1f} L {x+34*s:.1f} {y+12*s:.1f} Q {x:.1f} {y+26*s:.1f} {x-30*s:.1f} {y+10*s:.1f} Z" fill="{hull}"/>')
        self.add(f'<rect x="{x-2*s:.1f}" y="{y-58*s:.1f}" width="{4*s:.1f}" height="{62*s:.1f}" fill="#2e2418"/>')
        self.add(f'<polygon points="{x+2*s:.1f},{y-56*s:.1f} {x+2*s:.1f},{y-16*s:.1f} {x+38*s:.1f},{y-22*s:.1f}" fill="{sail}" opacity="0.9"/>')
        self.add(f'<polygon points="{x-2*s:.1f},{y-48*s:.1f} {x-2*s:.1f},{y-14*s:.1f} {x-30*s:.1f},{y-20*s:.1f}" fill="{sail}" opacity="0.8"/>')

    def compass(self, x, y, r, col="#c9a45c", dark="#5a4526"):
        self.add(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#1e2a33" opacity="0.55" stroke="{col}" stroke-width="2.5"/>')
        self.add(f'<circle cx="{x}" cy="{y}" r="{r*0.78:.1f}" fill="none" stroke="{col}" stroke-width="1.2" opacity="0.8"/>')
        for i in range(8):
            a = i * math.pi / 4
            rr = r * (0.92 if i % 2 == 0 else 0.55)
            a2 = a + math.pi / 2
            p1 = (x + math.cos(a) * rr, y + math.sin(a) * rr)
            p2 = (x + math.cos(a2) * r * 0.13, y + math.sin(a2) * r * 0.13)
            p3 = (x - math.cos(a2) * r * 0.13, y - math.sin(a2) * r * 0.13)
            self.add(f'<polygon points="{p1[0]:.1f},{p1[1]:.1f} {p2[0]:.1f},{p2[1]:.1f} {p3[0]:.1f},{p3[1]:.1f}" fill="{col if i%2==0 else dark}"/>')
        self.add(f'<circle cx="{x}" cy="{y}" r="{r*0.1:.1f}" fill="{col}"/>')

    def frame(self, col="#c9a45c", dark="#3a2f1e", inset=8):
        w, h = self.w, self.h
        self.add(f'<rect x="{inset}" y="{inset}" width="{w-2*inset}" height="{h-2*inset}" fill="none" stroke="{dark}" stroke-width="9" opacity="0.7"/>')
        self.add(f'<rect x="{inset+2}" y="{inset+2}" width="{w-2*inset-4}" height="{h-2*inset-4}" fill="none" stroke="{col}" stroke-width="2.2" opacity="0.85"/>')
        for cx, cy in ((inset+14, inset+14), (w-inset-14, inset+14), (inset+14, h-inset-14), (w-inset-14, h-inset-14)):
            self.add(f'<circle cx="{cx}" cy="{cy}" r="7" fill="{col}" stroke="{dark}" stroke-width="1.6"/>')
            self.add(f'<circle cx="{cx}" cy="{cy}" r="2.6" fill="{dark}"/>')
        # 角落纹饰
        for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
            ox = inset + 30 if sx == 1 else w - inset - 30
            oy = inset + 30 if sy == 1 else h - inset - 30
            d = f"M {ox} {oy + sy*26} Q {ox} {oy} {ox + sx*26} {oy}"
            self.add(f'<path d="{d}" fill="none" stroke="{col}" stroke-width="2" opacity="0.8"/>')

    def vignette(self, col="#0a1512", op=0.42):
        g1 = self.lin([(0, col), (1, col + "00")], 0, 0, 0, 1)
        g2 = self.lin([(0, col + "00"), (1, col)], 0, 0, 0, 1)
        self.rect(0, 0, self.w, 110, g1, op)
        self.rect(0, self.h - 120, self.w, 120, g2, op)

    def to_svg(self):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" viewBox="0 0 {self.w} {self.h}">'
                f'<defs>{"".join(self.defs)}</defs>{"".join(self.parts)}</svg>')

    def save(self, name):
        (OUT / name).write_text(self.to_svg(), encoding="utf-8")
        print("wrote", name, len(self.to_svg()))


def scatter_rocks(m, x0, y0, x1, y1, n, pal=("#7d8288", "#4a4f56", "#aeb4bb"), smin=0.5, smax=1.2):
    pts = sorted([(m.r.uniform(y0, y1), m.r.uniform(x0, x1)) for _ in range(n)])
    for y, x in pts:
        m.rock(x, y, m.r.uniform(smin, smax), pal[0], pal[1], pal[2])


def scatter_grass_tufts(m, x0, y0, x1, y1, n, col="#bfe08a", op=0.5):
    for i in range(n):
        x = m.r.uniform(x0, x1); y = m.r.uniform(y0, y1)
        for k in range(3):
            m.add(strip_path([(x + (k-1)*3, y), (x + (k-1)*5, y - m.r.uniform(5, 10))], 1.4, col, op))


# ============ 世界总图 (1080x430) ============
def make_world():
    m = Map(1080, 430, 101)
    # 海洋羊皮纸底
    g = m.lin([(0, "#0e2c3c"), (0.5, "#1d4a5c"), (1, "#123240")])
    m.rect(0, 0, 1080, 430, g)
    for i in range(70):
        x = m.r.uniform(0, 1080); y = m.r.uniform(0, 430)
        ww = m.r.uniform(18, 70)
        m.add(strip_path([(x - ww, y), (x - ww*0.3, y - 4), (x + ww*0.3, y + 3), (x + ww, y - 1)], 1.6, "#7fb7c9", m.r.uniform(0.12, 0.32)))
    m.stars(40, 20, 1040, 410, 30, "#cfe8ee")
    # 大陆板块
    land = [(70, 210), (110, 120), (200, 60), (330, 70), (430, 40), (560, 80), (690, 60), (820, 90), (980, 120), (1030, 210), (980, 300), (900, 370), (760, 390), (620, 350), (480, 395), (340, 380), (200, 340), (110, 300)]
    m.add(f'<path d="{smooth_path(land, True)}" fill="#8a6a3e" opacity="0.9" transform="translate(6,8)"/>')
    m.add(f'<path d="{smooth_path(land, True)}" fill="#d6b878" stroke="#6a4f2a" stroke-width="5"/>')
    m.add(f'<path d="{smooth_path([(120, 210), (160, 140), (240, 90), (350, 95), (450, 70), (560, 105), (690, 90), (800, 115), (950, 145), (990, 210), (940, 285), (860, 345), (740, 360), (620, 320), (480, 360), (350, 350), (220, 315), (140, 280)], True)}" fill="#e3c98c" opacity="0.55"/>')
    # 地形斑块/草原/森林/荒漠/沼泽
    m.add(blob(190, 250, 120, 80, m.r, "#7f9a4e", 0.85, 14, 0.2))
    m.add(blob(180, 120, 110, 52, m.r, "#3f6f45", 0.9, 14, 0.2))
    m.add(blob(470, 330, 120, 56, m.r, "#9fae55", 0.7, 14, 0.2))
    m.add(blob(830, 110, 120, 52, m.r, "#5b3f76", 0.55, 14, 0.2))
    m.add(blob(520, 210, 130, 80, m.r, "#c9b276", 0.75, 14, 0.2))
    m.add(blob(820, 300, 120, 68, m.r, "#7a4d33", 0.75, 14, 0.2))
    # 山脉
    m.ridge_row(140, "#a3946f", "#6c6048", 8, 40, 80, "#efe9dc", 60, 480)
    m.ridge_row(120, "#70738a", "#4a4d65", 6, 46, 92, "#d9d9ea", 780, 1040)
    m.ridge_row(360, "#a3946f", "#6c6048", 7, 50, 86, "#efe9dc", 650, 1040)
    m.ridge_row(360, "#8f8c70", "#5f5c48", 6, 40, 70, "#e8e4d2", 380, 620)
    # 森林
    m.forest(120, 80, 300, 190, 40, "#2f6b3a", "#4f9a54", "#1c4028", "#4a3a22", ("round", "pine"), 0.45, 0.8)
    m.forest(760, 80, 990, 190, 26, "#3a446b", "#59679c", "#232a4d", "#2a2a3a", ("pine",), 0.45, 0.8)
    m.forest(420, 250, 640, 340, 24, "#5f7c3a", "#8aa654", "#3a5227", "#54432a", ("round",), 0.45, 0.8)
    # 河流
    m.river([(470, 90), (500, 160), (470, 240), (520, 300), (560, 360), (590, 420)], 20, "#2f6f8a", "#5faec4", "#c6ecf2")
    m.river([(860, 130), (820, 200), (840, 270), (800, 330), (760, 400)], 16, "#2f6f8a", "#5faec4", "#c6ecf2")
    m.river([(260, 170), (320, 210), (360, 280), (430, 320), (470, 360)], 14, "#2f6f8a", "#5faec4", "#c6ecf2")
    # 湖泊
    m.lake(420, 200, 46, 24)
    # 道路
    m.add(strip_path([(190, 220), (320, 150), (470, 200), (640, 210), (830, 180), (930, 230)], 7, "#6b4f2c", 0.7, dash="10 8"))
    m.add(strip_path([(520, 210), (520, 300), (700, 350), (860, 330)], 7, "#6b4f2c", 0.7, dash="10 8"))
    # 区域地标
    m.castle(200, 320, 0.42, wall="#d6cfbc", dark="#8b8370", roof="#355a7a", flag="#c94b4b", glow="#ffd98a")
    m.tree(150, 250, 1.6, "#2f6b3a", "#4f9a54", "#1c4028", "#4a3a22")
    m.tree(260, 280, 1.2, "#2f6b3a", "#4f9a54", "#1c4028", "#4a3a22")
    m.tower(850, 210, 0.34, wall="#7a6aa0", wall_d="#4a3f68", roof="#3f2b66", glow="#f0d27a", flag="#8a6ae0", top_glow="#b18bff")
    m.temple(520, 300, 0.4, stone="#efe7d2", dark="#b8ad90", roof="#cdb26a")
    m.volcano(880, 380, 0.38, dark="#4a3630")
    m.ruins(720, 300, 0.34)
    scatter_rocks(m, 120, 120, 960, 370, 26)
    # 云与海怪
    for cx, cy, s in ((330, 50, 1.1), (600, 30, 1.4), (980, 60, 1.0), (120, 400, 0.9), (1000, 380, 1.0)):
        m.cloud(cx, cy, s, "#e9e2d2", 0.20)
    m.compass(600, 358, 34)
    for sx, sy in ((80, 90), (990, 90), (100, 380), (960, 60)):
        m.ship(sx, sy, 0.5)
    m.frame("#c9a45c", "#3a2f1e", 6)
    m.save("world_map.svg")
    # 世界地图组件显示尺寸放大（保留 1080x430 逻辑坐标系，由 viewBox 拉伸）
    wp = OUT / "world_map.svg"
    ws = wp.read_text(encoding="utf-8")
    ws = ws.replace('width="1080" height="430" viewBox="0 0 1080 430"', 'width="1160" height="520" viewBox="0 0 1080 430" preserveAspectRatio="none"', 1)
    wp.write_text(ws, encoding="utf-8")


# ============ 区域地图 (1200x760) ============
def base_region(seed, c1, c2, c3, contour_col):
    m = Map(1200, 760, seed)
    m.base_terrain(c1, c2, c3)
    m.contours(contour_col, 12, 0.12, 0.9, 0.16)
    return m


def make_region_infantry():
    m = base_region(201, "#5c8f45", "#3f6e3a", "#2b5230", "#c8e29a")
    m.add(blob(950, 200, 180, 96, m.r, "#6f9c4a", 0.75))
    m.add(blob(300, 520, 200, 110, m.r, "#3a6634", 0.7))
    # 山丘与远山
    m.ridge_row(170, "#7fa35e", "#54703c", 6, 46, 84, None, 0, 1200, 20)
    m.ridge_row(120, "#94b377", "#637d4a", 5, 40, 66, None, 120, 1050, 14)
    # 河流与湖
    m.river([(0, 330), (170, 350), (330, 320), (470, 360), (600, 340), (700, 380)], 26)
    m.lake(930, 300, 70, 34)
    # 道路
    m.add(strip_path([(180, 700), (280, 560), (330, 440), (520, 380), (640, 470), (820, 480), (940, 560), (1040, 660)], 30, "#3a2c1c", 0.55))
    m.add(strip_path([(180, 700), (280, 560), (330, 440), (520, 380), (640, 470), (820, 480), (940, 560), (1040, 660)], 22, "#c9a66b"))
    m.add(strip_path([(180, 700), (280, 560), (330, 440), (520, 380), (640, 470), (820, 480), (940, 560), (1040, 660)], 3, "#ead2a2", 0.6, dash="14 16"))
    # 地标：城堡、村庄、农田
    m.castle(300, 420, 0.62, wall="#d8cfbc", dark="#8f8774", roof="#33506f", flag="#c94b4b")
    m.house(760, 250, 0.9); m.house(860, 280, 1.1, wall="#c2a87f", roof="#7a4632"); m.house(960, 240, 0.85, wall="#d2bb90", roof="#8f5a3a")
    m.lodge(200, 280, 0.7, roof="#5b6a3a")
    # 农田
    for i in range(5):
        x = 620 + (i % 3) * 74; y = 590 + (i // 3) * 54
        m.add(f'<polygon points="{x},{y} {x+66},{y-14} {x+88},{y+24} {x+20},{y+40}" fill="#c9b35a" opacity="0.75" stroke="#8a7638" stroke-width="1.6"/>')
        for k in range(4):
            m.add(strip_path([(x + 8 + k*13, y + 6 + k*2), (x + 60 + k*6, y - 4 + k*2)], 1.6, "#8a7638", 0.5))
    # 训练场与栅栏
    for i in range(6):
        m.add(f'<rect x="{400+i*18}" y="{560}" width="5" height="22" fill="#5a4329"/>')
    m.add(f'<rect x="400" y="566" width="100" height="4" fill="#6b5130"/>')
    # 森林（避开中央路径）
    m.forest(20, 470, 180, 700, 26, "#2f6b3a", "#4f9a54", "#1c4028", "#4a3a22")
    m.forest(1000, 420, 1190, 720, 24, "#2f6b3a", "#4f9a54", "#1c4028", "#4a3a22", ("round", "pine"))
    m.forest(820, 60, 1180, 170, 22, "#2f6b3a", "#4f9a54", "#1c4028", "#4a3a22")
    m.forest(40, 100, 380, 220, 24, "#2f6b3a", "#4f9a54", "#1c4028", "#4a3a22")
    scatter_rocks(m, 350, 220, 1000, 520, 20)
    scatter_grass_tufts(m, 200, 250, 1000, 600, 80)
    for cx, cy, s in ((260, 190, 1.2), (760, 150, 1.4), (1050, 350, 1.0)):
        m.cloud(cx, cy, s, "#f2f4e4", 0.18)
    m.vignette("#06120d", 0.34)
    m.save("region_infantry.svg")


def make_region_archer():
    m = base_region(202, "#2f5f45", "#24472f", "#17302a", "#9fd3a8")
    m.ridge_row(150, "#3f7a55", "#274a35", 7, 50, 90, None, 0, 1200, 18)
    m.river([(120, 760), (220, 620), (380, 560), (520, 610), (700, 560), (860, 620), (1050, 580)], 30)
    m.lake(900, 330, 80, 40)
    # 道路（林间小径）
    m.add(strip_path([(200, 720), (300, 600), (420, 480), (600, 420), (760, 500), (920, 440), (1040, 360)], 22, "#1a2418", 0.5))
    m.add(strip_path([(200, 720), (300, 600), (420, 480), (600, 420), (760, 500), (920, 440), (1040, 360)], 15, "#b08a58"))
    m.add(strip_path([(200, 720), (300, 600), (420, 480), (600, 420), (760, 500), (920, 440), (1040, 360)], 2.4, "#d6b27c", 0.55, dash="12 14"))
    # 树屋/营地
    m.add(f'<rect x="330" y="330" width="16" height="120" fill="#3f2a18"/>')
    m.add(f'<ellipse cx="338" cy="300" rx="86" ry="42" fill="#4a3520" stroke="#2a1d10" stroke-width="3"/>')
    m.add(f'<ellipse cx="338" cy="292" rx="86" ry="42" fill="#5c4328"/>')
    m.lodge(338, 292, 0.55, wall="#8b6a45", roof="#3f6b4a")
    m.add(f'<rect x="420" y="336" width="12" height="90" fill="#3f2a18"/>')
    m.add(f'<ellipse cx="426" cy="326" rx="52" ry="26" fill="#5c4328" stroke="#2a1d10" stroke-width="2.4"/>')
    # 靶场
    for i in range(3):
        x = 640 + i * 110; y = 250
        m.add(f'<rect x="{x}" y="{y}" width="6" height="60" fill="#3f2a18"/>')
        for rr, c in ((20, "#e0d3b2"), (14, "#b23a2e"), (8, "#e0d3b2"), (3, "#2a1d10")):
            m.add(f'<circle cx="{x+3}" cy="{y-8}" r="{rr}" fill="{c}" opacity="{0.9 if rr<20 else 1}"/>')
        m.add(strip_path([(x-46, y-30), (x-4, y-10)], 1.4, "#d8d0b8", 0.5))
    # 巨大树与森林
    for tx, ty, ts in ((880, 520, 2.6), (160, 420, 2.4), (1080, 620, 2.2), (700, 660, 2.0)):
        m.tree(tx, ty, ts, "#2f6b3a", "#4f9a54", "#1c4028", "#4a3a22")
    m.forest(20, 180, 280, 720, 34, "#265c3b", "#3f8a4c", "#153323", "#3a2e1c", ("round", "pine"), 0.7, 1.2)
    m.forest(900, 120, 1190, 700, 30, "#265c3b", "#3f8a4c", "#153323", "#3a2e1c", ("round", "pine"), 0.7, 1.2)
    m.forest(430, 560, 760, 720, 18, "#265c3b", "#3f8a4c", "#153323", "#3a2e1c")
    scatter_rocks(m, 300, 260, 1000, 600, 18, ("#6f7a72", "#3f4a44", "#9fb0a4"), 0.5, 1.0)
    scatter_grass_tufts(m, 160, 240, 1100, 680, 90, "#a8d98a", 0.4)
    for i in range(12):
        x, y = m.r.uniform(100, 1100), m.r.uniform(160, 680)
        m.add(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{m.r.uniform(2,4):.1f}" fill="#d8ffb0" opacity="0.5"/>')
    for cx, cy, s in ((400, 120, 1.5), (800, 130, 1.2), (90, 320, 0.8)):
        m.cloud(cx, cy, s, "#d9efe0", 0.20)
    m.vignette("#04100c", 0.40)
    m.save("region_archer.svg")


def make_region_cleric():
    m = base_region(203, "#8aa47a", "#c9c6a0", "#e0d3a4", "#fff3cf")
    m.lake(1140, 480, 130, 70, "#2f6f8e", "#7fc3d6", "#e3f6f8")
    m.add(blob(250, 560, 190, 70, m.r, "#7fa86a", 0.65))
    m.add(blob(900, 160, 160, 50, m.r, "#f0e7c4", 0.5))
    m.ridge_row(120, "#b9b08a", "#8d8464", 5, 40, 70, None, 0, 1200, 12)
    # 圣殿大道
    m.add(strip_path([(600, 740), (600, 600), (600, 470), (600, 360)], 60, "#b8ad90", 0.7))
    m.add(strip_path([(600, 740), (600, 600), (600, 470), (600, 360)], 44, "#e8dfc7"))
    for i in range(8):
        y = 720 - i * 44
        m.add(strip_path([(580, y), (620, y)], 2, "#b8ad90", 0.5))
    # 主神庙
    m.temple(600, 350, 0.85, stone="#f0e8d4", dark="#c1b696", roof="#cdb26a", glow="#fff3c4")
    # 侧殿/喷泉/花园
    for x, y, s in ((270, 470, 0.55), (930, 450, 0.55)):
        m.temple(x, y, s, stone="#ece4cf", dark="#bdb394", roof="#c9b06a")
    m.lake(280, 330, 42, 22, "#4d8fa8", "#9fd6e2", "#e7f8fa")
    m.lake(920, 300, 42, 22, "#4d8fa8", "#9fd6e2", "#e7f8fa")
    for tx, ty in ((160, 400), (1040, 380), (140, 240), (1060, 240), (760, 200), (420, 190)):
        m.tree(tx, ty, 1.5, "#4f7a3c", "#6fa04e", "#2f4d27", "#5a4228")
    # 石柱灯
    for x, y in ((500, 330), (700, 330), (500, 470), (700, 470)):
        m.add(f'<rect x="{x-5}" y="{y-54}" width="10" height="54" fill="#d8cfb8" stroke="#8d8464" stroke-width="2"/>')
        m.add(f'<circle cx="{x}" cy="{y-64}" r="12" fill="#ffeaa0" opacity="0.9"/>')
        m.add(f'<circle cx="{x}" cy="{y-64}" r="26" fill="#ffeaa0" opacity="0.25"/>')
    # 花草
    for i in range(120):
        x, y = m.r.uniform(80, 1120), m.r.uniform(160, 700)
        c = m.r.choice(["#f0d27a", "#e8a0a8", "#fff3c4", "#c7a6e0"])
        m.add(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{m.r.uniform(1.6,3.0):.1f}" fill="{c}" opacity="0.7"/>')
    scatter_grass_tufts(m, 100, 220, 1100, 680, 70, "#d6e8a8", 0.4)
    for cx, cy, s in ((300, 110, 1.6), (850, 110, 1.5), (1080, 640, 1.0)):
        m.cloud(cx, cy, s, "#fffbe8", 0.30)
    # 光柱
    for i in range(6):
        x = 520 + i * 32
        m.add(strip_path([(x, 300), (x - 30 + i * 12, 0)], 6, "#fff6cc", 0.12))
    m.vignette("#2a2718", 0.24)
    m.save("region_cleric.svg")


def make_region_warlock():
    m = base_region(204, "#2a2148", "#33295c", "#1a1938", "#c9b8ff")
    m.stars(40, 20, 1160, 300, 90, "#efe6ff")
    m.add(blob(240, 220, 200, 90, m.r, "#45387a", 0.6))
    m.add(blob(950, 600, 220, 90, m.r, "#3a2c66", 0.6))
    m.ridge_row(150, "#4d4278", "#2b254a", 7, 60, 110, "#9b8ed0", 0, 1200, 16)
    # 符文阵
    m.add(f'<ellipse cx="600" cy="380" rx="250" ry="86" fill="none" stroke="#b388ff" stroke-width="3" opacity="0.55"/>')
    m.add(f'<ellipse cx="600" cy="380" rx="190" ry="64" fill="none" stroke="#7fd7ff" stroke-width="2" opacity="0.5" stroke-dasharray="10 12"/>')
    for i in range(12):
        a = 2*math.pi*i/12
        x = 600 + math.cos(a)*250; y = 380 + math.sin(a)*86
        m.add(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="7" fill="#c9b8ff" opacity="0.8"/>')
    # 高塔群
    m.tower(600, 360, 0.95, wall="#6f6696", wall_d="#3f3766", roof="#2f2458", glow="#9be4ff", flag="#8a6ae0", top_glow="#b18bff")
    m.tower(300, 430, 0.62, wall="#6f6696", wall_d="#3f3766", roof="#2f2458", glow="#9be4ff", flag="#6ad0e0", top_glow="#b18bff")
    m.tower(920, 420, 0.68, wall="#6f6696", wall_d="#3f3766", roof="#2f2458", glow="#9be4ff", flag="#c06ae0", top_glow="#b18bff")
    # 浮空水晶
    for cx, cy, s in ((420, 220, 1.0), (800, 200, 0.8), (720, 540, 0.7)):
        m.add(f'<polygon points="{cx},{cy-46*s:.1f} {cx+18*s:.1f},{cy-10*s:.1f} {cx+10*s:.1f},{cy+22*s:.1f} {cx-8*s:.1f},{cy+26*s:.1f} {cx-20*s:.1f},{cy-8*s:.1f}" fill="#b18bff" opacity="0.9"/>')
        m.add(f'<polygon points="{cx},{cy-46*s:.1f} {cx+18*s:.1f},{cy-10*s:.1f} {cx+2*s:.1f},{cy-4*s:.1f}" fill="#e8d6ff" opacity="0.8"/>')
        m.add(f'<ellipse cx="{cx}" cy="{cy+58*s:.1f}" rx="{26*s:.1f}" ry="{7*s:.1f}" fill="#7a5cff" opacity="0.25"/>')
    # 悬浮石
    for i in range(8):
        x, y = m.r.uniform(120, 1080), m.r.uniform(160, 640)
        m.rock(x, y, m.r.uniform(0.4, 0.9), "#6f6696", "#2c2548", "#b8a8e8")
    # 紫色森林
    m.forest(20, 160, 200, 720, 22, "#3a446b", "#59679c", "#232a4d", "#2a2a3a", ("pine",), 0.6, 1.1)
    m.forest(1000, 150, 1190, 720, 20, "#3a446b", "#59679c", "#232a4d", "#2a2a3a", ("pine",), 0.6, 1.1)
    scatter_grass_tufts(m, 100, 260, 1100, 680, 60, "#a78cff", 0.35)
    m.embers(60, 120, 1140, 700, 60, "#c9a8ff")
    for cx, cy, s in ((280, 140, 1.5), (880, 130, 1.4), (120, 560, 1.0)):
        m.cloud(cx, cy, s, "#7a6bb8", 0.25)
    m.vignette("#080614", 0.45)
    m.save("region_warlock.svg")


def make_region_curse():
    m = base_region(205, "#33221e", "#3d2a22", "#1e1512", "#d98a5a")
    m.ridge_row(140, "#4a3128", "#2c1c16", 7, 60, 100, None, 0, 1200, 18)
    # 熔岩河
    m.add(strip_path([(0, 300), (220, 330), (420, 300), (600, 360), (820, 320), (1020, 380), (1200, 340)], 42, "#1a0d08", 0.7))
    m.add(strip_path([(0, 300), (220, 330), (420, 300), (600, 360), (820, 320), (1020, 380), (1200, 340)], 28, "#d9551f", 0.9))
    m.add(strip_path([(0, 300), (220, 330), (420, 300), (600, 360), (820, 320), (1020, 380), (1200, 340)], 6, "#ffc078", 0.8, dash="16 12"))
    m.add(strip_path([(600, 360), (640, 500), (560, 620), (620, 760)], 30, "#1a0d08", 0.6))
    m.add(strip_path([(600, 360), (640, 500), (560, 620), (620, 760)], 18, "#d9551f", 0.9))
    # 荒原路面
    m.add(strip_path([(160, 720), (300, 600), (420, 500), (600, 430), (780, 500), (930, 560), (1060, 640)], 26, "#1a120e", 0.5))
    m.add(strip_path([(160, 720), (300, 600), (420, 500), (600, 430), (780, 500), (930, 560), (1060, 640)], 18, "#8a6b52"))
    # 黑色堡垒与枯树
    m.castle(300, 430, 0.62, wall="#5a4a48", dark="#2e2422", roof="#1e1a2a", flag="#d9551f", glow="#ff9a5a")
    m.tower(930, 400, 0.72, wall="#5a4a48", wall_d="#2e2422", roof="#2a2030", glow="#ff9a5a", flag="#d9551f", top_glow="#ff7a3a")
    # 枯树
    for tx, ty, ts in ((150, 480, 1.4), (760, 660, 1.5), (1020, 600, 1.3), (520, 220, 1.2)):
        m.add(f'<rect x="{tx-4*ts:.1f}" y="{ty-40*ts:.1f}" width="{8*ts:.1f}" height="{46*ts:.1f}" fill="#2a1c14"/>')
        for k in range(4):
            a = -math.pi/2 + (k-1.5)*0.6
            ex = tx + math.cos(a)*40*ts; ey = ty-40*ts + math.sin(a)*40*ts
            m.add(strip_path([(tx, ty-36*ts), (tx + math.cos(a)*20*ts, ty-40*ts + math.sin(a)*20*ts), (ex, ey)], 4*ts, "#2a1c14"))
    # 熔岩池与火山
    m.volcano(1080, 660, 0.5)
    m.lake(760, 260, 60, 28, "#7a3a18", "#f08a3a", "#ffd08a")
    m.embers(40, 100, 1160, 720, 90, "#ffb46b")
    scatter_rocks(m, 80, 160, 1120, 680, 30, ("#6a5a55", "#2e2422", "#b89a86"), 0.5, 1.1)
    for cx, cy, s in ((260, 120, 1.3), (760, 140, 1.5), (500, 640, 1.0)):
        m.cloud(cx, cy, s, "#6a5a55", 0.28)
    m.vignette("#0d0705", 0.48)
    m.save("region_curse.svg")


# ============ 章节地图 (1200x760) ============
def make_chapter(scope, palette, landmarks, water=None, extras=None, seed=300):
    """palette: (top, mid, bottom, contour_col, ridge, dark, snow, leaf, leaf2, dark_leaf, trunk)
       landmarks: list of callables(m)
       water: list of callables(m)
       extras: list of callables(m)
    """
    m = base_region(seed, palette["c1"], palette["c2"], palette["c3"], palette["contour"])
    if palette.get("stars"):
        m.stars(30, 10, 1170, 300, palette["stars"], palette.get("star_col", "#efe6ff"))
    m.ridge_row(150, palette["ridge"], palette["dark"], 7, 46, 88, palette.get("snow"), 0, 1200, 16)
    m.ridge_row(110, palette["ridge"], palette["dark"], 5, 38, 62, palette.get("snow"), 90, 1100, 10)
    if water:
        for fn in water:
            fn(m)
    # 主路（由下向上蜿蜒）
    road = [(180, 730), (300, 620), (360, 520), (520, 470), (650, 540), (800, 500), (900, 420), (1040, 330)]
    m.add(strip_path(road, 32, "#1c1812", 0.5))
    m.add(strip_path(road, 24, "#c2a06a" if not palette.get("dark_road") else "#8a6c4e"))
    m.add(strip_path(road, 3, "#ecd4a8", 0.55, dash="14 16"))
    for fn in landmarks:
        fn(m)
    if extras:
        for fn in extras:
            fn(m)
    m.forest(palette.get("fx0", 20), 430, palette.get("fx1", 190), 720, palette.get("fn", 22), palette["leaf2"], palette["leaf"], palette["dark_leaf"], palette["trunk"], ("round", "pine"), 0.65, 1.15)
    m.forest(palette.get("fx2", 1010), 420, 1190, 720, palette.get("fn2", 22), palette["leaf2"], palette["leaf"], palette["dark_leaf"], palette["trunk"], ("round", "pine"), 0.65, 1.15)
    m.forest(60, 180, 300, 260, 14, palette["leaf2"], palette["leaf"], palette["dark_leaf"], palette["trunk"], ("round", "pine"), 0.6, 1.0)
    m.forest(880, 180, 1140, 260, 14, palette["leaf2"], palette["leaf"], palette["dark_leaf"], palette["trunk"], ("round", "pine"), 0.6, 1.0)
    scatter_rocks(m, 250, 210, 960, 660, 18, (palette["rock"], palette["rock_dark"], palette["rock_light"]), 0.45, 1.0)
    scatter_grass_tufts(m, 150, 200, 1080, 690, palette.get("tufts", 70), palette.get("tuft_col", "#d6e8a8"), 0.35)
    for cx, cy, s in palette.get("clouds", ((260, 110, 1.4), (780, 120, 1.2))):
        m.cloud(cx, cy, s, palette.get("cloud_col", "#ffffff"), palette.get("cloud_op", 0.2))
    if palette.get("embers"):
        m.embers(40, 80, 1160, 700, 70, "#ffb46b")
    m.vignette(palette.get("vig", "#06120d"), palette.get("vig_op", 0.32))
    m.frame(palette.get("frame", "#c9a45c"), "#2a2118", 6)
    m.save(f"chapter_{scope}.svg")


def std_palette(c1, c2, c3, ridge, dark, leaf, leaf2, dark_leaf, snow=None, stars=0, **kw):
    p = dict(c1=c1, c2=c2, c3=c3, contour="#ffffff", ridge=ridge, dark=dark, snow=snow,
             leaf=leaf, leaf2=leaf2, dark_leaf=dark_leaf, trunk="#4a3a22",
             rock="#7d8288", rock_dark="#4a4f56", rock_light="#aeb4bb",
             stars=stars, star_col="#efe6ff")
    p.update(kw)
    return p


def make_chapters():
    # 1 名词与冠词：海港集市
    def c1(m):
        m.river([(0, 310), (180, 340), (330, 300), (470, 350), (640, 330), (800, 370), (1000, 320), (1200, 360)], 34)
        m.lake(540, 610, 150, 52, "#2f6f8e", "#6fb7cf", "#d3f1f5")
        m.ship(430, 610, 0.8); m.ship(660, 620, 0.7)
        # 码头
        m.add(f'<rect x="360" y="560" width="360" height="14" fill="#6b4f30"/>')
        for i in range(9):
            m.add(f'<rect x="{370+i*42}" y="574" width="8" height="34" fill="#3f2f1c"/>')
        # 仓库与房屋
        m.lodge(520, 480, 0.9, wall="#a88254", roof="#7a3f2f"); m.house(640, 470, 1.0, wall="#d8c19a", roof="#8f4a35")
        m.house(780, 440, 0.85, wall="#cfb388", roof="#3f5f4a"); m.house(300, 440, 0.9, wall="#d8c19a", roof="#7a4632")
        m.tower(900, 470, 0.6, wall="#b9b0a0", wall_d="#7d7566", roof="#5a3a3a", glow="#ffd98a", flag="#c94b4b")
        # 货物箱
        for x, y in ((520, 560), (560, 555), (700, 585), (740, 580)):
            m.add(f'<rect x="{x}" y="{y}" width="22" height="18" fill="#8a6a3a" stroke="#3a2a1c" stroke-width="1.6"/>')
            m.add(f'<path d="M {x} {y} L {x+22} {y+18} M {x+22} {y} L {x} {y+18}" stroke="#3a2a1c" stroke-width="1.2"/>')
        # 船锚装饰与海鸥
        for i in range(6):
            x, y = m.r.uniform(100, 1100), m.r.uniform(160, 260)
            m.add(f'<path d="M {x-10:.1f} {y:.1f} Q {x-3:.1f} {y-6:.1f} {x:.1f} {y:.1f} Q {x+3:.1f} {y-6:.1f} {x+10:.1f} {y:.1f}" fill="none" stroke="#f0ead8" stroke-width="2" opacity="0.7"/>')
    make_chapter("noun_article", std_palette("#4f8a8f", "#3f7068", "#2f5544", "#7fae7a", "#3f6a52", "#5f9a5a", "#8fc470", "#2a4a34",
                 tuft_col="#d9f0c0", clouds=((230, 100, 1.5), (820, 110, 1.3), (1080, 260, 0.9))), [c1], seed=301)

    # 2 代词与数词：双子神祠与石桥
    def c2(m):
        m.river([(600, 0), (590, 180), (620, 340), (590, 480), (630, 620), (600, 760)], 46)
        m.add(f'<rect x="470" y="330" width="260" height="36" rx="8" fill="#8d8a80" stroke="#3a3a34" stroke-width="3"/>')
        for i in range(5):
            m.add(f'<path d="M {470+i*52} 330 Q {500+i*52} 300 {520+i*52} 330" fill="none" stroke="#b8b09a" stroke-width="6"/>')
        m.add(f'<rect x="470" y="366" width="260" height="14" fill="#4a463c" opacity="0.7"/>')
        m.temple(380, 430, 0.62, stone="#e8d8b8", dark="#b8a584", roof="#b5653a")
        m.temple(840, 430, 0.62, stone="#d8d0c0", dark="#a8a090", roof="#5a6a8a")
        # 数字石碑
        for i in range(6):
            x = 200 + i * 150; y = 620
            m.add(f'<rect x="{x-10}" y="{y-56}" width="20" height="56" fill="#c9bfa8" stroke="#5a5040" stroke-width="2"/>')
            m.add(f'<rect x="{x-5}" y="{y-46}" width="10" height="32" fill="#8a7a5a" opacity="0.6"/>')
        # 双子树
        for tx, ty in ((250, 380), (950, 380)):
            m.tree(tx, ty, 1.9, "#c97a3a", "#e8a85a", "#7a4420", "#4a3020")
    make_chapter("pronoun_numeral", std_palette("#9a7a4a", "#7a5e3a", "#4a3a2a", "#b09060", "#6a4e30", "#c97a3a", "#e8a85a", "#7a4420",
                 snow="#e8d8b0", cloud_col="#f0e0c0", cloud_op=0.25, tuft_col="#e8c88a"), [c2], seed=302)

    # 3 形容词与副词：高塔与阶梯
    def c3(m):
        for i, (x, y, w, h) in enumerate(((200, 520, 260, 40), (470, 460, 300, 46), (780, 400, 300, 50))):
            m.add(f'<polygon points="{x-20},{y+40} {x},{y-40} {x+w},{y-h} {x+w+20},{y-h+40}" fill="#7fa35e" opacity="0.7" stroke="#3a5a2a" stroke-width="2"/>')
            m.add(f'<path d="M {x+10} {y+10} L {x+w-10} {y-h+10}" stroke="#c9e09a" stroke-width="2" opacity="0.6"/>')
        m.tower(950, 420, 0.85, wall="#c9c0a8", wall_d="#8d8570", roof="#33506f", glow="#ffe08a", flag="#e0c040", top_glow="#ffe9a0")
        m.tower(240, 560, 0.6, wall="#c9c0a8", wall_d="#8d8570", roof="#3f5f4a", glow="#ffe08a", flag="#7fd7ff")
        m.house(600, 520, 0.9, wall="#d8c9a8", roof="#8f4a35")
        # 箭靶与标尺
        for i in range(4):
            x = 520 + i * 70
            m.add(f'<rect x="{x}" y="300" width="4" height="90" fill="#5a4329"/>')
            for k, c in ((16, "#e0d3b2"), (10, "#b23a2e"), (4, "#e0d3b2")):
                m.add(f'<circle cx="{x+2}" cy="310" r="{k}" fill="{c}"/>')
    make_chapter("adj_adv", std_palette("#6fae5a", "#4f8a48", "#2f5a34", "#9fd07a", "#3f6a3a", "#63a354", "#93cf78", "#2e5630",
                 tuft_col="#d6f0a8"), [c3], seed=303)

    # 4 介词与连词：十字路口与石桥
    def c4(m):
        m.river([(0, 420), (220, 400), (420, 430), (600, 390), (800, 420), (1000, 390), (1200, 420)], 40)
        m.river([(600, 0), (580, 160), (610, 300), (590, 420), (610, 580), (590, 760)], 34)
        m.add(f'<rect x="470" y="376" width="250" height="34" rx="8" fill="#8d8a80" stroke="#3a3a34" stroke-width="3"/>')
        m.add(f'<rect x="566" y="280" width="34" height="300" rx="8" fill="#8d8a80" stroke="#3a3a34" stroke-width="3"/>')
        m.temple(900, 400, 0.5, stone="#d8d0c0", dark="#a8a090", roof="#5a6a8a")
        for i in range(4):
            x, y = 250 + i * 110, 560
            m.add(f'<rect x="{x}" y="{y-70}" width="6" height="78" fill="#5a4329"/>')
            m.add(f'<polygon points="{x-30},{y-70} {x+3},{y-84} {x+36},{y-70}" fill="#c94b4b" opacity="0.85"/>')
            m.add(f'<rect x="{x-24}" y="{y-68}" width="44" height="14" fill="#e8dcc0" opacity="0.85"/>')
        m.add(f'<path d="M 150 300 Q 300 260 450 320" stroke="#e0d8c0" stroke-width="4" fill="none" stroke-dasharray="12 10" opacity="0.6"/>')
    make_chapter("prep_conj", std_palette("#4f8a8a", "#3f6e6e", "#2b4a4a", "#7fbfbf", "#2f5555", "#5f9a5a", "#8fc470", "#2a4a34",
                 tuft_col="#c8ece8"), [c4], seed=304)

    # 5 动词与情态动词：王城大门
    def c5(m):
        m.castle(600, 420, 1.05, wall="#cfc8b8", dark="#7d786a", roof="#2f4f78", flag="#d94b4b")
        m.add(strip_path([(600, 760), (600, 520)], 70, "#8b8372", 0.6))
        m.add(strip_path([(600, 760), (600, 520)], 54, "#d8d0c0"))
        for i in range(3):
            m.add(f'<rect x="{430-i*20}" y="{640+i*30}" width="{340+i*40}" height="14" fill="#b8b0a0" stroke="#6a6458" stroke-width="2"/>')
        # 旗帜与路灯
        for x in (300, 900):
            m.add(f'<rect x="{x-4}" y="330" width="8" height="150" fill="#4a3a2a"/>')
            m.add(f'<polygon points="{x+4},340 {x+52},356 {x+4},374" fill="#3f5f9a"/>')
            m.add(f'<circle cx="{x}" cy="330" r="10" fill="#ffe08a"/>')
        m.house(280, 560, 1.0); m.house(920, 560, 1.0)
    make_chapter("verb_modal", std_palette("#7a8aa0", "#5a6a82", "#3a4658", "#a8b8d0", "#3f4a62", "#4f7a5a", "#74a878", "#2a4034",
                 tuft_col="#c8d8e8", cloud_col="#e0e8f0"), [c5], seed=305)

    # 6 时态：日晷遗迹与沙漠
    def c6(m):
        for i in range(7):
            x = i * 180; y = 560 + (i % 3) * 40
            pts = [(x, y), (x + 130, y - 50), (x + 210, y + 6), (x + 80, y + 40)]
            m.add(f'<path d="{smooth_path(pts, True)}" fill="#d9b26a" opacity="0.65" stroke="#a8823a" stroke-width="2"/>')
        # 日晷
        m.add(f'<ellipse cx="600" cy="420" rx="120" ry="46" fill="#b08a4a" stroke="#5a4020" stroke-width="4"/>')
        m.add(f'<ellipse cx="600" cy="408" rx="106" ry="38" fill="#e8cf98" stroke="#8a6a3a" stroke-width="2"/>')
        for i in range(12):
            a = 2*math.pi*i/12
            x = 600 + math.cos(a)*100; y = 408 + math.sin(a)*35
            m.add(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="4" fill="#5a4020"/>')
        m.add(f'<polygon points="600,404 588,300 612,300" fill="#8a6a3a" stroke="#3a2a18" stroke-width="2"/>')
        m.add(f'<circle cx="600" cy="408" r="8" fill="#5a4020"/>')
        m.ruins(300, 420, 0.6, stone="#c9b28a", dark="#8a7a5a", moss="#a88a4a")
        m.ruins(920, 450, 0.65, stone="#c9b28a", dark="#8a7a5a", moss="#a88a4a")
        for i in range(3):
            x = 150 + i * 380; y = 300
            m.add(f'<polygon points="{x-24},{y} {x-12},{y-130} {x+8},{y-140} {x+26},{y}" fill="#b08a4a" stroke="#5a4020" stroke-width="2"/>')
            m.add(f'<circle cx="{x}" cy="{y-90}" r="8" fill="#ffe08a" opacity="0.7"/>')
    make_chapter("tense", std_palette("#d9b26a", "#c2954a", "#8a6530", "#f0d8a0", "#8a6a3a", "#a8a050", "#c8c070", "#6a6a30",
                 snow=None, cloud_col="#fff0d0", cloud_op=0.22, tuft_col="#f0e0a0"), [c6], seed=306)

    # 7 被动语态：火山熔炉
    def c7(m):
        m.volcano(900, 620, 0.85, dark="#3a2620", lava="#f0702a", glow="#ffb36b")
        m.add(strip_path([(0, 520), (200, 500), (380, 540), (560, 510), (760, 560), (980, 540), (1200, 580)], 38, "#2a1510", 0.6))
        m.add(strip_path([(0, 520), (200, 500), (380, 540), (560, 510), (760, 560), (980, 540), (1200, 580)], 24, "#d9551f", 0.9))
        m.add(strip_path([(0, 520), (200, 500), (380, 540), (560, 510), (760, 560), (980, 540), (1200, 580)], 5, "#ffc078", 0.8, dash="14 12"))
        # 锻炉/工坊与铁链
        m.lodge(320, 430, 1.1, wall="#5a4a44", roof="#2e2422", glow="#ff9a4a")
        m.add(f'<rect x="250" y="330" width="140" height="30" rx="6" fill="#3a2e28" stroke="#1e1714" stroke-width="3"/>')
        for i in range(5):
            m.add(f'<circle cx="{270+i*26}" cy="345" r="8" fill="none" stroke="#d98a4a" stroke-width="3"/>')
        for i in range(5):
            x, y = 900 + i*30, 380
        m.tower(1040, 460, 0.7, wall="#5a4a44", wall_d="#2e2422", roof="#2a1e2a", glow="#ff9a4a", flag="#d9551f", top_glow="#ff7a3a")
        for i in range(8):
            x, y = m.r.uniform(120, 1080), m.r.uniform(200, 700)
            m.rock(x, y, m.r.uniform(0.5, 1.0), "#5a4a44", "#2e2422", "#a88a7a")
    make_chapter("passive", std_palette("#6a3a2a", "#4a2a22", "#2a1812", "#d98a5a", "#3a2620", "#8a5a3a", "#b87a4a", "#4a2e1e",
                 embers=True, vig="#0d0705", vig_op=0.42, cloud_col="#6a5a55", cloud_op=0.28), [c7], seed=307)

    # 8 句子与句型：圣殿广场
    def c8(m):
        m.temple(600, 400, 0.95, stone="#f0e8d4", dark="#c1b696", roof="#c9a45c", glow="#fff3c4")
        m.add(strip_path([(600, 740), (600, 560), (600, 430)], 70, "#b8ad90", 0.6))
        m.add(strip_path([(600, 740), (600, 560), (600, 430)], 52, "#e8dfc7"))
        for x, y in ((300, 520), (900, 520)):
            m.temple(x, y, 0.5, stone="#ece4cf", dark="#bdb394", roof="#c9b06a")
        for x, y in ((400, 330), (800, 330), (400, 560), (800, 560)):
            m.add(f'<rect x="{x-5}" y="{y-60}" width="10" height="60" fill="#d8cfb8" stroke="#8d8464" stroke-width="2"/>')
            m.add(f'<circle cx="{x}" cy="{y-72}" r="14" fill="#ffeaa0" opacity="0.85"/>')
            m.add(f'<circle cx="{x}" cy="{y-72}" r="30" fill="#ffeaa0" opacity="0.22"/>')
        m.lake(200, 620, 50, 26, "#4d8fa8", "#9fd6e2", "#e7f8fa")
        m.lake(1000, 620, 50, 26, "#4d8fa8", "#9fd6e2", "#e7f8fa")
        for i in range(70):
            x, y = m.r.uniform(80, 1120), m.r.uniform(180, 700)
            c = m.r.choice(["#f0d27a", "#e8a0a8", "#fff3c4", "#c7a6e0"])
            m.add(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{m.r.uniform(1.6,3.0):.1f}" fill="{c}" opacity="0.6"/>')
        for i in range(6):
            x = 520 + i * 32
            m.add(strip_path([(x, 320), (x - 30 + i * 12, 0)], 6, "#fff6cc", 0.10))
    make_chapter("sentence_kind", std_palette("#c9b68a", "#b09a6a", "#7a6a48", "#fff0c8", "#8a7a5a", "#5f8a4a", "#84ac64", "#35502a",
                 cloud_col="#fffbe8", cloud_op=0.28, tuft_col="#f0e8c0", vig_op=0.24), [c8], seed=308)

    # 9 交际用语：商道客栈与集市
    def c9(m):
        m.river([(0, 360), (220, 380), (420, 350), (620, 390), (820, 360), (1020, 390), (1200, 360)], 28, "#3f7f9e", "#6fb7c4", "#c8eef2")
        m.lodge(320, 440, 1.05, wall="#9a7648", roof="#8a4a2c")
        m.house(260, 520, 0.95); m.house(380, 530, 0.9, wall="#d2bb90", roof="#3f6b4a")
        m.house(840, 460, 1.0, wall="#d8c19a", roof="#7a4632"); m.lodge(940, 520, 0.85, roof="#3f5f4a")
        # 集市摊位
        for i in range(4):
            x = 500 + i * 84; y = 540
            m.add(f'<rect x="{x}" y="{y-50}" width="64" height="8" fill="#8f4a35"/>')
            m.add(f'<rect x="{x+4}" y="{y-42}" width="4" height="44" fill="#5a4329"/>')
            m.add(f'<rect x="{x+56}" y="{y-42}" width="4" height="44" fill="#5a4329"/>')
            for k in range(5):
                m.add(f'<rect x="{x+2+k*12}" y="{y-56}" width="12" height="8" fill="{("#e8cf98" if (i+k)%2==0 else "#b23a2e")}"/>')
            for k in range(4):
                m.add(f'<circle cx="{x+10+k*15}" cy="{y-38}" r="6" fill="#d98a4a"/>')
        for i in range(5):
            x, y = 560 + i * 64, 610
            m.add(f'<circle cx="{x}" cy="{y-30}" r="10" fill="#d8b89a"/><rect x="{x-9}" y="{y-20}" width="18" height="26" rx="6" fill="#5a6a8a"/>')
    make_chapter("communication", std_palette("#8a9a5a", "#6f7a48", "#4a5230", "#d0e0a0", "#5a6a3a", "#5f8a4a", "#84ac64", "#35502a",
                 tuft_col="#e0ecb8"), [c9], seed=309)

    # 10 宾语从句：藏书高塔
    def c10(m):
        m.tower(600, 420, 1.0, wall="#7a6aa0", wall_d="#4a3f68", roof="#3f2b66", glow="#9be4ff", flag="#8a6ae0", top_glow="#b18bff")
        m.tower(300, 460, 0.7, wall="#7a6aa0", wall_d="#4a3f68", roof="#3f2b66", glow="#9be4ff", flag="#6ad0e0", top_glow="#b18bff")
        m.tower(900, 460, 0.72, wall="#7a6aa0", wall_d="#4a3f68", roof="#3f2b66", glow="#9be4ff", flag="#c06ae0", top_glow="#b18bff")
        m.add(f'<rect x="480" y="470" width="240" height="90" fill="#3f3560" stroke="#1e1930" stroke-width="3"/>')
        for i in range(4):
            m.add(f'<rect x="{500+i*52}" y="486" width="36" height="56" fill="#2a2148" stroke="#6a5a98" stroke-width="2"/>')
        # 漂浮书本
        for cx, cy in ((420, 260), (760, 250), (660, 220), (520, 300), (820, 330)):
            m.add(f'<polygon points="{cx-18},{cy-10} {cx+18},{cy-16} {cx+22},{cy+8} {cx-14},{cy+14}" fill="#e8dcc0" stroke="#5a4a30" stroke-width="1.6"/>')
            m.add(strip_path([(cx-6, cy-9), (cx-4, cy+10)], 1.4, "#8a7a5a", 0.8))
        m.add(f'<ellipse cx="600" cy="400" rx="150" ry="50" fill="none" stroke="#b388ff" stroke-width="2.4" opacity="0.5" stroke-dasharray="10 10"/>')
        m.stars(60, 20, 1140, 240, 70, "#efe6ff")
    make_chapter("object_clause", std_palette("#2a2148", "#33295c", "#1a1938", "#c9b8ff", "#4d4278", "#3a446b", "#59679c", "#232a4d",
                 stars=80, cloud_col="#7a6bb8", cloud_op=0.25, vig="#080614", vig_op=0.42, tuft_col="#a78cff"), [c10], seed=310)

    # 11 定语与状语从句：山脊古道
    def c11(m):
        m.ridge_row(470, "#5a6a88", "#36425c", 6, 80, 130, "#c8d4e8", 100, 1100, 30)
        m.add(strip_path([(180, 730), (300, 620), (420, 550), (560, 470), (700, 430), (840, 360), (1000, 300)], 30, "#1c1a16", 0.5))
        m.add(strip_path([(180, 730), (300, 620), (420, 550), (560, 470), (700, 430), (840, 360), (1000, 300)], 20, "#b8a888"))
        # 吊桥
        m.add(f'<path d="M 560 470 Q 700 500 840 360" fill="none" stroke="#5a3f28" stroke-width="10"/>')
        for i in range(9):
            t = i / 8.0
            x = 560 + (840-560)*t; y = 470 + (360-470)*t + math.sin(t*math.pi)*28
            m.add(f'<rect x="{x-2:.1f}" y="{y-14:.1f}" width="4" height="22" fill="#3a2a18"/>')
        m.add(f'<path d="M 560 470 L 560 630 M 840 360 L 840 520" stroke="#5a3f28" stroke-width="8"/>')
        # 瞭望塔
        m.tower(300, 500, 0.72, wall="#8a94a8", wall_d="#4a5468", roof="#2f3f5a", glow="#ffe08a", flag="#5fa0d0")
        m.lodge(1000, 440, 0.8, wall="#7a6a55", roof="#3f5f4a")
        for tx, ty, ts in ((160, 560, 1.4), (1080, 560, 1.4), (760, 640, 1.2)):
            m.tree(tx, ty, ts, "#3a5040", "#55705a", "#223428", "#3a2e20", kind="pine")
    make_chapter("relative_adverbial_clause", std_palette("#5a6a88", "#44546e", "#2a3446", "#a8b8d8", "#36425c", "#4a5a4e", "#6a7d6a", "#2a3630",
                 snow="#c8d4e8", tuft_col="#c8d8e8", cloud_col="#e0e8f0", clouds=((300, 100, 1.6), (780, 100, 1.4), (1080, 240, 1.0))), [c11], seed=311)

    # 12 非谓语动词：瀑布河谷
    def c12(m):
        m.ridge_row(360, "#4f7a6a", "#2f4a40", 5, 60, 100, None, 80, 1120, 18)
        m.add(strip_path([(600, 380), (600, 460), (520, 500), (600, 520), (760, 560), (700, 660), (820, 760)], 70, "#1f3f4a", 0.35))
        m.add(strip_path([(600, 380), (600, 460), (520, 500), (600, 520), (760, 560), (700, 660), (820, 760)], 52, "#3f8fa8", 0.9))
        m.add(strip_path([(600, 380), (600, 460), (520, 500), (600, 520), (760, 560), (700, 660), (820, 760)], 30, "#8fd0dc", 0.8))
        m.add(strip_path([(600, 380), (600, 460), (520, 500), (600, 520), (760, 560), (700, 660), (820, 760)], 8, "#e0f8fa", 0.7, dash="6 14"))
        # 瀑布
        m.add(f'<polygon points="540,300 660,300 640,400 560,400" fill="#dff7fa" opacity="0.9"/>')
        m.add(f'<polygon points="570,300 630,300 620,400 580,400" fill="#ffffff" opacity="0.6"/>')
        m.add(blob(600, 406, 110, 28, m.r, "#ffffff", 0.35))
        # 浮木与芦苇
        for i in range(20):
            x = m.r.uniform(100, 1100); y = m.r.uniform(400, 700)
            m.add(strip_path([(x, y), (x + m.r.uniform(-6, 6), y - m.r.uniform(14, 26))], 2, "#3f6a3a", 0.6))
        m.tower(300, 460, 0.65, wall="#8ab0a8", wall_d="#4f7068", roof="#2f4f4a", glow="#d8fff8", flag="#5fd0c0")
        for tx, ty in ((950, 520), (220, 620), (1040, 640)):
            m.tree(tx, ty, 1.6, "#3f7a5a", "#6aa87a", "#244a34", "#3a2e20")
    make_chapter("nonfinite", std_palette("#3f7a6a", "#2f5f52", "#1e3f3a", "#a8e0d0", "#2f4a40", "#4f8a6a", "#78b88a", "#244a34",
                 tuft_col="#c8f0d8", clouds=((280, 110, 1.5), (820, 110, 1.3))), [c12], seed=312)

    # 13 特殊结构：巨石阵遗迹
    def c13(m):
        m.stone_circle(600, 430, 1.2)
        m.ruins(280, 460, 0.6, stone="#8f9a91", dark="#4c5550", moss="#5a7a4a")
        m.ruins(920, 470, 0.62, stone="#8f9a91", dark="#4c5550", moss="#5a7a4a")
        m.lake(200, 620, 70, 34, "#2f4f5a", "#5f8f9a", "#c8e8ec")
        # 古代符文柱
        for i in range(4):
            x = 120 + i * 320; y = 620
            m.add(f'<rect x="{x-8}" y="{y-70}" width="16" height="70" fill="#7a8a82" stroke="#2f3a35" stroke-width="2"/>')
            m.add(f'<circle cx="{x}" cy="{y-44}" r="5" fill="#7bdcb5" opacity="0.85"/>')
        # 苔藓与雾气
        for i in range(40):
            x, y = m.r.uniform(100, 1100), m.r.uniform(350, 700)
            m.add(blob(x, y, m.r.uniform(14, 40), m.r.uniform(6, 14), m.r, "#7bdcb5", 0.10, 10, 0.3))
    make_chapter("special_structure", std_palette("#4f6a5a", "#3f5646", "#263830", "#a8d8c0", "#2f4a3a", "#4a7a5a", "#6fa87a", "#244234",
                 tuft_col="#b8e0c8", vig="#060f0c", vig_op=0.40, clouds=((300, 110, 1.4), (800, 120, 1.2))), [c13], seed=313)


if __name__ == "__main__":
    make_world()
    make_region_infantry()
    make_region_archer()
    make_region_cleric()
    make_region_warlock()
    make_region_curse()
    make_chapters()
    print("done")
