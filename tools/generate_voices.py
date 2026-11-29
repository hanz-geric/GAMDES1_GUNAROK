"""Builds every champion voice clip used in-game (offline; needs numpy + macOS afconvert).

    /tmp/gunarok_tools_venv/bin/python tools/fetch_voice_lines.py     # once, needs network
    /tmp/gunarok_tools_venv/bin/python tools/generate_voices.py

Writes assets/audio/voice/<champion_id>_<kind>.wav
  kinds: pick ult light1 light2 heavy1 heavy2 hurt_light hurt_heavy win ko
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from voice_dsp import (SR, bandpass, breath_burst, drive, fade, highpass, load_audio, lowpass,  # noqa: E402
                       mix_at, normalize, presence, resample, reverb, save_wav, trim_silence, voice)
from voice_spec import CAST  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "audio" / "voice"
CACHE = Path("/tmp/gunarok_voice_cache")

# Vocal-tract character per champion: (base f0 Hz, formant scale, grit)
BODY = {
    "zeus": (105, 0.90, 0.35),
    "anubis": (84, 0.86, 0.45),
    "thor": (112, 0.93, 0.40),
    "ragnar": (122, 0.97, 0.50),
    "leonidas": (118, 0.96, 0.40),
    "susanoo": (98, 0.92, 0.35),
    "musashi": (128, 1.00, 0.20),
    "simo_hayha": (125, 1.00, 0.05),
    "julius_caesar": (124, 1.00, 0.25),
    "crazy_horse": (136, 1.02, 0.30),
    "lapu_lapu": (140, 1.05, 0.35),
    "nai_khanom_tom": (150, 1.07, 0.30),
}


# ------------------------------------------------------------------ synthesised vocal bits
def hurt_light(cid):
    f0, fs, grit = BODY[cid]
    if cid == "simo_hayha":  # tight-lipped: a short grunted exhale, not a yell
        d = voice(0.16, [(0, f0 * 0.95), (1, f0 * 0.8)], [(0, "o"), (1, "o")], rough=0.1, breath=0.5, drv=1.0, fscale=fs, bite=0.0, seed=11)
        return normalize(fade(d), 0.5)
    d = voice(0.24, [(0, f0 * 1.30), (0.3, f0 * 1.15), (1, f0 * 0.85)], [(0, "a"), (1, "o")],
              [(0, 0), (0.06, 1), (0.5, 0.7), (1, 0)], rough=grit, breath=0.12, drv=2.4, fscale=fs, bite=0.5, seed=21)
    return fade(d)


def hurt_heavy(cid):
    f0, fs, grit = BODY[cid]
    if cid == "simo_hayha":
        d = voice(0.28, [(0, f0 * 1.05), (1, f0 * 0.75)], [(0, "a"), (1, "o")], rough=0.15, breath=0.45, drv=1.2, fscale=fs, bite=0.0, seed=12)
        return normalize(fade(d, 0.01, 0.06), 0.6)
    d = voice(0.62, [(0, f0 * 1.55), (0.25, f0 * 1.85), (0.6, f0 * 1.35), (1, f0 * 0.9)], [(0, "ah"), (0.6, "a"), (1, "o")],
              [(0, 0), (0.04, 1), (0.6, 0.85), (1, 0)], rough=grit + 0.15, breath=0.14, drv=2.8, fscale=fs, bite=0.7, seed=22)
    return fade(d, 0.004, 0.06)


def ko_cry(cid):
    f0, fs, grit = BODY[cid]
    d = voice(1.0, [(0, f0 * 1.6), (0.18, f0 * 1.9), (0.55, f0 * 1.3), (1, f0 * 0.7)], [(0, "ah"), (0.5, "a"), (1, "o")],
              [(0, 0), (0.04, 1), (0.5, 0.85), (1, 0)], rough=grit + 0.1, breath=0.15, drv=2.6, fscale=fs, bite=0.6, seed=23)
    return reverb(fade(d, 0.004, 0.2), 0.12, 0.45)


def kiai_short(f0=420, fs=1.07, kind="hah"):
    """Bruce-Lee style short kiai: sharp breath burst -> bright rising 'hah' / 'hi-yah'."""
    h = breath_burst(0.045, 1500, 7500, 0.02) * 0.7
    if kind == "hah":
        v = voice(0.2, [(0, f0 * 1.15), (0.2, f0 * 1.3), (1, f0 * 0.9)], [(0, "a"), (1, "a")], [(0, 0), (0.05, 1), (0.4, 0.8), (1, 0)],
                  rough=0.2, breath=0.15, drv=2.2, fscale=fs, bite=0.9, vib=(7, 0.01, 0.4), seed=31)
    else:  # hyah
        v1 = voice(0.1, [(0, f0 * 1.3), (1, f0 * 1.55)], [(0, "i"), (1, "e")], [(0, 0), (0.1, 1), (1, 0.9)], rough=0.2, breath=0.14, drv=2.2, fscale=fs, bite=0.9, seed=32)
        v2 = voice(0.24, [(0, f0 * 1.6), (0.3, f0 * 1.5), (1, f0 * 1.05)], [(0, "ae"), (0.3, "a"), (1, "a")], [(0, 0), (0.05, 1), (0.5, 0.8), (1, 0)],
                   rough=0.3, breath=0.14, drv=2.4, fscale=fs, bite=0.9, vib=(7, 0.012, 0.4), seed=33)
        v = np.concatenate([v1[:-int(0.01 * SR)], v2])
    out = np.concatenate([h, v])
    return fade(out, 0.003, 0.04)


def kiai_ult_bruce():
    """'HIIII-YAAAAAAAH! ... TAH!' - long rising kung-fu screech with a final sharp snap."""
    fs = 1.07
    n = 1.5
    h = breath_burst(0.08, 1200, 7800, 0.04) * 0.8
    wail = voice(
        1.45,
        [(0, 520), (0.12, 640), (0.30, 930), (0.45, 1010), (0.82, 960), (1, 560)],
        [(0, "i"), (0.12, "e"), (0.28, "ah"), (0.85, "a"), (1, "o")],
        [(0, 0), (0.03, 1), (0.5, 1), (0.85, 0.85), (1, 0)],
        rough=0.3, breath=0.12, drv=3.0, fscale=fs, bite=1.0, vib=(6.2, 0.028, 0.35), jitter=0.02, seed=41)
    snap_h = breath_burst(0.05, 1500, 7500, 0.02) * 0.9
    snap = voice(0.22, [(0, 700), (0.2, 620), (1, 420)], [(0, "ae"), (1, "a")], [(0, 0), (0.04, 1), (0.5, 0.7), (1, 0)],
                 rough=0.3, breath=0.14, drv=3.0, fscale=fs, bite=1.0, seed=42)
    out = np.concatenate([h[: int(0.06 * SR)], wail])
    out = mix_at(out, np.concatenate([snap_h, snap]), len(out) / SR + 0.08, 0.95)
    out = out + 0.35 * highpass(out, 2200)
    return reverb(fade(out, 0.003, 0.08), 0.16, 0.55)


def scream(cid, dur=1.2):
    """Top-of-the-lungs sustained anime scream, tuned to the fighter's body & attitude."""
    f0, fs, grit = BODY[cid]
    if cid == "musashi":  # cold, razor-sharp kiai: KIEEEE!
        return voice(0.75, [(0, 330), (0.14, 560), (0.5, 600), (1, 380)], [(0, "e"), (0.2, "i"), (0.6, "e"), (1, "a")],
                     [(0, 0), (0.03, 1), (0.6, 0.9), (1, 0)], rough=0.3, breath=0.12, drv=3.0, fscale=fs, bite=1.0, vib=(6.5, 0.02, 0.4), seed=51)
    if cid == "crazy_horse":  # Plains war-whoop: high trilling cry
        return voice(1.25, [(0, 520), (0.12, 760), (0.5, 840), (0.85, 780), (1, 560)], [(0, "a"), (0.5, "o"), (1, "a")],
                     [(0, 0), (0.05, 1), (0.8, 0.9), (1, 0)], rough=0.12, breath=0.12, drv=2.6, fscale=fs, bite=0.8,
                     vib=(9.5, 0.16, 0.12), seed=52)
    # the big-lunged roarers
    peak = {"zeus": 2.05, "anubis": 1.55, "thor": 2.0, "ragnar": 2.2, "leonidas": 1.95, "susanoo": 2.1, "lapu_lapu": 2.0}.get(cid, 2.0)
    return voice(dur, [(0, f0 * 1.5), (0.12, f0 * peak), (0.55, f0 * peak * 0.97), (1, f0 * 1.3)],
                 [(0, "ah"), (0.4, "ah"), (0.8, "a"), (1, "o")],
                 [(0, 0), (0.03, 1), (0.75, 0.95), (1, 0)], rough=grit * 0.6 + 0.1, breath=0.12, drv=2.3, fscale=fs, bite=0.9,
                 vib=(5.6, 0.024, 0.3), jitter=0.02, seed=53)


