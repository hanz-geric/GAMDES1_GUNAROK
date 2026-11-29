"""Small numpy DSP kit shared by the voice + ultimate-SFX generators (mono, 22.05 kHz)."""
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

SR = 22050
RNG = np.random.default_rng(1337)


# ---------------------------------------------------------------- io
def save_wav(path, x, peak=0.9):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1.0
    x = x / m * peak
    pcm = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def load_audio(path):
    """Decode mp3/wav -> float mono @ SR using macOS afconvert."""
    with tempfile.TemporaryDirectory() as td:
        out = Path(td) / "o.wav"
        subprocess.run(["afconvert", "-f", "WAVE", "-d", f"LEI16@{SR}", "-c", "1", str(path), str(out)],
                       check=True, capture_output=True)
        with wave.open(str(out), "rb") as w:
            raw = w.readframes(w.getnframes())
    return np.frombuffer(raw, dtype=np.int16).astype(np.float64) / 32768.0


# ---------------------------------------------------------------- helpers
def t_axis(sec):
    return np.arange(int(SR * sec)) / SR


def contour(points, n):
    """points [(t0..1, value), ...] -> smooth array of n samples (cosine interpolated)."""
    ts = np.array([p[0] for p in points], dtype=float)
    vs = np.array([p[1] for p in points], dtype=float)
    u = np.linspace(0, 1, n)
    idx = np.clip(np.searchsorted(ts, u, side="right") - 1, 0, len(ts) - 2)
    t0, t1 = ts[idx], ts[idx + 1]
    f = np.clip((u - t0) / np.maximum(t1 - t0, 1e-9), 0, 1)
    f = 0.5 - 0.5 * np.cos(np.pi * f)
    return vs[idx] * (1 - f) + vs[idx + 1] * f


def fft_filter(x, fn):
    spec = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(spec * fn(freqs), len(x))


def lowpass(x, fc):
    return fft_filter(x, lambda f: 1.0 / (1.0 + (f / fc) ** 4))


def highpass(x, fc):
    return fft_filter(x, lambda f: 1.0 - 1.0 / (1.0 + (f / fc) ** 4))


def bandpass(x, lo, hi):
    return highpass(lowpass(x, hi), lo)


def noise(n):
    return RNG.standard_normal(n)


def pad_to(x, n):
    return np.pad(x, (0, max(0, n - len(x))))[:n] if len(x) < n else x


def mix_at(dst, src, start_sec, gain=1.0):
    s = int(start_sec * SR)
    need = s + len(src)
    if need > len(dst):
        dst = np.pad(dst, (0, need - len(dst)))
    dst[s:need] += src * gain
    return dst


def fade(x, a=0.004, r=0.02):
    x = x.copy()
    na, nr = max(1, int(a * SR)), max(1, int(r * SR))
    na, nr = min(na, len(x)), min(nr, len(x))
    x[:na] *= np.linspace(0, 1, na)
    x[-nr:] *= np.linspace(1, 0, nr)
    return x


def drive(x, amount):
    if amount <= 0:
        return x
    return np.tanh(x * amount) / np.tanh(amount)


def trim_silence(x, thresh=0.02, pad=0.012):
    idx = np.where(np.abs(x) > thresh)[0]
    if len(idx) == 0:
        return x
    p = int(pad * SR)
    return x[max(0, idx[0] - p): idx[-1] + p]


def resample(x, ratio):
    """ratio>1 = higher pitch + shorter."""
    n = int(len(x) / ratio)
    return np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)


def reverb(x, wet=0.2, decay=0.6, tone=3500, pre=0.012):
    n = int(SR * decay * 1.6)
    t = np.arange(n) / SR
    ir = noise(n) * np.exp(-t / (decay / 4.5))
    ir = lowpass(ir, tone)
    ir[: int(pre * SR)] = 0
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    L = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, L) * np.fft.rfft(ir, L), L)
    out = np.pad(x, (0, L - len(x))) * (1 - wet * 0.5) + y * wet * 2.2
    return out


