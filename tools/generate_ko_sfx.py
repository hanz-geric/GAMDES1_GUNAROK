#!/usr/bin/env python3
"""K.O. impact SFX, Street Fighter + Tekken style (numpy only, no credits, no network).

    python3 tools/generate_ko_sfx.py

Writes assets/audio/sfx/sfx_ko_hit.wav  (44.1 kHz mono, ~2.3 s).  The hit is at t = 0, so the announcer's
"K.O.!" (assets/audio/announcer/announcer_ko.wav, made by elevenlabs_voice_director.py --kinds ko_call)
is simply played at the same moment by AudioManager.play_ko().

The recipe layers the two classic sounds:
  Street Fighter : a hard, dry "whack" + a sharp metallic clang + short flash noise burst   (the arcade K.O. snap)
  Tekken         : a deep sub boom that sweeps down, a reversed swell into the hit, a long dark reverb tail
"""
import wave
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "sfx" / "sfx_ko_hit.wav"
rng = np.random.default_rng(1993)


def env_exp(n, decay, attack=0.001):
    t = np.arange(n) / SR
    e = np.exp(-t / decay)
    a = max(1, int(attack * SR))
    e[:a] *= np.linspace(0, 1, a)
    return e


def fft_filter(x, fn):
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(spec * fn(f), len(x))


def lowpass(x, fc):
    return fft_filter(x, lambda f: 1.0 / (1.0 + (f / fc) ** 4))


def highpass(x, fc):
    return fft_filter(x, lambda f: 1.0 - 1.0 / (1.0 + (f / fc) ** 4))


def bandpass(x, lo, hi):
    return highpass(lowpass(x, hi), lo)


def place(buf, sig, at_s, gain=1.0):
    i = int(at_s * SR)
    n = min(len(sig), len(buf) - i)
    if n > 0:
        buf[i:i + n] += sig[:n] * gain


def whack(dur=0.22):
    """Street Fighter snap: very short broadband crack + a 2-3 kHz 'slap' body."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    crack = bandpass(rng.standard_normal(n), 900, 9500) * env_exp(n, 0.020, 0.0005)
    slap_f = 2600 * np.exp(-t / 0.05) + 380
    slap = np.sin(np.cumsum(2 * np.pi * slap_f / SR)) * env_exp(n, 0.045, 0.0005)
    return crack * 1.0 + slap * 0.9


def clang(dur=1.1):
    """Metallic ring (inharmonic partials) - the arcade 'gong' on the K.O."""
    n = int(dur * SR)
    out = np.zeros(n)
    for f, g, d in [(412, 1.0, 0.55), (668, 0.7, 0.42), (1043, 0.55, 0.32), (1537, 0.4, 0.22), (2310, 0.25, 0.14)]:
        out += g * np.sin(2 * np.pi * f * np.arange(n) / SR + rng.uniform(0, 6.28)) * env_exp(n, d, 0.0008)
    return out


def sub_boom(dur=1.4):
    """Tekken boom: sine that sweeps 150 -> 38 Hz, driven, long decay."""
    n = int(dur * SR)
    f = 38 + 112 * np.exp(-np.arange(n) / SR / 0.16)
    s = np.sin(np.cumsum(2 * np.pi * f / SR)) * env_exp(n, 0.26, 0.002)
    return np.tanh(2.4 * s) / np.tanh(2.4)


def noise_body(dur=0.9):
    n = int(dur * SR)
    return lowpass(rng.standard_normal(n), 1400) * env_exp(n, 0.16, 0.001)


def reverb(x, rt=1.7, wet=0.33):
    """Dark diffuse tail: convolve with exponentially decaying, low-passed noise (FFT convolution)."""
    n = int(rt * SR)
    ir = lowpass(rng.standard_normal(n), 2600) * np.exp(-np.arange(n) / SR / (rt / 5.0))
    ir[: int(0.012 * SR)] *= np.linspace(0, 1, int(0.012 * SR))
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    m = len(x) + n
    nfft = 1 << (m - 1).bit_length()
    y = np.fft.irfft(np.fft.rfft(x, nfft) * np.fft.rfft(ir, nfft), nfft)[:m]
    y = y / (np.max(np.abs(y)) + 1e-9) * np.max(np.abs(x))
    out = np.zeros(m)
    out[: len(x)] += x * (1.0 - wet * 0.5)
    out += y * wet * 1.6
    return out


def main():
    total = 2.0
    dry = np.zeros(int(total * SR))
    place(dry, whack(), 0.0, 1.0)
    place(dry, noise_body(), 0.0, 0.55)
    place(dry, sub_boom(), 0.0, 1.05)
    place(dry, clang(), 0.004, 0.34)
    # second, softer hit 0.11 s later = the "double" feel of the Tekken K.O. slam
    place(dry, whack(0.16), 0.11, 0.35)
    place(dry, sub_boom(0.8), 0.11, 0.35)
    x = reverb(dry, rt=1.25, wet=0.20)
    x = x[: int(total * SR)]
    # soft clip, fade the tail, normalise
    x = np.tanh(1.35 * x) / np.tanh(1.35)
    f = int(0.45 * SR)
    x[-f:] *= np.linspace(1, 0, f) ** 1.5
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.93
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    print(f"wrote {OUT.relative_to(OUT.parents[3])}  {len(x) / SR:.2f}s")


if __name__ == "__main__":
    main()
