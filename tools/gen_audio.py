#!/usr/bin/env python3
"""为词库预生成单词发音文件（data/audio/<word>.wav）。

优先使用神经网络语音（edge-tts，自然得多）：
    pip install edge-tts
    python3 tools/gen_audio.py --force            # 重新生成全部
    TTS_VOICE=en-US-AriaNeural python3 tools/gen_audio.py --force
    TTS_RATE=-10% python3 tools/gen_audio.py --force
没有安装 edge-tts（或合成失败）时回退到 macOS 自带 `say`：
    VOICE=Daniel python3 tools/gen_audio.py --force
已有音频默认跳过；--force 覆盖。
"""
import argparse
import asyncio
import glob
import json
import os
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORDS_DIR = os.path.join(ROOT, "data", "words")
OUT_DIR = os.path.join(ROOT, "data", "audio")
EDGE_VOICE = os.environ.get("TTS_VOICE", "en-US-EmmaNeural")
EDGE_RATE = os.environ.get("TTS_RATE", "+0%")
SAY_VOICE = os.environ.get("VOICE", "Samantha")

try:
    import edge_tts  # type: ignore
except Exception:  # noqa: BLE001
    edge_tts = None


def collect_words():
    words = []
    for path in sorted(
        glob.glob(os.path.join(WORDS_DIR, "*.json"))
        + glob.glob(os.path.join(WORDS_DIR, "books", "*.json"))
    ):
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        if isinstance(data, list):
            words.extend(data)
        elif isinstance(data, dict) and isinstance(data.get("words"), list):
            words.extend(data["words"])
        elif isinstance(data, dict) and isinstance(data.get("units"), list):
            for unit in data["units"]:
                words.extend(unit.get("words", []))
        elif isinstance(data, dict):
            words.append(data)
    seen = {}
    for item in words:
        w = str(item.get("word", "")).strip()
        if w:
            seen.setdefault(w.lower(), w)
    return sorted(seen.values(), key=str.lower)


def convert(mp3: str, out_wav: str) -> None:
    """mp3 -> 24000Hz 单声道 16bit wav（与 edge-tts 原生采样率一致）。"""
    subprocess.run(
        ["afconvert", "-f", "WAVE", "-d", "LEI16@24000", mp3, out_wav],
        check=True,
    )


async def synth_edge(word: str, mp3: str, sem: asyncio.Semaphore) -> bool:
    async with sem:
        last = None
        for attempt in range(3):
            try:
                c = edge_tts.Communicate(word, EDGE_VOICE, rate=EDGE_RATE)
                await c.save(mp3)
                if os.path.exists(mp3) and os.path.getsize(mp3) > 300:
                    return True
            except Exception as e:  # noqa: BLE001
                last = e
                await asyncio.sleep(0.8 + attempt * 1.5)
        print("failed", word, last, file=sys.stderr)
        return False


def synth_say(word: str, out_wav: str) -> bool:
    with tempfile.NamedTemporaryFile(suffix=".aiff", delete=False) as tmp:
        aiff = tmp.name
    try:
        subprocess.run(["say", "-v", SAY_VOICE, "-o", aiff, word], check=True)
        subprocess.run(
            ["afconvert", "-f", "WAVE", "-d", "LEI16@24000", aiff, out_wav],
            check=True,
        )
        return True
    except (subprocess.CalledProcessError, FileNotFoundError) as e:
        print("failed", word, e, file=sys.stderr)
        return False
    finally:
        if os.path.exists(aiff):
            os.remove(aiff)


async def main_async(args) -> int:
    os.makedirs(OUT_DIR, exist_ok=True)
    words = collect_words()
    todo = []
    skipped = 0
    for word in words:
        out = os.path.join(OUT_DIR, word.lower() + ".wav")
        if os.path.exists(out) and not args.force:
            skipped += 1
            continue
        todo.append(word)
    made = 0
    if edge_tts is not None and not args.say:
        print(f"voice: edge-tts {EDGE_VOICE} rate={EDGE_RATE}, {len(todo)} words")
        sem = asyncio.Semaphore(4)

        async def one(word: str) -> bool:
            out = os.path.join(OUT_DIR, word.lower() + ".wav")
            with tempfile.NamedTemporaryFile(suffix=".mp3", delete=False) as t:
                mp3 = t.name
            try:
                ok = await synth_edge(word, mp3, sem)
                if ok:
                    convert(mp3, out)
                return ok
            finally:
                if os.path.exists(mp3):
                    os.remove(mp3)

        results = await asyncio.gather(*[one(w) for w in todo])
        made = sum(1 for r in results if r)
        failed = [w for w, r in zip(todo, results) if not r]
        # 失败的用系统语音兜底，保证每个词都有发音
        for word in failed:
            out = os.path.join(OUT_DIR, word.lower() + ".wav")
            if synth_say(word, out):
                made += 1
    else:
        print(f"voice: macOS say {SAY_VOICE}, {len(todo)} words")
        for word in todo:
            out = os.path.join(OUT_DIR, word.lower() + ".wav")
            if synth_say(word, out):
                made += 1
    print(f"done: {made} generated, {skipped} skipped, output -> {OUT_DIR}")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--force", action="store_true", help="覆盖已有音频")
    ap.add_argument("--say", action="store_true", help="强制使用 macOS 自带语音")
    args = ap.parse_args()
    return asyncio.get_event_loop().run_until_complete(main_async(args))


if __name__ == "__main__":
    raise SystemExit(main())
