"""Nai Khanom Tom: NO spoken lines. Pure Bruce Lee / Chou / Lee Sin style kiai.

Offline (numpy only). Writes assets/audio/voice/nai_khanom_tom_pick.wav and _win.wav.
His ult / clash / KO already use the synth kiai and are left alone.

    ~/gunarok_venv/bin/python tools/generate_nai_kiai.py
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_voices import BODY, kiai_short, ko_cry  # noqa: E402
from voice_dsp import SR, fade, mix_at, normalize, reverb, save_wav, voice  # noqa: E402

OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "voice"
F0, FS = BODY["nai_khanom_tom"][0], BODY["nai_khanom_tom"][1]


def cat_call():
    """Bruce Lee's drawn-out 'wooOOOoo' cat-call: rising then falling, breathy and cocky."""
    return voice(0.95, [(0, 520), (0.25, 780), (0.55, 980), (1, 460)], [(0, "u"), (0.35, "o"), (0.7, "a"), (1, "o")],
                 [(0, 0), (0.12, 0.9), (0.6, 1), (1, 0)], rough=0.25, breath=0.22, drv=2.4, fscale=FS, bite=0.9,
                 vib=(6.0, 0.03, 0.3), jitter=0.02, seed=61)


def pick():
    """Stance call on character select: sharp 'HYAH!' + snapped 'HAH!' + a short cat-call."""
    a = kiai_short(F0 * 2.8, FS, "hyah")
    b = kiai_short(F0 * 3.0, FS, "hah")
    out = np.concatenate([a, np.zeros(int(0.12 * SR))])
    out = mix_at(out, b, len(out) / SR, 1.0)
    out = mix_at(out, cat_call() * 0.8, len(out) / SR + 0.06, 1.0)
    return reverb(fade(normalize(out, 0.9), 0.003, 0.08), 0.12, 0.5)


def win():
    """Victory: 'AH-TAH!' double kiai, then the long falling Bruce Lee 'wooooo'."""
    a = kiai_short(F0 * 2.9, FS, "hah")
    b = kiai_short(F0 * 3.2, FS, "hyah")
    out = np.concatenate([a, np.zeros(int(0.10 * SR))])
    out = mix_at(out, b, len(out) / SR, 1.0)
    out = mix_at(out, cat_call(), len(out) / SR + 0.12, 0.95)
    return reverb(fade(normalize(out, 0.92), 0.003, 0.12), 0.16, 0.6)


if __name__ == "__main__":
    save_wav(OUT / "nai_khanom_tom_pick.wav", pick(), 0.95)
    save_wav(OUT / "nai_khanom_tom_win.wav", win(), 0.95)
    print("wrote nai_khanom_tom_pick.wav + nai_khanom_tom_win.wav (kiai only, no words)")
