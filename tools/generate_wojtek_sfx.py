#!/usr/bin/env python3
"""Generate authentic wild grizzly bear roars/growls & WWII artillery SFX for Corporal Wojtek
via ElevenLabs Sound Effects API (strictly real animal wildlife recordings — zero human voice!).

Usage (from GAMDES1_GUNAROK):
    export ELEVENLABS_API_KEY="sk_..."
    ~/gunarok_venv/bin/python tools/generate_wojtek_sfx.py --force
"""
import argparse
import json
import os
import subprocess
import tempfile
import time
import urllib.error
import urllib.request
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BASE_URL = os.environ.get("ELEVENLABS_BASE_URL", "https://api.elevenlabs.io").rstrip("/")
SR = 44100

# Strictly real wildlife animal prompts — ZERO words like "vocalization", "character", or "fighting game"
# that bias ElevenLabs SFX toward human voice actors!
CLIPS = [
    (
        "assets/audio/voice/wojtek_pick.wav",
        2.0,
        0.85,
        "Close-up ferocious raging giant grizzly bear roaring loudly at full power, vicious angry Kodiak bear attack roar and deep snarling beast bellow, Hollywood action movie bear sound effect, real wild bear roar only, zero human voice, no music",
    ),
    (
        "assets/audio/voice/wojtek_light1.wav",
        0.65,
        0.85,
        "Close-up ferocious giant grizzly bear vicious deep snarling attack growl and aggressive angry bear lunge bark, Hollywood action movie bear sound effect, real wild grizzly bear only, zero dog bark, zero human voice",
    ),
    (
        "assets/audio/voice/wojtek_light2.wav",
        0.65,
        0.85,
        "Close-up furious brown Kodiak grizzly bear sharp violent guttural snapping snarl and aggressive heavy chest growl, Hollywood creature bear attack sound effect, real wild bear only, zero human voice",
    ),
    (
        "assets/audio/voice/wojtek_heavy1.wav",
        1.1,
        0.88,
        "Close-up terrifying raging giant grizzly bear explosive loud violent roar and vicious tearing attack snarl at full power, Hollywood blockbuster movie monster bear sound effect, real wild grizzly bear only, zero human voice",
    ),
    (
        "assets/audio/voice/wojtek_heavy2.wav",
        1.2,
        0.88,
        "Close-up furious colossal Kodiak grizzly bear thunderous roaring lunge bellow and ferocious enraged attack snarl, deep chest-rattling wild apex predator bear roar sound design, real wild bear only, zero human voice",
    ),
    (
        "assets/audio/voice/wojtek_hurt_light.wav",
        0.55,
        0.75,
        "Real wild brown bear startled short animal woof grunt and low bear huff, authentic wildlife animal recording, no human voice",
    ),
    (
        "assets/audio/voice/wojtek_hurt_heavy.wav",
        0.9,
        0.75,
        "Real wounded wild grizzly bear loud pained animal groan and angry startled bear bawl growl, wildlife nature sound recording, no human voice",
    ),
    (
        "assets/audio/voice/wojtek_ult.wav",
        2.8,
        0.90,
        "Maximum volume terrifying close-up colossal Kodiak grizzly bear unleashing a furious earth-shattering battle roar in pure violent rage, monstrous ferocious wild grizzly bear roaring scream and booming sub-bass beast bellow building in fury, Hollywood blockbuster apex predator bear roar sound design, real wild grizzly bear only, zero human voice, no music",
    ),
    (
        "assets/audio/voice/wojtek_clash.wav",
        2.5,
        0.90,
        "Explosive blood-curdling close-up furious giant grizzly bear roaring head-to-head in savage mortal combat rage, violent thunderous Kodiak bear alpha-predator war roar and snarling jaw snap at peak intensity, Hollywood movie monster bear clash roar sound design, real wild grizzly bear only, zero human voice, no music",
    ),
    (
        "assets/audio/voice/wojtek_win.wav",
        2.0,
        0.82,
        "Close-up triumphant roaring giant grizzly bear loud victorious ferocious roar rising in power then ending with a heavy proud bear snort, Hollywood movie bear sound effect, real wild bear only, zero human voice, no music",
    ),
    (
        "assets/audio/voice/wojtek_ko.wav",
        1.6,
        0.75,
        "Real exhausted wild brown bear heavy low defeated animal groan fading into a deep rumbling bear sigh and heavy exhale, authentic wildlife audio, no human voice",
    ),
    (
        "assets/audio/sfx/sfx_wojtek_artillery.wav",
        1.5,
        0.65,
        "Heavy WWII howitzer artillery shell whistle followed by a punchy concussive ground explosion with metallic brass clang and rock debris, crisp arcade fighting game sound effect, no music",
    ),
]


