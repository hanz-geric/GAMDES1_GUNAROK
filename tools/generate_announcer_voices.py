"""1-Command Tekken-Style Character Select Announcer Generator for Gunarok (macOS / Windows / Linux).

Run ONCE on your machine (needs internet for edge-tts + ffmpeg or afconvert):
    pip install edge-tts
    python3 tools/generate_announcer_voices.py

Generates booming, stadium-compressed Tekken-style announcer callouts for all 12
champions into:
    assets/audio/announcer/announcer_<champion_id>.wav

AudioManager automatically detects these WAV files on startup (zero Godot edits
needed!) and plays:
    [Lock-In Sting] -> [Tekken Announcer: "JULIUS CAESAR!"] -> [Warrior Select Cry]
"""
import asyncio
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "audio" / "announcer"

# Deep, booming stadium-announcer neural voice (edge-tts)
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


async def synth_raw(text: str, out_mp3: Path) -> None:
    import edge_tts
    comm = edge_tts.Communicate(
        text,
        voice=ANNOUNCER_VOICE,
        pitch="-14Hz",
        rate="-8%",
        volume="+30%",
    )
    await comm.save(str(out_mp3))


def process_tekken_stadium(raw_mp3: Path, out_wav: Path) -> None:
    """Apply Tekken-style booming stadium announcer mastering chain:
    deep bass-baritone chest boost, crisp broadcast presence, tight limiter,
    and subtle arena slapback echo."""
    out_wav.parent.mkdir(parents=True, exist_ok=True)
    if shutil.which("ffmpeg"):
        af = ",".join([
            "highpass=f=65",
            "equalizer=f=135:t=q:w=1.1:g=6",
            "equalizer=f=3200:t=q:w=1.3:g=4.5",
            "acompressor=threshold=-18dB:ratio=4.5:attack=4:release=55:makeup=5",
            "aecho=0.85:0.82:55|115:0.28|0.14",
            "alimiter=limit=0.95",
        ])
        subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-i", str(raw_mp3), "-af", af,
             "-ar", "44100", "-ac", "1", "-c:a", "pcm_s16le", str(out_wav)],
            check=True,
        )
    elif shutil.which("afconvert"):
        subprocess.run(
            ["afconvert", "-f", "WAVE", "-d", "LEI16@44100", "-c", "1", str(raw_mp3), str(out_wav)],
            check=True,
        )
    else:
        raise RuntimeError("Neither ffmpeg nor afconvert found on PATH.")


async def main() -> None:
    print("Generating Tekken-style Character Select Announcer WAVs...")
    with tempfile.TemporaryDirectory() as td:
        td_path = Path(td)
        for cid, line in CHAMPION_CALLOUTS.items():
            raw = td_path / f"{cid}.mp3"
            out = OUT_DIR / f"announcer_{cid}.wav"
            await synth_raw(line, raw)
            process_tekken_stadium(raw, out)
            print(f"  wrote {out.relative_to(ROOT)}  ->  \"{line}\"")
    print("\nDone! Launch Godot and pick any warrior to hear the Tekken-style announcer + select cry!")


if __name__ == "__main__":
    asyncio.run(main())
