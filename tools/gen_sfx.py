#!/usr/bin/env python3
"""生成「僵尸来袭」音效 wav（纯标准库合成，无需外部素材）。

用法: python3 tools/gen_sfx.py
输出: data/sfx/*.wav
"""
import math
import os
import random
import struct
import wave

SR = 44100
OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "sfx")


def save(name, samples):
    os.makedirs(OUT_DIR, exist_ok=True)
    data = b"".join(
        struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32760)) for s in samples
    )
    with wave.open(os.path.join(OUT_DIR, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)


def tone(freq, dur, vol=0.35, decay=6.0, harmonics=(1.0,), pitch_slide=0.0, attack=0.004):
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        f = freq * (1.0 + pitch_slide * (t / dur))
        phase += 2.0 * math.pi * f / SR
        s = sum(a * math.sin(k * phase) for k, a in enumerate(harmonics, start=1))
        e = min(1.0, t / attack) * math.exp(-decay * t / dur)
        out.append(s * vol * e)
    return out


def noise(dur, vol=0.35, decay=8.0, smooth=0.0):
    n = int(SR * dur)
    out = []
    lp = 0.0
    for i in range(n):
        t = i / SR
        x = random.uniform(-1.0, 1.0)
        lp = lp * smooth + x * (1.0 - smooth) if smooth > 0 else x
        e = min(1.0, t / 0.003) * math.exp(-decay * t / dur)
        out.append(lp * vol * e)
    return out


def mix(a, b):
    n = max(len(a), len(b))
    return [(a[i] if i < len(a) else 0.0) + (b[i] if i < len(b) else 0.0) for i in range(n)]


def main():
    random.seed(20261215)
    # 点击
    save("click.wav", tone(1150, 0.055, 0.30, 8.0))
    # 答对：上行双音
    save(
        "correct.wav",
        tone(784, 0.12, 0.32, 4.0, (1.0, 0.35, 0.12))
        + tone(1046.5, 0.18, 0.34, 5.0, (1.0, 0.35, 0.12)),
    )
    # 答错：低沉嗡嗡声
    save("wrong.wav", tone(160, 0.28, 0.34, 2.5, (1.0, 0.5, 0.25), pitch_slide=-0.1))
    # 开枪：噪声 + 低频冲击
    save(
        "shot.wav",
        mix(
            noise(0.13, 0.5, 11.0, smooth=0.35),
            tone(95, 0.12, 0.35, 6.0, (1.0, 0.4), pitch_slide=-0.35),
        ),
    )
    # 僵尸被击杀：黏糊的 squelch
    dur = 0.22
    n = int(SR * dur)
    kill = []
    lp = 0.0
    for i in range(n):
        t = i / SR
        x = random.uniform(-1.0, 1.0)
        lp = lp * 0.72 + x * 0.28
        e = min(1.0, t / 0.004) * math.exp(-6.5 * t / dur)
        wob = 0.55 + 0.45 * math.sin(2.0 * math.pi * (95.0 - 260.0 * t) * t)
        kill.append(lp * 0.85 * e * wob)
    save("kill.wav", kill)
    # 机枪手受伤：低频撞击 + 短噪声
    save(
        "hurt.wav",
        mix(
            tone(72, 0.30, 0.5, 3.5, (1.0, 0.45), pitch_slide=-0.28),
            noise(0.09, 0.45, 9.0, smooth=0.5),
        ),
    )
    # 游戏结束：下行三连音
    save(
        "gameover.wav",
        tone(440, 0.18, 0.30, 3.0, (1.0, 0.3))
        + tone(349.2, 0.18, 0.30, 3.0, (1.0, 0.3))
        + tone(293.7, 0.20, 0.30, 3.0, (1.0, 0.3))
        + tone(196.0, 0.36, 0.34, 2.5, (1.0, 0.35)),
    )
    # 选择/切换：短促上滑音
    save("select.wav", tone(880, 0.05, 0.26, 9.0, (1.0, 0.4), pitch_slide=0.25))
    # 滑动/切换页面：短噪声扫过
    save(
        "swipe.wav",
        mix(
            noise(0.14, 0.26, 7.0, smooth=0.82),
            tone(520, 0.12, 0.12, 4.0, (1.0,), pitch_slide=-0.3),
        ),
    )
    # 妖魔出现：低沉咕哝
    save("spawn.wav", tone(110, 0.26, 0.24, 3.0, (1.0, 0.45, 0.2), pitch_slide=-0.25))
    # 难度提升：上行三连音
    save(
        "levelup.wav",
        tone(523.25, 0.10, 0.26, 4.0, (1.0, 0.3))
        + tone(659.25, 0.10, 0.26, 4.0, (1.0, 0.3))
        + tone(783.99, 0.18, 0.28, 3.5, (1.0, 0.3)),
    )
    print("SFX generated in", os.path.abspath(OUT_DIR))


if __name__ == "__main__":
    main()
