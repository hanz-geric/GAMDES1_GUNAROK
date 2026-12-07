#!/usr/bin/env python3
"""Generate signature ElevenLabs SFX for the 6 Expansion Champions:
Magellan, Genghis Khan, Sun Tzu, Jack the Ripper, Joan of Arc, and Poseidon.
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

CLIPS = [
    (
        "assets/audio/sfx/sfx_magellan_flintlock.wav",
        0.7,
        0.65,
        "Crisp 16th century brass flintlock pistol gunshot crack with sharp metallic snap and short gunpowder hiss, punchy arcade fighting game sound effect, clean dry recording",
    ),
    (
        "assets/audio/sfx/sfx_magellan_cannon.wav",
        1.3,
        0.65,
        "Heavy wooden galleon naval cannon broadside boom with concussive iron blast and gunpowder shockwave, crisp arcade fighting game ultimate sound effect, no music",
    ),
    (
        "assets/audio/sfx/sfx_genghis_bow.wav",
        0.6,
        0.65,
        "Sharp Mongol recurve war bow string twang and fast whistling flaming arrow release, punchy arcade fighting game sound effect, clean dry recording",
    ),
    (
        "assets/audio/sfx/sfx_genghis_horde.wav",
        1.3,
        0.65,
        "Thundering steppe cavalry horse hooves charge layered with a fierce curved bronze saber steel cleave, dramatic fighting game special sound effect, no music",
    ),
    (
        "assets/audio/sfx/sfx_suntzu_fan.wav",
        0.7,
        0.65,
        "Crisp martial arts iron war fan snap open followed by a sharp swirling wind gust slice, clean arcade fighting game sound effect, no music",
    ),
    (
        "assets/audio/sfx/sfx_suntzu_seal.wav",
        1.1,
        0.65,
        "Resonant ancient Chinese jade chime and bronze bell strike layered with a sharp mystic wind shockwave burst, crisp arcade fighting game sound effect, no music",
    ),
    (
        "assets/audio/sfx/sfx_jack_blade.wav",
        0.6,
        0.65,
        "Razor sharp twin surgical scalpel metallic shing and vicious slicing steel slash, crisp arcade fighting game sound effect, clean dry recording",
    ),
    (
        "assets/audio/sfx/sfx_jack_mist.wav",
        1.0,
        0.65,
        "Eerie dark shadow mist vanish whoosh with sudden phantom blink teleport and sharp echoing steel blade rasp, arcade fighting game sound effect, no music",
    ),
    (
        "assets/audio/sfx/sfx_joan_radiance.wav",
        0.8,
        0.65,
        "Brilliant holy radiant broadsword crescent slash with shimmering golden chime and crisp steel ring, arcade fighting game sound effect, no music",
    ),
    (
        "assets/audio/sfx/sfx_joan_banner.wav",
        1.2,
        0.65,
        "Heroic armored medieval knight lance charge swoosh with crisp war banner cloth snap and resonant golden heavenly power burst, fighting game sound effect, no music",
    ),
    (
        "assets/audio/sfx/sfx_poseidon_wave.wav",
        0.9,
        0.65,
        "Powerful crashing ocean tidal wave surge with pressurized water jet slash and echoing trident splash, punchy arcade fighting game sound effect, no music",
    ),
    (
        "assets/audio/sfx/sfx_poseidon_kraken.wav",
        1.3,
        0.65,
        "Colossal abyssal ocean whirlpool eruption and surging water geyser with deep thundering underwater pressure boom, fighting game ultimate sound effect, no music",
    ),
    # Bespoke Ultimate Ignition SFX for all 6 expansion champions + Corporal Wojtek!
    (
        "assets/audio/sfx/sfx_ignite_magellan.wav",
        0.95,
        0.70,
        "Dramatic brass ship bell clang followed by wooden galleon cannon fuses igniting with a crisp gunpowder whoosh and steel rapier draw ring, fighting game ultimate activation sound effect, no music",
    ),
    (
        "assets/audio/sfx/sfx_ignite_genghis_khan.wav",
        0.95,
        0.70,
        "Deep booming Mongol war drum hit and resonant steppe war horn blast with fiery blade unsheath, dramatic fighting game ultimate activation sound effect, no music",
    ),
    (
        "assets/audio/sfx/sfx_ignite_sun_tzu.wav",
        0.95,
        0.70,
        "Sharp ceremonial ancient Chinese bronze gong shimmer with crisp iron war fan snap and rising mystic jade wind vortex, fighting game ultimate activation sound effect, no music",
    ),
    (
        "assets/audio/sfx/sfx_ignite_jack_the_ripper.wav",
        0.95,
        0.70,
        "Chilling Victorian London gaslight hiss and dark fog bell toll layered with twin razor surgical scalpels scraping sharply together, fighting game ultimate activation sound effect, no music",
    ),
    (
        "assets/audio/sfx/sfx_ignite_joan_of_arc.wav",
        0.95,
        0.70,
        "Radiant heavenly brass trumpet fanfare chime and soaring cathedral bell shimmer with bright holy steel resonance, fighting game ultimate activation sound effect, no music",
    ),
    (
        "assets/audio/sfx/sfx_ignite_poseidon.wav",
        0.95,
        0.70,
        "Thunderous deep ocean conch horn blast and surging tidal storm swell with golden trident electricity crackle, fighting game ultimate activation sound effect, no music",
    ),
    (
        "assets/audio/sfx/sfx_ignite_wojtek.wav",
        0.95,
        0.70,
        "Heavy WWII brass artillery breech lock slam followed by a sharp military whistle blast and booming distant howitzer battery rumble, fighting game ultimate activation sound effect, no music",
    ),
]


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
    raise RuntimeError("HTTP 429 rate limited")


def transcode_wav(raw_mp3: bytes, out_wav: Path) -> float:
    out_wav.parent.mkdir(parents=True, exist_ok=True)
    af = (
        "silenceremove=start_periods=1:start_duration=0.01:start_threshold=-48dB,"
        "loudnorm=I=-12.0:TP=-0.8:LRA=10,"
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
    ap = argparse.ArgumentParser(description="Generate Expansion Champions ElevenLabs SFX.")
    ap.add_argument("--force", action="store_true")
    args = ap.parse_args()
    api_key = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    if not api_key:
        raise SystemExit("Set ELEVENLABS_API_KEY first.")
    for rel_path, dur, infl, prompt in CLIPS:
        out_path = ROOT / rel_path
        if out_path.exists() and out_path.stat().st_size > 1000 and not args.force:
            print(f"  skip  {rel_path}")
            continue
        raw = generate_sfx_bytes(api_key, prompt, dur, infl)
        actual_dur = transcode_wav(raw, out_path)
        print(f"  wrote {rel_path:46s} {actual_dur:4.2f}s ({out_path.stat().st_size:,} bytes)")
        time.sleep(0.25)
    print("\nAll 12 Expansion Champion SFX WAVs ready!")


if __name__ == "__main__":
    main()
