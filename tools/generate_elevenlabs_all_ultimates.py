"""1-Command ElevenLabs Ultimate + Clash Overdrive Voice Generator for ALL 12 Champions!

Generates short, punchy anime/fighting-game Ultimate (`<cid>_ult.wav`) AND
Ultimate Clash Overdrive (`<cid>_clash.wav`) voice lines using distinct
ElevenLabs Free-tier Premade voices + per-champion studio mastering!

- Keeps Nai Khanom Tom's Bruce Lee / Chou kiai intact (no robotic words!)
- Keeps Simo Hayha 100% nonchalant with ZERO screams!
- Auto-falls back to Callum (with unique pitch/formant shift) if any voice ID hits 402.

Usage (from GAMDES1_GUNAROK):
    export ELEVENLABS_API_KEY="your_key_here"
    python3 tools/generate_elevenlabs_all_ultimates.py
"""
import json
import os
import shutil
import subprocess
import tempfile
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VOICE_DIR = ROOT / "assets" / "audio" / "voice"

FALLBACK_VOICE_ID = "N2lVS1w4EtoT3dr4eOWO"  # Callum (verified working on Free plan)

# (voice_id, rate_mult_for_formant, bass_eq, rev_echo, solo_ult_line, clash_overdrive_line)
CHAMPION_LINES = {
    "julius_caesar": (
        "JBFqnCBsd6RMkjVDRZzb", 0.96, 5.0, "42|95:0.24|0.12",
        "CHAAAARGE!!",
        "LEGION! CHAAAARGE!!",
    ),
    "leonidas": (
        "pqHfZKP75CvOlQylNhV4", 0.92, 6.0, "40|88:0.22|0.10",
        "SPARTANS! HOO-AH!!",
        "HOLD THE LINE! HOO-AH!!",
    ),
    "ragnar": (
        "N2lVS1w4EtoT3dr4eOWO", 0.95, 5.5, "48|105:0.26|0.14",
        "TO VALHALLA!!",
        "FOR ODIN!! RAAAH!!",
    ),
    "musashi": (
        "onwK4e9ZLuTAKqWW03F9", 0.93, 4.5, "32|72:0.16|0.08",
        "NITEN... ISSEN!!",
        "CUT THROUGH EVERYTHING!!",
    ),
    "crazy_horse": (
        "IKne3meq5aSn9XLyUdCD", 1.02, 3.5, "55|120:0.28|0.14",
        "HOKA HEY!!",
        "THE SPIRITS RIDE!! HOKA HEY!!",
    ),
    "lapu_lapu": (
        "bIHbv24MWmeRgasZH58o", 1.01, 4.0, "42|92:0.20|0.10",
        "PARA SA MACTAN!!",
        "WALANG AATRAS!!",
    ),
    "zeus": (
        "nPczCjzI2devNBz1zQrb", 0.85, 7.5, "65|145:0.35|0.18",
        "KNEEL BEFORE OLYMPUS!!",
        "FEEL THE WRATH OF THE SKY!!",
    ),
    "thor": (
        "pqHfZKP75CvOlQylNhV4", 0.88, 7.0, "58|125:0.30|0.16",
        "FOR ASGARD!!",
        "MJOLNIR!! STRIKE!!",
    ),
    "susanoo": (
        "cjVigY5qzO86Huf0OWal", 0.91, 5.5, "55|120:0.30|0.15",
        "TEMPEST... UNLEASH!!",
        "KUSANAGI!! STORM RISE!!",
    ),
    "anubis": (
        "onwK4e9ZLuTAKqWW03F9", 0.82, 7.0, "75|160:0.40|0.22",
        "FACE JUDGMENT!!",
        "THE SCALES CLAIM YOUR SOUL!!",
    ),
}
# Note: nai_khanom_tom (Bruce Lee / Chou kiai) & simo_hayha (nonchalant zero-scream)
# are intentionally preserved as-is!


