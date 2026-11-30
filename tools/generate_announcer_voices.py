"""1-Command Heavy Tekken-Style Stadium Announcer Generator for Gunarok.

Run ONCE from GAMDES1_GUNAROK:
    pip install edge-tts
    python3 tools/generate_announcer_voices.py

Uses a deep dramatic voice (`en-GB-RyanNeural` / `en-US-ChristopherNeural`) with
heavy Tekken-arena mastering (pitch/formant drop, sub-bass punch, harmonic grit,
broadcast limiting, and stadium slapback echo) so it hits with massive impact!

Tip: Want a real human voice actor or ElevenLabs trailer voice instead?
Just drop any 12 WAV files named `announcer_<champion_id>.wav` into
`assets/audio/announcer/` — AudioManager plays them automatically, then waits
for the announcer to finish before triggering the champion's own scream/line!
"""
import asyncio
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "audio" / "announcer"

# Deeper, bolder dramatic voice than default conversational TTS
ANNOUNCER_VOICE = "en-US-ChristopherNeural"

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
    try:
        import edge_tts
        out_mp3 = td / f"{cid}.mp3"
        comm = edge_tts.Communicate(
            text,
            voice=ANNOUNCER_VOICE,
            pitch="-20Hz",
            rate="-12%",
            volume="+40%",
        )
        await comm.save(str(out_mp3))
        return out_mp3
    except Exception:
        if shutil.which("say"):
            out_aiff = td / f"{cid}.aiff"
            for v in ("Daniel", "Alex", "Fred"):
                res = subprocess.run(["say", "-v", v, "-r", "145", "-o", str(out_aiff), text], capture_output=True)
                if res.returncode == 0 and out_aiff.exists():
                    return out_aiff
            subprocess.run(["say", "-r", "145", "-o", str(out_aiff), text], check=True)
            return out_aiff
        raise RuntimeError("Install edge-tts (`pip install edge-tts`) first.")


def process_tekken_stadium(raw_path: Path, out_wav: Path) -> None:
    """Heavy Tekken-style stadium announcer mastering: deep formant/pitch drop,
    massive chest bass, warm overdrive grit, tight limiter, and arena echo."""
    out_wav.parent.mkdir(parents=True, exist_ok=True)
    if shutil.which("ffmpeg"):
        af = ",".join([
            "silenceremove=start_periods=1:start_threshold=-45dB:stop_periods=1:stop_duration=0.12:stop_threshold=-45dB",
            "asetrate=44100*0.89",
            "aresample=44100",
            "atempo=1.10",
            "highpass=f=55",
            "equalizer=f=115:t=q:w=1.0:g=8.5",
            "equalizer=f=280:t=q:w=1.2:g=3.0",
            "equalizer=f=3400:t=q:w=1.3:g=5.5",
            "acompressor=threshold=-20dB:ratio=6.0:attack=3:release=45:makeup=6",
            "aecho=0.85:0.78:48|105:0.26|0.12",
            "alimiter=limit=0.96",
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
    print("Generating heavy Tekken-style Stadium Announcer WAVs for all 12 champions...")
    with tempfile.TemporaryDirectory() as td:
        td_path = Path(td)
        for cid, line in CHAMPION_CALLOUTS.items():
            raw = await synth_raw(line, td_path, cid)
            out = OUT_DIR / f"announcer_{cid}.wav"
            process_tekken_stadium(raw, out)
            print(f"  wrote {out.relative_to(ROOT)}  ->  \"{line}\"")
    print("\nDone! Hit F5 in Godot to hear: [Tekken Announcer Name] -> [Champion Scream/Line]!")


if __name__ == "__main__":
    asyncio.run(main())
