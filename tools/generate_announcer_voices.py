"""1-Command Tekken-Style Character Select Announcer Generator for Gunarok.

Run ONCE from your GAMDES1_GUNAROK folder on Mac:
    python3 tools/generate_announcer_voices.py

- Uses edge-tts (deep booming neural voice) if installed (`pip install edge-tts`)
- Automatically falls back to macOS built-in `say` if edge-tts is not installed
- Masters every callout with Tekken-style stadium announcer DSP (deep bass-baritone
  chest boost, broadcast compression, arena slapback echo) into:
    assets/audio/announcer/announcer_<champion_id>.wav

AudioManager automatically loads these WAVs on startup and plays:
    [Lock-In Sting] -> [Tekken Announcer: "JULIUS CAESAR!"] -> [Warrior Scream / Pick Line]
"""
import asyncio
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "audio" / "announcer"

ANNOUNCER_VOICE = "en-US-AndrewMultilingualNeural"

CHAMPION_CALLOUTS = {
    "zeus": "ZEUS!",
    "anubis": "ANUBIS!",
    "thor": "THOR!",
    "ragnar": "RAGNAR!",
    "leonidas": "LEONIDAS!",
    "susanoo": "SUSANOO!",
    "musashi": "MIYAMOTO MUSASHI!",
    "simo_hayha": "SIMO HÄYHÄ!",
    "julius_caesar": "JULIUS CAESAR!",
    "crazy_horse": "CRAZY HORSE!",
    "lapu_lapu": "LAPU-LAPU!",
    "nai_khanom_tom": "NAI KHANOM TOM!",
}


async def synth_raw(text: str, td: Path, cid: str) -> Path:
    """Prefer edge-tts neural voice; fall back gracefully to macOS `say`."""
    try:
        import edge_tts
        out_mp3 = td / f"{cid}.mp3"
        comm = edge_tts.Communicate(
            text,
            voice=ANNOUNCER_VOICE,
            pitch="-14Hz",
            rate="-8%",
            volume="+30%",
        )
        await comm.save(str(out_mp3))
        return out_mp3
    except Exception:
        if shutil.which("say"):
            out_aiff = td / f"{cid}.aiff"
            # Pick best available deep English macOS voice
            for v in ("Daniel", "Alex", "Fred"):
                res = subprocess.run(["say", "-v", v, "-r", "155", "-o", str(out_aiff), text], capture_output=True)
                if res.returncode == 0 and out_aiff.exists():
                    return out_aiff
            subprocess.run(["say", "-r", "155", "-o", str(out_aiff), text], check=True)
            return out_aiff
        raise RuntimeError("Install edge-tts (`pip install edge-tts`) to generate spoken announcer voices.")


def process_tekken_stadium(raw_path: Path, out_wav: Path) -> None:
    """Apply Tekken-style booming stadium announcer mastering chain."""
    out_wav.parent.mkdir(parents=True, exist_ok=True)
    if shutil.which("ffmpeg"):
        af = ",".join([
            "highpass=f=65",
            "equalizer=f=135:t=q:w=1.1:g=6.5",
            "equalizer=f=3200:t=q:w=1.3:g=4.5",
            "acompressor=threshold=-18dB:ratio=4.5:attack=4:release=55:makeup=5",
            "aecho=0.85:0.82:55|115:0.28|0.14",
            "alimiter=limit=0.95",
        ])
        subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-i", str(raw_path), "-af", af,
             "-ar", "44100", "-ac", "1", "-c:a", "pcm_s16le", str(out_wav)],
            check=True,
        )
    elif shutil.which("afconvert"):
        subprocess.run(
            ["afconvert", "-f", "WAVE", "-d", "LEI16@44100", "-c", "1", str(raw_path), str(out_wav)],
            check=True,
        )
    else:
        raise RuntimeError("Neither ffmpeg nor afconvert found on PATH.")


async def main() -> None:
    print("Generating Tekken-style Character Select Announcer WAVs for all 12 champions...")
    with tempfile.TemporaryDirectory() as td:
        td_path = Path(td)
        for cid, line in CHAMPION_CALLOUTS.items():
            raw = await synth_raw(line, td_path, cid)
            out = OUT_DIR / f"announcer_{cid}.wav"
            process_tekken_stadium(raw, out)
            print(f"  wrote {out.relative_to(ROOT)}  ->  \"{line}\"")
    print("\nDone! Hit F5 in Godot and pick any warrior to hear: [Name Announcer] -> [Warrior Scream/Line]!")


if __name__ == "__main__":
    asyncio.run(main())
