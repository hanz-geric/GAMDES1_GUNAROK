#!/usr/bin/env bash
set -euo pipefail

# Downloads & auto-splices Kei's Titan Roar + Transform Lightning WAVs from YouTube
# Requires: yt-dlp and ffmpeg (on macOS: brew install yt-dlp ffmpeg)

mkdir -p assets/audio/sfx /tmp/kei_yt_sfx

echo "[1/4] Downloading Titan Roar (AVe3Z_QkuiM)..."
yt-dlp -x --audio-format wav --audio-quality 0 -o "/tmp/kei_yt_sfx/roar_raw.%(ext)s" "https://youtu.be/AVe3Z_QkuiM"

echo "[2/4] Downloading Lightning (LOEVrye7QDA)..."
yt-dlp -x --audio-format wav --audio-quality 0 -o "/tmp/kei_yt_sfx/lightning_raw.%(ext)s" "https://youtu.be/LOEVrye7QDA"

echo "[3/4] Trimming silence, splicing & normalizing Titan Roar -> assets/audio/sfx/sfx_kei_monster_roar.wav..."
ffmpeg -y -i /tmp/kei_yt_sfx/roar_raw.wav   -af "silenceremove=start_periods=1:start_threshold=-35dB:detection=peak,atrim=0:2.6,afade=t=out:st=2.25:d=0.35,loudnorm=I=-13:TP=-1.0:LRA=7"   -ar 44100 -ac 1 -c:a pcm_s16le assets/audio/sfx/sfx_kei_monster_roar.wav

echo "[4/4] Trimming silence, splicing & normalizing Lightning -> assets/audio/sfx/sfx_kei_transform_lightning.wav..."
ffmpeg -y -i /tmp/kei_yt_sfx/lightning_raw.wav   -af "silenceremove=start_periods=1:start_threshold=-35dB:detection=peak,atrim=0:1.6,afade=t=out:st=1.30:d=0.30,loudnorm=I=-13:TP=-1.0:LRA=7"   -ar 44100 -ac 1 -c:a pcm_s16le assets/audio/sfx/sfx_kei_transform_lightning.wav

rm -rf /tmp/kei_yt_sfx
echo "DONE! Both YouTube SFX are spliced and installed into assets/audio/sfx/."
