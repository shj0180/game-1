#!/usr/bin/env python3
"""用 macOS 自带语音为词库预生成发音文件（data/audio/<word>.wav）。
用法：python3 tools/gen_audio.py
换声音：VOICE 环境变量，例如 VOICE=Daniel python3 tools/gen_audio.py
"""
import glob
import json
import os
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORDS_DIR = os.path.join(ROOT, "data", "words")
OUT_DIR = os.path.join(ROOT, "data", "audio")
VOICE = os.environ.get("VOICE", "Samantha")


def main() -> int:
    os.makedirs(OUT_DIR, exist_ok=True)
    words = []
    for path in sorted(glob.glob(os.path.join(WORDS_DIR, "*.json"))):
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        if isinstance(data, list):
            words.extend(data)
        elif isinstance(data, dict) and isinstance(data.get("words"), list):
            words.extend(data["words"])
        elif isinstance(data, dict):
            words.append(data)

    made = 0
    skipped = 0
    for item in words:
        word = str(item.get("word", "")).strip()
        if not word:
            continue
        out = os.path.join(OUT_DIR, word.lower() + ".wav")
        if os.path.exists(out):
            skipped += 1
            continue
        with tempfile.NamedTemporaryFile(suffix=".aiff", delete=False) as tmp:
            aiff = tmp.name
        try:
            subprocess.run(["say", "-v", VOICE, "-o", aiff, word], check=True)
            subprocess.run(
                ["afconvert", "-f", "WAVE", "-d", "LEI16@22050", aiff, out],
                check=True,
            )
            made += 1
            print("ok", word)
        except (subprocess.CalledProcessError, FileNotFoundError) as e:
            print("failed", word, e, file=sys.stderr)
        finally:
            if os.path.exists(aiff):
                os.remove(aiff)
    print(f"done: {made} generated, {skipped} skipped, output -> {OUT_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