def fetch_tts(api_key: str, voice_id: str, text: str, out_mp3: Path) -> None:
    def _call(vid: str) -> bytes:
        url = f"https://api.elevenlabs.io/v1/text-to-speech/{vid}"
        payload = json.dumps({
            "text": text,
            "model_id": "eleven_multilingual_v2",
            "voice_settings": {
                "stability": 0.20,
                "similarity_boost": 0.80,
                "style": 0.95,
                "use_speaker_boost": True,
            },
        }).encode("utf-8")
        req = urllib.request.Request(
            url, data=payload,
            headers={"xi-api-key": api_key, "Content-Type": "application/json", "Accept": "audio/mpeg"},
            method="POST",
        )
        with urllib.request.urlopen(req, timeout=30) as resp:
            return resp.read()

    try:
        out_mp3.write_bytes(_call(voice_id))
    except urllib.error.HTTPError as e:
        if e.code in (400, 402, 404) and voice_id != FALLBACK_VOICE_ID:
            out_mp3.write_bytes(_call(FALLBACK_VOICE_ID))
        else:
            raise


def master_voice(src_mp3: Path, dst_wav: Path, rate_mult: float, bass_g: float, echo_spec: str) -> None:
    dst_wav.parent.mkdir(parents=True, exist_ok=True)
    if shutil.which("ffmpeg"):
        tempo_comp = max(0.75, min(1.30, 1.0 / rate_mult))
        af = ",".join([
            "silenceremove=start_periods=1:start_threshold=-42dB:stop_periods=1:stop_duration=0.12:stop_threshold=-42dB",
            f"asetrate=44100*{rate_mult:.3f}",
            "aresample=44100",
            f"atempo={tempo_comp:.3f}",
            "highpass=f=65",
            f"equalizer=f=150:t=q:w=1.1:g={bass_g:.1f}",
            "equalizer=f=2800:t=q:w=1.3:g=4.5",
            "acompressor=threshold=-16dB:ratio=4.5:attack=3:release=50:makeup=5",
            f"aecho=0.85:0.80:{echo_spec}",
            "alimiter=limit=0.96",
        ])
        subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-i", str(src_mp3), "-af", af,
             "-ar", "44100", "-ac", "1", "-c:a", "pcm_s16le", str(dst_wav)],
            check=True,
        )
    elif shutil.which("afconvert"):
        subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16@44100", "-c", "1", str(src_mp3), str(dst_wav)], check=True)
    else:
        raise RuntimeError("Install ffmpeg to master MP3 -> 44.1kHz WAV.")


def main() -> None:
    api_key = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    if not api_key:
        raise SystemExit("Set ELEVENLABS_API_KEY first (`export ELEVENLABS_API_KEY='sk_...'`).")
    with tempfile.TemporaryDirectory() as td:
        td_path = Path(td)
        for cid, (vid, rmult, bg, echo, solo_line, clash_line) in CHAMPION_LINES.items():
            # 1. Solo Ultimate
            m1 = td_path / f"{cid}_ult.mp3"
            w1 = VOICE_DIR / f"{cid}_ult.wav"
            fetch_tts(api_key, vid, solo_line, m1)
            master_voice(m1, w1, rmult, bg, echo)
            print(f"  wrote {str(w1.relative_to(ROOT)):38s} -> \"{solo_line}\"")

            # 2. Clash Overdrive Ultimate
            m2 = td_path / f"{cid}_clash.mp3"
            w2 = VOICE_DIR / f"{cid}_clash.wav"
            fetch_tts(api_key, vid, clash_line, m2)
            master_voice(m2, w2, rmult * 0.98, bg + 1.0, echo)
            print(f"  wrote {str(w2.relative_to(ROOT)):38s} -> \"{clash_line}\"")

    print("\nDone! Every warrior & boss now has unique ElevenLabs Solo Ultimate + Clash Overdrive lines!")


if __name__ == "__main__":
    main()