# ------------------------------------------------------------------ TTS post-processing
def squeeze_gaps(x, max_gap=0.14, thresh=0.012):
    """TTS inserts long pauses after '!' and '.'; shout lines need to be tight."""
    win = int(0.01 * SR)
    env = np.sqrt(np.convolve(x ** 2, np.ones(win) / win, mode="same"))
    quiet = env < thresh
    out, i, n = [], 0, len(x)
    keep = int(max_gap * SR)
    while i < n:
        if quiet[i]:
            j = i
            while j < n and quiet[j]:
                j += 1
            seg = x[i:j]
            if len(seg) > keep:
                h = keep // 2
                seg = np.concatenate([seg[:h] * np.linspace(1, 0, h), seg[-(keep - h):] * np.linspace(0, 1, keep - h)])
            out.append(seg)
            i = j
        else:
            j = i
            while j < n and not quiet[j]:
                j += 1
            out.append(x[i:j])
            i = j
    return np.concatenate(out)


def tts(cid, kind):
    p = CACHE / f"{cid}_{kind}.mp3"
    if not p.exists():
        return None
    return squeeze_gaps(trim_silence(load_audio(p), 0.015))


def shout(x, cid, amount):
    """Turn a read line into a *shouted* line: presence boost + soft clip."""
    x = normalize(x, 0.7)
    x = presence(x, 0.45, 1500)
    return drive(x, amount)