def load_api_key() -> str:
    key = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    if key:
        return key
    for candidate in (ROOT / ".env", ROOT / "tools" / ".env", Path.home() / ".env"):
        if candidate.is_file():
            for line in candidate.read_text(encoding="utf-8", errors="ignore").splitlines():
                line = line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                k, _, v = line.partition("=")
                if k.strip().replace("export ", "") == "ELEVENLABS_API_KEY":
                    val = v.strip().strip('"').strip("'")
                    if val:
                        return val
    return ""


def generate_sfx_bytes(api_key: str, text: str, duration_seconds: float, prompt_influence: float) -> bytes:
    url = f"{BASE_URL}/v1/sound-generation"
    payload = json.dumps({
        "text": text,
        "duration_seconds": duration_seconds,
        "prompt_influence": prompt_influence,
    }).encode("utf-8")
    for wait in (0, 2, 5):
        if wait:
            time.sleep(wait)
        req = urllib.request.Request(
            url,
            data=payload,
            method="POST",
            headers={
                "xi-api-key": api_key,
                "Content-Type": "application/json",
                "Accept": "audio/mpeg",
            },
        )
        try:
            with urllib.request.urlopen(req, timeout=90) as resp:
                return resp.read()
        except urllib.error.HTTPError as e:
            detail = e.read().decode("utf-8", "replace")[:300]
            if e.code == 401:
                raise SystemExit("ElevenLabs rejected ELEVENLABS_API_KEY (401).")
            if e.code == 429:
                continue
            raise RuntimeError(f"HTTP {e.code}: {detail}")
    raise RuntimeError("HTTP 429 rate limited after retries")


