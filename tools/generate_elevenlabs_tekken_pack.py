"""1-Command ElevenLabs Tekken/Street Fighter Announcer + Caesar "CHARGE!" Generator.

Why ElevenLabs? Unlike flat TTS, ElevenLabs' dramatic/trailer voices actually
SHOUT with real vocal grit and emotion (free tier includes 10,000 chars/month —
these 13 short lines use under 250 characters total!).

Usage (Mac or Windows):
    export ELEVENLABS_API_KEY="your_key_here"          # Mac/Linux
    # or in Windows PowerShell:
    # $env:ELEVENLABS_API_KEY="your_key_here"
    python3 tools/generate_elevenlabs_tekken_pack.py

Outputs:
  - assets/audio/announcer/announcer_<champion_id>.wav  (All 12 Tekken-style names)
  - assets/audio/voice/julius_caesar_clash.wav          (Julius Caesar "CHARGE!!" scream)
"""
import json
import os
import shutil
import subprocess
import tempfile
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ANN_DIR = ROOT / "assets" / "audio" / "announcer"
VOICE_DIR = ROOT / "assets" / "audio" / "voice"

# Default ElevenLabs voice IDs (swap with any Voice Library "Fighting Game Announcer" / "Epic Trailer" ID!)
# "Adam" / "Antoni" / "Clyde" (deep gritty war-veteran voice)
ANNOUNCER_VOICE_ID = os.environ.get("ELEVENLABS_ANNOUNCER_ID", "N2lVS1w4EtoT3dr4eOWO")  # Clyde (deep gritty)
CAESAR_VOICE_ID = os.environ.get("ELEVENLABS_CAESAR_ID", "N2lVS1w4EtoT3dr4eOWO")

CHAMPION_CALLOUTS = {
    "zeus": "ZEUS!",
    "dev_kei": "KEI!",
    "dev_king": "KING!",
    "dev_kharl": "KHARL!",
    "dev_jenny": "JENNY!",
    "dev_hans": "HANS!",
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


def fetch_elevenlabs(api_key: str, voice_id: str, text: str, out_mp3: Path, stability: float = 0.25, style: float = 0.90) -> None:
    url = f"https://api.elevenlabs.io/v1/text-to-speech/{voice_id}"
    payload = json.dumps({
        "text": text,
        "model_id": "eleven_multilingual_v2",
        "voice_settings": {
            "stability": stability,
            "similarity_boost": 0.80,
            "style": style,
            "use_speaker_boost": True,
        },
    }).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=payload,
        headers={
            "xi-api-key": api_key,
            "Content-Type": "application/json",
            "Accept": "audio/mpeg",
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        out_mp3.write_bytes(resp.read())


def master_to_wav(src_mp3: Path, dst_wav: Path, is_announcer: bool = True) -> None:
    dst_wav.parent.mkdir(parents=True, exist_ok=True)
    if shutil.which("ffmpeg"):
        if is_announcer:
            af = ",".join([
                "silenceremove=start_periods=1:start_threshold=-42dB:stop_periods=1:stop_duration=0.10:stop_threshold=-42dB",
                "highpass=f=60",
                "equalizer=f=120:t=q:w=1.0:g=6.5",
                "equalizer=f=3200:t=q:w=1.3:g=4.5",
                "acompressor=threshold=-18dB:ratio=5.0:attack=3:release=50:makeup=5",
                "aecho=0.85:0.80:52|110:0.26|0.12",
                "alimiter=limit=0.96",
            ])
        else:
            af = ",".join([
                "silenceremove=start_periods=1:start_threshold=-42dB:stop_periods=1:stop_duration=0.12:stop_threshold=-42dB",
                "highpass=f=75",
                "equalizer=f=220:t=q:w=1.2:g=4.5",
                "equalizer=f=2400:t=q:w=1.3:g=4.0",
                "acompressor=threshold=-16dB:ratio=4.5:attack=3:release=50:makeup=5",
                "aecho=0.85:0.80:40|90:0.20|0.10",
                "alimiter=limit=0.96",
            ])
        subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-i", str(src_mp3), "-af", af,
             "-ar", "44100", "-ac", "1", "-c:a", "pcm_s16le", str(dst_wav)],
            check=True,
        )
    elif shutil.which("afconvert"):
        subprocess.run(
            ["afconvert", "-f", "WAVE", "-d", "LEI16@44100", "-c", "1", str(src_mp3), str(dst_wav)],
            check=True,
        )
    else:
        raise RuntimeError("Install ffmpeg so MP3 converts cleanly to 44.1kHz WAV.")


def main() -> None:
    api_key = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    if not api_key:
        raise SystemExit(
            "Set ELEVENLABS_API_KEY first (free tier at https://elevenlabs.io/).\n"
            "Mac/Linux:  export ELEVENLABS_API_KEY='sk_...'\n"
            "Windows PS: $env:ELEVENLABS_API_KEY='sk_...'"
        )
    with tempfile.TemporaryDirectory() as td:
        td_path = Path(td)
        print("Generating 12 Tekken/Street Fighter Announcer names via ElevenLabs...")
        for cid, line in CHAMPION_CALLOUTS.items():
            mp3 = td_path / f"{cid}.mp3"
            wav = ANN_DIR / f"announcer_{cid}.wav"
            fetch_elevenlabs(api_key, ANNOUNCER_VOICE_ID, line, mp3, stability=0.22, style=0.95)
            master_to_wav(mp3, wav, is_announcer=True)
            print(f"  wrote {wav.relative_to(ROOT)}  ->  \"{line}\"")

        print('Generating Julius Caesar "CHARGE!!" Overdrive Clash scream...')
        c_mp3 = td_path / "caesar_charge.mp3"
        if only_arg and only_arg != "julius_caesar":
        print("Done!"); return
    c_wav = VOICE_DIR / "julius_caesar_clash.wav"
        fetch_elevenlabs(api_key, CAESAR_VOICE_ID, "CHAAAARGE!!", c_mp3, stability=0.18, style=1.0)
        master_to_wav(c_mp3, c_wav, is_announcer=False)
        print(f"  wrote {c_wav.relative_to(ROOT)}  ->  \"CHAAAARGE!!\"")

    print("\nAll done! Launch Godot (F5) to hear the Tekken announcer + Caesar's CHARGE scream!")


if __name__ == "__main__":
    main()