def build_champion(cid):
    cfg = CAST[cid]
    quiet = cid == "simo_hayha"
    outs = {}

    # --- pick line (character select)
    x = tts(cid, "pick")
    x = presence(normalize(x, 0.8), 0.15 if quiet else 0.3, 1500)
    outs["pick"] = (reverb(fade(x, 0.004, 0.05), 0.08 if quiet else 0.14, 0.4), 0.55 if quiet else 0.9)

    # --- ultimate
    if cid == "nai_khanom_tom":
        outs["ult"] = (kiai_ult_bruce(), 1.0)
    elif quiet:
        # Deadpan whisper: no scream, no drive, a hair of room tone.  Nothing but cold calm.
        x = lowpass(normalize(tts(cid, "ult"), 0.6), 6500)
        outs["ult"] = (reverb(fade(x, 0.01, 0.12), 0.1, 0.55), 0.5)
    elif cid == "julius_caesar":
        x = shout(tts(cid, "ult"), cid, 2.2)
        x = reverb(fade(x, 0.003, 0.05), 0.2, 0.7)
        outs["ult"] = (x, 1.0)
    else:
        line = shout(tts(cid, "ult"), cid, 2.4)
        sc = scream(cid)
        sc = presence(sc, 0.35, 2000)
        start = max(0.0, len(line) / SR * (0.58 if cid not in ("musashi", "crazy_horse") else 0.62))
        buf = mix_at(np.pad(line, (0, 0)), sc / (np.max(np.abs(sc)) + 1e-9), start, 0.95)
        buf = reverb(fade(buf, 0.003, 0.1), 0.2, 0.7)
        outs["ult"] = (buf, 1.0)

    # --- attack shouts
    for k in ("light1", "light2", "heavy1", "heavy2"):
        heavy = k.startswith("heavy")
        if cid == "nai_khanom_tom":
            x = kiai_short(BODY[cid][0] * (2.9 if heavy else 2.7), BODY[cid][1], "hyah" if k.endswith("2") else "hah")
            outs[k] = (x, 0.95)
            continue
        raw = tts(cid, k)
        if raw is None:
            continue  # Simo stays silent on most strikes
        if quiet:
            outs[k] = (lowpass(fade(normalize(raw, 0.5), 0.004, 0.03), 5500), 0.45)
            continue
        x = shout(raw, cid, 1.9 if heavy else 1.5)
        x = x[: int(SR * (0.95 if heavy else 0.55))]
        outs[k] = (fade(x, 0.003, 0.03), 0.95 if heavy else 0.82)

    # --- pain / KO / victory
    outs["hurt_light"] = (hurt_light(cid), 0.7 if not quiet else 0.4)
    outs["hurt_heavy"] = (hurt_heavy(cid), 0.9 if not quiet else 0.5)
    ko = tts(cid, "ko")
    if cid == "nai_khanom_tom":
        outs["ko"] = (ko_cry(cid), 0.9)
    elif quiet:
        outs["ko"] = (reverb(lowpass(fade(normalize(ko, 0.5), 0.01, 0.1), 5500), 0.1, 0.5), 0.5)
    else:
        outs["ko"] = (reverb(presence(fade(normalize(ko, 0.8), 0.004, 0.08), 0.2), 0.14, 0.5), 0.9)
    win = tts(cid, "win")
    outs["win"] = (reverb(presence(fade(normalize(win, 0.8), 0.004, 0.08), 0.2 if not quiet else 0.0), 0.12, 0.5), 0.9 if not quiet else 0.5)

    for kind, (x, peak) in outs.items():
        save_wav(OUT / f"{cid}_{kind}.wav", x, peak)
    return {k: round(len(v[0]) / SR, 2) for k, v in outs.items()}


if __name__ == "__main__":
    only = sys.argv[1:] or list(CAST)
    for cid in only:
        print(cid, build_champion(cid))