def transcode_wav(raw_mp3: bytes, out_wav: Path, kind: str) -> float:
    out_wav.parent.mkdir(parents=True, exist_ok=True)
    if kind == "ult":
        # Massive cinematic ferocious bear war-roar mastering: thunderous 68Hz chest slam + snarling 1.4k/2.8k teeth bite + beast harmonic saturation + stadium slapback + loud -9.5 LUFS!
        af = (
            "silenceremove=start_periods=1:start_duration=0.01:start_threshold=-46dB,"
            "asetrate=44100*0.93,aresample=44100,"
            "equalizer=f=68:t=q:w=1.0:g=8.0,"
            "equalizer=f=155:t=q:w=1.1:g=4.5,"
            "equalizer=f=1350:t=q:w=1.1:g=4.0,"
            "equalizer=f=2800:t=q:w=1.3:g=3.0,"
            "acompressor=threshold=-20dB:ratio=5.5:attack=3:release=55:makeup=6,"
            "asoftclip=type=tanh:threshold=0.78,"
            "aecho=0.88:0.80:48|110:0.26|0.14,"
            "loudnorm=I=-9.5:TP=-0.4:LRA=7,"
            "alimiter=limit=0.98"
        )
    elif kind == "roar":
        # Ferocious punchy bear roar mastering for pick/win/heavy attacks: visceral snarl + chest punch at -10.5 LUFS!
        af = (
            "silenceremove=start_periods=1:start_duration=0.01:start_threshold=-46dB,"
            "asetrate=44100*0.95,aresample=44100,"
            "equalizer=f=78:t=q:w=1.0:g=6.5,"
            "equalizer=f=185:t=q:w=1.1:g=3.5,"
            "equalizer=f=1400:t=q:w=1.2:g=3.5,"
            "acompressor=threshold=-19dB:ratio=4.5:attack=3:release=50:makeup=5,"
            "asoftclip=type=tanh:threshold=0.82,"
            "loudnorm=I=-10.5:TP=-0.6:LRA=8,"
            "alimiter=limit=0.97"
        )
    elif kind == "sfx":
        af = (
            "silenceremove=start_periods=1:start_duration=0.01:start_threshold=-48dB,"
            "equalizer=f=65:t=q:w=1.0:g=5.0,"
            "loudnorm=I=-11.5:TP=-0.8:LRA=10,"
            "alimiter=limit=0.95"
        )
    else:
        # Authentic hefty bear growl mastering (slight 0.96 pitch weight + low-end grizzly chest warmth!)
        af = (
            "silenceremove=start_periods=1:start_duration=0.01:start_threshold=-48dB,"
            "asetrate=44100*0.96,aresample=44100,"
            "equalizer=f=90:t=q:w=1.0:g=5.0,"
            "equalizer=f=240:t=q:w=1.2:g=2.5,"
            "loudnorm=I=-12.5:TP=-0.9:LRA=9,"
            "alimiter=limit=0.95"
        )
    with tempfile.NamedTemporaryFile(suffix=".mp3", delete=False) as tf:
        tf.write(raw_mp3)
        tmp_path = Path(tf.name)
    try:
        subprocess.run(
            [
                "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
                "-i", str(tmp_path),
                "-af", af,
                "-ar", str(SR),
                "-ac", "1",
                "-c:a", "pcm_s16le",
                str(out_wav),
            ],
            check=True,
        )
    finally:
        tmp_path.unlink(missing_ok=True)
    with wave.open(str(out_wav), "rb") as w:
        assert w.getframerate() == SR and w.getnchannels() == 1 and w.getsampwidth() == 2
        return w.getnframes() / float(SR)


def main() -> None:
    ap = argparse.ArgumentParser(description="Generate authentic Corporal Wojtek bear roars & SFX.")
    ap.add_argument("--force", action="store_true", help="Regenerate even if output WAV already exists.")
    ap.add_argument("--only", help="Comma-separated filename substrings to regenerate (e.g. ult,pick).")
    args = ap.parse_args()

    api_key = load_api_key()
    if not api_key:
        raise SystemExit("ELEVENLABS_API_KEY is not set in environment or .env.")

    only_terms = [t.strip() for t in args.only.split(",")] if args.only else None

    for rel_path, dur, infl, prompt in CLIPS:
        if only_terms and not any(t in rel_path for t in only_terms):
            continue
        out_path = ROOT / rel_path
        if out_path.exists() and out_path.stat().st_size > 1000 and not args.force:
            print(f"  skip  {rel_path} (already exists)")
            continue
        if "wojtek_ult" in rel_path or "wojtek_clash" in rel_path:
            kind = "ult"
        elif any(k in rel_path for k in ("wojtek_pick", "wojtek_win", "wojtek_heavy", "wojtek_light")):
            kind = "roar"
        elif rel_path.startswith("assets/audio/sfx/"):
            kind = "sfx"
        else:
            kind = "voice"
        raw = generate_sfx_bytes(api_key, prompt, dur, infl)
        actual_dur = transcode_wav(raw, out_path, kind=kind)
        print(f"  wrote {rel_path:46s} {actual_dur:4.2f}s ({out_path.stat().st_size:,} bytes)")
        time.sleep(0.3)

    print("\nCorporal Wojtek genuine bear roars & SFX ready!")


if __name__ == "__main__":
    main()
