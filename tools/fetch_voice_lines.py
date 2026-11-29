"""Downloads the raw per-champion TTS lines described in voice_spec.py.

Needs network + the edge-tts package:
    /tmp/gunarok_tools_venv/bin/python tools/fetch_voice_lines.py
Raw mp3s go to /tmp/gunarok_voice_cache (NOT the repo).  generate_voices.py turns them into game WAVs.
"""
import asyncio
import sys
from pathlib import Path

import edge_tts

sys.path.insert(0, str(Path(__file__).resolve().parent))
from voice_spec import CAST, KIND_STYLE  # noqa: E402

CACHE = Path("/tmp/gunarok_voice_cache")


def sgn(v, unit):
    return f"{'+' if v >= 0 else '-'}{abs(int(v))}{unit}"


async def one(champ, kind, text, cfg, sem):
    out = CACHE / f"{champ}_{kind}.mp3"
    if out.exists() and out.stat().st_size > 800:
        return
    dp, dr, dv = KIND_STYLE[kind]
    async with sem:
        for attempt in range(3):
            try:
                com = edge_tts.Communicate(
                    text, cfg["voice"],
                    pitch=sgn(cfg["pitch"] + dp, "Hz"),
                    rate=sgn(cfg["rate"] + dr, "%"),
                    volume=sgn(dv, "%"),
                )
                await com.save(str(out))
                print("ok  ", out.name, "|", text)
                return
            except Exception as exc:  # noqa: BLE001
                print("retry", out.name, exc)
                await asyncio.sleep(1.5)
        print("FAIL", out.name)


async def main():
    CACHE.mkdir(exist_ok=True)
    sem = asyncio.Semaphore(4)
    jobs = []
    for champ, cfg in CAST.items():
        for kind, text in cfg["lines"].items():
            if text:
                jobs.append(one(champ, kind, text, cfg, sem))
    await asyncio.gather(*jobs)


asyncio.run(main())