def echo_tail(x, taps):
    """taps [(delay_sec, gain)]"""
    out = x.copy()
    for d, g in taps:
        out = mix_at(out, lowpass(x, 3000 / (1 + d * 3)), d, g)
    return out


def presence(x, amount=0.5, fc=1800):
    return x + amount * highpass(x, fc)


def normalize(x, peak=0.9):
    m = np.max(np.abs(x)) or 1.0
    return x / m * peak


# ---------------------------------------------------------------- vocal-tract synth
VOWELS = {
    "a": (780, 1180, 2500),
    "o": (560, 900, 2450),
    "u": (320, 850, 2250),
    "i": (290, 2250, 3000),
    "e": (560, 1800, 2500),
    "ae": (700, 1650, 2450),
    "ah": (850, 1300, 2600),  # wide-open scream "aaah"
}


def voice(dur, f0_pts, vowel_pts, amp_pts=None, rough=0.0, breath=0.1, vib=(5.5, 0.012, 0.25),
          drv=1.0, jitter=0.012, fscale=1.0, bite=0.5, seed=None):
    """Additive source-filter voice.

    f0_pts: [(t,Hz)]   vowel_pts: [(t,'a')]   amp_pts: [(t,0..1)]
    vib: (rate Hz, depth, onset 0..1 fraction before vibrato fades in)
    rough: 0..1 growl (subharmonic amplitude modulation)   bite: 0..1 singer's-formant "scream" edge
    """
    rng = np.random.default_rng(seed) if seed is not None else RNG
    n = int(dur * SR)
    t = np.arange(n) / SR
    f0 = contour(f0_pts, n)
    onset = np.clip((np.arange(n) / n - vib[2]) / 0.2, 0, 1)
    f0 = f0 * (1 + vib[1] * onset * np.sin(2 * np.pi * vib[0] * t))
    jit = lowpass(rng.standard_normal(n), 30)
    jit = jit / (np.std(jit) + 1e-9)
    f0 = f0 * (1 + jitter * jit)
    phi = np.cumsum(2 * np.pi * f0 / SR)

    forms = np.array([VOWELS[v] for _, v in vowel_pts], dtype=float) * fscale
    ft = [contour([(vowel_pts[i][0], forms[i][k]) for i in range(len(vowel_pts))], n) for k in range(3)]
    bw = (95.0, 130.0, 190.0)
    gain = (1.0, 0.7, 0.35)

    kmax = int(min(70, 0.46 * SR / max(float(f0.min()), 60.0)))
    sig = np.zeros(n, dtype=np.float64)
    for k in range(1, kmax + 1):
        fk = k * f0
        env = np.zeros(n)
        for i in range(3):
            env += gain[i] / (1 + ((fk - ft[i]) / (bw[i] * (1 + 0.6 * rough))) ** 2)
        env += bite * 0.45 / (1 + ((fk - 3100) / 520.0) ** 2)
        env *= 1.0 / (1 + fk / 2600.0)
        env *= np.clip((0.46 * SR - fk) / 800.0, 0, 1)
        ph0 = rng.uniform(0, 2 * np.pi)
        sig += env * np.sin(k * phi + ph0)
    sig /= np.max(np.abs(sig)) + 1e-9

    if rough > 0:
        fam = np.maximum(f0 * 0.5, 40.0)
        am_ph = np.cumsum(2 * np.pi * fam / SR)
        sig *= 1 - rough * (0.5 + 0.5 * np.sin(am_ph + 1.5 * lowpass(rng.standard_normal(n), 40)))
    if breath > 0:
        nz = rng.standard_normal(n)
        nz = bandpass(nz, 500, 7500)
        nz /= np.max(np.abs(nz)) + 1e-9
        sig = sig + breath * nz

    if amp_pts is None:
        amp_pts = [(0, 0), (0.05, 1), (0.85, 0.9), (1, 0)]
    sig *= contour(amp_pts, n)
    return drive(sig, drv)


def breath_burst(dur, lo=800, hi=6500, decay=0.05):
    n = int(dur * SR)
    x = bandpass(noise(n), lo, hi)
    x *= np.exp(-np.arange(n) / SR / decay)
    return normalize(x, 0.6)
